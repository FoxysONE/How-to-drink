extends Node3D
## Character overhaul bench (tools/proto_bench.ps1): renders the three cowboy prototypes
## (assets/models/proto_cowboy_<a|b|c>.glb) next to the current game cowboy, in the game's own
## materials. PROTO_MODE = studio (views, expressions, poses) | world (saloon and street, day and night)
## | anim (frame sequence for the video). Output docs/characters_proto/godot/.

const VARIANTS := ["a", "b", "c", "d"]
const COLORS := {"skin": "C9A07A", "white": "ECE9E2", "eyes": "1E1B19", "mouth": "3B2220", "pants": "6B4A36",
	"boots": "5A3A28", "leather": "3E2B20", "brass": "C49A45", "iron": "3A3836", "hat": "7A4E34",
	"hair": "4A3426", "vest": "4A3326", "poncho": "A9493A", "poncho_band": "E2C9A0", "accent": "A9493A"}
const SHIRT := {"a": "7A8A99", "b": "E3CFA8", "c": "E3CFA8", "d": "E3CFA8"}
const HAIR := {"a": "4A3426", "b": "9A7448", "c": "4A3426", "d": "4A3426"}
const OUT := "res://docs/characters_proto/godot/"
const P := CharacterVisual.Pose

var cam: Camera3D


static func make_proto(key: String) -> CharacterVisual:
	var path := "res://assets/models/proto_cowboy_%s.glb" % key
	var parts: Array[String] = []
	var scene: Node = load(path).instantiate()
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		parts.append(mi.name)
	scene.free()
	var cols := {}
	for k: String in COLORS:
		cols[k] = Color(COLORS[k])
	cols.shirt = Color(SHIRT[key])
	cols.hair = Color(HAIR[key])
	var old := CharacterVisual.model_path
	CharacterVisual.model_path = path
	var v := CharacterVisual.new()
	v.apply_look({"arch": "proto_" + key, "morph": "", "scale": 1.0, "parts": parts, "colors": cols})
	CharacterVisual.model_path = old
	var skel: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	var face := FaceRig.new()
	face.name = "FaceRig"
	skel.add_child(face)
	return v


static func face(v: CharacterVisual) -> FaceRig:
	return v.find_children("FaceRig", "FaceRig", true, false)[0]


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	cam = Camera3D.new()
	cam.fov = 35
	match OS.get_environment("PROTO_MODE"):
		"world":
			await _world()
		"anim":
			_rig()
			await _anim()
		_:
			_rig()
			await _studio()
	get_tree().quit()


func _rig() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("cdb48f")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("d9cbb4")
	env.environment.ambient_light_energy = 0.6
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	sun.light_energy = 1.2
	sun.light_color = Color("fff1dc")
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(60, 30)
	ground.material_override = Visuals.material(Color("c9a878"))
	add_child(ground)
	add_child(cam)
	cam.make_current()


func _shot(name: String, pos: Vector3, look: Vector3, fov := 35.0) -> void:
	cam.fov = fov
	cam.position = pos
	cam.look_at(look)
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("SHOT ", name)


func _line_up() -> Array:
	# the current game cowboy first, then A, B, C; 1.4 m apart, all facing the camera (-Z)
	var cur := CharacterVisual.make("cowboy", 7)
	var out := [cur]
	for k: String in VARIANTS:
		out.append(make_proto(k))
	for i in out.size():
		(out[i] as Node3D).position = Vector3((i - (out.size() - 1) * 0.5) * 1.4, 0, 0)
		add_child(out[i])
	return out


func _studio() -> void:
	var row := _line_up()
	await get_tree().create_timer(0.4).timeout
	await _shot("lineup_front", Vector3(0, 1.15, -8.6), Vector3(0, 1.05, 0))
	await _shot("lineup_back", Vector3(0, 1.15, 8.6), Vector3(0, 1.05, 0))
	for i in row.size():
		var x: float = (row[i] as Node3D).position.x
		var tag: String = (["current"] + VARIANTS)[i]
		await _shot(tag + "_full", Vector3(x, 1.05, -4.2), Vector3(x, 1.0, 0), 32)
		await _shot(tag + "_threequarter", Vector3(x + 2.2, 1.5, -3.4), Vector3(x, 1.0, 0), 32)
		await _shot(tag + "_side", Vector3(x + 4.2, 1.05, 0), Vector3(x, 1.0, 0), 32)
		await _shot(tag + "_face", Vector3(x + 0.35, 1.86, -1.25), Vector3(x, 1.8, 0), 32)
	# expressions: face close-ups, one preset at a time
	for i in range(1, row.size()):
		var x: float = (row[i] as Node3D).position.x
		var fr := face(row[i])
		for e: String in FaceRig.PRESETS:
			fr.expression = e
			fr.step(1.0)
			await _shot("expr_%s_%s" % [VARIANTS[i - 1], e], Vector3(x + 0.18, 1.84, -1.1), Vector3(x, 1.8, 0), 32)
		fr.expression = "neutral"
	# poses: every animation that matters for gameplay, the whole row at once; sitters get a saloon chair
	var chairs := []
	for pose: int in [P.SIT, P.SIT_DRINK, P.WALK, P.RUN, P.TALK, P.DRINK, P.CHEER, P.ANGRY, P.LAUGH, P.WORK, P.DRUNK]:
		for c: Node in chairs:
			c.queue_free()
		chairs.clear()
		for v: CharacterVisual in row:
			v.pose = pose
			if pose in [P.SIT, P.SIT_DRINK]:
				var chair: Node3D = load("res://assets/models/forge3/chair_saloon.glb").instantiate()
				chair.position = v.position
				add_child(chair)
				chairs.append(chair)
		await get_tree().create_timer(0.5).timeout
		await _shot("pose_" + CharacterVisual.ANIM[pose], Vector3(1.2, 1.5, -7.8), Vector3(0.2, 0.95, 0))
	# head tracking: every head turns toward a target on the camera side
	var target := Node3D.new()
	add_child(target)
	target.position = Vector3(-3.5, 1.6, -3.0)
	for v: CharacterVisual in row:
		v.pose = P.STAND
		var hl: HeadLook = v.find_children("*", "HeadLook", true, false)[0]
		hl.target = target
		hl.active = true
	await get_tree().create_timer(1.5).timeout
	await _shot("headlook", Vector3(0, 1.3, -7.8), Vector3(0, 1.2, 0))


## The real game: saloon interior and street, day and night, near and mid distance, through the player camera.
func _world() -> void:
	Game.reset_new_game()
	var world: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	await get_tree().create_timer(1.0).timeout
	var row := []
	for k: String in VARIANTS:
		var v := make_proto(k)
		world.add_child(v)
		row.append(v)
	var views := [["saloon", Vector3(4.5, 0, -1.2), Vector3(0, 1, -9), 3.2], ["saloon_close", Vector3(4.5, 0, -1.2), Vector3(0, 1, -9), 1.7],
		["street", Vector3(-15, 0, 6), Vector3(8, 2, 12), 4.0], ["street_mid", Vector3(-15, 0, 6), Vector3(8, 2, 12), 9.0]]
	for hour: Array in [["day", 12.3], ["night", 21.8]]:
		Game.forced_hour = hour[1]
		world.day_night.update_now()
		for vw: Array in views:
			var eye: Vector3 = vw[1]
			var d: Vector3 = (vw[2] - eye) * Vector3(1, 0, 1)
			d = d.normalized()
			var side := Vector3(-d.z, 0, d.x)
			for i in row.size():
				var v: CharacterVisual = row[i]
				v.global_position = eye + d * float(vw[3]) + side * (i - 1.5) * (0.55 if vw[3] < 2.0 else 0.95)
				var to_cam := eye - v.global_position
				v.rotation.y = atan2(-to_cam.x, -to_cam.z)
			var p := world.player
			p.global_position = eye + Vector3(0, 0.05, 0)
			var look: Vector3 = (row[1].global_position + row[2].global_position) * 0.5 + Vector3(0, 1.45, 0)
			var dd := look - (eye + Vector3(0, 1.6, 0))
			p.rotation.y = atan2(-dd.x, -dd.z)
			p.camera.rotation.x = atan2(dd.y, Vector2(dd.x, dd.z).length())
			await get_tree().create_timer(0.8).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%sworld_%s_%s.png" % [OUT, hour[0], vw[0]]))
			print("SHOT world_%s_%s" % [hour[0], vw[0]])


func _anim() -> void:
	var v := make_proto("d")
	add_child(v)
	var dir := ProjectSettings.globalize_path("res://docs/characters_proto/godot/frames/")
	DirAccess.make_dir_recursive_absolute(dir)
	cam.position = Vector3(2.0, 1.4, -3.6)
	cam.look_at(Vector3(0, 1.0, 0))
	var chair: Node3D = load("res://assets/models/forge3/chair_saloon.glb").instantiate()
	var n := 0
	var fr := face(v)
	for item: Array in [[P.STAND, "neutral"], [P.WALK, "neutral"], [P.TALK, "confused"], [P.DRINK, "satisfied"],
			[P.DRUNK, "drunk"], [P.ANGRY, "annoyed"], [P.CHEER, "surprised"], [P.SIT, "tired"], [P.LAUGH, "side"]]:
		if item[0] == P.SIT:
			add_child(chair)
		v.pose = item[0]
		fr.expression = item[1]
		for f in 36: # 1.8 s at 20 fps
			await get_tree().create_timer(0.05).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(dir + "f%04d.png" % n)
			n += 1
	print("FRAMES ", n)
