extends Node
## Screens of the save slots, credits, demo end, curiosities and a regular's story -> docs/look/lot10/.
## Run: godot --path . --resolution 1280x720 res://tests/capture_lot10.tscn

const OUT := "res://docs/look/lot10/"


func _ready() -> void:
	Game.save_dir = "user://test_saves/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	TranslationServer.set_locale("fr")
	for s: String in Game.SLOTS:
		Game.delete_save(s)
	Game.reset_new_game()
	for e: Array in [["slot1", "Le Coyote Assoiffé", 12, 640], ["slot2", "La Dernière Goutte", 31, 2210]]:
		Game.saloon_name = e[1]
		Game.day = e[2]
		Game.money = e[3]
		Game.save_game(e[0])
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await _wait(3.0)
	await _shot("menu")
	menu._open_saves("load")
	await _wait(0.5)
	await _shot("saves")
	menu._ui.get_children().back()._back()
	menu._open_credits()
	await _wait(0.5)
	await _shot("credits")
	menu.queue_free()
	await _wait(0.5)
	Game.reset_new_game()
	Game.tutorial = Game.TUTORIAL.size()
	Game.day = 2
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._trouble_sent = true
	await _wait(3.0)
	for id: String in ["cup", "trunk", "lantern", "skull"]:
		var at: Vector3 = w.curios.nodes[id].global_position
		w.player.global_position = at + Vector3(0, 0.1, 2.0)
		w.player.rotation.y = 0.0
		await _wait(2.8)
		await _shot("curio_" + id)
	for id: String in ["cup", "trunk", "lantern", "skull", "hat"]:
		Game.curios.append(id)
	w.player.global_position = Vector3(0, 0.1, 10)
	for i in 60:
		if GuideTips._now != "":
			break
		await _wait(1.0)
	await _wait(1.0)
	await _shot("tip")
	Services.open(w.ui, "inventory", "curios")
	await _wait(0.5)
	await _shot("inventory")
	w.ui.close_modal()
	Game.friendship["pip"] = 1.0
	Game.bonds["pip"] = {"step": 2, "day": 0, "end": ""}
	for n: Resident in w.sim.residents:
		if n.data.id == "pip":
			n.process_mode = Node.PROCESS_MODE_DISABLED
			w.player.global_position = n.global_position + Vector3(0, 0.1, 1.6)
			await _wait(0.5)
			w.ui.open_dialogue(n, func() -> void: pass)
	await _wait(2.5)
	await _shot("bond")
	w.ui.close_modal()
	w.ui.open_demo_end()
	await _wait(0.5)
	await _shot("demo_end")
	get_tree().quit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + n + ".png"))
