extends RefCounted
## Owner playtest 1, throwing pass: real darts from the oche (B13, scripts/world/darts.gd, scripts/interaction/dart.gd)
## and the lasso (D2, scripts/interaction/lasso.gd). Run from tests/test_runner.gd (test_throwing);
## TEST_ONLY=test_throwing runs it alone.

var r: Node # the test runner (check, _frames, _until)


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	_scoring()
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	await _darts(w)
	await _lasso(w)
	Engine.time_scale = 1.0
	Game.reset_new_game()
	Lasso.sync_hotbar()
	w.queue_free()
	await r._frames(2)


func _scoring() -> void:
	check(Darts.score(Vector2.ZERO) == [50, "BULL"], "the bull scores 50")
	check(Darts.score(Vector2(0.01, 0.0)) == [25, "25"], "the outer bull scores 25")
	check(Darts.score(Vector2(0.0, 0.103)) == [60, "T20"], "treble 20 at the top scores 60")
	check(Darts.score(Vector2(0.0, 0.166)) == [40, "D20"], "double 20 scores 40")
	check(Darts.score(Vector2(0.0, 0.13)) == [20, "20"], "single 20")
	check(Darts.score(Vector2(0.13, 0.0))[0] == 6 and Darts.score(Vector2(-0.13, 0.0))[0] == 11 and Darts.score(Vector2(0.0, -0.13))[0] == 3,
		"the segments go round the board: 6 on the right, 11 on the left, 3 at the bottom")
	var a19 := TAU * 11.0 / 20.0
	check(Darts.score(Vector2(sin(a19), cos(a19)) * 0.103) == [57, "T19"], "treble 19")
	check(Darts.score(Vector2(0.0, 0.3))[0] == 0 and Darts.score(Vector2(0.2, 0.0))[0] == 0, "outside the double ring is a miss")
	check(Darts.total([[60, "T20"], [25, "25"], [0, "-"]]) == 85, "a turn adds up")


func _darts(w: SaloonWorld) -> void:
	var d := w.level.get_node_or_null("Darts") as Darts
	check(d != null, "the saloon has a dart lane")
	if d == null:
		return
	var probe := Vector2(0.05, -0.12)
	check(d.board_point(d.face_point(probe)).distance_to(probe) < 0.002, "board coordinates round-trip through the wall")
	check(d.face_point(Vector2.ZERO).distance_to(Vector3(5.84 - Darts.FACE, Darts.BULL_HEIGHT, -12.3)) < 0.01, "the bull hangs on the right wall at 1.73 m")
	var p := w.player
	check(d.get_children().any(func(n: Node) -> bool: return n is Interactable and (n as Interactable).get_prompt(p) == tr("PROMPT_DARTS")), "the oche offers a game")
	d.start(p)
	await r._frames(2)
	check(d.active and p.activity == d and p.global_position.distance_to(d.stand_point()) < 0.3, "E on the oche puts the owner on the line")
	var lane := d.face_point(Vector2.ZERO) - p.global_position
	check(absf(Vector2(lane.x, lane.z).length() - (Darts.OCHE + 0.32)) < 0.1, "the line is 2.37 m from the board (%.2f m to the eye)" % Vector2(lane.x, lane.z).length())
	# the feet are held, the view still turns
	var before := p.global_position
	Input.action_press("move_forward")
	await r._frames(10)
	Input.action_release("move_forward")
	check(Vector2(p.global_position.x - before.x, p.global_position.z - before.z).length() < 0.05, "no walking off while on the line")
	# a full-power dart aimed over the bull (it drops on its way) reaches the board
	p.drunk = 0.0
	_aim(d, p, Vector2.ZERO, Darts.SPEED_MAX)
	var dart := d.throw_dart(1.0)
	check(dart != null and d._flying == 1, "the dart leaves the hand")
	check(await r._until(func() -> bool: return d.you.size() == 1, 120), "the dart lands")
	var first: Array = d.you[0] if d.you.size() > 0 else [0, "-"]
	var off := d.board_point(dart.global_position).length() if dart and is_instance_valid(dart) else 1.0
	check(dart != null and is_instance_valid(dart) and dart.stuck_in == d._board_body and int(first[0]) > 0 and off < 0.06,
		"a throw from the oche sticks in the board near the bull (%s, %.0f mm off)" % [first[1], off * 1000.0])
	if dart and is_instance_valid(dart):
		check(dart.global_position.x > 5.84 - Darts.FACE - 0.01 and absf(dart.global_basis.z.y) < 0.5, "it sits in the face, point first")
	# a weak dart aimed straight at the bull falls short of it (gravity): it scores low or not at all
	_aim(d, p, Vector2.ZERO, -1.0)
	d.throw_dart(0.0)
	await r._until(func() -> bool: return d.you.size() == 2, 120)
	var weak := d._darts[-1] if not d._darts.is_empty() else null
	check(weak != null and weak.global_position.y < Darts.BULL_HEIGHT - 0.2, "a weak dart drops well below the aim (%.2f m)" % (weak.global_position.y if weak else 0.0))
	# drunk: the aim wanders more
	var sober := await _drift(d, p, 0.0)
	var drunk := await _drift(d, p, 3.0)
	check(drunk > sober * 4.0, "the aim sways more drunk (%.4f vs %.4f rad)" % [drunk, sober])
	p.drunk = 0.0
	_aim(d, p, Vector2(0.0, 0.103), Darts.SPEED_MAX)
	d.throw_dart(1.0)
	await r._until(func() -> bool: return d.you.size() == 3, 120)
	check(d.turn == "rival", "after three darts Lefty steps up")
	var best := int(Game.minigame_best.get("darts", 0))
	var xp := Game.xp
	Engine.time_scale = 4.0
	check(await r._until(func() -> bool: return d.turn == "done", 600), "Lefty throws his three darts")
	Engine.time_scale = 1.0
	check(d.rival.size() == 3 and d._darts.size() >= 2, "his darts fly and stick too (%s)" % str(d.rival))
	check(Game.xp > xp and int(Game.minigame_best.get("darts", 0)) >= maxi(best, Darts.total(d.you)), "the leg pays out like the old minigame (XP, best score)")
	d.new_leg()
	check(d.turn == "you" and d.you.is_empty() and d._darts.is_empty(), "another leg: the darts come out of the board")
	d.leave()
	await r._frames(2)
	check(not d.active and p.activity == null and p._base_fov == 75.0, "E steps off the line: walking and the normal view come back")


## Points the view so that a dart at `speed` (or along the straight line when speed < 0) meets `at` on the face.
func _aim(d: Darts, p: Player, at: Vector2, speed: float) -> void:
	var target := d.face_point(at)
	var eye := p.camera.global_position
	var to := target - eye
	if speed > 0.0:
		var t := to.length() / speed
		to += Vector3.UP * 0.5 * Dart.GRAVITY * t * t
	p.rotation.y = atan2(-to.x, -to.z)
	p._pitch = atan2(to.y, Vector2(to.x, to.z).length())
	p.camera.rotation.x = p._pitch


## How far the view wanders over a second at drunkenness `level` (radians).
func _drift(d: Darts, p: Player, level: float) -> float:
	p.drunk = level
	var y0 := p.rotation.y
	var x0 := p._pitch
	var most := 0.0
	for i in 60:
		await r.get_tree().process_frame
		most = maxf(most, Vector2(p.rotation.y - y0, p._pitch - x0).length())
	return most


func _lasso(w: SaloonWorld) -> void:
	var p := w.player
	Game.money = 100
	p.set_held("")
	var cash := Game.money
	check(Lasso.use_hook(p) and Game.has_gear("lasso") and Game.money == cash - Lasso.PRICE and p.held == "lasso", "the lasso is bought at the stable and put in hand")
	check(Hotbar.order.has("lasso"), "the lasso has its hotbar slot")
	Game.save_game("test")
	Game.gear = {}
	check(Game.load_game("test") and Game.has_gear("lasso"), "the lasso survives save/load")
	cash = Game.money
	check(Lasso.use_hook(p) == false or Game.money == cash, "bought once only")
	var l := p._held_visual as Lasso
	check(l != null, "the hand holds a Lasso")
	if l == null:
		return
	# the horse, out in the street and still hitched in the books
	var h := w.horse
	h.park("saloon")
	h.global_position = Vector3(0.0, 0.0, 7.0)
	h.rotation.y = 0.0
	p.global_position = Vector3(0.0, 0.05, 12.8)
	p.rotation.y = 0.0
	p._pitch = 0.0
	p.camera.rotation.x = 0.0
	p.velocity = Vector3.ZERO
	await r._frames(6)
	var hits: Array[Node3D] = []
	l.caught.connect(func(t: Node3D) -> void: hits.append(t))
	# rope segments follow: spin, check the chain stays pinned to the hand and the loop
	l.begin_spin()
	await r._frames(20)
	check(l.state == Lasso.State.SPIN and l.power > 0.2, "holding the button spins the loop (power %.2f)" % l.power)
	check(l.pts.size() == Lasso.LINE_PTS and l.pts[0].distance_to(l.hand()) < 0.01 and l.pts[-1].distance_to(l.honda()) < 0.01, "the rope runs from the hand to the loop")
	var pw := _power_for(l, Lasso.catch_point(h))
	check(pw >= 0.0, "a horse 6 m off is within the lasso's reach (power %.2f)" % pw)
	l.release(pw)
	var stretch := 0.0
	for i in 90:
		await r._frames(1)
		stretch = maxf(stretch, l.rope_stretch())
		if l.state != Lasso.State.FLY:
			break
	check(stretch < 1.5 and l.pts[0].distance_to(l.hand()) < 0.01, "the rope segments follow the flying loop (worst stretch %.2f)" % stretch)
	check(l.state == Lasso.State.CAUGHT and l.target == h and hits.has(h), "the loop comes down over the horse's neck and closes (state %d)" % l.state)
	check(String(Game.horse.get("at", "x")) == "", "a roped horse is off the rail")
	var d0 := Vector2(h.global_position.x - p.global_position.x, h.global_position.z - p.global_position.z).length()
	p.global_position += Vector3(0, 0, 4.0) # walk off: the horse is led behind
	await r._frames(90)
	var d1 := Vector2(h.global_position.x - p.global_position.x, h.global_position.z - p.global_position.z).length()
	check(d1 < d0 + 4.0 - 1.0 and d1 >= Lasso.LEAD - 0.2, "the horse follows on the rope (%.1f m -> %.1f m)" % [d0 + 4.0, d1])
	l.retract()
	check(await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 240), "right click reels the rope in")
	check(l.target == null and Game.horse.has("x") and absf(float(Game.horse.x) - h.global_position.x) < 0.05, "the horse stays where it was let go (saved)")
	# out of reach: a cow 30 m off is not caught, whatever the power
	var cow := Animal.make("cow", Vector3(15.0, 0.0, 8.0), Rect2(14, 7, 2, 2), 5)
	w.add_child(cow)
	p.global_position = Vector3(-15.0, 0.05, 8.0)
	p.rotation.y = -PI / 2.0 # looking east along the street
	p.velocity = Vector3.ZERO
	await r._frames(4)
	check(_power_for(l, Lasso.catch_point(cow)) < 0.0, "a cow 30 m off is out of reach")
	hits.clear()
	l.begin_spin()
	await r._frames(5)
	l.release(1.0)
	await r._until(func() -> bool: return l.state != Lasso.State.FLY, 300)
	check(not hits.has(cow) and l.state != Lasso.State.CAUGHT, "a full throw at it falls short: a miss (state %d)" % l.state)
	l.retract()
	await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 300)
	# in reach, the same cow is roped: it stops (Animal.lasso) and is led
	var roped := []
	cow.lassoed.connect(func() -> void: roped.append(true))
	p.global_position = Vector3(15.0 - 6.5, 0.05, 8.0)
	cow.global_position = Vector3(15.0, 0.0, 8.0)
	cow.rotation.y = PI / 2.0 # head toward the owner: the neck at x 14.45
	p.global_position.z = 7.72 # the loop leaves 0.28 m right of the eye
	cow._walking = false
	cow._idle = 999.0 # it stands still for the throw
	await r._frames(4)
	l.begin_spin()
	await r._frames(5)
	var cpw := _power_for(l, Lasso.catch_point(cow))
	l.release(maxf(cpw, 0.0))
	await r._until(func() -> bool: return l.state != Lasso.State.FLY, 300)
	check(cpw >= 0.0 and l.target == cow and not roped.is_empty() and not cow._walking, "a cow in reach is roped and stops (power %.2f, state %d, loop %s, cow %s)" % [cpw, l.state, l.loop_pos, Lasso.catch_point(cow)])
	l.retract()
	await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 300)
	cow.queue_free()
	p.set_held("")


## The smallest power whose flight (as Lasso._fly steps it) comes down over `c`, or -1.
func _power_for(l: Lasso, c: Vector3) -> float:
	var p := l.player
	var cam := p.camera
	var dir := (-cam.global_basis.z).rotated(cam.global_basis.x.normalized(), Lasso.LOFT).normalized()
	var from := cam.global_transform * Vector3(0.28, 0.32, -0.85)
	for i in 101:
		var pw := i / 100.0
		var pos := from
		var vel := dir * lerpf(Lasso.SPEED_MIN, Lasso.SPEED_MAX, pw)
		for s in 240:
			vel.y -= Lasso.GRAVITY / 60.0
			pos += vel / 60.0
			if pos.distance_to(l.hand()) > Lasso.MAX_LEN:
				break
			if vel.y < 0.5 and Vector2(pos.x - c.x, pos.z - c.z).length() <= Lasso.LOOP_R + 0.02 and pos.y <= c.y + 0.4 and pos.y >= c.y - 0.6:
				return pw
			if pos.y < 0.0:
				break
	return -1.0
