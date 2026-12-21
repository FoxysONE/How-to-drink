extends Node
## First scene: the boot splash's painting carries on as the loading screen while the menu's town is built.


func _ready() -> void:
	await LoadingScreen.open(get_tree(), "town_sunset", "LOAD_BOOT")
	LoadingScreen.step(0.05)
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
