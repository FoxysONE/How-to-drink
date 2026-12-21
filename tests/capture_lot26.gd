extends RefCounted
## CAPTURE_ONLY=lot26 (tests/capture.gd) -> docs/look/lot26/: a drink set down on the bar, the broom coming up
## mid-switch, a knocked-over chair and shoved barrels in the street, the church bell rope, a shop door bell, a lamp out.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/lot26/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Engine.time_scale = 1.0
	Game.forced_hour = 17.0
	world._spawn_timer = 99999.0
	for cu: Node in world.customers.get_children():
		cu.queue_free()
	await cap._wait(0.5)
	var p := world.player
	# a drink set down on the bar, another in hand
	p.set_held("cactus_fizz")
	cap._aim_player(Vector3(-2.6, 0, -6.0), Vector3(-3.9, 1.1, -6.0))
	await cap._wait(0.2)
	p.ray.force_raycast_update()
	var placed := Placing.try_place(p)
	print("PLACED ", placed != null)
	p.set_held("sarsaparilla")
	await cap._shot("drink_on_bar", Vector3(-2.6, 0, -6.0), Vector3(-3.9, 1.0, -6.0))
	# the broom coming up mid-switch
	p.hotbar.select(Hotbar.order.find("broom") + 1)
	await cap._wait(0.06)
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + "switch_mid.png"))
	print("SHOT switch_mid")
	p.hotbar.select(0)
	p.set_held("")
	# all the props
	var all := world.find_children("PropReact", "Node", true, false).filter(func(n: Node) -> bool: return n is PropReact)
	var by_kind := {}
	for pr: PropReact in all:
		by_kind[pr.kind] = int(by_kind.get(pr.kind, 0)) + 1
	print("PROPS ", all.size(), " ", by_kind)
	# a chair knocked over and barrels shoved, the nearest ones to the saloon porch
	var chair: PropReact = _nearest(all, "tip", Vector3(0, 0, 4))
	var barrel: PropReact = _nearest(all, "push", Town.at(Vector3(6.6, 0, 1.2)))
	if barrel:
		barrel.hit(Vector3(0, 0, PropReact.PUSH_SPEED))
		await cap._wait(1.5)
		await cap._shot("barrel_shoved", barrel.host.global_position + Vector3(-1.6, 0, 2.6), barrel.host.global_position + Vector3(0, 0.5, 0))
	if chair:
		chair.knock_over(Vector3(1, 0, 0))
		await cap._wait(1.0)
		await cap._shot("chair_over", chair.host.global_position + Vector3(-1.8, 0, 1.4), chair.host.global_position + Vector3(0, 0.3, 0))
	# the church bell rope, the door bell of a shop
	for pr: PropReact in all:
		if pr.model == "church_rope":
			pr.interact(p)
			var at: Vector3 = pr.host.global_position
			var out := -pr.host.global_basis.z
			await cap._shot("church_rope", Vector3(at.x, 0, at.z) + out * 2.4 + pr.host.global_basis.x * 0.8, at + Vector3(0, -0.9, 0))
			break
	for pr: PropReact in all:
		if pr.model == "door_bell":
			pr.swing(Vector3(1, 0, 0))
			var b := pr.host.get_parent() as Building
			var inside := b.entrance(true)
			await cap._shot("door_bell", inside + Vector3(0, -inside.y + b.info.floor, 0), pr.host.global_position)
			break
	# a saloon lamp put out at dusk
	Game.forced_hour = 20.5
	world.day_night.update_now()
	var lamp: PropReact = _nearest(all, "lamp", Vector3(0, 2, -6))
	if lamp:
		var lc: Vector3 = lamp.host.global_transform * lamp.box.get_center()
		var back := Vector3(-lc.x, 0, -3.0 - lc.z)
		var from := Vector3(lc.x, 0, lc.z) + (back.normalized() if back.length() > 0.1 else Vector3.BACK) * 2.2
		lamp.toggle()
		await cap._shot("lamp_out", from, lc)
		lamp.toggle()
		await cap._shot("lamp_on", from, lc)


func _nearest(all: Array, kind: String, to: Vector3) -> PropReact:
	var best: PropReact = null
	var d := INF
	for pr: PropReact in all:
		if pr.kind == kind and pr.host.global_position.distance_to(to) < d:
			d = pr.host.global_position.distance_to(to)
			best = pr
	return best
