extends Node3D
## Claude vs Codex model comparison (tools/capture_compare.ps1): same light, camera and idle pose.
## Pairs: left = game library (CharacterVisual / assets/models), right = Asset Forge V2 staging GLB.
## Prints STAT lines (triangles, surfaces, mesh instances) for each model. Output docs/compare/v075/.

const STAGE := "res://asset_review/"  # gitignored copy of asset_staging/v2 (asset_staging has a .gdignore)
const CHAR_PAIRS := [["cowboy", "cowboy"], ["sheriff", "sheriff"], ["hotelier", "bartender"], ["merchant", "merchant"],
	["miner", "miner"], ["traveler", "traveler"], ["postal_clerk", "clerk"], ["farmer", "farmer"], ["musician", "musician"], ["commoner", "villager"]]
const ANIMAL_PAIRS := [["dog", "dog"], ["cat", "cat"], ["chicken", "hen"], ["cow", "cow"], ["horse", "horse"]]


func _ready() -> void:
	_rig()
	var out := "res://docs/compare/v075/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var cam := Camera3D.new()
	cam.fov = 34
	add_child(cam)
	cam.make_current()
	# characters: 10 pairs, 1.4 m between pairs, 0.75 m inside a pair
	for i in CHAR_PAIRS.size():
		var x := (i - CHAR_PAIRS.size() / 2.0) * 1.7
		var a := CharacterVisual.make(CHAR_PAIRS[i][0], 11)
		a.position = Vector3(x - 0.38, 0, 0)
		add_child(a)
		var b := _codex("characters/cast_%s/cast_%s.glb" % [CHAR_PAIRS[i][1], CHAR_PAIRS[i][1]], Vector3(x + 0.38, 0, 0))
		_stat("claude_" + CHAR_PAIRS[i][0], a)
		_stat("codex_" + CHAR_PAIRS[i][1], b)
	for i in ANIMAL_PAIRS.size():
		var x := (i - ANIMAL_PAIRS.size() / 2.0) * 6.0
		var a := (load("res://assets/models/%s.glb" % ANIMAL_PAIRS[i][0]) as PackedScene).instantiate() as Node3D
		a.position = Vector3(x - [0.5, 0.35, 0.25, 1.2, 1.2][i], 0, 12)
		add_child(a)
		var b := _codex("wildlife/animal_%s/animal_%s.glb" % [ANIMAL_PAIRS[i][1], ANIMAL_PAIRS[i][1]], Vector3(x + [0.5, 0.35, 0.25, 1.2, 1.2][i], 0, 12))
		_stat("claude_" + ANIMAL_PAIRS[i][0], a)
		_stat("codex_" + ANIMAL_PAIRS[i][1], b)
	await get_tree().create_timer(0.8).timeout
	var w := CHAR_PAIRS.size() * 1.7 / 2.0
	var shots := [["chars_a", Vector3(-w * 0.5, 1.2, -5.6), Vector3(-w * 0.5, 0.95, 0)],
		["chars_b", Vector3(w * 0.5, 1.2, -5.6), Vector3(w * 0.5, 0.95, 0)],
		["faces", Vector3(-w + 1.55, 1.7, -2.2), Vector3(-w + 1.55, 1.55, 0)],
		["chars_back", Vector3(-w * 0.5, 1.5, 5.0), Vector3(-w * 0.5, 1.0, 0)],
		["animals", Vector3(2.0, 2.6, 12 - 9.5), Vector3(0, 0.6, 12)],
		["animals_side", Vector3(-13.0, 1.8, 12 - 4.0), Vector3(-3.0, 0.6, 12)]]
	for s: Array in shots:
		cam.position = s[1]
		cam.look_at(s[2])
		await get_tree().create_timer(0.25).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(out + s[0] + ".png"))
		print("SHOT ", s[0])
	# one framed shot per pair (screen left = Codex on +X, the camera looks along +Z)
	for i in CHAR_PAIRS.size():
		var x := (i - CHAR_PAIRS.size() / 2.0) * 1.7
		for v: Array in [["body", Vector3(x, 1.05, -3.3), Vector3(x, 0.95, 0)], ["face", Vector3(x, 1.68, -1.45), Vector3(x, 1.62, 0)]]:
			cam.position = v[1]
			cam.look_at(v[2])
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%spair_%s_%s.png" % [out, CHAR_PAIRS[i][0], v[0]]))
	for i in ANIMAL_PAIRS.size():
		var x := (i - ANIMAL_PAIRS.size() / 2.0) * 6.0
		var k: float = [1.0, 0.75, 0.6, 2.2, 2.2][i]  # framing per animal size
		cam.position = Vector3(x - 0.9 * k, 0.5 + 0.55 * k, 12 - 2.6 * k)
		cam.look_at(Vector3(x, 0.15 + 0.4 * k, 12))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%spair_%s.png" % [out, ANIMAL_PAIRS[i][0]]))
	print("SHOT pairs")
	get_tree().quit()


func _codex(path: String, pos: Vector3) -> Node3D:
	var n := (load(STAGE + path) as PackedScene).instantiate() as Node3D
	n.position = pos
	add_child(n)
	# staging GLBs bake ForgePalette vertex colours: same adapter rule as palette_adapter.gd
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m is BaseMaterial3D and mi.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_COLOR:
				var c := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				c.vertex_color_use_as_albedo = true
				mi.set_surface_override_material(i, c)
	var ap := n.find_children("*", "AnimationPlayer", true, false)
	if ap.size() > 0:
		var p := ap[0] as AnimationPlayer
		if p.has_animation("idle"):
			p.play("idle")
	return n


func _stat(tag: String, root: Node) -> void:
	var tris := 0
	var surf := 0
	var inst := 0
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null:
			continue
		inst += 1
		for i in mi.mesh.get_surface_count():
			surf += 1
			var a := mi.mesh.surface_get_arrays(i)
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			tris += (idx.size() if idx.size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	print("STAT %s tris %d surfaces %d meshes %d" % [tag, tris, surf, inst])


func _rig() -> void:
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
	(ground.mesh as PlaneMesh).size = Vector2(80, 60)
	ground.material_override = Visuals.material(Color("c9a878"))
	add_child(ground)
