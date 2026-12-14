extends RefCounted
## CAPTURE_ONLY=lot34 (tests/capture.gd) -> docs/look/lot34/: the oche view with Lefty talking and the HUD score,
## the bigger chalk slate, a dart's dotted wake, the card room (named regulars, challenge and rules slates),
## the Twenty-One table, a talk with Abe, two customers chatting at a table and heads turning at a crash.

var cap: Node


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + name + ".png"))
	print("SHOT ", name)


func _look(p: Player, at: Vector3) -> void:
	var to := at - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p._pitch = atan2(to.y, Vector2(to.x, to.z).length())
	p.camera.rotation.x = p._pitch


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/lot34/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	var p := world.player
	Game.forced_hour = 16.0
	world._spawn_timer = 99999.0
	SaloonLife.enabled = false
	await cap._wait(1.0)
	# ---- darts
	var d := world.level.get_node("Darts") as Darts
	d.start(p)
	await cap._wait(0.4)
	var target := d.face_point(Vector2(0.0, 0.103))
	var t := p.camera.global_position.distance_to(target) / Darts.SPEED_MAX
	_look(p, target + Vector3.UP * 0.5 * Dart.GRAVITY * t * t)
	d.throw_dart(1.0)
	await cap._wait(0.09)
	await _save("dart_flight")
	await cap._wait(0.6)
	_look(p, d.face_point(Vector2(0.15, 0.0)))
	d.throw_dart(0.2) # a weak one: into the wall, it drops
	await cap._wait(0.3)
	d.lefty_say("you_miss")
	_look(p, d.face_point(Vector2(0.3, -0.1)))
	await cap._wait(0.8)
	await _save("oche_lefty_hud")
	await cap._cam_shot("slate_close", d.to_global(Vector3(-0.4, 0.0, -1.3)), d.to_global(Vector3(-0.5, 0.0, 0.0)))
	await cap._cam_shot("lane_lefty_watch", d.to_global(Vector3(0.8, -0.3, -3.6)), d.to_global(Vector3(-0.6, -0.8, -2.0)))
	d.leave()
	# ---- card room
	var cel := world.get_node("SaloonCellar") as SaloonCellar
	Game.set_story_flag("cards_beat_jack")
	cel.refresh_slate()
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	await cap._shot("cards_room", Vector3(-1.6, SaloonCellar.FLOOR_Y, -7.8), Vector3(3.0, -1.9, -8.0))
	await cap._shot("cards_slates", Vector3(3.0, SaloonCellar.FLOOR_Y, -7.2), Vector3(5.6, -1.0, -5.6))
	await cap._shot("cards_challenge_slate", Vector3(2.0, SaloonCellar.FLOOR_Y, -5.6), Vector3(-0.1, -1.2, -5.4))
	await cap._cam_shot("cards_table_top", SaloonCellar.CARD_TABLE + Vector3(-1.4, 1.9, 0.6), SaloonCellar.CARD_TABLE + Vector3(0, 0.8, 0))
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = true
	p.global_position = SaloonCellar.CARD_TABLE + Vector3(-1.6, 0.05, 0.0)
	await cap._wait(0.5)
	var tv := cel.talk_regular("abe")
	await cap._wait(1.2)
	await _save("cards_talk_abe")
	tv.advance()
	await cap._wait(0.3)
	await _save("cards_talk_abe_choices")
	var ui := CardDuelUI.open(world.ui, "jack")
	ui.on_hit()
	await cap._wait(0.5)
	await _save("cards_duel")
	ui.on_stand()
	await cap._wait(0.3)
	await _save("cards_duel_result")
	world.ui.close_modal()
	# ---- saloon life
	p.global_position = Vector3(0.0, 0.05, -1.0)
	Game.open_saloon()
	var life := world.get_node("SaloonLife") as SaloonLife
	var a := world.spawn_customer("traveler")
	var b := world.spawn_customer("traveler")
	await cap._wait(0.3)
	var tb: SaloonTable = world.tables[0]
	for pair: Array in [[a, 0], [b, 1]]:
		var cu: Customer = pair[0]
		world.release_seat(cu)
		tb.seats[pair[1]].occupant = cu
		cu._moving = false
		cu.table = tb
		cu.seat = pair[1]
		cu.state = Customer.State.TO_SEAT
		cu._sit()
		cu.trouble_at = -1.0
	life.run("chat")
	await cap._wait(0.2)
	var mid := (a.global_position + b.global_position) / 2.0
	await cap._shot("life_chat", mid + Vector3(2.6, 0.0, 2.2), mid + Vector3(0, 1.0, 0))
	life.on_noise(mid + Vector3(1.5, 0.0, 1.0))
	await cap._wait(0.5)
	await cap._shot("life_crash_heads", mid + Vector3(2.6, 0.0, 2.2), mid + Vector3(0, 1.0, 0))
