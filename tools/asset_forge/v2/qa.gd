extends SceneTree

const Palette = preload("res://palette_adapter.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string("res://qa.json"))
	var failures: Array[String] = []
	for row: Dictionary in entries:
		if not await _check(row):
			failures.append(row.id)
	print("V2_GODOT imports=", entries.size(), " failures=", failures)
	quit(0 if failures.is_empty() else 1)


func _check(row: Dictionary) -> bool:
	var scene := load(row.resource) as PackedScene
	if scene == null:
		return false
	var asset := scene.instantiate() as Node3D
	root.add_child(asset)
	var atlas: bool = row.get("material_mode","")=="atlas"
	var ok := true if atlas else Palette.apply(asset) > 0
	var atlas_surfaces := 0
	var meshes := asset.find_children("*","MeshInstance3D",true,false)
	if asset is MeshInstance3D:
		meshes.append(asset)
	ok = ok and not meshes.is_empty()
	var bounds := AABB()
	var first := true
	for item: MeshInstance3D in meshes:
		var mesh_bounds := item.global_transform * item.get_aabb()
		bounds = mesh_bounds if first else bounds.merge(mesh_bounds)
		first = false
		for i in item.mesh.get_surface_count():
			var arrays := item.mesh.surface_get_arrays(i)
			ok = ok and arrays[Mesh.ARRAY_NORMAL] != null
			var material := item.mesh.surface_get_material(i) as BaseMaterial3D
			if atlas and material and material.resource_name.begins_with("ForgeAtlas_"):
				atlas_surfaces += 1
				ok = ok and material.albedo_texture != null and arrays[Mesh.ARRAY_TEX_UV] != null and arrays[Mesh.ARRAY_TEX_UV2] != null
	ok = ok and (not atlas or atlas_surfaces>0)
	var stats: Dictionary = row.get("statistics",row.get("after",{}))
	if row.category != "characters" and not row.has("animations"):
		ok = ok and bounds.size.distance_to(_vec(stats.dimensions_m)) < 0.006
	if row.has("bones"):
		var skeleton: Skeleton3D = asset.find_children("*","Skeleton3D",true,false).front()
		ok = ok and skeleton != null
		if skeleton:
			var bones: Array[String] = []
			for i in skeleton.get_bone_count():
				bones.append(skeleton.get_bone_name(i))
			bones.sort()
			ok = ok and bones == row.bones
		ok = ok and meshes.size()==1 and meshes[0].mesh.get_surface_count()<=3
	if row.has("animations"):
		var tracks := asset.find_children("*","AnimationPlayer",true,false)
		ok = ok and tracks.size()==1
		if tracks.size()==1:
			var player: AnimationPlayer = tracks.front()
			for clip: String in row.animations:
				ok = ok and player.has_animation(clip)
				if player.has_animation(clip):
					player.play(clip)
					player.advance(0.18)
	if row.category=="buildings":
		ok = await _walk_path(asset,row) and ok
	asset.free()
	await process_frame
	if not ok:
		printerr("V2_QA_FAILED ", row.id, " bounds=", bounds)
	return ok


func _walk_path(asset: Node3D,row: Dictionary) -> bool:
	var hinge := asset.find_child(row.door_node,true,false) as Node3D
	if hinge == null:
		return false
	hinge.rotation.y = -PI/2
	for expected: String in row.window_nodes:
		if asset.find_child(expected,true,false)==null:
			return false
	var body := StaticBody3D.new()
	for part: Dictionary in row.collision.parts:
		var node := CollisionShape3D.new()
		node.shape = BoxShape3D.new()
		node.shape.size = _vec(part.size_m)
		node.position = _vec(part.center_m)
		body.add_child(node)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var space := asset.get_world_3d().direct_space_state
	var street := _vec(row.walk_test.street)
	var inside := _vec(row.walk_test.inside)
	var blocked := _vec(row.walk_test.blocked)
	var clear_entry := space.intersect_ray(PhysicsRayQueryParameters3D.create(street,inside)).is_empty()
	var wall_hit := not space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(blocked.x,street.y,street.z),blocked)).is_empty()
	var floor_hit := not space.intersect_ray(PhysicsRayQueryParameters3D.create(inside+Vector3.UP*.3,inside-Vector3.UP*2)).is_empty()
	body.free()
	if not (clear_entry and wall_hit and floor_hit):
		printerr("V2_BUILDING_PATH ",row.id," clear=",clear_entry," wall=",wall_hit," floor=",floor_hit)
	return clear_entry and wall_hit and floor_hit


func _vec(values: Array) -> Vector3:
	return Vector3(values[0],values[1],values[2])
