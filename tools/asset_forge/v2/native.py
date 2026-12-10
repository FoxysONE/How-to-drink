"""Native Blender helpers for the V2 staging pipeline."""
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[2]
sys.path.insert(0, str(PROJECT / "tools/forge"))
sys.path.insert(0, str(HERE.parent / "generators"))
from core import PALETTE, lin, mat

VIEWS = {"front": (0,1,.04), "side": (1,0,.03), "back": (0,-1,.04), "quarter": (.7,1,.55)}


def reset():
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.ops.outliner.orphans_purge(do_recursive=True)


def mesh_objects():
    return [obj for obj in bpy.context.scene.objects if obj.type == "MESH" and obj.data.materials]


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2)+"\n", encoding="utf-8")


def shader(material):
    return next((n for n in material.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None) if material.node_tree else None


def describe(material):
    node = shader(material)
    if node is None:
        return None
    sockets = node.inputs
    diffuse = tuple(sockets["Base Color"].default_value)
    alpha = sockets["Alpha"].default_value
    emission = sockets["Emission Strength"].default_value
    if alpha < .999 or emission > .001 or any(inp.is_linked for inp in sockets):
        return None
    return (round(sockets["Roughness"].default_value, 5), round(sockets["Metallic"].default_value, 5)), diffuse


def bake_vertices(objects, palette=None):
    """Merge constant opaque PBR-compatible surfaces inside each mesh, preserving node pivots."""
    palette = palette or {}
    groups = {}
    for obj in objects:
        mesh = obj.data
        original = list(mesh.materials)
        polygroups = []
        colors = mesh.color_attributes.new(name="ForgeColor", type="FLOAT_COLOR", domain="CORNER")
        for polygon in mesh.polygons:
            material = original[polygon.material_index]
            info = describe(material)
            if info is None:
                shared, color = material, (1,1,1,1)
            else:
                params, original_color = info
                color = (*lin(palette[material.name]),1) if material.name in palette else original_color
                if params not in groups:
                    shared = bpy.data.materials.new(f"ForgePalette_R{params[0]:.3f}_M{params[1]:.3f}")
                    bsdf = shader(shared)
                    bsdf.inputs["Base Color"].default_value = (1,1,1,1)
                    bsdf.inputs["Roughness"].default_value, bsdf.inputs["Metallic"].default_value = params
                    attrib = shared.node_tree.nodes.new("ShaderNodeVertexColor")
                    attrib.layer_name = colors.name
                    shared.node_tree.links.new(attrib.outputs["Color"], bsdf.inputs["Base Color"])
                    groups[params] = shared
                shared = groups[params]
            polygroups.append(shared)
            for loop in polygon.loop_indices:
                colors.data[loop].color = color
        mesh.materials.clear()
        indices = {}
        for polygon, material in zip(mesh.polygons, polygroups):
            if material not in indices:
                indices[material] = len(mesh.materials)
                mesh.materials.append(material)
            polygon.material_index = indices[material]
        mesh.color_attributes.active_color = colors


def export(identifier, directory, animated=False):
    directory.mkdir(exist_ok=True, parents=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(directory/f"{identifier}.blend"), compress=True)
    bpy.ops.export_scene.gltf(filepath=str(directory/f"{identifier}.glb"), export_format="GLB",
                              export_vertex_color="MATERIAL", export_animations=bool(animated),
                              export_animation_mode=animated if isinstance(animated,str) else "ACTIONS")


def inspect(objects):
    triangles = zero_area = invalid = unweighted = bad_weight = 0
    low, high = [float("inf")]*3, [float("-inf")]*3
    for obj in objects:
        data = obj.data
        points = [obj.matrix_world @ vert.co for vert in data.vertices]
        skinned = any(mod.type == "ARMATURE" for mod in obj.modifiers)
        if skinned:
            for vert in data.vertices:
                count = sum(group.weight > .0001 for group in vert.groups)
                unweighted += count == 0
                bad_weight += count > 4 or (count > 0 and abs(sum(g.weight for g in vert.groups)-1) > .001)
        for point in points:
            for i,v in enumerate(point):
                low[i],high[i] = min(low[i],v),max(high[i],v)
        data.calc_loop_triangles()
        for tri in data.loop_triangles:
            a,b,c = (points[i] for i in tri.vertices)
            zero_area += (b-a).cross(c-a).length_squared < 1e-20
            invalid += not all(math.isfinite(x) for x in tri.normal)
            triangles += 1
    if triangles == 0:
        raise ValueError("No mesh triangles")
    return dict(triangles=triangles, zero_area=zero_area, invalid_normals=invalid,
                unweighted=unweighted, bad_weight=bad_weight,
                uv_meshes=sum(bool(obj.data.uv_layers) for obj in objects),
                surfaces=sum(len(obj.data.materials) for obj in objects), meshes=len(objects),
                dimensions_m=[round(high[i]-low[i],5) for i in (0,2,1)], floor_m=round(low[2],5))


def metric_uv(obj):
    uv = obj.data.uv_layers.new(name="UVMap")
    for polygon in obj.data.polygons:
        axis=max(range(3),key=lambda i: abs(polygon.normal[i]))
        u,v=((1,2),(0,2),(0,1))[axis]
        for j in polygon.loop_indices:
            p = obj.data.vertices[obj.data.loops[j].vertex_index].co
            uv.data[j].uv = p[u],p[v]


def photograph(directory, transparent=False, size=384, angles=("quarter",), vertex_colors=False):
    """Orthographic turntable fitted to the evaluated mesh."""
    scene = bpy.context.scene
    points = [obj.matrix_world@Vector(corner) for obj in mesh_objects() for corner in obj.bound_box]
    lo = Vector([min(p[i] for p in points) for i in range(3)])
    hi = Vector([max(p[i] for p in points) for i in range(3)])
    target = (lo+hi)/2
    data = bpy.data.cameras.new("Forge camera")
    camera = bpy.data.objects.new("Forge camera",data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    data.type = "ORTHO"
    scene.render.engine = "BLENDER_WORKBENCH"
    sh = scene.display.shading
    sh.light = "STUDIO"
    sh.color_type = "VERTEX" if vertex_colors else "MATERIAL"
    sh.show_cavity = True
    sh.cavity_type = "BOTH"
    sh.background_type = "WORLD"
    scene.world = scene.world or bpy.data.worlds.new("Review world")
    scene.world.color = (.13,.145,.16)
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.exposure = .35
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA" if transparent else "RGB"
    scene.render.film_transparent = transparent
    scene.render.dither_intensity = 0
    for material in bpy.data.materials:
        node = shader(material)
        if node:
            material.diffuse_color = node.inputs["Base Color"].default_value
    directory.mkdir(parents=True, exist_ok=True)
    for view in angles:
        direction = Vector(VIEWS[view]).normalized()
        camera.location = target+direction*max((hi-lo).length, .2)*2.5
        camera.rotation_euler = (-direction).to_track_quat("-Z","Y").to_euler()
        inverse = camera.rotation_euler.to_matrix().transposed()
        data.ortho_scale = max(max(abs((inverse@(p-target))[i]) for p in points for i in (0,1))*2.32,.004)
        scene.render.filepath = str(directory/f"{view}.png")
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(camera,do_unlink=True)

def bake_atlas(objects, atlas_file, mapping):
    """Use one padded swatch atlas on UV0, retaining the original metric UVs as UV1."""
    atlas = bpy.data.images.load(str(atlas_file), check_existing=True)
    atlas.pack()
    coords = mapping["swatch_centers_blender_uv"]

    def srgb(value):
        return 12.92*value if value <= .0031308 else 1.055*value**(1/2.4)-.055

    def key(color):
        return "".join(f"{round(max(0,min(srgb(c),1))*255):02X}" for c in color[:3])

    for obj in objects:
        mesh = obj.data
        uv = mesh.uv_layers[0] if mesh.uv_layers else mesh.uv_layers.new(name="ForgeAtlasUV")
        uv.name = "ForgeAtlasUV"
        backup = mesh.uv_layers.new(name="MetricUV",do_init=True)
        for i in range(len(uv.data)):
            backup.data[i].uv = uv.data[i].uv
        color = mesh.color_attributes["ForgeColor"]
        for polygon in mesh.polygons:
            material = mesh.materials[polygon.material_index]
            if not material.name.startswith(("ForgePalette_", "ForgeAtlas_")):
                continue
            for loop in polygon.loop_indices:
                uv.data[loop].uv = coords[key(color.data[loop].color)]
    for material in bpy.data.materials:
        if not material.name.startswith("ForgePalette_"):
            continue
        material.name = material.name.replace("ForgePalette_","ForgeAtlas_",1)
        node = shader(material)
        tree = material.node_tree
        for link in list(node.inputs["Base Color"].links):
            tree.links.remove(link)
        texture = tree.nodes.new("ShaderNodeTexImage")
        texture.image = atlas
        texture.interpolation = "Closest"
        tree.links.new(texture.outputs["Color"],node.inputs["Base Color"])
