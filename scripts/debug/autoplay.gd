extends Node
## Scripted play-through for the EXPORTED build (tools/autoplay_exe.ps1): only runs when the exe is started with
## `-- --autoplay`. Goes through the real menu and game scene: new game, walking, a shop interior, talking to a
## resident, buying + placing furniture, save, load, clock change, quit. Exit code = number of failed steps
## (0 = all good), so a crash or a broken step is visible to the caller. Lives in scripts/ because tests/ is not
## exported.

var fails := 0


func _ok(cond: bool, what: String) -> void:
	print("AUTOPLAY %s %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func run(menu: Node) -> void:
	await _frames(30)
	Game.reset_new_game()
	Game.tutorial = Game.TUTORIAL.size()
	menu._start_game()
	var world: SaloonWorld = null
	for i in 1200:
		await get_tree().process_frame
		world = get_tree().current_scene as SaloonWorld
		if world and world.player and world.sim:
			break
	_ok(world != null and world.player != null, "new game: town loaded")
	if world == null:
		get_tree().quit(99)
		return
	await _frames(60)
	var p := world.player
	p.global_position = Town.at(Vector3(0, 0.05, 8.0))
	await _frames(5)
	var start := p.global_position
	Input.action_press("move_forward")
	await _frames(90)
	Input.action_release("move_forward")
	_ok(p.global_position.distance_to(start) > 1.0, "player walks (%.1f m)" % p.global_position.distance_to(start))
	var store: Building = world.buildings.get("general_store")
	if store:
		p.global_position = store.global_transform * store.interior.get_center() + Vector3(0, 0.05, 0)
		await _frames(60)
		_ok(p.global_position.y > -0.5, "inside the general store, standing on its floor (y %.2f)" % p.global_position.y)
		_ok(p.on_wood(), "footsteps on the store's wooden floor")
	var r: Resident = null
	for o: Resident in world.sim.residents:
		if not o.at_home:
			r = o
			break
	if r:
		p.global_position = r.global_position + Vector3(1.2, 0.05, 0)
		r.interact(p)
		await _frames(20)
		_ok(r.activity == "chat", "talking to %s" % r.display_name())
	Game.money = 1000
	_ok(Game.buy_furniture("three_leg_stool"), "buy furniture")
	p.global_position = Vector3(0, 0.05, -3)
	world.build.enter()
	world.build.item = "three_leg_stool"
	world.build._pos = Vector3(-4.5, 0, -14.0)
	world.build.valid = true
	world.build.rot = 0.0
	world.build._place()
	for i in 600:
		if not world.build._busy:
			break
		await get_tree().process_frame
	world.build.exit()
	_ok(Game.placed.size() == 1, "furniture placed in build mode")
	var money := Game.money
	_ok(Game.save_game("autoplay"), "save")
	Game.money = 1
	_ok(Game.load_game("autoplay") and Game.money == money and Game.placed.size() == 1, "load restores money and placed furniture")
	DirAccess.remove_absolute(Game.save_path("autoplay"))
	Game.forced_hour = 21.5
	await _frames(120)
	_ok(is_equal_approx(Game.hour(), 21.5), "clock moved to night")
	Game.forced_hour = -1.0
	await _frames(30)
	print("AUTOPLAY done, %d failure(s)" % fails)
	get_tree().quit(fails)
