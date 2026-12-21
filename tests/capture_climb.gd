extends RefCounted
## CAPTURE_ONLY=climb (tests/capture.gd) -> docs/look/climb/: the player really walks up the saloon stair and
## the hotel stair (move_forward held), first-person frames on the way and on the upper floor, plus a POS line
## per frame (feet height, on floor) to catch stuck / bouncing / clipping climbs.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/climb/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 17.0
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	var p := world.player
	p.set_held("")
	# saloon: stair foot (x 5.15, z -4.5) climbing towards -z, then along the back corridor
	cap._aim_player(Vector3(5.15, 0, -4.3), Vector3(5.15, 2.0, -9.0))
	await _walk("saloon", 4.5)
	cap._aim_player(p.global_position - Vector3(0, 0.05, 0), Vector3(-4.0, p.global_position.y + 1.4, -11.2))
	await _walk("saloon_corridor", 2.5)
	# hotel: stair foot at b.at(sx, 0.7 + run) facing the back wall (stair climbs towards v = 0.7)
	var b: Building = world.buildings.get("hotel")
	if b:
		var sx := -b.half_width() + 0.75
		var foot := b.to_global(b.at(sx, 4.3 + 0.6))
		var top := b.to_global(b.at(sx, 0.2, 3.3))
		cap._aim_player(foot, Vector3(top.x, top.y + 1.0, top.z))
		await _walk("hotel", 4.5)
		var room := b.to_global(b.at(b.half_width() - 1.5, b.depth() * 0.25, 3.3))
		cap._aim_player(p.global_position - Vector3(0, 0.05, 0), room + Vector3(0, 1.4, 0))
		await _walk("hotel_corridor", 2.0)
		var hw := b.half_width()
		var d := b.depth()
		var cu := -hw + 2.15
		print("HOTEL hw %.2f d %.2f interior %s" % [hw, d, b.interior])
		var shots := [["h_landing", Vector2(-hw + 0.75, 0.35), Vector2(cu, d)],
			["h_corridor", Vector2(cu, 1.0), Vector2(cu, d)],
			["h_corridor_back", Vector2(cu, d - 0.4), Vector2(cu, 0.0)],
			["h_room_a", Vector2(-hw + 3.4, d * 0.25), Vector2(hw, d * 0.25)],
			["h_room_b", Vector2(-hw + 3.4, d * 0.75), Vector2(hw, d * 0.75)],
			["h_win_side", Vector2(hw - 1.8, d * 0.25), Vector2(hw, d * 0.25)],
			["h_win_front", Vector2(-1.45, d - 1.8), Vector2(-1.45, d)],
			["h_room_a_back", Vector2(hw - 0.6, d * 0.25), Vector2(-hw, d * 0.25)]]
		for s: Array in shots:
			var at := b.to_global(b.at(s[1].x, s[1].y, 3.3))
			var to := b.to_global(b.at(s[2].x, s[2].y, 3.3 + 1.5))
			await cap._shot(s[0], at, to)
		await cap._shot("h_lobby_up", b.to_global(b.at(0.5, d - 0.8)), b.to_global(b.at(-hw + 0.75, 1.5, 3.5)))


func _walk(tag: String, sec: float) -> void:
	var p: Player = cap.world.player
	Input.action_press("move_forward")
	var t := 0.0
	var k := 0
	while t < sec:
		await cap._wait(0.5)
		t += 0.5
		print("POS %s t %.1f pos %s floor %s" % [tag, t, p.global_position, p.is_on_floor()])
		await RenderingServer.frame_post_draw
		cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + "%s_%02d.png" % [tag, k]))
		k += 1
	Input.action_release("move_forward")
	await cap._wait(0.3)
