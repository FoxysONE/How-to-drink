"""Converts the reference packs (assets/ref-models/*.zip) into game GLBs (assets/models/town_*.glb).

Run headless:  blender -b --factory-startup --python tools/refs/convert_refs.py -- <project_root> [names...]
Each entry: isolate objects -> join -> drop on ground, centre, face +Y (= Godot -Z) -> scale -> export.
"""
import bpy, bmesh, sys, os, zipfile, importlib, addon_utils, json, math
from mathutils import Vector, Matrix

ROOT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
ONLY = sys.argv[sys.argv.index("--") + 2:] if "--" in sys.argv else []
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
    "town_undertaker": {"height": 3.4},
    "town_store": {"height": 3.6, "under_roof": True},  # its flat roof is lower than the false front
    # the barn's roof overhangs its walls: measure the walls in a band under the eaves (band), stay under
    # the eaves (height), and drop the cluster's stray cactus and rocks (the town places its own)
    "town_shed": {"height": 2.75, "band": True, "drop": ["Capsule108", "Capsule109", "Capsule110", "Capsule114",
                                                        "Capsule115", "Box378", "Box379", "Box380"]},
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


# ------------------------------------------------------------------ style pass (owner's style sheet)
# docs/characters_proto/refs/owner_style_sheet.png: low-poly facets, flat muted earthy colours, no
# textures, soft occlusion per facet. Every source material is remapped to an sRGB hex of that palette
# (CITY: the pack lost its textures, so its viewport colours were pastel pinks, mint and default grey),
# textured packs get the texture's colour under each face, then per-face AO and a slight tone jitter
# are baked into the vertex colour and the whole model uses one material (ForgePalette_town).
IRON, WOOD_D, WOOD, WOOD_L, CREAM = "5b524a", "4f3121", "7d5538", "9c6b3f", "e6d7b6"
CITY_BASE = {
    "08 - Default": WOOD_D, "16 - Default": WOOD, "02 - Default": "5e3c28", "01 - Default": IRON,
    "04 - Default": IRON, "13 - Default": IRON, "17 - Default": CREAM, "20 - Default": "3b2f28",
    "Material #0": WOOD_D, "Material #11": WOOD_D, "10 - Default": "7e3424", "23 - Default": "7d8792",
    "06 - Default": "d2b48a", "09 - Default": "e3d3b2", "11 - Default": "cfb58a", "11 - Default.001": "a4452c",
    "14 - Default": "6b7a86", "Material #56": "6e2c20", "Material #57": "8c4a36",
}
# per model: material overrides (wall colours give each trade its identity inside the palette);
# "_roof": colour of the upward faces in the top fifth (single-material roofs read as a box otherwise)
STYLE = {
    "town_hotel": {"06 - Default": "d6b27e"},                      # ochre plaster, rust roof
    "town_store": {"06 - Default": "a3a77c"},                      # sage clapboard
    "town_station": {"06 - Default": "c98f5a", "20 - Default": WOOD_D},  # ochre depot, slate tin roof
    "town_sheriff": {"11 - Default": "c9a04a"},                    # whitewash, brass star
    "town_church": {"09 - Default": "ece0c4", "17 - Default": "c9a04a"},  # whitewash, slate roof, brass bell
    "town_undertaker": {"09 - Default": CREAM},
    "town_post_office": {"11 - Default": "c4a271"},
    "town_bank": {},
    "town_offices": {"04 - Default": "c98a5e", "13 - Default": "c98a5e", "01 - Default": WOOD_D},  # adobe
    "town_shed": {"04 - Default": IRON},
    "town_stables": {"wood2.005": "86603f", "dark-gray.005": IRON, "_roof": "5e3f2a"},
    "town_tent": {"cloth.001": "cdbb94", "rope.004": "c9a26a"},
    "town_campfire": {"mid-gray.001": "8a8079"},
    "town_wagon": {"Wheels": WOOD_L, "WheelsDark": WOOD_D, "Seat": "a4452c", "DarkWood": WOOD},
    "town_water_tower": {}, "town_windmill": {}, "town_fence_broken": {},
}
MAX_SAT, MIN_VAL, MAX_VAL = 0.58, 0.10, 0.93
KEEP_LIT = ("lamp_glow",)  # "flat, muted earthy colours": no candy, no pure white


def _srgb_to_lin(c):
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


def _hex(h):
    return [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]


def _mute(rgb):
    import colorsys
    hh, s, v = colorsys.rgb_to_hsv(*rgb)
    return list(colorsys.hsv_to_rgb(hh, min(s, MAX_SAT), max(MIN_VAL, min(v, MAX_VAL))))


def _material_colour(m, overrides):
    """sRGB colour of a source material: override, CITY table, or its own base colour; or the image to sample."""
    if m is None:
        return _hex(WOOD), None
    if m.name in overrides:
        return _hex(overrides[m.name]), None
    if m.name in CITY_BASE:
        return _hex(CITY_BASE[m.name]), None
    bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
    if bsdf is None:
        return [c ** (1 / 2.2) for c in m.diffuse_color[:3]], None
    inp = bsdf.inputs["Base Color"]
    if inp.is_linked and inp.links[0].from_node.type == "TEX_IMAGE" and inp.links[0].from_node.image:
        return None, inp.links[0].from_node.image
    return [max(0.0, c) ** (1 / 2.2) for c in inp.default_value[:3]], None


def stylize(ob, name):
    """Bakes palette colour x per-face AO x tone jitter into a colour attribute; one material."""
    import random
    from mathutils.bvhtree import BVHTree
    overrides = STYLE[name]
    me = ob.data
    rng = random.Random(name)
    tree = BVHTree.FromObject(ob, bpy.context.evaluated_depsgraph_get())
    pixels = {}
    uv = me.uv_layers.active
    zmin = min(v.co.z for v in me.vertices)
    zmax = max(v.co.z for v in me.vertices)
    # fixed hemisphere directions (Fibonacci), rotated to each face normal
    dirs = []
    for i in range(14):
        z = 1 - (i + 0.5) / 14
        r = math.sqrt(max(0.0, 1 - z * z))
        a = i * 2.399963
        dirs.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    reach = 1.4
    cols = []
    keep = {}  # emissive palette materials (lanterns) stay their own glowing surface
    for p in me.polygons:
        m = me.materials[p.material_index] if me.materials else None
        if m is not None and m.name in KEEP_LIT:
            keep[p.index] = m
            cols.append([1.0, 1.0, 1.0])
            continue
        rgb, img = _material_colour(m, overrides)
        if img is not None:
            if img.name not in pixels:
                pixels[img.name] = (img.size[0], img.size[1], list(img.pixels[:]))
            w, h, px = pixels[img.name]
            u = sum(uv.data[li].uv.x for li in p.loop_indices) / p.loop_total if uv else 0.5
            v = sum(uv.data[li].uv.y for li in p.loop_indices) / p.loop_total if uv else 0.5
            x, y = int((u % 1.0) * w) % w, int((v % 1.0) * h) % h
            k = (y * w + x) * 4
            rgb = px[k:k + 3]
            if img.colorspace_settings.name != "sRGB":
                rgb = [c ** (1 / 2.2) for c in rgb]
        if "_roof" in overrides and p.normal.z > 0.5 and p.center.z > zmax - (zmax - zmin) * 0.2:
            rgb = _hex(overrides["_roof"])
        rgb = _mute(rgb)
        # ambient occlusion: share of short rays blocked around the face (crevices, under eaves, corners)
        n = p.normal
        rot = n.to_track_quat("Z", "Y")
        org = p.center + n * 0.02
        occ = 0.0
        for d in dirs:
            hit, _, _, dist = tree.ray_cast(org, rot @ d, reach)
            if hit is not None:
                occ += 1.0 - dist / reach
        ao = 1.0 - 0.5 * occ / len(dirs)
        ao *= 0.86 if n.z < -0.5 else 1.0  # undersides (eaves, porch roofs) sit in shade
        ao *= 0.92 + 0.08 * min(1.0, (p.center.z - zmin) / 0.8)  # contact darkening at the ground
        tone = rng.uniform(0.93, 1.05)
        cols.append([c * ao * tone for c in rgb])
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for p, c in zip(me.polygons, cols):
        lin = _srgb_to_lin([min(1.0, max(0.0, x)) for x in c]) + [1.0]
        for li in p.loop_indices:
            attr.data[li].color = lin
    me.color_attributes.active_color = attr
    mat = bpy.data.materials.get("ForgePalette_town") or bpy.data.materials.new("ForgePalette_town")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value = 0.92
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(bsdf.outputs[0], out.inputs[0])
    lit = sorted({m.name for m in keep.values()})
    lit_mats = [bpy.data.materials[n] for n in lit]
    me.materials.clear()
    me.materials.append(mat)
    for m in lit_mats:
        me.materials.append(m)
    for p in me.polygons:
        p.material_index = 1 + lit.index(keep[p.index].name) if p.index in keep else 0
    me.update()


# Windmill rotor (source coordinates of low-poly-windmill): faces of the blade plane and the hub.
ROTOR = {"town_windmill": {"hub": (0.245, 19.11), "blades_y": (-2.05, -1.74), "hub_y": (-2.2, -1.88), "hub_r": 1.15, "min_z": 16.5}}


def split_rotor(ob, spec):
    """Moves the rotor faces into their own object 'Rotor' (spun in Godot by Building around its local Z)."""
    me = ob.data
    hx, hz = spec["hub"]
    sel = []
    for p in me.polygons:
        vs = [me.vertices[i].co for i in p.vertices]
        if min(v.z for v in vs) < spec["min_z"]:
            continue
        ys = [v.y for v in vs]
        blade = spec["blades_y"][0] <= min(ys) and max(ys) <= spec["blades_y"][1]
        hub = (spec["hub_y"][0] <= min(ys) and max(ys) <= spec["hub_y"][1]
               and all(math.hypot(v.x - hx, v.z - hz) <= spec["hub_r"] for v in vs))
        if blade or hub:
            sel.append(p.index)
    bm = bmesh.new()
    bm.from_mesh(me)
    bm.faces.ensure_lookup_table()
    faces = [bm.faces[i] for i in sel]
    rotor_bm = bmesh.new()
    vmap = {}
    for f in faces:
        nv = []
        for v in f.verts:
            if v not in vmap:
                vmap[v] = rotor_bm.verts.new(v.co)
            nv.append(vmap[v])
        nf = rotor_bm.faces.new(nv)
        nf.material_index = f.material_index
    uv_src = bm.loops.layers.uv.active
    if uv_src:
        uv_dst = rotor_bm.loops.layers.uv.new(uv_src.name)
        for f, nf in zip(faces, rotor_bm.faces):
            for l, nl in zip(f.loops, nf.loops):
                nl[uv_dst].uv = l[uv_src].uv
    bmesh.ops.delete(bm, geom=faces, context="FACES")
    bm.to_mesh(me)
    bm.free()
    rme = bpy.data.meshes.new("Rotor")
    rotor_bm.to_mesh(rme)
    rotor_bm.free()
    for m in me.materials:
        rme.materials.append(m)
    rotor = bpy.data.objects.new("Rotor", rme)
    bpy.context.scene.collection.objects.link(rotor)
    print(f"ROTOR {len(sel)} faces")
    return rotor, Vector((hx, (spec["blades_y"][0] + spec["blades_y"][1]) / 2, hz))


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
    rotor = pivot = None
    if name in ROTOR:
        rotor, pivot = split_rotor(objs[0], ROTOR[name])
        objs.append(rotor)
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
    if rotor:  # its own node, origin on the hub axis
        objs.remove(rotor)
        pivot = t @ pivot
        rotor.data.transform(Matrix.Translation(-pivot))
        rotor.location = pivot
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
    if name in STYLE:
        stylize(ob, name)
        if rotor:
            stylize(rotor, name)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    if rotor:
        rotor.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=True,
                              export_vertex_color="ACTIVE" if name in STYLE else "MATERIAL")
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


def hollow(objs, body, height, floors=1, floor=None, ramp_in=False, drop=(), band=False, under_roof=False):
    """Cuts interior, door and windows out of a building (final coordinates: front = +Y).
    band: the walls are measured where the body's edges cross 1 m above the floor, not from the whole
    body (a roof overhang would otherwise put the walls inside the interior cut).
    under_roof: the interior stops 0.15 m under the body's lowest big upward face above 2.2 m (flat roof)."""
    for o in [o for o in objs if o.name in drop]:
        objs.remove(o)
        bpy.data.objects.remove(o, do_unlink=True)
    bl, bh = bounds([body])
    if band:
        z = (bl.z if floor is None else floor) + 1.0
        vs = [body.matrix_world @ v.co for v in body.data.vertices]
        pts = []
        for e in body.data.edges:
            a, b = vs[e.vertices[0]], vs[e.vertices[1]]
            if (a.z - z) * (b.z - z) < 0:
                pts.append(a.lerp(b, (z - a.z) / (b.z - a.z)))
        bl = Vector((min(p.x for p in pts), min(p.y for p in pts), bl.z))
        bh = Vector((max(p.x for p in pts), max(p.y for p in pts), bh.z))
        print(f"BAND walls {bl.x:.2f}..{bh.x:.2f} x {bl.y:.2f}..{bh.y:.2f}")
    floor = bl.z if floor is None else floor
    top = floor + min(height, bh.z - floor - 0.25)
    if under_roof:
        mw = body.matrix_world
        roofs = [(mw @ p.center).z for p in body.data.polygons
                 if (mw.to_3x3() @ p.normal).normalized().z > 0.9 and p.area > 2.0 and (mw @ p.center).z > floor + 2.2]
        if roofs:
            top = min(top, min(roofs) - 0.15)
            print(f"UNDER ROOF top {top:.2f}")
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


if __name__ == "__main__":  # importable: tools/forge/families/gazette.py reuses stylize
    for n, spec in ASSETS.items():
        if not ONLY or n in ONLY:
            convert(n, *spec)
