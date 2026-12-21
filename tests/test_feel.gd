extends RefCounted
## Lot 26 (game feel): setting a drink down, tool switching, contact sounds by material, reactive props.
## Run from tests/test_runner.gd (test_feel); TEST_ONLY=test_feel runs it alone.

var r: Node # the test runner (check, _frames, _until)


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(2)
	await _placing(w)
	await _tool_switch(w)
	await _materials(w)
	await _props(w)
	Engine.time_scale = 1.0
	Game.reset_new_game()
	w.queue_free()
	await r._frames(2)


func _aim(p: Player, pos: Vector3, look: Vector3) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	var eye := pos + Vector3(0, Player.EYE, 0)
	var d := look - eye
	p.rotation.y = atan2(-d.x, -d.z)
	p._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	p.camera.rotation.x = p._pitch
	p.camera.position.y = Player.EYE
	p.ray.force_raycast_update()


func _box(w: SaloonWorld, at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	w.add_child(b)
	b.global_position = at
	return b


func _placing(w: SaloonWorld) -> void:
	var p := w.player
	var table := _box(w, Vector3(0, 0.45, -4.1), Vector3(1.0, 0.9, 0.6))
	await r._frames(2)
	p.set_held("cactus_fizz")
	_aim(p, Vector3(0, 0.0, -2.9), Vector3(0, 0.9, -4.0))
	check(not Placing.spot(p).is_empty(), "a drink in hand over a table top finds a spot")
	p._refresh_prompt(true)
	check(p._last_prompt == tr("PROMPT_PUT_DOWN") % p.held_name(), "the prompt offers to put the drink down")
	var item := Placing.try_place(p)
	check(item != null and p.held == "" and p.hotbar.slots()[0].id == "", "E puts the drink down: the hand is empty")
	await r._frames(20)
	check(item != null and item.visual != null and item.visual.get_parent() == item, "the glass stands on the table")
	check(item != null and absf(item.global_position.y - 0.9) < 0.05, "...on its top")
	check(item != null and item.landed_sound == "wood", "a glass set on wood sounds like wood")
	_aim(p, Vector3(0, 0.0, -2.9), Vector3(0, 0.9, -4.0))
	p.set_held("sarsaparilla")
	_aim(p, Vector3(0, 0.0, -2.9), Vector3(0, 0.0, -3.6))
	check(Placing.spot(p).is_empty(), "never on the floor")
	p.set_held("")
	check(item != null and item.get_prompt(p) == tr("PROMPT_TAKE") % tr(Game.DRINKS.cactus_fizz.name), "empty hands: take it back")
	item.interact(p)
	check(p.held == "cactus_fizz", "taking it puts the drink back in hand")
	p.set_held("broom")
	check(Placing.spot(p).is_empty(), "a tool is not set down")
	p.set_held("")
	table.queue_free()
	await r._frames(2)


func _tool_switch(w: SaloonWorld) -> void:
	var p := w.player
	var hb := p.hotbar
	var broom := Hotbar.order.find("broom") + 1
	var tray := Hotbar.order.find("tray") + 1
	p.set_held("")
	check(hb.select(broom) and p.held == "broom", "the broom is in hand at once (no wait)")
	check(hb.last_sound == "select_broom", "the broom has its own select sound")
	var v := p._held_visual
	check(v != null and v.rotation.x < -0.2, "the new tool comes up tilted (switch animation)")
	check(hb.select(tray) and p.held == "tray" and hb.last_sound == "select_tray", "a second switch mid-animation is not blocked; the tray has its sound")
	await r._frames(30)
	check(p._held_visual != null and absf(p._held_visual.rotation.x) < 0.05, "the switch settles in about 0.2 s")
	hb.select(0)
	check(hb.last_sound == "select_hand", "the hand slot has its own sound")
	var names := {}
	for id: String in ["", "tray", "broom", "lasso"]:
		names[Hotbar.select_sound(id)] = true
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % Hotbar.select_sound(id)), "select sound exists: " + Hotbar.select_sound(id))
	check(names.size() == 4, "four tools, four different select sounds")


func _materials(w: SaloonWorld) -> void:
	for surface: String in Contact.SOUNDS:
		for s: String in Contact.SOUNDS[surface]:
			check(ResourceLoader.exists("res://assets/audio/%s.wav" % s), "contact sound exists: " + s)
	check(Contact.pick("glass").begins_with("tap_glass") and Contact.pick("metal").begins_with("tap_metal"), "a sound per material")
	var metal := _box(w, Vector3(0, 5, 40), Vector3.ONE)
	metal.set_meta("surface", "metal")
	check(Contact.surface_of(metal, metal.global_position) == "metal", "a tagged body answers with its material")
	check(Contact.surface_of(w, Vector3(0, 0.0, -3.0)) == "wood", "the saloon floor is wood")
	check(Contact.surface_of(w, Town.at(Vector3(2, 0, 9))) == "dirt", "the street is dirt")
	check(Contact.item_kind("dirty_mugs") == "wood" and Contact.item_kind("cactus_fizz") == "glass", "items know what they are made of")
	metal.queue_free()
	# a wooden item bounces before it breaks; a glass breaks at once (contacts fed directly: no physics timing)
	var floor_body := _box(w, Vector3(0, -40, 0), Vector3(2, 0.2, 2))
	var mug: Node3D = load("res://assets/models/mug.glb").instantiate()
	w.add_child(mug)
	mug.global_position = Vector3(0, -38, 0)
	var t := ThrownItem.launch(mug, w, Vector3.ZERO, true, "wood")
	t.freeze = true
	t._prev_v = Vector3(0, -8, 0)
	t._on_hit(floor_body)
	check(t.hard_hits == 1 and not t._broken and not t.is_queued_for_deletion(), "a wooden item survives its first hard hit (bounces)")
	check(t.physics_material_override.bounce > 0.3, "...and it is bouncy")
	check(t.last_surface != "", "...with a contact sound")
	for i in ThrownItem.WOOD_LIVES - 1:
		t._prev_v = Vector3(0, -8, 0)
		t._on_hit(floor_body)
	check(t._broken, "it splinters after WOOD_LIVES hard hits")
	var g: Node3D = load("res://assets/models/glass_shot.glb").instantiate()
	w.add_child(g)
	g.global_position = Vector3(0.5, -38, 0)
	var tg := ThrownItem.launch(g, w, Vector3.ZERO, true, "glass")
	tg.freeze = true
	tg._prev_v = Vector3(0, -8, 0)
	tg._on_hit(floor_body)
	check(tg._broken, "a glass breaks on the first hard hit")
	var f: Node3D = load("res://assets/models/hip_flask.glb").instantiate()
	w.add_child(f)
	var tf := ThrownItem.launch(f, w, Vector3.ZERO, true, "metal")
	tf.freeze = true
	tf._prev_v = Vector3(0, -8, 0)
	tf._on_hit(floor_body)
	check(not tf._broken and not tf.breakable, "a metal flask never breaks")
	tf.queue_free()
	floor_body.queue_free()
	await r._frames(2)


func _props(w: SaloonWorld) -> void:
	var all := w.find_children("PropReact", "Node", true, false).filter(func(n: Node) -> bool: return n is PropReact)
	var kinds := {}
	for pr: PropReact in all:
		kinds[pr.kind] = int(kinds.get(pr.kind, 0)) + 1
	print("  props: ", all.size(), " ", kinds)
	check(all.size() >= 20, "Dusty Spur props became reactive (%d)" % all.size())
	for k: String in ["push", "tip", "lamp", "piano", "bell"]:
		check(kinds.has(k), "some props react as " + k)
	# a lamp switches off and on
	var lamp: PropReact = null
	for pr: PropReact in all:
		if pr.kind == "lamp" and pr.model != "street_lamp":
			lamp = pr
			break
	if lamp:
		lamp.toggle()
		check(not lamp.on and lamp.lights.all(func(l: Light3D) -> bool: return not l.visible), "a lamp goes out")
		lamp.toggle()
		check(lamp.on and lamp.lights.all(func(l: Light3D) -> bool: return l.visible), "...and lights again")
	# the church bell rope rings
	var rope: PropReact = null
	for pr: PropReact in all:
		if pr.model == "church_rope":
			rope = pr
	check(rope != null, "the church has a bell rope")
	if rope:
		rope.interact(w.player)
		check(rope.rings == 1 and rope.is_physics_processing(), "the rope rings the bell and swings")
	# the piano plays the tune note by note
	var piano: PropReact = null
	for pr: PropReact in all:
		if pr.kind == "piano":
			piano = pr
	if piano:
		piano.play_note()
		piano.play_note()
		check(piano.note == 2, "the piano plays the next note each press")
	# two barrels in the street: one shoved slides, bumps the other (chain), both stop
	var yard := Node3D.new()
	w.add_child(yard)
	var at := Town.at(Vector3(2, 0, 9))
	var bodies: Array[StaticBody3D] = []
	for i in 2:
		var b := StaticBody3D.new()
		yard.add_child(b)
		b.global_position = at + Vector3(i * 1.0, 0, 0)
		var m: Node3D = load("res://assets/models/barrel.glb").instantiate()
		b.add_child(m)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.65, 0.95, 0.65)
		cs.shape = bs
		cs.position.y = 0.475
		b.add_child(cs)
		bodies.append(b)
	var chair := StaticBody3D.new()
	yard.add_child(chair)
	chair.global_position = at + Vector3(0, 0, 2.0)
	chair.add_child(load("res://assets/models/chair.glb").instantiate())
	await r._frames(1)
	check(PropReact.apply(yard) == 3, "the component goes on by model name")
	await r._frames(2)
	var a: PropReact = bodies[0].get_meta("react")
	var b2: PropReact = bodies[1].get_meta("react")
	var start0 := bodies[0].global_position
	var start1 := bodies[1].global_position
	a.hit(Vector3(PropReact.PUSH_SPEED, 0, 0))
	check(a.is_physics_processing(), "a shoved barrel wakes up")
	await r._until(func() -> bool: return not a.is_physics_processing() and not b2.is_physics_processing(), 300)
	check(bodies[0].global_position.distance_to(start0) > 0.1, "the shoved barrel moved")
	check(bodies[1].global_position.x > start1.x + 0.05, "it knocked the next barrel on (chain reaction)")
	check(a.velocity == Vector3.ZERO and not a.is_physics_processing(), "then it stops and sleeps")
	var c: PropReact = chair.get_meta("react")
	c.knock_over(Vector3(1, 0, 0))
	await r._frames(40)
	check(c.tipped and chair.global_basis.y.dot(Vector3.UP) < 0.3, "a chair is knocked over")
	c.stand_up()
	await r._frames(30)
	check(not c.tipped and chair.global_basis.y.dot(Vector3.UP) > 0.95, "...and set back up")
	yard.queue_free()
	await r._frames(2)
