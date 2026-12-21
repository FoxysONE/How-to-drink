"""Modular low-poly townsfolk: one shared skeleton, rigidly skinned parts, shared animations.
Style: deadpan absurd comedy (long thumb heads, bulging pin-pupil eyes, clenched grimace, adult bodies, mottled facets).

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
import random
import bpy
from mathutils import Vector
from core import Part, asset, PALETTE

PALETTE.setdefault("sleeve", "EFE3C8")

BONES = {  # name: (head, tail, parent, roll-up vector)
    "root": ((0, 0, 0), (0, 0.2, 0), None, (0, 0, 1)),
    "hips": ((0, 0, 0.92), (0, 0, 1.04), "root", (0, -1, 0)),
    "spine": ((0, 0, 1.04), (0, 0, 1.22), "hips", (0, -1, 0)),
    "chest": ((0, 0, 1.22), (0, 0, 1.44), "spine", (0, -1, 0)),
    "neck": ((0, 0, 1.44), (0, 0, 1.52), "chest", (0, -1, 0)),
    "head": ((0, 0, 1.52), (0, 0, 1.86), "neck", (0, -1, 0)),
}
for s, sx in (("l", 1), ("r", -1)):
    BONES.update({
        "arm_up_" + s: ((0.25 * sx, 0, 1.41), (0.27 * sx, 0, 1.14), "chest", (0, 1, 0)),
        "arm_lo_" + s: ((0.27 * sx, 0, 1.14), (0.28 * sx, 0, 0.9), "arm_up_" + s, (0, 1, 0)),
        "hand_" + s: ((0.28 * sx, 0, 0.9), (0.28 * sx, 0, 0.8), "arm_lo_" + s, (0, 1, 0)),
        "leg_up_" + s: ((0.1 * sx, 0, 0.9), (0.1 * sx, 0, 0.5), "hips", (0, 1, 0)),
        "leg_lo_" + s: ((0.1 * sx, 0, 0.5), (0.1 * sx, 0, 0.1), "leg_up_" + s, (0, 1, 0)),
        "foot_" + s: ((0.1 * sx, 0, 0.1), (0.1 * sx, 0.14, 0.03), "leg_lo_" + s, (0, 0, 1)),
    })

MORPHS = {"Slim": (0.34, 0.22, 0.0), "Medium": (0.4, 0.25, 0.02), "Large": (0.46, 0.3, 0.1)}  # width, depth, belly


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
    o = part.build()
    _mottle(o)
    o.parent = arm
    mod = o.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    return o


def _mottle(o):
    """Per-face brightness jitter in a colour attribute: the faceted, slightly dirty low-poly finish.
    Godot multiplies it into the tint (CharacterVisual._merge). Seeded by name: stable exports."""
    rng = random.Random(o.name)
    ca = o.data.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for poly in o.data.polygons:
        k = rng.uniform(0.8, 1.0)
        for li in poly.loop_indices:
            ca.data[li].color = (k, k, k, 1.0)


def _limbs(arm):
    for s, sx in (("l", 1), ("r", -1)):
        p = Part("ArmUp_" + s.upper())
        p.add("cyl", "sleeve", (0.26 * sx, 0, 1.27), (0.13, 0.13, 0.3), seg=6, taper=0.9)
        p.add("sphere", "sleeve", (0.245 * sx, 0, 1.395), (0.14, 0.15, 0.13), sub=2)  # round shoulder, no spikes
        _skin(p, arm, "arm_up_" + s)
        p = Part("ArmLo_" + s.upper())
        p.add("cyl", "sleeve", (0.275 * sx, 0, 1.02), (0.11, 0.11, 0.26), seg=6, taper=0.85)
        p.add("cyl", "shirt", (0.28 * sx, 0, 0.9), (0.1, 0.1, 0.04), seg=6)
        _skin(p, arm, "arm_lo_" + s)
        p = Part("Hand_" + s.upper())
        p.add("box", "skin", (0.28 * sx, 0.005, 0.86), (0.05, 0.095, 0.08), bevel=0.012)  # palm, faces the leg
        for i, fy in enumerate((-0.033, -0.011, 0.011, 0.033)):  # four knobbly fingers, a little curled
            p.add("box", "skin", (0.28 * sx - 0.004 * sx, fy, 0.79 + abs(fy) * 0.5), (0.032, 0.02, 0.075 - abs(fy) * 0.4),
                  rot=(0, sx * 0.12, 0), bevel=0.006)
        p.add("box", "skin", (0.28 * sx - 0.03 * sx, 0.055, 0.83), (0.026, 0.024, 0.06), rot=(-0.35, 0, 0), bevel=0.006)  # thumb
        _skin(p, arm, "hand_" + s)
        p = Part("LegUp_" + s.upper())
        p.add("cyl", "pants", (0.1 * sx, 0, 0.7), (0.17, 0.18, 0.42), seg=6, taper=0.85)
        _skin(p, arm, "leg_up_" + s)
        p = Part("LegLo_" + s.upper())
        p.add("cyl", "pants", (0.1 * sx, 0, 0.36), (0.14, 0.15, 0.3), seg=6, taper=0.9)
        p.add("cyl", "boots", (0.1 * sx, 0, 0.16), (0.15, 0.16, 0.2), seg=6)
        _skin(p, arm, "leg_lo_" + s)
        p = Part("Foot_" + s.upper())
        p.add("box", "boots", (0.1 * sx, 0.05, 0.04), (0.14, 0.26, 0.08), bevel=0.025)
        p.add("box", "leather", (0.1 * sx, 0.06, 0.005), (0.14, 0.26, 0.012), bevel=-1)
        _skin(p, arm, "foot_" + s)
    p = Part("Neck")
    p.add("cyl", "skin", (0, 0, 1.48), (0.12, 0.12, 0.1), seg=6)
    _skin(p, arm, "neck")
    p = Part("Pelvis")
    p.add("box", "pants", (0, 0, 0.93), (0.3, 0.2, 0.16), bevel=0.04)
    p.add("box", "leather", (0, 0, 1.02), (0.32, 0.22, 0.05), bevel=0.01)
    p.add("box", "brass", (0, 0.115, 1.02), (0.07, 0.015, 0.05), bevel=-1)
    _skin(p, arm, "hips")


CHEST_D = 0.24  # upper-chest depth shared by every morph: collars, ties and badges sit at one depth


def _body_deform(w, d, belly, grow=0.0, flatten_back=False):
    """Shapes a torso lathe: oval section, the shared upper-chest depth, a belly that bulges forward
    (part of the silhouette, not a ball stuck on it) and, for front-only garments, the back pushed inside."""
    def f(v):
        t = min(1.0, max(0.0, (v.z - 1.27) / 0.1))
        v.y *= (d + (CHEST_D - d) * t) / d
        b = max(0.0, 1.0 - abs(v.z - 1.12) / 0.18)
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
    """Half-width profile, hips -> waist -> chest -> shoulders, clipped to [lo, hi]."""
    pts = [(w * 0.43 + flare, 0.86), (w * 0.42 + flare * 0.5, 0.98), (w * 0.43, 1.08), (w * 0.47, 1.22),
           (w * 0.52, 1.35), (w * 0.47, 1.43), (0.09, 1.49)]
    out = [(r + grow, z) for r, z in pts if lo - 1e-6 <= z <= hi + 1e-6]
    return [(0, out[0][1])] + out + [(0, out[-1][1])]


def _torsos(arm):
    for m, (w, d, belly) in MORPHS.items():
        ys = d / w  # lathe radius is in half-width units: scale Y to the morph depth
        p = Part("Torso_" + m)
        p.add("lathe", "shirt", size=(1, ys, 1), seg=8, profile=_torso_profile(w, 0.98, 1.49, 0.0), deform=_body_deform(w, d, belly))
        p.add("box", "shirt", (0, CHEST_D * 0.47, 1.42), (0.13, 0.03, 0.07), bevel=0.01)  # collar
        _skin(p, arm, "chest")
        p = Part("Vest_" + m)
        p.add("lathe", "vest", size=(1, ys, 1), seg=8, profile=_torso_profile(w, 0.98, 1.43, 0.018), deform=_body_deform(w, d, belly, 0.012))
        p.add("box", "shirt", (0, CHEST_D * 0.53 + 0.012, 1.36), (w * 0.2, 0.012, 0.14), bevel=-1)  # V opening
        for i, z in enumerate((1.25, 1.17, 1.09)):
            p.add("cyl", "brass", (0, CHEST_D * 0.5 + belly * 1.3 * (1 if i else 0.6) + 0.03, z), (0.022, 0.022, 0.012), rot=(math.pi / 2, 0, 0), seg=6)
        _skin(p, arm, "chest")
        p = Part("Jacket_" + m)
        p.add("lathe", "jacket", size=(1, ys, 1), seg=8, profile=_torso_profile(w, 0.86, 1.45, 0.035, flare=0.03), deform=_body_deform(w, d, belly, 0.03))
        p.add("box", "shirt", (0, CHEST_D * 0.55 + 0.026, 1.34), (w * 0.22, 0.012, 0.18), bevel=-1)  # open front
        for sx in (-1, 1):
            p.add("box", "jacket", (sx * w * 0.2, CHEST_D * 0.55 + 0.034, 1.33), (0.075, 0.02, 0.2), rot=(0, sx * 0.35, sx * 0.25), bevel=-1)  # lapels
        _skin(p, arm, "chest")
        p = Part("Apron_" + m)
        p.add("lathe", "cream", size=(0.8, ys, 1), seg=10, profile=[(0, 0.62), (w * 0.55, 0.62), (w * 0.49, 0.9), (w * 0.47, 1.1),
                                                                     (w * 0.45, 1.3), (0, 1.3)],
              deform=_body_deform(w, d, belly, 0.05, flatten_back=True))
        p.add("box", "cream", (0, 0, 1.02), (w + 0.06, d * 0.9, 0.04), bevel=-1)  # waist tie
        _skin(p, arm, "hips")
        p = Part("Overalls_" + m)
        p.add("lathe", "pants", size=(0.85, ys, 1), seg=10, profile=[(0, 0.96), (w * 0.47, 0.96), (w * 0.47, 1.1), (w * 0.45, 1.27), (0, 1.27)],
              deform=_body_deform(w, d, belly, 0.04, flatten_back=True))
        for sx in (-1, 1):
            p.add("box", "pants", (sx * w * 0.24, 0, 1.4), (0.05, CHEST_D + 0.05, 0.03), bevel=-1)
            p.add("cyl", "brass", (sx * w * 0.22, CHEST_D * 0.5 + belly * 0.6 + 0.04, 1.25), (0.03, 0.03, 0.012), rot=(math.pi / 2, 0, 0), seg=6)
        _skin(p, arm, "chest")
    p = Part("Skirt")
    p.add("lathe", "pants", profile=[(0, 1.02), (0.2, 1.02), (0.26, 0.7), (0.34, 0.2), (0.36, 0.12), (0, 0.12)], seg=10)
    _skin(p, arm, "hips")


def _head_sections(grow=0.0):
    """Long 'thumb' head that flows straight into a thick neck: no chin, no jaw line (deadpan absurd look)."""
    rows = [(1.40, 0.125, 0.115), (1.50, 0.14, 0.135), (1.62, 0.148, 0.145), (1.75, 0.153, 0.15),
            (1.86, 0.145, 0.142), (1.94, 0.115, 0.112), (1.99, 0.06, 0.058), (2.0, 0.0, 0.0)]
    return [((0, 0, z), (w + grow) if w else 0.0, (d + grow) if d else 0.0) for z, w, d in rows]


def _cap(front_cut, back_cut):
    """Hair cap: a shell over the skull cut by a plane that is high on the forehead and low at the nape."""
    def f(v):
        k = min(1.0, max(0.0, (v.y + 0.12) / 0.24))
        v.z = max(v.z, back_cut + (front_cut - back_cut) * k)
        return v
    return f


def _ring(r, w=0.012):
    """Lathe profile of a flat ring (glasses rims): outward normals, open on the axis."""
    return [(r + w, -0.006), (r + w, 0.006), (r, 0.006), (r, -0.006), (r + w, -0.006)]


EYE_Z = 1.75


def _head(arm, face="a"):
    """face: a = huge bulging eyes with pin pupils staring a bit cross-eyed (game default),
    b = same eyes with heavy upper lids (tired, suspicious), c = smaller bulging eyes, pupils apart (dazed).
    b and c are exported as townsfolk_face_<x>.glb for comparison benches."""
    p = Part("Head")
    p.loft("skin", _head_sections(), seg=10)
    eye = {"a": 0.145, "b": 0.145, "c": 0.115}[face]
    for sx in (-1, 1):
        p.add("sphere", "skin", (sx * 0.152, -0.005, 1.72), (0.035, 0.06, 0.085), sub=1)  # small flat ears
        p.add("sphere", "white", (sx * 0.072, 0.13, EYE_Z), (eye, eye * 0.95, eye), sub=2)  # bulging eyeball
        px = {"a": 0.052, "b": 0.06, "c": 0.085}[face]
        p.add("sphere", "eyes", (sx * px, 0.132 + eye * 0.47, EYE_Z - 0.006), (0.024, 0.012, 0.026), sub=1)  # pin pupil
        if face == "b":
            p.add("sphere", "skin", (sx * 0.068, 0.13, EYE_Z + 0.03), (eye * 1.06, eye * 1.0, eye * 0.6), sub=2)  # droopy lid
        p.add("box", "hair", (sx * 0.075, 0.16, EYE_Z + 0.085), (0.09, 0.02, 0.016), rot=(0, sx * 0.12, 0), bevel=-1)  # thin worried brows
    p.add("box", "skin", (0, 0.145, EYE_Z + 0.06), (0.25, 0.03, 0.04), bevel=0.01)  # brow ridge over the eyes
    p.add("box", "lips", (0, 0.142, 1.6), (0.12, 0.03, 0.04), bevel=0.006)  # tight grimace
    p.add("box", "white", (0, 0.153, 1.6), (0.1, 0.012, 0.022), bevel=-1)  # clenched teeth
    p.add("box", "lips", (0, 0.159, 1.6), (0.1, 0.004, 0.003), bevel=-1)  # tooth line
    _skin(p, arm, "head")
    for name, (kind, size, loc) in {"Round": ("sphere", (0.055, 0.06, 0.07), (0, 0.17, 1.68)),
                                    "Long": ("box", (0.04, 0.06, 0.12), (0, 0.165, 1.69)),
                                    "Big": ("sphere", (0.08, 0.08, 0.09), (0, 0.175, 1.675))}.items():
        p = Part("Nose_" + name)
        p.add(kind, "skin", loc, size, bevel=0.012 if kind == "box" else 0.0, sub=1)
        _skin(p, arm, "head")
    hair = {"Short": (0.012, _cap(1.86, 1.66), []),
            "Long": (0.012, _cap(1.86, 1.66), [("sphere", (0, -0.09, 1.66), (0.32, 0.14, 0.44)),
                                               ("sphere", (0.15, -0.01, 1.7), (0.06, 0.16, 0.3)),
                                               ("sphere", (-0.15, -0.01, 1.7), (0.06, 0.16, 0.3))]),
            "Bun": (0.012, _cap(1.86, 1.66), [("sphere", (0, -0.13, 1.94), (0.14, 0.14, 0.13))]),
            "Slick": (0.007, _cap(1.88, 1.7), [])}
    for name, (grow, cut, extra) in hair.items():
        p = Part("Hair_" + name)
        p.loft("hair", _head_sections(grow), seg=10)
        for v in p.bm.verts:
            v.co = cut(v.co.copy())
        for kind, loc, size in extra:
            p.add(kind, "hair", loc, size, sub=2)
        _skin(p, arm, "head")
    beards = {
        "Full": [("box", (0, 0.075, 1.55), (0.31, 0.17, 0.2)), ("box", (0, 0.11, 1.44), (0.22, 0.11, 0.13))],
        "Goatee": [("box", (0, 0.14, 1.53), (0.07, 0.05, 0.09))],
        "Chops": [("box", (0.148, 0.04, 1.64), (0.04, 0.11, 0.16)), ("box", (-0.148, 0.04, 1.64), (0.04, 0.11, 0.16))],
    }
    for name, prims in beards.items():
        p = Part("Beard_" + name)
        for kind, loc, size in prims:
            p.add(kind, "beard", loc, size, bevel=0.03)
        _skin(p, arm, "head")
    staches = {
        "Walrus": [("box", (0, 0.158, 1.635), (0.16, 0.045, 0.05), (0, 0, 0))],
        "Handlebar": [("box", (0.04, 0.16, 1.637), (0.08, 0.03, 0.024), (0, 0.25, 0)),
                      ("box", (-0.04, 0.16, 1.637), (0.08, 0.03, 0.024), (0, -0.25, 0)),
                      ("box", (0.088, 0.152, 1.655), (0.022, 0.02, 0.04), (0, 0, 0)),
                      ("box", (-0.088, 0.152, 1.655), (0.022, 0.02, 0.04), (0, 0, 0))],
        "Thin": [("box", (0, 0.157, 1.632), (0.1, 0.02, 0.016), (0, 0, 0))],
    }
    for name, prims in staches.items():
        p = Part("Mustache_" + name)
        for kind, loc, size, rot in prims:
            p.add(kind, "beard", loc, size, rot=rot, bevel=-1)
        _skin(p, arm, "head")


def _hats(arm):
    z = 1.9  # on the tall head, just over the brow ridge
    hats = {
        "Cowboy": [("lathe", "hat", [(0, z), (0.3, z), (0.31, z + 0.03), (0.17, z + 0.03), (0.16, z + 0.16), (0.12, z + 0.17), (0, z + 0.15)], 8),
                   ("lathe", "leather", [(0.165, z + 0.03), (0.163, z + 0.06)], 8)],
        "Bowler": [("lathe", "hat", [(0, z - 0.01), (0.22, z - 0.01), (0.23, z + 0.01), (0.17, z + 0.02), (0.17, z + 0.1), (0.1, z + 0.17), (0, z + 0.18)], 8)],
        "Top": [("lathe", "hat", [(0, z - 0.01), (0.23, z - 0.01), (0.24, z + 0.01), (0.16, z + 0.02), (0.17, z + 0.3), (0, z + 0.3)], 8),
                ("lathe", "accent", [(0.163, z + 0.03), (0.164, z + 0.08)], 8)],
        "Straw": [("lathe", "hay", [(0, z), (0.34, z), (0.35, z + 0.02), (0.17, z + 0.02), (0.15, z + 0.12), (0, z + 0.13)], 10),
                  ("lathe", "cloth_red", [(0.152, z + 0.02), (0.151, z + 0.05)], 10)],
        "Cap": [("lathe", "hat", [(0, z - 0.02), (0.17, z - 0.02), (0.18, z + 0.08), (0, z + 0.09)], 8),
                ("box", "leather", (0, 0.2, z - 0.01), (0.22, 0.12, 0.02))],
        "Miner": [("lathe", "hat", [(0, z - 0.01), (0.2, z - 0.01), (0.22, z + 0.02), (0.18, z + 0.04), (0.17, z + 0.13), (0.08, z + 0.17), (0, z + 0.17)], 8),
                  ("cyl", "brass", (0, 0.19, z + 0.1), (0.1, 0.1, 0.05), (math.pi / 2, 0, 0)),
                  ("cyl", "lamp_glow", (0, 0.215, z + 0.1), (0.07, 0.07, 0.02), (math.pi / 2, 0, 0))],
        "Bonnet": [("lathe", "white", [(0, z - 0.02), (0.18, z - 0.02), (0.2, z + 0.03), (0.17, z + 0.1), (0.1, z + 0.14), (0, z + 0.14)], 8),
                   ("box", "white", (0, -0.17, z - 0.06), (0.3, 0.06, 0.2))],
        "Sheriff": [("lathe", "hat", [(0, z), (0.33, z), (0.34, z + 0.025), (0.17, z + 0.025), (0.16, z + 0.14), (0.11, z + 0.15), (0, z + 0.13)], 8),
                    ("box", "gold", (0, 0.165, z + 0.07), (0.06, 0.02, 0.06))],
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
                p.add("lathe", m, loc, rot=(math.pi / 2, 0, 0), seg=10, profile=_ring(size), cap=False)
            else:
                p.add(kind, m, loc, size, rot=rest[0] if rest else (0, 0, 0), seg=6, bevel=-1)
        _skin(p, arm, bone)
    part("Star", "chest", [("cyl", "gold", (0.1, 0.19, 1.33), (0.085, 0.085, 0.02), (math.pi / 2, 0, 0)),
                           ("box", "gold", (0.1, 0.2, 1.33), (0.025, 0.01, 0.1))])
    part("Glasses", "head", [("ring", "brass", (0.072, 0.212, EYE_Z), 0.07), ("ring", "brass", (-0.072, 0.212, EYE_Z), 0.07),
                             ("box", "brass", (0, 0.2, EYE_Z + 0.01), (0.03, 0.01, 0.01))])
    part("Bowtie", "chest", [("box", "accent", (0.035, 0.145, 1.41), (0.06, 0.03, 0.05), (0, 0.3, 0)),
                             ("box", "accent", (-0.035, 0.145, 1.41), (0.06, 0.03, 0.05), (0, -0.3, 0))])
    part("Scarf", "chest", [("box", "accent", (0, 0.04, 1.43), (0.3, 0.22, 0.07), (0, 0, 0)),
                            ("box", "accent", (0, 0.14, 1.36), (0.12, 0.03, 0.12), (0, 0, 0.78))])
    part("Satchel", "chest", [("box", "leather", (-0.2, 0.08, 1.0), (0.08, 0.26, 0.22), (0, 0, 0)),
                              ("box", "leather", (0.02, 0.135, 1.22), (0.04, 0.02, 0.52), (0, -0.7, 0))])
    part("Banjo", "chest", [("cyl", "cream", (0.05, 0.17, 1.12), (0.26, 0.26, 0.05), (math.pi / 2, 0, 0)),
                            ("box", "wood_dark", (-0.14, 0.19, 1.3), (0.05, 0.03, 0.5), (0, 0.9, 0))])
    part("Garters", "arm_up_l", [("cyl", "accent", (0.265, 0, 1.25), (0.14, 0.14, 0.03))])
    part("Garters2", "arm_up_r", [("cyl", "accent", (-0.265, 0, 1.25), (0.14, 0.14, 0.03))])
    part("Watch", "chest", [("box", "gold", (-0.05, 0.13, 1.17), (0.14, 0.01, 0.01), (0, 0, 0.3))])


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
        return rot, {"hips": (0, -0.44, 0)}  # hips bone points up: local -Y lowers the body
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
                                          {"hips": (0, -S(t * math.pi) * 0.18, 0)}))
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


def townsfolk_legacy():
    """The pre-overhaul townsfolk (thumb heads), superseded by tools/forge/families/townsfolk.py; not exported."""
    return _townsfolk("a")


@asset(family="characters", budget=12000)
def townsfolk_face_b():
    """Face proposal B (comparison only, not loaded by the game)."""
    return _townsfolk("b")


@asset(family="characters", budget=12000)
def townsfolk_face_c():
    """Face proposal C (comparison only, not loaded by the game)."""
    return _townsfolk("c")
