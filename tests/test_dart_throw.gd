extends RefCounted
## Free darts (scripts/interaction/dart_throw.gd): the "darts" hotbar tool throws a dart along the crosshair;
## it lands in the mouth, the head or the body of a person (and stays there, following them), or in the world.
## HITS_TO_KO darts in the mouth in a row knock them out. A partner's hurtbox (RemotePlayer) takes darts too.
## Run from tests/test_runner.gd (test_dart_throw); TEST_ONLY=test_dart_throw runs it alone.

var r: Node


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func _throw_at(p: Player, aim: Vector3) -> Dart:
	DartThrow._ready_at = 0
	var to := aim - p.camera.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	p._pitch = atan2(to.y, Vector2(to.x, to.z).length())
	p.camera.rotation.x = p._pitch
	return DartThrow.use(p)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	check(Hotbar.order.has("darts") and Hotbar.tool_name("darts") != "HOTBAR_DARTS", "the darts have a hotbar slot")
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	var p := w.player
	p.drunk = 0.0
	p.global_position = Vector3(0.3, 0.0, -2.2)
	var c := w.spawn_customer("traveler")
	await r._frames(2)
	c.set_physics_process(false)
	c.global_position = Vector3(0.3, 0.0, -5.2)
	c.rotation.y = PI # facing +z, toward the owner (the model's front is -Z)
	c.state = Customer.State.WAITING_SEAT
	await r._frames(3)
	p.hotbar.select(Hotbar.order.find("darts") + 1)
	await r._frames(2)
	check(p.held == "darts" and p._held_visual != null, "the darts are in hand")
	# the mouth
	var mouth := DartThrow.mouth_point(c)
	check(mouth.y > 1.2 and mouth.y < 1.9, "the mouth is at face height (%.2f)" % mouth.y)
	var d := _throw_at(p, mouth)
	check(d != null and d.flying, "a dart flies")
	check(DartThrow.use(p) == null, "a cooldown between two throws")
	await r._until(func() -> bool: return not is_instance_valid(d) or not d.flying, 120)
	await r._frames(2)
	check(DartThrow.last_part == "mouth" and DartThrow.last_target == c, "aimed at the mouth, it lands in the mouth (%s)" % DartThrow.last_part)
	check(is_instance_valid(d) and c.is_ancestor_of(d), "the dart stays planted in them")
	if is_instance_valid(d):
		check(d.global_position.distance_to(DartThrow.mouth_point(c)) < 0.12, "planted at the mouth")
	check(Slap.hits(c) == 1, "a dart in the mouth counts like a slap")
	# the body
	var belly := c.global_position + Vector3.UP * 0.9
	var b := _throw_at(p, belly)
	await r._until(func() -> bool: return not is_instance_valid(b) or not b.flying, 120)
	check(DartThrow.last_part == "body" and Slap.hits(c) == 1, "aimed at the belly: the body, no slap count")
	# the mouth twice more: knocked out
	for i in DartThrow.HITS_TO_KO - 1:
		var m := _throw_at(p, DartThrow.mouth_point(c))
		await r._until(func() -> bool: return not is_instance_valid(m) or not m.flying, 120)
	check(Slap.is_out(c), "%d darts in the mouth in a row knock them out" % DartThrow.HITS_TO_KO)
	# the world
	var wall := _throw_at(p, p.camera.global_position + Vector3(3.0, 0.2, 0.0))
	await r._until(func() -> bool: return not is_instance_valid(wall) or not wall.flying, 180)
	check(DartThrow.last_part == "world", "a dart off to the side lands in the world")
	# a partner
	var rp := RemotePlayer.make(7, "Pete")
	w.add_child(rp)
	rp.global_position = Vector3(-1.5, 0.0, -5.0)
	rp.apply(rp.global_position, PI, "", false, false, false, 0.0)
	await r._frames(40) # turned toward the owner (the pose eases in)
	check(DartThrow.person_of(rp._hurtbox) == rp, "a partner's hurtbox is a target")
	var pd := _throw_at(p, DartThrow.mouth_point(rp))
	await r._until(func() -> bool: return not is_instance_valid(pd) or not pd.flying, 120)
	check(DartThrow.last_target == rp and DartThrow.last_part == "mouth", "a partner takes it in the mouth too (%s)" % DartThrow.last_part)
	# a partner's dart reaching me
	var eye := p.camera.global_position
	var from := eye + Vector3(-3.0, 0, -1.0) # from the side: the customer lying ahead is not in the way
	var md := DartThrow.remote_throw(w, from, DartThrow.launch_velocity(from, eye - Vector3(0, 0.1, 0)), "Pete", null)
	await r._until(func() -> bool: return not is_instance_valid(md) or not md.flying, 120)
	check(DartThrow.last_part == "me_face", "a partner's dart in my face (%s)" % DartThrow.last_part)
	check(tr("DART_IN_MOUTH") != "DART_IN_MOUTH" and tr("DART_HIT_ME_FACE").contains("%s"), "the dart lines are translated")
	w.queue_free()
	await r._frames(2)
	Game.reset_new_game()
