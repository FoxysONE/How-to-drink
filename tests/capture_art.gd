extends RefCounted
## CAPTURE_ONLY=art (tests/capture.gd): owner playtest 1 art pass -> docs/look/art/.
## Bunting close-ups, saloon facade and hall angles, the arch behind the church, the stoves, the
## tumbleweed and the desert snakes. `cap` is the capture node (its _shot/_cam_shot helpers).

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/art/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 11.5
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	world.sim.set_doors_locked(false)
	await cap._wait(1.0)
	var only := OS.get_environment("CAPTURE_ART")
	if (only == "" or "bunting" in only.split(",")):
		await cap._cam_shot("bunting_left", Vector3(-3.6, 3.0, -6.0), Vector3(-5.9, 3.4, -6.0))
		await cap._cam_shot("bunting_left_close", Vector3(-4.7, 3.5, -4.0), Vector3(-5.9, 3.6, -4.5))
		await cap._cam_shot("bunting_right", Vector3(3.4, 3.0, -4.4), Vector3(5.9, 3.4, -4.4))
		await cap._cam_shot("bunting_front", Vector3(3.0, 2.8, -3.0), Vector3(4.0, 3.4, -0.1))
		await cap._cam_shot("bunting_back", Vector3(-2.6, 3.0, -12.0), Vector3(-3.4, 3.4, -15.9))
		await cap._cam_shot("bunting_porch", Vector3(-4.0, 2.2, 6.0), Vector3(-4.0, 3.6, 2.6))
	if (only == "" or "saloon" in only.split(",")):
		await cap._cam_shot("facade_front", Vector3(0, 4.5, 17), Vector3(0, 5.0, 0))
		await cap._cam_shot("facade_34_left", Vector3(-14, 5.0, 12), Vector3(0, 4.5, -3))
		await cap._cam_shot("facade_34_right", Vector3(14, 5.0, 12), Vector3(0, 4.5, -3))
		await cap._cam_shot("side_left", Vector3(-17, 4.5, -8), Vector3(0, 4.5, -8))
		await cap._cam_shot("side_right", Vector3(17, 4.5, -8), Vector3(0, 4.5, -8))
		await cap._cam_shot("back", Vector3(4, 5.5, -30), Vector3(0, 4.5, -16))
		await cap._cam_shot("roof", Vector3(10, 16, 8), Vector3(0, 6, -8))
		await cap._cam_shot("balcony", Vector3(3.5, 6.0, 6.5), Vector3(0, 4.8, 0.5))
		await cap._shot("hall_door", Vector3(0.0, 0, -0.8), Vector3(0.5, 1.6, -10.0))
		await cap._shot("hall_back", Vector3(-1.0, 0, -14.6), Vector3(1.0, 1.6, -2.0))
		await cap._shot("hall_left_wall", Vector3(2.0, 0, -8.0), Vector3(-6.0, 2.0, -8.0))
		await cap._shot("hall_right_wall", Vector3(-2.0, 0, -6.0), Vector3(6.0, 2.0, -6.0))
		await cap._shot("hall_front_wall", Vector3(0.0, 0, -7.0), Vector3(0.0, 2.0, 0.0))
		await cap._shot("up_gallery", Vector3(-5.2, 4.25, -3.6), Vector3(-5.9, 5.8, -7.0))
		await cap._shot("up_landing", Vector3(-1.0, 4.25, -2.6), Vector3(-4.3, 5.6, -0.1))
		await cap._shot("up_room1", Vector3(0.3, 4.25, -12.4), Vector3(-0.5, 5.6, -15.9))
		await cap._shot("up_room3", Vector3(2.4, 4.25, -2.2), Vector3(5.9, 5.6, -2.5))
	if (only == "" or "arch" in only.split(",")):
		await cap._cam_shot("arch_street", Vector3(40, 3.0, 12), Vector3(138, 12, 26))
		await cap._cam_shot("arch_near", Vector3(95, 6.0, 52), Vector3(138, 11, 26))
		await cap._cam_shot("arch_side", Vector3(120, 8.0, -20), Vector3(138, 11, 26))
	if (only == "" or "props" in only.split(",")):
		var studio := Town.at(Vector3(0, 0, -22))
		var stand := Node3D.new()
		world.add_child(stand)
		stand.position = studio
		for m: Array in [["stove", Vector3(-1.2, 0, 0)], ["barber_stove", Vector3(0.4, 0, 0)], ["tumbleweed", Vector3(1.9, 0.38, 0)]]:
			var n: Node3D = load("res://assets/models/%s.glb" % m[0]).instantiate()
			n.position = m[1]
			n.rotation.y = PI # fire doors towards the camera
			stand.add_child(n)
			Visuals.texture(n)
		await cap._cam_shot("stoves", studio + Vector3(0.2, 1.6, 4.2), studio + Vector3(0.0, 1.2, 0))
		await cap._cam_shot("stove_close", studio + Vector3(-1.0, 1.0, 1.6), studio + Vector3(-1.2, 0.6, 0))
		await cap._cam_shot("tumbleweed", studio + Vector3(2.4, 0.9, 1.4), studio + Vector3(1.9, 0.38, 0))
		stand.queue_free()
		var sheriff: Building = world.buildings["sheriff"]
		var hw := sheriff.half_width()
		var dp := sheriff.depth()
		await cap._shot("stove_sheriff", sheriff.to_global(sheriff.at(-hw + 2.4, dp - 3.2)), sheriff.to_global(sheriff.at(-hw + 0.6, dp - 0.9, 1.4)))
	if (only == "" or "snakes" in only.split(",")) and world.has_node("Snakes"):
		var i := 0
		for s: Snake in world.get_node("Snakes").get_children():
			if i >= 4:
				break
			var p := s.head_position()
			Engine.time_scale = 1.0
			await cap._cam_shot("snake_%s" % s.variant, p + Vector3(1.0, 0.8, 1.0), p + Vector3(0, 0.05, 0))
			# the player walks up: it coils and rattles
			cap._aim_player(p + Vector3(2.4, 0, 0.6), p)
			await cap._wait(1.2)
			await cap._cam_shot("snake_%s_coiled" % s.variant, p + Vector3(0.9, 0.7, -0.9), p + Vector3(0, 0.1, 0))
			cap._aim_player(p + Vector3(30, 0, 30), p)
			i += 1
