extends RefCounted
## Set the color flag explicitly on the staged palette materials. Godot's glTF
## import deduplication can leave the flag unset on shared source definitions.

static func apply(root: Node) -> int:
	var surfaces := 0
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for item: MeshInstance3D in meshes:
		for i in item.mesh.get_surface_count():
			var material := item.mesh.surface_get_material(i) as BaseMaterial3D
			if material == null or not material.resource_name.begins_with("ForgePalette_"):
				continue
			var colors: Variant = item.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
			if colors == null or colors.is_empty():
				push_error("Missing palette colors on %s surface %d" % [item.name, i])
				return -1
			material.vertex_color_use_as_albedo = true
			surfaces += 1
	return surfaces
