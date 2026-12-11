"""Character overhaul, phase 1b: prototype D, built to match the owner's style sheet
(docs/characters_proto/refs/owner_style_sheet.png) after A/B/C were rejected as rigid and "AI slop".

    blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models proto_cowboy_d

What changed against A/B/C (tools/forge/families/cowboy_proto.py, whose helpers are reused):
- Chunky blocky volumes: superellipse sections (flat planes, chamfered corners), not round lathe tubes;
  thick sleeves, big mitten fists, wide legs, heavy boots with long pointed toes.
- Head and neck are one sausage bent forward; no chin, mouth on the front of the tube, eyes bulging past it.
- Irregular facets: every section vertex is nudged in angle and radius, so faces twist into uneven triangles.
- Draped poncho: deep front/back point, short over the arms, zigzag chevron band, jagged fringe, two-sided.
- Rest pose: arms hang away from the body with bent elbows, fists. Idle: contrapposto (weight on one leg,
  head pushed forward), replacing the shared stiff idle for this model only.
- Shading: ambient occlusion baked per face into the colour attribute, times a per-face tone jitter.
"""
import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree
from core import Part, asset
from .cowboy_proto import shell, hull, blob, mirror_x, zblend, skin, _armature, SRC
from .characters import _anims, _action, S

TAU = 2 * math.pi


def sec(z, rx, yf, yb=None, n=8, p=2.6, cx=0.0, cy=0.0, zf=None, rng=None, aj=0.0):
    """Superellipse section at height z (p > 2: boxy with flat planes). aj: angle jitter in facet widths."""
    yb = yf if yb is None else yb
    pts = []
    for k in range(n):
        a = math.pi / n + TAU * k / n + (rng.uniform(-aj, aj) * TAU / n if rng and aj else 0.0)
        s, c = math.sin(a), math.cos(a)
        r = (abs(s) ** p + abs(c) ** p) ** (-1.0 / p)
        pts.append((cx + rx * s * r, cy + (yf if c >= 0 else yb) * c * r, z + (zf(a) if zf else 0.0)))
    return pts


def along(z, line):
    """(x, y) on a polyline of (x, y, z) points ordered top to bottom."""
    for (x0, y0, z0), (x1, y1, z1) in zip(line, line[1:]):
        if z >= z1:
            t = (z0 - z) / max(z0 - z1, 1e-6)
            return x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
    return line[-1][0], line[-1][1]


# ------------------------------------------------------------------ proportions (metres, Blender: +Y front, +X left)
SW = 0.215                                         # shoulder joint
ARM = [(SW, 0.0, 1.43), (SW, 0.0, 1.395), (0.252, -0.012, 1.12), (0.272, 0.035, 0.87), (0.278, 0.05, 0.76)]
LEG_X = 0.1
NECK0, CHIN, TOP = 1.40, 1.6, 1.975
EYE = {"l": (0.066, 1.778, 0.138), "r": (0.065, 1.768, 0.131)}  # x, z, diameter
EYE_Y = 0.098
PUPIL = 0.023
# head sausage sections: (z, rx, yf, yb, cy)
HEAD = [(1.36, 0.072, 0.07, 0.07, 0.0), (1.46, 0.073, 0.072, 0.07, 0.008), (1.53, 0.075, 0.078, 0.07, 0.02),
        (1.6, 0.083, 0.08, 0.074, 0.03), (1.66, 0.09, 0.084, 0.08, 0.036), (1.72, 0.097, 0.086, 0.086, 0.04),
        (1.78, 0.1, 0.078, 0.092, 0.042), (1.84, 0.099, 0.082, 0.094, 0.04), (1.9, 0.088, 0.07, 0.088, 0.036),
        (1.95, 0.06, 0.046, 0.062, 0.032)]
MOUTH_Z = 1.625


def _bones():
    b = {
        "root": ((0, 0, 0), (0, 0.2, 0), None, (0, 0, 1)),
        "hips": ((0, 0, 0.92), (0, 0, 1.02), "root", (0, -1, 0)),
        "spine": ((0, 0, 1.02), (0, 0, 1.18), "hips", (0, -1, 0)),
        "chest": ((0, 0, 1.18), (0, 0, NECK0), "spine", (0, -1, 0)),
        "neck": ((0, 0, NECK0), (0, 0.032, 1.63), "chest", (0, -1, 0)),
        "head": ((0, 0.032, 1.63), (0, 0.04, 1.97), "neck", (0, -1, 0)),
        "jaw": ((0, 0.07, MOUTH_Z), (0, 0.12, MOUTH_Z), "head", (0, 0, 1)),
    }
    s0, e, w, t = ARM[1], ARM[2], ARM[3], ARM[4]
    for s, sx in (("l", 1), ("r", -1)):
        m = lambda q: (q[0] * sx, q[1], q[2])
        ex, ez, d = EYE[s]
        b.update({
            "arm_up_" + s: (m(s0), m(e), "chest", (0, 1, 0)),
            "arm_lo_" + s: (m(e), m(w), "arm_up_" + s, (0, 1, 0)),
            "hand_" + s: (m(w), m(t), "arm_lo_" + s, (0, 1, 0)),
            "leg_up_" + s: ((LEG_X * sx, 0, 0.9), (LEG_X * sx, 0.012, 0.5), "hips", (0, 1, 0)),
            "leg_lo_" + s: ((LEG_X * sx, 0.012, 0.5), (LEG_X * sx, 0, 0.1), "leg_up_" + s, (0, 1, 0)),
            "foot_" + s: ((LEG_X * sx, 0, 0.1), (LEG_X * sx, 0.16, 0.03), "leg_lo_" + s, (0, 0, 1)),
            "eye_" + s: ((ex * sx, EYE_Y, ez), (ex * sx, EYE_Y + 0.04, ez), "head", (0, 0, 1)),
            "lid_" + s: ((ex * sx, EYE_Y, ez), (ex * sx, EYE_Y + 0.03, ez), "head", (0, 0, 1)),
        })
    return b


# ------------------------------------------------------------------ parts


def _head(arm, rng, pre="SM_", nose=True):
    """Returns a BVH of the bare head tube, for parts that sit on its surface (moustaches, beards)."""
    p = Part(pre + "Head")
    rings = [sec(z, rx, yf, yb, n=10, p=2.3, cy=cy, rng=rng, aj=0.18) for z, rx, yf, yb, cy in HEAD]
    rings.append([(0.004, 0.028, TOP)])
    shell(p, "skin", rings, rng=rng, jit=0.03)
    p.bm.faces.ensure_lookup_table()
    tree = BVHTree.FromBMesh(p.bm)
    # nose: small angular wedge between the eyes, pointing down
    f = 0.118
    if nose:
        hull(p, "skin", [(0.0, f - 0.01, 1.745), (-0.016, f - 0.008, 1.69), (0.017, f - 0.008, 1.692), (0.002, f + 0.026, 1.69),
                         (0.0, f + 0.004, 1.678), (0.0, f - 0.012, 1.72)], rng, 0.002)
    for sx in (-1, 1):  # small flat ears, set low on the tube
        x0 = 0.088
        hull(p, "skin", mirror_x([(x0, -0.004, 1.765), (x0, 0.016, 1.72), (x0, -0.026, 1.712),
                                  (x0 + 0.024, -0.014, 1.76), (x0 + 0.02, -0.002, 1.722), (x0 + 0.016, -0.03, 1.726)], sx), rng, 0.002)
    # mouth: a wide grimace following the curve of the tube (ray-cast onto the jittered surface), upper teeth fixed
    def strip(part, mat, x0, x1, z0, z1, out, depth, n=6):
        pts = []
        for i in range(n):
            x = x0 + (x1 - x0) * i / (n - 1)
            for z in (z0, z1):
                hit = tree.ray_cast(Vector((x, 0.4, z)), Vector((0, -1, 0)))[0]
                y = hit.y if hit else 0.1
                pts += [(x, y + out, z), (x, y - depth, z)]
        hull(part, mat, pts)
    strip(p, "mouth", -0.045, 0.045, MOUTH_Z - 0.02, MOUTH_Z + 0.013, 0.0012, 0.03)
    strip(p, "white", -0.035, 0.035, MOUTH_Z - 0.001, MOUTH_Z + 0.011, 0.003, 0.006)
    skin(p, arm, zblend([(1.66, "head"), (1.58, "neck"), (1.44, "neck"), (1.39, "chest")]))
    p = Part(pre + "Jaw")  # lower lip plate + lower teeth, rotated open by the face rig
    strip(p, "skin", -0.048, 0.048, MOUTH_Z - 0.026, MOUTH_Z - 0.0055, 0.0045, 0.008)
    strip(p, "white", -0.03, 0.03, MOUTH_Z - 0.0058, MOUTH_Z - 0.0012, 0.0052, 0.004)
    skin(p, arm, "jaw")
    for s, sx in (("l", 1), ("r", -1)):  # bulging faceted eyes, well past the face; pin pupils
        ex, ez, d = EYE[s]
        c = Vector((ex * sx, EYE_Y, ez))
        p = Part(pre + "Eye_" + s.upper())
        blob(p, "white", c, (d, d * 0.95, d * 1.02), rng, 0.04, sub=2)
        g = Vector((0.03 * sx, 1.0, 0.02 if s == "l" else -0.01)).normalized()
        blob(p, "eyes", c + g * d * 0.475, (PUPIL, PUPIL * 0.35, PUPIL * 1.05), rng, 0.08, rot=Vector((0, 1, 0)).rotation_difference(g).to_matrix())
        skin(p, arm, "eye_" + s)
        p = Part(pre + "Lid_" + s.upper())  # upper lid: a half shell cut clean by a plane, folded back into the skull at rest
        t = bmesh.new()
        bmesh.ops.create_icosphere(t, subdivisions=2, radius=0.5)
        bmesh.ops.bisect_plane(t, geom=t.verts[:] + t.edges[:] + t.faces[:], plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
        for vv in t.verts:
            vv.co = Vector((vv.co.x * d * 1.17, vv.co.y * d * 1.15, vv.co.z * d * 1.17)) * (1 + rng.uniform(-0.01, 0.01))
        bmesh.ops.rotate(t, cent=(0, 0, 0), matrix=Matrix.Rotation(math.radians(118), 3, "X"), verts=t.verts)
        bmesh.ops.translate(t, vec=c, verts=t.verts)
        me = bpy.data.meshes.new("tmp")
        t.to_mesh(me)
        t.free()
        p.bm.from_mesh(me)
        bpy.data.meshes.remove(me)
        mi = p.mats.index("skin") if "skin" in p.mats else (p.mats.append("skin") or len(p.mats) - 1)
        for f in p.bm.faces:
            f.material_index = mi
        skin(p, arm, "lid_" + s)
    return tree


def _hat(arm, rng, name="SM_Hat", ro=(0.29, 0.305), h=0.2, curl=0.085, tilt=(-0.07, -0.06, 0.05), extra=None, mats=("hat", "leather")):
    p = Part(name)
    zb, cy = 1.85, 0.03
    n = 16
    ri = (0.112, 0.124)
    wob = [rng.uniform(-0.012, 0.012) for _ in range(n)]
    idx = lambda a: int(round((a - math.pi / n) / TAU * n)) % n

    def lift(f):  # brim height at radius fraction f: sides curl up hard, front dips, back kicks up
        return lambda a: f * f * (curl * abs(math.sin(a)) ** 1.8 - 0.028 * max(0.0, math.cos(a)) ** 2
                                  + 0.022 * max(0.0, -math.cos(a)) ** 2 + wob[idx(a)])

    def br(f, dz):
        rx, ry = ri[0] + (ro[0] - ri[0]) * f, ri[1] + (ro[1] - ri[1]) * f
        return sec(zb + dz, rx, ry, n=n, p=2.0, cy=cy, zf=lift(f))
    loop = [br(0, -0.016), br(0.55, -0.017), br(1, -0.012), br(1, 0.0), br(0.55, 0.0), br(0, 0.0)]
    shell(p, mats[0], loop + [loop[0]], cap0=False, cap1=False)
    # crown: tall, pinched at the front, dented sides, deep crease on top
    m = 10
    pinch = lambda a: 1.0 - 0.2 * max(0.0, math.cos(a)) * abs(math.sin(a)) * 2
    dent = lambda a: 1.0 - 0.06 * abs(math.sin(a)) ** 4
    cr = [sec(zb - 0.006, ri[0], ri[1], n=m, p=2.2, cy=cy),
          sec(zb + h * 0.4, ri[0] * 1.0, ri[1] * 0.98, n=m, p=2.2, cy=cy - 0.002),
          sec(zb + h * 0.78, ri[0] * 0.93, ri[1] * 0.94, n=m, p=2.2, cy=cy - 0.006, zf=lambda a: -0.01 * max(0.0, math.cos(a))),
          sec(zb + h, ri[0] * 0.78, ri[1] * 0.86, n=m, p=2.2, cy=cy - 0.01, zf=lambda a: -0.03 * max(0.0, math.cos(a)) + 0.008 * abs(math.sin(a))),
          sec(zb + h - 0.045, ri[0] * 0.2, ri[1] * 0.66, n=m, p=2.2, cy=cy - 0.012)]
    for r in cr[2:4]:
        for i, (x, y, z) in enumerate(r):
            k = pinch(math.atan2(x, y - cy)) * dent(math.atan2(x, y - cy))
            r[i] = (x * k, cy + (y - cy) * (1 if y < cy else k), z)
    shell(p, mats[0], cr, cap0=False, rng=rng, jit=0.03)
    shell(p, mats[1], [sec(zb + 0.001, ri[0] * 1.03, ri[1] * 1.03, n=m, p=2.2, cy=cy),
                         sec(zb + 0.034, ri[0] * 1.025, ri[1] * 1.02, n=m, p=2.2, cy=cy - 0.001)], cap0=False, cap1=False)
    if extra:
        extra(p, zb, cy)
    bmesh.ops.rotate(p.bm, cent=Vector((0, cy, zb)), matrix=Euler(tilt).to_matrix(), verts=p.bm.verts)
    skin(p, arm, "head")


def _torso(arm, rng):
    body = zblend([(1.26, "chest"), (1.14, "spine"), (1.06, "spine"), (0.98, "hips")])
    droop = lambda a: -0.06 * abs(math.sin(a)) ** 1.5
    p = Part("SM_Torso")
    shell(p, "shirt", [sec(0.86, 0.168, 0.11, 0.108, n=10), sec(0.98, 0.172, 0.112, 0.104, n=10, rng=rng, aj=0.15),
                       sec(1.1, 0.178, 0.118, 0.102, n=10, rng=rng, aj=0.15), sec(1.23, 0.192, 0.126, 0.106, n=10, rng=rng, aj=0.15),
                       sec(1.34, 0.2, 0.12, 0.1, n=10), sec(1.42, SW + 0.01, 0.1, 0.09, n=10, zf=droop),
                       sec(1.45, 0.082, 0.08, 0.076, n=10)], rng=rng, jit=0.025)
    skin(p, arm, body)
    p = Part("SM_Pelvis")
    shell(p, "pants", [sec(1.0, 0.18, 0.114, 0.112, n=10), sec(0.9, 0.184, 0.118, 0.118, n=10),
                       sec(0.84, 0.165, 0.104, 0.108, n=10), sec(0.8, 0.07, 0.06, 0.06, n=10)], rng=rng, jit=0.03)
    skin(p, arm, "hips")
    p = Part("SM_Belt")  # wide belt, big square buckle with a leather centre
    shell(p, "leather", [sec(0.905, 0.19, 0.122, 0.12, n=12), sec(0.975, 0.188, 0.121, 0.119, n=12)], rng=rng, jit=0.01, cap0=False, cap1=False)
    f = 0.124
    hull(p, "brass", [(-0.044, f - 0.006, 0.9), (0.045, f - 0.006, 0.899), (-0.044, f - 0.006, 0.98), (0.044, f - 0.006, 0.981),
                      (-0.044, f + 0.01, 0.9), (0.045, f + 0.01, 0.899), (-0.044, f + 0.01, 0.98), (0.044, f + 0.01, 0.981)])
    hull(p, "leather", [(-0.026, f + 0.009, 0.915), (0.027, f + 0.009, 0.915), (-0.026, f + 0.009, 0.965), (0.027, f + 0.009, 0.965),
                        (-0.026, f + 0.0135, 0.915), (0.027, f + 0.0135, 0.915), (-0.026, f + 0.0135, 0.965), (0.027, f + 0.0135, 0.965)])
    skin(p, arm, "hips")
    p = Part("SM_Holster")  # slung low on the right hip, grip sticking out
    hull(p, "leather", [(-0.19, -0.02, 0.93), (-0.19, 0.06, 0.93), (-0.235, -0.02, 0.93), (-0.235, 0.06, 0.93),
                        (-0.2, -0.005, 0.7), (-0.2, 0.045, 0.69), (-0.236, -0.005, 0.71), (-0.236, 0.045, 0.7)], rng, 0.003)
    hull(p, "iron", [(-0.2, 0.0, 0.93), (-0.2, 0.045, 0.93), (-0.228, 0.0, 0.93), (-0.228, 0.045, 0.93),
                     (-0.203, -0.03, 1.0), (-0.203, 0.0, 1.008), (-0.226, -0.03, 1.0), (-0.226, 0.0, 1.008)], rng, 0.002)
    skin(p, arm, "hips")
    p = Part("SM_Vest")  # open vest, both faces: the inside shows at the front
    rs = [sec(z, rx, yf, yb, n=14, p=2.6) for z, rx, yf, yb in ((0.93, 0.18, 0.118, 0.113), (1.08, 0.186, 0.124, 0.11),
                                                               (1.22, 0.2, 0.134, 0.114), (1.36, 0.205, 0.126, 0.106))]
    for i, (r, a0) in enumerate(zip(rs, (0.5, 0.56, 0.7, 0.86))):
        rs[i] = [q for q in r if abs(math.atan2(q[0], q[1])) > a0]
        rs[i].sort(key=lambda q: math.atan2(q[0], q[1]) % TAU)
    k = min(len(r) for r in rs)
    rs = [r[:k] if len(r) == k else r[(len(r) - k) // 2:(len(r) - k) // 2 + k] for r in rs]
    shell(p, "vest", rs, closed=False)
    shell(p, "vest", rs, closed=False, flip=True)
    skin(p, arm, body)
    _poncho(arm, rng)


def drape_weights(co):
    """Cloth over the shoulders follows the upper arm on its side: raised arms lift the poncho instead of piercing it."""
    side = "l" if co.x > 0 else "r"
    w = min(1.0, max(0.0, (abs(co.x) - 0.12) / 0.17)) * min(1.0, max(0.0, (1.47 - co.z) / 0.07)) * 0.75
    return [("chest", 1.0 - w), ("arm_up_" + side, w)] if w > 0.0 else [("chest", 1.0)]


def _poncho(arm, rng, name="SM_Poncho"):
    """Deep point front and back, short over the arms, zigzag chevron band, jagged fringe; two-sided."""
    p = Part(name)
    n = 20
    hem = lambda a: 0.97 + 0.2 * abs(math.sin(a)) ** 1.3 + 0.03 * max(0.0, -math.cos(a))
    top = lambda a: 1.4 - 0.05 * abs(math.sin(a)) ** 1.5

    def drape(t, zig=0.0, tooth=0.0):
        rx, yf, yb = 0.32 + 0.04 * t, 0.17 + 0.04 * t, 0.16 + 0.035 * t
        pts = sec(0.0, rx, yf, yb, n=n, p=2.2)
        out = []
        for i, (x, y, _) in enumerate(pts):
            a = math.atan2(x, y)
            z = top(a) + (hem(a) - top(a)) * t + (zig if i % 2 else -zig) + (tooth * rng.uniform(0.7, 1.3) if i % 2 == 0 else 0.0)
            out.append((x, y, z))
        return out
    rings = [sec(1.485, 0.088, 0.088, 0.084, n=n, p=2.2), sec(1.47, 0.13, 0.13, 0.12, n=n, p=2.2, zf=lambda a: -0.025 * abs(math.sin(a))),
             sec(1.44, SW + 0.095, 0.16, 0.15, n=n, p=2.2, zf=lambda a: -0.04 * abs(math.sin(a)) ** 1.5),
             drape(0.0), drape(0.35), drape(0.58, 0.022), drape(0.76, 0.022), drape(1.0, 0.0, -0.05)]
    mats = ["poncho"] * 5 + ["poncho_band"] + ["poncho"]
    shell(p, "poncho", rings, mats=mats, cap0=False, cap1=False, rng=rng, jit=0.03)
    shell(p, "poncho", rings, mats=mats, cap0=False, cap1=False, flip=True)
    skin(p, arm, drape_weights)


def _arms(arm, rng, pre="SM_", sleeve="shirt"):
    for s, sx in (("l", 1), ("r", -1)):
        p = Part(pre + "Arm_" + s.upper())
        rs = []
        for z, rx, ry, mat in ((1.405, 0.04, 0.04, 0), (1.385, 0.068, 0.066, 0), (1.3, 0.07, 0.066, 0), (1.18, 0.064, 0.062, 0),
                               (1.12, 0.062, 0.068, 0), (1.02, 0.06, 0.06, 0), (0.925, 0.054, 0.054, 0),
                               (0.91, 0.064, 0.064, 1), (0.875, 0.062, 0.062, 1)):
            x, y = along(z, ARM)
            yb = ry + (0.012 if abs(z - 1.12) < 0.01 else 0.0)  # elbow point at the back
            rs.append(sec(z, rx, ry, yb, n=8, p=2.8, cx=x * sx, cy=y, rng=rng, aj=0.12))
        shell(p, sleeve, rs, rng=rng, jit=0.04)
        skin(p, arm, zblend([(1.16, "arm_up_" + s), (1.08, "arm_lo_" + s), (0.9, "arm_lo_" + s), (0.87, "hand_" + s)]))
        # big blocky fist: palm, curled finger block with a knuckle step, thumb wedge on the front
        hx, hy, hz = ARM[3][0], ARM[3][1] + 0.01, 0.875
        P = lambda pts: [((hx + lx) * sx, hy + y, hz + z) for lx, y, z in pts]  # lx > 0: away from the body
        p = Part(pre + "Hand_" + s.upper())
        hull(p, "skin", P([(-0.03, -0.042, 0.0), (0.03, -0.042, 0.0), (-0.03, 0.045, 0.0), (0.03, 0.045, 0.0),
                           (-0.034, -0.05, -0.075), (0.032, -0.05, -0.072), (-0.034, 0.055, -0.078), (0.032, 0.055, -0.075)]), rng, 0.003)
        hull(p, "skin", P([(-0.036, -0.04, -0.07), (0.03, -0.04, -0.066), (-0.036, 0.058, -0.072), (0.03, 0.058, -0.07),
                           (-0.04, -0.032, -0.128), (0.012, -0.032, -0.13), (-0.04, 0.05, -0.124), (0.012, 0.05, -0.126),
                           (-0.046, 0.0, -0.1), (-0.046, 0.04, -0.1)]), rng, 0.003)
        hull(p, "skin", P([(-0.034, 0.03, -0.012), (-0.012, 0.05, -0.016), (-0.03, 0.05, -0.05), (-0.044, 0.074, -0.074),
                           (-0.03, 0.08, -0.07), (-0.042, 0.066, -0.084)]), rng, 0.002)
        skin(p, arm, "hand_" + s)


def _legs(arm, rng, pre="SM_"):
    for s, sx in (("l", 1), ("r", -1)):
        cx = LEG_X * sx
        p = Part(pre + "Leg_" + s.upper())
        shell(p, "pants", [sec(0.95, 0.086, 0.09, 0.092, n=8, cx=cx * 0.95), sec(0.8, 0.082, 0.086, 0.086, n=8, cx=cx, rng=rng, aj=0.12),
                           sec(0.66, 0.072, 0.076, 0.072, n=8, cx=cx, cy=0.006, rng=rng, aj=0.12),
                           sec(0.53, 0.07, 0.08, 0.066, n=8, cx=cx, cy=0.012),  # knee
                           sec(0.42, 0.064, 0.068, 0.064, n=8, cx=cx, cy=0.008)], rng=rng, jit=0.035)
        skin(p, arm, zblend([(0.58, "leg_up_" + s), (0.48, "leg_lo_" + s)]))
        p = Part(pre + "Boot_" + s.upper())  # flared shaft, top cut higher at the front
        shell(p, "boots", [sec(0.535, 0.092, 0.1, 0.092, n=8, p=2.4, cx=cx, cy=0.008, zf=lambda a: 0.035 * math.cos(a)),
                           sec(0.47, 0.08, 0.086, 0.08, n=8, p=2.4, cx=cx, cy=0.008, zf=lambda a: 0.02 * math.cos(a)),
                           sec(0.3, 0.07, 0.074, 0.07, n=8, p=2.4, cx=cx, rng=rng, aj=0.1),
                           sec(0.16, 0.066, 0.072, 0.07, n=8, p=2.4, cx=cx),
                           sec(0.1, 0.07, 0.08, 0.074, n=8, p=2.4, cx=cx)], cap0=False, rng=rng, jit=0.03)
        shell(p, "boots", [sec(0.535, 0.092, 0.1, 0.092, n=8, p=2.4, cx=cx, cy=0.008, zf=lambda a: 0.035 * math.cos(a)),
                           sec(0.47, 0.08, 0.086, 0.08, n=8, p=2.4, cx=cx, cy=0.008, zf=lambda a: 0.02 * math.cos(a))],
              cap0=False, cap1=False, flip=True)  # inside of the flare
        skin(p, arm, "leg_lo_" + s)
        p = Part(pre + "Foot_" + s.upper())  # heavy foot, long pointed toe turned up a little
        hull(p, "boots", mirror_x([(0.045, -0.08, 0.035), (0.155, -0.08, 0.035), (0.042, -0.075, 0.13), (0.158, -0.075, 0.13),
                                   (0.035, 0.03, 0.02), (0.165, 0.03, 0.02), (0.04, 0.04, 0.125), (0.16, 0.04, 0.125),
                                   (0.055, 0.14, 0.014), (0.148, 0.14, 0.014), (0.065, 0.14, 0.075), (0.14, 0.14, 0.075),
                                   (0.088, 0.27, 0.03), (0.112, 0.272, 0.03), (0.1, 0.275, 0.055)], sx), rng, 0.004)
        hull(p, "leather", mirror_x([(0.055, -0.082, 0.0), (0.145, -0.082, 0.0), (0.055, -0.02, 0.0), (0.145, -0.02, 0.0),
                                     (0.052, -0.08, 0.045), (0.148, -0.08, 0.045), (0.052, -0.018, 0.04), (0.148, -0.018, 0.04)], sx), rng, 0.002)
        skin(p, arm, "foot_" + s)


def _idle(arm):
    """Contrapposto: weight on the left leg, right knee loose, hips pushed out, shoulders counter-tilted,
    head forward, left thumb hooked near the belt. Replaces the shared stiff idle for this model."""
    old = bpy.data.actions.get("idle_loop")
    if old:
        bpy.data.actions.remove(old)
    _action(arm, "idle_loop", 80, lambda t: (
        {"hips": (0, 0, -0.06), "spine": (0.02, 0, 0.03), "chest": (S(t * TAU) * 0.02 + 0.04, 0.06, 0.05),
         "neck": (0.18, 0, -0.03), "head": (-0.1 + S(t * TAU + 1) * 0.02, S(t * TAU * 0.5) * 0.1, 0.06),
         "leg_up_l": (0, 0, 0.06), "leg_lo_l": (0, 0, 0), "foot_l": (0, 0, 0),
         "leg_up_r": (0.16, 0, 0.1), "leg_lo_r": (-0.3, 0, 0), "foot_r": (0.12, 0, 0),
         "arm_up_l": (-0.1, -1.25, -0.45), "arm_lo_l": (0.95, 0, 0), "hand_l": (0.25, 0, 0),
         "arm_up_r": (0.05 + S(t * TAU) * 0.02, 0, 0.04), "arm_lo_r": (0.28, 0, 0)},
        {"hips": (0.035, 0, 0)}), step=4)
    arm.animation_data.action = None


def _shade(groups=None):
    """Bake ambient occlusion per face into the 'Col' attribute, times a per-face tone jitter (Godot multiplies it
    into the tint). Lids skip the bake (they live inside the skull at rest and would bake black) and get a mid value."""
    sc = bpy.context.scene
    prev = sc.render.engine
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 48
    if sc.world is None:
        sc.world = bpy.data.worlds.new("w")
    sc.world.light_settings.distance = 0.22
    meshes = [o for o in sc.objects if o.type == "MESH"]
    for o in meshes:
        o.data.color_attributes.active_color = o.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    sc.render.bake.target = "VERTEX_COLORS"
    # groups: [(targets, occluders)]: a modular set bakes each part against a plausible body only, so parts
    # that are never worn together (three torsos, eight hats) do not darken each other
    for targets, ctx in (groups or [(meshes, meshes)]):
        for o in meshes:
            o.hide_render = o not in ctx and o not in targets
        bpy.ops.object.select_all(action="DESELECT")
        for o in targets:
            o.select_set(True)
        bpy.context.view_layer.objects.active = targets[0]
        bpy.ops.object.bake(type="AO")
    for o in meshes:
        o.hide_render = False
    for o in meshes:
        rng = random.Random(o.name)
        ca = o.data.color_attributes["Col"]
        names = [m.name.split(".")[0] if m else "" for m in o.data.materials]
        for poly in o.data.polygons:
            ao = 0.55 if "Lid_" in o.name else sum(ca.data[li].color[0] for li in poly.loop_indices) / len(poly.loop_indices)
            floor = 0.92 if names and names[poly.material_index] == "white" else 0.5
            k = max(floor, 0.42 + 0.58 * ao) * rng.uniform(0.9, 1.0)
            for li in poly.loop_indices:
                ca.data[li].color = (k, k, k, 1.0)
    sc.render.engine = prev


@asset(family="characters_proto", budget=5000)
def proto_cowboy_d():
    rng = random.Random(53)
    arm = _armature(_bones())
    _torso(arm, rng)
    _arms(arm, rng)
    _legs(arm, rng)
    _head(arm, rng)
    _hat(arm, rng)
    _shade()
    _anims(arm)
    _idle(arm)
    os.makedirs(SRC, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.path.join(SRC, "proto_cowboy_d.blend")), copy=True, check_existing=False)
    return True
