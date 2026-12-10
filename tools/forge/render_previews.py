"""Control renders of forge models: one 3/4 front thumbnail per model (Workbench, material colours),
then tools/forge/contact_sheet.py assembles them per family into docs/forge/<family>.png.

    blender -b --factory-startup --python tools/forge/render_previews.py -- <project root> [family or name ...]
"""
import bpy, json, math, os, sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
ROOT = argv[0]
ONLY = set(argv[1:])
man = json.load(open(os.path.join(ROOT, "assets", "models", "MANIFEST.json"), encoding="utf-8"))
out_dir = os.path.join(ROOT, "docs", "forge", "thumbs")
os.makedirs(out_dir, exist_ok=True)

sc = bpy.context.scene
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "STUDIO"
sc.display.shading.color_type = "MATERIAL"
sc.display.shading.show_cavity = True
sc.display.shading.show_object_outline = True
sc.render.resolution_x = sc.render.resolution_y = 256
sc.render.film_transparent = False
sc.world = sc.world or bpy.data.worlds.new("w")
sc.display_settings.display_device = "sRGB"
sc.view_settings.view_transform = "Standard"

for name, e in man.items():
    if ONLY and name not in ONLY and e["family"] not in ONLY:
        continue
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", name + ".glb"))
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    if not meshes:
        continue
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in meshes:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            lo, hi = Vector(map(min, lo, w)), Vector(map(max, hi, w))
    ctr, rad = (lo + hi) / 2, max((hi - lo).length / 2, 0.05)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    cam.data.lens = 50
    d = Vector((0.55, 1.0, 0.45)).normalized()  # front is +Y
    cam.location = ctr + d * rad * 3.2
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    sc.render.filepath = os.path.join(out_dir, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("THUMB", name)
