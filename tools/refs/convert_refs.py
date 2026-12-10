"""Converts the reference packs (assets/ref-models/*.zip) into game GLBs (assets/models/town_*.glb).

Run headless:  blender -b --factory-startup --python tools/refs/convert_refs.py -- <project_root> [names...]
Each entry: isolate objects -> join -> drop on ground, centre, face +Y (= Godot -Z) -> scale -> export.
"""
import bpy, sys, os, zipfile, importlib, addon_utils
from mathutils import Vector, Matrix

ROOT = sys.argv[sys.argv.index("--") + 1]
ONLY = sys.argv[sys.argv.index("--") + 2:]
CACHE = os.path.join(ROOT, "builds", "refcache")
OUT = os.path.join(ROOT, "assets", "models")
CITY = ("wild-west-town-low-poly", "source/CITY.fbx")
WEST = ("low-poly-western", "source/LowPolyWestern.fbx")
FORT = ("old-west-fort-asset-pack", "source/Sketchfab_2022_02_27_13_30_30.blend")

# name: (pack, file, selector, rot_z_deg, scale or ("h", target_height), flat_materials)
# selector: list of object names, or ("cluster", seed_object) = every object touching the seed (CITY).
S = 0.75  # CITY units -> metres
ASSETS = {
    "town_hotel": (*CITY, ("cluster", "telhado_hotel"), 90, S, True),
    "town_offices": (*CITY, ("cluster", "Box007"), 90, S, True),
    "town_sheriff": (*CITY, ("cluster", "Box038"), 90, S, True),
    "town_undertaker": (*CITY, ("cluster", "Box009"), 90, S, True),
    "town_shed": (*CITY, ("cluster", "Box010"), 90, S, True),
    "town_store": (*CITY, ("cluster", "Box003"), -90, S, True),
    "town_post_office": (*CITY, ("cluster", "Box005"), -90, S, True),
    "town_bank": (*CITY, ("cluster", "Box001"), -90, S, True),
    "town_station": (*CITY, ("cluster", "Box006"), -90, S, True),
    "town_church": (*CITY, ("cluster", "Box011"), 180, S, True),
    "town_water_tower": ("low-poly-water-tower-rustic-wooden-structure", "source/Low Poly Water Tower - Rustic Wooden Structure.glb", None, 0, ("h", 9.0), False),
    "town_windmill": ("low-poly-windmill", "source/вітряк.glb", None, 0, ("h", 8.5), False),
    "town_fence_broken": ("low-poly-broken-wooden-fence-rustic-barrier", "source/Low Poly Broken Wooden Fence - Rustic Barrier.glb", None, 0, ("h", 1.1), False),
    "town_chicken": ("low-poly-chicken", "source/Low Poly Chicken.blend", None, 0, ("h", 0.45), False),
    "town_stables": (*FORT, ["stables"], 0, 1.0, False),
    "town_tent": (*FORT, ["tent"], 0, 1.0, False),
    "town_campfire": (*FORT, ["campfire"], 0, 1.0, False),
    "town_wagon": (*WEST, ["Wagon"], 0, ("h", 1.9), True),
    "town_mountain_1": (*WEST, ["Mountain"], 0, 1.0, True),
    "town_mountain_2": (*WEST, ["Mountain2"], 0, 1.0, True),
    "town_mountain_3": (*WEST, ["Mountain3"], 0, 1.0, True),
    "town_mountain_4": (*WEST, ["Mountain4"], 0, 1.0, True),
    "town_cactus_1": (*WEST, ["Cactus1"], 0, ("h", 2.6), True),
    "town_cactus_2": (*WEST, ["Cactus2"], 0, ("h", 2.4), True),
    "town_cactus_4": (*WEST, ["Cactus4"], 0, ("h", 2.0), True),
    "town_rock_1": (*WEST, ["BrownRock1"], 0, ("h", 1.6), True),
    "town_rock_2": (*WEST, ["Rock2"], 0, ("h", 0.9), True),
    "town_rock_3": (*WEST, ["BrownRock3"], 0, ("h", 1.2), True),
    "town_cloud": (*WEST, ["Cloud"], 0, 1.0, True),
}


def source(pack: str, inner: str) -> str:
    d = os.path.join(CACHE, pack)
    if not os.path.isdir(d):
        with zipfile.ZipFile(os.path.join(ROOT, "assets", "ref-models", pack + ".zip")) as z:
            z.extractall(d)
    return os.path.join(d, inner)


def load(path: str) -> None:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.images):
        for b in list(block):
            block.remove(b)
    ext = path.lower().rsplit(".", 1)[1]
    if ext == "glb":
        bpy.ops.import_scene.gltf(filepath=path)
    elif ext == "fbx":
        addon_utils.enable("io_scene_fbx")
        m = importlib.import_module("io_scene_fbx.import_fbx")
        if not getattr(m, "_patched", False):
            orig = m.blen_read_light
            def safe(*a, **k):  # Blender 5 FBX importer crashes on lights; lights are irrelevant
                try:
                    return orig(*a, **k)
                except AttributeError:
                    return bpy.data.lights.new("skipped", "POINT")
            m.blen_read_light = safe
            m._patched = True
        bpy.ops.import_scene.fbx(filepath=path)
    elif ext == "blend":
        with bpy.data.libraries.load(path) as (a, b):
            b.objects = a.objects
        for o in b.objects:
            if o is not None:
                bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()


def bounds(objs):
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    return Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)])


def cluster(seed: str, gap=0.15):
    """Objects transitively touching the seed (bounding boxes within `gap`), ignoring terrain-sized ones."""
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bb = {o.name: bounds([o]) for o in meshes}
    meshes = [o for o in meshes if max((bb[o.name][1] - bb[o.name][0]).xy) < 25]
    group, todo = {seed}, [seed]
    while todo:
        la, ha = bb[todo.pop()]
        for o in meshes:
            if o.name in group:
                continue
            lb, hb = bb[o.name]
            if all(la[k] - gap <= hb[k] and lb[k] - gap <= ha[k] for k in range(3)):
                group.add(o.name)
                todo.append(o.name)
    return [bpy.data.objects[n] for n in group]


def flatten_materials(objs) -> None:
    """FBX packs: missing textures (CITY) and alpha 0 (western) -> flat opaque colour from the viewport colour."""
    for m in {s for o in objs for s in o.data.materials if s}:
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
        bsdf.inputs["Base Color"].default_value = (*m.diffuse_color[:3], 1.0)  # FBX packs ship alpha 0
        bsdf.inputs["Roughness"].default_value = 0.9
        out = nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(bsdf.outputs[0], out.inputs[0])


def convert(name: str, pack: str, inner: str, sel, rot: float, scale, flat: bool) -> None:
    load(source(pack, inner))
    if sel is None:
        objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    elif isinstance(sel, tuple):
        objs = cluster(sel[1])
    else:
        objs = [bpy.data.objects[n] for n in sel]
    keep = set(objs)
    for o in list(bpy.context.scene.objects):
        if o not in keep:
            bpy.data.objects.remove(o, do_unlink=True)
    for o in objs:  # bake world transforms, then merge into one mesh
        mw = o.matrix_world.copy()
        o.parent = None
        o.matrix_world = mw
        o.data = o.data.copy()
        o.data.transform(mw)
        o.matrix_world = Matrix.Identity(4)
    if flat:
        flatten_materials(objs)
    ctx = {"active_object": objs[0], "selected_editable_objects": objs, "selected_objects": objs}
    with bpy.context.temp_override(**ctx):
        bpy.ops.object.join()
    ob = objs[0]
    ob.name = name
    lo, hi = bounds([ob])
    k = scale if not isinstance(scale, tuple) else scale[1] / (hi.z - lo.z)
    ob.data.transform(Matrix.Rotation(__import__("math").radians(rot), 4, "Z") @ Matrix.Scale(k, 4)
                      @ Matrix.Translation(Vector(((lo.x + hi.x) / -2, (lo.y + hi.y) / -2, -lo.z))))
    ob.data.update()
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True)
    d = ob.dimensions
    print(f"EXPORTED {name}: {d.x:.1f} x {d.y:.1f} x {d.z:.1f} m, {sum(len(p.vertices) - 2 for p in ob.data.polygons)} tris")


for n, spec in ASSETS.items():
    if not ONLY or n in ONLY:
        convert(n, *spec)
