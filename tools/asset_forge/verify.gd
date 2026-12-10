extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://candidates.json"))
	if not parsed is Array or parsed.is_empty():
		quit(1)
		return
	var errors := 0
	for entry: Dictionary in parsed:
		if not _check(entry):
			printerr("FORGE_BAD_IMPORT ", entry.path)
			errors += 1
	print("FORGE_IMPORT candidates=", parsed.size(), " errors=", errors)
	quit(0 if errors == 0 else 1)


func _check(entry: Dictionary) -> bool:
	var scene := load(entry.path) as PackedScene
	if scene == null:
		return false
	var asset := scene.instantiate() as Node3D
	root.add_child(asset)
	var meshes := asset.find_children("*", "MeshInstance3D", true, false)
	if asset is MeshInstance3D:
		meshes.append(asset)
	var ok := meshes.size() == int(entry.meshes)
	if ok:
		var extents := AABB()
		var materials := {}
		for mesh: MeshInstance3D in meshes:
			var bounds := mesh.global_transform * mesh.get_aabb()
			extents = bounds if extents.size == Vector3.ZERO else extents.merge(bounds)
			for i in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(i)
				if material:
					materials[material.resource_name] = true
		var dimensions := Vector3(entry.dimensions[0], entry.dimensions[1], entry.dimensions[2])
		var names := materials.keys()
		names.sort()
		ok = names == entry.materials
		if entry.pivot != "rig_root":
			ok = ok and extents.size.distance_to(dimensions) < 0.002
		if entry.pivot == "floor_center":
			ok = ok and absf(extents.position.y) < 0.002
		for expected: String in entry.named_nodes:
			ok = ok and asset.find_child(expected, true, false) != null
		if not entry.animations.is_empty():
			var players := asset.find_children("*", "AnimationPlayer", true, false)
			ok = ok and players.size() == 1
			if players.size() == 1:
				var player: AnimationPlayer = players[0]
				for clip: String in entry.animations:
					ok = ok and player.has_animation(clip.trim_suffix("_loop"))
				if player.has_animation("walk"):
					ok = ok and player.get_animation("walk").loop_mode != Animation.LOOP_NONE
					player.play("walk")
					player.advance(0.1)
		if entry.collision is Dictionary:
			var boxes: Array = entry.collision.parts if entry.collision.type == "compound" else [entry.collision]
			var body := StaticBody3D.new()
			asset.add_child(body)
			for box: Dictionary in boxes:
				var collision: Array = box.size_m
				var position: Array = box.center_m
				var collider := CollisionShape3D.new()
				var shape := BoxShape3D.new()
				shape.size = Vector3(collision[0], collision[1], collision[2])
				collider.shape = shape
				collider.position = Vector3(position[0], position[1], position[2])
				body.add_child(collider)
				ok = ok and shape.size.x > 0 and shape.size.y > 0 and shape.size.z > 0
	if not ok:
		print("FORGE_DIAGNOSTIC meshes=", meshes.size(), " expected=", entry.meshes)
		var actual := {}
		for mesh: MeshInstance3D in meshes:
			for i in mesh.mesh.get_surface_count():
				var m := mesh.mesh.surface_get_material(i)
				if m:
					actual[m.resource_name] = true
		print("FORGE_DIAGNOSTIC materials=", actual.keys(), " expected=", entry.materials)
		for node in asset.find_children("*", "AnimationPlayer", true, false):
			print("FORGE_DIAGNOSTIC clips=", node.get_animation_list())
		for expected: String in entry.named_nodes:
			print("FORGE_DIAGNOSTIC node=", expected, " found=", asset.find_child(expected, true, false) != null)
	asset.free()
	return ok
