extends RefCounted
## CAPTURE_ONLY=lot8 (tests/capture.gd) -> docs/look/lot8/: the buildings drawn from the owner's concept sheets
## (assets/concepts/ville/: banque, barbier, hotel, armurerie, cave, mine, habitations), facade against interior:
## front, inside looking at the front wall (windows and door from inside), inside looking back, and at dusk (lamps).

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/lot8/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	world.sim.set_doors_locked(false)
	world.story.enabled = false
	for h: float in [11.5, 20.5]:
		Game.forced_hour = h
		await cap._wait(1.0)
		var t := "day" if h < 12.0 else "dusk"
		for kind: String in ["bank", "barber", "hotel", "gunsmith"]:
			var b: Building = world.buildings[kind]
			if t == "day":
				await cap._cam_shot("%s_front" % kind, b.to_global(Vector3(0, 3.0, -14)), b.to_global(Vector3(0, 3.0, 0)))
				await cap._shot("%s_in_front" % kind, b.to_global(b.at(0.0, b.depth() - 0.6)), b.to_global(b.at(0.0, 0.0, 1.4)))
			await cap._shot("%s_in_back_%s" % [kind, t], b.to_global(b.at(0.3, 0.7)), b.to_global(b.at(0.0, b.depth(), 1.2)))
		var cellar := world.get_node("SaloonCellar") as SaloonCellar
		cellar.set_hatch(true, null, false)
		await cap._shot("cellar_game_room_%s" % t, Vector3(-1.6, SaloonCellar.FLOOR_Y, -7.8), Vector3(3.0, -1.9, -8.0))
	Game.forced_hour = 11.5
	await cap._shot("cellar_wide", Vector3(-1.0, SaloonCellar.FLOOR_Y, -5.0), Vector3(-4.0, -1.8, -10.0))
	await cap._shot("mine_entrance", Mine.to_world(Vector3(1.5, 0, -11)), Mine.to_world(Vector3(0, 2.6, 0)))
	await cap._shot("mine_gallery", Mine.to_world(Vector3(-0.6, 0, -0.5)), Mine.to_world(Vector3(0, 1.2, 10)))
	Game.story.ending = "holds"
	Game.story.ending_day = 30
	Game.day = 90
	world.sync_growth()
	await cap._wait(2.0)
	await cap._shot("houses_south", Town.at(Vector3(2, 0, -21)), Town.at(Vector3(18, 1.5, -14)))
	await cap._shot("houses_west", Town.at(Vector3(-12, 0, 22.5)), Town.at(Vector3(-24, 1.5, 28)))
