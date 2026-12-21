import json
import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
JOB = json.loads(Path(sys.argv[-1]).read_text(encoding="utf-8"))
bpy.context.preferences.filepaths.save_version = 0
# The shared forge keeps the existing named game palette and mesh primitives.
sys.argv[sys.argv.index("--") + 1:] = [str(ROOT / "builds/forge-scratch")]
sys.path.insert(0, str(ROOT / "tools/forge"))
sys.path.insert(0, str(HERE / "generators"))
from furniture import MODELS as FURNITURE, counter
from decor import MODELS as DECOR, PIVOTS as DECOR_PIVOTS
from props import MODELS as PROPS, PIVOTS as PROP_PIVOTS

from architecture import MODELS as ARCHITECTURE, COMPOUND, PIVOTS as ARCH_PIVOTS
from environment import MODELS as ENVIRONMENT
from character import MODELS as CHARACTERS, PIVOTS as CHARACTER_PIVOTS
from animals import MODELS as ANIMALS, JOINTS

MODELS = FURNITURE | DECOR | PROPS | ARCHITECTURE | ENVIRONMENT | CHARACTERS | ANIMALS
PIVOTS = DECOR_PIVOTS | PROP_PIVOTS | CHARACTER_PIVOTS | ARCH_PIVOTS

DIRECTIONS = {"front": (0,1,.04), "side": (1,0,.03), "back": (0,-1,.04), "quarter": (.68,1,.57)}
LOOKS = {"honey": ("wood_light", "wood"), "aged": ("wood", "wood_pale")}
BASE = ROOT / "assets/models"


def clear():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.ops.outliner.orphans_purge(do_recursive=True)


def meshes():
    return [o for o in bpy.context.scene.objects if o.type == "MESH" and o.data.materials]


def inspect_mesh():
    points = []
    seen = set()
    duplicates = zero_area = triangles = uv_meshes = invalid_normals = 0
    materials = set()
    for obj in meshes():
        data = obj.data
        data.calc_loop_triangles()
        mapped = [obj.matrix_world @ v.co for v in data.vertices]
        points.extend(mapped)
        uv_meshes += bool(data.uv_layers)
        materials.update(mat.name for mat in data.materials if mat)
        for tri in data.loop_triangles:
            a,b,c = (mapped[i] for i in tri.vertices)
            zero_area += (b-a).cross(c-a).length_squared < 1e-20
            invalid_normals += not all(math.isfinite(v) for v in tri.normal)
            key = tuple(sorted(tuple(round(v,6) for v in point) for point in (a,b,c)))
            duplicates += key in seen
            seen.add(key)
            triangles += 1
    if not points or not all(math.isfinite(v) for vector in points for v in vector):
        raise ValueError("Missing or non-finite mesh positions")
    low = [min(v[i] for v in points) for i in range(3)]
    high = [max(v[i] for v in points) for i in range(3)]
    dims = [high[i]-low[i] for i in range(3)]
    return {
        "triangles": triangles, "zero_area": zero_area, "coincident": duplicates,
        "invalid_normals": invalid_normals, "materials": sorted(materials),
        "dimensions_m": [round(dims[i], 4) for i in (0,2,1)], "floor_offset_m": round(low[2],4),
        "uv_meshes": uv_meshes, "meshes": len(meshes()),
    }, points


def set_uv(obj):
    """Metric UVs on each dominant plane retain consistent grain size for game textures."""
    uv = obj.data.uv_layers.new(name="UVMap")
    for polygon in obj.data.polygons:
        normal = polygon.normal
        axis = max(range(3), key=lambda i: abs(normal[i]))
        u,v = ((1,2),(0,2),(0,1))[axis]
        for loop_index in polygon.loop_indices:
            co = obj.data.vertices[obj.data.loops[loop_index].vertex_index].co
            uv.data[loop_index].uv = (co[u],co[v])


def render(folder, model_points, views, resolution, compare_scale=None):
    sc = bpy.context.scene
    sh = sc.display.shading
    sc.render.engine = "BLENDER_WORKBENCH"
    sh.light = "STUDIO"
    sh.studiolight_rotate_z = .2
    sh.color_type = "MATERIAL"
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.background_type = "WORLD"
    sc.world = sc.world or bpy.data.worlds.new("Preview")
    sc.world.color = (.13,.145,.16)
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.exposure = .45
    sc.render.resolution_x = sc.render.resolution_y = resolution
    sc.render.image_settings.file_format = "PNG"
    sc.render.dither_intensity = 0
    for mat in bpy.data.materials:
        if mat.node_tree:
            bsdf = next((node for node in mat.node_tree.nodes if node.type == "BSDF_PRINCIPLED"),None)
            if bsdf:
                mat.diffuse_color = bsdf.inputs["Base Color"].default_value
    low = Vector([min(p[i] for p in model_points) for i in range(3)])
    high = Vector([max(p[i] for p in model_points) for i in range(3)])
    center = (low + high) / 2
    camera = bpy.data.objects.new("InspectionCamera", bpy.data.cameras.new("InspectionCamera"))
    sc.collection.objects.link(camera)
    sc.camera = camera
    camera.data.type = "ORTHO"
    for label in views:
        direction = Vector(DIRECTIONS["quarter" if label == "wire" else label]).normalized()
        camera.location = center + direction * max((high-low).length, .1) * 2.5
        camera.rotation_euler = (-direction).to_track_quat("-Z","Y").to_euler()
        inverse = camera.rotation_euler.to_matrix().transposed()
        corners = [Vector((x,y,z)) for x in (low.x, high.x) for y in (low.y, high.y) for z in (low.z, high.z)]
        span = max(abs((inverse @ (point-center))[i]) for point in corners for i in (0,1))
        camera.data.ortho_scale = max(2.28 * span, compare_scale or 0, .05)
        wire = []
        if label == "wire":
            for obj in meshes():
                modifier = obj.modifiers.new("Preview edges", "WIREFRAME")
                modifier.thickness = camera.data.ortho_scale * .002
                wire.append((obj,modifier))
        sc.render.filepath = str(folder / f"{label}.png")
        bpy.ops.render.render(write_still=True)
        for obj,modifier in wire:
            obj.modifiers.remove(modifier)


def load_glb(path):
    clear()
    bpy.ops.import_scene.gltf(filepath=str(path))


def assemble_preview(path):
    fake_variants = {
        "Torso_Medium", "Vest_Medium", "Hat_Cowboy", "Nose_Round", "Hair_Short", "Mustache_Walrus"
    }
    if path.stem == "townsfolk":
        prefixes = ("Torso_", "Vest_", "Jacket_", "Apron_", "Overalls_", "Hat_", "Nose_", "Hair_", "Beard_", "Mustache_", "Acc_")
        for obj in bpy.context.scene.objects:
            if obj.type == "ARMATURE":
                obj.data.pose_position = "REST"
            if obj.name.startswith(prefixes) or obj.name == "Skirt":
                obj.hide_render = obj.name not in fake_variants


def build(item):
    clear()
    folder = Path(item["folder"])
    folder.mkdir(parents=True,exist_ok=True)
    name = item["name"]
    generator, budget, collision_box = MODELS[name]
    pivot = PIVOTS.get(name, "floor_center")
    rng = random.Random(item["seed"])
    colors = LOOKS[item["look"]]
    if generator == counter:
        obj = generator(name,rng,*colors,width=.71 if name.endswith("_end") else 3.08)
    elif name in PROPS or name in ARCHITECTURE or name in ENVIRONMENT or name in CHARACTERS or name in ANIMALS:
        obj = generator(rng,*colors,kind=name)
    else:
        obj = generator(rng,*colors)
    for node in bpy.context.scene.objects:
        if node.type == "MESH":
            set_uv(node)
        node.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.wm.save_as_mainfile(filepath=str(folder / f"{name}.blend"), compress=True)
    options = dict(export_animations=True, export_animation_mode="ACTIONS", export_skins=True) if name in CHARACTERS else {}
    output_glb = folder / f"{name}.glb"
    bpy.ops.export_scene.gltf(filepath=str(output_glb),export_format="GLB",
                              use_selection=True,export_yup=True,**options)
    load_glb(folder / f"{name}.glb")
    stats,points = inspect_mesh()
    if stats["zero_area"] or (stats["coincident"] and name not in CHARACTERS) or stats["invalid_normals"] or stats["triangles"] > budget:
        raise ValueError(f"{name} failed mesh gates: {stats}")
    if pivot == "floor_center" and abs(stats["floor_offset_m"]) > .002:
        raise ValueError(f"{name} is off the ground")
    collision = None
    if collision_box:
        offset, extent = collision_box
        collision = {"type": "box", "center_m": [offset[i] for i in (0,2,1)],
                     "size_m": [extent[i] for i in (0,2,1)]}
    if name in COMPOUND:
        collision = {"type": "compound", "parts": [
            {"center_m": [center[i] for i in (0,2,1)],"size_m": [size[i] for i in (0,2,1)]}
            for center,size in COMPOUND[name]]}
    categories = [(PROPS,"service_props"),(ARCHITECTURE,"modular_architecture"),
                  (ENVIRONMENT,"environment"),(CHARACTERS,"character"),(ANIMALS,"animal")]
    category = next((value for group,value in categories if name in group),"saloon_furniture")
    animations = []
    named_nodes = {"wall_clock": ["Pendulum"], "ranch_donkey": ["Head","Tail","LegFL","LegFR","LegBL","LegBR"]}.get(name, JOINTS.get(name, []))
    if name in CHARACTERS:
        database = output_glb.read_bytes()
        length = int.from_bytes(database[12:16],"little")
        gltf = json.loads(database[20:20+length])
        animations = sorted(x["name"] for x in gltf.get("animations",[]))
        if len(animations) != 14:
            raise ValueError(f"{name}: expected 14 animation clips, exported {animations}")
        named_nodes = ["Head","Torso_Slim","Torso_Medium","Torso_Large","Nose_Round","Hat_Cowboy"]
        assemble_preview(output_glb)
        bpy.context.view_layer.update()
    stats.update({"id": name, "category": category, "variant": item["look"],
                  "seed": item["seed"], "budget": budget, "pivot": pivot,
                  "lod_of": name.removesuffix("_lod1") if name.endswith("_lod1") else None,
                  "orientation": "Godot -Z front, Y up", "scale": 1.0,
                  "animations": animations, "godot_animation_names": [clip.removesuffix("_loop") for clip in animations],
                  "collision": collision, "named_nodes": named_nodes,
                  "provenance": "original_procedural", "license": "project-owned candidate, no third-party mesh",
                  "runtime_integration": False,"geometry_validated": True,"godot_reimported": False,
                  "visual_status": "renders_ready", "key": item["key"],"path": f"{name}.glb",
                  "source": f"{name}.blend"})
    render(folder,points,[*DIRECTIONS,"wire"],512,item["compare_scale"])
    (folder / "asset.json").write_text(json.dumps(stats,indent=2)+"\n",encoding="utf-8")


def audit(item):
    folder = Path(item["folder"])
    folder.mkdir(parents=True,exist_ok=True)
    path = BASE / (item["name"] + ".glb")
    load_glb(path)
    stats, points = inspect_mesh()
    stats.update({"id": item["name"], "key": item["key"]})
    assemble_preview(path)
    bpy.context.view_layer.update()
    render(folder,points,list(DIRECTIONS),240,item.get("compare_scale"))
    (folder / "audit.json").write_text(json.dumps(stats,indent=2)+"\n",encoding="utf-8")


errors = []
for item in JOB["items"]:
    try:
        (build if JOB["mode"] == "build" else audit)(item)
        print("FORGE_OK",item["name"],flush=True)
    except Exception as exc:
        errors.append(item["name"])
        print("FORGE_FAIL",item["name"],repr(exc),flush=True)
if errors:
    raise RuntimeError(f"Failed assets: {', '.join(errors)}")
