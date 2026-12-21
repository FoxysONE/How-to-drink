extends RefCounted
## LOT 8: the buildings from the owner's concept sheets are walked in and out by the real player body (porch
## steps, doorway), lit inside, and the card table carries no chips (no betting); the eight endings each have
## their final illustration and the full-screen ending screen (EndingScreen, mockup 15_ending) shows it.
## Run from tests/test_runner.gd (test_lot8); TEST_ONLY=test_lot8 runs it alone.

var r: Node # the test runner (check, _frames)


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	_card_table()
	for id: String in Story.ENDINGS:
		check(ResourceLoader.exists(EndingScreen.picture(id)), "ending %s has its illustration (%s)" % [id, EndingScreen.picture(id)])
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	w.sim.set_doors_locked(false)
	await r._frames(3)
	for kind: String in ["bank", "barber", "hotel", "gunsmith"]:
		var b: Building = w.buildings[kind]
		check(b.lights.size() >= 2, "%s: lamps inside (%d lights)" % [kind, b.lights.size()])
		var inside := await _walk(w.player, b.entrance(false), b.entrance(true))
		check(inside, "%s: the player walks up the porch and in through the door" % kind)
		if inside:
			check(await _walk(w.player, b.entrance(true), b.entrance(false)), "%s: and back out to the street" % kind)
	await _ending_screen(w)
	w.queue_free()
	Game.reset_new_game()
	await r._frames(2)


## The real player body (its capsule, step-up and gravity) driven in a straight line; true when it gets there.
func _walk(p: Player, from: Vector3, to: Vector3) -> bool:
	p.global_position = from + Vector3(0, 0.1, 0)
	p.velocity = Vector3.ZERO
	p.set_physics_process(false) # headless: no captured mouse, so the body is driven here
	var ok := false
	for i in 420:
		var d := Vector3(to.x - p.global_position.x, 0, to.z - p.global_position.z)
		if d.length() < 0.35:
			ok = true
			break
		var v := d.normalized() * Player.WALK
		p.velocity = Vector3(v.x, p.velocity.y - p.gravity / 60.0 if not p.is_on_floor() else 0.0, v.z)
		p._step_up(1.0 / 60.0)
		p.move_and_slide()
		await r.get_tree().physics_frame
	p.set_physics_process(true)
	return ok and absf(p.global_position.y - to.y) < 0.6


func _card_table() -> void:
	var t: Node3D = load("res://assets/models/cellar_card_table.glb").instantiate()
	var chips := 0
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and m.resource_name == "cl_chip_b":
				chips += 1
	check(chips == 0, "the card-room table carries no poker chips (no betting)")
	t.free()


func _ending_screen(w: SaloonWorld) -> void:
	Game.story.ending = "holds"
	w.ui.open_ending("holds")
	await r._frames(2)
	var screen := w.ui.find_child("EndingScreen", true, false) as Control
	check(screen != null and w.ui.is_modal_open(), "the ending opens full screen (EndingScreen)")
	if screen:
		var pics := screen.find_children("*", "TextureRect", true, false).filter(func(t: TextureRect) -> bool:
			return t.texture and t.texture.resource_path == EndingScreen.picture("holds"))
		check(pics.size() >= 2, "the ending's illustration is shown, and again in its slot among the eight (%d)" % pics.size())
		var slots := screen.find_children("*", "PanelContainer", true, false).filter(func(c: Control) -> bool:
			return c.custom_minimum_size == Vector2(84, 84))
		check(slots.size() == Story.ENDINGS.size(), "eight ending slots (%d)" % slots.size())
	w.ui.close_modal()
	await r._frames(1)
	check(not w.ui.is_modal_open() and Game.cutscenes == 0, "closing the ending screen goes back to free play")
