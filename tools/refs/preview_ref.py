import bpy, sys, os, math, json
from mathutils import Vector
src, out_png, out_json = sys.argv[sys.argv.index("--")+1:][:3]
for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
ext = src.lower().rsplit(".",1)[1]
if ext in ("glb","gltf"): bpy.ops.import_scene.gltf(filepath=src)
elif ext == "fbx":
    import importlib, addon_utils
    addon_utils.enable("io_scene_fbx")
    m = importlib.import_module("io_scene_fbx.import_fbx")
    orig = m.blen_read_light
    def safe(*a, **k):  # Blender 5 FBX importer crashes on lights; lights are irrelevant here
        try: return orig(*a, **k)
        except AttributeError: return bpy.data.lights.new("skipped", "POINT")
    m.blen_read_light = safe
    bpy.ops.import_scene.fbx(filepath=src)
elif ext == "obj": bpy.ops.wm.obj_import(filepath=src)
elif ext == "blend":
    with bpy.data.libraries.load(src) as (a, b): b.objects = a.objects
    for o in b.objects:
        if o is not None: bpy.context.scene.collection.objects.link(o)
bpy.context.view_layer.update()
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in list(bpy.context.scene.objects):
    if o.type in ("CAMERA","LIGHT"): bpy.data.objects.remove(o, do_unlink=True)
lo = Vector((1e9,)*3); hi = Vector((-1e9,)*3)
inv = []
for o in meshes:
    pts = [o.matrix_world @ Vector(c) for c in o.bound_box]
    for p in pts:
        lo = Vector(map(min, lo, p)); hi = Vector(map(max, hi, p))
    inv.append({"name": o.name, "tris": sum(len(p.vertices)-2 for p in o.data.polygons), "size": [round(v,2) for v in o.dimensions], "mats": [m.name for m in o.data.materials if m]})
center = (lo+hi)/2; size = (hi-lo)
json.dump({"bounds": [round(v,2) for v in size], "objects": len(inv), "tris": sum(i["tris"] for i in inv), "items": sorted(inv, key=lambda i:-i["tris"])}, open(out_json,"w"), indent=1)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); bpy.context.scene.collection.objects.link(cam)
cam.data.type = "ORTHO"; cam.data.ortho_scale = max(size.x, size.y, size.z) * 1.5
d = Vector((1, -1, 0.8)).normalized()
cam.location = center + d * max(size) * 3
cam.rotation_euler = (center - cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.clip_end = max(size) * 20
sc = bpy.context.scene; sc.camera = cam
sc.render.engine = "BLENDER_WORKBENCH"
sc.display.shading.light = "STUDIO"; sc.display.shading.color_type = "TEXTURE"
sc.display.shading.show_cavity = True
sc.render.resolution_x = sc.render.resolution_y = 640
sc.render.filepath = out_png
bpy.ops.render.render(write_still=True)
print("PREVIEW_OK", src)
