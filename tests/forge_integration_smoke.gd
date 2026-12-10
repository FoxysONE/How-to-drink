extends Node

const MENU := preload("res://scenes/main_menu.tscn")
const LEVEL := preload("res://scenes/game.tscn")
const SLOT := "forge_integration_smoke"
var failures := 0
var saved_layout: Array = []


func _ready() -> void:
	for cycle in 2:
		var menu := MENU.instantiate()
		add_child(menu)
		await get_tree().process_frame
		await _remove(menu)
		Game.reset_new_game()
		Game.money = 100000
		Game.xp = 100000
		var world := LEVEL.instantiate() as SaloonWorld
		add_child(world)
		await get_tree().physics_frame
		await get_tree().physics_frame
		if cycle == 0:
			for id: String in Furniture.ITEMS:
				_exercise_item(id, world)
				await get_tree().physics_frame
			await _exercise_ceiling(world)
			await _exercise_furnished_layout(world)
			saved_layout = Game.placed.duplicate(true)
			_check(Game.save_game(SLOT), "save catalog")
		else:
			_check(Game.load_game(SLOT), "reload catalog on a fresh world")
			for id: String in Furniture.ITEMS:
				_check(Game.free_count(id) == 1, "%s stock survives reload" % id)
			_check(Game.placed == saved_layout, "furnished layout survives reload with IDs, transforms and variants")
		await _remove(world)
	var final_menu := MENU.instantiate()
	add_child(final_menu)
	await get_tree().process_frame
	Game.sfx("ui_click")
	print("FORGE_SMOKE items=%d failures=%d" % [Furniture.ITEMS.size(), failures])
	Game.request_quit(1 if failures else 0)


func _exercise_item(id: String, world: SaloonWorld) -> void:
	var spec: Array = Furniture.ITEMS[id]
	_check(ResourceLoader.exists("res://assets/models/%s.glb" % spec[1]), "%s model" % id)
	_check(ResourceLoader.exists(Furniture.icon(id)), "%s icon" % id)
	_check(tr(spec[5]) != spec[5], "%s translated name" % id)
	_check(Game.buy_furniture(id), "%s buy" % id)
	var position := Vector3(3.75, 0, -3.0)
	if Furniture.is_ceiling(id):
		position.y = SaloonWorld.CEILING_HEIGHT
	if Furniture.is_wall(id):
		position = Vector3(5.83, 1.8, -8.0)
		_check(BuildMode.hits_opening(Vector3(0, 1.8, -0.3), spec[6]), "%s detect doorway" % id)
	var pid := Game.place_item(id, position, 0.0, 0)
	_check(pid > 0 and world._layout_root.get_child_count() == Game.placed.size(), "%s place" % id)
	_check(not Game.remove_placed(pid).is_empty(), "%s pick up" % id)
	var moved := Game.place_item(id, position + Vector3(0, 0, -0.1), 0.2, 1, pid)
	_check(pid == moved and Game.placed_index(pid) >= 0, "%s move with stable ID" % id)
	_check(not Game.remove_placed(moved).is_empty() and Game.free_count(id) == 1, "%s store" % id)
	if id == "chair_saloon":
		_check(Game.buy_furniture(id) and Game.place_item(id, position, 0.0, 0) > 0,
			"leave chair in the saved layout")


func _exercise_ceiling(world: SaloonWorld) -> void:
	var build := world.build
	var fixture: Vector3 = Furniture.ITEMS.chandelier[6]
	var anchor := Vector3(-1.5, SaloonWorld.CEILING_HEIGHT, -8.0)
	var seats := world.reachable_seats()
	_check(seats > 0, "seat navigation initialized")
	world.player.global_position = Vector3(anchor.x, 0.05, anchor.z)
	world.player.set_physics_process(false)
	world.player.set_process_unhandled_input(false)
	world.player.camera.rotation.x = deg_to_rad(89.0)
	build.enter()
	build.item = "chandelier"
	build._update_target()
	_check(build.valid and build._pos.distance_to(anchor) < 0.05, "aim snaps to the ceiling")
	_check(not build._ceiling_free(Vector3(0, anchor.y, -6.0), 0.0, fixture), "ceiling beam blocks placement")
	_check(not build._ceiling_free(SaloonWorld.FIXED_CHANDELIERS[0], 0.0, fixture), "fixed fixture blocks placement")
	var count := Game.placed.size()
	build._place()
	_check(Game.placed.size() == count + 1 and not build._ceiling_free(anchor, 0.0, fixture),
		"ceiling placement blocks overlapping fixtures")
	build._step(build._undo, build._redo)
	_check(Game.placed.size() == count, "undo ceiling fixture")
	build._step(build._redo, build._undo)
	_check(Game.placed.size() == count + 1, "redo ceiling fixture")
	build._store()
	_check(Game.placed.size() == count, "aim and store ceiling fixture")
	await world.rebake()
	_check(world.reachable_seats() >= seats, "ceiling placement preserves paths")
	_check(Game.buy_furniture("chandelier") and Game.place_item("chandelier", anchor, 0.0, 0) > 0,
		"include the chandelier in the saved layout")
	build.exit()


func _exercise_furnished_layout(world: SaloonWorld) -> void:
	await world.rebake()
	var baseline := world.reachable_seats()
	var decor := ["step_stool", "milk_stool", "reading_lamp", "potted_succulent", "storage_chest",
		"oval_rug", "workshop_crate", "three_leg_stool", "backless_bench", "display_pedestal"]
	var before := Game.placed.size()
	for i in decor.size():
		var id: String = decor[i]
		var at := Vector3(4.7 - (i % 2) * 9.4, 0, -2.0 - floorf(i / 2.0) * 2.5)
		var spec: Array = Furniture.ITEMS[id]
		if world.build._floor_free(at, 0.0, spec[6], spec[7]):
			_check(Game.buy_furniture(id) and Game.place_item(id, at, 0.0, 1) > 0,
				"%s enters the furnished layout" % id)
			await get_tree().physics_frame
	await world.rebake()
	_check(Game.placed.size() >= before + 6, "furnished layout retains multiple distinct placements")
	_check(baseline > 0 and world.reachable_seats() == baseline, "furnished layout preserves navigation")


func _remove(node: Node) -> void:
	node.queue_free()
	await node.tree_exited
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		print("FORGE_SMOKE_FAIL ", message)
		failures += 1
