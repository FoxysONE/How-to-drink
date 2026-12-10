"""Blender review renders of the character prototypes (tools/forge/families/cowboy_proto.py).

    blender -b --factory-startup --python tools/forge/render_proto.py -- <project root> [a b c]

Same cameras, light and distance for every variant: front / side / back orthographic, three-quarter,
face close-up, full body, plus front and three-quarter wireframes. Output docs/characters_proto/blender/,
geometry stats in docs/characters_proto/stats.json. Colours: the style-sheet palette (PROTO_COLORS),
the same values the Godot bench passes to Visuals.tint.
"""
import bpy, json, math, os, sys
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
ROOT = argv[0]
KEYS = argv[1:] or ["a", "b", "c"]
OUT = os.path.join(ROOT, "docs", "characters_proto", "blender")
os.makedirs(OUT, exist_ok=True)

PROTO_COLORS = {"skin": "C9A07A", "white": "ECE9E2", "eyes": "1E1B19", "mouth": "3B2220", "pants": "6B4A36",
                "boots": "5A3A28", "leather": "3E2B20", "brass": "C49A45", "iron": "3A3836", "hat": "7A4E34",
                "hair": "4A3426", "vest": "4A3326", "poncho": "A9493A", "poncho_band": "E2C9A0", "accent": "A9493A"}
SHIRT = {"a": "7A8A99", "b": "E3CFA8", "c": "E3CFA8"}
HAIR = {"a": "4A3426", "b": "9A7448", "c": "4A3426"}


def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


sc = bpy.context.scene
# EEVEE, one warm sun + sky fill: close to the style sheet's daylight; flat-shaded meshes keep their facets
for eng in ("BLENDER_EEVEE", "BLENDER_EEVEE_NEXT"):
    try:
        sc.render.engine = eng
        break
    except TypeError:
        pass
sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
sun.data.energy = 3.2
sun.data.color = (1.0, 0.93, 0.82)
sun.rotation_euler = (math.radians(-50), 0, math.radians(-35))  # from the front-left, slightly above
sc.collection.objects.link(sun)
sc.render.resolution_x, sc.render.resolution_y = 720, 900
sc.display_settings.display_device = "sRGB"
sc.view_settings.view_transform = "Standard"
sc.world = sc.world or bpy.data.worlds.new("w")
sc.world.use_nodes = True if bpy.app.version < (5, 0, 0) else sc.world.use_nodes
bg = next((n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND"), None) if sc.world.node_tree else None
if bg:
    bg.inputs[0].default_value = (*lin("D9C3A0"), 1)
    bg.inputs[1].default_value = 0.55
sc.world.color = lin("D9C3A0")

stats = {}
spath = os.path.join(ROOT, "docs", "characters_proto", "stats.json")
if os.path.exists(spath):
    stats = json.load(open(spath, encoding="utf-8"))


def cam(name, loc, target, ortho=None, lens=50):
    c = bpy.data.objects.get(name) or bpy.data.objects.new(name, bpy.data.cameras.new(name))
    if c.name not in sc.collection.objects:
        sc.collection.objects.link(c)
    c.location = loc
    c.rotation_euler = (Vector(target) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    c.data.type = "ORTHO" if ortho else "PERSP"
    if ortho:
        c.data.ortho_scale = ortho
    c.data.lens = lens
    return c


def shoot(c, path):
    sc.camera = c
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)


for key in KEYS:
    for o in list(bpy.data.objects):
        if o.type not in ("LIGHT", "CAMERA"):
            bpy.data.objects.remove(o, do_unlink=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "models", "proto_cowboy_%s.glb" % key))
    for a in [o for o in bpy.data.objects if o.type == "ARMATURE"]:
        a.data.pose_position = "REST"
        if a.animation_data:
            a.animation_data.action = None
    for o in [o for o in bpy.data.objects if o.type == "MESH" and o.parent is None]:
        bpy.data.objects.remove(o, do_unlink=True)  # the glTF importer's bone-display icosphere, not part of the model
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    cols = dict(PROTO_COLORS, shirt=SHIRT[key], hair=HAIR[key])
    for m in bpy.data.materials:
        base = m.name.split(".")[0]
        if base in cols or base == "wire":
            c = (*lin(cols[base]), 1.0) if base != "wire" else (0.03, 0.025, 0.02, 1)
            m.diffuse_color = c
            b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if m.node_tree else None
            if b:
                b.inputs["Base Color"].default_value = c
                b.inputs["Roughness"].default_value = 0.95
                b.inputs["Metallic"].default_value = 0.0
    tris = {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in meshes}
    mats = sorted({m.name.split(".")[0] for o in meshes for m in o.data.materials if m})
    hi = max((o.matrix_world @ Vector(c)).z for o in meshes for c in o.bound_box)
    stats[key] = {"tris": sum(tris.values()), "parts": len(meshes), "materials": mats, "height_m": round(hi, 3), "tris_by_part": tris}
    H = 2.25
    views = {
        "front": cam("front", (0, 6, 1.1), (0, 0, 1.1), ortho=H),
        "side": cam("side", (6, 0, 1.1), (0, 0, 1.1), ortho=H),
        "back": cam("back", (0, -6, 1.1), (0, 0, 1.1), ortho=H),
        "threequarter": cam("tq", (2.6, 4.2, 1.6), (0, 0, 1.05), lens=50),
        "face": cam("face", (0.42, 1.25, 1.88), (0, 0, 1.8), lens=50),
        "full": cam("full", (1.6, 4.6, 0.9), (0, 0, 1.0), lens=45),
    }
    for name, c in views.items():
        shoot(c, os.path.join(OUT, "%s_%s.png" % (key, name)))
    # wireframe overlay: dark wire copies over the flat model
    wm = bpy.data.materials.get("wire") or bpy.data.materials.new("wire")
    wm.diffuse_color = (0.03, 0.025, 0.02, 1)
    if bpy.app.version < (5, 0, 0):
        wm.use_nodes = True
    wb = next((n for n in wm.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if wm.node_tree else None
    if wb:
        wb.inputs["Base Color"].default_value = (0.03, 0.025, 0.02, 1)
    for o in meshes:
        w = o.copy()
        w.data = o.data.copy()
        sc.collection.objects.link(w)
        w.data.materials.clear()
        w.data.materials.append(wm)
        mod = w.modifiers.new("wire", "WIREFRAME")
        mod.thickness = 0.0025
        mod.use_replace = True
        w.modifiers.move(len(w.modifiers) - 1, 0)
    shoot(views["front"], os.path.join(OUT, "%s_wire_front.png" % key))
    shoot(views["threequarter"], os.path.join(OUT, "%s_wire_threequarter.png" % key))
    shoot(views["face"], os.path.join(OUT, "%s_wire_face.png" % key))
    print("PROTO", key, stats[key]["tris"], "tris")

json.dump(stats, open(spath, "w", encoding="utf-8"), indent=1)
