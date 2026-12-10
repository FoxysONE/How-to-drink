extends Node

const MENU := preload("res://scenes/main_menu.tscn")
const LEVEL := preload("res://scenes/game.tscn")
const SLOT := "forge_integration_smoke"
var failures := 0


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
			_check(Game.save_game(SLOT), "save catalog")
		else:
			_check(Game.load_game(SLOT), "reload catalog on a fresh world")
			for id: String in Furniture.ITEMS:
				_check(Game.free_count(id) == 1, "%s stock survives reload" % id)
			_check(Game.placed.size() == 1 and Game.placed[0].item == "chair_saloon",
				"placed model survives reload")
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


func _remove(node: Node) -> void:
	node.queue_free()
	await node.tree_exited
	await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		print("FORGE_SMOKE_FAIL ", message)
		failures += 1
