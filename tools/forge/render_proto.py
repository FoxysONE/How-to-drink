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
SHIRT = {"a": "7A8A99", "b": "E3CFA8", "c": "E3CFA8", "d": "E3CFA8"}
HAIR = {"a": "4A3426", "b": "9A7448", "c": "4A3426", "d": "4A3426"}
# hero pose (bone: XYZ euler), like the sheet: bottle raised in the right fist, left hand at the belt, weight on one leg
HERO = {"hips": (0, 0, -0.06), "chest": (0.04, 0.12, 0.05), "neck": (0.18, 0, -0.03), "head": (-0.12, -0.15, 0.08),
        "leg_up_l": (0, 0, 0.06), "leg_up_r": (0.16, 0, 0.1), "leg_lo_r": (-0.3, 0, 0), "foot_r": (0.12, 0, 0),
        "arm_up_l": (-0.1, -1.25, -0.45), "arm_lo_l": (0.95, 0, 0), "hand_l": (0.25, 0, 0),
        "arm_up_r": (0.35, -0.3, 0.25), "arm_lo_r": (1.9, 0, 0), "hand_r": (-0.2, 0, 0)}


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
        if o.type not in ("LIGHT", "CAMERA") and o.name != "ground":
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
                if base != "wire" and any(o.data.color_attributes for o in meshes):  # D bakes AO into a colour attribute
                    for n in [n for n in m.node_tree.nodes if n.type in ("VERTEX_COLOR", "MIX", "MIX_RGB")]:
                        m.node_tree.nodes.remove(n)  # the importer's own colour chain ignores our palette
                    vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
                    vc.layer_name = next((o.data.color_attributes[0].name for o in meshes if o.data.color_attributes), "")
                    mix = m.node_tree.nodes.new("ShaderNodeMix")
                    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
                    mix.inputs["Factor"].default_value = 1.0
                    mix.inputs[6].default_value = c
                    m.node_tree.links.new(vc.outputs["Color"], mix.inputs[7])
                    m.node_tree.links.new(mix.outputs[2], b.inputs["Base Color"])
                b.inputs["Roughness"].default_value = 0.95
                b.inputs["Metallic"].default_value = 0.0
    gp = bpy.data.objects.get("ground")
    if gp is None:  # sand floor so the figure stands and casts a shadow (kept out of the stats)
        bpy.ops.mesh.primitive_plane_add(size=400)
        gp = bpy.context.active_object
        gp.name = "ground"
        gm = bpy.data.materials.new("ground")
        gm.diffuse_color = (*lin("CDB088"), 1)
        gb = next((n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if gm.node_tree else None
        if gb:
            gb.inputs["Base Color"].default_value = (*lin("CDB088"), 1)
            gb.inputs["Roughness"].default_value = 1.0
        gp.data.materials.append(gm)
    meshes = [o for o in meshes if o.name != "ground"]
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
    if key == "d":  # hero shot, posed, with a bottle in the fist
        for o in [o for o in bpy.data.objects if o.modifiers.get("wire")]:
            bpy.data.objects.remove(o, do_unlink=True)
        a = next(o for o in bpy.data.objects if o.type == "ARMATURE")
        a.data.pose_position = "POSE"
        for pb in a.pose.bones:
            pb.rotation_mode = "XYZ"
            pb.rotation_euler = HERO.get(pb.name, (0, 0, 0))
        pb = a.pose.bones.get("hips")
        if pb:
            pb.location = (0.035, 0, 0)
        bpy.context.view_layer.update()
        hand = a.pose.bones["hand_r"]
        m = a.matrix_world @ hand.matrix
        me = bpy.data.meshes.new("bottle")
        import bmesh
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=7, radius1=0.04, radius2=0.04, depth=0.2)
        bmesh.ops.translate(bm, vec=(0, 0, 0.02), verts=bm.verts)
        r = bmesh.ops.create_cone(bm, cap_ends=True, segments=7, radius1=0.04, radius2=0.014, depth=0.13)
        bmesh.ops.translate(bm, vec=(0, 0, 0.185), verts=r["verts"])
        bm.to_mesh(me)
        bo = bpy.data.objects.new("bottle", me)
        gm = bpy.data.materials.new("glass")
        gm.diffuse_color = (*lin("3F6B3A"), 1)
        gb = next((n for n in gm.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if gm.node_tree else None
        if gb:
            gb.inputs["Base Color"].default_value = (*lin("3F6B3A"), 1)
            gb.inputs["Roughness"].default_value = 0.6
        me.materials.append(gm)
        sc.collection.objects.link(bo)
        # bone Y runs from wrist to fingers: the bottle stands along -Y of the hand (neck up when the forearm is raised)
        from mathutils import Matrix as _M
        bo.matrix_world = m @ _M.Translation((0.0, 0.08, 0.02)) @ _M.Rotation(math.radians(-90), 4, "X")
        shoot(cam("hero", (1.0, 3.6, 1.25), (0, 0, 1.0), lens=45), os.path.join(OUT, "d_hero.png"))
        shoot(cam("heroface", (0.55, 1.2, 1.82), (0, 0.05, 1.74), lens=55), os.path.join(OUT, "d_hero_face.png"))
    print("PROTO", key, stats[key]["tris"], "tris")

json.dump(stats, open(spath, "w", encoding="utf-8"), indent=1)
