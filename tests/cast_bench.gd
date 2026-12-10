extends Node3D
## Character model bench (tools/capture_cast.ps1): every archetype in the game's own materials and a
## neutral daylight rig, full-body row + close-up row + back view. Output docs/compare/models/cast_<tag>.png.
## Used to iterate on tools/forge/families/characters.py without loading the town.

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("6f8aa3")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c9c2b4")
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 35, 0)
	sun.light_energy = 1.25
	sun.light_color = Color("fff1dc")
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(60, 30)
	ground.material_override = Visuals.material(Color("c9a878"))
	add_child(ground)
	var ids: Array = Archetypes.TYPES.keys()
	for i in ids.size():
		var v := CharacterVisual.make(ids[i], 7 + i * 3)
		v.position = Vector3((i - ids.size() / 2.0) * 1.05, 0, 0)
		add_child(v)
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.make_current()
	await get_tree().create_timer(0.6).timeout
	var tag := OS.get_environment("CAST_TAG") if OS.get_environment("CAST_TAG") != "" else "now"
	var dir := "res://docs/compare/models/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	# characters face -Z: the camera stands on -Z to see their faces
	var half := ids.size() / 2.0 * 1.05
	var shots := [["full_a", Vector3(-half * 0.5, 1.15, -6.4), Vector3(-half * 0.5, 0.95, 0)],
		["full_b", Vector3(half * 0.5, 1.15, -6.4), Vector3(half * 0.5, 0.95, 0)],
		["close", Vector3(-half + 1.6, 1.72, -2.3), Vector3(-half + 1.6, 1.58, 0)],
		["back", Vector3(-half * 0.5, 1.6, 4.8), Vector3(-half * 0.5, 1.1, 0)]]
	for shot: Array in shots:
		cam.position = shot[1]
		cam.look_at(shot[2])
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%scast_%s_%s.png" % [dir, tag, shot[0]]))
		print("SHOT cast_%s_%s" % [tag, shot[0]])
	# pose row: seat heights, hands and the big head in motion (sitters get a real saloon chair)
	var poses := [CharacterVisual.Pose.SIT, CharacterVisual.Pose.SIT_DRINK, CharacterVisual.Pose.DRINK, CharacterVisual.Pose.CHEER,
		CharacterVisual.Pose.ANGRY, CharacterVisual.Pose.WALK, CharacterVisual.Pose.TALK, CharacterVisual.Pose.LAUGH]
	var vis := find_children("*", "CharacterVisual", false, false)
	for i in vis.size():
		var cv := vis[i] as CharacterVisual
		cv.pose = poses[(i + 6) % poses.size()] # sitters land mid-frame
		if cv.pose in [CharacterVisual.Pose.SIT, CharacterVisual.Pose.SIT_DRINK]:
			var chair: Node3D = load("res://assets/models/forge3/chair_saloon.glb").instantiate()
			chair.position = cv.position
			add_child(chair)
	cam.position = Vector3(-half * 0.5, 1.4, -5.6)
	cam.look_at(Vector3(-half * 0.5, 0.8, 0))
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%scast_%s_poses.png" % [dir, tag]))
	print("SHOT cast_%s_poses" % tag)
	get_tree().quit()
