extends RefCounted
## CAPTURE_ONLY=horizon (tests/capture.gd) -> docs/look/horizon/: the canyon skyline from the street on all four
## sides, street level detail in Ultra, the inventory tabs and the loading screen.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/horizon/%s" % OS.get_environment("CAPTURE_TAG")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT.get_base_dir()))
	var world: SaloonWorld = cap.world
	Settings.quality = 3
	Settings.apply()
	world.ui.visible = false
	for h: float in [10.5, 17.6]:
		Game.forced_hour = h
		await cap._wait(1.2)
		var t := "%02d_" % int(h)
		await cap._shot(t + "east", Vector3(-12, 0, 8), Vector3(40, 4, 9))
		await cap._shot(t + "west", Vector3(12, 0, 8), Vector3(-40, 4, 9))
		await cap._shot(t + "south", Vector3(0, 0, 14), Vector3(0, 5, 60))
		await cap._cam_shot(t + "north", Vector3(24, 7, 30), Vector3(-2, 6, -60))
		await cap._shot(t + "ground", Vector3(3, 0, 12), Vector3(-6, 0.2, 5))
	world.ui.visible = true
	Game.forced_hour = 11.0
	for id: String in ["beer_classic", "beer_wheat", "whiskey_gold_star", "beer_amber"]:
		Game.inventory[id] = 4
	for id: String in ["wheat", "hops", "mint", "sugar", "lime"]:
		Game.pantry[id] = 6
	Game.arsenal = {"schofield": 1, "ammo_pistol": 3}
	for t: String in InventoryPanel.TABS:
		Services.open(world.ui, "inventory", t)
		await cap._wait(0.5)
		await cap._png("inventory_" + t)
	world.ui.close_modal()
	await cap._wait(0.5)
	await cap._png("hud")
	await LoadingScreen.open(cap.get_tree(), "town_sunset", "LOAD_BOOT")
	LoadingScreen.step(0.55)
	await cap._png("loading")
	LoadingScreen.done()
