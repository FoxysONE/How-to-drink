extends Node
## Visual check: renders the game from fixed viewpoints and saves PNGs to
## docs/screenshots/. Run: tools/capture.ps1 (needs a GPU, opens a window).

var OUT := "res://docs/screenshots/"
var world: SaloonWorld
var _capture_blue_hour := false


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED) # uncapped fps for PERF lines
	var mode := OS.get_environment("CAPTURE_ONLY")
	if mode in ["blue_hour", "blue_hour_play"]:
		await _blue_hour(mode == "blue_hour_play")
		return
	if OS.get_environment("CAPTURE_UI") != "":
		OUT = "res://docs/screenshots/res_%s/" % OS.get_environment("CAPTURE_UI")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await _wait(2.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "00_main_menu.png"))
	print("SHOT 00_main_menu")
	menu.queue_free()
	await _wait(0.2)
	Game.reset_new_game()
	Game.money = 2000
	for id: String in ["piano", "lanterns", "extra_table"]:
		Game.buy_upgrade(id)
	Game.money = 140
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	await _wait(0.5)
	Game.open_saloon()
	world._trouble_sent = true
	for i in 5:
		world.spawn_customer()
	Engine.time_scale = 6.0
	await _wait(7.0)
	Engine.time_scale = 1.0
	if OS.get_environment("CAPTURE_LOOK") != "": # environment look pass (tools/capture_look.ps1): same cameras before/after
		OUT = "res://docs/look/%s/" % OS.get_environment("CAPTURE_LOOK")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		for q: int in [3, 0]:
			Settings.quality = q
			Settings.apply()
			for h: float in ([17.6, 12.5, 7.0, 19.0, 22.0] if q == 3 else [17.6]):
				Game.forced_hour = h
				await _wait(1.0)
				var tag := "q%d_%02d%02d" % [q, int(h), int(fmod(h, 1.0) * 60)]
				await _cam_shot(tag + "_wide", Vector3(34, 15, 62), Vector3(-4, 3, 8))
				await _shot(tag + "_street", Vector3(-15, 0, 6), Vector3(8, 2, 12))
				await _shot(tag + "_saloon", Vector3(4, 0, 10.5), Vector3(0, 3.5, 0))
				await _cam_shot(tag + "_train", Vector3(-26, 2.2, 46), Vector3(6, 3, 30))
				await _cam_shot(tag + "_sky", Vector3(-10, 1.6, 8), Vector3(8, 16, -12)) # looking up: cloud shapes
				await _cam_shot(tag + "_horizon", Vector3(6, 14, 58), Vector3(0, 22, -80)) # low sky over the mesas
				await _cam_shot(tag + "_diag", Vector3(10, 12, 62), Vector3(-70, 22, -18)) # azimuth 45 deg: cubemap face edge
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_SUNSET") != "": # sunset pass: looking west at the sun going down -> docs/look/<label>/
		OUT = "res://docs/look/%s/" % OS.get_environment("CAPTURE_SUNSET")
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		for h: float in [13.0, 16.5, 17.5, 18.2, 18.6, 19.0, 19.5, 20.2]:
			Game.forced_hour = h
			await _wait(1.0)
			var tag := "%02d%02d" % [int(h), int(fmod(h, 1.0) * 60)]
			var sd := DayNight.sun_dir(h)
			await _cam_shot(tag + "_west", Vector3(8, 5, 8), Vector3(8, 5, 8) + Vector3(sd.x, 0.12, sd.z).normalized() * 50.0)
			await _shot(tag + "_street", Vector3(-15, 0, 6), Vector3(8, 2, 12))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_LIGHT") != "": # lighting pass (tools/capture_light.ps1): profiles x hours x views
		OUT = "res://asset_review/light/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		var bank: Building = world.buildings["bank"]
		for q in 4:
			Settings.quality = q
			Settings.apply()
			for h: float in [11.0, 18.2, 22.0]:
				Game.forced_hour = h
				await _wait(1.0)
				await _shot("q%d_%02d_street" % [q, int(h)], Vector3(-15, 0, 6), Vector3(8, 2, 12))
				await _shot("q%d_%02d_saloon" % [q, int(h)], Vector3(4.5, 0, -1.2), Vector3(0, 1, -9))
				await _shot("q%d_%02d_bank" % [q, int(h)], bank.to_global(bank.at(0.0, bank.depth() - 0.5)), bank.to_global(bank.at(0.0, 0.2, 1.1)))
		get_tree().quit()
		return
	if mode == "ride_arm": # docs/screenshots/ride_arm_*.png: the veiny forearm on the reins at a gallop
		await _ride_arm()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "confront": # the final confrontation screen (GameUI.open_confrontation)
		world.ui.open_confrontation(["unmasked", "mayor", "holds"], func(_id: String) -> void: pass)
		await _wait(1.0)
		await _png("43_confrontation")
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "garden": # the weed garden behind the saloon -> docs/look/garden/
		OUT = "res://docs/look/garden/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		Game.forced_hour = 10.0
		GardenYard.debug_fill(world)
		await _wait(1.0)
		await _cam_shot("top", Vector3(0, 30, -14), Vector3(0, 0, -26))
		await _cam_shot("yard", Vector3(7, 3.2, -18.5), Vector3(-1, 0.5, -26))
		await _cam_shot("plants", Vector3(-2, 1.7, -20.5), Vector3(0, 0.4, -24))
		world.ui.close_modal() # a lost window focus opens the pause menu
		get_tree().paused = false
		Game.day = Game.DOC_DAY
		Game.amos_day = Game.day
		Game.weed_deal = "offer"
		Game.upgrades["garden_hide"] = 1
		Game.upgrades_changed.emit()
		await _wait(1.0)
		await _cam_shot("palisade", Vector3(14, 4.5, -14), Vector3(0, 1, -24))
		await _cam_shot("people", Vector3(-1.5, 1.8, -24.5), Vector3(-3.5, 1.2, -18.5))
		Game.upgrades["garden_hide"] = 2
		Game.upgrades_changed.emit()
		await _wait(1.0)
		await _cam_shot("back_door_hall", Vector3(2.6, 1.7, -11.2), Vector3(0.6, 1.3, -16))
		await _cam_shot("back_door_yard", Vector3(3.6, 1.8, -21.5), Vector3(-1.0, 1.6, -16))
		await _cam_shot("doc", Vector3(-2.2, 1.7, -19.6), Vector3(-5.2, 1.2, -17.4))
		await _cam_shot("corn", Vector3(7, 3.2, -18.5), Vector3(-1, 0.5, -26))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "journal": # the journal ledger (scripts/ui/journal.gd) with quests running
		Game.story = Story.fresh()
		Game.story.merge({"signatures": ["ambrose", "hattie"], "evidence": ["map"], "flags": {"bessie": true, "inspection": true, "iduna_quest": true,
			"iduna_m_amos": true}, "payments": [Story.Pay.PAID, Story.Pay.PENDING, Story.Pay.PENDING]}, true)
		Game.day = 12
		Journal.open(world.ui)
		await _wait(0.5)
		await _png("42_journal")
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_UI") != "": # quick resolution pass: HUD + UI screens only, suffixed files
		await _shot("01_interior", Vector3(4.5, 0, -1.2), Vector3(0, 1, -9))
		await _services()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "tonic": # just the slice 4 shots
		await _tonic()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "tornado": # just the slice 5 shots
		await _tornado()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "buildings": # style audit: one 3/4 front shot per town building
		await _buildings()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "concepts2": # bank, barber, hotel rebuilt from the owner's sheets
		OUT = "res://docs/look/buildings/"
		Game.forced_hour = 11.5
		if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
		world.sim.set_doors_locked(false)
		await _wait(1.0)
		for kind: String in ["bank", "barber", "hotel"]:
			var b: Building = world.buildings[kind]
			await _cam_shot("%s_game_front" % kind, b.to_global(Vector3(0, 3.0, -13)), b.to_global(Vector3(0, 3.0, 0)))
			await _cam_shot("%s_game_34" % kind, b.to_global(Vector3(-8.5, 4.0, -9.5)), b.to_global(Vector3(0, 2.8, 0)))
			await _shot("%s_game_in" % kind, b.to_global(b.at(0.0, b.depth() - 0.5)), b.to_global(b.at(0.0, 0.2, 1.1)))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "casino": # the card room casino (tests/capture_casino.gd)
		await load("res://tests/capture_casino.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "lot34": # darts banter, card room, saloon life (tests/capture_lot34.gd)
		await load("res://tests/capture_lot34.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "throwing": # darts from the oche and the lasso (tests/capture_throwing.gd)
		await load("res://tests/capture_throwing.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "mine": # La Mine de Dusty Spur (owner's concept sheet)
		await _mine()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "gunsmith": # the armurerie from the owner's concept sheet
		OUT = "res://docs/look/gunsmith/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		Game.forced_hour = 11.5
		if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
		world.sim.set_doors_locked(false)
		await _wait(1.0)
		var gs: Building = world.buildings["gunsmith"]
		await _shot("street", gs.to_global(Vector3(-3.0, 0, -15.0)), gs.to_global(Vector3(0, 2.6, 0)))
		await _cam_shot("front", gs.to_global(Vector3(0, 3.0, -14)), gs.to_global(Vector3(0, 3.0, 0)))
		await _cam_shot("three_quarter", gs.to_global(Vector3(-10.0, 4.5, -11.0)), gs.to_global(Vector3(0, 2.6, -1.0)))
		await _cam_shot("back", gs.to_global(Vector3(9.0, 6.0, 15.0)), gs.to_global(Vector3(0, 2.5, 0)))
		await _shot("interior_wide", gs.to_global(gs.at(0.6, gs.depth() - 0.4)), gs.to_global(gs.at(-0.6, 0.5, 1.2)))
		await _shot("interior_left", gs.to_global(gs.at(1.8, 4.4)), gs.to_global(gs.at(-3.8, 6.0, 1.1)))
		await _shot("interior_right", gs.to_global(gs.at(-1.8, 4.6)), gs.to_global(gs.at(3.8, 6.0, 1.1)))
		await _shot("counter", gs.to_global(gs.at(-0.6, 5.2)), gs.to_global(gs.at(-1.4, 2.4, 1.0)))
		await _shot("goods_case", gs.to_global(gs.at(0.0, 6.0)), gs.to_global(gs.at(1.0, 6.0, 0.7)))
		Services.open(world.ui, "gunsmith")
		if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = true
		await _shot("shop_panel", gs.to_global(gs.at(-1.4, 4.4)), gs.to_global(gs.at(-1.4, 2.4, 1.2)))
		Services.open(world.ui, "gunsmith", "long")
		await _shot("shop_panel_long", gs.to_global(gs.at(-1.4, 4.4)), gs.to_global(gs.at(-1.4, 2.4, 1.2)))
		Services.open(world.ui, "gunsmith", "ammo")
		await _shot("shop_panel_ammo", gs.to_global(gs.at(-1.4, 4.4)), gs.to_global(gs.at(-1.4, 2.4, 1.2)))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "iduna": # the woman of Iduna beside the church (tests/capture_iduna.gd)
		await load("res://tests/capture_iduna.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "lot57": # talks in small spaces (tests/capture_lot57.gd)
		await load("res://tests/capture_lot57.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "dialogue": # owner playtest 1: in-world talk and the drawn map (tests/capture_dialogue.gd)
		await load("res://tests/capture_dialogue.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "brimstone": # the devil's night (tests/capture_brimstone.gd)
		await load("res://tests/capture_brimstone.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "horizon": # canyon skyline, Ultra detail (tests/capture_horizon.gd)
		await load("res://tests/capture_horizon.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "coop": # co-op: the other players, the menu panel (tests/capture_coop.gd)
		await load("res://tests/capture_coop.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "smoke": # cigars, cigarettes and the drunk view (tests/capture_smoke.gd)
		await load("res://tests/capture_smoke.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "dart_throw": # free darts in people's mouths (tests/capture_dart_throw.gd)
		await load("res://tests/capture_dart_throw.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "climb": # the player walking up the saloon and hotel stairs (tests/capture_climb.gd)
		await load("res://tests/capture_climb.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "train": # the new train, thirsty passengers, riding (tests/capture_train.gd)
		await load("res://tests/capture_train.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "slap": # the owner's slap and knock-out (tests/capture_slap.gd)
		await load("res://tests/capture_slap.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "props": # owner playtest 1: hotbar, broom over a stain, customers sipping (tests/capture_props.gd)
		await load("res://tests/capture_props.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "lot26": # lot 26: set-down drink, tool switch, reactive props (tests/capture_lot26.gd)
		await load("res://tests/capture_lot26.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "lot1": # LOT 1: stains glint, the inspector's checklist, the lassoed robber (tests/capture_lot1.gd)
		await load("res://tests/capture_lot1.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "lot8": # LOT 8: concept-sheet buildings, facade vs interior (tests/capture_lot8.gd)
		await load("res://tests/capture_lot8.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "art": # owner playtest 1 art pass (tests/capture_art.gd)
		await load("res://tests/capture_art.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "church": # the chapel rebuilt from the owner's concept sheet
		await _church()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "endings": # the ending illustrations (assets/ui/endings/): the staged tableaux
		await load("res://tests/capture_endings.gd").new().run(self)
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "fair": # slice 8: the runaway train switch and the ending screen
		await _fair()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "room_let": # balance lot: a room let to a traveller
		OUT = "res://docs/look/upstairs/"
		Game.forced_hour = 21.0
		Game.reputation = 3.0
		Game.upgrades["rooms"] = 1
		Game.upgrades_changed.emit()
		await _wait(1.5)
		await _shot("room1_let", Vector3(1.4, 4.25, -12.5), Vector3(-0.8, 4.5, -14.6))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "cellar": # the saloon cellar and card room (scripts/world/saloon_cellar.gd)
		OUT = "res://docs/look/cellar/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		Game.forced_hour = 17.0
		for id: String in ["beer_wheat", "beer_classic", "beer_dark", "whiskey_cowboy", "whiskey_barrel", "cocktail_cherry", "craft_moonshine", "legend_royal"]:
			Game.inventory[id] = 6 + id.length()
		var cellar := world.get_node("SaloonCellar") as SaloonCellar
		cellar.refresh_stock(true)
		if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
		await _wait(1.0)
		await _shot("door_inside", Vector3(0.6, 0, -3.6), Vector3(0.0, 1.0, 0.0)) # the door aisle stays clear
		await _shot("hatch_closed", Vector3(-4.86, 0, -1.4), Vector3(-4.86, 0.0, -4.6))
		cellar.set_hatch(true, null, false)
		await _shot("hatch_open", Vector3(-4.86, 0, -1.4), Vector3(-4.86, -0.6, -4.8))
		await _shot("stair_down", Vector3(-4.86, 0, -3.1), Vector3(-4.6, -2.4, -7.8))
		await _shot("cellar_wide", Vector3(-1.0, SaloonCellar.FLOOR_Y, -5.0), Vector3(-4.0, -1.8, -10.0))
		await _shot("cellar_shelves", Vector3(-2.8, SaloonCellar.FLOOR_Y, -7.0), Vector3(-2.8, -1.6, -10.9))
		await _shot("cellar_stair_foot", Vector3(-1.0, SaloonCellar.FLOOR_Y, -9.6), Vector3(-4.9, -1.6, -5.0))
		await _shot("game_room", Vector3(-1.6, SaloonCellar.FLOOR_Y, -7.8), Vector3(3.0, -1.9, -8.0))
		await _shot("game_room_back", Vector3(5.0, SaloonCellar.FLOOR_Y, -5.2), Vector3(1.0, -1.8, -9.5))
		await _cam_shot("hall_from_bar", Vector3(-1.5, 2.2, -1.0), Vector3(-4.8, 0.0, -5.0))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "playtest1": # owner playtest 1: saloon hall, dominoes, price board, sign, rope, tray
		OUT = "res://docs/look/playtest1/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		Game.forced_hour = 17.0
		Game.set_saloon_name("The Thirsty Cactus")
		await _wait(1.5)
		await _shot("hall_from_door", Vector3(0.0, 0, -0.8), Vector3(0.5, 1.0, -10.0))
		await _shot("hall_from_back", Vector3(-1.0, 0, -14.6), Vector3(1.0, 1.0, -2.0))
		await _shot("domino_table", Vector3(2.4, 0, -3.6), SaloonWorld.DOMINO_TABLE + Vector3(0, 0.7, 0))
		await _shot("price_board", Vector3(2.6, 0, -3.2), Vector3(2.75, 1.85, -0.2))
		await _shot("bar_end_tub", Vector3(-2.2, 0, -11.6), Vector3(-5.4, 0.6, -10.7))
		await _cam_shot("facade_sign", Vector3(0.0, 4.0, 14.0), Vector3(0, 6.5, 0))
		var h := world.horse
		h.park("saloon")
		await _cam_shot("horse_rope", h.global_position + Vector3(3.0, 1.5, 2.5), h.global_position + Vector3(0, 1.0, -1.2))
		world.player.set_held("tray")
		for i in 24:
			world.player.take_drink("cactus_fizz" if i % 3 else "golden_dust")
		await _shot("tray_view", Vector3(0.0, 0, -5.0), Vector3(0.0, 0.6, -9.0))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "horse": # the rideable horse
		OUT = "res://docs/look/horse/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		Game.forced_hour = 16.0
		await _wait(1.5)
		var h := world.horse
		await _cam_shot("hitched_saloon", h.global_position + Vector3(3.2, 1.6, 3.4), h.global_position + Vector3(0, 1.0, 0))
		await _cam_shot("side", h.global_position + Vector3(4.0, 1.2, 0.01), h.global_position + Vector3(0, 1.1, 0))
		world.player.mount_horse(h)
		world.player.set_physics_process(false)
		world.player.global_position = Town.at(Vector3(-6, 0.05, 8))
		world.player.rotation.y = -PI / 2.0
		world.player.camera.position.y = Player.RIDE_EYE
		world.player.camera.rotation.x = -0.12
		h.gait_speed = Horse.GALLOP
		await _wait(0.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "riding_view.png"))
		print("SHOT riding_view")
		h.set_process(false)
		h.gait_speed = Horse.GALLOP
		h._phase = 1.2
		h._animate(0.0)
		await _cam_shot("gallop_pose", h.global_position + Vector3(0.01, 1.8, 5.0), h.global_position + Vector3(0, 1.2, 0))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "growth": # free play: Dusty Spur grown to step 5
		OUT = "res://docs/look/growth/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
		Game.forced_hour = 16.5
		Game.story.ending = "holds"
		Game.story.ending_day = 30
		Game.day = 90
		world.sync_growth()
		await _wait(2.0)
		await _cam_shot("aerial", Vector3(12, 120, 14.01), Vector3(12, 0, 14))
		await _shot("cabin_a", Town.at(Vector3(6, 0, -6)), Town.at(Vector3(12, 1.5, -14)))
		await _shot("cabins_south", Town.at(Vector3(2, 0, -21)), Town.at(Vector3(18, 1.5, -14)))
		await _shot("cabin_c_wagon", Town.at(Vector3(-12, 0, 22.5)), Town.at(Vector3(-24, 1.5, 28)))
		await _shot("cabin_d_smithy", Town.at(Vector3(26, 0, 21)), Town.at(Vector3(33, 1.5, 28)))
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "upstairs": # saloon step 2: stair, gallery, rooms, balcony
		await _upstairs()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "circulation": # LOT 5: routes at eye height, Fair street, aerial
		await _circulation()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "town": # layout before/after (HTD_COMPACT_TOWN=1 = before)
		await _town()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "robbery": # just the slice 6 shots
		await _robbery()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "act4": # just the slice 7 shots
		await _act4()
		get_tree().quit()
		return
	if OS.get_environment("CAPTURE_ONLY") == "tornado_movie": # with --write-movie: docs/look/tornado clip
		await _tornado_movie()
		get_tree().quit()
		return
	await _shot("01_interior", Vector3(4.5, 0, -1.2), Vector3(0, 1, -9))
	await _shot("02_bar", Vector3(-0.5, 0, -2.5), Vector3(-4.5, 1.2, -6.5))
	await _shot("03_stage", Vector3(-1.0, 0, -7.5), Vector3(4, 1.0, -15))
	await _shot("04_exterior", Vector3(4, 0, 10.5), Vector3(0, 3.5, 0))
	await _shot("05_street", Vector3(-15, 0, 6), Vector3(8, 2, 12))
	await _shot("07_street_east", Vector3(-30, 0, 8), Vector3(10, 3, 9))
	await _shot("08_north_row", Vector3(6, 0, 4), Vector3(-10, 3, 16))
	await _shot("08b_pasture", Vector3(-24.5, 0, 3.5), Vector3(-29.5, 0.5, -2.5)) # cow, donkey, rabbit, cat
	for kind: String in world.buildings:
		var b: Building = world.buildings[kind]
		var out := b.entrance(false)
		var dir := (out - b.to_global(Vector3(b.door_x, 0, b.door_z))).normalized()
		await _shot("in_%s" % kind, b.to_global(b.at(0.0, b.depth() - 0.5)), b.to_global(b.at(0.0, 0.2, 1.1)))
		for f: Node in b.interior_root.find_children("*", "MeshInstance3D", true, false):
			if f.has_meta("wanted_face"): # wanted board with its printed portraits
				var fp: Vector3 = (f as Node3D).global_position
				var stand := fp + (f as Node3D).global_transform.basis.z * 1.3
				stand.y = fp.y - 1.55 # player feet on the floor in front of the board
				await _shot("in_%s_wanted" % kind, stand, fp + Vector3(0, -0.1, 0))
				break
		await _shot("door_%s" % kind, out + dir * 4.0 + Vector3(0, -out.y, 0), b.to_global(Vector3(b.door_x, 1.6, b.door_z)))
	await _cast()
	await _life()
	await _services()
	await _raid()
	await _tonic()
	await _tornado()
	await _robbery()
	var c: Customer = world.customers.get_child(0) if world.customers.get_child_count() > 0 else null
	if c:
		var f := c.global_position + c.global_transform.basis.z * -1.6
		await _shot("06_customer", Vector3(f.x, 0, f.z), c.global_position + Vector3(0, 1.5, 0))
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _blue_hour(play: bool) -> void:
	_capture_blue_hour = not play
	OUT = "res://docs/look/blue_hour/"
	if not play:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Game.reset_new_game()
	Game.forced_hour = 20.25
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	world.story.enabled = false
	await _wait(0.5)
	Game.open_saloon()
	Game.clock_hold = true
	world.day_night.update_now()
	world._trouble_sent = true
	world._spawn_timer = 60.0
	var guest := world.spawn_customer("traveler")
	guest.data = guest.data.duplicate()
	guest.data.drink = "cactus_fizz"
	Engine.time_scale = 4.0
	for i in 200:
		if guest.state == Customer.State.ORDERING:
			break
		await _wait(0.05)
	Engine.time_scale = 1.0
	if guest.state != Customer.State.ORDERING:
		push_error("Blue-hour guest could not reach a table.")
		get_tree().quit(1)
		return
	var p := world.player
	p.set_held("cactus_fizz")
	var at := guest.global_position - guest.basis.z * 1.1 + Vector3(0, 0, 0.95)
	var toward := guest.global_position + Vector3(0, 1.2, 0)
	if play:
		_aim_player(at, toward)
		return
	await _shot("counter", Vector3(-2.2, 0, -9.4), Vector3(-4.15, 1.35, -3.2))
	_aim_player(at, toward)
	await _wait(0.3)
	await _blue_hour_frame("cactus_fizz")
	guest.serve(p)
	await _wait(guest._first_sip_left + 0.9)
	await _blue_hour_frame("first_sip_reaction")
	get_tree().quit()


func _input(_event: InputEvent) -> void:
	if _capture_blue_hour:
		get_viewport().set_input_as_handled()


func _blue_hour_frame(name: String) -> void:
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	if result == OK:
		print("SHOT ", name)
	else:
		push_error("Blue-hour capture failed: %s" % error_string(result))


func _shot(name: String, pos: Vector3, look: Vector3) -> void:
	_aim_player(pos, look)
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("SHOT ", name)
	await _perf(name)


func _ride_arm() -> void:
	Game.forced_hour = 17.8
	var p := world.player
	_aim_player(Town.at(Vector3(-20, 0, 8)), Town.at(Vector3(20, 1.8, 8)))
	p.mount_horse(world.horse)
	for tag: String in ["trot", "gallop"]:
		var v := Horse.TROT if tag == "trot" else Horse.GALLOP
		_aim_player(Town.at(Vector3(-20, 0, 8)), Town.at(Vector3(20, 1.2, 8)))
		p.camera.rotation.x = -0.12
		p.set_physics_process(false)
		for i in 40: # drive the arm and the gait without moving the body
			p.velocity = p.transform.basis * Vector3(0, 0, -v)
			p._ride_arm.step(1.0 / 60.0, RideArm.wants(p), world.horse._phase)
			await get_tree().process_frame
		p.camera.position.y = Player.RIDE_EYE
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "ride_arm_%s.png" % tag))
		print("SHOT ride_arm_", tag)
	p.set_physics_process(true)


func _aim_player(pos: Vector3, look: Vector3) -> void:
	var p := world.player
	p.global_position = pos + Vector3(0, 0.05, 0)
	var eye := pos + Vector3(0, 1.6, 0)
	var d := look - eye
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


## docs/look/buildings/<name>.png: every Building of the town from its front 3/4, at noon.
## The chapel (owner's concept sheet): front, 3/4, side, back, nave towards the altar and towards the door.
func _church() -> void:
	OUT = "res://docs/look/buildings/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Game.forced_hour = 11.5
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	world.sim.set_doors_locked(false)
	await _wait(1.0)
	var ch: Building = world.buildings["church"]
	await _cam_shot("church_front", ch.to_global(Vector3(0, 4.5, -19)), ch.to_global(Vector3(0, 6.0, 0)))
	await _cam_shot("church_34", ch.to_global(Vector3(-13, 6.5, -15)), ch.to_global(Vector3(0, 5.0, 0)))
	await _cam_shot("church_side", ch.to_global(Vector3(-20, 4.5, 1.5)), ch.to_global(Vector3(0, 5.0, 1.5)))
	await _cam_shot("church_back", ch.to_global(Vector3(7, 5.0, 19)), ch.to_global(Vector3(0, 5.0, 2)))
	await _shot("church_in", ch.to_global(ch.at(0.4, ch.depth() - 0.5)), ch.to_global(ch.at(0.0, 0.0, 1.9)))
	await _shot("church_in_door", ch.to_global(ch.at(0.0, 2.2)), ch.to_global(ch.at(0.0, ch.depth(), 2.6)))
	await _shot("church_in_side", ch.to_global(ch.at(-1.0, 5.0)), ch.to_global(ch.at(3.9, 2.4, 2.4)))


func _buildings() -> void:
	OUT = "res://docs/look/buildings/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Game.forced_hour = 11.5
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	await _wait(1.0)
	var seen := {}
	for b: Node in world.level.get_children():
		if not b is Building:
			continue
		var box := AABB()
		var inv: Transform3D = (b as Node3D).global_transform.affine_inverse()
		for mi: MeshInstance3D in b.get_child(0).find_children("*", "MeshInstance3D", true, false):
			var bb := inv * mi.global_transform * mi.get_aabb()
			box = bb if box.size == Vector3.ZERO else box.merge(bb)
		var r := box.size.length()
		var c: Vector3 = b.to_global(box.get_center())
		var eye: Vector3 = b.to_global(box.get_center() + Vector3(r * 0.55, r * 0.25, -r * 0.8))
		var tag := String(b.name).to_snake_case().trim_prefix("@").get_slice("@", 0)
		if seen.has(tag):
			tag += "_2"
		seen[tag] = true
		await _cam_shot(tag, eye, c)
	await _cam_shot("saloon", Vector3(9, 4, 13), Vector3(0, 3, 0))
	await _cam_shot("saloon_front", Vector3(0, 3.2, 13.5), Vector3(0, 5.6, 0)) # the two-storey exterior (owner concept)
	await _cam_shot("saloon_34", Vector3(-9.5, 3.5, 12.5), Vector3(0, 4.8, -3))
	await _cam_shot("saloon_back", Vector3(10, 6.0, -30), Vector3(0, 4.5, -8))
	await _cam_shot("saloon_in", Vector3(4.6, 1.7, -1.2), Vector3(-2.5, 1.6, -9.0))
	if world.ui is CanvasLayer:
		(world.ui as CanvasLayer).visible = true
	for kind: String in ["stable", "general_store", "offices", "station"]: # interiors whose shell changed
		var b: Building = world.buildings[kind]
		await _shot("in_%s" % kind, b.to_global(b.at(0.0, b.depth() - 0.5)), b.to_global(b.at(0.0, 0.2, 1.1)))
	var gz: Building = world.buildings["offices"] # the Gazette: front, as on the concept sheet
	if world.ui is CanvasLayer:
		(world.ui as CanvasLayer).visible = false
	await _cam_shot("gazette_front", gz.to_global(Vector3(0, 3.2, -14)), gz.to_global(Vector3(0, 3.0, 0)))
	await _cam_shot("gazette_34", gz.to_global(Vector3(-9, 4.0, -9)), gz.to_global(Vector3(0, 2.8, 0)))
	var st: Building = world.buildings["stable"] # the stable, as on its concept sheet
	await _cam_shot("stable_front", st.to_global(Vector3(0, 2.6, -11)), st.to_global(Vector3(0, 2.6, 0)))
	await _cam_shot("stable_34", st.to_global(Vector3(-10, 4.5, -10)), st.to_global(Vector3(0, 2.4, 0)))
	var rs: Building = world.buildings["ranch_stable"] # the ranch stables, as on their concept sheet
	await _cam_shot("ranch_front", rs.to_global(Vector3(3, 2.8, -12)), rs.to_global(Vector3(0, 3.0, 0)))
	await _shot("ranch_in", rs.to_global(rs.at(-1.2, rs.depth() - 0.4)), rs.to_global(rs.at(0.8, 0.0, 1.0)))
	await _shot("ranch_in_back", rs.to_global(rs.at(-0.6, 1.2)), rs.to_global(rs.at(1.2, rs.depth(), 0.9)))
	await _shot("ranch_near", rs.to_global(Vector3(2.5, 0, -7.5)), rs.to_global(Vector3(2.0, 1.6, 0)))
	var dp: Building = world.buildings["station"] # the Dusty Spur station, as on its concept sheet
	await _cam_shot("station_front", dp.to_global(Vector3(0, 4.2, -10.5)), dp.to_global(Vector3(0, 3.4, 0)))
	await _cam_shot("station_34", dp.to_global(Vector3(9, 4.0, -9)), dp.to_global(Vector3(0, 3.0, 0)))
	await _cam_shot("station_back", dp.to_global(Vector3(-4, 3.0, 10)), dp.to_global(Vector3(0, 2.6, 0)))
	var sh: Building = world.buildings["sheriff"] # the sheriff's office, as on its concept sheet
	await _cam_shot("sheriff_front", sh.to_global(Vector3(0, 2.8, -12)), sh.to_global(Vector3(0, 3.0, 0)))
	await _cam_shot("sheriff_34", sh.to_global(Vector3(-9, 4.5, -9)), sh.to_global(Vector3(0, 2.6, 0)))
	await _shot("sheriff_in", sh.to_global(sh.at(0.9, sh.depth() - 0.35)), sh.to_global(sh.at(-0.5, 0.0, 1.0)))
	await _shot("sheriff_in_door", sh.to_global(sh.at(-0.9, 2.4)), sh.to_global(sh.at(sh.half_width(), sh.depth(), 0.9)))
	await _cam_shot("gazette_in", gz.to_global(gz.at(1.6, gz.depth() - 0.4, 1.7)), gz.to_global(gz.at(-1.0, 0.3, 1.0)))
	var gs: Building = world.buildings["general_store"] # the general store, as on its concept sheet
	await _cam_shot("general_store_front", gs.to_global(Vector3(0.5, 3.0, -13)), gs.to_global(Vector3(0.5, 3.2, 0)))
	await _cam_shot("general_store_34", gs.to_global(Vector3(9, 4.5, -9)), gs.to_global(Vector3(0, 2.6, 0)))
	await _cam_shot("general_store_back", gs.to_global(Vector3(-8, 4.0, 10)), gs.to_global(Vector3(0, 2.6, 0)))
	await _cam_shot("general_store_in", gs.to_global(gs.at(-1.6, gs.depth() - 0.3, 1.7)), gs.to_global(gs.at(0.8, 0.0, 1.0)))
	var po: Building = world.buildings["post_office"] # the post office, as on its concept sheet
	await _cam_shot("post_office_front", po.to_global(Vector3(0, 3.0, -13)), po.to_global(Vector3(0, 3.2, 0)))
	await _cam_shot("post_office_34", po.to_global(Vector3(-9, 4.5, -9)), po.to_global(Vector3(0, 2.6, 0)))
	await _cam_shot("post_office_in", po.to_global(po.at(1.2, po.depth() - 0.3, 1.7)), po.to_global(po.at(-0.6, 0.0, 1.0)))
	await _cam_shot("post_office_in_tel", po.to_global(po.at(0.8, 1.6, 1.6)), po.to_global(po.at(-po.half_width(), 3.6, 0.9)))
	var ut: Building = world.buildings["undertaker"] # the undertaker, as on its concept sheet
	await _cam_shot("undertaker_front", ut.to_global(Vector3(0, 3.0, -12.5)), ut.to_global(Vector3(0, 3.2, 0)))
	await _cam_shot("undertaker_34", ut.to_global(Vector3(-9, 4.5, -9)), ut.to_global(Vector3(0, 2.6, 0)))
	await _cam_shot("undertaker_back", ut.to_global(Vector3(8, 4.0, 10)), ut.to_global(Vector3(0, 2.6, 0)))
	await _cam_shot("undertaker_in", ut.to_global(ut.at(-0.4, ut.depth() - 0.3, 1.7)), ut.to_global(ut.at(0.3, 0.0, 1.0)))
	await _cam_shot("undertaker_in_side", ut.to_global(ut.at(-2.0, 3.3, 1.6)), ut.to_global(ut.at(ut.half_width(), 1.2, 1.0)))


func _fair() -> void:
	OUT = "res://docs/look/fair/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Game.day = 30
	Game.set_story_flag("sheriff_visit") # day 1's last call would play the sheriff's scene
	Game.story.fair_day = Game.day
	Game.event = "fair"
	Game.phase = Game.Phase.OPEN
	world.story.sync_fair()
	await _wait(1.5)
	await _shot("fair_street", Town.at(Vector3(-20, 0, 8)) + Vector3(0, 1.0, 0), Town.at(Vector3(10, 1.5, 8)))
	await _shot("fair_saloon", Town.at(Vector3(0, 0, 12)), Town.at(Vector3(2, 1.6, 6)))
	await _shot("fair_governor", Town.at(Fair.PODIUM) + Vector3(-1.5, 0.4, 4.0), Town.at(Fair.PODIUM) + Vector3(0, 1.9, 0))
	Game.last_call()
	await _wait(1.0)
	var sw: Node3D = world.story.fair.switch_node if world.story.fair else null
	print("SHOT DBG switch ", sw != null)
	if sw == null:
		return
	await _shot("fair_switch", sw.global_position + Vector3(2.5, 0, -4.5), sw.global_position + Vector3(0, 1.0, 0))
	var crash := OS.get_environment("FAIR_CRASH") == "1"
	world.story.fair_done(not crash)
	for t: float in [2.0, 4.5, 8.0]: # the train coming, the outcome, the Governor and the town (seconds in)
		await _wait(t - {2.0: 0.0, 4.5: 2.0, 8.0: 4.5}[t])
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "fair_cs_%s_%d.png" % ["crash" if crash else "trough", int(t)]))
	await _wait(5.0)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "fair_confront.png"))
	print("SHOT fair_cs done")


## Same viewpoints in both layouts: eye and target are design positions (Town.at); the aerial
## cameras are fixed world cameras so the two boards compare the town's footprint.
func _town() -> void:
	OUT = "res://docs/look/town/%s/" % ("before" if Town.compact() else "after")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Game.forced_hour = 16.5
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	await _wait(1.0)
	var views := [["street_west", Vector3(-15, 0, 6), Vector3(8, 2, 12)], ["street_east", Vector3(-30, 0, 8), Vector3(10, 3, 9)],
		["north_row", Vector3(6, 0, 4), Vector3(-10, 3, 16)], ["saloon", Vector3(4, 0, 10.5), Vector3(0, 3.5, 0)],
		["church", Vector3(10, 0, 8), Vector3(46, 4, 8)], ["alley", Vector3(-13.5, 0, 9), Vector3(-13.5, 2, 30)],
		["behind", Vector3(-10, 0, -12), Vector3(-30, 2, -14)], ["station", Vector3(-4, 0, 22.5), Vector3(-6, 2.5, 30)]]
	for v: Array in views:
		await _shot(v[0], Town.at(v[1]), Town.at(v[2]))
	await _cam_shot("aerial", Vector3(12, 105, 14.01), Vector3(12, 0, 14))
	await _cam_shot("aerial_oblique", Vector3(10, 70, -70), Vector3(10, 0, 16))


func _upstairs() -> void:
	OUT = "res://docs/look/upstairs/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	for h: float in [13.0, 21.5]:
		Game.forced_hour = h
		await _wait(1.0)
		var tag := "day" if h < 18.0 else "night"
		await _shot("hall_stair_" + tag, Vector3(-2.5, 0, -1.2), Vector3(4.5, 3.0, -9.0))
		await _shot("hall_gallery_" + tag, Vector3(3.0, 0, -1.0), Vector3(-2.0, 4.6, -11.0))
		await _shot("from_gallery_" + tag, Vector3(-5.2, 4.25, -3.6), Vector3(2.0, 0.5, -8.0))
		await _shot("trusses_" + tag, Vector3(-1.0, 4.25, -11.0), Vector3(1.0, 8.5, -4.0))
	Game.forced_hour = 21.5
	await _shot("stair_top", Vector3(2.0, 4.25, -11.2), Vector3(5.0, 2.5, -6.0))
	await _shot("owner_room", Vector3(-3.7, 4.25, -12.4), Vector3(-4.5, 4.6, -15.5))
	await _shot("room1", Vector3(0.3, 4.25, -12.4), Vector3(-0.5, 4.6, -15.5))
	await _shot("room3", Vector3(1.9, 4.25, -0.8), Vector3(5.5, 4.6, -2.5))
	await _shot("landing_balcony_door", Vector3(-1.0, 4.25, -2.6), Vector3(0.0, 5.3, 0.5))
	Game.forced_hour = 17.5
	await _shot("balcony", Vector3(-3.0, 4.2, 1.6), Vector3(6.0, 3.0, 10.0))
	await _cam_shot("facade", Vector3(-9, 4.0, 16), Vector3(0, 4.5, 0))


## LOT 5: the routes the audit walked (design coordinates through Town.at), then the Fair evening street.
func _circulation() -> void:
	OUT = "res://docs/look/circulation/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Game.forced_hour = 16.5
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	await _wait(1.0)
	var views := [["to_ranch", Vector3(-12, 0, 4.5), Vector3(-30, 1.5, -14)], ["ranch_yard", Vector3(-24, 0, -6), Vector3(-30, 2, -16)],
		["to_stable_alley", Vector3(14.5, 0, 14), Vector3(16, 2, 26)], ["stable_front", Vector3(14, 0, 24), Vector3(14, 2, 30.6)],
		["to_station", Vector3(-4, 0, 12), Vector3(-6, 2, 29.6)], ["street_eye", Vector3(-25, 0, 8), Vector3(25, 1.6, 8)]]
	for v: Array in views:
		await _shot(v[0], Town.at(v[1]), Town.at(v[2]))
	await _cam_shot("aerial", Vector3(12, 120, 14.01), Vector3(12, 0, 14))
	Game.day = 30
	Game.story.fair_day = 30
	Game.event = "fair"
	world.story.sync_fair()
	await _wait(1.5)
	await _shot("fair_street_eye", Town.at(Vector3(-28, 0, 8)), Town.at(Vector3(10, 1.6, 7)))
	await _shot("fair_saloon_door", Town.at(Vector3(8, 0, 9)), Town.at(Vector3(0, 1.4, 5)))
	await _cam_shot("fair_aerial", Town.at(Vector3(-4, 45, -6)), Town.at(Vector3(-4, 0, 8)))


func _cam_shot(name: String, pos: Vector3, look: Vector3) -> void:
	var cam := Camera3D.new()
	cam.fov = 60.0
	cam.far = 1000.0
	add_child(cam)
	cam.look_at_from_position(pos, look)
	cam.make_current()
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("SHOT ", name)
	world.player.camera.make_current()
	cam.queue_free()


## One PERF line per shot; tools/capture.ps1 keeps them (docs/PERFORMANCE.md). Frame time is the
## mean over 60 rendered frames at the shot's viewpoint (1600x900, vsync off, same scene each run).
func _perf(name: String) -> void:
	var t0 := Time.get_ticks_usec()
	for i in 60:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - t0) / 60000.0
	print("PERF %-18s ms %5.2f  fps %5.0f  draws %5d  prims %7d  objs %5d  vram %4.0f MB  static %4.0f MB" % [name,
		ms, 1000.0 / ms,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])


## Town life: the same viewpoints through the day, the train, residents, benches, dialogue.
func _life() -> void:
	Game.forced_hour = 7.0
	for pair: Array in [["11_dawn", 6.8], ["12_noon", 12.3], ["13_sunset", 17.9], ["14_dusk", 19.7], ["15_night", 21.8]]:
		Game.forced_hour = pair[1]
		world.day_night.update_now()
		if pair[0] == "13_sunset":
			FX.burst(get_tree(), "dust", Vector3(-8, 0.3, 8))
			FX.burst(get_tree(), "sparkle", Vector3(-6, 1.5, 8))
			FX.burst(get_tree(), "steam", Vector3(-7, 1.0, 9))
		await _shot(pair[0], Vector3(-15, 0, 6), Vector3(8, 2, 12))
		await _shot(pair[0] + "_saloon", Vector3(4, 0, 10.5), Vector3(0, 3.0, 0))
	Game.forced_hour = 21.8
	await _shot("15_night_bar", Vector3(-0.5, 0, -2.5), Vector3(-4.5, 1.2, -6.5))
	Game.forced_hour = 12.4
	await _shot("16_train", Vector3(-30, 0, 33.5), Vector3(0, 2.5, 37))
	Game.forced_hour = 10.0
	Engine.time_scale = 6.0
	await _wait(14.0)
	Engine.time_scale = 1.0
	await _shot("17_town_morning", Vector3(-20, 0, 6), Vector3(8, 1.5, 9))
	await _shot("17_town_morning_b", Vector3(20, 0, 6.5), Vector3(-6, 1.5, 9))
	Game.forced_hour = 12.4
	Engine.time_scale = 6.0
	await _wait(8.0)
	Engine.time_scale = 1.0
	for r: Resident in world.sim.residents:
		if not r.at_home and r.seat.is_empty() == false:
			await _shot("18_bench", r.global_position + Vector3(2.0, 0, 3.0), r.global_position + Vector3(0, 1.0, 0))
			break
	var talker: Resident = null
	for r: Resident in world.sim.residents:
		if r.data.id == "amos":
			talker = r
	world.player.global_position = Vector3(0, 0.05, 5)
	world.ui.open_dialogue(talker, func() -> void: pass)
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "19_dialogue_sheriff.png"))
	world.ui.close_modal()
	var p2 := world.sim.residents[6]
	world.ui.open_dialogue(p2, func() -> void: pass)
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "19_dialogue_hotelier.png"))
	world.ui.close_modal()
	Game.forced_hour = -1.0


## Counter UIs (store tabs, bar menu, bank, post, station, sheriff).
func _services() -> void:
	Game.forced_hour = 12.0
	Game.money = 480
	Game.reputation = 2.4
	Game.pantry = {"wheat": 8, "hops": 8, "mint": 4, "lime": 4, "sugar": 3}
	Game.inventory = {"beer_classic": 3, "beer_wheat": 5}
	Game.xp = 260
	Game.collection = {"cactus_fizz": 4, "beer_classic": 2, "whiskey_cowboy": 1, "cocktail_mint": 1}
	Game.brewing = {"beer_frost": 6.0}
	world.player.global_position = Vector3(0, 0.05, 5)
	Game.story = {"signatures": ["ambrose"], "evidence": [], "flags": {"bessie": true, "inspection": true}, "payments": [Story.Pay.PAID, Story.Pay.PENDING, Story.Pay.PENDING]}
	var day := Game.day
	Game.day = 12
	Journal.open(world.ui)
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "42_journal.png"))
	print("SHOT 42_journal")
	world.ui.close_modal()
	Game.day = day
	for shot: Array in [["20_store_ing", "general_store", "ing"], ["21_store_drinks", "general_store", "drinks"], ["21_store_furniture", "general_store", "furniture"], ["22_bar_menu", "bar", ""],
			["23_bank", "bank", ""], ["24_post", "post", ""], ["25_station", "station", ""], ["26_sheriff", "sheriff", ""], ["27_inventory", "inventory", ""], ["29_progress", "progress", ""]]:
		Services.open(world.ui, shot[1], shot[2])
		await _wait(0.4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + shot[0] + ".png"))
		print("SHOT ", shot[0])
		world.ui.close_modal()
	var gz := CharacterVisual.make("cowboy", 11)
	world.add_child(gz)
	gz.global_position = Vector3(-8, 0, 8)
	gz.rotation.y = -PI / 2 # body faces +x, the player stands to the south
	await _shot("35_gaze", Vector3(-8, 0, 10.6), Vector3(-8, 1.6, 8))
	gz.queue_free()
	Game.furniture = {}
	for id in Furniture.ITEMS:
		Game.furniture[id] = 1
	var spots := {"cactus": [Vector3(5.4, 0, -2.4), PI / 2], "barrel": [Vector3(-5.5, 0, -1.2), 0.0], "candles": [Vector3(-4.8, 0, -14.8), 0.0],
		"hat_rack": [Vector3(-5.4, 0, -3.2), -PI / 2], "bookcase": [Vector3(4.2, 0, -15.5), PI], "rug": [Vector3(0.0, 0.008, -3.2), 0.0], "bench": [Vector3(5.5, 0, -11.2), PI / 2],
		"trunk": [Vector3(-5.3, 0, -9.0), -PI / 2], "hay": [Vector3(2.4, 0, -15.4), PI], "spittoon": [Vector3(-0.6, 0, -1.0), 0.0],
		"clock": [Vector3(-5.84, 2.0, -6.0), -PI / 2], "mirror": [Vector3(-5.84, 1.9, -8.0), -PI / 2], "longhorn": [Vector3(-3.0, 2.6, -15.83), 0.0], "frame": [Vector3(5.84, 1.9, -5.0), PI / 2], "poster": [Vector3(-1.0, 1.7, -0.17), 0.0]}
	var mat := 0
	for id: String in spots:
		Game.place_item(id, spots[id][0], spots[id][1], mat % 4)
		mat += 1
	await world.rebake()
	world.player.global_position = Vector3(0, 0.05, -6)
	world.player.rotation.y = 0.0
	world.player.camera.rotation.x = -0.15
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "32_layout_back.png"))
	world.player.global_position = Vector3(-1, 0.05, -7)
	world.player.rotation.y = -PI / 2
	await _wait(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "33_layout_right.png"))
	# Asset Forge V2 pieces in the same room
	for e: Dictionary in Game.placed.duplicate():
		Game.remove_placed(e.id)
	var v2 := {"armchair": [Vector3(-5.2, 0, -4.6), -PI / 2], "rocking_chair": [Vector3(-5.0, 0, -6.6), -PI / 2],
		"china_cabinet": [Vector3(-5.5, 0, -11.6), -PI / 2], "service_hutch": [Vector3(5.45, 0, -8.6), PI / 2],
		"bottle_shelving": [Vector3(5.5, 0, -13.4), PI / 2], "potted_succulent": [Vector3(5.3, 0, -1.4), 0.0],
		"floor_planter": [Vector3(-5.3, 0, -1.2), 0.0], "oval_rug": [Vector3(0.0, 0.008, -8.6), 0.0],
		"reading_lamp": [Vector3(-5.3, 0, -13.9), 0.0], "storage_chest": [Vector3(2.2, 0, -15.3), PI],
		"wall_mirror_oval": [Vector3(-5.84, 1.9, -9.2), -PI / 2], "notice_board": [Vector3(5.84, 1.8, -11.0), PI / 2],
		"wall_clock_sunburst": [Vector3(-1.4, 2.4, -15.83), 0.0], "saloon_sign_shield": [Vector3(1.4, 2.4, -15.83), 0.0],
		"hanging_shelf": [Vector3(5.84, 1.6, -4.2), PI / 2]}
	for id: String in v2:
		Game.place_item(id, v2[id][0], v2[id][1], 0)
	await world.rebake()
	for v: Array in [["32b_layout_v2_back", Vector3(0, 0.05, -4), 0.0, -0.12], ["33b_layout_v2_left", Vector3(1.5, 0.05, -8), PI / 2, -0.12],
			["33c_layout_v2_right", Vector3(-1.5, 0.05, -9), -PI / 2, -0.12]]:
		world.player.global_position = v[1]
		world.player.rotation.y = v[2]
		world.player.camera.rotation.x = v[3]
		await _wait(0.5)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + v[0] + ".png"))
		print("SHOT ", v[0])
	Game.furniture.cactus = 2
	world.player.global_position = Vector3(0, 0.05, -2.5)
	world.player.rotation.y = 0.5
	world.player.camera.rotation.x = -0.45
	world.build.enter()
	world.build.item = "cactus"
	world.build._make_ghost()
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "34_build_mode.png"))
	world.build.exit()
	world.player.rotation.y = 0
	world.player.camera.rotation.x = 0
	world.player.global_position = Vector3(0, 0.05, 5)
	Minigames.open(world.ui, "dominoes")
	await _wait(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "36_dominoes.png"))
	world.ui.close_modal()
	Minigames.open(world.ui, "memory")
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "30_memory.png"))
	world.ui.close_modal()
	Minigames.open(world.ui, "darts")
	await _wait(0.9)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "31_darts.png"))
	world.ui.close_modal()
	world.ui.open_map()
	await _wait(0.4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "28_map.png"))
	print("SHOT 28_map")
	world.ui.close_modal()
	await _ui_extra()
	Game.forced_hour = -1.0


func _png(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("SHOT " + name)


## V0.7 screens: pause, settings tabs, day summary, incident, ledger, loading card.
func _ui_extra() -> void:
	world.ui.open_pause()
	await _wait(0.4)
	await _png("37_pause")
	for tab: String in ["controls", "audio", "display"]:
		var sp := SettingsPanel.new()
		sp._tab = tab
		world.ui._modal.add_child(sp)
		await _wait(0.3)
		await _png("38_settings_" + tab)
		sp._close()
	world.ui.close_modal()
	world.ui.open_ledger()
	await _wait(0.4)
	await _png("39_ledger")
	world.ui.close_modal()
	world.ui._open_summary({"day": 3, "customers": 14, "served": 12, "revenue": 96, "tips": 18, "bonus": 30, "expenses": 24, "wages": 0,
		"profit": 120, "satisfaction": 0.82, "rep_start": 2.0, "reputation": 2.4, "incidents": 1, "goals": Game.day_goals()})
	await _wait(0.5)
	await _png("40_summary")
	world.ui._modal_kind = ""
	world.ui.close_modal()
	await LoadingScreen.open(get_tree(), "saloon_night", "LOAD_TITLE")
	LoadingScreen.step(0.6)
	await _png("41_loading")
	LoadingScreen.done()


## Character sheets: every archetype in a row (3 variants each), then every pose.
const STAGE := Vector3(400, 0, 400) # empty spot far from the town

func _stage() -> Node3D:
	var n := Node3D.new()
	n.position = STAGE
	world.add_child(n)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.mesh = PlaneMesh.new()
	(floor_mesh.mesh as PlaneMesh).size = Vector2(80, 40)
	floor_mesh.position = Vector3(-8, 0, 20)
	n.add_child(floor_mesh)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(80, 1, 40)
	cs.position = Vector3(-8, -0.5, 20)
	body.add_child(cs)
	n.add_child(body)
	return n


func _cast() -> void:
	var row := _stage()
	var ids := Archetypes.TYPES.keys()
	for i in ids.size():
		for k in 2:
			var v := CharacterVisual.make(ids[i], 100 + k * 17 + i)
			v.position = Vector3(-20.0 + i * 1.1 + k * 0.0, 0, 22.0 - k * 1.2)
			v.rotation.y = 0.0 if k == 0 else 0.35 # front faces -Z
			row.add_child(v)
	var mid := -20.0 + ids.size() * 0.55
	await _shot("09_cast_front", STAGE + Vector3(mid, 1.2, 16.5), STAGE + Vector3(mid, 1.0, 22.0))
	await _shot("09_cast_close_a", STAGE + Vector3(-17.0, 1.5, 19.6), STAGE + Vector3(-17.0, 1.35, 22.0))
	await _shot("09_cast_close_b", STAGE + Vector3(-10.5, 1.5, 19.6), STAGE + Vector3(-10.5, 1.35, 22.0))
	row.queue_free()
	var poses := _stage()
	var n := CharacterVisual.Pose.size()
	for i in n:
		var v := CharacterVisual.make("cowboy" if i % 2 == 0 else "banker", 7 + i)
		v.position = Vector3(-20.0 + i * 1.2, 0, 22.0)
		poses.add_child(v)
		v.pose = i as CharacterVisual.Pose
		v.walk_speed = 1.5
	await _wait(0.9)
	await _shot("10_poses", STAGE + Vector3(-20.0 + n * 0.6, 1.2, 16.0), STAGE + Vector3(-20.0 + n * 0.6, 1.0, 22.0))
	poses.queue_free()


## Monday raid (slice 3): the gang at the saloon doors, one on his coffee break, one roped.
func _raid() -> void:
	Game.forced_hour = 15.2
	Game.day = 14
	var r := world.story.start_raid(false)
	for x: Raid.Raider in r.raiders:
		if x.tw:
			x.tw.kill()
		x.global_position = x.spot
		StoryDirector._face(x, Vector3(-4, 0, 9.5))
		x.visual.pose = CharacterVisual.Pose.ANGRY
	world.player.set_held("beer_classic")
	r.serve(r.raiders[1], world.player)
	r.rope(r.raiders[2])
	await _shot("43_raid", Vector3(-4, 0, 9.5), Vector3(0, 1.2, 3.8))
	r.queue_free()


## Dr Quackenbush's tonic (slice 4): green customers in the saloon, then his offer behind the stable.
func _tonic() -> void:
	Game.forced_hour = 19.0
	Game.story.merge({"tonic": Story.Tonic.DONE, "tonic_path": "accept", "tonic_day": Game.day}, true) # the 70 % spike, for the picture
	for c: Node in world.customers.get_children():
		c.queue_free()
	await _wait(0.2)
	for i in 6:
		world.spawn_customer("traveler")
	Engine.time_scale = 6.0
	await _wait(6.0)
	Engine.time_scale = 1.0
	await _shot("44_tonic_green", Vector3(3.5, 0, -2.5), Vector3(-1, 1.2, -9))
	Game.story.merge({"tonic": Story.Tonic.SYMPTOMS, "tonic_path": ""}, true)
	world.story.sync_tonic()
	world.player.set_held("sarsaparilla")
	await _shot("45_tonic_crate", StoryDirector.TONIC_CRATE + Vector3(-3.5, 0, -0.5), StoryDirector.TONIC_CRATE + Vector3(0, 0.9, 0))
	world.story.inspect_crate()
	await _shot("46_tonic_dilemma", StoryDirector.TONIC_CRATE + Vector3(-3.5, 0, -0.5), StoryDirector.TONIC_CRATE + Vector3(0.6, 1.2, 0))
	world.ui.close_modal()


## ~14 s clip for --write-movie: the end of the build-up, then the funnel crossing the street, the player's view
## turning to follow it (shake, gusts, lightning, flying props).
func _tornado_movie() -> void:
	Game.forced_hour = 15.0
	Game.day = 14
	for c: Node in world.customers.get_children():
		c.queue_free()
	var t := world.story.start_tornado(false)
	Game.event = "tornado"
	t._waited = Tornado.WAIT_MAX
	t.time_left = 3.0
	world.day_night.storm = 0.95
	var p := world.player
	p.global_position = Vector3(9, 0.05, 3.6) # on the porch, just out of the funnel's path
	var el := 0.0 # game time: --write-movie renders at a fixed fps, not in real time
	var started := false
	while el < 14.0:
		el += get_process_delta_time()
		if not started and t.step == Tornado.Step.PASSAGE:
			started = true
			t.pass_t = 6.0
			world.day_night.storm = 1.0
		var d := t.funnel.global_position + Vector3(0, 9, 0) - (p.global_position + Vector3(0, 1.6, 0))
		p.rotation.y = lerp_angle(p.rotation.y, atan2(-d.x, -d.z), 0.08)
		p.camera.rotation.x = lerpf(p.camera.rotation.x, atan2(d.y, Vector2(d.x, d.z).length()) * 0.7, 0.08)
		await get_tree().process_frame


## The tornado (slice 5): prep with the HUD checklist, the build-up on the plain, the funnel in the street (outside
## and from inside the saloon), the aftermath. PERF lines: calm street (48a) vs the peak (48b).
func _tornado() -> void:
	Game.forced_hour = 15.0
	Game.day = 14
	for c: Node in world.customers.get_children():
		c.queue_free()
	await _shot("48a_street_calm", Vector3(12, 0, 9.5), Vector3(-30, 6, 8)) # PERF baseline for the passage
	var t := world.story.start_tornado(false)
	Game.event = "tornado" # after the start: the director must not open a second one with its cinematic
	for i in Story.TORNADO_NAILS:
		t.nail(0)
	t.nail(1)
	t.bring_in(t._barrels[0])
	t.time_left = 74.0
	world.day_night.storm = 0.7
	await _wait(1.5)
	await _shot("47_tornado_prep", Vector3(-0.5, 0, 4.6), Vector3(-4.0, 1.6, 0.2))
	t.time_left = 20.0
	world.day_night.storm = 0.9
	await _wait(1.0)
	await _shot("47b_tornado_buildup", Vector3(-8, 0, 9.0), Vector3(-60, 12, 8))
	t._waited = Tornado.WAIT_MAX
	t.time_left = 0.0
	await _wait(0.1)
	t.pass_t = 7.5
	world.day_night.storm = 1.0
	await _wait(1.8) # the first props are in the air
	t.set_process(false) # freeze the funnel's path for the picture (the FX keep spinning)
	world.player.camera.h_offset = 0.0
	world.player.camera.v_offset = 0.0
	world.player.tilt = 0.0
	await _cam_shot("48_tornado_funnel", Vector3(16, 2.2, 9.5), Vector3(-30, 11, 8))
	t.set_process(true)
	await _shot("48b_tornado_passage", Vector3(12, 0, 9.5), Vector3(-30, 6, 8)) # PERF at the peak
	t.pass_t = 12.0
	await _shot("48c_tornado_inside", Vector3(0.8, 0, -4.5), Vector3(-0.5, 1.6, 6.0))
	while t.step == Tornado.Step.PASSAGE:
		t._process(0.5)
	world.day_night.storm = 0.25
	await _wait(2.5)
	await _cam_shot("49_tornado_after", Vector3(-9, 3.2, 4.5), Vector3(1.5, 3.0, 15))
	t.queue_free()
	world.day_night.storm = 0.0


## The robberies (slice 6): the fake ladies on the platform, the Gentleman and his notebook at the bar, the floured
## robber in the trough.
func _robbery() -> void:
	Game.forced_hour = 15.7 # the 15:30 at the platform
	Game.day = 16
	var t := world.story.start_train_robbery()
	await _wait(1.0)
	t.accuse(t.passengers.filter(func(p: TrainRobbery.Passenger) -> bool: return p.data.fake)[0])
	Game.event = "train_robbery" # the HUD countdown line
	await _cam_shot("50_train_platform", TrainRobbery.PLATFORM + Vector3(5.0, 6.5, -6.0), TrainRobbery.PLATFORM + Vector3(5.0, 0.8, 0.5))
	Game.event = ""
	t.queue_free()
	Game.clock_hold = false
	Game.day = 23
	Game.forced_hour = 9.0
	Game.phase = Game.Phase.PREP # he only scouts in the morning
	for c: Node in world.customers.get_children():
		c.queue_free()
	var b := world.story.start_bank_robbery()
	await _wait(0.5)
	await _shot("51_gentleman_bar", BankRobbery.BAR_SPOT + Vector3(2.4, 0, 1.6), BankRobbery.BAR_SPOT + Vector3(0, 1.4, 0))
	for i in Story.BANK_SLEEP:
		b.serve()
	b.read_notebook()
	await _wait(0.4)
	await _png("52_gentleman_notebook")
	world.ui.close_modal()
	b.place_trap("banana")
	b.place_trap("molasses")
	b.swap_gold()
	Game.phase = Game.Phase.OPEN
	Game.forced_hour = 17.1
	await _wait(1.0)
	b._wait = 0.0
	await _wait(5.0)
	await _shot("53_bank_trough", BankRobbery.TROUGH + Vector3(-3.5, -0.45, 4.0), BankRobbery.TROUGH + Vector3(0, 0.8, 0))
	b.queue_free()
	Game.forced_hour = -1.0


## Slice 7: the barricade and the Tseheyo delegation, the negotiation, Vandermolen at the bar and his golden train,
## a sabotage (the brass band), the election tally on the HUD.
func _act4() -> void:
	for c: Node in world.customers.get_children():
		c.queue_free()
	Game.day = 18
	Game.phase = Game.Phase.PREP
	Game.forced_hour = 9.5
	Game.event = "delegation"
	var del := world.story.start_delegation(false, false)
	await _wait(1.0)
	del._arrive_now(Delegation.STOP)
	await _cam_shot("54_delegation_barricade", Vector3(2.0, 2.6, 13.5), Vector3(9.5, 1.0, 7.0))
	world.ui.open_negotiation(del, [0], true)
	await _wait(0.5)
	await _png("55_negotiation")
	world.ui.close_modal()
	del.queue_free()
	Game.day = 21
	Game.event = "vandermolen"
	Game.forced_hour = 16.5
	var v := world.story.start_vandermolen(false)
	await _wait(0.5)
	await _cam_shot("56_golden_train", Vandermolen.WAIT_SPOT + Vector3(5.0, 2.6, -8.0), Vandermolen.WAIT_SPOT + Vector3(-5.0, 1.4, 0))
	v.enter(false)
	await _wait(0.5)
	await _cam_shot("57_vandermolen_bar", Vandermolen.BAR_SPOT + Vector3(-1.5, 1.75, 1.3), Vandermolen.BAR_SPOT + Vector3(0, 1.55, 0))
	v.queue_free()
	Game.story.flags["vander_refused"] = true
	var d := 22
	while Story.sabotage_kind(d) != "brass":
		d += 1
	Game.day = d
	Game.event = "sabotage"
	Game.phase = Game.Phase.OPEN
	world.story.start_sabotage()
	await _wait(1.0)
	await _shot("58_sabotage_brass", Vector3(3.5, 0, 11.5), Vector3(0, 1.6, 4.5))
	world.story.sabotage.queue_free()
	Game.day = 25
	Game.event = "election"
	Game.votes = [7, 3]
	world.story.sync_act4()
	await _shot("59_election_tally", Vector3(4.5, 0, 9.0), Vector3(1.5, 1.4, 3.0))
	Game.forced_hour = -1.0


## docs/look/mine/: La Mine de Dusty Spur, compared with assets/concepts/ville/mine.png.
func _mine() -> void:
	OUT = "res://docs/look/mine/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	Game.forced_hour = 16.5
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	await _wait(1.0)
	var m := func(p: Vector3) -> Vector3: return Mine.to_world(p)
	await _cam_shot("overview", m.call(Vector3(-4, 16, -30)), m.call(Vector3(-1, 2, -2)))
	await _cam_shot("overview_34", m.call(Vector3(14, 9, -22)), m.call(Vector3(-3, 3, -2)))
	await _cam_shot("headframe", m.call(Vector3(-1, 3.5, -16)), m.call(Vector3(-7, 5.5, -3)))
	await _shot("entrance", m.call(Vector3(1.5, 0, -11)), m.call(Vector3(0, 2.6, 0)))
	await _shot("gallery", m.call(Vector3(-0.6, 0, -0.5)), m.call(Vector3(0, 1.2, 10)))
	await _shot("chamber_vein", m.call(Vector3(-0.9, 0, 8.4)), m.call(Vector3(-1.45, 0.6, 11.75)))
	await _shot("miner", m.call(Vector3(4.2, 0, -5.6)), m.call(Vector3(2.6, 1.5, -2.6)))
	await _shot("path_from_street", Town.at(Vector3(28, 0, 6)), m.call(Vector3(0, 3, -6)))
