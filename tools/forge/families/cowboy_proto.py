"""Character overhaul, phase 1: three prototypes of the reference cowboy (owner's style sheet,
docs/characters_proto/refs/). Intentionally ugly, awkward, raw low poly; NOT used by the game yet.

    blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models proto_cowboy_a proto_cowboy_b proto_cowboy_c

Modelling: no raw primitives. Bodies are hand-placed vertex rings (`ring` + `shell`), small solids are
convex hulls of placed points (`hull`); every vertex gets a little seeded jitter so nothing is perfectly
symmetric. Flat shading, one matte colour per material key.

Rig: the game skeleton (same bone names, rest heights compatible with seats: hips 0.92 m, shin+foot
0.5 m) plus face bones eye_l/eye_r (pupil gaze), lid_l/lid_r (lids, hidden inside the skull at rest)
and jaw (mouth opening). Body parts are smoothly weighted along their length. The 14 game actions are
shared with tools/forge/families/characters.py.

Variants: A = RAW (coarsest, blank stare), B = GOOFY (asymmetric eyes, overbite, head pushed forward),
C = WESTERN (the style sheet: poncho with chevron, vest, buckle, holster, tall boots, creased hat).
Each build also saves its .blend source to art_src/characters_proto/.
"""
import math
import os
import random
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler
from core import Part, asset, PALETTE, OUT
from .characters import _anims

for k, v in {"mouth": "3A2420", "poncho": "A9493A", "poncho_band": "E2C9A0"}.items():
    PALETTE.setdefault(k, v)

SRC = os.path.join(os.path.dirname(OUT), "..", "art_src", "characters_proto")
TAU = 2 * math.pi

# ------------------------------------------------------------------ modelling helpers


def _mi(p, m):
    if m not in p.mats:
        p.mats.append(m)
    return p.mats.index(m)


def ring(z, rx, yf, yb=None, n=10, cx=0.0, cy=0.0, zf=None, rmul=None, arc=None):
    """Points of an irregular section at height z. a = 0 faces front (+Y), a = pi/2 the character's left (+X).
    yf/yb: front/back half depth; zf(a): height offset per angle; rmul(a): radius multiplier per angle;
    arc=(a0, a1): open section from a0 to a1 (garments open at the front)."""
    yb = yf if yb is None else yb
    if arc:
        angs = [arc[0] + (arc[1] - arc[0]) * k / (n - 1) for k in range(n)]
    else:
        angs = [math.pi / n + TAU * k / n for k in range(n)]  # a flat facet faces front, no ridge on the nose line
    pts = []
    for a in angs:
        s, c = math.sin(a), math.cos(a)
        r = rmul(a) if rmul else 1.0
        pts.append((cx + rx * s * r, cy + (yf if c >= 0 else yb) * c * r, z + (zf(a) if zf else 0.0)))
    return pts


def shell(p, material, rings, mats=None, cap0=True, cap1=True, closed=True, rng=None, jit=0.0, flip=False):
    """Skins consecutive rings (same point count, or 1 point = apex) into faceted quads.
    mats: one material per span (bands: chevrons, cuffs). jit: seeded radial jitter (fraction)."""
    bm = p.bm
    vr = []
    for r in rings:
        if rng and jit and len(r) > 1:
            cx = sum(q[0] for q in r) / len(r)
            cy = sum(q[1] for q in r) / len(r)
            r = [(cx + (x - cx) * (1 + rng.uniform(-jit, jit)), cy + (y - cy) * (1 + rng.uniform(-jit, jit)), z + rng.uniform(-jit, jit) * 0.02)
                 for x, y, z in r]
        vr.append([bm.verts.new(Vector(q)) for q in r])
    n = max(len(r) for r in vr)
    mats = mats or [material] * (len(vr) - 1)
    new = []
    for span, (a, b) in enumerate(zip(vr, vr[1:])):
        mi = _mi(p, mats[min(span, len(mats) - 1)])
        for k in range(n if closed else n - 1):
            j = (k + 1) % n
            if len(a) == 1:
                vs = (a[0], b[j], b[k])
            elif len(b) == 1:
                vs = (a[k], a[j], b[0])
            else:
                vs = (a[k], a[j], b[j], b[k])
            if flip:
                vs = tuple(reversed(vs))
            f = bm.faces.new(vs)
            f.material_index = mi
            new.append(f)
    if closed:
        for ring_v, on, m in ((vr[0], cap0, mats[0]), (vr[-1], cap1, mats[-1])):
            if on and len(ring_v) > 2:
                f = bm.faces.new(ring_v)
                f.material_index = _mi(p, m)
                new.append(f)
        bmesh.ops.recalc_face_normals(bm, faces=new)
    return new


def hull(p, material, pts, rng=None, jit=0.0):
    """Convex solid through hand-placed points: noses, hands, heels, buckles, ears."""
    bm = p.bm
    vs = []
    for x, y, z in pts:
        if rng and jit:
            x, y, z = x + rng.uniform(-jit, jit), y + rng.uniform(-jit, jit), z + rng.uniform(-jit, jit)
        vs.append(bm.verts.new((x, y, z)))
    res = bmesh.ops.convex_hull(bm, input=vs)
    faces = [g for g in res["geom"] if isinstance(g, bmesh.types.BMFace)]
    for g in res.get("geom_interior", []) + res.get("geom_unused", []):
        if isinstance(g, bmesh.types.BMVert) and g.is_valid and not g.link_faces:
            bm.verts.remove(g)
    mi = _mi(p, material)
    for f in faces:
        f.material_index = mi
    bmesh.ops.recalc_face_normals(bm, faces=faces)
    return faces


def blob(p, material, center, size, rng, jit=0.05, sub=1, rot=None, keep=None):
    """Faceted irregular ball (eyeballs, pupils, lids): an icosphere with every vertex nudged.
    keep(v) -> bool drops vertices (open lids). rot: Matrix applied before translation."""
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=sub, radius=0.5)
    for v in t.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) * (1 + rng.uniform(-jit, jit))
    if keep:
        bmesh.ops.delete(t, geom=[v for v in t.verts if not keep(v.co)], context="VERTS")
    if rot:
        bmesh.ops.transform(t, matrix=rot.to_4x4(), verts=t.verts)
    bmesh.ops.translate(t, vec=Vector(center), verts=t.verts)
    mi = _mi(p, material)
    for f in t.faces:
        f.material_index = mi
    me = bpy.data.meshes.new("tmp")
    t.to_mesh(me)
    t.free()
    p.bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def mirror_x(pts, sx):
    return [(x * sx, y, z) for x, y, z in pts]


# ------------------------------------------------------------------ rig


def _bones(v):
    zc, hy = v["chin"], v["head_y"]
    b = {
        "root": ((0, 0, 0), (0, 0.2, 0), None, (0, 0, 1)),
        "hips": ((0, 0, 0.92), (0, 0, 1.02), "root", (0, -1, 0)),
        "spine": ((0, 0, 1.02), (0, 0, 1.18), "hips", (0, -1, 0)),
        "chest": ((0, 0, 1.18), (0, 0, 1.38), "spine", (0, -1, 0)),
        "neck": ((0, 0, 1.38), (0, hy * 0.6, zc), "chest", (0, -1, 0)),
        "head": ((0, hy * 0.6, zc), (0, hy, zc + 0.36), "neck", (0, -1, 0)),
        "jaw": ((0, hy * 0.7, zc + 0.09), (0, hy * 0.7 + 0.05, zc + 0.09), "head", (0, 0, 1)),
    }
    sw = v["shoulder"]
    for s, sx in (("l", 1), ("r", -1)):
        ex, ez, ed = v["eye_" + s]
        b.update({
            "arm_up_" + s: ((sw * sx, 0, 1.34), ((sw + 0.03) * sx, 0, 1.06), "chest", (0, 1, 0)),
            "arm_lo_" + s: (((sw + 0.03) * sx, 0, 1.06), ((sw + 0.045) * sx, 0, 0.8), "arm_up_" + s, (0, 1, 0)),
            "hand_" + s: (((sw + 0.045) * sx, 0, 0.8), ((sw + 0.045) * sx, 0, 0.7), "arm_lo_" + s, (0, 1, 0)),
            "leg_up_" + s: ((0.085 * sx, 0, 0.9), (0.085 * sx, 0, 0.5), "hips", (0, 1, 0)),
            "leg_lo_" + s: ((0.085 * sx, 0, 0.5), (0.085 * sx, 0, 0.1), "leg_up_" + s, (0, 1, 0)),
            "foot_" + s: ((0.085 * sx, 0, 0.1), (0.085 * sx, 0.14, 0.03), "leg_lo_" + s, (0, 0, 1)),
            "eye_" + s: ((ex * sx, v["eye_y"] + hy, ez), (ex * sx, v["eye_y"] + hy + 0.04, ez), "head", (0, 0, 1)),
            "lid_" + s: ((ex * sx, v["eye_y"] + hy, ez), (ex * sx, v["eye_y"] + hy + 0.03, ez), "head", (0, 0, 1)),
        })
    return b


def _armature(bones):
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    _col("COL_Rig").objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (h, t, parent, up) in bones.items():
        eb = data.edit_bones.new(name)
        eb.head, eb.tail = Vector(h), Vector(t)
        eb.align_roll(Vector(up))
        if parent:
            eb.parent = data.edit_bones[parent]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def _col(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
    if c.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(c)
    return c


def zblend(stops):
    """Weights along Z: stops = [(z, bone), ...] from top to bottom; linear blend between consecutive stops."""
    def f(co):
        if co.z >= stops[0][0]:
            return [(stops[0][1], 1.0)]
        for (z0, b0), (z1, b1) in zip(stops, stops[1:]):
            if co.z >= z1:
                t = (z0 - co.z) / max(z0 - z1, 1e-6)
                return [(b0, 1.0 - t), (b1, t)] if b0 != b1 else [(b0, 1.0)]
        return [(stops[-1][1], 1.0)]
    return f


def skin(p, arm, bones):
    """bones: a bone name (rigid) or f(co) -> [(bone, weight), ...]."""
    o = p.build()
    bpy.context.scene.collection.objects.unlink(o)
    _col("COL_Geo").objects.link(o)
    o.parent = arm
    mod = o.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    groups = {}
    for v in o.data.vertices:
        for bone, w in ([(bones, 1.0)] if isinstance(bones, str) else bones(v.co)):
            if w <= 1e-4:
                continue
            if bone not in groups:
                groups[bone] = o.vertex_groups.new(name=bone)
            groups[bone].add([v.index], w, "REPLACE")
    return o


# ------------------------------------------------------------------ variants

VARIANTS = {
    "a": {  # RAW: coarse rings, small dead eyes, extra-long neck, narrow drooping shoulders
        "seg": 7, "chin": 1.63, "head_scale": 1.0, "head_y": 0.0, "shoulder": 0.17, "eye_y": 0.062,
        "eye_l": (0.056, 1.63 + 0.235, 0.105), "eye_r": (0.058, 1.63 + 0.228, 0.098),
        "gaze_l": (0.0, 0.0), "gaze_r": (0.0, 0.0), "pupil": 0.011, "nose": 0.8, "ears": 1.0, "teeth": "flat",
        "outfit": ("shirt_plain", "belt"), "hat": "crude", "shirt": "7A8A99", "jit": 0.05, "seed": 11,
    },
    "b": {  # GOOFY: big mismatched eyes, pupils wandering apart, overbite, head pushed forward, jug ears
        "seg": 10, "chin": 1.58, "head_scale": 1.12, "head_y": 0.045, "shoulder": 0.185, "eye_y": 0.07,
        "eye_l": (0.068, 1.58 + 0.262, 0.15), "eye_r": (0.064, 1.58 + 0.24, 0.118),
        "gaze_l": (0.35, 0.22), "gaze_r": (-0.25, -0.18), "pupil": 0.018, "nose": 1.45, "ears": 1.5, "teeth": "overbite",
        "outfit": ("vest", "bandana", "belt"), "hat": "back", "shirt": "E3CFA8", "jit": 0.04, "seed": 23,
    },
    "c": {  # WESTERN: the style sheet
        "seg": 10, "chin": 1.585, "head_scale": 1.14, "head_y": 0.012, "shoulder": 0.19, "eye_y": 0.084,
        "eye_l": (0.064, 1.585 + 0.262, 0.138), "eye_r": (0.064, 1.585 + 0.255, 0.128),
        "gaze_l": (0.06, 0.04), "gaze_r": (0.04, 0.0), "pupil": 0.019, "nose": 1.0, "ears": 1.0, "teeth": "gap",
        "outfit": ("vest", "poncho", "belt", "holster"), "hat": "western", "shirt": "E3CFA8", "jit": 0.035, "seed": 37,
    },
}

# head sections relative to the chin: (h, rx, yf, yb, cy)
HEAD = [(0.0, 0.07, 0.075, 0.062, 0.014), (0.04, 0.082, 0.084, 0.07, 0.012), (0.08, 0.088, 0.088, 0.078, 0.01),
        (0.125, 0.084, 0.085, 0.086, 0.008), (0.17, 0.096, 0.09, 0.094, 0.006), (0.22, 0.108, 0.088, 0.1, 0.004),
        (0.265, 0.112, 0.1, 0.102, 0.0), (0.31, 0.108, 0.086, 0.1, -0.004), (0.35, 0.092, 0.068, 0.09, -0.008),
        (0.38, 0.058, 0.044, 0.06, -0.01)]


def _head(arm, v, rng):
    n, zc, k, hy = v["seg"], v["chin"], v["head_scale"], v["head_y"]
    p = Part("SM_Head")
    rings = []
    for z, r in ((1.34, 0.062), (1.42, 0.06), (1.5, 0.059)):  # thin long neck, leaning forward with head_y
        t = (z - 1.34) / (zc - 1.34)
        rings.append(ring(z, r, r, r * 1.05, n, cy=hy * 0.6 * t * t))
    rings.append(ring(zc - 0.05, 0.064, 0.066, 0.068, n, cy=hy * 0.55 + 0.004))
    for h, rx, yf, yb, cy in HEAD:
        rings.append(ring(zc + h * k, rx * k, yf * k, yb * k, n, cy=hy + cy))
    rings.append([(0, hy - 0.012, zc + 0.395 * k)])
    shell(p, "skin", rings, cap0=True, rng=rng, jit=v["jit"])
    # angular nose: a wedge growing out of the face plane
    s = v["nose"]
    front = hy + 0.086 * k
    hull(p, "skin", [(0, front - 0.004, zc + 0.205 * k), (-0.017 * s, front - 0.006, zc + 0.15 * k), (0.017 * s, front - 0.006, zc + 0.15 * k),
                     (0.003, front + 0.03 * s, zc + 0.148 * k), (0, front + 0.006, zc + 0.138 * k), (0, front - 0.012, zc + 0.17 * k)], rng, 0.002)
    # ears: small flat wedges
    e = v["ears"]
    for sx in (-1, 1):
        x0 = 0.098 * k
        hull(p, "skin", mirror_x([(x0, hy - 0.004, zc + 0.215 * k), (x0, hy + 0.012, zc + 0.18 * k), (x0, hy - 0.022, zc + 0.172 * k),
                                  (x0 + 0.022 * e, hy - 0.012, zc + 0.212 * k), (x0 + 0.02 * e, hy - 0.002, zc + 0.178 * k),
                                  (x0 + 0.016 * e, hy - 0.026, zc + 0.18 * k)], sx), rng, 0.002)
    # mouth: dark slot set into the face, upper teeth fixed to the skull
    mz, mf = zc + 0.08 * k, hy + 0.01 + 0.088 * k * math.cos(math.pi / n)
    w = 0.036 * k
    hull(p, "mouth", [(-w, mf - 0.02, mz - 0.03), (w, mf - 0.02, mz - 0.03), (-w, mf - 0.02, mz + 0.014), (w, mf - 0.02, mz + 0.014),
                      (-w * 0.95, mf + 0.0006, mz - 0.03), (w, mf + 0.0006, mz - 0.028), (-w, mf + 0.0006, mz + 0.012), (w * 0.9, mf + 0.0006, mz + 0.014)])
    if v["teeth"] == "overbite":
        hull(p, "white", [(-0.026, mf - 0.004, mz + 0.012), (0.024, mf - 0.004, mz + 0.012), (-0.024, mf + 0.012, mz - 0.012),
                          (0.022, mf + 0.012, mz - 0.01), (-0.026, mf + 0.004, mz + 0.012), (0.024, mf + 0.004, mz + 0.012),
                          (-0.024, mf + 0.006, mz - 0.014), (0.022, mf + 0.006, mz - 0.012)])
    else:
        tw = 0.03 if v["teeth"] == "gap" else 0.026
        hull(p, "white", [(-tw, mf - 0.002, mz + 0.01), (tw, mf - 0.002, mz + 0.01), (-tw, mf - 0.002, mz + 0.001), (tw, mf - 0.002, mz + 0.002),
                          (-tw, mf + 0.0028, mz + 0.01), (tw, mf + 0.0028, mz + 0.01), (-tw, mf + 0.0028, mz + 0.001), (tw * 0.95, mf + 0.0028, mz + 0.002)])
    skin(p, arm, zblend([(zc + 0.02, "head"), (zc - 0.06, "neck"), (1.4, "neck"), (1.36, "chest")]))
    # jaw: a thin lower lip plate with the lower teeth, in front of the lower half of the slot
    p = Part("SM_Jaw")
    hull(p, "skin", [(-w - 0.002, mf - 0.004, mz - 0.032), (w + 0.002, mf - 0.004, mz - 0.032), (-w - 0.002, mf - 0.004, mz - 0.003),
                     (w + 0.002, mf - 0.004, mz - 0.003), (-w - 0.002, mf + 0.0019, mz - 0.032), (w + 0.002, mf + 0.0019, mz - 0.032),
                     (-w - 0.002, mf + 0.0019, mz - 0.004), (w + 0.002, mf + 0.0019, mz - 0.004)])
    if v["teeth"] != "flat":
        hull(p, "white", [(-0.024, mf + 0.001, mz - 0.003), (0.024, mf + 0.001, mz - 0.003), (-0.024, mf + 0.001, mz + 0.001),
                          (0.022, mf + 0.001, mz + 0.0012), (-0.024, mf + 0.0052, mz - 0.003), (0.024, mf + 0.0052, mz - 0.003),
                          (-0.024, mf + 0.0052, mz + 0.001), (0.022, mf + 0.0052, mz + 0.0012)])
    skin(p, arm, "jaw")
    # eyes: irregular faceted balls, half sunk under the brow; pupils on their own eye bone
    for s, sx in (("l", 1), ("r", -1)):
        ex, ez, d = v["eye_" + s]
        c = Vector((ex * sx, v["eye_y"] + hy, ez))
        p = Part("SM_Eye_" + s.upper())
        blob(p, "white", c, (d, d * 0.92, d * 1.03), rng, 0.035, sub=2)  # round silhouette, facets still visible
        gx, gz = v["gaze_" + s]
        g = Vector((gx * sx, 1.0, gz)).normalized()
        q = Vector((0, 1, 0)).rotation_difference(g).to_matrix()
        pd = v["pupil"]
        blob(p, "eyes", c + g * d * 0.47, (pd, pd * 0.35, pd * 1.05), rng, 0.08, rot=q)
        skin(p, arm, "eye_" + s)
        p = Part("SM_Lid_" + s.upper())  # upper lid, folded back inside the skull at rest
        blob(p, "skin", (0, 0, 0), (d * 1.1, d * 1.08, d * 1.1), rng, 0.03, keep=lambda co: co.z > -0.004,
             rot=Matrix.Rotation(math.radians(118), 3, "X"))
        bmesh.ops.translate(p.bm, vec=c, verts=p.bm.verts)
        skin(p, arm, "lid_" + s)


def _hair(arm, v, rng):
    zc, k, hy = v["chin"], v["head_scale"], v["head_y"]
    p = Part("SM_Hair")
    zb = zc + 0.25 * k
    hull(p, "hair", [(-0.09 * k, hy - 0.06, zb), (0.09 * k, hy - 0.06, zb), (-0.1 * k, hy - 0.095, zb + 0.07), (0.1 * k, hy - 0.095, zb + 0.07),
                     (-0.07 * k, hy - 0.106, zb - 0.02), (0.075 * k, hy - 0.104, zb - 0.025), (0, hy - 0.112, zb + 0.04),
                     (-0.11 * k, hy - 0.03, zb + 0.07), (0.11 * k, hy - 0.03, zb + 0.07)], rng, 0.004)
    for sx in (-1, 1):  # sideburn tufts
        hull(p, "hair", mirror_x([(0.104 * k, hy + 0.02, zb + 0.05), (0.104 * k, hy + 0.02, zb - 0.01), (0.112 * k, hy - 0.01, zb + 0.06),
                                  (0.11 * k, hy - 0.02, zb - 0.02), (0.096 * k, hy - 0.02, zb + 0.03)], sx), rng, 0.003)
    if v["hat"] == "back":  # tuft sticking out of the pushed-back hat
        f = hy + 0.095 * k
        hull(p, "hair", [(-0.075, f - 0.03, zc + 0.36 * k), (0.07, f - 0.03, zc + 0.36 * k), (-0.07, f + 0.004, zc + 0.33 * k),
                         (0.065, f + 0.002, zc + 0.335 * k), (-0.02, f + 0.012, zc + 0.3 * k), (0.03, f + 0.008, zc + 0.295 * k),
                         (0.0, f - 0.02, zc + 0.38 * k)], rng, 0.005)  # greasy fringe under the pushed-back hat
    skin(p, arm, "head")


def _hat(arm, v, rng):
    zc, k, hy = v["chin"], v["head_scale"], v["head_y"]
    style = v["hat"]
    p = Part("SM_Hat")
    zb = zc + 0.305 * k
    n = 8 if style == "crude" else 14
    rx_i, ry_i = 0.122 * k, 0.132 * k
    if style == "crude":
        rx_o, ry_o, curl, dip, t = 0.21, 0.22, 0.012, 0.0, 0.014
    elif style == "back":
        rx_o, ry_o, curl, dip, t = 0.22, 0.24, 0.05, 0.012, 0.012
    else:
        rx_o, ry_o, curl, dip, t = 0.27, 0.29, 0.06, 0.02, 0.012
    rx_o, ry_o = rx_o * k, ry_o * k
    jr = [1 + rng.uniform(-0.05, 0.05) for _ in range(n)]
    rm = lambda a: jr[int(round((a - math.pi / n) / TAU * n)) % n]
    zf_o = lambda a: curl * abs(math.sin(a)) ** 1.6 - dip * max(0.0, math.cos(a)) ** 2 + dip * 0.6 * max(0.0, -math.cos(a)) ** 2
    zf_i = lambda a: zf_o(a) * 0.25
    ib = ring(zb - t, rx_i, ry_i, n=n, cy=hy - 0.004, zf=zf_i)
    ob = ring(zb - t, rx_o, ry_o, n=n, cy=hy - 0.004, zf=lambda a: zf_o(a) - 0.002, rmul=rm)
    ot = ring(zb, rx_o, ry_o, n=n, cy=hy - 0.004, zf=zf_o, rmul=rm)
    it = ring(zb, rx_i, ry_i, n=n, cy=hy - 0.004, zf=zf_i)
    shell(p, "hat", [ib, ob, ot, it, ib], cap0=False, cap1=False)
    # crown: tapering, pinched at the front, creased on top
    m = 10 if style != "crude" else 8
    pinch = (lambda a: 1.0 - 0.16 * max(0.0, math.cos(a)) * abs(math.sin(a)) * 2) if style != "crude" else None
    hgt = {"crude": 0.12, "back": 0.15, "western": 0.165}[style]
    cr = [ring(zb - 0.005, rx_i, ry_i, n=m, cy=hy - 0.004),
          ring(zb + hgt * 0.45, rx_i * 0.98, ry_i * 0.97, n=m, cy=hy - 0.006),
          ring(zb + hgt * 0.8, rx_i * 0.92, ry_i * 0.93, n=m, cy=hy - 0.008, rmul=pinch),
          ring(zb + hgt, rx_i * 0.8, ry_i * 0.86, n=m, cy=hy - 0.01, rmul=pinch, zf=lambda a: -0.014 * max(0.0, math.cos(a)))]
    if style != "crude":
        cr.append(ring(zb + hgt - 0.035, rx_i * 0.22, ry_i * 0.68, n=m, cy=hy - 0.012))  # the crease valley
    shell(p, "hat", cr, cap0=False, rng=rng, jit=0.025)
    shell(p, "leather", [ring(zb + 0.002, rx_i * 1.025, ry_i * 1.025, n=m, cy=hy - 0.004),
                         ring(zb + 0.03, rx_i * 1.02, ry_i * 1.02, n=m, cy=hy - 0.005)], cap0=False, cap1=False)
    tilt = {"crude": (0.03, 0.0, 0.05), "back": (0.3, 0.08, 0.0), "western": (0.13, -0.05, 0.03)}[style]
    piv = Vector((0, hy, zb))
    bmesh.ops.rotate(p.bm, cent=piv, matrix=Euler(tilt).to_matrix(), verts=p.bm.verts)
    if style == "back":
        bmesh.ops.translate(p.bm, vec=(0, -0.035, 0.025), verts=p.bm.verts)
    skin(p, arm, "head")


def _torso(arm, v, rng):
    sw = v["shoulder"]
    body = zblend([(1.24, "chest"), (1.12, "spine"), (1.06, "spine"), (0.98, "hips")])
    p = Part("SM_Torso")
    droop = lambda a: -0.05 * abs(math.sin(a)) ** 1.5
    shell(p, "shirt", [ring(0.9, 0.13, 0.08, 0.08), ring(1.0, 0.128, 0.078, 0.076), ring(1.1, 0.138, 0.086, 0.08),
                       ring(1.22, 0.15, 0.095, 0.085), ring(1.32, 0.152, 0.09, 0.08), ring(1.4, sw - 0.02, 0.08, 0.075, zf=droop),
                       ring(1.43, 0.074, 0.07, 0.072)], rng=rng, jit=0.03, cap0=True, cap1=True)
    hull(p, "shirt", [(-0.05, 0.05, 1.43), (0.05, 0.05, 1.43), (0, 0.075, 1.38), (-0.07, 0.02, 1.45), (0.07, 0.02, 1.45),
                      (-0.04, 0.06, 1.4), (0.04, 0.06, 1.4)], rng, 0.003)  # collar
    skin(p, arm, body)
    p = Part("SM_Pelvis")
    shell(p, "pants", [ring(1.0, 0.138, 0.086, 0.086), ring(0.9, 0.14, 0.088, 0.09), ring(0.85, 0.12, 0.078, 0.082),
                       ring(0.81, 0.05, 0.05, 0.05)], rng=rng, jit=0.03)
    skin(p, arm, "hips")
    outfit = v["outfit"]
    if "belt" in outfit:
        p = Part("SM_Belt")
        shell(p, "leather", [ring(0.93, 0.146, 0.093, 0.094, n=12), ring(0.972, 0.145, 0.092, 0.093, n=12)], rng=rng, jit=0.01, cap0=False, cap1=False)
        f = 0.094
        hull(p, "brass", [(-0.03, f - 0.004, 0.928), (0.031, f - 0.004, 0.927), (-0.03, f - 0.004, 0.976), (0.03, f - 0.004, 0.977),
                          (-0.03, f + 0.008, 0.928), (0.031, f + 0.008, 0.927), (-0.03, f + 0.008, 0.976), (0.03, f + 0.008, 0.977)])
        hull(p, "leather", [(-0.017, f + 0.007, 0.94), (0.018, f + 0.007, 0.94), (-0.017, f + 0.007, 0.964), (0.018, f + 0.007, 0.964),
                            (-0.017, f + 0.0105, 0.94), (0.018, f + 0.0105, 0.94), (-0.017, f + 0.0105, 0.964), (0.018, f + 0.0105, 0.964)])
        skin(p, arm, "hips")
    if "holster" in outfit:
        p = Part("SM_Holster")
        hull(p, "leather", [(-0.148, -0.005, 0.95), (-0.148, 0.05, 0.95), (-0.18, -0.005, 0.95), (-0.18, 0.05, 0.95),
                            (-0.158, 0.006, 0.76), (-0.158, 0.04, 0.755), (-0.182, 0.006, 0.77), (-0.182, 0.04, 0.765)], rng, 0.002)
        hull(p, "iron", [(-0.155, 0.012, 0.95), (-0.155, 0.042, 0.95), (-0.175, 0.012, 0.95), (-0.175, 0.042, 0.95),
                         (-0.158, -0.004, 1.0), (-0.158, 0.02, 1.004), (-0.172, -0.004, 1.0), (-0.172, 0.02, 1.004)], rng, 0.001)
        skin(p, arm, "hips")
    if "vest" in outfit:
        p = Part("SM_Vest")
        rs = []
        for z, rx, yf, yb, a0 in ((0.95, 0.142, 0.091, 0.09, 0.42), (1.08, 0.147, 0.094, 0.088, 0.5),
                                  (1.2, 0.16, 0.103, 0.093, 0.62), (1.31, 0.162, 0.098, 0.088, 0.75)):
            rs.append(ring(z, rx, yf, yb, n=13, arc=(a0, TAU - a0)))
        shell(p, "vest", rs, closed=False)
        shell(p, "vest", rs, closed=False, flip=True)  # open garment: both sides, the inside shows at the front
        skin(p, arm, body)
    if "bandana" in outfit:
        p = Part("SM_Bandana")
        shell(p, "accent", [ring(1.39, 0.07, 0.066, 0.068, n=10), ring(1.43, 0.064, 0.062, 0.064, n=10)], rng=rng, jit=0.03, cap0=False, cap1=False)
        hull(p, "accent", [(-0.06, 0.06, 1.4), (0.06, 0.06, 1.4), (0.0, 0.085, 1.31), (-0.05, 0.07, 1.39), (0.05, 0.07, 1.39),
                           (0.004, 0.094, 1.33)], rng, 0.003)
        skin(p, arm, "chest")
    if "poncho" in outfit:
        p = Part("SM_Poncho")
        n = 16
        vee = lambda a: 0.13 * min(abs(math.remainder(a, TAU)), math.pi - abs(math.remainder(a, TAU))) / (math.pi / 2)
        jag = lambda a: -0.035 * (int(round((a - math.pi / n) / TAU * n)) % 2)
        shell(p, "poncho", [ring(1.465, 0.07, 0.068, 0.072, n=n),
                            ring(1.4, sw + 0.075, 0.15, 0.14, n=n, zf=lambda a: -0.03 * math.cos(a) ** 2),
                            ring(1.27, sw + 0.105, 0.175, 0.165, n=n),
                            ring(1.1, sw + 0.135, 0.195, 0.185, n=n, zf=vee),
                            ring(1.045, sw + 0.145, 0.2, 0.19, n=n, zf=vee),
                            ring(0.99, sw + 0.158, 0.21, 0.198, n=n, zf=lambda a: vee(a) + jag(a))],
              mats=["poncho", "poncho", "poncho", "poncho_band", "poncho"], cap0=False, cap1=False, rng=rng, jit=0.025)
        skin(p, arm, "chest")


def _arms(arm, v, rng):
    sw = v["shoulder"]
    for s, sx in (("l", 1), ("r", -1)):
        x = lambda d: (sw + d) * sx
        p = Part("SM_Arm_" + s.upper())
        shell(p, "shirt", [ring(1.372, 0.036, 0.036, 0.034, n=8, cx=x(-0.008)),
                           ring(1.35, 0.052, 0.054, 0.05, n=8, cx=x(0.0)),
                           ring(1.25, 0.046, 0.046, 0.045, n=8, cx=x(0.01)),
                           ring(1.12, 0.042, 0.042, 0.044, n=8, cx=x(0.025)),
                           ring(1.06, 0.043, 0.04, 0.05, n=8, cx=x(0.03), cy=-0.003),  # elbow point
                           ring(0.98, 0.043, 0.045, 0.042, n=8, cx=x(0.036), cy=0.004),
                           ring(0.865, 0.036, 0.038, 0.036, n=8, cx=x(0.043)),
                           ring(0.85, 0.043, 0.045, 0.043, n=8, cx=x(0.044)),  # rolled cuff
                           ring(0.805, 0.041, 0.043, 0.041, n=8, cx=x(0.045))],
              rng=rng, jit=0.04)
        skin(p, arm, zblend([(1.1, "arm_up_" + s), (1.03, "arm_lo_" + s), (0.83, "arm_lo_" + s), (0.8, "hand_" + s)]))
        # hand: palm, two finger blocks curled toward the leg, a thumb (local lx: + = away from the body)
        hx, hz = (sw + 0.045), 0.8
        P = lambda pts: [((hx + lx * 1.4) * sx, y * 1.4, hz + z * 1.3) for lx, y, z in pts]  # big awkward hands
        p = Part("SM_Hand_" + s.upper())
        hull(p, "skin", P([(-0.017, -0.024, 0.0), (0.015, -0.024, 0.0), (-0.017, 0.033, -0.004), (0.015, 0.033, -0.004),
                           (-0.02, -0.03, -0.072), (0.018, -0.03, -0.068), (-0.02, 0.042, -0.076), (0.018, 0.042, -0.07)]), rng, 0.002)
        hull(p, "skin", P([(-0.02, 0.006, -0.074), (0.018, 0.006, -0.07), (-0.02, 0.042, -0.077), (0.018, 0.042, -0.072),
                           (-0.036, 0.008, -0.12), (-0.006, 0.008, -0.124), (-0.036, 0.04, -0.118), (-0.006, 0.04, -0.122)]), rng, 0.002)
        hull(p, "skin", P([(-0.02, -0.03, -0.072), (0.018, -0.03, -0.068), (-0.02, 0.002, -0.074), (0.018, 0.002, -0.07),
                           (-0.033, -0.028, -0.11), (-0.006, -0.028, -0.113), (-0.033, 0.0, -0.114), (-0.006, 0.0, -0.117)]), rng, 0.002)
        hull(p, "skin", P([(-0.018, 0.028, -0.012), (-0.004, 0.04, -0.014), (-0.016, 0.04, -0.042), (-0.031, 0.058, -0.062),
                           (-0.022, 0.062, -0.058), (-0.03, 0.052, -0.068)]), rng, 0.0015)
        skin(p, arm, "hand_" + s)


def _legs(arm, v, rng):
    for s, sx in (("l", 1), ("r", -1)):
        cx = 0.085 * sx
        p = Part("SM_Leg_" + s.upper())
        shell(p, "pants", [ring(0.93, 0.066, 0.07, 0.07, n=8, cx=cx), ring(0.76, 0.06, 0.066, 0.062, n=8, cx=cx),
                           ring(0.58, 0.05, 0.055, 0.05, n=8, cx=cx), ring(0.52, 0.05, 0.06, 0.049, n=8, cx=cx),  # knee
                           ring(0.44, 0.046, 0.05, 0.046, n=8, cx=cx)], rng=rng, jit=0.04)
        skin(p, arm, zblend([(0.56, "leg_up_" + s), (0.48, "leg_lo_" + s)]))
        p = Part("SM_Boot_" + s.upper())
        shell(p, "boots", [ring(0.51, 0.07, 0.078, 0.07, n=8, cx=cx, zf=lambda a: 0.025 * math.cos(a)),
                           ring(0.37, 0.056, 0.062, 0.06, n=8, cx=cx),
                           ring(0.17, 0.049, 0.058, 0.054, n=8, cx=cx),
                           ring(0.1, 0.052, 0.062, 0.058, n=8, cx=cx)], cap0=False, rng=rng, jit=0.03)
        skin(p, arm, "leg_lo_" + s)
        p = Part("SM_Foot_" + s.upper())
        hull(p, "boots", mirror_x([(0.04, -0.062, 0.035), (0.13, -0.062, 0.035), (0.04, -0.06, 0.13), (0.13, -0.06, 0.13),
                                   (0.033, 0.02, 0.02), (0.137, 0.02, 0.02), (0.035, 0.03, 0.12), (0.135, 0.03, 0.12),
                                   (0.05, 0.12, 0.015), (0.122, 0.12, 0.015), (0.06, 0.12, 0.07), (0.115, 0.12, 0.07),
                                   (0.075, 0.21, 0.02), (0.094, 0.215, 0.022), (0.083, 0.215, 0.042)], sx), rng, 0.003)
        hull(p, "leather", mirror_x([(0.05, -0.066, 0.0), (0.12, -0.066, 0.0), (0.05, -0.012, 0.0), (0.12, -0.012, 0.0),
                                     (0.048, -0.064, 0.04), (0.122, -0.064, 0.04), (0.048, -0.01, 0.036), (0.122, -0.01, 0.036)], sx), rng, 0.002)  # heel
        skin(p, arm, "foot_" + s)


def _proto(key):
    v = VARIANTS[key]
    rng = random.Random(v["seed"])
    arm = _armature(_bones(v))
    _torso(arm, v, rng)
    _arms(arm, v, rng)
    _legs(arm, v, rng)
    _head(arm, v, rng)
    _hair(arm, v, rng)
    _hat(arm, v, rng)
    _anims(arm)
    os.makedirs(SRC, exist_ok=True)
    gd = os.path.join(SRC, ".gdignore")
    if not os.path.exists(gd):
        open(gd, "w").close()
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(os.path.join(SRC, "proto_cowboy_%s.blend" % key)), copy=True, check_existing=False)
    return True


@asset(family="characters_proto", budget=4000)
def proto_cowboy_a():
    return _proto("a")


@asset(family="characters_proto", budget=4000)
def proto_cowboy_b():
    return _proto("b")


@asset(family="characters_proto", budget=4000)
def proto_cowboy_c():
    return _proto("c")
