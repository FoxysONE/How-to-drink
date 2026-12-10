"""Modular low-poly townsfolk: one shared skeleton, rigidly skinned parts, shared animations.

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
    o.parent = arm
    mod = o.modifiers.new("Armature", "ARMATURE")
    mod.object = arm
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    return o


def _limbs(arm):
    for s, sx in (("l", 1), ("r", -1)):
        p = Part("ArmUp_" + s.upper())
        p.add("cyl", "sleeve", (0.26 * sx, 0, 1.27), (0.13, 0.13, 0.3), seg=6, taper=0.9)
        p.add("sphere", "sleeve", (0.25 * sx, 0, 1.4), (0.15, 0.15, 0.13), sub=1)
        _skin(p, arm, "arm_up_" + s)
        p = Part("ArmLo_" + s.upper())
        p.add("cyl", "sleeve", (0.275 * sx, 0, 1.02), (0.11, 0.11, 0.26), seg=6, taper=0.85)
        p.add("cyl", "shirt", (0.28 * sx, 0, 0.9), (0.1, 0.1, 0.04), seg=6)
        _skin(p, arm, "arm_lo_" + s)
        p = Part("Hand_" + s.upper())
        p.add("box", "skin", (0.28 * sx, 0.0, 0.83), (0.07, 0.1, 0.12), bevel=0.02)
        p.add("box", "skin", (0.28 * sx - 0.03 * sx, 0.04, 0.85), (0.03, 0.04, 0.06), bevel=0.01)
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


def _torsos(arm):
    for m, (w, d, belly) in MORPHS.items():
        p = Part("Torso_" + m)
        p.add("box", "shirt", (0, 0, 1.24), (w, d, 0.42), bevel=0.05)
        p.add("box", "shirt", (0, 0, 1.4), (w + 0.04, d, 0.1), bevel=0.04)  # shoulders
        if belly:
            p.add("sphere", "shirt", (0, d * 0.3, 1.14), (w * 0.85, d + belly * 1.6, 0.34), sub=1)
        p.add("box", "shirt", (0, d / 2 + 0.002, 1.38), (0.1, 0.01, 0.08), bevel=-1)  # collar
        _skin(p, arm, "chest")
        f = d / 2 + belly * 0.8
        p = Part("Vest_" + m)
        for sx in (-1, 1):
            p.add("box", "vest", (sx * w * 0.27, f * 0.6 + 0.012, 1.22), (w * 0.46, d * 0.55, 0.4), bevel=0.02)
        p.add("box", "vest", (0, -d * 0.25, 1.24), (w + 0.02, d * 0.55, 0.42), bevel=0.03)
        p.add("cyl", "brass", (w * 0.06, f + 0.02, 1.16), (0.025, 0.025, 0.012), rot=(math.pi / 2, 0, 0), seg=6)
        if belly:
            p.add("sphere", "vest", (0, d * 0.3, 1.14), (w * 0.85 + 0.03, d + belly * 1.6 + 0.04, 0.37), sub=1)
        _skin(p, arm, "chest")
        p = Part("Jacket_" + m)
        p.add("box", "jacket", (0, 0, 1.24), (w + 0.05, d + 0.05, 0.44), bevel=0.04)
        p.add("box", "jacket", (0, -0.01, 0.9), (w + 0.07, d + 0.06, 0.32), bevel=0.03)  # coat tails
        if belly:
            p.add("sphere", "jacket", (0, d * 0.3, 1.14), (w * 0.85 + 0.06, d + belly * 1.6 + 0.07, 0.4), sub=1)
        for sx in (-1, 1):
            p.add("box", "jacket", (sx * w * 0.22, f + 0.035, 1.36), (0.08, 0.02, 0.16), rot=(0, sx * 0.4, 0))  # lapels
        _skin(p, arm, "chest")
        p = Part("Apron_" + m)
        p.add("box", "cream", (0, f + 0.012, 0.98), (w * 0.85, 0.02, 0.5), bevel=-1)
        p.add("box", "cream", (0, f + 0.012, 1.3), (w * 0.45, 0.02, 0.18), bevel=-1)
        _skin(p, arm, "hips")
        p = Part("Overalls_" + m)
        p.add("box", "pants", (0, f + 0.012, 1.2), (w * 0.55, 0.02, 0.36), bevel=-1)
        for sx in (-1, 1):
            p.add("box", "pants", (sx * w * 0.22, 0, 1.43), (0.05, d + 0.04, 0.03), bevel=-1)
            p.add("cyl", "brass", (sx * w * 0.2, f + 0.025, 1.35), (0.03, 0.03, 0.01), rot=(math.pi / 2, 0, 0), seg=6)
        _skin(p, arm, "chest")
    p = Part("Skirt")
    p.add("lathe", "pants", profile=[(0.2, 1.02), (0.26, 0.7), (0.34, 0.2), (0.35, 0.12), (0, 0.12)], seg=8)
    _skin(p, arm, "hips")


def _head(arm):
    p = Part("Head")
    p.add("box", "skin", (0, 0.01, 1.68), (0.3, 0.3, 0.34), bevel=0.06)
    p.add("box", "skin", (0, 0.04, 1.56), (0.22, 0.22, 0.1), bevel=0.04)  # jaw
    for sx in (-1, 1):
        p.add("box", "skin", (sx * 0.155, 0, 1.68), (0.04, 0.08, 0.1), bevel=0.015)  # ears
        p.add("box", "eyes", (sx * 0.065, 0.16, 1.7), (0.045, 0.02, 0.055), bevel=0.01)
        p.add("box", "white", (sx * 0.065 + sx * 0.012, 0.165, 1.71), (0.015, 0.01, 0.015), bevel=-1)
        p.add("box", "hair", (sx * 0.07, 0.163, 1.76), (0.08, 0.02, 0.022), rot=(0, sx * -0.12, 0), bevel=-1)  # brows
    p.add("box", "lips", (0, 0.162, 1.58), (0.08, 0.015, 0.022), bevel=-1)
    _skin(p, arm, "head")
    for name, (size, loc) in {"Round": ((0.07, 0.07, 0.07), (0, 0.175, 1.64)),
                              "Long": ((0.05, 0.08, 0.1), (0, 0.18, 1.65)),
                              "Big": ((0.09, 0.09, 0.09), (0, 0.18, 1.635))}.items():
        p = Part("Nose_" + name)
        p.add("box" if name != "Round" else "sphere", "skin", loc, size, bevel=0.015 if name != "Round" else 0.0, sub=1)
        _skin(p, arm, "head")
    hair = {
        "Short": [("box", (0, -0.01, 1.84), (0.32, 0.32, 0.08)), ("box", (0, -0.14, 1.72), (0.31, 0.06, 0.22))],
        "Long": [("box", (0, -0.01, 1.84), (0.33, 0.33, 0.09)), ("box", (0, -0.15, 1.6), (0.34, 0.08, 0.42)),
                 ("box", (0.16, -0.05, 1.66), (0.05, 0.2, 0.3)), ("box", (-0.16, -0.05, 1.66), (0.05, 0.2, 0.3))],
        "Bun": [("box", (0, -0.01, 1.84), (0.32, 0.32, 0.08)), ("box", (0, -0.14, 1.72), (0.31, 0.06, 0.22)),
                ("sphere", (0, -0.12, 1.9), (0.16, 0.16, 0.14))],
        "Slick": [("box", (0, -0.02, 1.85), (0.31, 0.31, 0.05)), ("box", (0, -0.15, 1.76), (0.3, 0.04, 0.16))],
    }
    for name, prims in hair.items():
        p = Part("Hair_" + name)
        for kind, loc, size in prims:
            p.add(kind, "hair", loc, size, bevel=0.025 if kind == "box" else 0.0, sub=1)
        _skin(p, arm, "head")
    beards = {
        "Full": [("box", (0, 0.1, 1.56), (0.28, 0.14, 0.16)), ("box", (0, 0.14, 1.5), (0.2, 0.08, 0.1))],
        "Goatee": [("box", (0, 0.15, 1.53), (0.07, 0.05, 0.08))],
        "Chops": [("box", (0.14, 0.06, 1.6), (0.05, 0.12, 0.16)), ("box", (-0.14, 0.06, 1.6), (0.05, 0.12, 0.16))],
    }
    for name, prims in beards.items():
        p = Part("Beard_" + name)
        for kind, loc, size in prims:
            p.add(kind, "beard", loc, size, bevel=0.02)
        _skin(p, arm, "head")
    staches = {
        "Walrus": [("box", (0, 0.17, 1.605), (0.16, 0.04, 0.05), (0, 0, 0))],
        "Handlebar": [("box", (0.04, 0.17, 1.61), (0.08, 0.03, 0.025), (0, 0.25, 0)),
                      ("box", (-0.04, 0.17, 1.61), (0.08, 0.03, 0.025), (0, -0.25, 0)),
                      ("box", (0.085, 0.165, 1.63), (0.025, 0.02, 0.04), (0, 0, 0)),
                      ("box", (-0.085, 0.165, 1.63), (0.025, 0.02, 0.04), (0, 0, 0))],
        "Thin": [("box", (0, 0.168, 1.605), (0.1, 0.02, 0.018), (0, 0, 0))],
    }
    for name, prims in staches.items():
        p = Part("Mustache_" + name)
        for kind, loc, size, rot in prims:
            p.add(kind, "beard", loc, size, rot=rot, bevel=-1)
        _skin(p, arm, "head")


def _hats(arm):
    z = 1.85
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
                p.add("lathe", pr[1], profile=pr[2], seg=pr[3])
            elif pr[0] == "cyl":
                p.add("cyl", pr[1], pr[2], pr[3], rot=pr[4], seg=8)
            else:
                p.add(pr[0], pr[1], pr[2], pr[3], bevel=-1)
        _skin(p, arm, "head")


def _accessories(arm):
    def part(name, bone, prims):
        p = Part("Acc_" + name)
        for kind, m, loc, size, *rest in prims:
            p.add(kind, m, loc, size, rot=rest[0] if rest else (0, 0, 0), seg=6, bevel=-1)
        _skin(p, arm, bone)
    part("Star", "chest", [("cyl", "gold", (0.1, 0.17, 1.33), (0.08, 0.08, 0.015), (math.pi / 2, 0, 0)),
                           ("box", "gold", (0.1, 0.178, 1.33), (0.025, 0.01, 0.1))])
    part("Glasses", "head", [("cyl", "brass", (0.065, 0.17, 1.7), (0.07, 0.07, 0.01), (math.pi / 2, 0, 0)),
                             ("cyl", "brass", (-0.065, 0.17, 1.7), (0.07, 0.07, 0.01), (math.pi / 2, 0, 0)),
                             ("box", "brass", (0, 0.17, 1.705), (0.05, 0.01, 0.01))])
    part("Bowtie", "chest", [("box", "accent", (0.035, 0.13, 1.4), (0.06, 0.03, 0.05), (0, 0.3, 0)),
                             ("box", "accent", (-0.035, 0.13, 1.4), (0.06, 0.03, 0.05), (0, -0.3, 0))])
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


@asset(family="characters", budget=12000)
def townsfolk():
    arm = _armature()
    _limbs(arm)
    _torsos(arm)
    _head(arm)
    _hats(arm)
    _accessories(arm)
    _anims(arm)
    return True  # carries animations
