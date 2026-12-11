"""Converts the reference packs (assets/ref-models/*.zip) into game GLBs (assets/models/town_*.glb).

Run headless:  blender -b --factory-startup --python tools/refs/convert_refs.py -- <project_root> [names...]
Each entry: isolate objects -> join -> drop on ground, centre, face +Y (= Godot -Z) -> scale -> export.
"""
import bpy, bmesh, sys, os, zipfile, importlib, addon_utils, json, math
from mathutils import Vector, Matrix

ROOT = sys.argv[sys.argv.index("--") + 1]
ONLY = sys.argv[sys.argv.index("--") + 2:]
CACHE = os.path.join(ROOT, "builds", "refcache")
OUT = os.path.join(ROOT, "assets", "models")
CITY = ("wild-west-town-low-poly", "source/CITY.fbx")
WEST = ("low-poly-western", "source/LowPolyWestern.fbx")
FORT = ("old-west-fort-asset-pack", "source/Sketchfab_2022_02_27_13_30_30.blend")

# name: (pack, file, selector, rot_z_deg or (rx, ry, rz) degrees, scale or ("h", height) or ("len", longest side), flat_materials)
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
    # owner's cloud pack (assets/models/weapons/low-poly-clouds.zip), sized for the sky ring (45-70 m up)
    **{f"sky_cloud_{i}": ("low-poly-clouds", "source/LowPolyClouds.blend", [f"Cloud_{i}"], 0, ("len", 26.0), False) for i in range(1, 5)},
    # owner's duel weapons (assets/models/weapons/*.zip): barrel along +Y (Godot -Z), origin under the grip
    "weapon_schofield": ("low-poly-model-3", "source/Schofield Model 3.blend", None, 90, ("len", 0.31), False),
    "weapon_double_eagle": ("low-poly-chiappa-double-eagle", "source/Chiappa Double Eagle.fbx", None, 90, ("len", 0.25), False),
    "weapon_model_29": ("low-poly-model-29", "source/S&W Model 29.blend", None, 90, ("len", 0.35), False),
    "weapon_super_redhawk": ("low-poly-super-redhawk", "source/Super Redhawk.fbx", None, 90, ("len", 0.33), False),
    "weapon_raging_judge": ("low-poly-taurus-raging-judge", "source/Taurus Raging Judge.fbx", None, 90, ("len", 0.26), False),
    "weapon_desert_eagle": ("low-poly-desert-eagle", "source/Deagle.fbx", None, 90, ("len", 0.27), False),
}


# Enterable CITY buildings: the cluster seed is the main body. The interior volume, the front door and
# the windows are cut out with booleans, and <name>.json describes them for Godot (scripts/world/building.gd).
# height = interior height (m) above the floor; floors = storeys; body = main body object when the seed is not it;
# floor = interior floor height when the door is raised; ramp_in = the model has its own front steps (walk ramp over them);
# drop = objects to delete (they block the doorway and booleans cannot open them).
ACCESS = {
    "town_hotel": {"height": 6.6, "floors": 2, "body": "Box002"}, "town_offices": {"height": 3.4}, "town_sheriff": {"height": 3.4},
    "town_undertaker": {"height": 3.4}, "town_shed": {"height": 4.6}, "town_store": {"height": 3.6},
    "town_post_office": {"height": 3.2}, "town_bank": {"height": 4.0}, "town_station": {"height": 3.0},
    "town_church": {"height": 5.0, "floor": 1.275, "ramp_in": True,  # raised nave behind the model's steps
                    # closed vestibule in front of the nave and its door (the door is redone in Godot)
                    "drop": ["Box053", "Rectangle003", "Plane069", "Plane070", "Plane071"]},
}
WALL = 0.15  # wall thickness kept by the hollowing cut


def source(pack: str, inner: str) -> str:
    d = os.path.join(CACHE, pack)
    if not os.path.isdir(d):
        z = os.path.join(ROOT, "assets", "ref-models", pack + ".zip")
        if not os.path.exists(z):  # the owner's weapon and cloud packs
            z = os.path.join(ROOT, "assets", "models", "weapons", pack + ".zip")
        with zipfile.ZipFile(z) as z:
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
    """World-space AABB from the vertices (bound_box lags behind mesh edits until a depsgraph update)."""
    pts = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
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


def clean_triangles(mesh):
    """Remove zero-area triangles and identical same-facing triangles from a reference mesh."""
    mesh.calc_loop_triangles()
    bad_polygons = set()
    for tri in mesh.loop_triangles:
        a, b, c = (mesh.vertices[i].co for i in tri.vertices)
        if (b - a).cross(c - a).length_squared < 1e-20:
            bad_polygons.add(tri.polygon_index)

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if f.index in bad_polygons])
    uv_layer = bm.loops.layers.uv.active
    seen = set()
    removed = []
    for face in bm.faces:
        if len(face.verts) != 3:
            continue
        a, b, c = (v.co for v in face.verts)
        normal = (b - a).cross(c - a)
        if normal.length_squared < 1e-20:
            removed.append(face)
            continue
        corners = [tuple(loop.vert.co) + (tuple(loop[uv_layer].uv) if uv_layer else ())
                   for loop in face.loops]
        first = corners.index(min(corners))
        oriented = tuple(corners[first:] + corners[:first])
        key = (face.material_index, oriented)
        if key in seen:
            removed.append(face)
        seen.add(key)
    if bad_polygons or removed:
        bmesh.ops.delete(bm, geom=removed, context="FACES")
        bm.to_mesh(mesh)
    bm.free()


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
    if isinstance(rot, tuple):  # pre-rotate about X then Y, leave Z to the common step
        pre = Matrix.Rotation(math.radians(rot[1]), 4, "Y") @ Matrix.Rotation(math.radians(rot[0]), 4, "X")
        for o in objs:
            o.data.transform(pre)
        rot = rot[2]
    lo, hi = bounds(objs)
    k = scale if not isinstance(scale, tuple) else scale[1] / (max(hi - lo) if scale[0] == "len" else hi.z - lo.z)
    t = (Matrix.Rotation(math.radians(rot), 4, "Z") @ Matrix.Scale(k, 4)
         @ Matrix.Translation(Vector(((lo.x + hi.x) / -2, (lo.y + hi.y) / -2, -lo.z))))
    for o in objs:
        o.data.transform(t)
        o.data.update()
    info = None
    if name in ACCESS:
        spec = dict(ACCESS[name])
        body = bpy.data.objects[spec.pop("body", sel[1])]
        objs, info = hollow(objs, body, **spec)
    ctx = {"active_object": objs[0], "selected_editable_objects": objs, "selected_objects": objs}
    with bpy.context.temp_override(**ctx):
        bpy.ops.object.join()
    ob = objs[0]
    ob.name = name
    clean_triangles(ob.data)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True)
    json_path = os.path.join(OUT, name + ".json")
    if info:
        with open(json_path, "w") as f:
            json.dump(info, f, indent=1)
    d = ob.dimensions
    print(f"EXPORTED {name}: {d.x:.1f} x {d.y:.1f} x {d.z:.1f} m, {sum(len(p.vertices) - 2 for p in ob.data.polygons)} tris"
          + (f", door {info['door']}, {len(info['windows'])} windows" if info else ""))


def g(v):
    """Blender (x, y, z) -> Godot (x, z, -y), rounded."""
    return [round(v[0], 3), round(v[2], 3), round(-v[1], 3)]


def cut(objs, box_lo, box_hi):
    """Boolean-subtracts an axis-aligned box from every object it touches; objects fully inside are deleted."""
    me = bpy.data.meshes.new("cutter")
    c = bpy.data.objects.new("cutter", me)
    bpy.context.scene.collection.objects.link(c)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.transform(bm, matrix=Matrix.Translation((box_lo + box_hi) / 2) @ Matrix.Diagonal((*(box_hi - box_lo), 1)), verts=bm.verts)
    bm.to_mesh(me)
    bm.free()
    keep = []
    for o in objs:
        lo, hi = bounds([o])
        if all(lo[i] >= box_lo[i] - 1e-3 and hi[i] <= box_hi[i] + 1e-3 for i in range(3)):
            bpy.data.objects.remove(o, do_unlink=True)
            continue
        keep.append(o)
        if all(lo[i] < box_hi[i] and box_lo[i] < hi[i] for i in range(3)):
            m = o.modifiers.new("cut", "BOOLEAN")
            m.operation = "DIFFERENCE"
            m.object = c
            m.solver = "EXACT"
            with bpy.context.temp_override(object=o, active_object=o):
                bpy.ops.object.modifier_apply(modifier=m.name)
            # a difference never grows an object: faces outside its old bounds are caps the solver
            # invented on non-watertight meshes (they make invisible walls in doorways)
            bm = bmesh.new()
            bm.from_mesh(o.data)
            out = [f for f in bm.faces if all(any(v.co[i] < lo[i] - 1e-3 or v.co[i] > hi[i] + 1e-3 for i in range(3)) for v in f.verts)]
            if out:
                bmesh.ops.delete(bm, geom=out, context="FACES")
                bm.to_mesh(o.data)
            bm.free()
    bpy.data.objects.remove(c, do_unlink=True)
    return keep


def hollow(objs, body, height, floors=1, floor=None, ramp_in=False, drop=()):
    """Cuts interior, door and windows out of a building (final coordinates: front = +Y)."""
    for o in [o for o in objs if o.name in drop]:
        objs.remove(o)
        bpy.data.objects.remove(o, do_unlink=True)
    bl, bh = bounds([body])
    floor = bl.z if floor is None else floor
    top = floor + min(height, bh.z - floor - 0.25)
    inner_lo = Vector((bl.x + WALL, bl.y + WALL, floor + 0.01))
    inner_hi = Vector((bh.x - WALL, bh.y - WALL, top))
    front = bh.y
    # door: tall thin panels on the front face standing on the floor (double doors = adjacent panels)
    cand = []
    for o in objs:
        if o is body:
            continue
        lo, hi = bounds([o])
        d = hi - lo
        if (d.y < 0.35 and lo.y > front - 0.45 and hi.y < front + 0.6 and d.z > 1.7 and abs(lo.z - floor) < 0.45
                and 0.6 < d.x < 3.6):
            cand.append((abs((lo.x + hi.x) / 2 - (bl.x + bh.x) / 2), lo, hi, o))
    cand.sort(key=lambda c: c[0])
    if cand:
        dlo, dhi = cand[0][1].copy(), cand[0][2].copy()
        door_objs = [cand[0][3]]
        for _, lo, hi, o in cand[1:]:
            if lo.x <= dhi.x + 0.15 and hi.x >= dlo.x - 0.15:  # adjacent half of a double door
                dlo.x, dhi.x = min(dlo.x, lo.x), max(dhi.x, hi.x)
                door_objs.append(o)
    else:
        cx = (bl.x + bh.x) / 2
        dlo, dhi, door_objs = Vector((cx - 0.7, 0, 0)), Vector((cx + 0.7, 0, floor + 2.4)), []
    dx0, dx1 = max(dlo.x, inner_lo.x + 0.1), min(dhi.x, inner_hi.x - 0.1)
    dtop = min(floor + 2.6, dhi.z, top - 0.1)
    for o in door_objs:
        objs.remove(o)
        bpy.data.objects.remove(o, do_unlink=True)
    # windows: flat panes (1-6 faces) sitting on a wall face inside the interior height
    windows = []
    for o in list(objs):
        lo, hi = bounds([o])
        d = hi - lo
        if o is body or len(o.data.polygons) > 6 or min(d.x, d.y) > 0.06:
            continue
        if lo.z < floor + 0.05 or hi.z > top - 0.15 or d.z < 0.35:
            continue
        if d.y <= 0.06:  # pane parallel to X: front or back wall
            if abs(lo.y - bh.y) < 0.45:
                n, a, b = (0, 1, 0), Vector((lo.x, bh.y - WALL - 0.05, lo.z)), Vector((hi.x, bh.y + 0.5, hi.z))
            elif abs(hi.y - bl.y) < 0.45:
                n, a, b = (0, -1, 0), Vector((lo.x, bl.y - 0.5, lo.z)), Vector((hi.x, bl.y + WALL + 0.05, hi.z))
            else:
                continue
            if lo.x < inner_lo.x or hi.x > inner_hi.x or (hi.x > dx0 - 0.1 and lo.x < dx1 + 0.1 and n[1] > 0):
                continue
        else:  # pane parallel to Y: side walls
            if abs(lo.x - bh.x) < 0.45:
                n, a, b = (1, 0, 0), Vector((bh.x - WALL - 0.05, lo.y, lo.z)), Vector((bh.x + 0.5, hi.y, hi.z))
            elif abs(hi.x - bl.x) < 0.45:
                n, a, b = (-1, 0, 0), Vector((bl.x - 0.5, lo.y, lo.z)), Vector((bl.x + WALL + 0.05, hi.y, hi.z))
            else:
                continue
            if lo.y < inner_lo.y or hi.y > inner_hi.y:
                continue
        c = (lo + hi) / 2
        windows.append({"center": g(c), "size": [round(max(d.x, d.y), 3), round(d.z, 3)], "normal": g(Vector(n)),
                        "pane": o, "cut": (a, b)})
    for w in windows:  # cut after the scan: a cut may delete objects the scan still had to visit
        objs.remove(w["pane"])
        bpy.data.objects.remove(w.pop("pane"), do_unlink=True)
        objs = cut(objs, *w.pop("cut"))
    objs = cut(objs, inner_lo, inner_hi)
    # door passage
    objs = cut(objs, Vector((dx0, front - WALL - 0.3, floor + 0.01)), Vector((dx1, front + 0.6, dtop)))
    # porch / front steps: low objects in front of the door (they may stand higher than the floor)
    porch, porch_y, top_step, top_z = front, floor, front, -1.0
    for o in objs:
        lo, hi = bounds([o])
        if lo.z < 0.15 and hi.z <= floor + 0.6 and hi.y > front - 0.05 and lo.x < dx1 and hi.x > dx0:
            if hi.z > top_z + 0.02:  # front edge of the highest step
                top_step, top_z = hi.y, hi.z
            elif hi.z > top_z - 0.02:
                top_step = max(top_step, hi.y)
            porch, porch_y = max(porch, hi.y), max(porch_y, hi.z)
    lo_i, hi_i = g(inner_lo), g(inner_hi)
    info = {
        "floor": round(floor, 3), "floors": floors,
        "interior_min": [lo_i[0], lo_i[1], hi_i[2]], "interior_max": [hi_i[0], hi_i[1], lo_i[2]],
        "door": {"x0": round(dx0, 3), "x1": round(dx1, 3), "top": round(dtop, 3), "z": round(-front, 3)},
        "porch_z": round(-porch, 3), "porch_y": round(porch_y, 3), "ramp_in": ramp_in, "top_step_z": round(-top_step, 3), "windows": windows,
    }
    return objs, info


for n, spec in ASSETS.items():
    if not ONLY or n in ONLY:
        convert(n, *spec)
