extends RefCounted
## Owner playtest 1, art pass: desert snakes (D3), the stove flue (C6), the tumbleweed roll (C6), the
## wall bands that used to grow over the windows (B2/B4). Run from tests/test_runner.gd (test_art);
## TEST_ONLY=test_art runs it alone.

var r: Node # the test runner (check, _frames)


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	_snakes()
	_tumbleweed()
	_wall_bands()
	await _stove_flue()


func _snakes() -> void:
	var kinds := {}
	for h: Array in Snake.HOMES:
		kinds[h[1]] = true
		check(not Snake.blocked(Town.at(h[0])), "snake home %s is open ground" % [h[0]])
	check(kinds.size() >= 4, "snakes come in several colours (%s)" % [kinds.keys()])
	for v: String in Snake.VARIANTS:
		check(ResourceLoader.exists("res://assets/models/snake_%s.glb" % v), "snake model %s exists" % v)
	var root := Node3D.new()
	r.add_child(root)
	var dummy := Node3D.new() # stands in for the player
	root.add_child(dummy)
	var snakes: Array[Snake] = []
	for i in Snake.HOMES.size():
		var s := Snake.make(Snake.HOMES[i][1], Town.at(Snake.HOMES[i][0]), 4100 + i)
		root.add_child(s)
		s.set_process(false)
		snakes.append(s)
	check(snakes[0]._segs.size() == Snake.SEGMENTS and snakes[0]._head != null, "snake chain has its head and %d segments" % Snake.SEGMENTS)
	check(snakes[0]._rattle != null and snakes[2]._rattle == null, "only the rattlers carry a rattle")
	# five simulated minutes of wandering: never inside a lot nor out of the play area, and it does move
	var bad := []
	var moved := 0.0
	for s: Snake in snakes:
		var start := s.head_position()
		var far := 0.0
		for k in 3000:
			s.step(0.1, INF)
			if k % 10 == 0:
				if Snake.blocked(s.head_position()):
					bad.append("%s at %s" % [s.variant, s.head_position()])
					break
				far = maxf(far, s.head_position().distance_to(start))
		moved += far
		if s.head_position().distance_to(s.home) > s.roam + 2.0:
			bad.append("%s strayed %.1f m from home" % [s.variant, s.head_position().distance_to(s.home)])
	check(bad.is_empty(), "snakes stay on open ground outside the lots (%s)" % [bad])
	check(moved > 5.0, "snakes slither about (%.1f m)" % moved)
	# the player walks up: it coils and faces them; they leave: it uncoils and moves on
	var s0: Snake = snakes[0]
	s0.player = dummy
	dummy.global_position = s0.head_position() + Vector3(2.0, 0, 0.5)
	for k in 20:
		s0.step(0.1, 2.0)
	check(s0.state == Snake.State.COIL and s0._coil > 0.99, "a snake coils when the player comes close")
	var to_player := dummy.global_position - s0.head_position()
	check(Snake._dir(s0._coil_face).dot(Vector3(to_player.x, 0, to_player.z).normalized()) > 0.8, "the coiled snake faces the player")
	var head_y := s0._head.position.y
	check(head_y > 0.1, "the coiled snake raises its head (%.2f m)" % head_y)
	for k in 40:
		s0.step(0.1, 20.0)
	check(s0.state != Snake.State.COIL and s0._coil < 0.01, "it uncoils once the player has gone")
	root.free()


func _tumbleweed() -> void:
	var n := Node3D.new()
	n.position = Vector3(0, 0.4, 0)
	var roll := TumbleRoll.new(7)
	var min_y := INF
	var max_y := -INF
	var start_basis := n.basis
	for k in 300:
		roll.step(n, 1.0 / 30.0, 0.6, k / 30.0)
		min_y = minf(min_y, n.position.y)
		max_y = maxf(max_y, n.position.y)
	check(n.position.x > 10.0, "the tumbleweed is blown downwind (%.1f m in 10 s)" % n.position.x)
	check(min_y >= TumbleRoll.RADIUS - 0.001 and max_y > TumbleRoll.RADIUS + 0.05, "it rolls on the ground and hops (%.2f..%.2f)" % [min_y, max_y])
	check(not n.basis.is_equal_approx(start_basis), "it turns as it rolls")
	n.free()


func _wall_bands() -> void:
	var body := StaticBody3D.new()
	# a crown moulding band (3.9-4.0) along a wall with a window 0.95-2.55: one full piece, nothing over the window
	Interiors._wall(body, null, true, 0.0, -3.0, 3.0, 3.9, 4.0, [Rect2(-0.7, 0.95, 1.4, 1.6)], 0.05, false)
	var tallest := 0.0
	for m: MeshInstance3D in body.get_children():
		tallest = maxf(tallest, (m.mesh as BoxMesh).size.y)
	check(tallest <= 0.101, "a band above a window stays a band (tallest piece %.2f m)" % tallest)
	body.free()
	# hotel upstairs: a ground-floor window under an upstairs one, 5 cm apart along the wall: both stay open
	body = StaticBody3D.new()
	Interiors._wall(body, null, true, 0.0, -3.5, 3.5, 0.46, 6.45, [Rect2(-3.325, 1.3, 0.85, 1.4), Rect2(-3.275, 4.425, 0.85, 1.25)], 0.05, false)
	var covered := []
	for m: MeshInstance3D in body.get_children():
		var sz := (m.mesh as BoxMesh).size
		for c: Vector2 in [Vector2(-2.9, 2.0), Vector2(-2.85, 5.05)]:
			if absf(c.x - m.position.x) < sz.x / 2 and absf(c.y - m.position.y) < sz.y / 2:
				covered.append(c)
	check(covered.is_empty(), "stacked windows both stay open in the lining (covered: %s)" % [covered])
	body.free()


func _stove_flue() -> void:
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	Game.reset_new_game()
	r.add_child(w)
	w.story.enabled = false
	await r._frames(2)
	var checked := 0
	var bad := []
	for b: Building in w.buildings.values():
		if not b.interior_root:
			continue
		for pipe: Node in b.interior_root.find_children("Pipe", "MeshInstance3D", true, false):
			var mi := pipe as MeshInstance3D
			var top := b.to_local(mi.to_global(Vector3(0, mi.get_aabb().end.y, 0))).y
			checked += 1
			if absf(top - b.interior.end.y) > 0.08:
				bad.append("%s %.2f vs %.2f" % [b.kind, top, b.interior.end.y])
	check(checked >= 3 and bad.is_empty(), "stove flues meet the ceiling (%d stoves, %s)" % [checked, bad])
	check(w.has_node("Snakes") and w.get_node("Snakes").get_child_count() == Snake.HOMES.size(), "the town has its snakes")
	w.queue_free()
	await r._frames(2)
