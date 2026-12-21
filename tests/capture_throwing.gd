extends RefCounted
## CAPTURE_ONLY=throwing (tests/capture.gd): owner playtest B13 / D2 -> docs/look/throwing/.
## The oche view with darts in the board, the board close up, the lane from the side; the lasso spinning,
## in flight, caught on the horse and on a cow. `cap` is the capture node (its _shot/_cam_shot/_wait helpers).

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
	cap.OUT = "res://docs/look/throwing/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	var p := world.player
	Game.forced_hour = 15.0
	world.sim.set_doors_locked(false)
	await cap._wait(1.0)
	# ---- darts
	var d := world.level.get_node("Darts") as Darts
	await cap._cam_shot("lane_side", Vector3(3.2, 1.7, -9.0), Vector3(5.0, 1.2, -12.3))
	d.start(p)
	await cap._wait(0.6)
	for aim: Vector2 in [Vector2(0.0, 0.103), Vector2(0.02, 0.0)]:
		var target := d.face_point(aim)
		var eye := p.camera.global_position
		var t := eye.distance_to(target) / Darts.SPEED_MAX
		_look(p, target + Vector3.UP * 0.5 * Dart.GRAVITY * t * t)
		d.throw_dart(1.0)
		await cap._wait(0.5)
	_look(p, d.face_point(Vector2(0.0, 0.02)))
	d.charging = true
	d._charge_t = 0.5
	await cap._wait(0.15)
	await _save("oche_view")
	d.throw_dart(d.power)
	await cap._cam_shot("board_close", d.to_global(Vector3(0.15, 0.08, -0.75)), d.face_point(Vector2(0.0, 0.03)))
	Engine.time_scale = 4.0
	await cap._wait(8.0)
	Engine.time_scale = 1.0
	await _save("oche_after_lefty")
	await cap._cam_shot("lane_lefty", d.to_global(Vector3(-1.4, -0.1, -2.2)), d.to_global(Vector3(0.6, -0.6, -2.6)))
	d.leave()
	# ---- lasso
	Game.money += 100
	Lasso.use_hook(p)
	var l := p._held_visual as Lasso
	var h := world.horse
	h.park("saloon")
	h.global_position = Vector3(0.0, 0.0, 7.0)
	h.rotation.y = 0.4
	p.global_position = Vector3(0.5, 0.05, 12.8)
	p.velocity = Vector3.ZERO
	await cap._wait(0.5)
	_look(p, h.global_position + Vector3(0, 1.2, 0))
	l.begin_spin()
	await cap._wait(0.9)
	await _save("lasso_spin")
	var pw := _power_for(l, Lasso.catch_point(h))
	l.release(maxf(pw, 0.4))
	await cap._wait(0.25)
	await _save("lasso_flight")
	await cap._wait(1.2)
	await _save("lasso_caught_horse")
	await cap._cam_shot("lasso_caught_side", Vector3(5.5, 1.8, 10.5), Vector3(0.2, 1.3, 9.0))
	p.global_position += Vector3(2.0, 0, 3.0)
	await cap._wait(2.0)
	_look(p, h.global_position + Vector3(0, 1.2, 0))
	await _save("lasso_leading_horse")
	l.retract()
	await cap._wait(1.0)
	# a cow on the street
	var cow := Animal.make("cow", Vector3(6.0, 0.0, 8.0), Rect2(5.5, 7.5, 1, 1), 9)
	world.add_child(cow)
	cow.rotation.y = PI / 2.0
	cow._idle = 999.0
	p.global_position = Vector3(-0.5, 0.05, 7.72)
	await cap._wait(0.4)
	_look(p, cow.global_position + Vector3(0, 0.9, 0))
	l.begin_spin()
	await cap._wait(0.3)
	l.release(maxf(_power_for(l, Lasso.catch_point(cow)), 0.3))
	await cap._wait(1.4)
	_look(p, cow.global_position + Vector3(0, 0.9, 0))
	await _save("lasso_caught_cow")
	await cap._cam_shot("lasso_cow_side", Vector3(2.8, 1.6, 12.5), Vector3(3.0, 1.0, 8.0))


func _power_for(l: Lasso, c: Vector3) -> float:
	var cam := l.player.camera
	var dir := (-cam.global_basis.z).rotated(cam.global_basis.x.normalized(), Lasso.LOFT).normalized()
	var from := cam.global_transform * Vector3(0.28, 0.32, -0.85)
	for i in 101:
		var pw := i / 100.0
		var pos := from
		var vel := dir * lerpf(Lasso.SPEED_MIN, Lasso.SPEED_MAX, pw)
		for s in 240:
			vel.y -= Lasso.GRAVITY / 60.0
			pos += vel / 60.0
			if vel.y < 0.5 and Vector2(pos.x - c.x, pos.z - c.z).length() <= Lasso.LOOP_R and pos.y <= c.y + 0.4 and pos.y >= c.y - 0.6:
				return pw
			if pos.y < 0.0:
				break
	return -1.0
