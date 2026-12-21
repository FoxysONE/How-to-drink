extends RefCounted
## CAPTURE_ONLY=smoke (tests/capture.gd) -> docs/look/smoke/: the cigar box and tin on the bar, a lit cigar in
## hand, the puff at the mouth, the smoke blown out, a cigarette; then the drunk view (DrunkView) at two levels.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/smoke/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 17.0
	world._spawn_timer = 99999.0
	await cap._wait(0.5)
	var p := world.player
	Game.upgrades["tobacco"] = 1
	Game.upgrades_changed.emit()
	await cap._shot("tobacco_on_bar", Vector3(-2.9, 0, -8.2), Vector3(-4.2, 1.15, -8.2))
	p.take_smoke("cigar")
	await cap._shot("cigar_in_hand", Vector3(0.6, 0, -2.6), Vector3(0.6, 1.3, -8.0))
	p.drink()
	await cap._wait(0.45)
	await _grab("cigar_puff")
	await cap._wait(0.55)
	await _grab("cigar_exhale")
	await cap._wait(1.0)
	await _grab("cigar_lit")
	p.set_held("")
	p.take_smoke("cigarette")
	p.drink()
	await cap._wait(2.0)
	await _grab("cigarette_lit")
	p.set_held("")
	p.drunk = 1.0
	await cap._shot("drunk_tipsy", Vector3(0.6, 0, -2.6), Vector3(0.6, 1.3, -8.0))
	p.drunk = 2.8
	await cap._shot("drunk_wasted", Vector3(0.6, 0, -2.6), Vector3(0.6, 1.3, -8.0))
	p.drunk = 0.0
	# a customer asking for a cigar over their drink, then smoking it
	var cust: Customer = null
	for t in 40:
		await cap._wait(0.5)
		for n in world.customers.get_children():
			if n is Customer and (n as Customer).state == Customer.State.ORDERING:
				cust = n
				break
		if cust:
			break
		if t == 2:
			world._spawn_timer = 0.0
	if cust:
		world._spawn_timer = 99999.0
		cust.deliver(cust.order)
		cust.smoke_want = "cigar"
		var eye := cust.global_position + cust.global_basis * Vector3(0.0, 0, -1.6)
		await cap._shot("customer_asks", Vector3(eye.x, 0, eye.z), cust.global_position + Vector3(0, 1.3, 0))
		p.take_smoke("cigar")
		cust.sell_smoke(p)
		await cap._wait(1.5)
		await cap._shot("customer_smokes", Vector3(eye.x, 0, eye.z), cust.global_position + Vector3(0, 1.35, 0))
		for side in [1.0, -1.0]: # beside them (the table is in front): whichever side is free
			eye = cust.global_position + cust.global_basis * Vector3(side * 0.95, 0, -0.35)
			await cap._shot("customer_smokes_close" + ("" if side > 0 else "_b"), Vector3(eye.x, cust.global_position.y - 0.25, eye.z), cust.smoking.global_position)
		var free := Camera3D.new() # a close look at the cigar in their mouth, from in front and a little to the side
		world.add_child(free)
		var face := cust.smoking.global_position
		var fwd := -cust.global_basis.z
		free.look_at_from_position(face + fwd * 0.25 + cust.global_basis.x * 0.65 + Vector3(0, 0.05, 0), face)
		free.fov = 40.0
		free.make_current()
		await cap._wait(0.6)
		await _grab("customer_cigar_mouth")
		free.queue_free()
		p.camera.make_current()
	else:
		print("NO CUSTOMER")
	# dead drunk
	await cap._shot("before_blackout", Vector3(0.6, 0, -2.6), Vector3(0.6, 1.3, -8.0))
	p.blackout.pass_out()
	await cap._wait(0.9)
	await _grab("blackout_fall")
	await cap._wait(3.0)
	await _grab("blackout_dark")
	p.blackout.wake_up(false)
	await cap._wait(1.5)
	await _grab("blackout_wake")
	# the saloon ledger
	Game.money = 640
	world.ui.open_ledger()
	await cap._wait(0.8)
	await _grab("ledger_upgrades")
	world.ui._modal.find_child("Card_piano", true, false).pressed.emit()
	await cap._wait(0.8)
	await _grab("ledger_piano")
	world.ui.open_ledger("staff")
	await cap._wait(0.8)
	await _grab("ledger_staff")
	world.ui.close_modal()


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + name + ".png"))
	print("SHOT ", name)
