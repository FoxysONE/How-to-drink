"""Small reproducible native geometry evaluation experiment. No external node packs."""
import json
import sys
import time
from pathlib import Path

import bpy

target = Path(sys.argv[-1])
target.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
mesh = bpy.data.meshes.new("PrototypeInput")
obj = bpy.data.objects.new("GeometryNodesTrial", mesh)
bpy.context.scene.collection.objects.link(obj)
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
group = bpy.data.node_groups.new("Repeated Board Trial", "GeometryNodeTree")
group.interface.new_socket(name="Geometry", in_out="INPUT", socket_type="NodeSocketGeometry")
group.interface.new_socket(name="Geometry", in_out="OUTPUT", socket_type="NodeSocketGeometry")
output = group.nodes.new("NodeGroupOutput")
cube = group.nodes.new("GeometryNodeMeshCube")
cube.inputs["Size"].default_value = (.31, .06, 1.12)
line = group.nodes.new("GeometryNodeMeshLine")
line.inputs["Count"].default_value = 7
line.inputs["Offset"].default_value = (.315, 0, 0)
instance = group.nodes.new("GeometryNodeInstanceOnPoints")
realize = group.nodes.new("GeometryNodeRealizeInstances")
for source, out, dest, entry in [
    (cube, "Mesh", instance, "Instance"), (line, "Mesh", instance, "Points"),
    (instance, "Instances", realize, "Geometry"), (realize, "Geometry", output, "Geometry"),
]:
    group.links.new(source.outputs[out], dest.inputs[entry])
modifier = obj.modifiers.new("Board Repeat", "NODES")
modifier.node_group = group
start = time.perf_counter()
bpy.context.view_layer.update()
bpy.ops.object.modifier_apply(modifier=modifier.name)
eval_ms = (time.perf_counter() - start) * 1000
obj.data.calc_loop_triangles()
assert len(obj.data.loop_triangles) == 7 * 12
bpy.ops.export_scene.gltf(filepath=str(target / "native-geometry-nodes.glb"), export_format="GLB", use_selection=True)
result = {"triangles": len(obj.data.loop_triangles), "evaluation_and_apply_ms": round(eval_ms, 2),
          "blender": bpy.app.version_string, "conclusion": "native repeat/export works; use explicit meshes for authored profiles"}
(target / "geometry-nodes.json").write_text(json.dumps(result, indent=2)+"\n")
print("FORGE_GEOMETRY_NODES", result)
