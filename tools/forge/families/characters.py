"""Modular comic townsfolk: one shared skeleton, rigidly skinned parts, shared animations.

Style (V0.9): cartoon western caricature. Big head (about a third of the height), bean-shaped body,
short legs, big mitten hands and clown-sized boots, oversized noses, hats and moustaches.

`townsfolk.glb` holds every variant as a separate skinned mesh; Godot (CharacterVisual) keeps the
parts of one look, frees the rest and merges what is left into one mesh per material.

Part naming (Godot node names): Torso_<Slim|Medium|Large>, Vest_<morph>, Jacket_<morph>,
Apron_<morph>, Overalls_<morph>, Skirt, Head, Nose_<Round|Long|Big>, Hair_<Short|Long|Bun|Slick>,
Beard_<Full|Goatee|Chops>, Mustache_<Walrus|Handlebar|Thin>, Hat_<Cowboy|Bowler|Top|Straw|Cap|Sheriff>,
Acc_<Star|Glasses|Bowtie|Scarf|Satchel|Banjo|Garters|Watch>, plus the always-on limbs.
Material slots (Godot tints them per look): skin, shirt, sleeve, pants, boots, vest, jacket, hat,
hair, beard, eyes, lips, leather, brass, gold, cream, accent.

Skeleton (front +Y, character's left = +X): root, hips, spine, chest, neck, head, arm_up_l/r,
arm_lo_l/r, hand_l/r, leg_up_l/r, leg_lo_l/r, foot_l/r. Down-pointing bones: +X rotation swings
forward. Actions (Godot animation names): idle_loop, walk_loop, run_loop, sit_loop, sit_drink_loop,
talk_loop, serve, pickup, drink_loop, laugh_loop, angry_loop, drunk_loop, cheer_loop, work_loop.
"""
import math
import bpy
import bmesh
from mathutils import Vector
from core import Part, asset, PALETTE

PALETTE.setdefault("sleeve", "EFE3C8")

HIP = 0.6    # hips bone height standing
SEAT = 0.48  # hips height when seated (chair seats of the game); short legs dangle, on purpose
HZ = 1.44    # head centre
HEAD = (0.56, 0.5, 0.62)  # head diameters x, y, z
HEAD_DROP = -0.05  # applied to every head-bone part at skinning

BONES = {  # name: (head, tail, parent, roll-up vector)
    "root": ((0, 0, 0), (0, 0.2, 0), None, (0, 0, 1)),
    "hips": ((0, 0, HIP), (0, 0, 0.7), "root", (0, -1, 0)),
    "spine": ((0, 0, 0.7), (0, 0, 0.82), "hips", (0, -1, 0)),
    "chest": ((0, 0, 0.82), (0, 0, 1.0), "spine", (0, -1, 0)),
    "neck": ((0, 0, 1.0), (0, 0, 1.08), "chest", (0, -1, 0)),
    "head": ((0, 0, 1.08), (0, 0, 1.78), "neck", (0, -1, 0)),
}
for s, sx in (("l", 1), ("r", -1)):
    BONES.update({
        "arm_up_" + s: ((0.27 * sx, 0, 0.97), (0.3 * sx, 0, 0.79), "chest", (0, 1, 0)),
        "arm_lo_" + s: ((0.3 * sx, 0, 0.79), (0.31 * sx, 0, 0.62), "arm_up_" + s, (0, 1, 0)),
        "hand_" + s: ((0.31 * sx, 0, 0.62), (0.31 * sx, 0, 0.5), "arm_lo_" + s, (0, 1, 0)),
        "leg_up_" + s: ((0.12 * sx, 0, 0.58), (0.12 * sx, 0, 0.34), "hips", (0, 1, 0)),
        "leg_lo_" + s: ((0.12 * sx, 0, 0.34), (0.12 * sx, 0, 0.1), "leg_up_" + s, (0, 1, 0)),
        "foot_" + s: ((0.12 * sx, 0, 0.1), (0.12 * sx, 0.18, 0.03), "leg_lo_" + s, (0, 0, 1)),
    })

MORPHS = {"Slim": (0.46, 0.34, 0.0), "Medium": (0.52, 0.38, 0.03), "Large": (0.6, 0.44, 0.1)}  # width, depth, belly


def _armature():
    data = bpy.data.armatures.new("Rig")
    arm = bpy.data.objects.new("Rig", data)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (h, t, parent, up) in BONES.items():
        eb = data.edit_bones.new(name)
        eb.head, eb.tail = Vector(h), Vector(t)
        eb.align_roll(Vector(up))
        if parent:
            eb.parent = data.edit_bones[parent]
            eb.use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return arm


def _skin(part, arm, bone):
    if bone == "head":  # short neck: the whole head kit sits a little lower than its drawn coordinates
        bmesh.ops.translate(part.bm, vec=(0, 0, HEAD_DROP), verts=part.bm.verts)
    o = part.build()
    o.parent = arm
    mod = o.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    return o


def _limbs(arm):
    for s, sx in (("l", 1), ("r", -1)):
        p = Part("ArmUp_" + s.upper())
        p.add("cyl", "sleeve", (0.285 * sx, 0, 0.88), (0.14, 0.14, 0.2), seg=7, taper=0.9)
        p.add("sphere", "sleeve", (0.27 * sx, 0, 0.96), (0.17, 0.18, 0.16), sub=2)  # puffy round shoulder
        _skin(p, arm, "arm_up_" + s)
        p = Part("ArmLo_" + s.upper())
        p.add("cyl", "sleeve", (0.305 * sx, 0, 0.71), (0.125, 0.125, 0.18), seg=7, taper=0.85)
        p.add("cyl", "shirt", (0.31 * sx, 0, 0.625), (0.12, 0.12, 0.04), seg=7)
        _skin(p, arm, "arm_lo_" + s)
        p = Part("Hand_" + s.upper())
        p.add("sphere", "skin", (0.31 * sx, 0.01, 0.55), (0.13, 0.15, 0.16), sub=2)  # big mitten hand
        p.add("sphere", "skin", (0.31 * sx - 0.055 * sx, 0.06, 0.58), (0.05, 0.055, 0.085), sub=1)  # thumb
        _skin(p, arm, "hand_" + s)
        p = Part("LegUp_" + s.upper())
        p.add("cyl", "pants", (0.12 * sx, 0, 0.46), (0.2, 0.21, 0.26), seg=7, taper=0.9)
        _skin(p, arm, "leg_up_" + s)
        p = Part("LegLo_" + s.upper())
        p.add("cyl", "pants", (0.12 * sx, 0, 0.29), (0.17, 0.18, 0.12), seg=7)
        p.add("cyl", "boots", (0.12 * sx, 0, 0.15), (0.19, 0.2, 0.2), seg=7)
        p.add("cyl", "boots", (0.12 * sx, 0, 0.245), (0.22, 0.23, 0.04), seg=7)  # turned-down boot top
        _skin(p, arm, "leg_lo_" + s)
        p = Part("Foot_" + s.upper())
        p.add("box", "boots", (0.12 * sx, 0.05, 0.055), (0.18, 0.3, 0.11), bevel=0.04)
        p.add("sphere", "boots", (0.12 * sx, 0.19, 0.065), (0.18, 0.16, 0.12), sub=2)  # round clown toe
        p.add("box", "leather", (0.12 * sx, 0.08, 0.007), (0.19, 0.38, 0.014), bevel=-1)
        p.add("box", "leather", (0.12 * sx, -0.09, 0.02), (0.12, 0.06, 0.04), bevel=-1)  # heel
        _skin(p, arm, "foot_" + s)
    p = Part("Neck")
    p.add("cyl", "skin", (0, 0, 1.05), (0.15, 0.15, 0.12), seg=7)
    _skin(p, arm, "neck")
    p = Part("Pelvis")
    p.add("box", "pants", (0, 0, 0.56), (0.42, 0.3, 0.18), bevel=0.05)
    p.add("box", "leather", (0, 0, 0.645), (0.45, 0.33, 0.065), bevel=0.012)
    p.add("box", "brass", (0, 0.168, 0.645), (0.11, 0.02, 0.08), bevel=-1)  # big buckle
    _skin(p, arm, "hips")


CHEST_D = 0.34  # upper-chest depth shared by every morph: collars, ties and badges sit at one depth


def _body_deform(w, d, belly, grow=0.0, flatten_back=False):
    """Shapes a torso lathe: oval section, the shared upper-chest depth, a belly that bulges forward
    (part of the silhouette, not a ball stuck on it) and, for front-only garments, the back pushed inside."""
    def f(v):
        t = min(1.0, max(0.0, (v.z - 0.86) / 0.1))
        v.y *= (d + (CHEST_D - d) * t) / d
        b = max(0.0, 1.0 - abs(v.z - 0.76) / 0.16)
        if v.y > 0:
            v.y += belly * 1.5 * b * min(1.0, v.y / (d * 0.5)) + grow * 0.5
        else:
            v.y -= grow * 0.5
        v.x *= 1.0 + belly * 0.5 * b
        if flatten_back and v.y < 0:
            v.y *= 0.15
        return v
    return f


def _torso_profile(w, lo, hi, grow, flare=0.0):
    """Half-width profile of the bean body, waist -> belly -> chest -> sloped shoulders, clipped to [lo, hi]."""
    pts = [(w * 0.42 + flare, 0.52), (w * 0.42 + flare * 0.5, 0.66), (w * 0.49, 0.74), (w * 0.5, 0.82),
           (w * 0.46, 0.91), (w * 0.36, 0.98), (0.1, 1.04)]
    out = [(r + grow, z) for r, z in pts if lo - 1e-6 <= z <= hi + 1e-6]
    return [(0, out[0][1])] + out + [(0, out[-1][1])]


def _torsos(arm):
    for m, (w, d, belly) in MORPHS.items():
        ys = d / w  # lathe radius is in half-width units: scale Y to the morph depth
        p = Part("Torso_" + m)
        p.add("lathe", "shirt", size=(1, ys, 1), seg=10, profile=_torso_profile(w, 0.66, 1.04, 0.0), deform=_body_deform(w, d, belly))
        p.add("box", "shirt", (0, CHEST_D * 0.44, 1.0), (0.18, 0.04, 0.07), bevel=0.01)  # collar
        _skin(p, arm, "chest")
        p = Part("Vest_" + m)
        p.add("lathe", "vest", size=(1, ys, 1), seg=10, profile=_torso_profile(w, 0.66, 0.98, 0.018), deform=_body_deform(w, d, belly, 0.012))
        p.add("box", "shirt", (0, CHEST_D * 0.47 + 0.012, 0.93), (w * 0.22, 0.012, 0.12), bevel=-1)  # V opening
        for i, z in enumerate((0.86, 0.78, 0.7)):
            p.add("cyl", "brass", (0, CHEST_D * 0.5 + belly * 1.3 * (1 if i else 0.6) + 0.02, z), (0.03, 0.03, 0.014), rot=(math.pi / 2, 0, 0), seg=6)
        _skin(p, arm, "chest")
        p = Part("Jacket_" + m)
        p.add("lathe", "jacket", size=(1, ys, 1), seg=10, profile=_torso_profile(w, 0.52, 1.0, 0.035, flare=0.04), deform=_body_deform(w, d, belly, 0.03))
        p.add("box", "shirt", (0, CHEST_D * 0.5 + 0.026, 0.9), (w * 0.22, 0.012, 0.16), bevel=-1)  # open front
        for sx in (-1, 1):
            p.add("box", "jacket", (sx * w * 0.19, CHEST_D * 0.5 + 0.034, 0.89), (0.08, 0.02, 0.18), rot=(0, sx * 0.35, sx * 0.25), bevel=-1)  # lapels
        _skin(p, arm, "chest")
        p = Part("Apron_" + m)
        p.add("lathe", "cream", size=(0.8, ys, 1), seg=10, profile=[(0, 0.3), (w * 0.56, 0.3), (w * 0.52, 0.56), (w * 0.52, 0.74),
                                                                     (w * 0.47, 0.9), (0, 0.9)],
              deform=_body_deform(w, d, belly, 0.05, flatten_back=True))
        p.add("box", "cream", (0, 0, 0.645), (w + 0.04, d * 0.95, 0.04), bevel=-1)  # waist tie
        _skin(p, arm, "hips")
        p = Part("Overalls_" + m)
        p.add("lathe", "pants", size=(0.85, ys, 1), seg=10, profile=[(0, 0.56), (w * 0.5, 0.56), (w * 0.52, 0.74), (w * 0.48, 0.87), (0, 0.87)],
              deform=_body_deform(w, d, belly, 0.04, flatten_back=True))
        for sx in (-1, 1):
            p.add("box", "pants", (sx * w * 0.24, 0, 0.97), (0.06, CHEST_D + 0.05, 0.035), bevel=-1)
            p.add("cyl", "brass", (sx * w * 0.22, CHEST_D * 0.5 + belly * 0.6 + 0.04, 0.85), (0.04, 0.04, 0.014), rot=(math.pi / 2, 0, 0), seg=6)
        _skin(p, arm, "chest")
    p = Part("Skirt")
    p.add("lathe", "pants", profile=[(0, 0.66), (0.24, 0.66), (0.3, 0.45), (0.37, 0.12), (0.39, 0.06), (0, 0.06)], seg=10)
    _skin(p, arm, "hips")


def _jaw(v):
    """Egg head: the lower half slightly narrower and pushed forward (a chin that juts, reads at distance)."""
    t = min(1.0, max(0.0, (HZ - v.z) / 0.3))
    v.x *= 1.0 - 0.12 * t
    v.y += 0.03 * t
    return v


def _cap(front_cut, back_cut):
    """Hair cap: a shell over the skull cut by a plane that is high on the forehead and low at the nape."""
    def f(v):
        k = min(1.0, max(0.0, (v.y + 0.2) / 0.4))
        v.z = max(v.z, back_cut + (front_cut - back_cut) * k)
        return v
    return f


def _ring(r, w=0.016):
    """Lathe profile of a flat ring (glasses rims): outward normals, open on the axis."""
    return [(r + w, -0.008), (r + w, 0.008), (r, 0.008), (r, -0.008), (r + w, -0.008)]


def _head(arm, face="a"):
    """face: a = googly cartoon eyes (whites, small pupils looking a bit inward) and heavy brows (game default),
    b = big round dark eyes with a highlight and arched brows, c = small dot eyes, no brows (minimal).
    b and c are exported as townsfolk_face_<x>.glb for comparison benches."""
    p = Part("Head")
    p.add("sphere", "skin", (0, 0.0, HZ), HEAD, sub=2, deform=_jaw)
    for sx in (-1, 1):
        p.add("sphere", "skin", (sx * 0.275, -0.01, HZ), (0.08, 0.12, 0.17), sub=1)  # jug ears
        if face == "b":
            p.add("sphere", "eyes", (sx * 0.1, 0.215, 1.5), (0.12, 0.07, 0.13), sub=2)
            p.add("sphere", "white", (sx * 0.12, 0.25, 1.53), (0.035, 0.015, 0.035), sub=1)
            p.add("box", "hair", (sx * 0.1, 0.212, 1.6), (0.14, 0.04, 0.035), rot=(0, sx * -0.25, 0), bevel=0.008)
        elif face == "c":
            p.add("sphere", "eyes", (sx * 0.1, 0.228, 1.5), (0.05, 0.03, 0.06), sub=1)
        else:
            p.add("sphere", "white", (sx * 0.1, 0.212, 1.5), (0.15, 0.08, 0.17), sub=2)
            p.add("sphere", "eyes", (sx * 0.088, 0.25, 1.49), (0.055, 0.03, 0.065), sub=1)
            p.add("box", "hair", (sx * 0.105, 0.208, 1.605), (0.15, 0.045, 0.04), rot=(0, sx * -0.18, 0), bevel=0.01)  # heavy brows
    if face == "c":
        p.add("sphere", "lips", (0, 0.232, 1.3), (0.07, 0.02, 0.02), sub=1)
    else:
        p.add("box", "lips", (0, 0.232, 1.3), (0.15 if face == "a" else 0.1, 0.03, 0.03), bevel=-1)  # wide grin line
    _skin(p, arm, "head")
    for name, (kind, size, loc) in {"Round": ("sphere", (0.16, 0.15, 0.15), (0, 0.29, 1.42)),
                                    "Long": ("box", (0.085, 0.2, 0.12), (0, 0.32, 1.43)),
                                    "Big": ("sphere", (0.22, 0.2, 0.19), (0, 0.3, 1.4))}.items():
        p = Part("Nose_" + name)
        p.add(kind, "skin", loc, size, bevel=0.025 if kind == "box" else 0.0, sub=2)
        _skin(p, arm, "head")
    cap = ("sphere", (0, -0.01, HZ + 0.01), (HEAD[0] + 0.04, HEAD[1] + 0.04, HEAD[2] + 0.04))
    hair = {
        "Short": [cap + (_cap(1.62, 1.32),)],
        "Long": [cap + (_cap(1.62, 1.32),), ("sphere", (0, -0.17, 1.26), (0.56, 0.24, 0.62), None),
                 ("sphere", (0.26, -0.04, 1.33), (0.1, 0.26, 0.42), None), ("sphere", (-0.26, -0.04, 1.33), (0.1, 0.26, 0.42), None)],
        "Bun": [cap + (_cap(1.62, 1.32),), ("sphere", (0, -0.25, 1.72), (0.22, 0.22, 0.2), None)],
        "Slick": [("sphere", (0, -0.01, HZ + 0.01), (HEAD[0] + 0.02, HEAD[1] + 0.02, HEAD[2] + 0.025), _cap(1.64, 1.38))],
    }
    for name, prims in hair.items():
        p = Part("Hair_" + name)
        for kind, loc, size, deform in prims:
            p.add(kind, "hair", loc, size, bevel=0.035 if kind == "box" else 0.0, sub=2, deform=deform)
        _skin(p, arm, "head")
    beards = {
        "Full": [("box", (0, 0.13, 1.24), (0.48, 0.24, 0.22)), ("box", (0, 0.18, 1.12), (0.32, 0.16, 0.18))],
        "Goatee": [("box", (0, 0.21, 1.18), (0.11, 0.09, 0.13))],
        "Chops": [("box", (0.25, 0.06, 1.36), (0.08, 0.18, 0.24)), ("box", (-0.25, 0.06, 1.36), (0.08, 0.18, 0.24))],
    }
    for name, prims in beards.items():
        p = Part("Beard_" + name)
        for kind, loc, size in prims:
            p.add(kind, "beard", loc, size, bevel=0.04)
        _skin(p, arm, "head")
    staches = {
        "Walrus": [("box", (0, 0.255, 1.33), (0.27, 0.07, 0.09), (0, 0, 0)),
                   ("box", (0.12, 0.245, 1.29), (0.07, 0.06, 0.08), (0, 0.3, 0)), ("box", (-0.12, 0.245, 1.29), (0.07, 0.06, 0.08), (0, -0.3, 0))],
        "Handlebar": [("box", (0.06, 0.265, 1.335), (0.13, 0.05, 0.05), (0, 0.2, 0)),
                      ("box", (-0.06, 0.265, 1.335), (0.13, 0.05, 0.05), (0, -0.2, 0)),
                      ("box", (0.125, 0.255, 1.37), (0.04, 0.04, 0.08), (0, 0.35, 0)),
                      ("box", (-0.125, 0.255, 1.37), (0.04, 0.04, 0.08), (0, -0.35, 0))],
        "Thin": [("box", (0, 0.255, 1.34), (0.17, 0.03, 0.025), (0, 0, 0))],
    }
    for name, prims in staches.items():
        p = Part("Mustache_" + name)
        for kind, loc, size, rot in prims:
            p.add(kind, "beard", loc, size, rot=rot, bevel=-1)
        _skin(p, arm, "head")


def _hats(arm):
    z = 1.66  # pulled low on the big round skull, just over the brows
    hats = {
        "Cowboy": [("lathe", "hat", [(0, z), (0.46, z), (0.5, z + 0.07), (0.25, z + 0.04), (0.24, z + 0.24), (0.17, z + 0.27), (0.08, z + 0.22), (0, z + 0.23)], 10),
                   ("lathe", "leather", [(0.247, z + 0.04), (0.245, z + 0.09)], 10)],
        "Bowler": [("lathe", "hat", [(0, z - 0.01), (0.32, z - 0.01), (0.34, z + 0.03), (0.25, z + 0.03), (0.25, z + 0.13), (0.17, z + 0.24), (0, z + 0.26)], 10)],
        "Top": [("lathe", "hat", [(0, z - 0.01), (0.33, z - 0.01), (0.35, z + 0.03), (0.23, z + 0.03), (0.27, z + 0.46), (0, z + 0.46)], 10),
                ("lathe", "accent", [(0.235, z + 0.04), (0.242, z + 0.11)], 10)],
        "Straw": [("lathe", "hay", [(0, z), (0.52, z), (0.54, z + 0.03), (0.25, z + 0.03), (0.22, z + 0.18), (0, z + 0.19)], 12),
                  ("lathe", "cloth_red", [(0.25, z + 0.03), (0.243, z + 0.07)], 12)],
        "Cap": [("lathe", "hat", [(0, z - 0.02), (0.26, z - 0.02), (0.27, z + 0.11), (0, z + 0.13)], 10),
                ("box", "leather", (0, 0.3, z - 0.01), (0.3, 0.16, 0.025))],
        "Miner": [("lathe", "hat", [(0, z - 0.01), (0.3, z - 0.01), (0.32, z + 0.03), (0.27, z + 0.05), (0.26, z + 0.17), (0.12, z + 0.23), (0, z + 0.23)], 10),
                  ("cyl", "brass", (0, 0.27, z + 0.12), (0.13, 0.13, 0.06), (math.pi / 2, 0, 0)),
                  ("cyl", "lamp_glow", (0, 0.3, z + 0.12), (0.09, 0.09, 0.02), (math.pi / 2, 0, 0))],
        "Bonnet": [("lathe", "white", [(0, z - 0.03), (0.27, z - 0.03), (0.3, z + 0.03), (0.25, z + 0.13), (0.14, z + 0.19), (0, z + 0.19)], 10),
                   ("box", "white", (0, -0.25, z - 0.1), (0.44, 0.08, 0.28))],
        "Sheriff": [("lathe", "hat", [(0, z), (0.48, z), (0.52, z + 0.06), (0.25, z + 0.035), (0.24, z + 0.21), (0.16, z + 0.23), (0, z + 0.2)], 10),
                    ("box", "gold", (0, 0.248, z + 0.11), (0.08, 0.025, 0.08))],
    }
    for name, prims in hats.items():
        p = Part("Hat_" + name)
        for pr in prims:
            if pr[0] == "lathe":
                p.add("lathe", pr[1], profile=pr[2], seg=max(10, pr[3]))
            elif pr[0] == "cyl":
                p.add("cyl", pr[1], pr[2], pr[3], rot=pr[4], seg=8)
            else:
                p.add(pr[0], pr[1], pr[2], pr[3], bevel=-1)
        _skin(p, arm, "head")


def _accessories(arm):
    def part(name, bone, prims):
        p = Part("Acc_" + name)
        for kind, m, loc, size, *rest in prims:
            if kind == "ring":
                p.add("lathe", m, loc, (1, 1, 1), rot=(math.pi / 2, 0, 0), seg=10, profile=_ring(size), cap=False)
            else:
                p.add(kind, m, loc, size, rot=rest[0] if rest else (0, 0, 0), seg=6, bevel=-1)
        _skin(p, arm, bone)
    part("Star", "chest", [("cyl", "gold", (0.11, CHEST_D * 0.5 + 0.03, 0.88), (0.11, 0.11, 0.02), (math.pi / 2, 0, 0)),
                           ("box", "gold", (0.11, CHEST_D * 0.5 + 0.04, 0.88), (0.03, 0.01, 0.12))])
    part("Glasses", "head", [("ring", "brass", (0.1, 0.262, 1.5), 0.08), ("ring", "brass", (-0.1, 0.262, 1.5), 0.08),
                             ("box", "brass", (0, 0.27, 1.51), (0.05, 0.012, 0.012))])
    part("Bowtie", "chest", [("box", "accent", (0.05, CHEST_D * 0.5, 1.02), (0.09, 0.04, 0.08), (0, 0.3, 0)),
                             ("box", "accent", (-0.05, CHEST_D * 0.5, 1.02), (0.09, 0.04, 0.08), (0, -0.3, 0))])
    part("Scarf", "chest", [("box", "accent", (0, 0.03, 1.02), (0.38, 0.34, 0.08), (0, 0, 0)),
                            ("box", "accent", (0, CHEST_D * 0.5 + 0.01, 0.93), (0.15, 0.04, 0.15), (0, 0, 0.78))])
    part("Satchel", "chest", [("box", "leather", (-0.28, 0.1, 0.62), (0.08, 0.28, 0.24), (0, 0, 0)),
                              ("box", "leather", (0.02, CHEST_D * 0.5 + 0.03, 0.82), (0.045, 0.02, 0.5), (0, -0.75, 0))])
    part("Banjo", "chest", [("cyl", "cream", (0.05, 0.27, 0.74), (0.3, 0.3, 0.05), (math.pi / 2, 0, 0)),
                            ("box", "wood_dark", (-0.17, 0.29, 0.92), (0.05, 0.03, 0.5), (0, 0.9, 0))])
    part("Garters", "arm_up_l", [("cyl", "accent", (0.285, 0, 0.87), (0.155, 0.155, 0.035))])
    part("Garters2", "arm_up_r", [("cyl", "accent", (-0.285, 0, 0.87), (0.155, 0.155, 0.035))])
    part("Watch", "chest", [("box", "gold", (-0.06, CHEST_D * 0.5 + 0.04, 0.76), (0.15, 0.012, 0.012), (0, 0, 0.3))])


# ------------------------------------------------------------------ animation
def _pose(arm, rot, loc=None):
    for pb in arm.pose.bones:
        r = rot.get(pb.name, (0, 0, 0))
        pb.rotation_mode = "XYZ"
        pb.rotation_euler = r
        pb.location = (loc or {}).get(pb.name, (0, 0, 0))


def _key(arm, f):
    for pb in arm.pose.bones:
        pb.keyframe_insert("rotation_euler", frame=f)
        pb.keyframe_insert("location", frame=f)


def _action(arm, name, frames, fn, step=2):
    """fn(t in [0, 1)) -> (rotations {bone: (x, y, z)}, locations {bone: (x, y, z)})."""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    arm.animation_data.action = act
    for f in list(range(0, frames, step)) + [frames]:
        rot, loc = fn((f % frames) / frames if f < frames else 0.0)
        _pose(arm, rot, loc)
        _key(arm, f)


S = math.sin
TAU = 2 * math.pi


def _sit(extra=None):
    def fn(t):
        b = S(t * TAU) * 0.03
        rot = {"leg_up_l": (1.5, 0, 0.05), "leg_up_r": (1.5, 0, -0.05), "leg_lo_l": (-1.45, 0, 0), "leg_lo_r": (-1.45, 0, 0),
               "foot_l": (0.0, 0, 0), "arm_up_l": (0.35, 0, -0.08), "arm_up_r": (0.35, 0, 0.08),
               "arm_lo_l": (0.6, 0, 0), "arm_lo_r": (0.6, 0, 0), "chest": (-0.05 + b, 0, 0), "head": (b, 0, 0)}
        if extra:
            rot.update(extra(t))
        return rot, {"hips": (0, -(HIP - SEAT), 0)}  # hips bone points up: local -Y lowers the body
    return fn


def _walk(amp, lean, arm_amp, elbow, bob, sway=0.0, stagger=0.0):
    def fn(t):
        ph = t * TAU
        st = S(ph * 0.5) * stagger
        return ({"leg_up_l": (S(ph) * amp + st, 0, 0), "leg_up_r": (-S(ph) * amp + st, 0, 0),
                 "leg_lo_l": (-max(0.0, -S(ph + 0.6)) * amp * 1.4, 0, 0), "leg_lo_r": (-max(0.0, S(ph + 0.6)) * amp * 1.4, 0, 0),
                 "foot_l": (max(0.0, S(ph)) * 0.2, 0, 0), "foot_r": (max(0.0, -S(ph)) * 0.2, 0, 0),
                 "arm_up_l": (-S(ph) * arm_amp, 0, -0.08 - sway * 0.6), "arm_up_r": (S(ph) * arm_amp, 0, 0.08 + sway * 0.6),
                 "arm_lo_l": (elbow, 0, 0), "arm_lo_r": (elbow, 0, 0),
                 "spine": (-lean, S(ph) * 0.06, S(ph * 0.5) * sway), "chest": (0, -S(ph) * 0.08, S(ph * 0.5) * sway),
                 "head": (lean * 0.5, 0, -S(ph * 0.5) * sway * 1.3)},
                {"hips": (0, abs(S(ph)) * bob - bob * 0.5, 0)})
    return fn


def _anims(arm):
    arm.animation_data_create()
    _action(arm, "idle_loop", 60, lambda t: ({"chest": (S(t * TAU) * 0.02, 0, 0), "head": (S(t * TAU + 1) * 0.03, S(t * TAU * 0.5) * 0.08, 0),
                                              "arm_up_l": (0.02, 0, -0.06 - S(t * TAU) * 0.02), "arm_up_r": (0.02, 0, 0.06 + S(t * TAU) * 0.02),
                                              "arm_lo_l": (0.15, 0, 0), "arm_lo_r": (0.15, 0, 0)}, {}), step=4)
    _action(arm, "walk_loop", 24, _walk(0.5, 0.04, 0.45, 0.25, 0.04))
    _action(arm, "run_loop", 16, _walk(0.85, 0.22, 0.8, 1.3, 0.08))
    _action(arm, "drunk_loop", 48, _walk(0.4, 0.1, 0.3, 0.2, 0.06, sway=0.22, stagger=0.25))
    _action(arm, "sit_loop", 60, _sit(), step=4)
    _action(arm, "sit_drink_loop", 60, _sit(lambda t: {"arm_up_r": (0.9 + max(0, S(t * TAU)) * 0.4, 0, 0.1),
                                                        "arm_lo_r": (1.6 + max(0, S(t * TAU)) * 0.6, 0, 0),
                                                        "head": (max(0, S(t * TAU)) * 0.3, 0, 0)}), step=3)
    _action(arm, "talk_loop", 48, lambda t: ({"arm_up_l": (0.3 + S(t * TAU) * 0.25, 0, -0.25), "arm_lo_l": (1.0 + S(t * TAU * 2) * 0.3, 0, 0),
                                              "arm_up_r": (0.2 + S(t * TAU + 2) * 0.15, 0, 0.15), "arm_lo_r": (0.7, 0, 0),
                                              "head": (S(t * TAU * 2) * 0.08, S(t * TAU) * 0.15, 0), "chest": (0, S(t * TAU) * 0.06, 0)}, {}))
    _action(arm, "serve", 30, lambda t: ({"arm_up_r": (S(t * math.pi) * 1.3, 0, 0.1), "arm_lo_r": (0.4 - S(t * math.pi) * 0.3, 0, 0),
                                          "chest": (-S(t * math.pi) * 0.12, 0, 0), "head": (-S(t * math.pi) * 0.1, 0, 0)}, {}))
    _action(arm, "pickup", 30, lambda t: ({"spine": (-S(t * math.pi) * 0.7, 0, 0), "chest": (-S(t * math.pi) * 0.3, 0, 0),
                                           "arm_up_l": (S(t * math.pi) * 0.9, 0, 0), "arm_up_r": (S(t * math.pi) * 0.9, 0, 0),
                                           "leg_up_l": (S(t * math.pi) * 0.5, 0, 0), "leg_up_r": (S(t * math.pi) * 0.5, 0, 0),
                                           "leg_lo_l": (-S(t * math.pi) * 0.9, 0, 0), "leg_lo_r": (-S(t * math.pi) * 0.9, 0, 0)},
                                          {"hips": (0, -S(t * math.pi) * 0.1, 0)}))
    _action(arm, "drink_loop", 60, lambda t: ({"arm_up_r": (0.9 + max(0, S(t * TAU)) * 0.5, 0, 0.1), "arm_lo_r": (1.7 + max(0, S(t * TAU)) * 0.5, 0, 0),
                                               "head": (max(0, S(t * TAU)) * 0.35, 0, 0), "chest": (max(0, S(t * TAU)) * 0.06, 0, 0)}, {}), step=3)
    _action(arm, "laugh_loop", 24, lambda t: ({"chest": (0.15 + S(t * TAU * 2) * 0.06, 0, 0), "head": (0.3 + S(t * TAU * 2) * 0.08, 0, 0),
                                               "arm_up_l": (0.4, 0, -0.1), "arm_up_r": (0.4, 0, 0.1), "arm_lo_l": (1.4, 0, 0), "arm_lo_r": (1.4, 0, 0)},
                                              {"hips": (0, abs(S(t * TAU * 2)) * 0.03, 0)}))
    _action(arm, "angry_loop", 16, lambda t: ({"arm_up_l": (0.5, 0, -1.9 - S(t * TAU) * 0.3), "arm_up_r": (0.5, 0, 1.9 + S(t * TAU) * 0.3),
                                               "arm_lo_l": (0.8, 0, 0), "arm_lo_r": (0.8, 0, 0), "chest": (-0.1, S(t * TAU) * 0.1, 0),
                                               "head": (-0.1 + S(t * TAU * 2) * 0.1, 0, 0)},
                                              {"hips": (0, abs(S(t * TAU)) * 0.08, 0)}))
    _action(arm, "cheer_loop", 24, lambda t: ({"arm_up_l": (0.2, 0, -2.6), "arm_up_r": (0.2, 0, 2.6), "arm_lo_l": (0.3 + S(t * TAU) * 0.3, 0, 0),
                                               "arm_lo_r": (0.3 - S(t * TAU) * 0.3, 0, 0), "head": (0.2, 0, 0)},
                                              {"hips": (0, abs(S(t * TAU)) * 0.06, 0)}))
    _action(arm, "work_loop", 40, lambda t: ({"arm_up_l": (0.7, 0, -0.1), "arm_up_r": (0.7 + S(t * TAU) * 0.15, 0, 0.1),
                                              "arm_lo_l": (0.9 + S(t * TAU * 2) * 0.2, 0, 0), "arm_lo_r": (1.0 - S(t * TAU * 2) * 0.25, 0, 0),
                                              "chest": (-0.15, S(t * TAU) * 0.05, 0), "head": (-0.25, 0, 0)}, {}))
    arm.animation_data.action = None
    _pose(arm, {})


def _townsfolk(face):
    arm = _armature()
    _limbs(arm)
    _torsos(arm)
    _head(arm, face)
    _hats(arm)
    _accessories(arm)
    _anims(arm)
    return True  # carries animations


@asset(family="characters", budget=12000)
def townsfolk():
    return _townsfolk("a")


@asset(family="characters", budget=12000)
def townsfolk_face_b():
    """Face proposal B (comparison only, not loaded by the game)."""
    return _townsfolk("b")


@asset(family="characters", budget=12000)
def townsfolk_face_c():
    """Face proposal C (comparison only, not loaded by the game)."""
    return _townsfolk("c")
