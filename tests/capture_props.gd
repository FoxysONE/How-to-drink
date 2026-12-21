extends RefCounted
## CAPTURE_ONLY=props (tests/capture.gd): owner playtest 1 props pass -> docs/look/props/.
## The hotbar in the HUD, the broom in hand over a stain (before / after sweeping), customers sipping close up
## (glass on the table, on the way up, at the mouth) for a tankard, a shot, a wine glass.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/props/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Engine.time_scale = 1.0
	Game.forced_hour = 17.0
	world._spawn_timer = 99999.0
	for cu: Node in world.customers.get_children():
		cu.queue_free()
	await cap._wait(0.5)
	var p := world.player
	# hotbar + a held drink
	p.set_held("cactus_fizz")
	await cap._shot("hotbar_drink", Vector3(0.75, 0, -2.6), Vector3(0.6, 1.2, -8.0))
	# stains on the floor, broom in hand
	Game.stains = []
	Game.add_stain(Vector3(0.75, 0, -5.0), Game.DRINKS.cactus_fizz.color, 0.32)
	Game.add_stain(Vector3(0.3, 0, -6.2), Stains.MUD, 0.28)
	Game.add_stain(Vector3(1.1, 0, -4.3), Game.DRINKS.golden_dust.color, 0.22)
	p.hotbar.select(Hotbar.order.find("broom") + 1)
	await cap._shot("broom_over_stain", Vector3(0.75, 0, -3.0), Vector3(0.75, 0.0, -5.0))
	for k in 2:
		(p._held_visual as Broom)._ready_at = 0
		Broom.use(p)
		await cap._wait(0.4)
	await cap._shot("broom_scrubbing", Vector3(0.75, 0, -3.0), Vector3(0.75, 0.0, -5.0))
	(p._held_visual as Broom)._ready_at = 0
	Broom.use(p)
	await cap._shot("broom_clean", Vector3(0.75, 0, -3.0), Vector3(0.75, 0.0, -5.0))
	p.hotbar.select(Hotbar.order.find("tray") + 1)
	for i in 4:
		p.take_drink("sarsaparilla")
	await cap._shot("hotbar_tray", Vector3(0.75, 0, -2.6), Vector3(0.6, 1.2, -8.0))
	p.set_held("")
	# customers sipping, close up
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	for drink: String in ["beer_classic", "golden_dust", _wine()]:
		await _sip_shots(world, drink)
	Game.stains = []
	Game.stains_changed.emit()


func _wine() -> String:
	for id: String in Game.DRINKS:
		if String(Game.DRINKS[id].get("container", "")) == "wine":
			return id
	return "beer_classic"


func _sip_shots(world: SaloonWorld, drink: String) -> void:
	var c := world.spawn_customer("traveler")
	await cap._wait(0.1)
	var s: Dictionary = world.claim_seat(c)
	if s.is_empty():
		return
	c._moving = false
	c.table = s.table
	c.seat = s.index
	c.state = Customer.State.TO_SEAT
	c._sit()
	c._release()
	c.order = drink
	c.deliver(drink)
	c.timer = 60.0
	var g := c._served_glass
	# camera: in front of the customer, a bit to their right hand's side, at face height
	var fwd := -c.global_basis.z
	var side := -c.global_basis.x
	var eye := c.global_position + fwd * 1.3 + side * 0.45 + Vector3(0, 1.1, 0)
	var look := c.global_position + Vector3(0, 0.95, 0) + fwd * 0.15
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.near = 0.02
	cap.add_child(cam)
	cam.look_at_from_position(eye, look)
	cam.make_current()
	var got := {}
	await cap._wait(1.0) # seated and settled first
	for f in 900:
		await cap.get_tree().process_frame
		if not is_instance_valid(g):
			break
		var want := ""
		if g.lift > 0.97 and not got.has("mouth"):
			want = "mouth"
		elif g.lift > 0.35 and g.lift < 0.6 and not got.has("rising") and got.has("table") and c._first_sip_left > 1.6: # the second sip, on the way up
			want = "rising"
		elif g.lift < 0.01 and got.has("mouth") and not got.has("table") and c._sip_pause_left > 0.5:
			want = "table"
		if want != "":
			got[want] = true
			await RenderingServer.frame_post_draw
			var name := "sip_%s_%s" % [drink, want]
			cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + name + ".png"))
			print("SHOT ", name)
		if got.size() == 3:
			break
	world.player.camera.make_current()
	cam.queue_free()
	c.leave(true)
	c.queue_free()
	await cap._wait(0.2)
