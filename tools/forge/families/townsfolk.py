"""Modular townsfolk in the validated prototype-D style (ugly chunky low poly, owner's style sheet).
Replaces the old townsfolk of tools/forge/families/characters.py (kept there as reference, no longer exported).

    blender -b --factory-startup --python tools/blender/generate_assets.py -- assets/models townsfolk

`townsfolk.glb` holds every variant as a separate skinned mesh; Godot (CharacterVisual) keeps the parts of one
look (Archetypes.roll), frees the rest and merges what is left into one vertex-coloured mesh.

Parts (Godot node names):
  always   Head Jaw Eye_L/R Lid_L/R Arm_L/R Hand_L/R Leg_L/R Boot_L/R Foot_L/R, Nose_<Round|Long|Big>
  body     Torso_<Slim|Medium|Large> (shirt, pants, belt), Vest_<m>, Jacket_<m>, Apron_<m>, Overalls_<m>, Skirt, Poncho
  head     Hair_<Short|Long|Bun|Slick>, Beard_<Full|Goatee|Chops>, Mustache_<Walrus|Handlebar|Thin>,
           Hat_<Cowboy|Sheriff|Bowler|Top|Straw|Cap|Miner|Bonnet|Headband>
  acc      Acc_<Star|Glasses|Bowtie|Scarf|Satchel|Watch|Holster|Collar>
  special  Hair_Crop, Acc_Lapels (satin peak lapels for Jacket_Slim), Acc_Horns: Mr. Brimstone (_brimstone)
Material keys (tinted per look): skin shirt sleeve pants boots vest jacket hat hair beard accent poncho poncho_band,
plus fixed white eyes mouth leather brass gold iron cream hay cloth_red lamp_glow.

Skeleton: the game bones plus face bones (eye_l/r, lid_l/r, jaw) driven by scripts/npc/face_rig.gd.
Down-pointing limb bones: +X swings forward; +Z swings toward the character's right (outward for the right arm).
Spine/neck/head bones: +X leans back, +Y turns left, +Z tilts toward the character's right. Hips location x = left.
Animations are rebuilt here (_anims): contrapposto idle, walk with pelvis sway/twist, counter-rotating shoulders,
lagging elbows and a steadied head; gestures keep the hands clear of the poncho, whose shoulders follow the arms.
"""
import math
import random
import bpy
from mathutils import Vector, Euler
from core import Part, asset, PALETTE
from .cowboy_proto import shell, hull, blob, mirror_x, zblend, skin, _armature
from .cowboy_ref import (sec, _bones, _head, _hat, _arms, _legs, _poncho, _shade, drape_weights,
                         SW, HEAD, MOUTH_Z, EYE, EYE_Y, TOP)
from .characters import _action, S

TAU = 2 * math.pi
for k, v in {"mouth": "3A2420", "poncho": "A9493A", "poncho_band": "E2C9A0", "sleeve": "EFE3C8", "cream": "E8DCC0"}.items():
    PALETTE.setdefault(k, v)

MORPHS = {"Slim": (0.9, 0.0), "Medium": (1.0, 0.012), "Large": (1.12, 0.06)}  # width scale, belly


def bump(z, c=1.04, r=0.17):
    return max(0.0, 1.0 - abs(z - c) / r)


def body_weights(co):
    """Torso garments: chest/spine/hips along z; the shoulder caps follow the upper arms so sleeves never poke out."""
    w = zblend([(1.26, "chest"), (1.14, "spine"), (1.06, "spine"), (0.98, "hips")])(co)
    a = min(1.0, max(0.0, (abs(co.x) - 0.15) / 0.07)) * min(1.0, max(0.0, (co.z - 1.3) / 0.1)) * 0.55
    if a <= 0.0:
        return w
    return [(b, x * (1.0 - a)) for b, x in w] + [("arm_up_" + ("l" if co.x > 0 else "r"), a)]


def front(rx, yf, belly, z):
    return yf + belly * bump(z)


# ------------------------------------------------------------------ body variants


def _torsos(arm, rng):
    droop = lambda a: -0.06 * abs(math.sin(a)) ** 1.5
    for m, (w, belly) in MORPHS.items():
        p = Part("Torso_" + m)
        rows = [(0.86, 0.168, 0.11, 0.108), (0.98, 0.172, 0.112, 0.104), (1.1, 0.178, 0.118, 0.102),
                (1.23, 0.192, 0.126, 0.106), (1.34, 0.2, 0.12, 0.1)]
        rs = [sec(z, rx * w, front(rx, yf, belly, z), yb + belly * 0.3 * bump(z), n=10, rng=rng, aj=0.14) for z, rx, yf, yb in rows]
        rs += [sec(1.42, SW + 0.01, 0.1, 0.09, n=10, zf=droop), sec(1.45, 0.082, 0.08, 0.076, n=10)]
        shell(p, "shirt", rs, rng=rng, jit=0.025)
        shell(p, "pants", [sec(1.0, 0.18 * w, 0.114 + belly * 0.8, 0.112, n=10), sec(0.9, 0.184 * w, 0.118 + belly * 0.4, 0.118, n=10),
                           sec(0.84, 0.165 * w, 0.104 + belly * 0.2, 0.108, n=10), sec(0.8, 0.07, 0.06, 0.06, n=10)], rng=rng, jit=0.03)
        bf = 0.122 + belly * 0.62
        shell(p, "leather", [sec(0.905, 0.19 * w + 0.004, bf, 0.12, n=12), sec(0.975, 0.188 * w + 0.004, bf + belly * 0.1, 0.119, n=12)],
              cap0=False, cap1=False)
        f = bf + 0.003
        hull(p, "brass", [(-0.04, f - 0.006, 0.902), (0.041, f - 0.006, 0.901), (-0.04, f - 0.006, 0.978), (0.04, f - 0.006, 0.979),
                          (-0.04, f + 0.009, 0.902), (0.041, f + 0.009, 0.901), (-0.04, f + 0.009, 0.978), (0.04, f + 0.009, 0.979)])
        hull(p, "leather", [(-0.024, f + 0.008, 0.917), (0.025, f + 0.008, 0.917), (-0.024, f + 0.008, 0.963), (0.025, f + 0.008, 0.963),
                            (-0.024, f + 0.012, 0.917), (0.025, f + 0.012, 0.917), (-0.024, f + 0.012, 0.963), (0.025, f + 0.012, 0.963)])
        skin(p, arm, body_weights)
        _open_garment(arm, rng, "Vest_" + m, "vest", w, belly, [(0.93, 0.5), (1.08, 0.56), (1.22, 0.7), (1.36, 0.86)], 0.012)
        _open_garment(arm, rng, "Jacket_" + m, "jacket", w, belly,
                      [(0.74, 0.34), (0.86, 0.36), (1.0, 0.42), (1.14, 0.5), (1.28, 0.62), (1.4, 0.8)], 0.026, flare=0.035)
        # apron: a stiff front panel from the chest to the knees, bib narrower
        p = Part("Apron_" + m)
        rs = []
        for z, half in ((1.3, 0.55), (1.12, 0.75), (0.98, 0.95), (0.8, 1.05), (0.6, 1.1)):
            rx, yf = 0.19 * w + 0.016 + (0.02 if z < 0.9 else 0.0), 0.128 + belly * bump(z) + 0.014 + (0.03 if z < 0.9 else 0.0)
            rs.append([(rx * math.sin(a), yf * math.cos(a), z) for a in [-half + 2 * half * i / 5 for i in range(6)]])
        shell(p, "cream", rs, closed=False)
        shell(p, "cream", rs, closed=False, flip=True)
        skin(p, arm, body_weights)
        # overalls: bib, straps over the shoulders, brass buttons
        p = Part("Overalls_" + m)
        rs = []
        for z, half in ((1.27, 0.42), (1.12, 0.5), (0.98, 0.62)):
            rx, yf = 0.19 * w + 0.01, 0.128 + belly * bump(z) + 0.008
            rs.append([(rx * math.sin(a), yf * math.cos(a), z) for a in [-half + 2 * half * i / 4 for i in range(5)]])
        shell(p, "pants", rs, closed=False)
        shell(p, "pants", rs, closed=False, flip=True)
        for sx in (-1, 1):
            hull(p, "pants", mirror_x([(0.06, 0.13, 1.27), (0.1, 0.13, 1.27), (0.08, 0.13, 1.25), (0.11, 0.06, 1.43),
                                       (0.15, 0.06, 1.43), (0.12, -0.1, 1.38), (0.16, -0.1, 1.38), (0.12, -0.11, 1.1), (0.16, -0.11, 1.1)], sx))
            hull(p, "brass", mirror_x([(0.07, 0.135, 1.245), (0.09, 0.135, 1.245), (0.07, 0.15, 1.245), (0.09, 0.15, 1.245),
                                       (0.07, 0.135, 1.265), (0.09, 0.135, 1.265), (0.07, 0.15, 1.265), (0.09, 0.15, 1.265)], sx))
        skin(p, arm, body_weights)
    p = Part("Skirt")  # long and stiff, hides the legs; follows the hips
    shell(p, "pants", [sec(1.0, 0.2, 0.135, 0.13, n=12), sec(0.86, 0.24, 0.17, 0.165, n=12, rng=rng, aj=0.1),
                       sec(0.5, 0.31, 0.24, 0.23, n=12, rng=rng, aj=0.1), sec(0.14, 0.36, 0.28, 0.27, n=12, zf=lambda a: 0.015 * math.sin(3 * a))],
          cap0=True, cap1=False, rng=rng, jit=0.03)
    skin(p, arm, zblend([(1.0, "hips")]))
    _poncho(arm, rng, "Poncho")


def _open_garment(arm, rng, name, mat, w, belly, rows, grow, flare=0.0):
    """Vest / jacket: open at the front (rows: z, half-opening angle), both faces so the inside shows."""
    p = Part(name)
    droop = lambda a: -0.05 * abs(math.sin(a)) ** 1.5
    rs = []
    for z, a0 in rows:
        rx = max(0.17, 0.19 + 0.012 * (z - 0.9) / 0.5) * w + grow + flare * max(0.0, 0.9 - z) / 0.16
        yf = 0.12 + 0.01 * bump(z, 1.22, 0.2) + belly * bump(z) + grow + flare * max(0.0, 0.9 - z) / 0.16
        r = sec(z, rx, yf, 0.104 + grow + belly * 0.3 * bump(z), n=14)
        r = sorted([q for q in r if abs(math.atan2(q[0], q[1])) > a0], key=lambda q: math.atan2(q[0], q[1]) % TAU)
        rs.append(r)
    if rows[-1][0] >= 1.4:  # jackets close over the shoulders
        top = sorted([q for q in sec(1.44, SW + 0.03, 0.108, 0.098, n=14, zf=droop) if abs(math.atan2(q[0], q[1])) > 0.9],
                     key=lambda q: math.atan2(q[0], q[1]) % TAU)
        rs.append(top)
    k = min(len(r) for r in rs)
    rs = [r[(len(r) - k) // 2:(len(r) - k) // 2 + k] for r in rs]
    shell(p, mat, rs, closed=False, rng=rng, jit=0.015)
    shell(p, mat, rs, closed=False, flip=True)
    skin(p, arm, body_weights)


# ------------------------------------------------------------------ head variants

HEAD_W = zblend([(1.66, "head"), (1.58, "neck"), (1.44, "neck"), (1.39, "chest")])


def _surface(tree, x, z, side=None):
    """Point on the head tube: ray from the front (or from the side, side = +1/-1)."""
    if side:
        hit = tree.ray_cast(Vector((0.4 * side, 0.0 + x, z)), Vector((-side, 0, 0)))[0]
    else:
        hit = tree.ray_cast(Vector((x, 0.4, z)), Vector((0, -1, 0)))[0]
    return hit


def _patch(p, tree, mat, xs, zs, out, depth, side=None, rng=None):
    """Convex hull hugging the head surface: xs (or ys for side patches) x zs grid, out = thickness."""
    pts = []
    for x in xs:
        for z in zs:
            h = _surface(tree, x, z, side)
            if h is None:
                continue
            n = Vector((side, 0, 0)) if side else Vector((0, 1, 0))
            o = out(x, z) if callable(out) else out
            pts += [tuple(h + n * o), tuple(h - n * depth)]
    hull(p, mat, pts, rng, 0.002 if rng else 0.0)


def _heads(arm, rng):
    tree = _head(arm, rng, pre="", nose=False)
    f = 0.118
    noses = {"Round": [(0.0, f - 0.01, 1.74), (-0.022, f - 0.006, 1.69), (0.022, f - 0.006, 1.69), (0.0, f + 0.03, 1.7),
                       (-0.012, f + 0.024, 1.68), (0.012, f + 0.024, 1.68), (0.0, f + 0.01, 1.672), (0.0, f + 0.026, 1.716)],
             "Long": [(0.0, f - 0.012, 1.75), (-0.014, f - 0.008, 1.68), (0.015, f - 0.008, 1.682), (0.002, f + 0.04, 1.672),
                      (0.0, f + 0.006, 1.664), (0.0, f - 0.012, 1.72)],
             "Big": [(0.0, f - 0.012, 1.75), (-0.03, f - 0.006, 1.68), (0.03, f - 0.006, 1.682), (0.0, f + 0.045, 1.695),
                     (-0.02, f + 0.03, 1.668), (0.02, f + 0.03, 1.668), (0.0, f + 0.012, 1.66), (0.0, f + 0.035, 1.73)]}
    for name, pts in noses.items():
        p = Part("Nose_" + name)
        hull(p, "skin", pts, rng, 0.002)
        skin(p, arm, "head")
    # hair: a cap over the skull grown out of the head sections, cut high at the front and low at the nape
    for name, (g, zf, zb) in {"Short": (0.01, 1.85, 1.7), "Long": (0.01, 1.85, 1.7), "Bun": (0.01, 1.86, 1.72), "Slick": (0.006, 1.88, 1.74)}.items():
        p = Part("Hair_" + name)
        rings = [sec(z, rx + g, yf + g, yb + g, n=10, p=2.3, cy=cy) for z, rx, yf, yb, cy in HEAD if z >= 1.66]
        rings.append([(0.004, 0.028, TOP + g)])
        shell(p, "hair", rings, rng=rng, jit=0.03, cap0=False)
        for v in p.bm.verts:
            k = min(1.0, max(0.0, (v.co.y + 0.06) / 0.18))
            cut = zb + (zf - zb) * k
            if v.co.z < cut:
                v.co.z = cut
        if name == "Long":  # straight hank down the back to the shoulders
            hull(p, "hair", [(-0.1, -0.02, 1.86), (0.1, -0.02, 1.86), (-0.11, -0.1, 1.84), (0.11, -0.1, 1.84), (-0.12, -0.06, 1.48),
                             (0.12, -0.06, 1.48), (-0.13, -0.14, 1.47), (0.13, -0.14, 1.47), (0.0, -0.16, 1.6)], rng, 0.006)
        if name == "Bun":
            blob(p, "hair", (0, -0.1, 1.9), (0.11, 0.1, 0.1), rng, 0.06)
        skin(p, arm, HEAD_W)
    beards = {"Full": lambda p: _patch(p, tree, "beard", [-0.085, -0.05, 0.0, 0.05, 0.085], [1.47, 1.53, 1.585],
                                       lambda x, z: 0.03 - 0.1 * (z - 1.47), 0.02, rng=rng),
              "Goatee": lambda p: _patch(p, tree, "beard", [-0.025, 0.0, 0.025], [1.53, 1.56, 1.59], 0.022, 0.01, rng=rng),
              "Chops": lambda p: [_patch(p, tree, "beard", [-0.02, 0.02, 0.05], [1.6, 1.66, 1.72], 0.014, 0.01, side=sx, rng=rng)
                                  for sx in (-1, 1)]}
    for name, fn in beards.items():
        p = Part("Beard_" + name)
        fn(p)
        skin(p, arm, HEAD_W)
    top = MOUTH_Z + 0.013
    staches = {"Walrus": [([-0.058, -0.03, 0.0, 0.03, 0.058], [top - 0.012, top + 0.006, top + 0.03], 0.02)],
               "Thin": [([-0.045, 0.0, 0.045], [top + 0.006, top + 0.016], 0.008)],
               "Handlebar": [([-0.045, 0.0, 0.045], [top + 0.002, top + 0.02], 0.014)]}
    for name, patches in staches.items():
        p = Part("Mustache_" + name)
        for xs, zs, out in patches:
            _patch(p, tree, "beard", xs, zs, out, 0.006, rng=rng)
        if name == "Handlebar":  # waxed tips curling up
            for sx in (-1, 1):
                hull(p, "beard", mirror_x([(0.04, 0.115, top + 0.004), (0.04, 0.115, top + 0.02), (0.075, 0.1, top + 0.01),
                                           (0.09, 0.09, top + 0.035), (0.085, 0.095, top + 0.045), (0.05, 0.12, top + 0.012)], sx))
        skin(p, arm, HEAD_W)


def _hats(arm, rng):
    def badge(p, zb, cy):
        hull(p, "gold", [(-0.025, cy + 0.12, zb + 0.06), (0.025, cy + 0.12, zb + 0.06), (0.0, cy + 0.13, zb + 0.1), (0.0, cy + 0.125, zb + 0.035),
                         (-0.02, cy + 0.108, zb + 0.07), (0.02, cy + 0.108, zb + 0.07)])
    _hat(arm, rng, "Hat_Cowboy")
    _hat(arm, rng, "Hat_Sheriff", ro=(0.32, 0.335), h=0.19, curl=0.1, tilt=(-0.05, 0.0, 0.0), extra=badge)
    _hat(arm, rng, "Hat_Straw", ro=(0.34, 0.35), h=0.12, curl=0.03, tilt=(0.06, 0.04, -0.04), mats=("hay", "cloth_red"))
    zb, cy = 1.85, 0.03
    ri = (0.112, 0.124)

    def simple(name, ro, curl, crown, mat="hat", band=None, tilt=(0, 0, 0), extra=None, visor=False):
        p = Part(name)
        n = 14
        if ro:
            lift = lambda f: (lambda a: f * f * curl * abs(math.sin(a)) ** 1.5)
            loop = [sec(zb - 0.012, ri[0], ri[1], n=n, p=2.0, cy=cy),
                    sec(zb - 0.012, ro[0], ro[1], n=n, p=2.0, cy=cy, zf=lift(1.0)),
                    sec(zb, ro[0], ro[1], n=n, p=2.0, cy=cy, zf=lift(1.0)), sec(zb, ri[0], ri[1], n=n, p=2.0, cy=cy)]
            shell(p, mat, loop + [loop[0]], cap0=False, cap1=False)
        rings = [sec(zb + dz - 0.006, ri[0] * k, ri[1] * k, n=10, p=2.2, cy=cy) for dz, k in crown]
        rings.append([(0, cy, zb + crown[-1][0] + 0.012)])
        shell(p, mat, rings, cap0=False, rng=rng, jit=0.025)
        if band:
            shell(p, band, [sec(zb + 0.002, ri[0] * crown[0][1] * 1.03, ri[1] * crown[0][1] * 1.03, n=10, p=2.2, cy=cy),
                            sec(zb + 0.03, ri[0] * crown[0][1] * 1.025, ri[1] * crown[0][1] * 1.025, n=10, p=2.2, cy=cy)], cap0=False, cap1=False)
        if visor:
            hull(p, mat, [(-0.1, cy + 0.1, zb), (0.1, cy + 0.1, zb), (-0.08, cy + 0.22, zb - 0.02), (0.08, cy + 0.22, zb - 0.02),
                          (-0.1, cy + 0.1, zb + 0.012), (0.1, cy + 0.1, zb + 0.012), (-0.08, cy + 0.22, zb - 0.01), (0.08, cy + 0.22, zb - 0.01)])
        if extra:
            extra(p)
        import bmesh
        bmesh.ops.rotate(p.bm, cent=Vector((0, cy, zb)), matrix=Euler(tilt).to_matrix(), verts=p.bm.verts)
        skin(p, arm, "head")

    def lamp(p):
        hull(p, "brass", [(-0.035, cy + 0.12, zb + 0.065), (0.035, cy + 0.12, zb + 0.065), (-0.035, cy + 0.12, zb + 0.135), (0.035, cy + 0.12, zb + 0.135),
                          (-0.03, cy + 0.165, zb + 0.07), (0.03, cy + 0.165, zb + 0.07), (-0.03, cy + 0.165, zb + 0.13), (0.03, cy + 0.165, zb + 0.13)])
        hull(p, "lamp_glow", [(-0.022, cy + 0.165, zb + 0.078), (0.022, cy + 0.165, zb + 0.078), (-0.022, cy + 0.165, zb + 0.122),
                              (0.022, cy + 0.165, zb + 0.122), (-0.02, cy + 0.172, zb + 0.08), (0.02, cy + 0.172, zb + 0.08),
                              (-0.02, cy + 0.172, zb + 0.12), (0.02, cy + 0.172, zb + 0.12)])
    simple("Hat_Bowler", (0.2, 0.215), 0.04, [(0.0, 1.02), (0.06, 1.04), (0.12, 0.92), (0.155, 0.6)], band="leather", tilt=(-0.04, 0, 0.03))
    simple("Hat_Top", (0.2, 0.215), 0.03, [(0.0, 1.0), (0.15, 0.98), (0.3, 1.06)], band="accent", tilt=(-0.03, 0, -0.04))
    simple("Hat_Cap", None, 0, [(0.0, 1.04), (0.05, 1.04), (0.09, 0.8)], visor=True, tilt=(-0.08, 0, 0.0))
    simple("Hat_Miner", (0.17, 0.185), 0.02, [(0.0, 1.03), (0.08, 1.0), (0.14, 0.75), (0.17, 0.35)], tilt=(-0.04, 0, 0), extra=lamp)
    # bonnet: a cloth hood around the back of the head, its rim framing the face
    p = Part("Hat_Bonnet")
    rs = []
    for z, rx, yf, yb in ((1.66, 0.12, 0.1, 0.12), (1.76, 0.13, 0.12, 0.125), (1.86, 0.125, 0.12, 0.12), (1.94, 0.1, 0.1, 0.1), (2.0, 0.05, 0.05, 0.06)):
        r = sorted([q for q in sec(z, rx, yf, yb, n=14, cy=0.03) if abs(math.atan2(q[0], q[1] - 0.03)) > 0.55 or z > 1.97],
                   key=lambda q: math.atan2(q[0], q[1] - 0.03) % TAU)
        rs.append(r)
    k = min(len(r) for r in rs)
    rs = [r[(len(r) - k) // 2:(len(r) - k) // 2 + k] for r in rs]
    shell(p, "white", rs, closed=False, rng=rng, jit=0.02)
    shell(p, "white", rs, closed=False, flip=True)
    skin(p, arm, HEAD_W)
    # headband: a flat hat-coloured band across the crown, gold stud earrings below it (Iduna sisters)
    p = Part("Hat_Headband")
    shell(p, "hat", [sec(1.865, 0.129, 0.127, 0.127, n=14, cy=0.03), sec(1.895, 0.124, 0.122, 0.122, n=14, cy=0.03)],
          cap0=False, cap1=False)
    for sx in (-1, 1):
        hull(p, "gold", [(sx * 0.128, 0.02, 1.715), (sx * 0.14, 0.02, 1.715), (sx * 0.128, 0.035, 1.715), (sx * 0.14, 0.035, 1.715),
                         (sx * 0.13, 0.027, 1.73), (sx * 0.13, 0.027, 1.70)])
    skin(p, arm, "head")


def _ring_part(p, mat, c, r, w=0.009, depth=0.006, n=10):
    """Flat ring in the XZ plane facing +Y (spectacle rims)."""
    rings = []
    for rr, dy in ((r + w, -depth), (r + w, depth), (r, depth), (r, -depth)):
        rings.append([(c[0] + rr * math.cos(TAU * i / n), c[1] + dy, c[2] + rr * math.sin(TAU * i / n)) for i in range(n)])
    shell(p, mat, rings + [rings[0]], cap0=False, cap1=False)


def _accessories(arm, rng):
    p = Part("Acc_Star")  # tin star, a stud standing off the chest so it clears vests and jackets
    pts = []
    for i in range(10):
        a = TAU * i / 10
        r = 0.04 if i % 2 == 0 else 0.018
        for y in (0.12, 0.158):
            pts.append((0.1 + r * math.sin(a), y, 1.29 + r * math.cos(a)))
    hull(p, "gold", pts)
    skin(p, arm, "chest")
    p = Part("Acc_Glasses")
    for s, sx in (("l", 1), ("r", -1)):
        ex, ez, d = EYE[s]
        _ring_part(p, "brass", (ex * sx, EYE_Y + d * 0.5 + 0.012, ez), d * 0.44)
    hull(p, "brass", [(-0.012, 0.172, 1.79), (0.012, 0.172, 1.79), (-0.012, 0.178, 1.795), (0.012, 0.178, 1.795)])
    skin(p, arm, "head")
    p = Part("Acc_Bowtie")
    for sx in (-1, 1):
        hull(p, "accent", mirror_x([(0.008, 0.086, 1.425), (0.05, 0.09, 1.45), (0.05, 0.09, 1.4), (0.008, 0.1, 1.425), (0.045, 0.104, 1.445),
                                    (0.045, 0.104, 1.405)], sx))
    hull(p, "accent", [(-0.012, 0.085, 1.413), (0.012, 0.085, 1.413), (-0.012, 0.085, 1.437), (0.012, 0.085, 1.437),
                       (-0.012, 0.106, 1.415), (0.012, 0.106, 1.415), (-0.012, 0.106, 1.435), (0.012, 0.106, 1.435)])
    skin(p, arm, "chest")
    p = Part("Acc_Scarf")  # bandana knotted at the back, triangle hanging on the chest
    shell(p, "accent", [sec(1.405, 0.088, 0.088, 0.084, n=10), sec(1.455, 0.08, 0.082, 0.078, n=10)], cap0=False, cap1=False, rng=rng, jit=0.03)
    hull(p, "accent", [(-0.075, 0.07, 1.43), (0.075, 0.07, 1.43), (0.0, 0.135, 1.3), (-0.06, 0.092, 1.42), (0.06, 0.092, 1.42),
                       (0.005, 0.145, 1.31)], rng, 0.003)
    skin(p, arm, "chest")
    p = Part("Acc_Collar")  # high white clerical collar standing round the neck
    shell(p, "white", [sec(1.40, 0.092, 0.094, 0.088, n=12), sec(1.47, 0.082, 0.084, 0.08, n=12), sec(1.53, 0.07, 0.072, 0.068, n=12)],
          cap0=False, cap1=False, rng=rng, jit=0.02)
    skin(p, arm, HEAD_W)
    p = Part("Acc_Satchel")  # bag on the right hip, strap across the chest from the left shoulder
    hull(p, "leather", [(-0.2, -0.04, 0.84), (-0.2, 0.1, 0.84), (-0.27, -0.04, 0.84), (-0.27, 0.1, 0.84),
                        (-0.2, -0.04, 1.02), (-0.2, 0.1, 1.02), (-0.27, -0.04, 1.0), (-0.27, 0.1, 1.0)], rng, 0.004)
    hull(p, "leather", [(0.13, 0.12, 1.42), (0.17, 0.11, 1.42), (0.13, 0.135, 1.42), (0.17, 0.125, 1.42),
                        (-0.2, 0.125, 1.0), (-0.16, 0.135, 1.0), (-0.2, 0.14, 1.0), (-0.16, 0.15, 1.0)])
    skin(p, arm, body_weights)
    p = Part("Acc_Watch")  # gold chain looping from the vest pocket
    hull(p, "gold", [(-0.11, 0.145, 1.12), (-0.11, 0.152, 1.12), (0.0, 0.15, 1.07), (0.0, 0.157, 1.07),
                     (-0.11, 0.145, 1.127), (0.0, 0.15, 1.077)])
    skin(p, arm, "spine")
    p = Part("Acc_Holster")  # slung low on the right hip, grip sticking out
    hull(p, "leather", [(-0.19, -0.02, 0.93), (-0.19, 0.06, 0.93), (-0.235, -0.02, 0.93), (-0.235, 0.06, 0.93),
                        (-0.2, -0.005, 0.7), (-0.2, 0.045, 0.69), (-0.236, -0.005, 0.71), (-0.236, 0.045, 0.7)], rng, 0.003)
    hull(p, "iron", [(-0.2, 0.0, 0.93), (-0.2, 0.045, 0.93), (-0.228, 0.0, 0.93), (-0.228, 0.045, 0.93),
                     (-0.203, -0.03, 1.0), (-0.203, 0.0, 1.008), (-0.226, -0.03, 1.0), (-0.226, 0.0, 1.008)], rng, 0.002)
    skin(p, arm, "hips")


# ------------------------------------------------------------------ animation
# Conventions: see the module docstring. Every loop is periodic in t (integer multiples of TAU).

C = math.cos


def _stance(t, sway=1.0):
    """Contrapposto: weight on the left leg, free right knee, hips out to the left, shoulders counter-tilted."""
    b = S(t * TAU) * 0.012 * sway  # slow weight drift
    return ({"hips": (0, 0.04, 0.06 + b), "spine": (0.0, -0.02, -0.03), "chest": (-0.02 + S(t * TAU * 2) * 0.012, -0.02, -0.04 - b),
             "leg_up_l": (0.0, 0, 0.1 + b * 1.2), "leg_lo_l": (-0.02, 0, 0), "foot_l": (0.0, 0, 0),
             "leg_up_r": (0.14, 0.12, 0.13 + b), "leg_lo_r": (-0.32, 0, 0), "foot_r": (0.14, 0, -0.06)},
            {"hips": (0.032 + b * 0.5, -0.006, 0)})


def _merge(*parts):
    rot, loc = {}, {}
    for r, l in parts:
        rot.update(r)
        loc.update(l)
    return rot, loc


HAND_ON_HIP_L = {"arm_up_l": (-0.1, -1.25, -0.45), "arm_lo_l": (0.95, 0, 0), "hand_l": (0.25, 0, 0)}
HAND_ON_HIP_R = {"arm_up_r": (-0.1, 1.25, 0.45), "arm_lo_r": (0.95, 0, 0), "hand_r": (0.25, 0, 0)}


def _idle(t):
    head = ({"neck": (-0.14, 0, 0.02), "head": (0.1 + S(t * TAU + 1) * 0.02, S(t * TAU) * 0.14, 0.05 + S(t * TAU * 2) * 0.01)}, {})
    arms = (dict(HAND_ON_HIP_L, **{"arm_up_r": (0.04 + S(t * TAU * 2 + 0.5) * 0.015, 0, 0.07), "arm_lo_r": (0.28 + S(t * TAU * 2) * 0.03, 0, 0),
                                   "hand_r": (0.1, 0, 0)}), {})
    return _merge(_stance(t), head, arms)


def _mirror(rot, loc):
    """Left/right mirror of a pose: swap _l/_r bones, negate the y/z rotations and the x offsets."""
    sw = lambda n: n[:-2] + ("_r" if n.endswith("_l") else "_l") if n[-2:] in ("_l", "_r") else n
    return ({sw(n): (r[0], -r[1], -r[2]) for n, r in rot.items()}, {sw(n): (-l[0], l[1], l[2]) for n, l in loc.items()})


def _idle_slouch(t):
    st = _stance(t + 0.6, 0.6)
    st = _mirror(*st)  # weight on the right leg
    return _merge(st, ({"spine": (-0.05, 0.02, 0.03), "chest": (-0.1 + S(t * TAU * 2) * 0.012, 0.03, 0.03), "neck": (-0.2, 0, 0),
                        "head": (0.16 + S(t * TAU) * 0.03, -S(t * TAU) * 0.1, -0.06),
                        "arm_up_l": (0.06, 0, -0.04 + S(t * TAU * 2) * 0.01), "arm_up_r": (0.03, 0, 0.05),
                        "arm_lo_l": (0.2, 0, 0), "arm_lo_r": (0.32 + S(t * TAU * 2 + 1) * 0.04, 0, 0),
                        "hand_l": (0.15, 0, 0), "hand_r": (0.1, 0, 0)}, {}))


def _walk(amp, lean, arm_amp, elbow, bob, sway=0.0, stagger=0.0, loose=0.0):
    def fn(t):
        ph = t * TAU
        st = S(ph * 0.5) * stagger
        knee = lambda q: -(0.1 + amp * 1.3 * max(0.0, C(q - 0.35)) ** 2)
        rot = {"leg_up_l": (S(ph) * amp + 0.06 + st, 0, 0.01), "leg_up_r": (-S(ph) * amp + 0.06 + st, 0, -0.01),
               "leg_lo_l": (knee(ph), 0, 0), "leg_lo_r": (knee(ph + math.pi), 0, 0),
               "foot_l": (max(0.0, S(ph)) * 0.25 - max(0.0, -S(ph + 0.5)) * 0.3, 0, 0),
               "foot_r": (max(0.0, -S(ph)) * 0.25 - max(0.0, S(ph + 0.5)) * 0.3, 0, 0),
               "hips": (0, S(ph) * 0.12, S(ph) * 0.05 + S(ph * 0.5) * sway * 0.5),
               "spine": (-lean, -S(ph) * 0.06, 0), "chest": (-lean * 0.4, -S(ph) * 0.12, -S(ph) * 0.03 + S(ph * 0.5) * sway),
               "arm_up_l": (-S(ph - 0.25) * arm_amp, 0, -0.09 - loose), "arm_up_r": (S(ph - 0.25) * arm_amp, 0, 0.09 + loose),
               "arm_lo_l": (elbow + max(0.0, -S(ph - 0.7)) * 0.35, 0, 0), "arm_lo_r": (elbow + max(0.0, S(ph - 0.7)) * 0.35, 0, 0),
               "hand_l": (S(ph - 1.1) * 0.12, 0, 0), "hand_r": (-S(ph - 1.1) * 0.12, 0, 0),
               "neck": (-0.1 + lean * 0.3, 0, 0), "head": (0.08 + C(ph * 2 + 0.6) * 0.025, S(ph) * 0.1, -S(ph * 0.5) * sway * 1.4)}
        return rot, {"hips": (S(ph) * 0.018 + st * 0.08, C(ph * 2) * bob - bob, 0)}
    return fn


def _sit(extra=None):
    def fn(t):
        b = S(t * TAU) * 0.02
        rot = {"leg_up_l": (1.5, 0, -0.12), "leg_up_r": (1.5, 0, 0.12), "leg_lo_l": (-1.45, 0, 0.05), "leg_lo_r": (-1.45, 0, -0.05),
               "foot_l": (0.05, 0, 0), "foot_r": (0.05, 0, 0), "spine": (0.1, 0, 0), "chest": (-0.22 + b, 0, 0),
               "neck": (-0.12, 0, 0), "head": (0.22 + b, S(t * TAU) * 0.12, 0.04),
               "arm_up_l": (0.5, -0.4, -0.12), "arm_up_r": (0.5, 0.4, 0.12), "arm_lo_l": (0.55, 0, 0), "arm_lo_r": (0.55, 0, 0),
               "hand_l": (-0.2, 0, 0), "hand_r": (-0.2, 0, 0)}
        if extra:
            rot.update(extra(t))
        return rot, {"hips": (0, -0.44, 0)}  # hips bone points up: local -Y lowers the body
    return fn


def _sip(t, k=1.0):
    """Right fist up to the mouth and back; the head tips back while drinking."""
    u = max(0.0, S(t * TAU)) ** 0.7 * k
    return {"arm_up_r": (0.4 + u * 0.75, u * 0.6, -0.1 - u * 0.35), "arm_lo_r": (0.6 + u * 1.6, 0, 0), "hand_r": (-0.2 * u, 0, 0),
            "head": (0.1 + u * 0.35, 0, 0), "neck": (-0.1 + u * 0.12, 0, 0)}


def _anims(arm):
    arm.animation_data_create()
    _action(arm, "idle_loop", 96, _idle, step=4)  # left hand on the hip, weight on the left leg
    _action(arm, "idle_b_loop", 96, lambda t: _mirror(*_idle(t + 0.37)), step=4)  # the same, mirrored
    _action(arm, "idle_c_loop", 96, _idle_slouch, step=4)  # both arms hanging, shoulders dropped
    _action(arm, "walk_loop", 24, _walk(0.45, 0.05, 0.38, 0.3, 0.022))
    _action(arm, "run_loop", 16, _walk(0.8, 0.25, 0.8, 1.3, 0.045))
    _action(arm, "drunk_loop", 48, _walk(0.35, 0.12, 0.25, 0.2, 0.03, sway=0.22, stagger=0.25, loose=0.15))
    _action(arm, "sit_loop", 60, _sit(), step=4)
    _action(arm, "sit_drink_loop", 60, _sit(lambda t: dict(_sip(t), chest=(-0.12, 0, 0))), step=3)
    _action(arm, "talk_loop", 48, lambda t: _merge(_stance(t, 0.5), (dict(HAND_ON_HIP_L, **{
        "arm_up_r": (0.38 + S(t * TAU) * 0.18, 0.2, 0.22 + S(t * TAU * 2) * 0.06), "arm_lo_r": (1.15 + S(t * TAU * 2 + 1) * 0.3, 0, 0),
        "hand_r": (-0.25 + S(t * TAU * 2) * 0.2, 0, 0), "neck": (-0.12, 0, 0),
        "head": (0.08 + S(t * TAU * 2) * 0.07, S(t * TAU) * 0.18, 0.04), "chest": (-0.02, S(t * TAU) * 0.07, -0.04)}), {})))
    _action(arm, "serve", 30, lambda t: ({"arm_up_r": (S(t * math.pi) * 1.05, 0.15, 0.1), "arm_lo_r": (0.5 - S(t * math.pi) * 0.25, 0, 0),
                                          "hand_r": (-S(t * math.pi) * 0.3, 0, 0), "arm_up_l": (0.05, 0, -0.08), "arm_lo_l": (0.3, 0, 0),
                                          "spine": (-S(t * math.pi) * 0.08, 0, 0), "chest": (-S(t * math.pi) * 0.12, S(t * math.pi) * 0.08, 0),
                                          "neck": (-0.1, 0, 0), "head": (0.05 - S(t * math.pi) * 0.1, 0, 0)}, {}))
    _action(arm, "pickup", 30, lambda t: ({"spine": (-S(t * math.pi) * 0.55, 0, 0), "chest": (-S(t * math.pi) * 0.3, 0, 0),
                                           "head": (S(t * math.pi) * 0.35, 0, 0),
                                           "arm_up_l": (S(t * math.pi) * 0.7, 0, -0.1), "arm_up_r": (S(t * math.pi) * 0.9, 0, 0.1),
                                           "arm_lo_l": (0.3, 0, 0), "arm_lo_r": (0.3 + S(t * math.pi) * 0.2, 0, 0),
                                           "leg_up_l": (S(t * math.pi) * 0.7, 0, 0), "leg_up_r": (S(t * math.pi) * 0.45, 0, 0),
                                           "leg_lo_l": (-S(t * math.pi) * 1.1, 0, 0), "leg_lo_r": (-S(t * math.pi) * 0.7, 0, 0),
                                           "foot_l": (S(t * math.pi) * 0.4, 0, 0), "foot_r": (S(t * math.pi) * 0.25, 0, 0)},
                                          {"hips": (0, -S(t * math.pi) * 0.2, 0)}))
    _action(arm, "drink_loop", 60, lambda t: _merge(_stance(t, 0.5), (dict(HAND_ON_HIP_L, **_sip(t)), {})), step=3)
    _action(arm, "laugh_loop", 24, lambda t: ({"spine": (0.08, 0, 0), "chest": (0.12 + abs(S(t * TAU * 2)) * 0.08, 0, 0),
                                               "neck": (0.05, 0, 0), "head": (0.3 + abs(S(t * TAU * 2)) * 0.08, S(t * TAU) * 0.06, 0),
                                               "arm_up_l": (0.35, 0.5, 0.2), "arm_up_r": (0.35, -0.5, -0.2), "arm_lo_l": (1.35, 0, 0),
                                               "arm_lo_r": (1.35, 0, 0), "leg_lo_l": (-0.08, 0, 0), "leg_lo_r": (-0.08, 0, 0)},
                                              {"hips": (0, abs(S(t * TAU * 2)) * 0.02, 0)}))
    _action(arm, "angry_loop", 16, lambda t: ({"spine": (-0.06, 0, 0), "chest": (-0.12, S(t * TAU) * 0.08, 0),
                                               "neck": (-0.22, 0, 0), "head": (0.05 + S(t * TAU * 2) * 0.05, S(t * TAU * 2) * 0.1, 0),
                                               "arm_up_l": (0.75 + S(t * TAU) * 0.12, 0.3, -0.3), "arm_up_r": (0.75 - S(t * TAU) * 0.12, -0.3, 0.3),
                                               "arm_lo_l": (1.3, 0, 0), "arm_lo_r": (1.3, 0, 0), "hand_l": (0.3, 0, 0), "hand_r": (0.3, 0, 0),
                                               "leg_up_r": (0.1 + max(0.0, S(t * TAU)) * 0.25, 0, 0), "leg_lo_r": (-max(0.0, S(t * TAU)) * 0.4, 0, 0)},
                                              {"hips": (0, max(0.0, S(t * TAU)) * 0.03, 0)}))
    _action(arm, "cheer_loop", 24, lambda t: ({"arm_up_l": (2.2, 0, 0.5), "arm_up_r": (2.2, 0, -0.5),  # raised: +z now swings the left arm outward
                                               "arm_lo_l": (0.15 + S(t * TAU) * 0.15, 0, 0), "arm_lo_r": (0.15 - S(t * TAU) * 0.15, 0, 0),
                                               "hand_l": (S(t * TAU) * 0.3, 0, 0), "hand_r": (-S(t * TAU) * 0.3, 0, 0),
                                               "chest": (0.08, 0, 0), "head": (0.25, 0, 0),
                                               "leg_lo_l": (-abs(S(t * TAU)) * 0.25, 0, 0), "leg_lo_r": (-abs(S(t * TAU)) * 0.25, 0, 0)},
                                              {"hips": (0, abs(S(t * TAU)) * 0.07, 0)}))
    # duel: gunslinger crouch, right hand hovering over the holster (fingers twitch), then the aim
    _action(arm, "duel_loop", 48, lambda t: ({"hips": (0, 0, 0), "spine": (-0.06, 0, 0), "chest": (-0.04, 0, 0), "neck": (-0.12, 0, 0),
                                             "head": (0.16, 0, 0),
                                             "leg_up_l": (0.18, 0, -0.14), "leg_lo_l": (-0.36, 0, 0), "foot_l": (0.18, 0, 0.1),
                                             "leg_up_r": (0.18, 0, 0.14), "leg_lo_r": (-0.36, 0, 0), "foot_r": (0.18, 0, -0.1),
                                             "arm_up_r": (0.05, 0, 0.28), "arm_lo_r": (0.35, 0, 0), "hand_r": (0.35 + S(t * TAU * 4) * 0.12, 0, 0),
                                             "arm_up_l": (0.1, 0, 0.3 + S(t * TAU) * 0.02), "arm_lo_l": (0.3, 0, 0)},
                                            {"hips": (0, -0.04 + S(t * TAU) * 0.004, 0)}), step=3)
    _action(arm, "aim_loop", 24, lambda t: ({"spine": (0.02, -0.12, 0), "chest": (0.0, -0.1, 0), "neck": (-0.05, 0.1, 0), "head": (0.02, 0.08, 0.06),
                                            "leg_up_l": (0.12, 0, -0.12), "leg_lo_l": (-0.24, 0, 0), "foot_l": (0.12, 0, 0.08),
                                            "leg_up_r": (-0.08, 0, 0.12), "leg_lo_r": (-0.1, 0, 0), "foot_r": (0.15, 0, -0.08),
                                            "arm_up_r": (1.5 + S(t * TAU) * 0.015, 0, -0.08), "arm_lo_r": (0.06, 0, 0), "hand_r": (-0.1, 0, 0),
                                            "arm_up_l": (0.08, 0, 0.12), "arm_lo_l": (0.3, 0, 0)},
                                           {"hips": (0, -0.025, 0)}), step=3)
    _action(arm, "work_loop", 40, lambda t: ({"spine": (-0.12, 0, 0), "chest": (-0.12, S(t * TAU) * 0.08, 0), "neck": (-0.1, 0, 0),
                                              "head": (-0.15, 0, 0), "arm_up_l": (0.6, 0.2, -0.05), "arm_lo_l": (0.9, 0, 0),
                                              "arm_up_r": (0.75 + S(t * TAU) * 0.15, 0.2 + C(t * TAU) * 0.2, 0.05), "arm_lo_r": (0.9 - C(t * TAU) * 0.25, 0, 0),
                                              "leg_up_l": (0.05, 0, 0), "leg_up_r": (0.12, 0, 0), "leg_lo_r": (-0.15, 0, 0)}, {}))
    arm.animation_data.action = None
    from .characters import _pose
    _pose(arm, {})


# ------------------------------------------------------------------ assembly


def _bake_groups():
    obs = {o.name: o for o in bpy.context.scene.objects if o.type == "MESH"}
    base = [obs[n] for n in obs if n.split("_")[0] in ("Head", "Jaw", "Eye", "Arm", "Hand", "Leg", "Boot", "Foot")]
    groups = []
    for n, o in obs.items():
        if n.startswith("Lid_"):
            continue
        morph = next((m for m in MORPHS if n.endswith("_" + m)), "Medium")
        ctx = base + [obs["Torso_" + morph]]
        groups.append(([o], ctx))
    return groups


def _brimstone(arm, rng):
    """Mr. Brimstone's own parts: a short crop (tight faded sides, a little height on top), black satin peak
    lapels on the slim jacket (accent), two small horns through the hair (boots colour)."""
    # crop: a skin-tight fade over the skull, then a block of volume on the crown
    p = Part("Hair_Crop")
    g = 0.006
    rings = [sec(z, rx + g, yf + g, yb + g, n=10, p=2.3, cy=cy) for z, rx, yf, yb, cy in HEAD if z >= 1.66]
    rings.append([(0.004, 0.028, TOP + g)])
    shell(p, "hair", rings, rng=rng, jit=0.02, cap0=False)
    for v in p.bm.verts:
        k = min(1.0, max(0.0, (v.co.y + 0.06) / 0.18))
        cut = 1.72 + (1.865 - 1.72) * k
        if v.co.z < cut:
            v.co.z = cut
    top = []
    for z, rx, yf, yb, cy in HEAD:
        if z >= 1.84:
            top += sec(z + 0.012, rx + 0.022, yf + 0.016, yb + 0.02, n=10, p=2.6, cy=cy)
    top += [(x * 0.8, y * 0.8, TOP + 0.04) for x, y, _z in sec(0, 0.05, 0.05, 0.055, n=8, cy=0.03)]
    hull(p, "hair", top, rng, 0.004)
    skin(p, arm, HEAD_W)
    # lapels: lie on Jacket_Slim along its opening edge, a wide peak at the chest narrowing to the button
    w, grow = MORPHS["Slim"][0], 0.026 + 0.006

    def pt(z, a, out=0.0):
        rx = max(0.17, 0.19 + 0.012 * (z - 0.9) / 0.5) * w + grow + out
        yf = 0.12 + 0.01 * bump(z, 1.22, 0.2) + grow + out
        sn, c = math.sin(a), math.cos(a)
        r = (abs(sn) ** 2.6 + abs(c) ** 2.6) ** (-1.0 / 2.6)
        return (rx * sn * r, yf * c * r, z)

    opening = [(1.02, 0.43), (1.14, 0.5), (1.28, 0.62), (1.4, 0.8)]
    width = {1.02: 0.04, 1.14: 0.2, 1.28: 0.42, 1.4: 0.3}
    p = Part("Acc_Lapels")
    for sx in (-1, 1):
        for (z0, a0), (z1, a1) in zip(opening, opening[1:]):
            pts = []
            for z, a in ((z0, a0), (z1, a1)):
                for da in (0.0, width[z]):
                    for out in (0.0, 0.008):
                        x, y, zz = pt(z, a + da, out)
                        pts.append((x * sx, y, zz))
            hull(p, "accent", pts)
        # the collar band over the shoulder, behind the neck
        x0, y0, _ = pt(1.4, 0.8)
        hull(p, "accent", mirror_x([(x0, y0, 1.4), (x0 + 0.01, y0 + 0.008, 1.4), (0.1, 0.02, 1.47), (0.11, 0.03, 1.465),
                                    (0.08, -0.05, 1.47), (0.09, -0.04, 1.46)], sx))
    skin(p, arm, body_weights)
    # horns: two short curved cones through the crop, a little outward and back
    p = Part("Acc_Horns")
    for sx in (-1, 1):
        base, mid, tip = (0.055 * sx, 0.035, 1.93), (0.075 * sx, 0.04, 1.985), (0.1 * sx, 0.025, 2.03)
        ring = lambda c, r: [(c[0] + r * math.cos(t), c[1] + r * math.sin(t), c[2]) for t in [TAU * i / 6 for i in range(6)]]
        hull(p, "boots", ring(base, 0.02) + ring(mid, 0.013))
        hull(p, "boots", ring(mid, 0.013) + [tip])
    skin(p, arm, "head")


@asset(family="characters", budget=40000)
def townsfolk():
    rng = random.Random(71)
    arm = _armature(_bones())
    _arms(arm, rng, pre="", sleeve="sleeve")
    _legs(arm, rng, pre="")
    _torsos(arm, rng)
    _heads(arm, rng)
    _hats(arm, rng)
    _accessories(arm, rng)
    _brimstone(arm, random.Random(666))  # own seed: the parts above keep their exact shapes
    _shade(_bake_groups())
    _anims(arm)
    return True  # carries animations
