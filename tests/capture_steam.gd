extends Node
## A first set of store screenshots, 1920x1080, HUD hidden -> docs/steam/.
## Run: godot --path . --resolution 1920x1080 res://tests/capture_steam.tscn

const OUT := "res://docs/steam/"
var w: SaloonWorld
var cam: Camera3D


func _ready() -> void:
	Game.save_dir = "user://test_saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Settings.quality = 3 # Ultra; not saved
	Settings.apply()
	get_window().borderless = true # with a title bar the picture is cut to 1920x1061
	get_window().size = Vector2i(1920, 1080)
	get_window().position = Vector2i.ZERO
	Game.reset_new_game()
	Game.tutorial = Game.TUTORIAL.size()
	Game.day = 12
	Game.reputation = 4.0
	Game.money = 640
	Game.upgrades = {"extra_table": 2, "lanterns": 1, "gold_sign": 1, "piano": 1, "garden": 2}
	for i in Game.garden_beds():
		Game.garden_plant(i, "desert" if i % 2 else "cactus")
	for night in 6:
		for i in Game.garden_beds():
			Game.garden_water(i)
		Game.garden_overnight()
	w = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._trouble_sent = true
	await _wait(3.0)
	cam = Camera3D.new()
	cam.fov = 62.0
	add_child(cam)
	cam.make_current()
	w.ui.visible = false
	w.player.visible = false
	Game.open_saloon()
	for a: String in ["traveler", "cowboy", "traveler", "traveler", "cowboy", "traveler"]:
		w.spawn_customer(a)
		await _wait(1.2)
	await _shot("3_street", Vector3(-14, 2.2, 10), Vector3(12, 2.6, 6.0))
	await _shot("4_front", Vector3(5.5, 1.7, 13.5), Vector3(-0.5, 3.0, 0))
	var bed: Vector3 = w.garden.doc.global_position
	await _shot("5_garden", bed + Vector3(3.2, 1.9, -3.4), bed + Vector3(8.0, 0.3, -2.6))
	for i in 60: # until the room fills up
		var seated := w.customers.get_children().filter(func(c: Node) -> bool: return c is Customer and c.state == Customer.State.ORDERING)
		if seated.size() >= 5:
			break
		await _wait(1.0)
	for c: Node in w.customers.get_children().slice(0, 3):
		if c is Customer and c.state == Customer.State.ORDERING:
			c.deliver(c.order, 1.0)
	await _shot("1_saloon", Vector3(3.4, 1.9, -2.6), Vector3(-1.5, 1.0, -9.5))
	await _shot("2_bar", Vector3(-3.0, 1.7, -3.6), Vector3(2.5, 1.0, -8.0))
	get_tree().quit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(n: String, from: Vector3, to: Vector3) -> void:
	cam.global_position = from
	cam.look_at(to)
	cam.make_current()
	await _wait(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + n + ".png"))
