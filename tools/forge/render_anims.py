"""Contact sheet of the townsfolk animations, with a poncho wearer (checks that gestures clear the poncho).

    blender -b --factory-startup --python tools/forge/render_anims.py -- <project root> [out.png]

Imports assets/models/townsfolk.glb, keeps one look (base + Torso_Medium + Poncho + Hat_Cowboy), and renders
each action at a few phases from the front and the three-quarter view. Output docs/characters_proto/anim_sheet.png.
"""
import bpy, math, os, sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
ROOT = argv[0]
OUT = argv[1] if len(argv) > 1 else os.path.join(ROOT, "docs", "characters_proto", "anim_sheet.png")
KEEP = ("Head", "Jaw", "Eye_", "Lid_", "Arm_", "Hand_", "Leg_", "Boot_", "Foot_", "Nose_Long", "Torso_Medium", "Poncho", "Hat_Cowboy")
ACTS = sys.argv[sys.argv.index("--") + 3:] or ["idle_loop", "idle_b_loop", "idle_c_loop", "walk_loop", "talk_loop", "drink_loop", "cheer_loop",
                                             "angry_loop", "laugh_loop", "work_loop", "serve", "sit_drink_loop"]
COL = {"skin": "C9A07A", "white": "ECE9E2", "eyes": "1E1B19", "mouth": "3B2220", "pants": "6B4A36", "boots": "5A3A28", "leather": "3E2B20",
       "brass": "C49A45", "hat": "7A4E34", "poncho": "A9493A", "poncho_band": "E2C9A0", "shirt": "E3CFA8", "sleeve": "E3CFA8"}
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)
bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "townsfolk.glb"))
for o in list(bpy.data.objects):
    if o.type == "MESH" and (o.parent is None or not o.name.startswith(KEEP)):
        bpy.data.objects.remove(o, do_unlink=True)
for m in bpy.data.materials:
    b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
    h = COL.get(m.name.split(".")[0])
    if b and h:
        for n in [n for n in m.node_tree.nodes if n.type in ("VERTEX_COLOR", "MIX", "MIX_RGB")]:
            m.node_tree.nodes.remove(n)
        c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
        b.inputs["Base Color"].default_value = (*[x ** 2.2 for x in c], 1)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "MATERIAL"
sc.display.shading.show_shadows = True
sc.render.resolution_x, sc.render.resolution_y = 300, 420
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
sc.collection.objects.link(cam)
sc.camera = cam
cam.data.type = "ORTHO"
cam.data.ortho_scale = 2.4
tmp = os.path.join(os.path.dirname(OUT), "_anim_tmp")
os.makedirs(tmp, exist_ok=True)
tiles = []
for act_name in ACTS:
    act = bpy.data.actions.get(act_name) or next((a for a in bpy.data.actions if a.name.startswith(act_name)), None)
    if act is None:
        continue
    arm.animation_data_create()
    arm.animation_data.action = act
    f0, f1 = act.frame_range
    row = []
    for k, ph in enumerate((0.0, 0.25, 0.5)):
        sc.frame_set(int(f0 + (f1 - f0) * ph))
        for v, (loc, tgt) in enumerate((((0, 6, 1.1), (0, 0, 1.1)), ((3.5, 4.5, 1.3), (0, 0, 1.05)))):
            cam.location = loc
            cam.rotation_euler = (Vector(tgt) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
            p = os.path.join(tmp, "%s_%d_%d.png" % (act_name, k, v))
            sc.render.filepath = p
            bpy.ops.render.render(write_still=True)
            row.append(p)
    tiles.append((act_name, row))
# assemble with Blender's image API (no PIL inside Blender)
W, H = 300, 420
cols = max(len(r) for _, r in tiles)
big = bpy.data.images.new("sheet", W * cols, H * len(tiles))
px = [0.0] * (W * cols * H * len(tiles) * 4)
for j, (_, row) in enumerate(tiles):
    for i, p in enumerate(row):
        im = bpy.data.images.load(p)
        src = im.pixels[:]
        y0 = (len(tiles) - 1 - j) * H
        for y in range(H):
            a = ((y0 + y) * W * cols + i * W) * 4
            px[a:a + W * 4] = src[y * W * 4:(y + 1) * W * 4]
big.pixels[:] = px
big.filepath_raw = OUT
big.file_format = "PNG"
big.save()
print("SHEET", OUT, [n for n, _ in tiles])
