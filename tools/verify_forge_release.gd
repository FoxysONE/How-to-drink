extends SceneTree
## Run from the game project with --script tools/verify_forge_release.gd -- <release dir>.

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Expected one release directory")
		quit(2)
		return
	var base := ProjectSettings.globalize_path(args[0])
	var release: Variant = JSON.parse_string(FileAccess.get_file_as_string(base.path_join("release.json")))
	if not release is Dictionary or not release["categories"].has("furniture"):
		push_error("Expected a release containing the furniture category")
		quit(2)
		return
	var failures := 0
	for item: Dictionary in release["catalog"]:
		var error := _verify(base, item)
		if not error.is_empty():
			print("FORGE_FAIL ", item["id"], " ", error)
			failures += 1
	print("FORGE_RELEASE catalog=%d failures=%d" % [release["catalog"].size(), failures])
	quit(1 if failures else 0)


func _verify(base: String, item: Dictionary) -> String:
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var path := base.path_join(item["selected_model"])
	if document.append_from_file(path, state) != OK:
		return "GLB parse failed"
	var scene := document.generate_scene(state) as Node3D
	if scene == null:
		return "GLB scene failed to instantiate"
	var bounds := _bounds(scene, Transform3D.IDENTITY)
	scene.free()
	var expected := _vector(item["dimensions_m"])
	if (bounds.size - expected).abs().length() > 0.035:
		return "dimension mismatch: imported %s, expected %s" % [bounds.size, expected]
	if item["pivot"] == "floor_center" and absf(bounds.position.y) > 0.035:
		return "floor pivot offset %f m" % bounds.position.y
	if item["placement"] == "wall" and absf(bounds.end.z) > 0.05:
		return "wall pivot offset %f m" % bounds.end.z
	for resolution in [256, 512]:
		var image := Image.load_from_file(base.path_join(item["icon_%d" % resolution]))
		if image == null or image.get_size() != Vector2i(resolution, resolution):
			return "invalid %dpx icon" % resolution
		if not image.detect_alpha() or image.get_used_rect() == Rect2i():
			return "nontransparent or empty %dpx icon" % resolution
	return ""


func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])


func _bounds(node: Node3D, parent: Transform3D) -> AABB:
	var transform := parent * node.transform
	var bounds := AABB()
	if node is MeshInstance3D and node.mesh != null:
		bounds = transform * node.get_aabb()
	for child: Node in node.get_children():
		if not child is Node3D:
			continue
		var other := _bounds(child, transform)
		if other.has_volume() or other.has_surface():
			bounds = bounds.merge(other) if bounds.has_surface() else other
	return bounds
