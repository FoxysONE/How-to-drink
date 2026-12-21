extends Node
## Headless test suite. Run: tools/run_tests.ps1  (exit code 0 = all green)

var passed := 0
var failed := 0
var _current := ""
var world: SaloonWorld


func check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		printerr("FAIL [%s] %s" % [_current, msg])


func _ready() -> void:
	Game.save_dir = "user://test_saves/" # never the player's saloons
	await get_tree().process_frame
	SaloonLife.enabled = false # random situations stay out of the other tests (test_lot34 drives them by hand)
	var tests := [test_economy, test_catalog, test_reservation_and_trades, test_progression, test_minigames, test_dominoes, test_tutorial, test_layout, test_furniture_catalog, test_animals, test_dialogue, test_settings_and_input, test_upgrades, test_save_load, test_corrupt_save, test_localization,
		test_day_cycle, test_story, test_tonic, test_tornado, test_robberies, test_world_and_nav, test_buildings, test_town_layout, test_town_sim, test_interaction, test_characters, test_duel, test_character_protos, test_head_gaze, test_customer_flow, test_incident, test_audio_director, test_build_mode, test_staff, test_full_day, test_story_world, test_raid_world, test_tonic_world, test_tornado_world, test_robbery_world, test_act4, test_fair, test_fair_world, test_act4_world, test_ui_panels, test_warm_look, test_cutscene_gives_back_pause, test_free_play, test_playtest_tools, test_upstairs, test_town_growth, test_horse, test_money_sinks, test_game_feel, test_step_up, test_playtest_fixes, test_tray_drink_dominoes]
	tests.append(test_mine) # La Mine de Dusty Spur (scripts/world/mine.gd)
	tests.append(test_cellar) # the saloon cellar and card room (scripts/world/saloon_cellar.gd)
	tests.append(test_gunsmith) # the armurerie (scripts/world/gunsmith_interior.gd, scripts/ui/gunsmith_shop.gd)
	tests.append(test_props) # hotbar, broom and floor stains, customers' glasses (tests/test_props.gd)
	tests.append(test_talk_map) # in-world conversation and the drawn town map (tests/test_talk_map.gd)
	tests.append(test_throwing) # darts from the oche, the lasso (tests/test_throwing.gd)
	tests.append(test_art) # snakes, stove flues, tumbleweed roll, wall bands (tests/test_art.gd)
	tests.append(test_feel) # lot 26: setting drinks down, tool switch, contact sounds, reactive props (tests/test_feel.gd)
	tests.append(test_lot34) # darts banter, card room duels, saloon life situations (tests/test_lot34.gd)
	tests.append(test_lot57) # talk camera in small rooms, interruptions, footsteps by surface, ambience zones (tests/test_lot57.gd)
	tests.append(test_lot1) # lasso: bank method, led creatures and walls, rope release; hygiene inspection (tests/test_lot1.gd)
	tests.append(test_lot8) # concept-sheet buildings walked in and lit, no chips, ending illustrations and screen (tests/test_lot8.gd)
	tests.append(test_lot9) # old saves load, new fields round-trip, the playtest quickstart / tp (tests/test_lot9.gd)
	tests.append(test_slap) # the owner's slap and knock-out (tests/test_slap.gd)
	tests.append(test_train) # thirsty window passengers, riding the train (tests/test_train.gd)
	tests.append(test_dart_throw) # free darts in people's mouths (tests/test_dart_throw.gd)
	tests.append(test_smoking) # cigars and cigarettes (tests/test_smoking.gd)
	tests.append(test_garden) # the weed garden, joints, stoned customers (tests/test_garden.gd)
	tests.append(test_coop) # co-op without a network, the arrival on horseback (tests/test_coop.gd)
	tests.append(test_look2)
	tests.append(test_lot10) # skyline, Ultra ground, inventory, co-op intro (tests/test_look2.gd)
	if OS.get_environment("TEST_ONLY") != "": # TEST_ONLY=test_props,test_mine runs just those
		var only := OS.get_environment("TEST_ONLY").split(",")
		tests = tests.filter(func(t: Callable) -> bool: return String(t.get_method()) in only)
	for t: Callable in tests:
		_current = t.get_method()
		print("RUN ", _current)
		await t.call()
	Engine.time_scale = 1.0
	_cleanup_saves()
	print("TESTS: %d passed, %d failed" % [passed, failed])
	Game.request_quit(1 if failed > 0 else 0)


func _cleanup_saves() -> void:
	for ext: String in ["", ".bak", ".tmp"]:
		var p := Game.save_path("test") + ext
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Waits (physics frames) until cond is true; returns whether it became true.
func _until(cond: Callable, max_frames := 4000) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await get_tree().physics_frame
	return cond.call()


# ------------------------------------------------------------------ pure logic
func test_economy() -> void:
	Game.reset_new_game()
	Game.reputation = 3.0 # no catch-up help: the plain weighted roll
	var seen := {}
	var prev := ""
	var repeats := 0
	for d in range(1, 40):
		Game.day = d
		Game.roll_event()
		seen[Game.event] = true
		if Game.event != "" and Game.event == prev:
			repeats += 1
		prev = Game.event
		check(Game.event == "" or tr("EVT_" + Game.event.to_upper()) != "EVT_" + Game.event.to_upper(), "event %s is announced" % Game.event)
	Game.day = 1
	Game.roll_event()
	check(Game.event == "" and repeats == 0 and seen.size() >= 5 and seen.has(""), "events: none on day 1, never twice in a row, ordinary days remain (%d kinds)" % seen.size())
	Game.event = "big_order"
	check(Game.day_goals().size() == 4 and Game.day_goals()[3].bonus == 40, "an exceptional order adds its own goal")
	Game.event = ""
	_test_day_goal_scaling()
	var ins := Game.day_insights({"unhappy": 2, "wrong": 1, "served": 6, "satisfaction": 0.5}, 0)
	check(ins.size() == 3 and ins[0].contains("2") and ins[1].contains("1"), "day summary names its causes, most important first")
	check(Game.day_insights({"served": 1}, 3).size() == 1, "a quiet day still gets one line")
	var ph := Game.phase
	Game.phase = Game.Phase.OPEN
	check(Game.is_rush(18.5) and not Game.is_rush(17.0) and Game.is_rush(22.0), "train rushes at 18:00 and 21:30")
	Game.phase = ph
	Game.reset_new_game()
	check(Game.money == Game.START_MONEY, "start money")
	Game.earn(10, 3)
	check(Game.money == Game.START_MONEY + 13 and Game.stats.revenue == 10 and Game.stats.tips == 3, "earn")
	check(not Game.spend(100000), "cannot overspend")
	check(Game.spend(5) and Game.money == Game.START_MONEY + 8, "spend")
	Game.change_reputation(99.0)
	check(Game.reputation == 5.0, "reputation clamps high")
	Game.change_reputation(-99.0)
	check(Game.reputation == 0.0, "reputation clamps low")


func test_catalog() -> void:
	var ids := Catalog.all_ids()
	check(ids.size() == 45, "45 drinks (3 taps + 40 V13 + Honest Tonic + Treaty Tea)")
	var bad := 0
	for id: String in ids:
		var d := Catalog.get_drink(id)
		if not ResourceLoader.exists(d.icon) or not Catalog.CONTAINERS.has(d.container) or tr(d.name) == d.name:
			bad += 1
		for ing: String in d.recipe:
			if not Catalog.INGREDIENTS.has(ing) or not ResourceLoader.exists(Catalog.ingredient_icon(ing)):
				bad += 1
		if d.sell < d.buy:
			bad += 1
	check(bad == 0, "every drink has icon, glass, name, ingredients, profit (%d bad)" % bad)
	Game.reset_new_game()
	check(Game.stock("cactus_fizz") > 0 and Game.stock("beer_classic") == 0, "taps infinite, shelf empty")
	check(Catalog.orderable("cowboy").size() == 3, "only taps orderable at start")
	check(Game.start_mix("beer_classic") == "", "mix classic with starting pantry")
	check(Game.start_mix("beer_classic") == "MIX_BUSY", "cannot mix twice")
	check(Game.start_mix("whiskey_cowboy") == "LOCK_GENERIC", "spirits need the license")
	Game._process(20.0)
	check(Game.stock("beer_classic") == Catalog.BATCH, "batch lands on the shelf")
	check(Catalog.orderable("miner").has("beer_classic"), "stocked drink becomes orderable")
	check(Game.take_serving("beer_classic") and Game.stock("beer_classic") == Catalog.BATCH - 1, "take one serving")
	Game.money = 1000
	var hops: int = Game.pantry.get("hops", 0)
	check(Game.buy_ingredient("hops") and Game.pantry.hops == hops + Catalog.PACK, "ingredient pack bought")
	check(not Game.buy_container("rocks") or Game.containers.has("rocks"), "container purchase")
	check(not Game.buy_license("spirits"), "license refused below reputation 2")
	Game.reputation = 2.5
	check(Game.buy_license("spirits") and Game.licenses.has("spirits"), "license bought with reputation")
	Game.reputation = 1.6
	var before := Game.money
	check(Game.order_crate("beer_amber") and before - Game.money == Game.crate_price("beer_amber"), "crate ordered")
	Game.train_arrived.emit(0)
	check(Game.parcels.size() == 1 and Game.orders.is_empty(), "crate becomes a parcel on the next train")
	check(Game.collect_parcels() == Game.CRATE and Game.stock("beer_amber") == Game.CRATE, "parcel collected")
	check(Game.deposit(100) and Game.bank == 100 and Game.withdraw(40) and Game.bank == 60, "bank deposit / withdraw")
	check(Game.borrow() and Game.loan == 100 and Game.repay(100) and Game.loan == 0, "loan and repayment")
	Game.save_game("test")
	var snapshot := [Game.money, Game.bank, Game.stock("beer_amber"), Game.licenses.duplicate()]
	Game.reset_new_game()
	check(Game.load_game("test") and [Game.money, Game.bank, Game.stock("beer_amber"), Game.licenses] == snapshot, "economy survives save/load")
	var old := {"version": 1, "money": 77, "day": 3}
	check(Game.from_dict(old) and Game.money == 77 and Game.licenses.is_empty(), "version 1 save still loads")
	check(not Game.from_dict({"version": 2, "inventory": {"nope": 5, "beer_amber": -3}, "bank": -9}) or (Game.stock("beer_amber") == 0 and Game.bank == 0), "bad economy data sanitised")


func test_reservation_and_trades() -> void:
	Game.reset_new_game()
	Game.inventory = {"beer_classic": 1}
	check(Catalog.orderable("miner").has("beer_classic"), "stocked drink orderable")
	Game.reserve("beer_classic", 1)
	check(not Catalog.orderable("miner").has("beer_classic"), "a waiting customer reserves the last serving")
	Game.reserve("beer_classic", -1)
	check(Catalog.orderable("miner").has("beer_classic"), "reservation released")
	Game.money = 100
	check(Game.buy_buff("tonic", Game.TONIC_PRICE) and is_equal_approx(Game.tip_mult(), 1.3), "tonic raises tips")
	check(not Game.buy_buff("tonic", Game.TONIC_PRICE), "tonic once per day")
	check(Game.buy_buff("insured", Game.INSURANCE_PRICE), "insurance bought")
	var m := Game.money
	Game.pay(10)
	check(m - Game.money == 5, "insurance halves damage")
	Game.orders = [{"id": "beer_amber", "qty": 12, "trains": 1}]
	check(Game.courier() and Game.parcels.size() == 1 and Game.orders.is_empty(), "courier delivers crates at once")
	check(Icons.tex("res://assets/ui/map/saloon.png") == Icons.tex("res://assets/ui/map/saloon.png"), "icon cache returns one texture")


func test_progression() -> void:
	Game.reset_new_game()
	check(Game.level() == 1 and Game.skill_points() == 0, "start at level 1")
	var need := Progression.xp_for(1)
	Game.xp = need - 1
	var money := Game.money
	Game.add_xp("serve")
	check(Game.level() == 2 and Game.skill_points() == 1 and Game.money == money + Progression.LEVEL_BONUS_MONEY, "level up pays and gives a point")
	check(Game.spend_skill_point("earnings") and Game.skill("earnings") == 1 and is_equal_approx(Game.skill_mult("earnings"), 1.05), "skill effect")
	check(not Game.spend_skill_point("earnings"), "no point left")
	Game.record_drink("cactus_fizz", true)
	Game.collection = {"a": 1}
	Game.collection = {}
	for id in Catalog.all_ids().slice(0, 12):
		Game.record_drink(id, false)
	check(Game.achievements.has("collector"), "collection achievement unlocked")
	Game.save_game("test")
	var lvl := Game.level()
	Game.reset_new_game()
	check(Game.load_game("test") and Game.level() == lvl and Game.skill("earnings") == 1 and Game.collection.size() >= 10, "progression survives save/load")
	check(Progression.rank_of(1)[2] == "novice" and Progression.rank_of(30)[2] == "legend", "ranks by level")


func test_dominoes() -> void:
	var finished := 0
	for seed_value in range(1, 41): # house vs a naive player: every game must end legally
		var d := Domino.new()
		d.setup(seed_value)
		var total: int = d.boneyard.size() + d.hands[0].size() + d.hands[1].size() + d.chain.size()
		var moves := 0
		while d.winner < 0 and moves < 400:
			moves += 1
			if d.turn == 1:
				d.house_step()
				continue
			var played := false
			for t: Vector2i in d.hands[0]:
				var f := d.fits(t)
				if not f.is_empty():
					d.play(0, t, f[0])
					played = true
					break
			if not played and not d.draw(0):
				d.pass_turn(0)
		if d.winner >= 0 and d.boneyard.size() + d.hands[0].size() + d.hands[1].size() + d.chain.size() == total and d.score() >= 20 and d.score() <= 100:
			finished += 1
	check(finished == 40, "all 40 seeded domino games end with a valid winner and conserved tiles (%d)" % finished)
	var d2 := Domino.new()
	d2.setup(5)
	check(not d2.play(1, d2.hands[1][0], 0), "cannot play out of turn")
	check(Domino.new().score() == 20, "a lost game scores 20")


func test_minigames() -> void:
	Game.reset_new_game()
	var xp := Game.xp
	var money := Game.money
	Game.finish_minigame("darts", 80)
	check(Game.minigame_best.darts == 80 and Game.xp > xp and Game.money == money + 8, "result gives XP, a small prize and a best score")
	Game.finish_minigame("darts", 30)
	check(Game.minigame_best.darts == 80, "best score is kept")
	Game.save_game("test")
	Game.reset_new_game()
	check(Game.load_game("test") and Game.minigame_best.get("darts", 0) == 80, "best score survives save/load")


func test_tutorial() -> void:
	Game.reset_new_game()
	check(Game.tutorial == 0, "new game starts the guide")
	Game.tutorial_event("served")
	check(Game.tutorial == 0, "events out of order are ignored")
	for ev in Game.TUTORIAL:
		Game.tutorial_event(ev)
	check(Game.tutorial == Game.TUTORIAL.size(), "guide completes in order")
	Game.save_game("test")
	Game.reset_new_game()
	Game.load_game("test")
	check(Game.tutorial == Game.TUTORIAL.size(), "finished guide persists")
	check(Game.from_dict({"version": 1, "money": 5}) and Game.tutorial == Game.TUTORIAL.size(), "old saves skip the guide")
	for step in Game.TUTORIAL:
		check(tr("TUT_" + step.to_upper()) != "TUT_" + step.to_upper(), "guide text exists: " + step)


func test_layout() -> void:
	Game.reset_new_game()
	Game.money = 500
	check(Game.free_count("cactus") == 0, "nothing to place at first")
	check(Game.place_item("cactus", Vector3.ZERO, 0.0, 0) == 0, "cannot place furniture you do not own")
	check(Game.buy_furniture("cactus") and Game.buy_furniture("mirror"), "furniture bought")
	var id := Game.place_item("cactus", Vector3(2, 0, -3), 1.0, 2)
	check(id > 0 and Game.comfort() == 2 and Game.free_count("cactus") == 0, "placing adds comfort and uses the stock")
	check(Game.place_item("cactus", Vector3(1, 0, -3), 0.0, 0) == 0, "one cactus cannot be placed twice")
	check(Game.tip_mult() > Game.skill_mult("style"), "comfort raises tips")
	Game.save_game("test")
	Game.reset_new_game()
	check(Game.load_game("test") and Game.placed.size() == 1 and Game.placed[0].rot == 1.0 and Game.placed[0].mat == 2, "free layout survives save/load")
	check(Game.remove_placed(Game.placed[0].id).item == "cactus" and Game.free_count("cactus") == 1, "stored piece returns to the inventory")
	check(Game.from_dict({"version": 2, "furniture": {}, "placed": [{"item": "rug", "x": 0, "z": -3}, {"item": "nope"}]}) and Game.placed.is_empty(), "unowned or unknown pieces are dropped")
	check(Game.from_dict({"version": 2, "furniture": {"cactus": 1}, "layout": {"f1": {"item": "cactus", "turn": 1}, "zz": {"item": "rug"}}}) and Game.placed.size() == 1, "V0.5 slot layouts migrate to free placements")


## Every animal kind loads its model and finds the joints animal.gd animates (4 legs or 2 legs + wings, head).
func test_animals() -> void:
	for k: String in Animal.SPECS:
		var a := Animal.make(k, Vector3(0, 0, 200), Rect2(-1, 199, 2, 2), 1)
		add_child(a)
		var legs: int = a._legs.size()
		check(a._head != null and (legs == 4 or (legs == 2 and (a._wings.size() == 2 or Animal.SPECS[k].get("biped", false)))), "animal %s has its joints (%d legs)" % [k, legs])
		a.free()


## Every catalogue item: model loads, mesh-rendered icon, translated name, declared footprint matches the mesh,
## category known; level locks hold; a V2 piece survives save/load.
func test_furniture_catalog() -> void:
	var bad := []
	for id: String in Furniture.ITEMS:
		var f: Array = Furniture.ITEMS[id]
		var ps := load("res://assets/models/%s.glb" % f[1]) as PackedScene
		if ps == null or not ResourceLoader.exists(Furniture.icon(id)) or tr(f[5]) == f[5] or not Furniture.CATEGORIES.has(Furniture.category(id)):
			bad.append(id)
			continue
		var m := ps.instantiate() as Node3D
		var box := AABB()
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(mi.transform * mi.get_aabb()) if box.size != Vector3.ZERO else mi.transform * mi.get_aabb()
		m.free()
		var size: Vector3 = f[6]
		if f[0] == "floor" and (absf(box.size.x - size.x) > 0.25 + size.x * 0.25 or absf(box.size.y - size.y) > 0.25 + size.y * 0.25):
			bad.append("%s size %s vs %s" % [id, box.size, size])
	check(bad.is_empty(), "%d catalogue items load with icon, name and footprint (%s)" % [Furniture.ITEMS.size(), bad])
	check(Furniture.ITEMS.size() >= 50, "catalogue has the Asset Forge V2 pieces (%d)" % Furniture.ITEMS.size())
	Game.reset_new_game()
	Game.money = 1000
	check(not Game.buy_furniture("service_hutch"), "level-locked piece cannot be bought at level 1")
	check(Game.buy_furniture("three_leg_stool"), "level 1 V2 piece can be bought")
	var id := Game.place_item("three_leg_stool", Vector3(1, 0, -4), 0.5, 1)
	Game.save_game("test")
	Game.reset_new_game()
	check(Game.load_game("test") and Game.placed.size() == 1 and Game.placed[0].item == "three_leg_stool" and id > 0, "V2 piece survives save/load")


## Real placement flow on the live world: valid spot, navmesh refresh, blocked doorway refused.
func test_build_mode() -> void:
	Game.reset_new_game()
	Game.money = 1000
	for id in ["cactus", "bookcase"]:
		Game.buy_furniture(id)
	var b := world.build
	world.player.global_position = Vector3(0, 0.05, -3)
	var layout_input := InputEventAction.new()
	layout_input.action = &"layout"
	layout_input.pressed = true
	get_viewport().push_input(layout_input)
	check(b.active and Game.build_active, "build mode opens inside the saloon")
	b.item = "cactus"
	check(b._floor_free(Vector3(-4.5, 0, -14.0), 0.0, Furniture.ITEMS.cactus[6], true), "free floor spot is valid")
	check(not b._floor_free(Vector3(9.0, 0, -3.0), 0.0, Furniture.ITEMS.cactus[6], true), "outside the room is invalid")
	check(not b._floor_free(world.tables[0].global_position, 0.0, Furniture.ITEMS.cactus[6], true), "on a table is invalid")
	var poster: Vector3 = Furniture.ITEMS.poster[6]
	check(BuildMode.hits_opening(Vector3(5.8, SaloonWorld.WIN_Y, -6.6), poster), "a poster over a side window is refused")
	check(not BuildMode.hits_opening(Vector3(5.8, SaloonWorld.WIN_Y, -10.0), poster), "a poster on bare wall is accepted")
	check(BuildMode.hits_opening(Vector3(0.3, 1.5, -0.3), poster), "a poster over the door is refused")
	var wall_bad := []
	for id: String in Furniture.ITEMS:
		if not Furniture.is_wall(id):
			continue
		var sz: Vector3 = Furniture.ITEMS[id][6]
		if not BuildMode.hits_opening(Vector3(5.8, SaloonWorld.WIN_Y, -6.6), sz):
			wall_bad.append(id + " over a window")
		if sz.z < 1.6 and BuildMode.hits_opening(Vector3(5.8, SaloonWorld.WIN_Y, -10.0), sz):
			wall_bad.append(id + " on bare wall")
	check(wall_bad.is_empty(), "every wall piece: refused over a window, accepted on bare wall (%s)" % [wall_bad])
	var before := world.reachable_seats()
	check(before > 0, "seats are reachable at start (%d)" % before)
	b._pos = Vector3(-4.5, 0, -14.0)
	b.valid = true
	b.rot = 0.0
	b._place()
	await _until(func() -> bool: return not b._busy, 600)
	check(Game.placed.size() == 1 and world.reachable_seats() >= before, "a piece is placed and every seat stays reachable")
	b._step(b._undo, b._redo)
	check(Game.placed.is_empty() and not b._redo.is_empty(), "undo stores the piece again")
	b._step(b._redo, b._undo)
	check(Game.placed.size() == 1, "redo places it again")
	get_viewport().push_input(layout_input)
	check(not b.active and not Game.build_active, "one layout press closes build mode")
	Game.remove_placed(Game.placed[0].id)


## Staff use the real navmesh: a waiter serves an order on their own, a cleaner clears a table; wages are paid.
func test_staff() -> void:
	Game.reset_new_game()
	Game.money = 1000
	Game.xp = 400
	world._trouble_sent = true
	for c: Node in world.customers.get_children():
		c.free()
	check(Game.hire("waiter") and Game.hire("cleaner") and not Game.hire("waiter"), "hire once per role")
	await get_tree().process_frame
	await get_tree().process_frame
	check(world.staff_root.get_child_count() == 2, "hired staff appear in the saloon")
	Game.open_saloon()
	world._spawn_timer = INF
	var c := world.spawn_customer("traveler")
	Engine.time_scale = 4.0
	await _until(func() -> bool: return c.state == Customer.State.ORDERING, 3000)
	await _until(func() -> bool: return c.state != Customer.State.ORDERING, 3000)
	check(c.state == Customer.State.CONSUMING, "the waiter brought the order (state %d)" % c.state)
	world.tables[0].set_dirty(true)
	await _until(func() -> bool: return not world.tables[0].dirty, 3000)
	Engine.time_scale = 1.0
	check(not world.tables[0].dirty, "the cleaner cleared the table")
	check(Game.wages() == 28 and Game.to_dict().staff.has("waiter"), "wages and staff are saved")
	Game.dismiss("waiter")
	Game.dismiss("cleaner")
	await get_tree().process_frame
	await get_tree().process_frame
	check(world.staff_root.get_children().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "dismissed staff leave")
	for n: Node in world.customers.get_children():
		n.free()
	Game.reset_new_game()


func test_dialogue() -> void:
	Game.reset_new_game()
	var missing := 0
	for d: Dictionary in Residents.ROSTER:
		for k in Dialogue.chat_keys(d) + ["DLG_%s_F" % String(d.id).to_upper()]:
			if tr(k) == k:
				missing += 1
	check(missing == 0, "every resident has all personal lines (%d missing)" % missing)
	var d: Dictionary = Residents.ROSTER[0]
	check(Dialogue.chat_keys(d).size() == 3, "friend line locked at first")
	Game.friendship[d.id] = 0.6
	check(Dialogue.chat_keys(d).size() == 4, "friend line unlocks with friendship")
	Game.xp = 400
	var seen := {}
	for day in range(1, 8):
		Game.day = day
		seen[Dialogue.greeting(d)] = true
	check(seen.size() >= 2, "greeting varies with the day and context")
	for k in seen:
		check(tr(k) != k, "greeting text exists: " + k)
	# Iduna's recruitment: 3 men told, women and repeats refused, paid once
	Game.reset_new_game()
	check(not Game.iduna_recruit("amos"), "no recruiting before Adaeze asks")
	Game.iduna_start()
	var cash := Game.money
	check(not Game.iduna_recruit("mabel") and not Game.iduna_recruit("nobody"), "women and strangers cannot be chosen")
	check(Game.iduna_recruit("amos") and not Game.iduna_recruit("amos"), "a man is told once")
	check(not Game.iduna_finish(), "Adaeze waits for three men")
	check(Game.iduna_recruit("ambrose") and Game.iduna_recruit("gus") and not Game.iduna_recruit("billy"), "three men, no more")
	check(Game.iduna_finish() and Game.money == cash + Game.IDUNA_REWARD and not Game.iduna_finish(), "refused all three, paid once")
	for k in ["DLG_IDUNA_ASK", "DLG_IDUNA_REPORT", "DLG_IDUNA_CHOSEN", "IDUNA_QUEST_START", "IDUNA_PROGRESS", "IDUNA_DONE", "IDUNA_MAN_1",
			"IDUNA_MAN_5", "IDUNA_MAN_AMBROSE", "NOTE_IDUNA_COUNT", "NOTE_IDUNA_DONE"]:
		check(tr(k) != k, "Iduna text exists: " + k)


func test_settings_and_input() -> void:
	var jb := InputEventJoypadButton.new()
	jb.button_index = JOY_BUTTON_A
	jb.pressed = true
	Settings._input(jb)
	check(Settings.pad_active and Settings.key_label("interact") == "X" and Settings.key_label("pause") == "Start", "pad in use: hints show pad buttons")
	var k := InputEventKey.new()
	k.pressed = true
	k.physical_keycode = KEY_E
	Settings._input(k)
	check(not Settings.pad_active and Settings.key_label("interact") != "X", "keyboard in use again: key hints come back")
	for b in Settings.BUSES:
		check(AudioServer.get_bus_index(b) >= 0, "audio bus exists: " + b)
	for a in ["move_forward", "interact", "pause", "look_left", "look_down"]:
		var has_pad := false
		for e in InputMap.action_get_events(a):
			has_pad = has_pad or e is InputEventJoypadButton or e is InputEventJoypadMotion
		check(has_pad, "gamepad bound: " + a)
	Settings.quality = 3
	Settings.apply()
	check(get_tree().root.msaa_3d == Viewport.MSAA_4X, "ultra quality applies")
	Settings.quality = 1
	Settings.ui_scale = 1.2
	Settings.apply()
	check(is_equal_approx(get_tree().root.content_scale_factor, 1.2), "ui scale applies")
	Settings.ui_scale = 1.0
	Settings.apply()


func test_audio_director() -> void:
	var d := world.audio_director
	check(d != null and d.piece_for(12.0) == "piano_loop" and d.piece_for(22.0) == "piano_night" and d.piece_for(3.0) == "piano_night", "music piece follows the hour")
	world.player.global_position = Vector3(0, 0.05, -4)
	await _frames(40)
	check(d.inside and d._lp.cutoff_hz < 15000.0, "inside the saloon the ambience is muffled")
	world.player.global_position = Vector3(0, 0.05, 8)
	await _frames(120)
	check(not d.inside and d._lp.cutoff_hz > 10000.0, "outside the ambience opens up")
	for s in ["piano_night", "success", "wind_gust", "thud"]:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % s), "sound exists: " + s)


func test_upgrades() -> void:
	Game.reset_new_game()
	Game.money = 1000
	check(Game.buy_upgrade("lanterns"), "buy lanterns")
	check(Game.upgrade_level("lanterns") == 1 and Game.money == 1000 - 90, "lanterns applied + charged")
	check(not Game.buy_upgrade("lanterns"), "cannot exceed max level")
	check(Game.buy_upgrade("extra_table") and Game.buy_upgrade("extra_table"), "two table levels")
	check(Game.next_upgrade_cost("extra_table") == -1, "table maxed")
	Game.money = 0
	check(not Game.buy_upgrade("piano"), "no money no piano")


func test_save_load() -> void:
	Game.reset_new_game()
	Game.money = 321
	Game.day = 4
	Game.reputation = 2.5
	Game.upgrades = {"piano": 1}
	check(Game.save_game("test"), "save ok")
	Game.reset_new_game()
	check(Game.load_game("test"), "load ok")
	check(Game.money == 321 and Game.day == 4 and is_equal_approx(Game.reputation, 2.5), "fields restored")
	check(Game.upgrade_level("piano") == 1, "upgrades restored")


func test_corrupt_save() -> void:
	Game.reset_new_game()
	Game.money = 111
	Game.save_game("test")
	Game.money = 222
	Game.save_game("test") # 111 is now the .bak
	var f := FileAccess.open(Game.save_path("test"), FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	check(Game.load_game("test"), "falls back to backup")
	check(Game.money == 111, "backup content restored")
	f = FileAccess.open(Game.save_path("test"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 999, "money": 5}))
	f.close()
	Game.money = 0
	Game.load_game("test")
	check(Game.money == 111, "future save version rejected, backup used")


func test_localization() -> void:
	var old := TranslationServer.get_locale()
	TranslationServer.set_locale("fr")
	check(tr("MENU_NEW_GAME") == "Nouvelle partie", "fr translation")
	TranslationServer.set_locale("en")
	check(tr("MENU_NEW_GAME") == "New game", "en translation")
	TranslationServer.set_locale(old)


func test_day_cycle() -> void:
	Game.reset_new_game()
	check(Game.phase == Game.Phase.PREP, "starts in prep")
	Game.open_saloon()
	check(Game.phase == Game.Phase.OPEN, "opens")
	Game.day_time = Game.DAY_LENGTH
	await get_tree().process_frame
	check(Game.phase == Game.Phase.LAST_CALL, "last call at end of day")
	Game.earn(200, 0)
	var r := Game.finish_day()
	for k: String in ["customers", "revenue", "expenses", "profit", "satisfaction", "reputation", "incidents", "goals"]:
		check(r.has(k), "report has " + k)
	check(r.bonus == Game.GOAL_BONUS, "earn goal bonus counted")
	check(Game.phase == Game.Phase.SUMMARY, "summary phase")
	Game.next_day("test")
	check(Game.day == 2 and Game.phase == Game.Phase.PREP, "next day")


## Story core (Act I slice): acts, calendar, payments, objectives, save v3 + v2 migration.
func test_story() -> void:
	check(Story.act_index(1, 1) == 0 and Story.act_index(5, 4) == 0 and Story.act_index(6, 1) == 1 and Story.act_index(3, 5) == 1,
		"act II opens on day 6 or at level 5")
	check(Story.act_index(13, 1) == 2 and Story.act_index(2, 15) == 3 and Story.act_index(28, 1) == 4 and Story.act_index(2, 30) == 3,
		"later acts by day or level; act V only by day")
	var bad := 0
	for d: int in Story.CALENDAR:
		if d < 1 or d > 30:
			bad += 1
	for id: String in Story.ACTIVE:
		if not Story.CALENDAR.keys().any(func(d: int) -> bool: return (d <= 5 or id in Story.MANDATORY) and Story.events(d).has(id)):
			bad += 1
	check(bad == 0 and Story.CALENDAR.size() == 19, "calendar: 19 days within 1..30 (the Fair follows story.fair_day), implemented events in Act I (and the day-14 tornado)")
	check(Story.blocks_random(2) and Story.blocks_random(3) and Story.blocks_random(5) and not Story.blocks_random(4) and not Story.blocks_random(7),
		"implemented story days skip the random event")
	check(Story.missed_payments(10, [0, 0, 0]).is_empty() and Story.missed_payments(11, [0, 0, 0]) == [0] and Story.missed_payments(31, [1, 0, 2]) == [1],
		"a payment is missed the day after it falls due")
	check(Story.next_payment([]) == -1 and Story.next_payment([1, 0, 0]) == 1 and Story.next_payment([1, 2, 0]) == 1 and Story.next_payment([1, 1, 1]) == -1,
		"next payment: a late one first")
	check(Story.seized([1, 2, 0]) and not Story.seized([1, 0, 0]) and not Story.seized([]), "a late payment means seized tables")
	check(Story.weekday(7) == 0 and Story.weekday(14) == 0 and Story.weekday(28) == 0 and Story.weekday(1) == 1 and Story.weekday(6) == 6,
		"day 7 and every 7 days is a Monday")
	var w0 := Story.event_weights(0)
	var tot := 0.0
	for k: String in w0:
		tot += w0[k]
	check(is_equal_approx(w0[""], 50.0) and is_equal_approx(tot, 110.0) and is_equal_approx(w0.gold_rush + w0.photographer + w0.love_letter, 10.0)
		and is_equal_approx(w0.sandstorm, 10.0), "act I weights follow GDD 5.3")
	var unknown := 0
	for col in 5:
		for k: String in Story.event_weights(col):
			if k != "" and not Game.EVENTS.has(k):
				unknown += 1
	check(unknown == 0 and Story.EVENT_TABLE.all(func(r: Array) -> bool: return r[1].size() == 5), "every weighted event exists, 5 columns per row")
	var counts := {}
	var prev := ""
	var repeats := 0
	for d in range(31, 2031): # free-play column
		var e := Story.roll_event(d, 1, prev, false)
		counts[e] = int(counts.get(e, 0)) + 1
		if e != "" and e == prev:
			repeats += 1
		prev = e
	# 30 % base share; excluding yesterday's event lifts ordinary days a little
	check(repeats == 0 and counts[""] > 500 and counts[""] < 840 and counts.has("love_letter") and counts.has("gold_rush") and counts.has("photographer"),
		"weighted roll: no repeat, about a third of ordinary days in free play (%d)" % counts[""])
	check(Story.roll_event(1, 1, "", false) == "" and Story.roll_event(3, 1, "", true) == "" and Story.roll_event(9, 1, "sandstorm", false) == Story.roll_event(9, 1, "sandstorm", false),
		"no roll on day 1 and story days; same day, same event")
	var help_ok := true
	for d in range(6, 60):
		var e := Story.roll_event(d, 1, "festival", true)
		help_ok = help_ok and (e == "thirsty_miners" or Story.blocks_random(d))
	check(help_ok, "catch-up: only help events, never yesterday's")
	var flags := {"bessie": true}
	check(Story.bessie_encore(6, flags) >= 0 and Story.bessie_encore(6, {}) == -1 and Story.bessie_encore(4, flags) == -1 and Story.bessie_encore(9, flags) == -1,
		"Bessie shows up again only the day after a big event")
	check(Story.inspection_passed(0, false) and Story.inspection_passed(1, false) and not Story.inspection_passed(2, false) and not Story.inspection_passed(1, true, 2.0),
		"inspection: one dirty table is forgiven, two (or a table, mugs and a dirty floor) are not")
	var s := Story.fresh()
	check(Story.objective(1, s) == "OBJ_DAY1" and Story.objective(2, s) == "OBJ_TROUBLE" and Story.objective(3, s) == "OBJ_BESSIE"
		and Story.objective(5, s) == "OBJ_BESSIE", "objectives of the first days")
	s.flags = {"bessie": true}
	check(Story.objective(4, s) == "OBJ_DAY4" and Story.objective(5, s) == "OBJ_INSPECTION", "objectives once Bessie is home")
	s.flags.inspection = true
	var soon := Story.objective(5, s)
	s.payments = [1, 0, 0]
	check(soon == "OBJ_SOON" and Story.objective(12, s) == "OBJ_PAYMENT", "payment objective after Act I")
	s.payments = [2, 0, 0]
	check(Story.objective(12, s) == "OBJ_SEIZED", "seized objective while a payment is late")
	var clean := Story.sanitize({"signatures": ["ambrose", "ambrose", 3, "a", "b", "c", "d", "e"], "flags": {"x": 1}, "payments": [1, 0, 9]})
	check(clean.signatures.size() == 5 and clean.signatures[0] == "ambrose" and clean.flags.has("x") and clean.payments == [1, 0, 2],
		"story save data sanitised")
	check(Story.sanitize(null) == Story.fresh() and Story.sanitize({"payments": [0]}).payments.is_empty(), "bad story data falls back to defaults")
	for k: String in ["JOURNAL_TITLE", "ACT_1_NAME", "ACT_5_NAME", "OBJ_PAYMENT", "STORY_SHERIFF_2", "GAG_CORNELIUS", "ACT_JOURNAL", "SEIZED", "OBJ_SEIZED",
			"JOURNAL_EVIDENCE", "WEEKDAY_0", "WEEKDAY_6", "PHOTO_TAG", "DLG_LETTER", "NOTE_BESSIE_TIP", "NOTE_WEDDING", "NOTE_GOLD_RUSH_BACK"] + Story.AMOS_EXCUSES \
			+ Story.LETTER_CLUES.map(func(c: Array) -> String: return c[1]) + Story.BESSIE_SPOTS.map(func(b: String) -> String: return "NOTE_BESSIE_AGAIN_" + b.to_upper()):
		check(tr(k) != k, "story string %s exists" % k)
	# Game side: signatures, Ezra's plan, payments, roll skip, save v3
	Game.reset_new_game()
	check(Game.add_signature("ambrose") and not Game.add_signature("ambrose") and Game.story.signatures.size() == 1, "a signature counts once")
	Game.day = 3
	Game.roll_event()
	check(Game.event == "", "day 3 (Bessie) has no random event")
	Game.day = Story.LOAN_OFFER_DAY
	var money := Game.money
	Game.next_day("test")
	check(Game.day == 6 and Game.story.payments == [0, 0, 0] and Game.money == money + Story.LOAN_GRANT, "after day 5 Ezra grants the 3-payment loan")
	Game.money = 200
	check(Game.pay_installment() and Game.story.payments[0] == Story.Pay.PAID and Game.money == 200 - Story.PAYMENTS[0][1], "first payment made at the bank")
	check(Game.borrow() and Game.loan == Game.LOAN_STEP, "the free emergency loan stays available")
	Game.day = 20
	Game.next_day("test")
	check(Game.story.payments[1] == Story.Pay.MISSED and Game.story_flag("missed_payment_2"), "an unpaid payment is recorded as missed")
	Game.save_game("test")
	var snap: Dictionary = Game.story.duplicate(true)
	Game.reset_new_game()
	check(Game.load_game("test") and Game.story == snap and Game.to_dict().version == 3, "story survives a v3 save/load")
	Game.story.payments = [1, 2, 0]
	Game.money = 1000
	check(Game.pay_installment() and Game.story.payments == [1, 1, 0] and not Story.seized(Game.story.payments), "a late payment can still be paid: seizure lifted")
	check(Game.from_dict({"version": 2, "money": 5, "day": 4}) and Game.story == Story.fresh() and Game.day == 4, "v2 saves load with a fresh story")
	check(Game.from_dict({"version": 3, "money": 5, "day": 12, "story": {"flags": {"bessie": true}}}) and Game.story.payments == [1, 0, 0]
		and Game.money == 5 + Story.LOAN_GRANT and Game.story_flag("bessie"), "a save past day 6 without Ezra's plan gets it on load (past due waived)")
	check(Game.from_dict({"version": 3, "money": 5, "day": 12, "story": {"payments": [1, 2, 0]}}) and Game.story.payments == [1, 2, 0] and Game.money == 5,
		"a save with the plan keeps it")
	# catch-up, the love letter's wedding, Amos's excuses
	Game.reset_new_game()
	Game.reputation = 3.0
	Game.money = -5
	Game.day = 8
	Game.roll_event()
	var e1 := Game.event
	Game.money = 100
	Game.day = 9
	Game.roll_event()
	var e2 := Game.event
	check(e1 in Story.HELP_EVENTS and e2 in Story.HELP_EVENTS and e1 != e2 and Game.story.help == 0, "catch-up: 2 days of help events after money < 0")
	Game.event = "love_letter"
	var to: String = Story.letter_clue(Game.day)[0]
	check(not Game.deliver_letter("amos" if to != "amos" else "ezra") and Game.deliver_letter(to) and not Game.deliver_letter(to), "the love letter has one recipient")
	Game.day = 10
	Game.roll_event()
	check(Game.event == "festival" and not Game.story_flag("wedding"), "a delivered letter: wedding festival the next day")
	var ex: Array = []
	for i in 5:
		ex.append(Game.amos_excuse())
	check(ex[0] != ex[1] and ex[1] != ex[2] and ex[2] != ex[3] and ex[4] == ex[0] and ex[3] == tr("AMOS_SANDWICH_2"), "Amos rotates his food excuses")
	test_raid_rules()
	Game.reset_new_game()


## Slice 3 pure rules: Monday raids (GDD 4.1, 5.3), ambushes (4.6), Mortimer's poster.
func test_raid_rules() -> void:
	check(Story.raid_due(7, 1, false) and Story.raid_due(14, 1, false) and Story.raid_due(21, 1, false) and not Story.raid_due(8, 1, false)
		and not Story.raid_due(13, 1, false), "raids on Mondays only, from day 7")
	check(not Story.raid_due(7, 1, true) and not Story.raid_due(14, 9, true), "catch-up: no raid for a player in trouble")
	check(Story.roll_event(7, 1, "", false) == "raiders" and Story.roll_event(7, 1, "", true) in Story.HELP_EVENTS, "Mondays override the weighted roll")
	check(Story.roll_event(6, 5, "", false) == "train_party" and Story.weekday(6) == 6, "day 6, the first Act II Sunday: the train party")
	check(Story.roll_event(12, 7, "", false) == "moustache" and Story.roll_event(12, 7, "", true) == "moustache", "day 12: the moustache contest")
	check(Story.events(Story.ROSALIE_DAY).has("rosalie") and int(Residents.get_data("rosalie").arrives) == Story.ROSALIE_DAY, "Rosalie arrives on day 4")
	var mondays := 0
	for d in range(28, 28 + 7 * 200, 7):
		if Story.raid_due(d, 1, false):
			mondays += 1
	check(mondays > 70 and mondays < 130, "Act V / free play: about half of the Mondays (%d / 200)" % mondays)
	check(Story.raid_gang(7, 1) == 2 and Story.raid_gang(7, 9) == 2 and Story.raid_gang(14, 1) == 4 and Story.raid_gang(21, 1) == 6 and Story.raid_gang(35, 1) == 6,
		"gang size: 2 on day 7 (and Act II), 4 in Act III, 6 in Act IV")
	check(Story.raid_bounty(7, 1) == 30 and Story.raid_bounty(14, 1) == 55 and Story.raid_bounty(21, 1) == 80, "bounty 30 to 80 $ by act")
	check(Story.raid_loss(100) == 25 and Story.raid_loss(-5) == 0 and Story.raid_loss(5000) == Story.RAID_LOSS_MAX, "a lost raid costs a capped quarter of the cash")
	check(Story.wanted_bounty(0) == 500 and Story.wanted_bounty(2) == 150 and Story.wanted_bounty(99) == 2, "the poster's bounty drops to 2 $")
	var early := 0
	var act3 := 0
	for d in range(1, 13):
		for n in 20:
			if Story.ambushed(d, 1, n):
				early += 1
	for d in range(13, 21):
		for n in 50:
			if Story.ambushed(d, 1, n):
				act3 += 1
	check(early == 0 and act3 > 50 and act3 < 130 and Story.ambushed(15, 1, 3) == Story.ambushed(15, 1, 3), "ambushes from Act III, about 20 %% (%d / 400)" % act3)
	check(Story.ambush_loss("beer_classic", 12) == 4 and Story.ambush_loss("beer_wheat", 12) == 0, "an ignored ambush loses 40 %, never the wheat (flour)")
	# Game side
	Game.reset_new_game()
	Game.orders = [{"id": "beer_classic", "qty": 12, "trains": 1, "ambush": true}, {"id": "beer_wheat", "qty": 12, "trains": 1, "ambush": true},
		{"id": "beer_sheriff", "qty": 12, "trains": 1}]
	check(Game._crates(Game.orders, true)[0].get("ambush", false) and not Game._crates(Game.orders, true)[2].has("ambush"), "the ambush survives a save")
	Game._on_train(0)
	check(Game.parcels.map(func(p: Dictionary) -> int: return p.qty) == [8, 12, 12], "ignored ambush: part of the crate lost, wheat kept")
	Game.parcels = []
	Game.orders = [{"id": "beer_classic", "qty": 12, "trains": 1, "ambush": true}]
	Game.clear_ambush()
	Game._on_train(0)
	check(Game.parcels.size() == 1 and Game.parcels[0].qty == 12, "bandits all spotted: the crate arrives whole")
	Game.day = 13
	var ambushed := 0
	Game.money = 100000
	for i in 30:
		Game.order_crate("beer_classic")
	for o: Dictionary in Game.orders:
		if o.get("ambush", false):
			ambushed += 1
			check(o.trains == 2, "an ambushed wagon runs one train late")
	check(ambushed > 0 and ambushed < 20, "Act III orders: some get ambushed (%d / 30)" % ambushed)
	Game.reset_new_game()
	Game.day = 14
	Game.money = 100
	var rep := Game.reputation
	check(Game.raid_won(0, false) == 55 and Game.money == 155 and Game.reputation > rep and Game.story.raids_won == 1 and Game.story_flag("raid_14"),
		"raid repelled: bounty, reputation, one more bandage")
	check(Game.raid_won(Story.RAID_TIP * 4, true) == 27 + 20, "the sheriff's way: half the bounty (plus the coffee tip)")
	Game.money = 200
	check(Game.raid_lost() == 50 and Game.money == 150, "raid lost: a quarter of the cash")
	Game.money = -20
	check(Game.raid_lost() == 0 and Game.money == -20, "nothing to take from an empty till")
	check(Story.sanitize({"raids_won": 3}).raids_won == 3 and Story.sanitize({}).raids_won == 0, "raids won saved")
	for k: String in ["EVT_RAIDERS", "RAID_SHOUT", "RAID_BOSS", "RAID_CLOCK", "PROMPT_RAID_DOG", "PROMPT_RAID_SERVE", "RAID_SCREAM", "NOTE_RAID_WON",
			"NOTE_RAID_LOST", "NOTE_RAID_TIP", "OPT_RAID_SHERIFF", "WANTED_PIE", "WANTED_BANDAGES", "NOTE_AMBUSH_WARN", "NOTE_AMBUSH_LOST",
			"NOTE_AMBUSH_FLOUR", "NOTE_AMBUSH_CLEAR", "PROMPT_SPOT_BANDIT", "BANDIT_SORRY", "RAID_TAG_BREAK", "RAID_TAG_ROPED", "RAID_TAG_JAILED"]:
		check(tr(k) != k, "raid string %s exists" % k)


## The tornado (GDD 4.2): trigger (day 14, weights, catch-up, Tobias's warning), damage, debris, save.
func test_tornado() -> void:
	check(Story.roll_event(14, 1, "", false) == "tornado" and Story.roll_event(14, 9, "raiders", true) == "tornado",
		"day 14: the tornado, mandatory (even while catching up, even on a Monday)")
	check(not Story.event_weights(0).has("tornado") and not Story.event_weights(1).has("tornado")
		and Story.event_weights(2).tornado == 15.0 and Story.event_weights(3).tornado == 10.0 and Story.event_weights(4).tornado == 8.0,
		"weights 0 / 0 / 15 / 10 / 8 (GDD 5.3)")
	var early := 0
	for d in range(2, 13):
		if Story.roll_event(d, 1, "", false) == "tornado":
			early += 1
	var n_free := 0
	var days := 0
	var help := 0
	var twice := 0
	for d in range(31, 1031):
		if Story.weekday(d) == 0:
			continue
		days += 1
		if Story.roll_event(d, 1, "", false) == "tornado":
			n_free += 1
		if Story.roll_event(d, 1, "", true) == "tornado":
			help += 1
		if Story.roll_event(d, 1, "tornado", false) == "tornado":
			twice += 1
	check(early == 0 and n_free > days * 0.04 and n_free < days * 0.15 and help == 0 and twice == 0,
		"free play: about 8 / 91 of the days (%d / %d), none in Acts I-II, none while catching up, never twice in a row" % [n_free, days])
	Game.reset_new_game()
	Game.day = 13
	Game.money = 100
	check(Game.tornado_tomorrow(), "day 13: Tobias warns about day 14")
	var notes := []
	var grab := func(t: String) -> void: notes.append(t)
	Game.notified.connect(grab)
	Game.phase = Game.Phase.OPEN
	Game.last_call()
	Game.notified.disconnect(grab)
	check(notes.has(tr("TORNADO_WARN")), "the warning comes at closing time")
	var agree := true
	Game.reputation = 3.0 # not catching up
	for d in range(31, 80):
		Game.day = d
		agree = agree and Game.tornado_tomorrow() == (Story.roll_event(d + 1, Game.level(), Game.event, false) == "tornado")
	check(agree, "the warning predicts tomorrow's roll")
	var td := 31
	while Story.roll_event(td + 1, 1, "", false) != "tornado" or Story.weekday(td + 1) == 0:
		td += 1
	Game.day = td
	Game.event = ""
	Game.money = -5
	check(not Game.tornado_tomorrow(), "a player in trouble gets no random tornado (and no warning)")
	check(Story.tornado_damage(0, 0, true) == 0 and Story.tornado_damage(1, 0, true) == 1 and Story.tornado_damage(2, 0, true) == 1
		and Story.tornado_damage(3, 0, true) == 2 and Story.tornado_damage(0, 1, true) == 1 and Story.tornado_damage(0, 0, false) == 1
		and Story.tornado_damage(4, 3, false) == Story.TORNADO_BROKEN_MAX, "damage: half a table per open window, +1 barrels out, +1 Bessie loose, max 3")
	var deb := Story.tornado_debris(14, true)
	check(deb.has("piano") and deb.has("tub") and not deb.has("cow") and (deb.has("longhorn") != deb.has("purse"))
		and Story.tornado_debris(14, false).has("cow"), "debris: piano, Ezra's tub, the sky's gift, Bessie only if loose")
	Game.reset_new_game()
	Game.day = 14
	Game.money = 100
	check(Game.tornado_passed(4, 3, false) == 3 and Game.story.broken == 3 and Game.story_flag("tornado_14") and Game.story.tornado_day == 14
		and Game.story.debris.has("cow"), "nothing prepared: 3 tables broken, Bessie on a roof")
	check(Story.objective(14, Game.story, "") == "OBJ_REPAIR" and Story.objective(15, Story.fresh(), "tornado") == "OBJ_TORNADO", "journal objectives")
	check(Game.take_debris("piano") and Game.money == 130 and not Game.take_debris("piano"), "the piano sells once")
	Game.story.debris.append("longhorn")
	check(Game.take_debris("longhorn") and Game.furniture.get("longhorn", 0) == 1 and Game.money == 130, "the longhorn mount goes to the decor inventory")
	check(Game.repair_table() and Game.story.broken == 2 and Game.money == 130 - Story.REPAIR_COST, "repair: one table, 15 $")
	Game.money = 3
	check(not Game.repair_table() and Game.story.broken == 2, "no money, no repair")
	Game.save_game("test")
	var snap := [Game.story.debris.duplicate(), Game.story.broken, Game.story.tornado_day]
	Game.reset_new_game()
	check(Game.load_game("test") and [Game.story.debris, Game.story.broken, Game.story.tornado_day] == snap, "tornado state survives save/load")
	var bad := Story.sanitize({"debris": ["piano", "nope", 3, "piano"], "broken": 99, "tornado_day": -4})
	check(bad.debris == ["piano"] and bad.broken == Story.TORNADO_BROKEN_MAX and bad.tornado_day == 0, "bad tornado data sanitised")
	Game.day = 14 + Story.DEBRIS_DAYS
	Game._story_morning()
	check(not Game.story.debris.is_empty(), "debris stays a few days")
	Game.day += 1
	Game._story_morning()
	check(Game.story.debris.is_empty() and Game.story.broken == 2, "then the town tidies up (broken tables stay until repaired)")
	for k: String in ["EVT_TORNADO", "EVTS_TORNADO", "EVTS_RAIDERS", "TORNADO_HUD_PREP", "TORNADO_HUD_WAIT", "PROMPT_NAIL", "PROMPT_REPAIR", "TORNADO_NOT_MINE",
			"NOTE_TORNADO_DAMAGE", "PROMPT_DEBRIS_PIANO", "PROMPT_DEBRIS_TUB", "PROMPT_DEBRIS_COW", "PROMPT_DEBRIS_PURSE", "PROMPT_DEBRIS_LONGHORN",
			"NOTE_DEBRIS_PIANO", "NOTE_DEBRIS_TUB", "NOTE_DEBRIS_COW", "NOTE_DEBRIS_PURSE", "OBJ_TORNADO", "OBJ_REPAIR", "SILAS_BARREL"]:
		check(tr(k) != k, "tornado string %s exists" % k)
	Game.reset_new_game()


## The train and bank robberies (GDD 4.3, 4.4): triggers, retry, passengers, the Gentleman, outcomes, save.
func test_robberies() -> void:
	check(Story.roll_event(16, 1, "", false) == "train_robbery" and Story.roll_event(16, 9, "", true) == "train_robbery"
		and Story.roll_event(23, 1, "", false) == "bank_robbery" and Story.roll_event(23, 15, "", true) == "bank_robbery",
		"day 16: the train robbery, day 23: the bank robbery, mandatory (even while catching up)")
	check(not Story.event_weights(1).has("train_robbery") and Story.event_weights(2).train_robbery == 5.0 and Story.event_weights(3).train_robbery == 5.0
		and Story.event_weights(4).train_robbery == 5.0 and not Story.event_weights(2).has("bank_robbery") and Story.event_weights(3).bank_robbery == 5.0
		and Story.event_weights(4).bank_robbery == 5.0, "weights: train 0/0/5/5/5, bank 0/0/0/5/5 (GDD 5.3)")
	var n_train := 0
	var n_bank := 0
	var n_help := 0
	var days := 0
	for d in range(31, 1031):
		if Story.weekday(d) == 0:
			continue
		days += 1
		var e := Story.roll_event(d, 1, "", false)
		n_train += 1 if e == "train_robbery" else 0
		n_bank += 1 if e == "bank_robbery" else 0
		n_help += 1 if Story.roll_event(d, 1, "", true, {"train_retry": d, "bank_retry": d}) in ["train_robbery", "bank_robbery"] else 0
	check(n_train > days * 0.02 and n_train < days * 0.09 and n_bank > days * 0.02 and n_bank < days * 0.09 and n_help == 0,
		"free play: about 5 / 96 each (%d, %d / %d), none while catching up" % [n_train, n_bank, days])
	var early := 0
	for d in range(2, 13):
		early += 1 if Story.roll_event(d, 1, "", false) in ["train_robbery", "bank_robbery"] else 0
	check(early == 0, "no robbery in Acts I-II")
	var rd := 33 # not a Monday, not a story day
	check(Story.roll_event(rd, 1, "", false, {"train_retry": rd}) == "train_robbery" and Story.roll_event(rd, 1, "", false, {"bank_retry": rd - 1}) == "bank_robbery"
		and Story.roll_event(rd, 1, "", true, {"train_retry": rd}) != "train_robbery", "a pending retry comes back on its day (not while catching up)")
	# passengers
	var ok := true
	for d in range(1, 200):
		var ps := Story.train_passengers(d)
		var fakes := ps.filter(func(p: Dictionary) -> bool: return p.fake)
		var tells := fakes.map(func(p: Dictionary) -> String: return p.tell)
		var names := ps.map(func(p: Dictionary) -> int: return p.name)
		var uniq := {}
		for x: int in names:
			uniq[x] = true
		ok = ok and ps.size() >= 4 and ps.size() <= 6 and fakes.size() >= 2 and fakes.size() <= 3 and uniq.size() == names.size()
		for t: String in tells:
			ok = ok and t in Story.TRAIN_TELLS and tells.count(t) == 1
		for p: Dictionary in ps:
			var seen := Story.passenger_caption(p).begins_with("TELL_")
			var heard := Story.passenger_answer(p).begins_with("TELL_")
			ok = ok and (seen != heard if p.fake else not seen and not heard)
	check(ok, "4-6 passengers, 2-3 fakes, each fake exactly one tell (seen or heard), real ladies none")
	check(Story.train_passengers(16) == Story.train_passengers(16), "same day, same passengers")
	# Game: the train
	Game.reset_new_game()
	Game.day = 16
	Game.money = 100
	Game.reputation = 2.0
	check(Game.accuse_passenger(true) and is_equal_approx(Game.reputation, 2.0) and not Game.accuse_passenger(false)
		and is_equal_approx(Game.reputation, 2.0 - Story.ACCUSE_REP), "accusing a real lady costs a little reputation")
	Game.train_robbery_lost()
	check(Game.story.train_retry == 16 + Story.RETRY_AFTER and Game.story.loco_day == 17 and Game.story_flag("train_16"), "lost: locomotive by the church tomorrow, retry in 2 days")
	var notes := []
	var grab := func(t: String) -> void: notes.append(t)
	Game.notified.connect(grab)
	Game.day = 17
	Game._story_morning()
	Game.notified.disconnect(grab)
	check(notes.has(tr("NOTE_LOCO_CHURCH")), "the Reverend's sermon the next morning")
	Game.day = 19 # day 18 is the delegation's (mandatory): the retry waits a day
	Game.reputation = 3.0
	Game.roll_event()
	check(Game.event == "train_robbery", "evidence 1 still missing: the robbery comes back on day 19")
	check(Game.train_robbery_won() == Story.TRAIN_BOUNTY and Game.money == 100 + Story.TRAIN_BOUNTY and Game.story.evidence == [Story.EVIDENCE_MAP]
		and Game.story.train_retry == 0, "won: bounty and evidence 1, no more retry")
	Game.day = 40
	Game.train_robbery_won()
	Game.train_robbery_lost()
	check(Game.story.evidence.size() == 1 and Game.story.train_retry == 0, "later robberies: no second map, no retry once the map is found")
	check(Story.objective(16, Story.fresh(), "train_robbery") == "OBJ_TRAIN", "journal objective on the platform day")
	# Game: the Gentleman
	Game.reset_new_game()
	Game.day = 23
	Game._grant_plan()
	Game.money = 100
	check(not Game.bank_prepare("notebook") and not Game.bank_prepare("sheriff") and not Game.bank_prepare("banana"), "nothing before he sleeps (Amos believes nothing without the notebook)")
	check(Game.bank_serve() == 1 and Game.bank_serve() == 2 and Game.bank_serve() == 3 and Game.bank_serve() == 3, "3 drinks and he sleeps")
	check(Story.objective(23, Game.story, "bank_robbery") == "OBJ_BANK" and Game.bank_prepare("notebook") and Story.objective(23, Game.story, "bank_robbery") == "OBJ_BANK_PREP",
		"the notebook read: the plan is in the journal")
	check(Game.bank_prepare("sheriff") and not Game.bank_prepare("sheriff") and not Game.bank_prepare("nope"), "Amos warned once")
	check(Story.bank_outcome([], false) == "nothing" and Story.bank_outcome(["banana"], false) == "nothing" and Story.bank_outcome(["banana", "molasses"], false) == "traps"
		and Story.bank_outcome(["banana", "molasses", "flour"], true) == "flour" and Story.bank_outcome(["sheriff"], true) == "duel", "outcome: flour, then both traps, then a won duel")
	var nxt := Story.next_payment(Game.story.payments)
	var due := Story.payment_due(nxt, Game.story)
	check(Game.bank_robbery_end("flour") == 100 and Game.money == 200 and Game.story.evidence == [Story.EVIDENCE_CONTRACT] and Game.story.signatures.has("ezra")
		and Story.payment_due(nxt, Game.story) == roundi(due * 0.7) and Game.story.ghost_until == 30, "flour: best bounty, evidence 3, Ezra's confession, next payment -30 %")
	var rep := Game.reputation
	Game.day = 24
	Game._story_morning()
	check(is_equal_approx(Game.reputation, rep + Story.GHOST_REP), "the ghost of Main Street: reputation every morning for a week")
	Game.money = 1000
	check(Game.pay_installment() and Game.money == 1000 - roundi(due * 0.7), "pays the discounted amount at the bank")
	Game.day = 40
	Game.money = 0
	check(Game.bank_robbery_end("traps") == 80 and Game.bank_robbery_end("duel") == 50 and Game.money == 130 and Game.story.signatures.count("ezra") == 1,
		"free play: bounty only (traps 80, duel 50: violence pays least)")
	var tips := Game.tip_mult()
	check(Game.bank_robbery_end("nothing") == 0 and Game.money == 130 and is_equal_approx(Game.tip_mult(), tips * Story.POOR_TIPS) and Game.story.bank_retry == 0,
		"gold stolen: smaller tips (evidence already found: no retry)")
	Game.day = 44
	check(is_equal_approx(Game.tip_mult(), tips), "tips back to normal after 3 days")
	Game.reset_new_game()
	Game.day = 23
	Game._grant_plan()
	Game.bank_robbery_end("nothing")
	check(Game.story.bank_retry == 25 and Game.story.evidence.is_empty(), "day 23 lost: the Gentleman comes back")
	Game.story.merge({"loco_day": 17, "train_retry": 18, "bank_day": 23, "bank_drinks": 3, "bank_prep": ["notebook", "flour"], "poor_until": 26, "ghost_until": 30}, true)
	Game.save_game("test")
	var snap: Dictionary = Game.story.duplicate(true)
	Game.reset_new_game()
	check(Game.load_game("test") and Game.story == snap, "robbery state survives save/load")
	var bad := Story.sanitize({"bank_prep": ["flour", "gold", 3, "flour"], "bank_drinks": 99, "train_retry": -3})
	check(bad.bank_prep == ["flour"] and bad.bank_drinks == Story.BANK_SLEEP and bad.train_retry == 0, "bad robbery data sanitised")
	for k: String in ["EVT_TRAIN_ROBBERY", "EVTS_TRAIN_ROBBERY", "EVT_BANK_ROBBERY", "EVTS_BANK_ROBBERY", "OBJ_TRAIN", "OBJ_BANK", "OBJ_BANK_PREP", "TELL_MOUSTACHE",
			"TELL_SPURS", "TELL_VOICE", "TELL_WHAT", "OPT_NO_LADY", "TRAIN_HUD", "LOCO_SERMON", "NOTE_EVIDENCE", "EVIDENCE_RAILWAY_MAP", "EVIDENCE_EZRA_CONTRACT",
			"GENT_BOOK", "BANK_PLAN_4", "SACK_FLOUR", "NOTE_BANK_WON_FLOUR", "NOTE_BANK_WON_TRAPS", "NOTE_BANK_WON_DUEL", "NOTE_BANK_LOST", "NOTE_EZRA_DISCOUNT",
			"SHERIFF_WARN", "BANK_STEP_TRAPS", "LADY_NAME_8", "LADY_LINE_8", "LADY_LOOK_6", "GENT_SAY_3", "GENT_THANKS_2"]:
		check(tr(k) != k, "robbery string %s exists" % k)
	Game.reset_new_game()


## Dr Quackenbush's Miracle Tonic (GDD 4.5): trigger, steps, the three answers, green customers, save.
func test_tonic() -> void:
	var s := Story.fresh()
	check(not Story.tonic_due(5, 4, s) and Story.tonic_due(6, 1, s) and Story.tonic_due(4, 5, s), "the tonic quest opens on day 6 or at level 5")
	check(Story.green_chance(s, 6) == 0.0 and Story.tonic_steps(s).is_empty(), "no green customers before the quest")
	Game.reset_new_game()
	Game.day = 5
	Game.xp = 0
	Game._story_morning()
	check(Game.story.tonic == Story.Tonic.NONE, "day 5, level 1: not yet")
	Game.day = 6
	Game._story_morning()
	check(Game.story.tonic == Story.Tonic.SYMPTOMS and Story.green_chance(Game.story, 6) > 0.0, "day 6: symptoms, green customers")
	check(Story.objective(6, Game.story) == "OBJ_TONIC_1" and Story.tonic_steps(Game.story).size() == 2, "journal: symptoms and investigation")
	Game.reset_new_game()
	Game.day = 3
	while Game.level() < 5:
		Game.add_xp("day")
	Game._story_morning()
	check(Game.story.tonic == Story.Tonic.SYMPTOMS, "level 5 before day 6: the quest starts too")
	check(not Game.tonic_choice("accept"), "no offer before the crate is found")
	Game.tonic_found()
	check(Game.story.tonic == Story.Tonic.DILEMMA and Story.objective(8, Game.story) == "OBJ_TONIC_2" and Story.tonic_steps(Game.story).size() == 3,
		"crate found: the dilemma")
	var c := Customer.new()
	check(c.drain() == 1.0, "a normal customer: normal patience")
	c.green = true
	check(c.drain() == 2.0 and Story.GREEN_DRAIN == 2.0, "a green customer loses patience twice as fast")
	c.free()
	# save / load mid-quest
	var d := Game.to_dict()
	Game.reset_new_game()
	check(Game.from_dict(JSON.parse_string(JSON.stringify(d))) and Game.story.tonic == Story.Tonic.DILEMMA, "the quest step survives a save (JSON)")
	check(Story.sanitize({"tonic": 9, "tonic_path": "x", "quack_days": 99}).tonic == Story.Tonic.DONE
		and Story.sanitize({"tonic": 9, "tonic_path": "x"}).tonic_path == "denounce" and Story.sanitize({"quack_days": 99}).quack_days == Story.QUACK_DAYS
		and Story.sanitize({"tonic_path": "accept"}).tonic_path == "", "bad tonic save data is sanitised")
	# accept: cash now, reputation collapse, closed on the 3rd day, no signature
	var base := Game.to_dict().duplicate(true)
	Game.money = 100
	Game.reputation = 3.0
	check(Game.tonic_choice("accept") and Game.money == 100 + Story.TONIC_CASH and Game.story.signatures.is_empty() and not Game.tonic_choice("accept"),
		"accept: +200 $ once, no signature")
	check(Catalog.lock_reason("honest_tonic") == "LOCK_STORY" and Story.tonic_steps(Game.story).back()[0] == "TONIC_END_ACCEPT", "accept: no Honest Tonic, journal says worst path")
	var day0 := Game.day
	check(Story.green_chance(Game.story, day0 + 1) > Story.green_chance(base.story, day0), "accept: green customers spike")
	for i in Story.TONIC_CLOSED_AFTER:
		Game.day += 1
		Game._story_morning()
	check(is_equal_approx(Game.reputation, 3.0 - Story.TONIC_REP_DROP * Story.TONIC_CLOSED_AFTER) and Game.saloon_closed() and Game.day == day0 + 3,
		"accept: reputation collapses, the sheriff closes the saloon on the 3rd day")
	Game._begin_prep()
	Game.open_saloon()
	check(Game.phase == Game.Phase.LAST_CALL, "closed day: the saloon closes at once")
	Game.day += 1
	check(not Game.saloon_closed() and Story.green_chance(Game.story, Game.day) == 0.0, "after the closure: open again, no more green")
	# denounce
	Game.from_dict(base.duplicate(true))
	var rep := Game.reputation
	check(Game.tonic_choice("denounce") and Game.story.signatures == ["hattie"] and Game.reputation > rep and Catalog.lock_reason("honest_tonic") == "",
		"denounce: Hattie's signature, Honest Tonic unlocked")
	check(Story.green_chance(Game.story, Game.day + 1) < Story.green_chance(base.story, Game.day) and Story.green_chance(Game.story, Game.day + 2) == 0.0
		and Story.tonic_closed_day(Game.story) == -1 and Game.staff.is_empty(), "denounce: the green fades, no closure, no dishwasher")
	# sabotage
	Game.from_dict(base.duplicate(true))
	rep = Game.reputation
	check(Game.tonic_choice("sabotage") and Game.story.signatures == ["hattie"] and Game.reputation >= rep + Story.TONIC_REP.sabotage - 0.001
		and Story.green_chance(Game.story, Game.day) == 0.0 and Game.story_flag("honest_tonic"), "sabotage: cured at once, signature, reputation, Honest Tonic")
	check(Game.staff.has("dishwasher") and Game.wages() == 0 and Game.story.quack_days == Story.QUACK_DAYS, "sabotage: Quackenbush washes mugs for free")
	d = Game.to_dict()
	Game.reset_new_game()
	Game.from_dict(JSON.parse_string(JSON.stringify(d)))
	check(Game.story.tonic_path == "sabotage" and Game.staff.has("dishwasher") and Game.story.quack_days == Story.QUACK_DAYS, "the outcome and the dishwasher survive a save")
	for i in Story.QUACK_DAYS - 1:
		Game.day += 1
		Game._story_morning()
	check(Game.staff.has("dishwasher"), "still washing on day 4")
	Game.day += 1
	Game._story_morning()
	check(not Game.staff.has("dishwasher") and Game.story.quack_days == 0, "after 5 days he leaves town")
	var drink := Catalog.get_drink("honest_tonic")
	check(drink.family == "cocktail" and drink.likes.size() >= 6 and drink.sell > drink.buy and tr(drink.name) != drink.name, "Honest Tonic: a popular, profitable drink")
	for k: String in ["NOTE_TONIC_START", "TONIC_LETTER", "TONIC_OFFER", "OPT_TONIC_ACCEPT", "OPT_TONIC_SABOTAGE_NEED", "GREEN_SAY_1", "GREEN_SAY_4", "GREEN_CURED",
			"DLG_NORA_TONIC", "QUACK_HOP", "TONIC_END_SABOTAGE", "OBJ_TONIC_ACCEPT", "STAFF_DISHWASHER_DESC", "LOCK_STORY", "INSIGHT_TONIC_CLOSED"]:
		check(tr(k) != k, "tonic string %s exists" % k)
	Game.reset_new_game()


## The tonic in the world: the crate, the guide, the offer, the chase, the cure, the dishwasher.
func test_tonic_world() -> void:
	Game.reset_new_game()
	for c in world.customers.get_children():
		c.queue_free()
	var d: StoryDirector = world.story
	Game.day = 6
	Game.start_tonic()
	d.sync_tonic()
	check(d.tonic_crate != null and d.tonic_crate.global_position.distance_to(world.buildings.stable.global_position) < 8.0 and d.guide != null,
		"symptoms: a crate behind the stable, a green customer by the doors")
	check(Dialogue.greeting(Residents.get_data("nora")) == "DLG_NORA_TONIC", "Nora: it's the doctor, I tell you")
	var path := NavigationServer3D.map_get_path(world.get_world_3d().navigation_map, StoryDirector.GUIDE_FROM, StoryDirector.TONIC_CRATE + Vector3(-1.2, 0, 0.4), true)
	check(path.size() > 2 and path[path.size() - 1].distance_to(StoryDirector.TONIC_CRATE) < 2.5, "the guide's walk follows the navmesh to the crate (%d points)" % path.size())
	world.player.global_position = d.guide.global_position + Vector3(0, 0, 1)
	d.follow_guide()
	check(d.guide_walking, "following the green customer")
	world.player.global_position = Vector3(-30, 0.05, 8)
	d.enabled = true
	check(await _until(func() -> bool:
		return not d.guide_walking and d.guide != null and d.guide.global_position.distance_to(StoryDirector.GUIDE_FROM) < 0.1,
		120), "lost him: the walk starts over")
	d.enabled = false
	Game.open_saloon()
	world._spawn_timer = INF
	world._trouble_sent = true
	var greens := 0
	for i in 20:
		if world.spawn_customer("traveler").green:
			greens += 1
	check(greens > 0 and greens < 20, "some customers come in green (%d / 20)" % greens)
	d.inspect_crate()
	check(Game.story.tonic == Story.Tonic.DILEMMA and d.quack != null and world.ui.is_modal_open(), "the crate: the letter and Quackenbush's offer")
	world.ui.close_modal()
	world.player.set_held("")
	check(not d.tonic_choice("sabotage"), "sabotage needs a sarsaparilla in hand")
	world.player.set_held("sarsaparilla")
	check(d.tonic_choice("sabotage") and world.player.held == "" and d.quack == null, "flasks swapped")
	check(not world.customers.get_children().any(func(c: Node) -> bool: return c is Customer and c.green), "everybody cured at once")
	await _frames(3)
	check(world.staff_root.get_children().any(func(n: Node) -> bool: return n.get_meta("staff_role", "") == "dishwasher"), "Quackenbush reports to the sink")
	d.sync_tonic()
	check(d.tonic_crate == null and d.guide == null, "quest done: crate and guide gone")
	# the chase (denounce)
	Game.story.tonic = Story.Tonic.DILEMMA
	Game.story.tonic_path = ""
	d.sync_tonic()
	var q := d.quack
	check(d.tonic_choice("denounce") and is_instance_valid(q) and Game.story.signatures == ["hattie"], "denounce: the chase starts")
	Engine.time_scale = 8.0
	var wq: WeakRef = weakref(q)
	q = null
	check(await _until(func() -> bool: return wq.get_ref() == null, 2000), "about 20 s later Amos has him")
	Engine.time_scale = 1.0
	for c in world.customers.get_children():
		c.queue_free()
	Game.reset_new_game()
	await _frames(3)


## The tornado in the world: prep tasks, HUD, green sky, the passage, damage, debris, cleanup.
func test_tornado_world() -> void:
	Game.reset_new_game()
	for c in world.customers.get_children():
		c.queue_free()
	var d: StoryDirector = world.story
	Game.day = 14
	Game.money = 100
	var t := d.start_tornado(false)
	check(t.step == Tornado.Step.PREP and t._shutters.size() == 4 and t._flyers.size() == 3 + Tornado.CLUTTER.size() + 1 and t.bessie != null
		and t.funnel != null, "prep: 4 shutters, 3 barrels + %d street things + Bessie loose, the funnel on the plain" % Tornado.CLUTTER.size())
	check(t.fx._pool.size() == TornadoFX.DEBRIS_POOL and t.fx._rings.size() == TornadoFX.RINGS and t.fx._puffs.instance_count == TornadoFX.PUFFS,
		"funnel FX: %d faceted rings, %d skirt puffs, %d pooled props orbiting" % [TornadoFX.RINGS, TornadoFX.PUFFS, TornadoFX.DEBRIS_POOL])
	var budget := 0
	for k: String in TornadoFX.PARTICLES:
		budget += int(TornadoFX.PARTICLES[k])
	check(budget <= TornadoFX.PARTICLE_CAP and TornadoFX.SHEET + TornadoFX.RAIN <= 250, "particle budget capped (%d funnel, Ultra)" % budget)
	Game.event = "tornado"
	Game.tutorial = 0
	check(world.ui._guide_text() == "", "no day-1 tutorial hint during a (forced) tornado")
	check(t.hud_text().contains("[ ]") and t.hud_text().contains("2:00"), "HUD: countdown and checklist")
	check(t._shutters[0].get_child(0).get_prompt(world.player) != "", "a shutter asks to be nailed")
	for i in Story.TORNADO_NAILS:
		t.nail(0)
	check(t.windows_nailed() == 1 and t._shutters[0].get_child(0).get_prompt(world.player) == "", "three blows: one shutter nailed")
	t.bring_in(t._barrels[0])
	check(t.barrels_in == 1 and not t._flyers.has(t._barrels[0]) and t._barrels[0].get_node_or_null("Solid") is StaticBody3D
		and (t._barrels[0].get_node("Solid") as StaticBody3D).collision_layer == 1, "one barrel brought inside, solid (world layer)")
	t.bessie.lasso()
	check(t.bessie_tied and not t._flyers.has(t.bessie) and t.hud_text().contains("[x]"), "Bessie tied (lasso)")
	await _frames(20)
	var hor: Color = DayNight.sample(Game.hour()).hor
	world.day_night.storm = 1.0
	world.day_night.update_now()
	check(world.env.fog_light_color.is_equal_approx(Color(DayNight.STORM.fog)) and not hor.is_equal_approx(Color(DayNight.STORM.hor)), "storm 1: the green palette replaces the hour's")
	world.day_night.storm = 0.0
	await _frames(20)
	check(world.day_night.storm > 0.0, "the sky turns green over a few seconds")
	check(not Tornado.passage_ready(0, 0.0, 0.0) and Tornado.passage_ready(1, 0.0, 0.0) and not Tornado.passage_ready(0, Tornado.OPEN_GRACE - 1.0, 5.0)
		and Tornado.passage_ready(0, Tornado.OPEN_GRACE, 0.0) and Tornado.passage_ready(0, 0.0, Tornado.WAIT_MAX),
		"the funnel waits for an audience: someone seated, doors open %d s, or %d s at most" % [Tornado.OPEN_GRACE, Tornado.WAIT_MAX])
	t.time_left = 0.01
	await _frames(3)
	check(t.step == Tornado.Step.PREP and t.hud_text().contains(tr("TORNADO_HUD_WAIT")), "countdown over, doors closed, nobody seated: it waits")
	t._waited = Tornado.WAIT_MAX
	await _frames(3)
	check(t.step == Tornado.Step.PASSAGE and world.sim.hiding, "the passage: the town hides")
	check(world.ui._notes.get_child_count() <= 2, "the stale prep toasts are cleared (%d left)" % world.ui._notes.get_child_count())
	for i in 70: # step the passage by hand (no time scale: other tests' timers stay put)
		if t.step == Tornado.Step.PASSAGE:
			t._process(0.5)
	check(t.step == Tornado.Step.AFTER, "the funnel crosses the street")
	check(t._flyers.is_empty() and t._barrels[1].process_mode == Node.PROCESS_MODE_DISABLED and t._barrels[0].process_mode != Node.PROCESS_MODE_DISABLED
		and t.bessie.process_mode != Node.PROCESS_MODE_DISABLED, "the barrels left out flew away; the tied cow and the barrel inside stayed")
	var expect := Story.tornado_damage(3, 2, true)
	var broken := world.tables.filter(func(x: SaloonTable) -> bool: return x.broken)
	check(Game.story.broken == expect and broken.size() == expect and Game.story_flag("tornado_14"), "damage: %d tables broken" % expect)
	check(d.debris.has("piano") and d.debris.has("tub") and not d.debris.has("cow") and d.debris.piano.global_position.y > 2.5,
		"debris lands: the piano on a roof, Ezra in his tub (piano at %.1f m)" % d.debris.piano.global_position.y)
	var dummy := Node.new()
	var on_broken := 0
	for i in 40:
		var s := world.claim_seat(dummy)
		if not s.is_empty() and s.table.broken:
			on_broken += 1
		world.release_seat(dummy)
	dummy.free()
	check(on_broken == 0 and broken.all(func(x: SaloonTable) -> bool: return x.free_seat() == -1), "nobody sits at a broken table")
	broken[0]._on_interacted(world.player)
	check(not broken[0].broken and Game.story.broken == expect - 1 and Game.money == 100 - Story.REPAIR_COST, "E on a broken table: repaired for 15 $")
	var ezra: Resident = world.sim.residents.filter(func(r: Resident) -> bool: return String(r.data.id) == "ezra")[0]
	check(ezra.at_home and ezra.get_meta("kept", false), "only one Ezra: the walking one stays home while he sits in his tub")
	Game.take_debris("tub")
	d.sync_debris()
	check(not d.debris.has("tub") and not ezra.get_meta("kept", true), "Ezra's tub handed back: gone from the street, Ezra walks again")
	Game.event = ""
	d._morning()
	await _frames(3)
	check(d.tornado == null and world.day_night.storm == 0.0 and not world.sim.hiding, "next morning: clean sky, the tornado props are gone")
	check(StoryDirector.tornado_hour() == Story.TORNADO_HOUR, "prep starts at 14:00 (or when the doors open)")
	Game.reset_new_game()
	d.sync_debris()
	d.sync_broken()
	await _frames(2)


## Monday raid and ambush in the world: each counter, the till, the poster, the bandits.
func test_raid_world() -> void:
	Game.reset_new_game()
	for c in world.customers.get_children():
		c.queue_free()
	var d: StoryDirector = world.story
	Game.day = 14
	Game.money = 100
	var r := d.start_raid(false)
	check(r.raiders.size() == 4 and r.raiders[0].boss and world.sim.hiding, "Act III raid: 4 raiders, the town hides")
	world.player.set_held("beer_classic")
	check(r.raiders[1].prompt(world.player) != "", "a raider can be offered a drink")
	r.raiders[1].use(world.player)
	check(r.raiders[1].out == "served" and world.player.held == "", "served: coffee break")
	r.raiders[2].use(world.player)
	check(r.raiders[2].out == "roped", "a henchman gets roped")
	var t := r.time_left
	var dog: Animal = world.get_node("Animals").get_children().filter(func(a: Node) -> bool: return a is Animal and a.kind == "dog")[0]
	r.release_dog(dog)
	await _frames(5)
	check(r.dog_used and r._calm > 0.0 and r.time_left >= t - 0.01 and r.raiders[0].tag.text == tr("RAID_SCREAM"), "the dog: Mortimer on his barrel, the clock stops")
	r._calm = 0.01
	await _frames(3)
	check(dog.process_mode == Node.PROCESS_MODE_INHERIT, "the dog goes back to his business")
	r.call_sheriff()
	r.sheriff_in = 0.01
	await _frames(3)
	check(r.done and r.raiders_left() == 0 and Game.money == 127 and Game.story.raids_won == 1, "the sheriff ends it: half the bounty")
	r.queue_free()
	Game.day = 21
	r = d.start_raid(false)
	check(r.raiders.size() == 6, "Act IV: 6 raiders")
	var cash := Game.money
	check(r.raiders[0].resolve_incident("duel_won") != "" and r.raiders_left() == 0, "Mortimer loses the duel: the gang faints out of solidarity")
	await _frames(3)
	check(r.done and Game.money == cash + 80 and Game.story.raids_won == 2, "duel: full bounty")
	r.queue_free()
	Game.day = 28
	r = d.start_raid(false)
	world.player.set_held("beer_classic")
	for x: Raid.Raider in r.raiders:
		world.player.set_held("beer_classic")
		r.serve(x, world.player)
	cash = Game.money
	await _until(func() -> bool: return r.done, 600)
	check(r.done and Game.money == cash + 80 + Story.RAID_TIP * 6, "every raider served: they win nothing but leave a tip")
	r.queue_free()
	Game.day = 35
	Game.money = 200
	r = d.start_raid(false)
	r.time_left = 0.01
	await _until(func() -> bool: return r.done, 600) # headless frames can last under a millisecond
	check(r.done and Game.money == 150 and Game.story.raids_won == 3, "the clock runs out: the till is robbed (money %d, won %d, done %s)" % [Game.money, Game.story.raids_won, r.done])
	r.queue_free()
	await _frames(2)
	check(not world.sim.hiding, "the raid is over: residents come out")
	Game.story.raids_won = 0
	d.sync_wanted()
	var first := d._wanted.text
	Game.story.raids_won = 9
	d.sync_wanted()
	check(first.contains("500") and d._wanted.text.contains(tr("WANTED_PIE")) and d._wanted.text.contains("9"), "WANTED poster: 500 $ down to 2 $ - or a pie")
	# ambush bandits
	Game.orders = [{"id": "beer_classic", "qty": 12, "trains": 2, "ambush": true}]
	d.sync_ambush()
	var n := d.bandits.size()
	check(n >= 2 and n <= 3, "bandits hide on the west road (%d)" % n)
	for b: CharacterVisual in d.bandits.duplicate():
		d.spot_bandit(b)
	d.sync_ambush()
	check(d.bandits.is_empty() and not Game.orders[0].has("ambush"), "all bandits spotted: the delivery is safe")
	Game.reset_new_game()
	await _frames(2)


## The robberies in the world: the platform passengers, the Gentleman at the bar, traps, flour, 17:00, the duel.
func test_robbery_world() -> void:
	Game.reset_new_game()
	var d: StoryDirector = world.story
	Game.day = 16
	Game.money = 100
	var t := d.start_train_robbery()
	var fakes := t.passengers.filter(func(p: TrainRobbery.Passenger) -> bool: return p.data.fake)
	check(t.passengers.size() == Story.train_passengers(16).size() and Game.clock_hold and t.hud_text() != "", "the 15:30: passengers on the platform, the clock holds")
	var real: TrainRobbery.Passenger = t.passengers.filter(func(p: TrainRobbery.Passenger) -> bool: return not p.data.fake)[0]
	check(not t.accuse(real) and real.out == "outraged" and not t.accuse(real) and real.prompt(world.player) != "", "a real lady: outraged, once")
	world.ui.open_passenger(fakes[0])
	check(world.ui.is_modal_open(), "the talk window opens")
	world.ui.close_modal()
	for p: TrainRobbery.Passenger in fakes:
		t.accuse(p)
	check(t.done and fakes.all(func(p: TrainRobbery.Passenger) -> bool: return p.out == "unmasked") and Game.money == 100 + Story.TRAIN_BOUNTY
		and Game.story.evidence.has(Story.EVIDENCE_MAP) and not Game.clock_hold, "every fake unmasked: the safe opens, the clock runs again")
	t.queue_free()
	Game.day = 30
	t = d.start_train_robbery()
	t.time_left = 0.01
	await _until(func() -> bool: return t.done, 300)
	check(t.done and Game.story_flag("train_30") and Game.story.loco_day == 31 and not Game.clock_hold, "departure: they keep the locomotive")
	t.queue_free()
	Game.day = 31
	d.sync_loco()
	check(d._loco != null, "the locomotive in the churchyard")
	Game.day = 32
	d.sync_loco()
	check(d._loco == null, "gone the day after")
	# the bank
	Game.reset_new_game()
	Game.day = 23
	Game.money = 100
	Game.phase = Game.Phase.PREP
	var b := d.start_bank_robbery()
	var pl := world.player
	check(b.gent.prompt(pl) == tr("PROMPT_GENT_TALK"), "the Gentleman at the bar: talk")
	b.gent.use(pl)
	for i in Story.BANK_SLEEP:
		pl.set_held("beer_classic")
		check(b.gent.prompt(pl).contains("%d / %d" % [i + 1, Story.BANK_SLEEP]), "serve prompt shows the count")
		b.gent.use(pl)
	check(b.asleep() and b.gent.prompt(pl) == tr("PROMPT_GENT_READ"), "3 drinks: asleep over the notebook")
	b.gent.use(pl)
	check(world.ui.is_modal_open() and Story.bank_preps(Game.story, 23).has("notebook") and b._spots.size() == 2 and b._sack != null, "notebook read: trap spots and the gold bag appear")
	world.ui.close_modal()
	check(b.place_trap("banana") and b.place_trap("molasses") and not b.place_trap("banana") and b.swap_gold(), "both traps and the flour swap")
	Game.phase = Game.Phase.OPEN
	await _until(func() -> bool: return b.step != BankRobbery.Step.SCOUT, 300)
	check(b.step == BankRobbery.Step.GONE and not b.gent.visible, "the saloon opens: he leaves")
	Game.forced_hour = 17.05
	await _until(func() -> bool: return b.step != BankRobbery.Step.GONE, 300)
	check(b.step == BankRobbery.Step.EXIT and b.gent.prompt(pl) == tr("PROMPT_GENT_DUEL"), "17:00: out of the bank, the duel window")
	b._wait = 0.01
	Engine.time_scale = 8.0
	check(await _until(func() -> bool: return b.step == BankRobbery.Step.DONE), "he runs into the traps")
	Engine.time_scale = 1.0
	check(b.outcome == "flour" and Game.money == 100 + Story.BANK_BOUNTY.flour and Game.story.evidence.has(Story.EVIDENCE_CONTRACT), "trough and flour: the best bounty")
	b.queue_free()
	Game.day = 40
	Game.phase = Game.Phase.OPEN
	b = d.start_bank_robbery()
	await _until(func() -> bool: return b.step == BankRobbery.Step.EXIT, 300)
	check(b.step == BankRobbery.Step.EXIT, "forced late: straight to the bank")
	var cash := Game.money
	check(b.gent.resolve_incident("duel_won") != "" and b.outcome == "duel" and Game.money == cash + Story.BANK_BOUNTY.duel, "duel at the exit: he faints, smaller bounty")
	b.queue_free()
	Game.forced_hour = -1.0
	Game.reset_new_game()
	await _frames(2)


## Act I scenes in the world: Bessie on the bank porch, the hygiene inspection, the sheriff's visit.
func test_story_world() -> void:
	Game.reset_new_game()
	for c in world.customers.get_children():
		c.queue_free()
	var d: StoryDirector = world.story
	d.enabled = true
	Game.day = 3
	Game._begin_prep()
	check(d.bessie != null and d.bessie.global_position.distance_to(world.buildings.bank.global_position) < 6.0, "day 3: Bessie waits on the bank porch")
	if d.bessie:
		d.bessie.lasso()
	check(Game.story_flag("bessie") and Game.story.signatures == ["ambrose"], "roping Bessie gives the Reverend's signature")
	Game.day = 6
	Game._begin_prep()
	check(d.bessie != null and d.bessie.global_position.distance_to(world.buildings[Story.BESSIE_SPOTS[Story.bessie_encore(6, Game.story.flags)]].global_position) < 6.0,
		"day 6: Bessie shows up somewhere silly")
	var cash := Game.money
	if d.bessie:
		d.bessie.lasso()
	check(Game.money == cash + Story.BESSIE_TIP and Game.story.signatures.size() == 1, "roping her again: a small tip, no new signature")
	# Ezra's bailiff: SEIZED tables refused by customers until the late payment is made
	Game.story.payments = [Story.Pay.MISSED, 0, 0]
	d.sync_seized()
	check(world.tables[0].seized and world.tables[1].seized and not world.tables[2].seized, "a missed payment: 2 tables labelled SEIZED")
	check(is_instance_valid(d._seizure_notice) and d._seizure_notice.visible, "missed payment posts the wall notice")
	for t: SaloonTable in world.tables:
		t.set_dirty(false)
		for st: Dictionary in t.seats:
			st.occupant = null
	var dummy := Node.new()
	var picks := {}
	for i in 12:
		var seat := world.claim_seat(dummy)
		if not seat.is_empty():
			picks[seat.table] = true
		world.release_seat(dummy)
	dummy.free()
	check(not picks.is_empty() and not picks.has(world.tables[0]) and not picks.has(world.tables[1]), "customers only sit at unseized tables")
	Game.story.payments = [Story.Pay.PAID, 0, 0]
	d.sync_seized()
	check(not world.tables.any(func(t: SaloonTable) -> bool: return t.seized), "paid at the bank: labels removed")
	check(is_instance_valid(d._seizure_notice) and not d._seizure_notice.visible, "paid instalment hides the wall notice")
	# comic events
	Game.event = "gold_rush"
	Game.open_saloon()
	world._spawn_timer = 99999.0
	world._trouble_sent = true
	check(world.gold_rush_out() and not world.can_admit_resident(), "gold rush: nobody comes in before 18:00")
	Game.event = "photographer"
	d.start_photo()
	d.photo_left = 0.01
	await _until(func() -> bool: return d._photo_hung, 600)
	check(Game.story_flag("photo") and d._photo_hung, "standing still: the photo hangs on the saloon wall")
	Game.event = ""
	Game.story.flags.erase("photo")
	Game.day = Story.INSPECTION_DAY
	Game._begin_prep()
	Game.open_saloon()
	world._spawn_timer = 99999.0
	world._trouble_sent = true
	d.start_inspection()
	check(world.tables.any(func(t: SaloonTable) -> bool: return t.dirty), "the inspector always finds dirty mugs")
	var rep := Game.reputation
	d.inspect_left = 0.01
	check(await _until(func() -> bool: return Game.story_flag("inspection"), 120)
		and Game.reputation < rep, "a dirty mug at the deadline: reputation drops")
	check(world.get_children().filter(func(n: Node) -> bool: return n is CharacterVisual).size() >= 2, "the inspector faints and Cornelius comes to measure")
	d.sheriff_visit()
	var cs: Node = world.get_children().filter(func(n: Node) -> bool: return n is Cutscene).back()
	check(cs != null and Game.story_flag("sheriff_visit") and Game.ui_blocking, "the sheriff's visit takes the screen")
	cs.skipping = true
	check(await _until(func() -> bool: return not world.get_children().any(func(n: Node) -> bool: return n is Cutscene), 600) and not Game.ui_blocking,
		"the sheriff's visit gives the screen back")
	d.enabled = false
	Game.reset_new_game()
	for c in world.customers.get_children():
		c.queue_free()
	await _frames(2)


# ------------------------------------------------------------------ world
func test_world_and_nav() -> void:
	Game.reset_new_game()
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	world.story.enabled = false # scripted story scenes only in test_story_world
	var map := world.get_world_3d().navigation_map
	await _until(func() -> bool: return NavigationServer3D.map_get_iteration_id(map) > 0, 120)
	await _frames(2)
	check(world.player != null, "player spawned")
	check(world.tables.size() == SaloonWorld.BASE_TABLES, "%d base tables" % SaloonWorld.BASE_TABLES)
	test_forge_furniture()
	var target: Vector3 = world.tables[0].seats[0].approach
	# region sync is asynchronous: poll until the baked mesh is queryable
	var path := PackedVector3Array()
	for i in 300:
		path = NavigationServer3D.map_get_path(map, world.SPAWNS[0], target, true)
		if path.size() > 1:
			break
		await get_tree().physics_frame
	check(path.size() > 1, "navmesh path exists")
	if path.size() > 1:
		check(path[path.size() - 1].distance_to(target) < 0.8, "path reaches the seat (end %s)" % path[path.size() - 1])
	world._spawn_timer = 99999.0
	world._trouble_sent = true


func test_forge_furniture() -> void:
	for id: String in SaloonWorld.FORGE_PILOT:
		var model: PackedScene = load("res://assets/forge_pilot/%s.glb" % id)
		var scene := model.instantiate() as Node3D
		Visuals.apply_forge_palette(scene)
		var count := 0
		for mesh: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			for i in mesh.mesh.get_surface_count():
				var mat := mesh.mesh.surface_get_material(i) as BaseMaterial3D
				if mat != null and mat.resource_name.begins_with("ForgePalette_"):
					count += 1
					var colors: Variant = mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
					check(mat.vertex_color_use_as_albedo and colors != null and not colors.is_empty(),
						"%s palette surface has active vertex colors" % id)
		check(count > 0, "%s has staged palette surfaces" % id)
		scene.free()
	var table := world.tables[0]
	var center := table.global_position
	var seat: Vector3 = table.seats[0].pos
	for point in [Vector3(-4, 0, -4.5), center, seat]:
		var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 1.2, point + Vector3.UP * 0.15, 1)
		check(not world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(),
			"furniture remains solid at %s" % point)


## Every town building is enterable: a navmesh path leads from the street to a spot inside,
## the hotel's upper floor is reachable by its stairs, and the walls are solid.
func test_buildings() -> void:
	var map := world.get_world_3d().navigation_map
	var kinds := ["bank", "sheriff", "offices", "post_office", "general_store", "barber", "undertaker",
		"hotel", "stable", "church", "station", "ranch_stable", "gunsmith"]
	check(world.buildings.size() == kinds.size(), "%d enterable buildings" % world.buildings.size())
	world.sim.set_doors_locked(false) # closed shops block their doorway; the layout test needs it clear
	await _frames(3)
	for kind: String in kinds:
		var b: Building = world.buildings.get(kind)
		if b == null:
			check(false, "building %s exists" % kind)
			continue
		check(b.spots.size() >= 2 and b.work_spot != Vector3.ZERO, "%s has visitor and owner spots" % kind)
		var goal := b.to_global(b.spots[0])
		var path := NavigationServer3D.map_get_path(map, world.SPAWNS[0], goal, true)
		check(path.size() > 1 and path[path.size() - 1].distance_to(goal) < 0.8,
			"%s interior reachable (end %s, goal %s)" % [kind, path[path.size() - 1] if path.size() > 0 else "-", goal])
		var c := b.to_global(b.interior.get_center())
		var out := b.to_global(Vector3(b.interior.get_center().x, b.interior.position.y + 1.2, b.interior.end.z + 2.0))
		var hit := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			Vector3(c.x, out.y, c.z), out, 1))
		check(not hit.is_empty(), "%s back wall is solid" % kind)
		var roof := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			c, c + Vector3.UP * 12.0, 1))
		check(not roof.is_empty(), "%s has a roof over its interior" % kind)
		for y: float in [0.5, 1.5]: # nothing blocks the doorway
			var fl: float = b.info.floor
			var r := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
				b.to_global(Vector3(b.door_x, fl + y, b.door_z - 0.6)), b.to_global(Vector3(b.door_x, fl + y, b.interior.position.z + 0.6)), 1))
			check(r.is_empty(), "%s doorway clear at +%.1f m (hit %s)" % [kind, y, b.to_local(r.position) if not r.is_empty() else ""])
	var sheriff: Building = world.buildings.get("sheriff")
	if sheriff:
		var faces := sheriff.interior_root.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return n.has_meta("wanted_face"))
		check(faces.size() == 3 and faces.all(func(f: MeshInstance3D) -> bool:
			return (f.material_override as StandardMaterial3D).albedo_texture != null), "wanted board shows 3 printed portraits (%d)" % faces.size())
	var chapel: Building = world.buildings.get("church")
	if chapel: # owner concept: open timber roof (no flat ceiling), organ gallery, candle-lit chandeliers
		check(chapel.info.get("vault", false) and chapel.interior_root.find_child("OrganGallery", false, false) != null
			and chapel.lights.size() >= 5, "chapel: vaulted roof, organ gallery, %d candle lights" % chapel.lights.size())
		var up := world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(
			chapel.to_global(chapel.at(0.0, 2.0, 4.0)), chapel.to_global(chapel.at(0.0, 2.0, 5.2)), 1))
		check(up.is_empty(), "chapel: nothing closes the room at the lining top (open roof)")
	# style pass (tools/refs/convert_refs.py stylize): one vertex-coloured palette material per building
	for b: Node in world.level.get_children():
		if not b is Building:
			continue
		for mi: MeshInstance3D in b.get_child(0).find_children("*", "MeshInstance3D", true, false):
			var m := mi.mesh.surface_get_material(0) as BaseMaterial3D # extra surfaces: glowing ones only (lanterns, stained glass)
			var lit := range(1, mi.mesh.get_surface_count()).all(func(i: int) -> bool:
				var e := mi.mesh.surface_get_material(i) as BaseMaterial3D
				return e != null and e.emission_enabled)
			check(m != null and m.resource_name == "ForgePalette_town" and m.vertex_color_use_as_albedo
				and lit and mi.mesh.get_surface_count() <= 7, "%s/%s uses the stylized town material" % [b.name, mi.name])
	var gazette: Building = world.buildings.get("offices")
	if gazette:
		var labels := gazette.find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
		check(labels.has(tr("SIGN_GAZETTE")) and labels.has(tr("SIGN_GAZETTE_SMALL")), "the Gazette shows its sign (%s)" % [labels])
		var press := gazette.interior_root.get_children().filter(func(n: Node) -> bool:
			return n.get_child_count() > 0 and String(n.get_child(n.get_child_count() - 1).scene_file_path).ends_with("printing_press.glb"))
		check(press.size() == 1, "the Gazette has its printing press")
	var ranch: Building = world.buildings.get("ranch_stable") # ranch stables (owner concept)
	check(ranch != null, "the ranch stables are an enterable building")
	if ranch:
		var labels := ranch.find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
		check(labels.has(tr("SIGN_RANCH_STABLES")) and labels.has(tr("SIGN_RANCH_STABLES_SMALL")), "the ranch stables show their sign (%s)" % [labels])
		var horses := ranch.interior_root.get_children().filter(func(n: Node) -> bool:
			return n.get_child_count() > 0 and String(n.get_child(n.get_child_count() - 1).scene_file_path).ends_with("horse.glb"))
		check(horses.size() == 4, "the ranch stables keep four horses (%d)" % horses.size())
		check(ranch.global_position.distance_to(world.buildings["stable"].global_position) > 20.0, "ranch stables stand apart from the town stable")
	var exterior := world.find_children("*", "", true, false).filter(func(n: Node) -> bool:
		return String(n.scene_file_path).ends_with("saloon_exterior.glb"))
	check(exterior.size() == 1, "the saloon has its two-storey exterior (owner concept)")
	if exterior.size() == 1:
		var texts: Array = (exterior[0] as Node).find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
		check(texts.has("SALOON") and texts.has(tr("SIGN_SALOON_SMALL")), "the saloon front shows SALOON and HOW TO DRINK (%s)" % [texts])
	var depot: Building = world.buildings.get("station") # Dusty Spur station (owner concept)
	if depot:
		var labels := depot.find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
		check(labels.has(tr("SIGN_STATION")) and labels.has(tr("STATION_TICKETS")), "the station shows its sign and ticket board (%s)" % [labels])
		var rows := depot.find_child("TimetableRows", true, false) as Label3D
		check(rows != null and rows.text.get_slice_count("\n") == Game.TRAINS.size(), "the station timetable lists every train")
		check(depot.clock_hands.size() == 2, "the station clock has two hands")
		await _frames(2)
		var hour_hand := depot.clock_hands.filter(func(c: Node3D) -> bool: return c.name.begins_with("ClockHour"))
		check(hour_hand.size() == 1 and absf(angle_difference(hour_hand[0].rotation.z, TAU * fposmod(Game.hour(), 12.0) / 12.0)) < 0.05,
			"the station clock shows the game time")
	if sheriff: # the office from the owner's concept: painted sign, the cage and its bars
		var sl := sheriff.find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
		check(sl.has(tr("SIGN_SHERIFF")), "the sheriff's office shows its sign (%s)" % [sl])
		var cage := sheriff.interior_root.get_node_or_null("JailCage")
		check(cage != null and cage is StaticBody3D and cage.find_children("*", "CollisionShape3D", true, false).size() >= 2,
			"the sheriff's office has its jail cage with solid bars")
	var mill := world.level.get_node_or_null("town_windmill") as Building
	check(mill != null and mill.rotors.size() == 1 and mill.day_night != null, "the windmill has a rotor driven by the wind")
	if mill and not mill.rotors.is_empty():
		var rotor := mill.rotors[0] as MeshInstance3D
		var blades := rotor.get_aabb()
		check(blades.position.y < -1.5 and blades.end.y > 1.5,
			"the rotor mesh includes the lower and upper blade tips")
		for shell: MeshInstance3D in mill.find_children("*", "MeshInstance3D", true, false):
			if shell != rotor:
				check((shell.global_transform * shell.get_aabb()).end.y < rotor.global_position.y + 0.9,
					"the static tower has no upper blade fragments")
		var before := rotor.transform.basis
		await _frames(10)
		check(not rotor.transform.basis.is_equal_approx(before), "the windmill blades turn")
	var hotel: Building = world.buildings.get("hotel")
	if hotel:
		var up := hotel.to_global(hotel.at(-hotel.half_width() + 2.2, 2.0, 3.3)) # corridor
		var path := NavigationServer3D.map_get_path(map, world.SPAWNS[0], up, true)
		check(path.size() > 1 and path[path.size() - 1].distance_to(up) < 0.8, "hotel upper floor reachable by the stairs")


func test_town_layout() -> void:
	check(Town.at(Vector3(0.6, 0, -2.7)) == Vector3(0.6, 0, -2.7) and Town.at(Vector3(0, 0, 3.5)) == Vector3(0, 0, 3.5),
		"the saloon lot never moves")
	var bank := Town.shift("bank")
	check(Town.at(Vector3(-17.0, 1.2, 13.0)) == Vector3(-17.0, 1.2, 13.0) + bank, "a point on a lot moves with it (rigid)")
	var mono := true
	for i in 200:
		var a := -70.0 + i * 0.7
		mono = mono and Town.wx(a + 0.7) - Town.wx(a) >= 0.7 - 0.001 and Town.wz(a + 0.7) - Town.wz(a) >= 0.7 - 0.001
	check(mono, "open ground only stretches (monotonic, slope >= 1)")
	var lots: Array = Town.LOTS.keys()
	var overlap := false
	for i in lots.size():
		for j in range(i + 1, lots.size()):
			var ra := _lot_rect(lots[i])
			var rb := _lot_rect(lots[j])
			overlap = overlap or ra.grow(-0.05).intersects(rb.grow(-0.05))
	check(not overlap, "spread lots never overlap")
	var row := ["undertaker", "bank", "post_office", "general_store", "sheriff", "hotel"]
	var gaps_ok := true
	for i in range(1, row.size()):
		gaps_ok = gaps_ok and _lot_rect(row[i]).position.x - _lot_rect(row[i - 1]).end.x > 5.0
	check(gaps_ok, "north row keeps its order with alleys wider than 5 m")
	check(_lot_rect("general_store").position.y - _lot_rect("saloon").end.y > 12.0, "the main street is wide (saloon porch to the store)")
	check(world.buildings["bank"].global_position.distance_to(Vector3(-18, 0, 16.6) + bank) < 0.01, "the bank stands on its spread lot")


func _lot_rect(id: String) -> Rect2:
	var r: Array = Town.LOTS[id][1]
	var s := Town.shift(id)
	return Rect2(r[0] + s.x, r[1] + s.z, r[2] - r[0], r[3] - r[1])


func test_town_sim() -> void:
	var sim: TownSim = world.sim
	var fh := Game.forced_hour
	Game.forced_hour = 3.0
	var knock_prompts: Array = world.buildings["bank"].find_children("*", "Interactable", true, false).map(func(n: Interactable) -> String: return n.get_prompt(world.player))
	check(knock_prompts.any(func(t: String) -> bool: return t.contains(sim.hours_text("bank"))) or not sim.lock_doors, "a closed shop door tells its hours")
	Game.forced_hour = fh
	var pp := world.player.global_position
	var bank: Building = world.buildings["bank"]
	var lining := bank.interior_root.get_node("Lining")
	var wall := lining.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	check(wall.visibility_range_end == 0.0, "building lining stays visible at a distance")
	var furniture := bank.interior_root.find_children("*", "MeshInstance3D", true, false)
	check(furniture.any(func(mesh: MeshInstance3D) -> bool:
		return mesh.visibility_range_end > 0.0 and mesh.visibility_range_end_margin > 0.0),
		"furnished interiors use a gradual distance fade")
	var talkers := sim.residents.filter(func(r: Node) -> bool: return r.bubble != null)
	var speech: Label3D = talkers[0].bubble if not talkers.is_empty() else null
	check(speech != null and not speech.fixed_size and speech.visibility_range_end < 10.0 and speech.visibility_range_end > 0.0,
		"street speech shrinks in perspective and only renders nearby")
	world.player.global_position = bank.global_transform * bank.interior.get_center()
	world.player.global_position.y = bank.global_position.y + 0.05
	var wood_in := world.player.on_wood()
	world.player.global_position = Vector3(-15, 0.05, 6)
	check(wood_in and not world.player.on_wood(), "footsteps: wood inside a shop, sand in the street")
	world.player.global_position = pp
	var missing := []
	for t: String in ["train", "trouble", "saloon_good", "saloon_mid", "saloon_new", "morning", "noon", "evening", "night"]:
		for n in range(1, TownSim.CONVO_PAIRS + 1):
			for side: String in ["_A", "_B"]:
				var k := "CONVO_%s_%d%s" % [t.to_upper(), n, side]
				if tr(k) == k:
					missing.append(k)
	check(missing.is_empty(), "every conversation topic has its lines (%s)" % [missing])
	for ev: String in Game.EVENTS:
		check(tr("CONVO_EVENT_%s_A" % ev.to_upper()) != "CONVO_EVENT_%s_A" % ev.to_upper(), "the town talks about event %s" % ev)
	var rel_missing := []
	for r: Array in Residents.RELATIONS:
		for n in [1, 2]:
			for side: String in ["_A", "_B"]:
				var k := "REL_%s_%s_%d%s" % [String(r[0]).to_upper(), String(r[1]).to_upper(), n, side]
				if tr(k) == k:
					rel_missing.append(k)
	check(rel_missing.is_empty() and Residents.relation("billy", "amos")[0] == "rival" and Residents.relation("amos", "nora").is_empty(), "relations have their own lines (%s)" % [rel_missing])
	var rel_seen := false
	for i in 12:
		var rc := sim.conversation("Silas", "Gus", "silas", "gus")
		if String(rc.lines[2][1]) in [tr("REL_SILAS_GUS_1_A"), tr("REL_SILAS_GUS_2_A")]:
			rel_seen = true
	check(rel_seen, "friends talk about their own business")
	var convo := sim.conversation("Ada", "Bo")
	check(convo.lines.size() == 4 and "Bo" in String(convo.lines[0][1]) and "Ada" in String(convo.lines[1][1]), "conversations greet each other by name (%s)" % convo.topic)
	var kinds := world.get_node("Animals").get_children().map(func(n: Node) -> String: return n.kind)
	check(kinds.has("rooster") and kinds.has("donkey") and kinds.has("rabbit"), "V2 species live in town")
	check(sim.residents.size() == Residents.ROSTER.size(), "all residents registered")
	var hands := Residents.ROSTER.filter(func(d: Dictionary) -> bool: return d.job == "ranch_stable")
	check(hands.size() == 1 and world.buildings.has("ranch_stable"), "the ranch stables have their stable hand")
	check(sim.seats.size() == 8, "street bench seats")
	Game.reset_new_game()
	sim.set_doors_locked(true)
	Game.prep_time = 0.0
	await _frames(3)
	check(not sim.is_open("bank") and sim.is_open("hotel"), "bank closed at 06:00, hotel open")
	Engine.time_scale = 4.0
	Game.prep_time = 60.0 # 10:00
	var amos: Resident = sim.residents[0]
	var bank_keeper: Resident = sim.residents[1]
	var spot: Vector3 = world.buildings.bank.to_global(world.buildings.bank.work_spot)
	var ok := await _until(func() -> bool:
		Game.prep_time = minf(Game.prep_time, 100.0) # hold the morning
		return bank_keeper.is_inside_tree() and bank_keeper.global_position.distance_to(spot) < 1.5 and not bank_keeper.at_home, 4000)
	check(ok, "the banker walks to the bank counter ")
	check(bank_keeper.visible and bank_keeper.activity == "work", "banker is working")
	var hank: Resident = sim.residents.filter(func(x: Resident) -> bool: return x.data.id == "hank")[0]
	var ranch: Building = world.buildings.ranch_stable
	var hank_spot := ranch.to_global(ranch.work_spot)
	ok = await _until(func() -> bool:
		Game.prep_time = minf(Game.prep_time, 100.0)
		return hank.is_inside_tree() and not hank.at_home and hank.global_position.distance_to(hank_spot) < 1.5, 4000)
	check(ok, "Hank walks to his post in the ranch stables (%s at %s)" % [hank.activity, hank.global_position])
	var sister: Resident = sim.residents.filter(func(x: Resident) -> bool: return x.data.id == "adaeze")[0]
	var church: Building = world.buildings.church
	ok = await _until(func() -> bool:
		Game.prep_time = minf(Game.prep_time, 100.0)
		return sister.is_inside_tree() and not sister.at_home and sister.global_position.distance_to(church.entrance(false)) < 3.5 \
			and church.interior_distance(sister.global_position) > 0.5, 4000)
	check(ok, "the woman of Iduna stands outside, beside the church door (%s at %s)" % [sister.activity, sister.global_position])
	check(sister.visual.look.parts.has("Hat_Headband") and sister.visual.look.parts.has("Acc_Collar"), "Iduna headband and collar")
	var present := sim.residents.filter(func(r: Resident) -> bool: return not r.at_home).size()
	check(present >= 8, "most residents are out at 10:00 (%d)" % present)
	var in_town := sim.residents.filter(func(r: Resident) -> bool:
		return not r.at_home and world.get_world_3d() != null and r.global_position.y > -1.0)
	check(in_town.size() == present, "nobody fell through the world")
	Engine.time_scale = 1.0
	# saloon: a resident becomes a customer with their own name
	Game.open_saloon()
	var r: Resident = sim.residents[2]
	r.appear_at(Vector3(0, 0.05, 3.0))
	world.admit_resident(r)
	check(r.at_home and r.get_meta("in_saloon"), "resident hidden while in the saloon")
	var c: Customer = world.customers.get_child(world.customers.get_child_count() - 1)
	check(c.display_name == r.data.name and c.data.drink == r.data.prefs[0], "customer keeps resident identity and drink")
	# Rosalie plays the bought piano in the evening (from day 4, no musician hired)
	var rosalie: Resident = sim.residents.filter(func(x: Resident) -> bool: return x.data.id == "rosalie")[0]
	var kept_day := Game.day
	Game.day = Story.ROSALIE_DAY
	Game.upgrades["piano"] = 1
	check(sim.plays_piano(), "piano bought, saloon open: Rosalie will play")
	Game.forced_hour = 19.0 # her evening: the sim plans "saloon" for her every hour
	if rosalie.get_parent() == null:
		world.add_child(rosalie)
	rosalie.set_hidden_at_home(false)
	rosalie.appear_at(Vector3(0, 0.05, 4.0))
	sim._go_saloon(rosalie)
	Engine.time_scale = 4.0
	var played := await _until(func() -> bool: return Game.rosalie_playing, 8000)
	Engine.time_scale = 1.0
	check(played and rosalie.global_position.distance_to(Staff.REST.musician) < 1.5, "Rosalie walks to the piano and plays (%s)" % rosalie.global_position)
	Game.forced_hour = -1.0
	sim._plan(rosalie, 23.0)
	check(not Game.rosalie_playing, "she stops when her evening ends")
	rosalie.stop()
	rosalie.set_hidden_at_home(true) # out of the way of the next tests
	Game.upgrades.erase("piano")
	Game.day = kept_day
	c.queue_free()
	await _frames(2)
	check(not r.get_meta("in_saloon"), "resident released when the customer leaves")
	Game.last_call()
	for cu: Node in world.customers.get_children():
		cu.queue_free()
	Game.reset_new_game()


func test_interaction() -> void:
	var p := world.player
	p.global_position = Vector3(-2.7, 0.05, world.TAPS["cactus_fizz"])
	p.rotation.y = PI / 2
	p.camera.rotation.x = -0.35
	await _frames(4)
	check(p.target != null, "raycast finds the tap")
	if p.target:
		check(p.target.get_prompt(p).contains(tr("DRINK_CACTUS")), "tap prompt names the drink")
		p.target.interact(p)
		check(p.held == "cactus_fizz", "picked up drink")
	p.set_held("")


## Character overhaul prototypes: game skeleton + face bones, the 14 actions, one merged body, the face rig moves bones.
func test_character_protos() -> void:
	for k: String in ["a", "b", "c", "d"]:
		var v: CharacterVisual = load("res://tests/proto_bench.gd").make_proto(k)
		add_child(v)
		var sk: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
		for bone: String in ["hips", "neck", "head", "hand_l", "foot_r", "eye_l", "eye_r", "lid_l", "lid_r", "jaw"]:
			check(sk.find_bone(bone) >= 0, "proto %s has bone %s" % [k, bone])
		for a: String in CharacterVisual.ANIM.values():
			if a in ["duel", "aim"]:
				continue # duel poses came after the prototypes (townsfolk only)
			check(v.anim.has_animation(a + "_loop") or v.anim.has_animation(a), "proto %s has action %s" % [k, a])
		check(v.find_children("Body", "MeshInstance3D", true, false).size() == 1, "proto %s merges into one body" % k)
		var fr: FaceRig = load("res://tests/proto_bench.gd").face(v)
		fr.expression = "surprised"
		await _frames(30)
		# modifier results are not stored in the pose (Godot 4.3+): check the rig ran and blended toward the preset
		check(float(fr._cur.get("jaw", 0.0)) > 0.5, "proto %s face rig opens the jaw" % k)
		v.queue_free()


func test_duel() -> void:
	# draw signal at 4 s; DRAW_TIME is the click-to-shot delay
	var d := Duel.DRAW_TIME
	check(Duel.outcome(4.0 + 0.3 + d, 4.0, 4.0 + 0.6) == "win", "duel: faster than the challenger wins")
	check(Duel.outcome(4.0 + 0.5 + d, 4.0, 4.0 + 0.45) == "lose", "duel: slower than the challenger loses")
	check(Duel.outcome(3.5 + d, 4.0, 4.6) == "foul", "duel: drawing before the signal is a foul")
	check(Duel.outcome(-1.0, 4.0, 4.6) == "lose", "duel: never drawing loses")
	var kept := Game.arsenal
	Game.arsenal = {}
	check(GunStock.draw_time() == Duel.DRAW_TIME and GunStock.raid_bonus() == 0.0, "no gun of your own: borrowed draw, no raid bonus")
	Game.arsenal = {"schofield": 1, "redhawk": 1, "coach_gun": 1}
	check(GunStock.best_revolver() == "redhawk" and GunStock.draw_time() < Duel.DRAW_TIME and GunStock.raid_bonus() > 0.0, "bought guns: fastest revolver in duels, long gun buys raid time")
	check(Duel.outcome(4.05 + 0.13, 4.0, 4.6, 0.13) == "win" and Duel.outcome(3.95 + 0.13, 4.0, 4.6, 0.13) == "foul", "a faster draw still fouls before the signal")
	Game.arsenal = kept
	for k: String in ["OPT_DUEL", "DUEL_DRAW", "INTRO_1", "PROMPT_LASSO"]:
		check(TranslationServer.translate(k) != k, "string %s exists" % k)
	for snd: String in ["music_lonely_cowboy", "music_duel", "music_intro", "voice_best_shot", "gun_unholster", "gunshot", "lasso", "boot_1", "boot_6"]:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % snd), "sound %s imported" % snd)
	for m: String in Duel.WEAPONS + ["sky_cloud_1", "sky_cloud_4"]:
		check(ResourceLoader.exists("res://assets/models/%s.glb" % m), "model %s imported" % m)
	var v := CharacterVisual.make("outlaw", 3)
	add_child(v)
	check(v.anim.has_animation("duel") and v.anim.has_animation("aim"), "townsfolk have the duel and aim poses")
	v.queue_free()


func test_characters() -> void:
	var body_of := func(v: CharacterVisual) -> Mesh: return (v.find_children("Body", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var v1 := CharacterVisual.make("miner", 31)
	var v2 := CharacterVisual.make("miner", 31) # second build reads the cached part arrays (BUGS #26)
	var m1: Mesh = body_of.call(v1)
	var m2: Mesh = body_of.call(v2)
	check(m1.get_surface_count() == m2.get_surface_count() and m1.surface_get_array_len(0) == m2.surface_get_array_len(0)
		and m1.surface_get_arrays(0)[Mesh.ARRAY_COLOR] == m2.surface_get_arrays(0)[Mesh.ARRAY_COLOR], "cached part arrays rebuild the same character")
	v1.free()
	v2.free()
	var rng := RandomNumberGenerator.new()
	for id: String in Archetypes.TYPES:
		rng.seed = 5
		var look := Archetypes.roll(id, rng)
		check(look.parts.has("Head") and look.parts.any(func(p: String) -> bool: return p.begins_with("Torso_")), id + " has head and torso")
		rng.seed = 5
		check(Archetypes.roll(id, rng).parts == look.parts, id + " is deterministic")
	var v := CharacterVisual.make("sheriff", 1)
	add_child(v)
	for pose: int in CharacterVisual.Pose.values():
		v.pose = pose as CharacterVisual.Pose
		check(v.anim.has_animation(CharacterVisual.ANIM[pose]), "animation exists: " + CharacterVisual.ANIM[pose])
	var skel: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	var bodies := skel.find_children("*", "MeshInstance3D", false, false)
	check(bodies.size() == 1, "parts merged into one mesh")
	var body: MeshInstance3D = bodies[0]
	check(body.mesh.get_surface_count() <= 2, "a character is at most 2 surfaces (got %d)" % body.mesh.get_surface_count())
	var cols: PackedColorArray = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var tones := {}
	for c in cols:
		tones[c.to_html()] = true
	check(tones.size() >= 5, "look colours survive the merge as vertex colours (%d tones)" % tones.size())
	v.queue_free()


func test_head_gaze() -> void:
	var v := CharacterVisual.make("cowboy", 3)
	world.add_child(v)
	world.player.global_position = Vector3(0, 0.05, 8)
	v.global_position = Vector3(1.5, 0, 8)
	v.rotation.y = 0.0 # body faces -z, the player is to the west
	v.pose = CharacterVisual.Pose.STAND
	await _frames(40)
	check(v._gaze != null and v._gaze.target != null, "a character near the player looks at them")
	# bone getters return the un-modified pose, so check the modifier state; docs/screenshots/35_gaze.png shows the result
	check(absf(v._gaze._yaw) > 0.3 and v._gaze._weight > 0.9, "the head yaws toward the player (yaw %.2f)" % v._gaze._yaw)
	v.global_position = Vector3(30, 0, 8)
	await _frames(40)
	check(v._gaze.target == null, "far characters do not track")
	v.global_position = Vector3(1.5, 0, 8)
	v.pose = CharacterVisual.Pose.WALK
	await _frames(40)
	check(v._gaze.target == null, "walking characters keep their head forward")
	v.queue_free()


func test_customer_flow() -> void:
	Game.open_saloon()
	Engine.time_scale = 6.0
	var c := world.spawn_customer("traveler")
	check(await _until(func() -> bool: return c.state == Customer.State.ORDERING), "customer reaches a seat and orders (state %s)" % c.state)
	if c.state != Customer.State.ORDERING:
		return
	var money := Game.money
	c.order = "cactus_fizz"
	world.player.set_held(c.order)
	check(world.player._held_visual.get_script() == Customer.HouseDrink, "house drink uses its own silhouette in hand")
	c.serve(world.player)
	check(Game.money > money, "serving earns money")
	check(c.state == Customer.State.CONSUMING, "consuming after service")
	check(world.player.held == "", "drink handed over")
	check(is_instance_valid(c._served_glass) and c.visual.suspend_gaze, "served glass attaches and starts the first sip")
	check(await _until(func() -> bool: return c._sip_pause_left > 0.0 and not c.visual.suspend_gaze),
		"first sip gives way to a pause and a glance")
	var t := c.table
	check(await _until(func() -> bool: return c.state == Customer.State.LEAVING), "leaves after drinking")
	check(t.dirty, "table left dirty")
	check(not is_instance_valid(c._served_glass), "leaving clears the held glass")
	t.interact(world.player)
	check(world.player.held == "dirty_mugs" and not t.dirty, "collect mugs")
	var ref: WeakRef = weakref(c)
	c = null
	check(await _until(func() -> bool: return ref.get_ref() == null), "customer despawns")


func test_incident() -> void:
	for t in world.tables:
		t.set_dirty(false)
	var c := world.spawn_customer("troublemaker")
	c.trouble_at = -1.0
	check(await _until(func() -> bool: return c.state == Customer.State.ORDERING), "troublemaker seated")
	c._go_rowdy()
	check(world.has_rowdy(), "rowdy detected")
	var incidents: int = Game.stats.incidents
	var res := ""
	for i in 3:
		res = c.resolve_incident("calm")
		if c.state != Customer.State.ROWDY:
			break
	check(c.state != Customer.State.ROWDY, "calming always succeeds by the 3rd try")
	check(Game.stats.peaceful >= 1 and Game.stats.incidents == incidents + 1, "peaceful resolution recorded")
	c._go_rowdy()
	c.resolve_incident("escort")
	check(c.state == Customer.State.LEAVING, "escorted out")
	Engine.time_scale = 1.0


## Scenario: a scripted player serves orders, clears tables and escorts troublemakers through a full day,
## then checks last call, the day report and a save/load round trip.
func test_full_day() -> void:
	Game.reset_new_game()
	Game.forced_hour = -1.0
	for c in world.customers.get_children():
		c.queue_free()
	await _frames(3)
	Game.money = 100
	Game.open_saloon()
	check(Game.phase == Game.Phase.OPEN, "saloon opens")
	Engine.time_scale = 4.0
	var served_before: int = Game.stats.served
	var step := func() -> bool:
		for table: SaloonTable in world.tables:
			if table.dirty:
				table.interact(world.player)
				world.player.set_held("")
		for c in world.customers.get_children():
			if c.state == Customer.State.ORDERING:
				world.player.set_held(c.order)
				c.serve(world.player)
			elif c.state == Customer.State.ROWDY:
				c.resolve_incident("escort")
		return Game.phase == Game.Phase.LAST_CALL or Game.phase == Game.Phase.SUMMARY
	check(await _until(step, 9000), "the open day ends in last call")
	var served: int = Game.stats.served - served_before
	check(served >= 6, "a day serves several customers (served %d, arrived %d, day_time %.0f)" % [served, Game.stats.customers, Game.day_time])
	check(await _until(func() -> bool:
		step.call()
		return Game.phase == Game.Phase.SUMMARY or world.customers.get_child_count() == 0, 6000), "everybody leaves after last call")
	var money := Game.money
	var report := Game.finish_day() if Game.phase == Game.Phase.LAST_CALL else {"served": served}
	check(not report.is_empty(), "day report produced")
	check(Game.money >= money and Game.xp > 0, "day pays out and gives XP (xp %d)" % Game.xp)
	Game.save_game("test")
	var snapshot := [Game.money, Game.day, Game.xp]
	Game.reset_new_game()
	check(Game.load_game("test") and [Game.money, Game.day, Game.xp] == snapshot, "the played day survives a save/load")
	Engine.time_scale = 1.0
	world.player.set_held("")
	Game.forced_hour = -1.0


func test_ui_panels() -> void:
	var ui: GameUI = world.ui
	var before_banner := ui._toast_root.get_child_count()
	Game.leveled_up.emit(2)
	await get_tree().process_frame
	check(ui._toast_root.get_child_count() == before_banner + 1, "level-up shows a banner")
	ui.open_ledger()
	check(ui.is_modal_open() and Game.ui_blocking, "ledger opens and blocks input")
	ui.close_modal()
	check(not ui.is_modal_open() and not Game.ui_blocking, "ledger closes")
	for kind: String in ["general_store", "bank", "post", "station", "hotel", "sheriff", "church", "bar", "inventory", "barber", "undertaker", "stable", "progress"]:
		Services.open(ui, kind)
		check(ui.is_modal_open(), "services panel opens: " + kind)
		ui.close_modal()
	# owner playtest: the town counters opened nothing (GameUI was never in the "game_ui" group)
	var counters := 0
	for b: Building in world.buildings.values():
		if b.interior_root == null:
			continue
		for it: Interactable in b.interior_root.find_children("*", "Interactable", true, false):
			if it.prompt_key in ["PROMPT_BANK", "PROMPT_POST", "PROMPT_SHOP", "PROMPT_COFFIN", "PROMPT_TICKET"]:
				it.interact(world.player)
				check(ui.is_modal_open(), "the town counter opens its panel: " + it.prompt_key)
				ui.close_modal()
				counters += 1
	check(counters >= 5, "the five town counters exist (%d)" % counters)
	for mg in ["darts", "memory", "dominoes"]:
		Minigames.open(ui, mg)
		check(ui.is_modal_open(), "mini-game opens: " + mg)
		ui.close_modal()
	ui.open_map()
	check(ui.is_modal_open(), "town map opens")
	ui.close_modal()
	Services.open(ui, "general_store", "drinks")
	Services.open(ui, "general_store", "glass")
	Services.open(ui, "general_store", "decor")
	ui.close_modal()
	ui.open_pause()
	check(get_tree().paused, "pause pauses the tree")
	var pause_settings := _find_button(ui._modal, tr("MENU_SETTINGS"))
	pause_settings.pressed.emit()
	var pause_panel: SettingsPanel = ui._modal.get_children().back()
	check(pause_panel is SettingsPanel and get_tree().paused, "settings opens while paused")
	pause_panel._close()
	check(ui.is_modal_open() and get_tree().paused, "back from settings restores pause")
	ui.close_modal()
	check(not get_tree().paused, "resume unpauses")
	world.queue_free()
	await get_tree().process_frame

	await _test_main_menu_settings()


func _find_button(root: Node, title: String) -> Button:
	for node: Button in root.find_children("*", "Button", true, false):
		if node.text == title:
			return node
	return null


func _test_main_menu_settings() -> void:
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await get_tree().process_frame
	_find_button(menu._menu, tr("MENU_SETTINGS")).pressed.emit()
	var panel: SettingsPanel = menu._ui.get_children().back()
	check(panel is SettingsPanel and not menu._menu.visible, "main menu is hidden during settings")
	for tab: String in SettingsPanel.TABS:
		panel._tab = tab
		panel._rebuild()
		check(panel.find_children("*", "Button", true, false).size() > 0, "settings tab builds: " + tab)
	panel._tab = "controls"
	panel._rebuild()
	check(panel._key_buttons.has("build_rotate") and panel._key_buttons.has("build_undo"), "build actions are rebindable in settings")
	Settings.rebind("build_rotate", KEY_T)
	var has_t := InputMap.action_get_events("build_rotate").any(func(e: InputEvent) -> bool: return e is InputEventKey and e.physical_keycode == KEY_T)
	check(has_t, "rebinding a build action updates the input map")
	Settings.reset_bindings()
	panel._tab = "audio"
	panel._rebuild()
	var old_music := Settings.music_volume
	var sliders := panel.find_children("*", "HSlider", true, false)
	var music: HSlider = sliders[1]
	music.value = 0.01
	music.value = 0.0
	var bus := AudioServer.get_bus_index("Music")
	check(not menu._menu.visible and panel.is_visible_in_tree(), "volume changes leave settings above the menu")
	check(AudioServer.is_bus_mute(bus) and Settings.music_volume == 0.0, "music slider mutes its bus at zero")
	Settings.music_volume = old_music
	Settings.apply()
	Settings.save()
	panel._close()
	check(menu._menu.visible, "back from settings restores the main menu")
	menu.queue_free()
	await get_tree().process_frame


## Warm environment look: keyframe table is well formed and golden hour reads warm (orange sky, warm sun).
func test_warm_look() -> void:
	var last := -1.0
	for k: Array in DayNight.WARM_KEYS:
		check(k.size() == DayNight.WARM_NAMES.size() + 1, "warm key row has every column (%s h)" % k[0])
		check(k[0] > last, "warm keys sorted by hour")
		last = k[0]
	var g := DayNight._sample(DayNight.WARM_KEYS, DayNight.WARM_NAMES, 17.6)
	var top: Color = g.top
	var sun: Color = g.sun
	check(top.r > top.b + 0.3, "golden hour sky top is orange, not blue")
	check(sun.r > sun.b and g.sun_e > 1.0, "golden hour sun is warm and strong")
	var n := DayNight._sample(DayNight.WARM_KEYS, DayNight.WARM_NAMES, 23.0)
	check(n.sun_e == 0.0 and n.stars > 0.9, "night: no sun, stars out")
	# the sun really sets: high at noon, low (big disc) through the opening hours, under the horizon after 18:30
	check(DayNight.sun_dir(12.25).y > 0.8, "noon sun is high")
	var low_y := DayNight.sun_dir(17.5).y
	check(low_y > 0.0 and low_y < 0.2, "17:30 sun hangs low over the horizon (%.2f)" % low_y)
	check(DayNight.sun_dir(18.8).y < 0.0, "sun has set by 18:48")
	var set_dir := DayNight.sun_dir(18.3)
	check(set_dir.x < -0.9 and absf(set_dir.z) < 0.1, "the sun sets down the Main Street axis (west, -x)")
	check(DayNight.backlight(18.0, 1.0) > 0.5 and DayNight.backlight(12.5, 1.0) == 0.0 and DayNight.backlight(23.0, 0.0) == 0.0,
		"contre-jour only with a low sun")
	check(Settings.quality_for_adapter(RenderingDevice.DEVICE_TYPE_DISCRETE_GPU) == 3
		and Settings.quality_for_adapter(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU) == 1
		and Settings.quality_for_adapter(RenderingDevice.DEVICE_TYPE_CPU) == 0, "first launch: Ultra on a graphics card")
	# clouds move with the wind and the 3D ones share the sky's colours
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	await _frames(2)
	check(w.sky_clouds.size() > 0, "3D clouds registered with the world")
	if w.sky_clouds.size() > 0:
		var c: Node3D = w.sky_clouds[0]
		var x0 := c.position.x
		check(c.position.y >= 120.0, "3D clouds sit high in the sky")
		await _frames(20)
		check(c.position.x != x0, "3D clouds drift")
		var mi: MeshInstance3D = c.find_children("*", "MeshInstance3D", true, false)[0]
		check(DayNight.WARM == (mi.material_override != null), "3D clouds use the sky-tinted material in the warm look")
	w.queue_free()
	await _frames(2)


## A cutscene (intro, duel) must give GameUI back its ALWAYS mode, or Escape cannot close the pause menu.
func test_cutscene_gives_back_pause() -> void:
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	await _frames(2)
	var ui_mode := w.ui.process_mode
	var cs := Cutscene.new(w)
	w.add_child(cs)
	await _frames(2)
	cs.finish()
	await _frames(2)
	check(w.ui.process_mode == ui_mode and ui_mode == Node.PROCESS_MODE_ALWAYS, "cutscene restores GameUI process mode (pause menu keeps working)")
	w.ui.open_pause()
	check(get_tree().paused, "pause opens after a cutscene")
	w.ui.close_modal()
	check(not get_tree().paused, "pause closes after a cutscene")
	# notes: ordinary ones are dropped during a cutscene, important ones wait and come out after (P0)
	var got: Array[String] = []
	var rec := func(t: String) -> void: got.append(t)
	Game.notified.connect(rec)
	var cs2 := Cutscene.new(w)
	w.add_child(cs2)
	await _frames(1)
	Game.notify_minor("minor")
	Game.notify("important")
	Game.notify("important")
	check(got.is_empty(), "no toast while a cutscene plays")
	cs2.finish()
	await _frames(2)
	check(got == ["important"] and Game.cutscenes == 0, "an important note survives the cutscene once, the ordinary one is dropped")
	got.clear()
	w.ui.open_ending("holds")
	Game.notify("during ending")
	check(got.is_empty(), "the ending screen holds notes too")
	w.ui.close_modal()
	check(got == ["during ending"] and Game.cutscenes == 0, "closing the ending screen releases its notes")
	Game.notified.disconnect(rec)
	w.queue_free()
	await _frames(2)


## Slice 7 rules: the Tseheyo delegation, Vandermolen, the sabotages, the election (GDD 4.7, 4.8, 3 Act IV).
func test_fair() -> void:
	check(Story.fair_date(28) == 30 and Story.fair_date(40) == 42, "the Fair is set at least on day 30, two days ahead")
	var s := Story.fresh()
	s.fair_day = 30
	check(Story.fair_event(28, s) == "fair_prep" and Story.fair_event(29, s) == "fair_eve" and Story.fair_event(30, s) == "fair"
		and Story.fair_event(31, s) == "", "prep, eve, evening follow the Fair date")
	check(Story.roll_event(30, 20, "", false, s) == "fair" and Story.roll_event(29, 20, "", false, s) == "raiders", "the Fair evening; everything at once on its eve")
	s.fair_day = 0
	check(Story.roll_event(30, 20, "", false, s) != "fair", "no Fair before it is announced")
	Game.reset_new_game()
	Game.day = 28
	Game._story_morning()
	check(int(Game.story.fair_day) == 30, "Act V announces the Fair")
	check(Game.postpone_fair() and int(Game.story.fair_day) == 33, "a telegram moves the Fair (no deadline)")
	Game.day = 33
	check(not Game.can_postpone_fair(), "not on the evening itself")
	# endings, by precedence
	var e := Story.fresh()
	e.payments = [Story.Pay.PAID, Story.Pay.PAID, Story.Pay.PAID]
	var great := {"rep": 4.5, "level": 16, "money": 500, "legends": 0, "service": true}
	check(Story.ending(e, great) == "holds", "nothing gathered: the saloon holds")
	e.flags["nation_allied"] = true
	check(Story.ending(e, great) == "nation", "allied with the Nation: the pact")
	e.flags["election_won"] = true
	e.signatures = ["hattie", "ambrose", "ezra", "council"]
	check(Story.ending(e, great) == "mayor", "council won, no proof: mayor despite yourself")
	e.evidence = ["railway_map", "fake_deed", "ezra_contract"]
	check(Story.ending(e, great) == "unmasked", "3 evidence but 4 signatures: the broke hero")
	e.signatures.append("aiyana")
	check(Story.ending(e, great) == "legend", "everything: legend of the West")
	great.legends = 4
	check(Story.ending(e, great) == "treasure", "and the four legendary drinks: the secret ending")
	check(Story.endings_open(e, great) == ["treasure", "legend", "unmasked", "mayor", "nation", "holds"], "the player may choose among every open ending")
	great.money = -5
	check(Story.ending(e, great) == "treasure", "being broke is not a sale")
	e.flags["vander_sold"] = true
	check(Story.endings_open(e, great) == ["sold"], "selling (an explicit choice) is the only ending left")
	var t := Story.fresh()
	t.payments = [Story.Pay.PAID, Story.Pay.PAID, Story.Pay.PAID]
	check(Story.endings_open(t, {"money": Story.TYCOON_MONEY}) == ["tycoon", "holds"], "rich and paid off: the business baron")
	check(Story.ENDINGS.size() == 8, "eight endings")
	var gaps := []
	for id: String in Story.ENDINGS:
		for k: String in ["ENDING_%s_TITLE", "ENDING_%s_TEXT", "ENDING_%s_CHOICE", "CONVO_ENDING_%s_A", "CONVO_ENDING_%s_B"]:
			if tr(k % id.to_upper()) == k % id.to_upper():
				gaps.append(k % id.to_upper())
		if not EndingMarks.VIEWS.has(id) or not ResourceLoader.exists("res://assets/ui/endings/%s.jpg" % id):
			gaps.append(id + " view/picture")
	check(gaps.is_empty(), "every ending has its texts, town talk, view and picture (%s)" % [gaps])
	check(Story.fair_target(4) == 14 and Story.fair_target(10) == 24 and Story.fair_target(20) == 30, "the Fair goal follows the seats")
	check(Fair.switch_time(Fair.switch_spot()) == 30.0 and Fair.switch_time(Fair.switch_spot() + Vector3(0, 0, -60)) > 30.0, "the switch time follows the walk")
	# the Fair's end, then free play
	Game.reset_new_game()
	Game.day = 30
	Game.story.fair_day = 30
	var got := []
	var cb := func(id: String) -> void: got.append(id)
	Game.campaign_ended.connect(cb)
	Game.story.payments = [Story.Pay.PAID, Story.Pay.PAID, Story.Pay.PAID]
	Game.money = Story.TYCOON_MONEY
	check(Game.endings_open() == ["tycoon", "holds"], "the confrontation offers the open endings")
	var id := Game.fair_end(true, "holds")
	Game.campaign_ended.disconnect(cb)
	check(id == "holds" and got == ["holds"] and Game.story_flag("fair_switch") and int(Game.story.ending_day) == 30, "the Fair ends once with the chosen ending")
	check(Game.fair_end(true) == "" and Story.fair_event(30, Game.story) == "" and Story.objective(31, Game.story) == "OBJ_FREE", "then free play, no second Fair")
	var saved := Story.sanitize(JSON.parse_string(JSON.stringify(Game.story)))
	check(saved.ending == "holds" and int(saved.fair_day) == 30, "ending and Fair date survive a save")
	# second chances
	Game.reset_new_game()
	Game.day = 25
	Game.event = "election"
	Game.record_unhappy()
	check(not Game.election_end() and int(Game.story.election_retry) == 30, "a lost election schedules a recount")
	check(Story.roll_event(30, 20, "", false, Game.story) == "election", "the recount comes back")
	Game.day = 30
	Game.votes = [3, 0]
	check(Game.election_end() and Game.story.signatures.has("council"), "won at the recount: the council signs")
	Game.reset_new_game()
	Game.story.tonic = Story.Tonic.DONE
	Game.story.tonic_path = "accept"
	Game.story.tonic_day = 8
	Game.day = 12
	Game.money = 200
	check(Game.make_amends() and Game.story.signatures.has("hattie"), "amends at the chapel bring Hattie's signature back")
	check(Story.objective(9, Story.fresh()) == "OBJ_BESSIE_LATE", "Bessie can still be roped after Act I")
	Game.reset_new_game()
	Game.day = 11
	Game.money = -50
	Game.roll_event()
	check(Game.money == -50 + Story.BENEFIT and Game.event in Story.HELP_EVENTS, "broke: the town's benefit and busy help days (no sale)")
	# a real save file: the Fair date, its eve, the tally and the ending come back
	Game.reset_new_game()
	Game.day = 29
	Game.story.fair_day = 30
	Game.story.votes_saloon = 7
	Game.story.votes_baron = 4
	Game.story.election_retry = 31
	Game.event = "raiders"
	Game.save_game("test")
	Game.reset_new_game()
	check(Game.load_game("test") and int(Game.story.fair_day) == 30 and Game.event == "raiders" and int(Game.story.votes_saloon) == 7
		and int(Game.story.votes_baron) == 4 and int(Game.story.election_retry) == 31 and Story.fair_event(Game.day, Game.story) == "fair_eve",
		"the Fair eve, the tally and the recount survive save/load")
	Game.story.ending = "tycoon"
	Game.story.ending_day = 30
	Game.save_game("test")
	Game.reset_new_game()
	check(Game.load_game("test") and Game.story.ending == "tycoon" and int(Game.story.ending_day) == 30, "the ending survives save/load")


func test_act4() -> void:
	check(Story.roll_event(18, 1, "", false) == "delegation" and Story.roll_event(18, 9, "", true) == "delegation"
		and Story.roll_event(25, 15, "", false) == "election" and Story.roll_event(25, 15, "", true) == "election",
		"day 18: the delegation, day 25: the election, mandatory (even while catching up)")
	check(Story.event_weights(3).sabotage == 40.0 and not Story.event_weights(2).has("sabotage") and not Story.event_weights(4).has("sabotage")
		and Story.event_weights(2).nation_market == 5.0 and Story.event_weights(3).nation_market == 5.0 and Story.event_weights(4).nation_market == 8.0
		and not Story.event_weights(1).has("nation_market"), "weights: sabotage 40 in Act IV only, market 5 / 5 / 8 (GDD 5.3)")
	var refused := {"flags": {"vander_refused": true}}
	var n_sab := 0
	var n_sab_before := 0
	var n_market_early := 0
	var n_market := 0
	var n_help := 0
	for d in range(2, 28): # level 15: Act IV from day 2 (sabotage only in Act IV, GDD 5.3)
		if Story.weekday(d) == 0 or Story.blocks_random(d):
			continue
		n_sab += 1 if Story.roll_event(d, 15, "", false, refused) == "sabotage" else 0
		n_sab_before += 1 if Story.roll_event(d, 15, "", false) == "sabotage" else 0
		n_help += 1 if Story.roll_event(d, 15, "", true, refused) in ["sabotage", "raiders"] else 0
	for d in range(19, 519):
		n_market += 1 if Story.roll_event(d, 9, "", false) == "nation_market" else 0
	for d in range(13, 19):
		n_market_early += 1 if Story.roll_event(d, 9, "", false) == "nation_market" else 0
	check(n_sab > 2 and n_sab_before == 0 and n_help == 0, "sabotage: often in Act IV once refused (%d), never before, never while catching up" % n_sab)
	check(n_market_early == 0 and n_market > 5, "market visits only after day 18 (%d)" % n_market)
	var kinds := {}
	for d in range(1, 200):
		kinds[Story.sabotage_kind(d)] = true
	check(kinds.size() == Story.SABOTAGES.size() and Story.sabotage_kind(22) == Story.sabotage_kind(22), "every sabotage kind comes up, same day same kind")
	# negotiation scoring
	check(Story.negotiation_score([0, 0, 0, 0]) == 4 and Story.negotiation_score([0, 0, 1, 0]) == 2 and Story.negotiation_score([1, 2, 2, 1]) == 0
		and Story.negotiation_score([0, 0, 2, 0]) == 3 and Story.negotiation_score([]) == 0, "negotiation: polite answers score, letting Silas out costs a point")
	# the alliance
	Game.reset_new_game()
	Game.day = 18
	Game.reputation = 2.0
	check(not Catalog.ingredient_unlocked("honey") and not Game.buy_ingredient("sage") and Catalog.lock_reason("treaty_tea") == "LOCK_STORY", "honey and sage locked before the alliance")
	check(Game.nation_result(3, false) and Game.story_flag("nation_allied") and Game.story.signatures == ["aiyana"]
		and Game.story.evidence == [Story.EVIDENCE_DEED] and is_equal_approx(Game.reputation, 2.0 + Story.NATION_REP), "3 points: alliance, signature 3, evidence 2")
	Game.money = 100
	check(Catalog.ingredient_unlocked("honey") and Game.buy_ingredient("honey") and Game.pantry.honey == Catalog.PACK and Catalog.lock_reason("treaty_tea") == "",
		"honey and sage on sale, Treaty Tea unlocked")
	Game.event = ""
	check(is_equal_approx(Game.event_mult("spawn"), Story.NATION_SPAWN), "new regulars: customers come more often")
	Game.day = 30
	check(Game.nation_gift() and Game.pantry.sage == Story.NATION_GIFT and not Game.nation_gift(), "market day: Aiyana's basket, once")
	# chased, then the retry
	Game.reset_new_game()
	Game.day = 18
	Game.reputation = 2.0
	check(not Game.nation_result(2, false) and Game.story_flag("nation_chased") and Game.story.nation_retry == 18 + Story.NATION_RETRY
		and is_equal_approx(Game.reputation, 2.0 - Story.NATION_CHASED_REP) and Game.story.evidence.is_empty(), "2 points: chased, reputation drops, they come back to talk")
	Game.day = 22 # day 21 is a Monday (the raid)
	Game.reputation = 3.0
	Game.roll_event()
	check(Game.event == "nation_market" and Story.objective(22, Game.story, "nation_market") == "OBJ_NATION_RETRY", "evidence 2 missing: the market visit comes back on its day")
	check(Game.nation_result(4, false) and Game.story.evidence == [Story.EVIDENCE_DEED] and Game.story.signatures == ["aiyana"]
		and not Game.story_flag("nation_allied") and not Catalog.ingredient_unlocked("sage") and Game.story.nation_retry == 0,
		"the retry: signature and evidence, but the ingredients stay lost")
	Game.reset_new_game()
	Game.day = 18
	check(not Game.nation_result(4, true) and Game.story_flag("nation_chased"), "listening to Vandermolen chases them, whatever the score")
	# Vandermolen
	Game.reset_new_game()
	Game.reputation = 3.0
	Game.day = 21
	Game._story_morning()
	Game.roll_event()
	check(Game.story.vander_day == 21 and Game.event == "vandermolen" and Story.objective(21, Game.story, "vandermolen") == "OBJ_VANDER", "day 21: Vandermolen's golden train")
	Game.reset_new_game()
	Game.xp = 100000 # level 15+ early
	Game.day = 16 # a mandatory day: he waits for the next one
	Game._story_morning()
	var wait := int(Game.story.vander_day)
	Game.day = 17
	Game._story_morning()
	check(Game.level() >= 15 and wait == 0 and Game.story.vander_day == 17, "level 15 brings him early, never on a mandatory day")
	Game.money = 10
	check(Game.vandermolen_choice(false) and Game.story_flag("vander_refused") and not Game.vandermolen_choice(true) and not Game.story_flag("vander_sold"),
		"refused once and for all")
	Game.reset_new_game()
	Game.money = 10
	check(Game.vandermolen_choice(true) and Game.story_flag("vander_sold") and Game.money == 10 + Story.VANDER_OFFER, "sold: the bad-ending flag and 50 $")
	Game.reset_new_game()
	Game.day = 21
	Game.event = "vandermolen"
	Game.phase = Game.Phase.OPEN
	Game.last_call()
	check(Game.story_flag("vander_refused"), "ignored all day: he takes it as a no")
	# sabotages and counters
	for k: String in Story.SABOTAGES:
		Game.reset_new_game()
		Game.day = 22
		Game.money = 100
		Game.event = "sabotage"
		Game.story.flags["vander_refused"] = true
		var d := 22
		while Story.sabotage_kind(d) != k:
			d += 1
		Game.day = d
		check(Game.sabotage_kind() == k and Game.sabotage_active() and Story.objective(d, Game.story, "sabotage") == "OBJ_SABOTAGE_" + k.to_upper(), "%s: active, journal objective" % k)
		var rep := Game.reputation
		match k:
			"inspector":
				check(not Game.hire_piano_duel() and Game.counter_sabotage() and not Game.sabotage_active() and not Game.pay_fake_fine(), "inspector: his card ends it")
			"brass":
				check(Game.hire_piano_duel() and Game.money == 100 - Story.PIANO_DUEL and Game.sabotage_active(), "brass: Rosalie hired")
				Game.finish_minigame("memory", 50)
				check(not Game.sabotage_active(), "brass: the memory game won the duel")
			"leak":
				Game.inventory = {"beer_classic": 6, "beer_dark": 9}
				check(Game.leak_tick() == "beer_dark" and Game.inventory.beer_dark == 8, "leak: the biggest shelf stock drains")
				for i in 20:
					Game.leak_tick()
				check(Game.leaked == Story.LEAK_MAX, "leak: capped")
				Game.counter_sabotage()
				check(Game.leak_tick() == "", "leak: plugged, no more loss")
			"price_war":
				check(is_equal_approx(Game.event_mult("spawn"), 1.6), "price war: fewer customers")
				check(not Game.special_evening("nope") and Game.special_evening("sarsaparilla") and Game.money == 100 - Story.SPECIAL_EVENING
					and is_equal_approx(Game.event_mult("spawn"), 0.8) and Game.event_mult("tips") > 1.0, "special evening: more customers, better tips")
			"rats":
				check(Game.counter_sabotage() and not Game.counter_sabotage(), "rats: the cat, once")
		check(not Game.sabotage_active() and Game.reputation > rep, "%s: foiled, reputation up" % k)
	Game.reset_new_game()
	Game.money = 100
	Game.event = "sabotage"
	var di := 22
	while Story.sabotage_kind(di) != "inspector":
		di += 1
	Game.day = di
	Game.phase = Game.Phase.OPEN
	Game.last_call()
	check(Game.money == 100 - Story.FAKE_FINE and not Game.sabotage_active(), "nobody asked for his card: he takes the fine at last call")
	# the election
	Game.reset_new_game()
	Game.day = 25
	Game.event = "election"
	Game.record_customer_served(0.9)
	Game.record_customer_served(0.95)
	Game.record_customer_served(0.5) # served, not perfect: abstains
	Game.record_unhappy()
	check(Game.votes == [2, 1], "perfect service votes saloon, unhappy votes Vandermolen")
	Game.phase = Game.Phase.OPEN
	Game.last_call()
	check(Game.story_flag("election_won") and Game.story.signatures == ["council"] and Game.election_end(), "won: the council's signature")
	var tally := Story.sanitize(JSON.parse_string(JSON.stringify(Game.story)))
	check(tally.votes_saloon == 2 and tally.votes_baron == 1, "the election tally survives a save")
	Game.reset_new_game()
	Game.day = 25
	Game.event = "election"
	Game.record_unhappy()
	Game.phase = Game.Phase.OPEN
	Game.last_call()
	check(Game.story_flag("election_lost") and Game.story.signatures.is_empty() and not Story.election_won([3, 3]), "lost (a tie goes to the baron): no signature")
	Game.day = 26
	Game.event = "election" # forced again: a one-time vote
	Game.votes = [9, 0]
	check(not Game.election_end() and Game.story.signatures.is_empty(), "no second vote")
	# save / load
	Game.reset_new_game()
	Game.story.merge({"nation_retry": 21, "vander_day": 21, "flags": {"nation_chased": true, "vander_refused": true, "election_won": true}}, true)
	Game.save_game("test")
	var snap: Dictionary = Game.story.duplicate(true)
	Game.reset_new_game()
	check(Game.load_game("test") and Game.story == snap, "slice 7 state survives save/load")
	check(Story.sanitize({"nation_retry": -4, "vander_day": "x"}).nation_retry == 0, "bad slice 7 data sanitised")
	for k: String in ["EVT_DELEGATION", "EVTS_DELEGATION", "EVT_NATION_MARKET", "EVT_VANDERMOLEN", "EVT_SABOTAGE", "EVT_ELECTION", "EVTS_ELECTION", "EVTS_SABOTAGE_DONE",
			"OBJ_DELEGATION", "OBJ_NATION_RETRY", "OBJ_VANDER", "OBJ_ELECTION", "AIYANA_DEED", "EVIDENCE_FAKE_DEED", "VANDER_SELL_WARN", "ELECTION_HUD",
			"NOTE_ELECTION_WON", "NOTE_ELECTION_LOST", "ING_HONEY", "ING_SAGE", "DR_TREATY_TEA", "NATION_CHASED_TEXT"]:
		check(tr(k) != k, "slice 7 string %s exists" % k)
	for k: String in Story.SABOTAGES:
		for pre: String in ["EVT_SABOTAGE_", "EVTS_SABOTAGE_", "OBJ_SABOTAGE_", "NOTE_SABOTAGE_FOILED_"]:
			check(tr(pre + k.to_upper()) != pre + k.to_upper(), "sabotage string %s exists" % (pre + k.to_upper()))
	for ex: Array in Story.NEGOTIATION:
		check(tr(ex[0]) != ex[0], "negotiation line %s exists" % ex[0])
		for o: Array in ex[1]:
			check(tr(o[0]) != o[0] and tr(o[0] + "_R") != o[0] + "_R", "answer %s and its reply exist" % o[0])
	Game.reset_new_game()


## Slice 7 scenes: the barricade and the delegation, Vandermolen at the bar, each sabotage's counter, the polling station.
func test_fair_world() -> void:
	Game.reset_new_game()
	await _frames(2)
	var d: StoryDirector = world.story
	Game.day = 30
	Game.story.fair_day = 30
	Game.event = "fair"
	Game.set_story_flag("sheriff_visit")
	d.sync_fair()
	check(d.fair != null and d.fair.stage == "fair" and Game.fair_goal == Story.fair_target(world.seat_count()), "the Fair is dressed on its evening, goal from the seats")
	var nav := world.get_world_3d().navigation_map
	var stall := Town.at(Fair.STALLS[0][0])
	var t0 := Time.get_ticks_msec()
	await _until(func() -> bool:
		var p := NavigationServer3D.map_get_closest_point(nav, stall)
		return Vector2(p.x - stall.x, p.z - stall.z).length() > 0.6, 300)
	var cp := NavigationServer3D.map_get_closest_point(nav, stall)
	check(Vector2(cp.x - stall.x, cp.z - stall.z).length() > 0.6, "the Fair's stalls are navmesh obstacles: walkers go around them (rebake %d ms)" % (Time.get_ticks_msec() - t0))
	var ppath := NavigationServer3D.map_get_path(nav, stall + Vector3(-5, 0, 0), stall + Vector3(5, 0, 0), true)
	check(ppath.size() > 1 and ppath[ppath.size() - 1].distance_to(stall + Vector3(5, 0, 0)) < 0.8, "the street stays passable past a stall")
	d.start_fair_finale()
	check(d.fair.switch_node != null and d.holds_day_end() and d.fair.train != null, "last call: the switch, the train, the day waits")
	d.fair_done(true)
	for i in 60:
		await _frames(10)
		if Game.story.ending != "":
			break
	check(Game.story.ending == "holds" and Game.story_flag("fair_switch"), "switch thrown: the ending is played (single option: straight to the ending screen)")
	if world.ui:
		world.ui.close_modal()
	check(not d.holds_day_end(), "the ending screen closed: the day may end")
	d.sync_fair()
	check(d.marks != null and d.marks.ending == "holds", "the ending leaves its mark in town")
	Game.day = 31
	d.sync_fair()
	await _frames(2)
	check(d.fair == null and d.marks != null and Story.roll_event(31, 20, "", false, Game.story) != "fair", "next day: the Fair is packed away, the mark stays, no second Fair")
	if d.marks:
		d.marks.queue_free()
		d.marks = null
	Game.reset_new_game()


func test_act4_world() -> void:
	Game.reset_new_game()
	for c in world.customers.get_children():
		c.queue_free()
	await _frames(2)
	var d: StoryDirector = world.story
	Game.day = 18
	Game.phase = Game.Phase.PREP
	Game.forced_hour = 7.0
	Game.event = "delegation"
	var del := d.start_delegation(false, false)
	var lent := world.tables.filter(func(t: SaloonTable) -> bool: return t.lent)
	check(lent.size() == Delegation.LENT_TABLES and lent.all(func(t: SaloonTable) -> bool: return t.free_seat() == -1) and del.silas_tag != null
		and not del.arrived, "the panic: two tables lose their chairs to the barricade, Silas in his barrel, nobody there yet")
	Game.forced_hour = Story.DELEGATION_HOUR + 0.1
	await _until(func() -> bool: return del.arrived, 60)
	check(del.arrived and del.prompt(world.player) == tr("PROMPT_AIYANA_TALK"), "9:00: the delegation walks up the street")
	del.use(world.player)
	check(world.ui.is_modal_open(), "the negotiation window opens")
	world.ui.close_modal()
	world.ui.open_negotiation(del, [0, 0, 1], true)
	world.ui.close_modal()
	del.on_answer(2, 1)
	check(del.silas_tag.text == tr("SILAS_POPS"), "letting Silas out: he pops up")
	check(del.finish(Story.negotiation_score([0, 0, 0, 0]), false) and not world.tables.any(func(t: SaloonTable) -> bool: return t.lent)
		and Game.story.evidence.has(Story.EVIDENCE_DEED) and not del.finish(4, false), "alliance: the deed, the chairs come back")
	world.ui.close_modal()
	del.queue_free()
	Game.day = 30
	Game.event = "nation_market"
	del = d.start_delegation(true, false)
	check(del.arrived and del.prompt(world.player) == tr("PROMPT_AIYANA_GIFT"), "market day: the stall and Aiyana's basket")
	del.use(world.player)
	check(Game.story_flag("gift_30") and del.prompt(world.player) == "", "basket taken")
	del.queue_free()
	# Vandermolen
	Game.reset_new_game()
	Game.day = 21
	Game.event = "vandermolen"
	Game.phase = Game.Phase.PREP
	var v := d.start_vandermolen(false)
	check(v.train != null and not v.inside and v.baron.global_position.distance_to(Vandermolen.WAIT_SPOT) < 0.1, "morning: the golden train and the baron by it")
	v.enter(false)
	check(v.inside and v.baron.global_position.distance_to(Vandermolen.BAR_SPOT) < 0.1, "he takes the counter")
	world.ui.open_vandermolen(v)
	check(world.ui.is_modal_open(), "his offer")
	world.ui.open_vandermolen(v, true)
	world.ui.close_modal()
	check(not Story.vander_met(Game.story), "closing the confirmation sells nothing")
	Game.vandermolen_choice(false)
	await _until(func() -> bool: return v._left, 60)
	check(v._left, "refused: he leaves")
	v.queue_free()
	# sabotages
	Game.story.flags["vander_refused"] = true
	for k: String in Story.SABOTAGES:
		var day := 22
		while Story.sabotage_kind(day) != k:
			day += 1
		Game.day = day
		Game.money = 100
		Game.event = "sabotage"
		Game.phase = Game.Phase.OPEN
		var s := d.start_sabotage()
		check(s.kind == k and not s.over, "%s: the scene starts" % k)
		match k:
			"rats":
				check(s._rats.size() == Sabotage.RATS and s.cat != null and s.bring_cat(), "rats: the town cat chases them")
			"inspector":
				world.ui.open_fake_inspector(s)
				world.ui.close_modal()
				check(s.ask_card(), "inspector: his card")
			"brass":
				check(s._band.size() == 3 and Game.hire_piano_duel(), "brass: the band, Rosalie hired")
				Game.finish_minigame("memory", 80)
			"leak":
				check(not s.plug(1.0) and s.plug(Story.LEAK_HOLD), "leak: held long enough")
			"price_war":
				world.ui.open_special_evening()
				world.ui.close_modal()
				check(Game.special_evening("cactus_fizz"), "price war: the special evening")
		await _until(func() -> bool: return s.over, 60)
		check(s.over, "%s: the scene packs up" % k)
		s.queue_free()
	# election
	Game.event = "election"
	d.sync_act4()
	check(d._polling != null, "election day: the polling station sign")
	Game.event = ""
	d.sync_act4()
	check(d._polling == null, "gone the next day")
	Game.forced_hour = -1.0
	Game.reset_new_game()
	await _frames(2)



## P0: the customer goal follows the saloon's capacity, gentle on day 1, reachable on day 30, 100 and 200.
func _test_day_goal_scaling() -> void:
	var keep := [Game.day, Game.reputation, Game.seats, Game.event]
	Game.event = ""
	Game.seats = 8
	Game.reputation = 1.0
	Game.day = 1
	check(Game.serve_goal() == 5, "day 1 goal stays the gentle 5 customers (%d)" % Game.serve_goal())
	for d: int in [30, 100, 200]:
		Game.day = d
		var cap := Game.serve_capacity()
		check(Game.serve_goal() <= cap * 0.7 and Game.serve_goal() >= 3, "day %d goal %d is reachable (capacity %.0f)" % [d, Game.serve_goal(), cap])
		check(Game.earn_goal() <= 30 + 20 * d and Game.earn_goal() >= 30, "day %d money goal bounded (%d)" % [d, Game.earn_goal()])
	Game.day = 200
	var low := Game.serve_goal()
	Game.reputation = 5.0
	Game.seats = 16
	check(Game.serve_goal() > low, "a bigger, famous saloon gets a bigger goal (%d > %d)" % [Game.serve_goal(), low])
	Game.event = "sandstorm"
	var storm := Game.serve_goal()
	Game.event = ""
	check(storm < Game.serve_goal(), "a sandstorm lowers the day's goal")
	Game.day = keep[0]; Game.reputation = keep[1]; Game.seats = keep[2]; Game.event = keep[3]


## LOT 4: 200 days of free play after each ending: perks on Mondays, the town grows once per step, residents'
## requests, the ending's bias, and no unique campaign event comes back.
func test_free_play() -> void:
	var unique := ["vandermolen", "fair", "delegation", "election", "train_robbery", "bank_robbery"]
	for ending: String in Story.ENDINGS:
		Game.reset_new_game()
		Game.day = 30
		Game.story.fair_day = 30
		Game.story.ending = ending
		Game.story.ending_day = 30
		Game.story.flags["vander_refused"] = true
		Game.story.election_retry = 40 # a lost election must not come back after the campaign
		Game.story.train_retry = 35
		Game.reputation = 3.0 # a saloon that won the Fair (below HELP_REP only help days roll)
		Game.money = 500
		var notes: Array[String] = []
		var rec := func(t: String) -> void: notes.append(t)
		Game.notified.connect(rec)
		var counts := {}
		var requests := 0
		var bad_request := 0
		var money0 := Game.money
		for d in range(31, 231):
			Game.day = d
			Game._free_play_morning()
			Game.roll_event()
			counts[Game.event] = int(counts.get(Game.event, 0)) + 1
			var so := Game.special_order()
			if not so.is_empty() and String(so[3]) != "":
				requests += 1
				if Catalog.lock_reason(so[0]) != "" or int(so[1]) < 3 or Game.day_goals().size() != 4:
					bad_request += 1
		Game.notified.disconnect(rec)
		var perk := tr("PERK_" + ending.to_upper()).split("%")[0]
		var perks := notes.filter(func(t: String) -> bool: return t.begins_with(perk)).size()
		var grow_texts := range(1, Story.GROWTH_MAX + 1).map(func(i: int) -> String: return tr("NOTE_TOWN_GROW_%d" % i))
		var grows := notes.filter(func(t: String) -> bool: return t in grow_texts).size()
		var repeated := unique.filter(func(e: String) -> bool: return counts.has(e) and e in ["vandermolen", "fair", "delegation", "election"])
		check(perks >= 28 and Game.money > money0, "%s: a Monday perk every week of free play (%d)" % [ending, perks])
		check(grows == Story.GROWTH_MAX and int(Game.story.growth) == Story.GROWTH_MAX, "%s: Dusty Spur grows step by step, each note once (%d)" % [ending, grows])
		check(requests > 80 and requests < 160 and bad_request == 0, "%s: residents' requests on most days, always for a drink on sale (%d)" % [ending, requests])
		check(repeated.is_empty(), "%s: no unique campaign event in 200 free-play days (%s)" % [ending, repeated])
		check(counts.size() >= 8, "%s: free play keeps varied days (%d kinds)" % [ending, counts.size()])
		check(Game.arrival_mult() < 0.8, "%s: the grown town brings customers faster" % ending)
	var w := Story.event_weights(4)
	var bias := Story.ENDING_BIAS
	check(bias.keys().size() == Story.ENDINGS.size() and Story.ENDING_PERKS.size() == Story.ENDINGS.size(), "every ending has a perk and a free-play flavour")
	for e: String in bias:
		for k: String in bias[e]:
			check(w.has(k), "%s bias names a real free-play event (%s)" % [e, k])
	for id: String in Progression.ACHIEVEMENTS:
		var a: Array = Progression.ACHIEVEMENTS[id]
		check(tr(a[0]) != a[0] and tr(a[1]) != a[1], "achievement %s has its texts" % id)
	Game.reset_new_game()


## LOT 7: debug commands reach every ending without a campaign; the telemetry report reads a session.
func test_playtest_tools() -> void:
	for id: String in Story.ENDINGS:
		Game.reset_new_game()
		Game.day = 12
		var answer := DebugCommands.run(null, "ending " + id)
		check(Game.story.ending == id and answer.contains(id) and Game.debug_ending == "", "debug: ending %s reached from day 12" % id)
	Game.reset_new_game()
	var m := Game.money
	DebugCommands.run(null, "money 500")
	DebugCommands.run(null, "evidence")
	DebugCommands.run(null, "signatures")
	check(Game.money == m + 500 and Game.story.evidence.size() == Story.EVIDENCE_MAX and Game.story.signatures.size() == Story.SIGNATURES_MAX, "debug: money, evidence, signatures")
	DebugCommands.run(null, "act 4")
	check(Story.act_index(Game.day, Game.level()) >= 3, "debug: jump to act IV")
	check(DebugCommands.run(null, "nonsense").begins_with("unknown"), "debug: unknown commands answer with the help")
	DebugCommands.run(null, "freeplay mayor")
	check(Game.story.ending == "mayor", "debug: free play after any ending")
	Game.reset_new_game()
	var s := {"started": "2026-12-13T10:00:00", "build": "t", "play_s": 3725.0, "idle_s": 300.0, "acts": {"1": 3725.0},
		"days": [{"day": 1, "act": 1, "event": "", "customers": 6, "served": 5, "revenue": 30, "tips": 4, "profit": 20, "money": 120,
		"satisfaction": 0.8, "reputation": 1.1, "goals_met": 2, "goals_total": 3, "open_s": 240.0, "idle_open_s": 12.0}],
		"events": [{"kind": "level", "t": 60.0, "level": 2}], "fps": [60.0, 45.0], "errors": [{"t": 10.0, "day": 1, "text": "boom"}], "warnings": 2}
	var r := Telemetry.report_text(s)
	check(r.contains("1h02m05s") and r.contains("| 1 | 1 | - | 5/6 |") and r.contains("goals met: 2/3") and r.contains("min 45") and r.contains("boom"), "telemetry report: time, day row, goals, FPS, errors")
	check(not Telemetry.enabled() or "--telemetry" in OS.get_cmdline_user_args(), "telemetry is off by default")


## Saloon step 2: the stair and the upper floor are walkable (navmesh and the real player), old layouts fit
## around the stair without losing furniture, build mode keeps the stair and the void free.
func test_upstairs() -> void:
	Game.reset_new_game()
	var world: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	world.story.enabled = false
	world._spawn_timer = 99999.0
	var map := world.get_world_3d().navigation_map
	await _until(func() -> bool: return NavigationServer3D.map_get_path(map, Vector3(0, 0, -5), Vector3(0, 4.2, 1.6), true).size() > 1 \
		and NavigationServer3D.map_get_path(map, Vector3(0, 0, -5), Vector3(0, 4.2, 1.6), true)[-1].y > 3.5, 600)
	for t: Vector3 in [SaloonUpstairs.ROOMS.owner[1] + Vector3(0, 0, -1.5), SaloonUpstairs.ROOMS.room3[1] + Vector3(1.2, 0, 0), Vector3(0, 4.2, 1.6)]:
		var path := NavigationServer3D.map_get_path(map, Vector3(0, 0, -5), t, true)
		check(path.size() > 1 and path[path.size() - 1].distance_to(t) < 0.5, "upstairs on the navmesh: %s reachable from the hall" % t)
	check(world.reachable_seats() == world.seat_count(), "every seat still reachable with the stair (%d/%d)" % [world.reachable_seats(), world.seat_count()])
	for t: SaloonTable in world.tables:
		for seat: Dictionary in t.seats:
			check(not SaloonUpstairs.STAIR_BLOCK.has_point(Vector2(seat.approach.x, seat.approach.z)), "no seat approach on the stair")
	# the player walks up the stair (real physics)
	var p := world.player
	p.global_position = Vector3(5.15, 0.1, -3.9)
	p.rotation.y = 0.0 # -Z: up the stair
	p.set_physics_process(false) # headless: no captured mouse, so the body is driven here with the player's own collider
	for i in 400:
		p.velocity = Vector3(0, p.velocity.y - 20.0 / 60.0 if not p.is_on_floor() else 0.0, -Player.WALK)
		p.move_and_slide()
		await get_tree().physics_frame
		if p.global_position.z < -10.6:
			break
	p.set_physics_process(true)
	check(p.global_position.y > 4.0 and p.global_position.z < -9.5, "the player climbs the stair to the gallery (%s)" % p.global_position)
	p.global_position = Vector3(0, 0.05, -3)
	# old layouts: a bench where the stair stands moves, a clock behind it and a ceiling piece in the void go to storage
	Game.money = 5000
	for id: String in ["bench", "clock", "chandelier"]:
		Game.buy_furniture(id)
	Game.placed.clear()
	Game.place_item("bench", Vector3(5.0, 0, -7.0), PI / 2, 0)
	Game.place_item("clock", Vector3(5.85, 2.3, -7.8), -PI / 2, 0)
	Game.place_item("chandelier", Vector3(0.0, Furniture.CEILING_Y, -6.0), 0.0, 0)
	var fit := Game.fit_layout_to_upstairs()
	var bench: Dictionary = Game.placed.filter(func(e: Dictionary) -> bool: return e.item == "bench")[0] if Game.placed.size() > 0 else {}
	check(fit == [1, 2] and Game.placed.size() == 1 and Game.free_count("clock") == 1 and Game.free_count("chandelier") == 1,
		"old layout fitted: 1 moved, 2 stored, nothing lost (%s)" % [fit])
	check(not bench.is_empty() and not BuildMode._ceiling_footprint(Vector3(bench.x, 0, bench.z), bench.rot, Furniture.ITEMS.bench[6]).intersects(SaloonUpstairs.STAIR_BLOCK),
		"the moved bench is off the stair")
	check(Game.fit_layout_to_upstairs() == [0, 0], "fitting twice changes nothing")
	# build mode: no floor piece on the stair, no ceiling piece over the void
	check(not world.build._floor_free(Vector3(5.1, 0, -7.0), 0.0, Vector3(0.6, 0.8, 0.6), false), "build mode: the stair is not floor space")
	check(not world.build._ceiling_free(Vector3(0.5, Furniture.CEILING_Y, -6.5), 0.0, Furniture.ITEMS.chandelier[6]), "build mode: nothing hangs over the void")
	check(world.build._ceiling_free(Vector3(-2.0, Furniture.CEILING_Y, -12.6), 0.0, Furniture.ITEMS.chandelier[6]), "build mode: the back floor still holds ceiling pieces")
	Game.placed.clear()
	Game.reset_new_game() # while the world still listens (its lambdas must not outlive it)
	world.queue_free()
	await _frames(2)


## Visible growth: expansion sites stay off every lot and the main street, cabins and settlers appear step by
## step (once), the new homes are reachable.
func test_town_growth() -> void:
	var street := Rect2(SaloonWorld.PLAY_MIN.x, Town.wz(3.5), SaloonWorld.PLAY_MAX.x - SaloonWorld.PLAY_MIN.x, Town.wz(12.5) - Town.wz(3.5))
	var play := Rect2(SaloonWorld.PLAY_MIN, SaloonWorld.PLAY_MAX - SaloonWorld.PLAY_MIN)
	var bad := []
	for id: String in TownGrowth.SITES:
		var y := TownGrowth.yard_rect(id)
		if y.intersects(street) or not play.encloses(y.grow(2.0)):
			bad.append(id)
		for lot: String in Town.LOTS:
			if y.grow(1.5).intersects(_lot_rect(lot)):
				bad.append("%s/%s" % [id, lot])
		for other: String in TownGrowth.SITES:
			if other != id and y.intersects(TownGrowth.yard_rect(other)):
				bad.append("%s/%s" % [id, other])
	check(bad.is_empty(), "growth sites keep off the lots, the street and each other (%s)" % [bad])
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await _frames(3)
	check(w.growth == null, "no growth during the campaign")
	Game.story.ending = "holds"
	Game.story.ending_day = 30
	Game.day = 52 # two steps
	w.sync_growth()
	check(w.growth != null and w.growth.step == 2 and w.growth.get_node_or_null("cabin_a") != null and w.growth.get_node_or_null("cabin_c") == null,
		"day 52 of free play: two cabins")
	var n := w.sim.residents.size()
	Game.day = 90
	w.sync_growth()
	w.sync_growth()
	check(w.growth.step == 5 and w.sim.residents.size() == n + 4 and w.sim.residents.filter(func(r: Resident) -> bool: return r.data.id == "settler_abner").size() == 1,
		"all five steps, each settler once (%d residents)" % w.sim.residents.size())
	var map := w.get_world_3d().navigation_map
	var far := TownGrowth.door_point("cabin_d")
	await _until(func() -> bool: return NavigationServer3D.map_get_path(map, Town.at(Vector3(0, 0, 6)), far, true).size() > 1 \
		and NavigationServer3D.map_get_path(map, Town.at(Vector3(0, 0, 6)), far, true)[-1].distance_to(far) < 0.8, 600)
	for id: String in TownGrowth.SITES:
		var dp := TownGrowth.door_point(id)
		var path := NavigationServer3D.map_get_path(map, Town.at(Vector3(0, 0, 6)), dp, true)
		check(path.size() > 1 and path[-1].distance_to(dp) < 0.8, "the door of %s is reachable through its gate" % id)
	for k: String in ["DLG_SETTLER_ABNER_1", "DLG_SETTLER_ROSA_F", "GROWTH_SIGN_LOTS"]:
		check(tr(k) != k, "%s is written" % k)
	Game.reset_new_game()
	w.queue_free()
	await _frames(2)


## The horse: mount, gallop (faster than running), doorways blocked on horseback, dismount beside it,
## hitch at the stable and whistle back to the saloon, saved position.
func test_horse() -> void:
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await _frames(3)
	var h := w.horse
	var p := w.player
	check(h != null and h.global_position.distance_to(Horse.SALOON_HITCH) < 0.1, "the horse waits at the saloon rail")
	check(h._legs.size() == 4 and h._head != null and h._tail != null, "the riding horse model is jointed")
	check(h._prompt.get_prompt(p) == tr("PROMPT_MOUNT"), "it offers a ride")
	p.global_position = h.global_position + Vector3(1.5, 0.05, 0)
	p.mount_horse(h)
	check(p.mount == h and h.rider == p and p.collision_mask & Player.MOUNT_BLOCK, "mounted")
	p.set_physics_process(false)
	# gallop down the street for one second
	p.global_position = Town.at(Vector3(0, 0.05, 8))
	p.rotation.y = -PI / 2.0 # facing +X
	for i in 60:
		p.velocity = p.transform.basis * Vector3(0, 0, -Horse.GALLOP)
		p.velocity.y = -1.0
		p.move_and_slide()
		await get_tree().physics_frame
	await _frames(1)
	var ran := Town.at(Vector3(0, 0, 8)).distance_to(Vector3(p.global_position.x, 0, p.global_position.z))
	check(ran > Player.RUN * 1.2, "galloping covers more ground than running (%.1f m in 1 s)" % ran)
	check(h.global_position.distance_to(p.global_position) < 0.01 and h.gait_speed > Horse.TROT, "the horse follows the rider at a gallop")
	# the veiny forearm on the reins (owner request 2026-12-14): up at a gallop, gone at a trot
	check(RideArm.wants(p) and not p._ride_arm.visible, "a gallop calls for the forearm (not shown yet)")
	for i in 30:
		p._ride_arm.step(1.0 / 60.0, RideArm.wants(p), h._phase)
	check(p._ride_arm.visible and p._ride_arm.grip > 0.99, "the veiny forearm grips the reins at a gallop")
	p.velocity = p.transform.basis * Vector3(0, 0, -Horse.TROT)
	check(not RideArm.wants(p), "a trot lets go of it")
	for i in 30:
		p._ride_arm.step(1.0 / 60.0, RideArm.wants(p), h._phase)
	check(not p._ride_arm.visible and p._ride_arm.grip == 0.0, "the forearm drops out of view at a trot")
	# a doorway stops a rider: push into the saloon's front door from the street
	p.global_position = Vector3(0, 0.05, 2.0)
	p.rotation.y = 0.0
	for i in 60:
		p.velocity = Vector3(0, -1.0, -Horse.TROT)
		p.move_and_slide()
		await get_tree().physics_frame
	check(p.global_position.z > 0.0, "no riding into the saloon (z %.2f)" % p.global_position.z)
	# dismount in the street: beside the horse, on foot again
	p.global_position = Town.at(Vector3(0, 0.05, 8))
	await get_tree().physics_frame
	check(p.dismount(), "dismount in the street")
	check(p.mount == null and h.rider == null and p._shape.height == Player.STAND_HEIGHT and p.collision_mask == 1 | Horse.BODY_LAYER, "on foot again")
	var gap := Vector2(p.global_position.x - h.global_position.x, p.global_position.z - h.global_position.z).length()
	check(gap > 1.0 and gap < 2.5, "stepped down beside the horse (%.2f m)" % gap)
	check(Game.horse.get("at", "x") == "" and absf(float(Game.horse.x) - h.global_position.x) < 0.05, "left in the open: saved there")
	# hitch at the stable, then whistle it back to the saloon
	h.park("stable")
	check(Game.horse.at == "stable" and h.global_position.distance_to(h.hitch("stable")[0]) < 0.1, "hitched at the stable")
	var map := w.get_world_3d().navigation_map
	var st: Vector3 = h.hitch("stable")[0]
	var near := NavigationServer3D.map_get_closest_point(map, st)
	check(Vector2(near.x - st.x, near.z - st.z).length() < 2.0, "the stable rail stands by open ground")
	var post := w.get_node("Hitch_saloon") as Interactable
	check(post.get_prompt(p) == tr("PROMPT_WHISTLE"), "the saloon rail offers a whistle")
	post.interact(p)
	check(Game.horse.at == "saloon" and h.global_position.distance_to(Horse.SALOON_HITCH) < 0.1, "the horse comes back to the saloon")
	var saved := Game.to_dict()
	Game.horse = {}
	Game.from_dict(saved)
	check(Game.horse.get("at", "") == "saloon", "the horse's place is saved")
	Game.reset_new_game()
	w.queue_free()
	await _frames(2)


## Balance lot: rooms to let (rent minus linen in the report), brass taps, icebox, booked evenings,
## the homestead fund (free play only, brings growth sooner, no saloon upkeep).
func test_money_sinks() -> void:
	Game.reset_new_game()
	Game.money = 5000
	Game.reputation = 1.0
	check(Game.buy_upgrade("rooms") and Game.rooms_let() == 0, "a room bought, but nobody knows the saloon yet (rep 1)")
	Game.reputation = 3.0
	check(Game.rooms_let() == 1 and Game.room_rent() == Game.ROOM_RENT + 6, "rep 3: one room let at %d $" % Game.room_rent())
	Game.phase = Game.Phase.LAST_CALL
	var before := Game.money
	var r := Game.finish_day()
	check(int(r.get("rent", 0)) == Game.room_rent() and int(r.get("rooms", 0)) == 1, "the day report shows the rent")
	check(Game.money - before == int(r.bonus) + Game.room_rent() - (10 + 5 * Game.upgrade_count() + Game.ROOM_LINEN) - Game.wages(), "rent in, linen out")
	check(is_equal_approx(Game.prep_mult(), 1.0) and Game.buy_upgrade("brass_taps") and is_equal_approx(Game.prep_mult(), 0.8), "brass taps: mixing x0.8")
	check(Game.upgrade_lock("homestead") == "UPG_AFTER_FAIR" and not Game.buy_upgrade("homestead"), "the homestead fund waits for free play")
	Game.story.ending = "holds"
	Game.story.ending_day = Game.day
	var n := Game.upgrade_count()
	check(Story.town_growth(Game.day, Game.story) == 0 and Game.buy_upgrade("homestead"), "free play: a homestead funded")
	check(Story.town_growth(Game.day, Game.story) == 1 and Game.upgrade_count() == n, "a family settles at once, no saloon upkeep for it")
	check(Game.book_event("musician_visit") and not Game.book_event("festival"), "one booking at a time")
	Game.day = 11
	Game.roll_event()
	check(Game.event == "musician_visit" and not Game.story.has("booked"), "the booked evening happens the next morning")
	var saved := Game.to_dict()
	Game.reset_new_game()
	Game.from_dict(saved)
	check(Game.upgrade_level("rooms") == 1 and int(Game.story.get("funded", 0)) == 1, "sinks are saved")
	# upstairs: a let room shows its guest
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await _frames(3)
	var guests := w.upstairs._guests
	check(guests.get_child_count() == 4 and SaloonUpstairs.is_let("room1") and not SaloonUpstairs.is_let("room2"), "room 1 shows its traveller (%d props)" % guests.get_child_count())
	Game.money = 5000
	Game.buy_upgrade("rooms")
	await _frames(2)
	check(guests.get_child_count() == 8, "a second room let: its guest appears")
	Game.reset_new_game()
	w.queue_free()
	await _frames(2)


## Game feel pass: serve streak (pitch climbs, capped, resets after the window), the rider's bob follows
## the gait, residents shout when a horse gallops past.
func test_game_feel() -> void:
	Game._streak_at = -100.0
	check(Game.serve_streak() == 1 and Game.serve_streak() == 2 and Game.serve_streak() == 3, "serves close together make a streak")
	check(Game.streak_pitch(1) == 1.0 and Game.streak_pitch(3) > Game.streak_pitch(2) and Game.streak_pitch(40) == 1.5, "the coin rings higher, up to a cap")
	Game._streak_at -= Game.STREAK_WINDOW + 1.0
	check(Game.serve_streak() == 1, "a pause ends the streak")
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await _frames(3)
	var h := w.horse
	h.gait_speed = 0.0
	var still := 0.0
	var gal := 0.0
	for i in 40:
		h._phase = i * 0.2
		h.gait_speed = 0.0
		still = maxf(still, absf(h.ride_bob()))
		h.gait_speed = Horse.GALLOP
		gal = maxf(gal, absf(h.ride_bob()))
	check(gal > still * 2.5 and gal < 0.12, "the gallop rocks the rider more than a standstill (%.3f vs %.3f)" % [gal, still])
	if not w.sim.residents.any(func(x: Resident) -> bool: return x.is_inside_tree()):
		w.sim._appear(w.sim.residents[0]) # early morning: bring one resident out
		await _frames(2)
	var out: Array = w.sim.residents.filter(func(x: Resident) -> bool: return x.is_inside_tree() and x.bubble != null)
	check(not out.is_empty(), "a resident is in town")
	if out.is_empty():
		w.queue_free()
		return
	var r: Resident = out[0]
	r.visible = true
	h.global_position = r.global_position + Vector3(1.2, 0, 0)
	h._startle()
	check(r.bubble.visible and r.bubble.text.begins_with("") and r.has_meta("startled"), "a resident shouts at the galloping horse")
	r.bubble.visible = false
	h._startle()
	check(not r.bubble.visible, "one shout, not one per frame")
	Game.reset_new_game()
	w.queue_free()
	await _frames(2)


func _test_box(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	body.add_child(cs)


## Walks the player (driven by hand: velocity + _step_up + move_and_slide) for `frames` physics frames.
func _walk(p: Player, from: Vector3, vel: Vector3, frames: int) -> void:
	p.global_position = from
	p.velocity = Vector3.ZERO
	await get_tree().physics_frame
	for i in frames:
		p.velocity = Vector3(vel.x, -0.5, vel.z)
		p._step_up(1.0 / 60.0)
		p.move_and_slide()
		await get_tree().physics_frame


## Owner playtest: any rise in the floor needed a jump. Steps up to Player.STEP_MAX are walked up, walls are not.
func test_step_up() -> void:
	var root := Node3D.new()
	root.position = Vector3(500, 0, 500) # away from anything else in the test scene
	add_child(root)
	var body := StaticBody3D.new()
	root.add_child(body)
	_test_box(body, Vector3(20, 1, 20), Vector3(0, -0.5, 0))
	_test_box(body, Vector3(3, 0.2, 4), Vector3(0, 0.1, -3.0))   # a 20 cm step, its edge at z -1
	_test_box(body, Vector3(3, 0.02, 4), Vector3(4, 0.01, -3.0)) # a 2 cm threshold
	_test_box(body, Vector3(3, 1.2, 0.5), Vector3(-4, 0.6, -1.25)) # a 1.2 m wall
	var p := Player.new()
	root.add_child(p)
	p.set_physics_process(false) # driven by hand below (a disabled node would leave the physics space)
	p.set_process(false)
	await get_tree().physics_frame
	await _walk(p, root.position + Vector3(0, 0.05, 0), Vector3(0, 0, -3.0), 60)
	check(p.global_position.y > 0.17 and p.global_position.z < root.position.z - 1.5, "walks up a 20 cm step without jumping (y %.2f)" % p.global_position.y)
	await _walk(p, root.position + Vector3(4, 0.05, 0), Vector3(0, 0, -3.0), 60)
	check(p.global_position.y > 0.01 and p.global_position.z < root.position.z - 1.5, "walks over a 2 cm threshold")
	await _walk(p, root.position + Vector3(-4, 0.05, 0), Vector3(0, 0, -3.0), 60)
	check(p.global_position.y < 0.1 and p.global_position.z > root.position.z - 1.1, "a 1.2 m wall still stops the player")
	root.queue_free()
	await get_tree().process_frame


## Owner playtest fixes 2026-12-13: cutscenes open on the picture (not black), last call empties the saloon,
## autosave only writes a live game, door sounds stay near.
func test_playtest_fixes() -> void:
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await _frames(2)
	var cs := Cutscene.new(w)
	w.add_child(cs)
	check(cs._fade.color.a == 0.0, "a cutscene does not open on a black screen")
	cs.finish()
	await get_tree().process_frame
	var live := Game.session_live
	Game.session_live = false
	check(not Game.autosave(), "no autosave without a live game")
	Game.session_live = live
	check(Game.SFX_RANGE.door_creak < 20.0, "doors are a near sound")
	var fresh: Node = load("res://scripts/autoload/settings.gd").new()
	check(fresh.quality == 3, "graphics default to Ultra")
	fresh.free()
	var c := w.spawn_customer("traveler")
	c.state = Customer.State.WAITING_SEAT
	c.closing_time()
	check(c.state == Customer.State.LEAVING, "last call sends waiting customers home")
	c.queue_free()
	check(Game.clean_saloon_name("  The   [Golden] Spur  ") == "The Golden Spur", "saloon names are cleaned")
	check(Game.clean_saloon_name("x".repeat(60)).length() == Game.SALOON_NAME_MAX, "saloon names are capped")
	Game.set_saloon_name("The Thirsty Cactus")
	check(Game.saloon_display_name() == "THE THIRSTY CACTUS", "the sign shows the owner's name")
	var sd := Game.to_dict()
	Game.set_saloon_name("")
	check(Game.saloon_display_name() == tr("SIGN_SALOON_SMALL"), "an empty name keeps the default sign")
	Game.from_dict(sd)
	check(Game.saloon_name == "The Thirsty Cactus", "the saloon's name is saved")
	var np := SaloonNamePanel.make("SALOON_NAME_SAVE")
	w.ui.add_child(np)
	var got := []
	np.confirmed.connect(func(n: String) -> void: got.append(n))
	np.edit.text = "Le Saloon Rouge"
	np._confirm()
	check(got == ["Le Saloon Rouge"], "the name panel gives back the typed name")
	Game.set_saloon_name("")
	var board := w.level.get_node_or_null("PriceBoard") as PriceBoard
	check(board != null and PriceBoard.board_text().contains(tr(Game.DRINKS.cactus_fizz.name)), "the saloon's price board lists the house taps")
	var pl := w.player
	pl.set_held(String(Game.DRINKS.keys()[0]))
	var thrown := pl.throw_held()
	check(thrown is ThrownItem and pl.held == "" and thrown.linear_velocity.length() > 3.0, "a dropped drink flies as a physics body")
	var y0 := thrown.global_position.y
	for i in 20:
		await get_tree().physics_frame
	check(not is_instance_valid(thrown) or thrown.global_position.y != y0, "the thrown glass moves under physics")
	if is_instance_valid(thrown):
		thrown.queue_free()
	Game.reset_new_game() # while the world still listens (its lambdas must not outlive it)
	w.queue_free()
	await _frames(2)


## Owner playtest answers 2026-12-13: drinking and drunkenness, the endless tray that sways and drops its top
## glass, the domino table with a seated opponent, the horse's lead rope.
func test_tray_drink_dominoes() -> void:
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await _frames(2)
	var p := w.player
	p.set_held("cactus_fizz")
	check(p.drink() and p.held == "" and p.drunk > 0.2, "the owner drinks the glass in hand (drunk %.2f)" % p.drunk)
	check(not p.drink(), "nothing to drink with empty hands")
	var stand := w.level.get_node("TrayStand") as Interactable
	stand.interact(p)
	check(p.held == "tray" and p.tray != null, "a tray from the counter")
	for i in 30:
		p.take_drink("cactus_fizz")
	p.take_drink("sarsaparilla")
	check(p.tray.count() == 31 and p.tray.layers() == 5, "the tray takes any number of glasses, stacked in layers")
	check(p.carries("sarsaparilla") and p.has_drink() and p.held_name() == tr("ITEM_TRAY") % 31, "carried drinks are known")
	var c := w.spawn_customer("traveler")
	c.order = "sarsaparilla"
	c.state = Customer.State.ORDERING
	c.patience = c.patience_max
	var cash := Game.money
	c.serve(p)
	check(Game.money > cash and p.tray.count() == 30 and p.held == "tray", "a customer is served from the tray")
	c.queue_free()
	var top_y := Tray.rest(29).y
	check(top_y > Tray.rest(0).y + 3.5 * Tray.LAYER_H, "upper layers sit higher")
	var fell := []
	p.tray.glass_fell.connect(func(d: String) -> void: fell.append(d))
	for i in 240: # sober stop-and-go shoves near the stack rhythm: it swings and loses its top glass
		p.tray.step(1.0 / 60.0, Vector3(6.0 if (i / 30) % 2 == 0 else -6.0, 0, 0), 0.0, 0.0)
	check(not fell.is_empty() and p.tray.count() < 30, "a tall swaying stack drops its top glass (%d fell)" % fell.size())
	var calm := Tray.new()
	for i in 3:
		calm.add("cactus_fizz")
	for i in 90:
		calm.step(1.0 / 60.0, Vector3(6.0 if (i / 8) % 2 == 0 else -6.0, 0, 0), 0.0, 0.0)
	check(calm.count() == 3, "a single layer never topples")
	calm.free()
	var n := p.tray.count()
	stand.interact(p)
	check(p.held == "" and p.tray == null, "the tray goes back on the counter (%d house drinks pour away)" % n)
	# dominoes: a real table with a seated opponent, the game opens from the near chair
	var dt := w.level.get_node_or_null("DominoTable")
	check(dt != null and dt.get_node_or_null("DominoPlayer") is CharacterVisual, "the domino table has an opponent")
	# the horse's lead rope shows while hitched, not while ridden
	var h := w.horse
	h.park("saloon")
	h.sync_rope()
	check(h._rope.size() == Horse.ROPE_SEGS and h._rope.all(func(m: MeshInstance3D) -> bool: return m.visible), "a hitched horse is tied by a rope")
	check(h._rope[0].global_position.distance_to(h.rail_point("saloon")) < 2.5, "the rope reaches the rail")
	Game.horse = {}
	h.sync_rope()
	check(h._rope.all(func(m: MeshInstance3D) -> bool: return not m.visible), "no rope when the horse is not hitched")
	Game.reset_new_game()
	w.queue_free()
	await _frames(2)



## La Mine de Dusty Spur: its own lot out of town, a walkable sealed gallery, a vein that pays through Game.
func test_mine() -> void:
	check(Town.LOTS.has("mine") and Town.lot_at(Mine.ANCHOR.x, Mine.ANCHOR.z) == "mine", "the mine has its lot")
	var mine_rect := _lot_rect("mine")
	var clear := true
	for lot: String in Town.LOTS:
		if lot != "mine" and _lot_rect(lot).grow(1.0).intersects(mine_rect):
			clear = false
	var street := Rect2(SaloonWorld.PLAY_MIN.x, Town.wz(3.5), SaloonWorld.PLAY_MAX.x - SaloonWorld.PLAY_MIN.x, Town.wz(12.5) - Town.wz(3.5))
	check(clear and not mine_rect.intersects(street) and mine_rect.end.y < Train.TRACK_Z - 10.0, "the mine lot keeps off the other lots, the street and the railway")
	var play := Rect2(SaloonWorld.PLAY_MIN, SaloonWorld.PLAY_MAX - SaloonWorld.PLAY_MIN)
	var end := Mine.to_world(Vector3(0, 0, Mine.GALLERY_END))
	check(play.has_point(Vector2(end.x, end.z)) and play.has_point(Vector2(Mine.origin().x, Mine.origin().z) + Vector2(0, 14)),
		"the yard and the whole gallery are inside the play area")
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await _frames(3)
	var mine := w.level.get_node_or_null("Mine") as Mine
	check(mine != null and mine.vein != null and mine.miner is CharacterVisual, "the mine is built with its vein and its miner")
	if mine == null:
		w.queue_free()
		return
	var cart := mine.get_node_or_null("RollingCart") as Node3D
	var cart_was := cart.position if cart else Vector3.ZERO
	await _frames(40)
	check(cart != null and cart.position.distance_to(cart_was) > 0.05, "a mine cart rolls on the rails")
	var space := w.get_world_3d().direct_space_state
	var floor_ok := true
	var roof_ok := true
	for z: float in [0.5, 3.0, 6.0, 8.0, 10.5, 12.0]:
		var top := Mine.to_world(Vector3(0.9, 1.6, z))
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 3.0, 1))
		floor_ok = floor_ok and not down.is_empty() and absf(down.position.y) < 0.15
		var up := space.intersect_ray(PhysicsRayQueryParameters3D.create(top, top + Vector3.UP * 4.0, 1))
		roof_ok = roof_ok and not up.is_empty() and up.position.y < 4.0
	check(floor_ok, "the gallery floor is walkable ground all the way in")
	check(roof_ok, "the gallery is roofed (sealed geometry)")
	var a := Mine.to_world(Vector3(-0.9, 1.0, -2.0))
	var b := Mine.to_world(Vector3(-0.9, 1.0, Mine.CHAMBER + 1.0))
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [w.player.get_rid()]
	check(space.intersect_ray(q).is_empty(), "nothing blocks the way from the portal to the chamber")
	var map := w.get_world_3d().navigation_map
	var goal := Mine.to_world(Mine.VEIN + Vector3(1.2, 0, -1.2))
	var from := Town.at(Vector3(0, 0, 6))
	var reach := func() -> bool:
		var path := NavigationServer3D.map_get_path(map, from, goal, true)
		return path.size() > 1 and path[-1].distance_to(goal) < 0.8
	var reached: bool = await _until(reach, 600)
	check(reached, "the vein is reachable on foot from the main street")
	var cash := Game.money
	mine.vein.interact(w.player)
	check(Game.money == cash + Game.MINE_NUGGET, "the vein pays a nugget through Game")
	check(mine.vein.get_prompt(w.player) == tr("PROMPT_MINE_VEIN"), "the vein offers more nuggets today")
	for i in Game.MINE_DAILY + 2:
		mine.pick()
	check(Game.money == cash + Game.MINE_NUGGET * Game.MINE_DAILY and Game.mine_left() == 0, "a few nuggets a day, no more")
	check(mine.vein.get_prompt(w.player) == tr("PROMPT_MINE_VEIN_DONE"), "the vein says it is worked out")
	Game.day += 1
	check(mine.pick() == Game.MINE_NUGGET, "the vein gives again the next day")
	for k: String in ["MINE_SIGN", "MINE_SIGNPOST", "PROMPT_MINE_VEIN", "PROMPT_MINE_VEIN_DONE", "NOTE_MINE_NUGGET", "NOTE_MINE_DONE", "PROMPT_MINE_MINER", "MINE_MINER_1", "MINE_MINER_3"]:
		check(tr(k) != k, "%s is written" % k)
	Game.reset_new_game()
	w.queue_free()
	await _frames(2)


## Saloon cellar (owner's concept sheet "La Cave"): the trapdoor behind the bar opens and closes, the real player
## walks down the stair to the cellar floor and back up, the stock shelves show the drinks in stock, the card
## room has its regulars, build mode keeps the hatch free.
func _cellar_walk(p: Player, from: Vector3, dir_z: float, frames: int, stop: Callable) -> void:
	p.global_position = from
	p.velocity = Vector3.ZERO
	await get_tree().physics_frame
	for i in frames:
		p.velocity = Vector3(0, p.velocity.y - 20.0 / 60.0 if not p.is_on_floor() else 0.0, dir_z * Player.WALK)
		p._step_up(1.0 / 60.0)
		p.move_and_slide()
		await get_tree().physics_frame
		if stop.call(p.global_position):
			break


func test_cellar() -> void:
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await _frames(2)
	var c := w.get_node_or_null("SaloonCellar") as SaloonCellar
	check(c != null and c.hatch != null and c.leaves.size() == 2, "the saloon has a cellar with a two-leaf trapdoor")
	if c == null:
		w.queue_free()
		return
	var p := w.player
	p.set_physics_process(false)
	check(not c.hatch_open and c.hatch.get_prompt(p) == tr("PROMPT_HATCH_OPEN"), "the trapdoor starts closed")
	# closed: the owner walks over it
	await _cellar_walk(p, Vector3(SaloonCellar.STAIR_X, 0.05, -2.6), -1.0, 70, func(g: Vector3) -> bool: return g.z < -5.0)
	check(p.global_position.y > -0.1 and p.global_position.z < -4.0, "a closed trapdoor is floor (%s)" % p.global_position)
	p.global_position = Vector3(0, 0.05, -3)
	c.hatch.interact(p)
	check(c.hatch_open and c.hatch.get_prompt(p) == tr("PROMPT_HATCH_CLOSE"), "E opens the trapdoor")
	await _frames(40)
	check(c.leaves.all(func(l: StaticBody3D) -> bool: return absf(l.rotation.z - PI / 2) < 0.05 and (l.get_child(1) as CollisionShape3D).disabled), "the open leaves stand up, out of the way")
	# down the stair to the cellar floor
	await _cellar_walk(p, Vector3(SaloonCellar.STAIR_X, 0.05, -2.6), -1.0, 300, func(g: Vector3) -> bool: return g.z < -7.5)
	check(absf(p.global_position.y - SaloonCellar.FLOOR_Y) < 0.15 and p.global_position.z < -7.2, "the player walks down the stair to the cellar floor (%s)" % p.global_position)
	p.global_position = Vector3(SaloonCellar.STAIR_X, -1.2, -5.0)
	check(c.set_hatch(false, p) and c.hatch_open, "the trapdoor does not close on someone in the opening")
	# and back up
	await _cellar_walk(p, Vector3(SaloonCellar.STAIR_X, SaloonCellar.FLOOR_Y + 0.05, -7.5), 1.0, 300, func(g: Vector3) -> bool: return g.z > -2.8)
	check(p.global_position.y > -0.1 and p.global_position.z > -3.0, "and back up into the bar (%s)" % p.global_position)
	p.global_position = Vector3(0, 0.05, -3)
	check(not c.set_hatch(false, p), "the trapdoor closes again")
	# nothing of the town ground is left inside the cellar
	var space := w.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(1.0, -0.4, -6.0), Vector3(1.0, -4.0, -6.0)))
	check(not hit.is_empty() and absf(hit.position.y - SaloonCellar.FLOOR_Y) < 0.05, "the cellar is open down to its floor (ground cut)")
	hit = space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-2.5, 1.0, -6.0), Vector3(-2.5, -1.0, -6.0)))
	check(not hit.is_empty() and absf(hit.position.y) < 0.05, "the hall floor still holds above the cellar")
	# the shelves follow the stock
	Game.inventory = {}
	c.refresh_stock(true)
	check(c.bottles_shown() == 0, "no stock, empty shelves")
	Game.inventory = {"beer_wheat": 6, "whiskey_cowboy": 1}
	c.refresh_stock()
	check(c.shown.get("beer_wheat", 0) == 3 and c.shown.get("whiskey_cowboy", 0) == 1, "one bottle per two servings, at least one (%s)" % c.shown)
	Game.inventory["beer_wheat"] = 100
	c.refresh_stock()
	check(c.shown.beer_wheat == SaloonCellar.MAX_PER_DRINK, "a big stock fills its row, capped")
	for id: String in Catalog.all_ids():
		if not Game.DRINKS[id].infinite:
			Game.inventory[id] = 60
	c.refresh_stock()
	check(c.bottles_shown() <= SaloonCellar.capacity() and c.shown.size() == Game.inventory.size(), "a huge stock still fits, every drink shown (%d)" % c.bottles_shown())
	check(get_tree().get_nodes_in_group("cellar_stock").size() == SaloonCellar.SHELVES.size()
		and (get_tree().get_nodes_in_group("cellar_stock")[0] as Interactable).get_prompt(p) == tr("PROMPT_CELLAR_STOCK"), "the stock shelves are interactable")
	# the card room
	var table := c.get_node_or_null("CardTable")
	check(table != null and table.find_children("CardPlayer*", "", false, false).size() == 3, "three regulars at the card table")
	check((c.get_node("CardSeat") as Interactable).get_prompt(p) == tr("PROMPT_CELLAR_CARDS"), "the free chair opens the card game")
	check(not w.build._floor_free(Vector3(SaloonCellar.STAIR_X, 0, -4.8), 0.0, Vector3(0.4, 0.5, 0.4), false), "build mode: no furniture on the trapdoor")
	for k: String in ["PROMPT_HATCH_OPEN", "PROMPT_HATCH_CLOSE", "NOTE_HATCH_BLOCKED", "PROMPT_CELLAR_STOCK", "PROMPT_CELLAR_CARDS"]:
		check(tr(k) != k, "%s is written" % k)
	p.set_physics_process(true)
	Game.reset_new_game()
	w.queue_free()
	await _frames(2)


## The gunsmith's catalogue panel (owner: "you can't see the guns"): a card with a rendered icon per piece, the
## selected one turning in a 3D preview, tabs per kind, buying from the detail's button.
func _gunsmith_catalogue(w: SaloonWorld) -> void:
	for id: String in GunStock.ITEMS:
		check(ResourceLoader.exists(GunStock.icon(id)) and ResourceLoader.exists("res://assets/models/%s.glb" % GunStock.ITEMS[id].model),
			"%s has its icon and its model" % id)
	var modal: Control = w.ui._modal
	var cards := modal.find_children("Card_*", "Button", true, false)
	check(cards.size() == GunStock.of_kind("revolver").size(), "one card per revolver (%d)" % cards.size())
	check(cards.all(func(c: Node) -> bool: return not c.find_children("*", "TextureRect", true, false).is_empty() \
		and (c.find_children("*", "TextureRect", true, false)[0] as TextureRect).texture != null), "every card shows its piece")
	await get_tree().process_frame
	var turn := modal.find_child("Turntable", true, false) as Node3D
	check(turn != null and turn.get_child_count() > 0, "the selected piece stands in the 3D preview")
	var y0 := turn.rotation.y if turn else 0.0
	await _frames(20)
	check(turn != null and is_instance_valid(turn) and absf(turn.rotation.y - y0) > 0.01, "the preview turns")
	(cards[2] as Button).pressed.emit()
	await get_tree().process_frame
	var heads := modal.find_child("Detail", true, false).find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(heads.has(tr("GUN_" + String(GunStock.of_kind("revolver")[2]).to_upper())), "clicking a card shows that piece")
	Game.money = 500
	Services.open(w.ui, "gunsmith", "long")
	modal = w.ui._modal
	cards = modal.find_children("Card_*", "Button", true, false)
	check(cards.size() == GunStock.of_kind("long").size() and String(cards[0].name) == "Card_" + String(GunStock.of_kind("long")[0]), "the long-guns tab lists the long guns")
	var buy := modal.find_child("Buy", true, false) as Button
	check(buy != null and not buy.disabled, "the buy button is live with the money")
	if buy:
		buy.pressed.emit()
	var first: String = GunStock.of_kind("long")[0]
	check(Game.arsenal.get(first, 0) == 1 and Game.money == 500 - GunStock.price(first), "buying from the panel")
	buy = w.ui._modal.find_child("Buy", true, false) as Button
	check(buy != null and buy.disabled and buy.text == tr("SHOP_OWNED"), "an owned gun cannot be bought again")
	Game.arsenal.erase(first)


## The gunsmith (owner's concept "ARMURERIE"): on its own lot, its door reachable from the street, a big
## room with the counter, the owner and many guns on show, and a counter where buying really works.
func test_gunsmith() -> void:
	check(Town.lot_at(31.7, -2.2) == "gunsmith", "the gunsmith has its lot")
	var rect := _lot_rect("gunsmith")
	var clear := true
	for lot: String in Town.LOTS:
		if lot != "gunsmith" and _lot_rect(lot).intersects(rect):
			clear = false
	var street := Rect2(SaloonWorld.PLAY_MIN.x, Town.wz(3.5), SaloonWorld.PLAY_MAX.x - SaloonWorld.PLAY_MIN.x, Town.wz(12.5) - Town.wz(3.5))
	check(clear and not rect.intersects(street), "the gunsmith lot keeps off the other lots and the street")
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	var b: Building = w.buildings.get("gunsmith")
	check(b != null, "the gunsmith is an enterable building")
	if b == null:
		w.queue_free()
		return
	check(b.global_position.distance_to(Town.at(Vector3(31.7, 0, -2.2))) < 0.01, "the gunsmith stands on its lot")
	check(b.interior.size.x * b.interior.size.z > 60.0, "the gunsmith is large inside (%.0f m2)" % (b.interior.size.x * b.interior.size.z))
	var labels := b.find_children("*", "Label3D", true, false).map(func(l: Label3D) -> String: return l.text)
	check(labels.has(tr("SIGN_GUNSMITH")), "the gunsmith shows its sign")
	w.sim.set_doors_locked(false)
	var map := w.get_world_3d().navigation_map
	await _until(func() -> bool: return NavigationServer3D.map_get_iteration_id(map) > 0, 120)
	var goal := b.to_global(b.spots[0])
	var path := PackedVector3Array()
	for i in 300:
		path = NavigationServer3D.map_get_path(map, w.SPAWNS[1], goal, true)
		if path.size() > 1 and path[path.size() - 1].distance_to(goal) < 0.8:
			break
		await get_tree().physics_frame
	check(path.size() > 1 and path[path.size() - 1].distance_to(goal) < 0.8, "the gunsmith's door is reachable from the street")
	var models := b.interior_root.get_children().map(func(n: Node) -> String:
		return String(n.get_child(n.get_child_count() - 1).scene_file_path).get_file() if n.get_child_count() > 0 else "")
	check(models.count("gunsmith_counter.glb") == 2, "the long glass counter")
	var racks := models.filter(func(m: String) -> bool: return m.begins_with("gunsmith_") and (m.contains("rack") or m.contains("board") or m.contains("barrel")))
	check(racks.size() >= 7, "many weapons on racks, boards and barrels (%d)" % racks.size())
	var owner := b.interior_root.get_node_or_null("GunsmithOwner")
	check(owner is CharacterVisual and b.to_local(owner.global_position).z > b.to_local(b.to_global(b.at(0, GunsmithInterior.COUNTER_V))).z,
		"the owner stands behind the counter")
	var goods := b.interior_root.get_children().filter(func(n: Node) -> bool: return n.name.begins_with("Goods_"))
	check(goods.size() == GunStock.of_kind("revolver").size(), "the revolvers for sale are on show (%d)" % goods.size())
	var counter: Interactable = null
	for it: Interactable in b.interior_root.find_children("*", "Interactable", true, false):
		if it.prompt_key == "PROMPT_GUNSMITH":
			counter = it
	check(counter != null, "the counter can be used")
	if counter:
		counter.interact(w.player)
		check(w.ui.is_modal_open(), "the counter opens the gunsmith's panel")
		await _gunsmith_catalogue(w)
		w.ui.close_modal()
	Game.money = 100
	check(Game.buy_gun("schofield") and Game.money == 100 - GunStock.price("schofield") and Game.arsenal.get("schofield", 0) == 1,
		"buying a revolver takes the money and the gun is owned")
	var m := Game.money
	check(not Game.buy_gun("schofield") and Game.money == m, "a gun is sold once")
	check(Game.buy_gun("ammo_pistol") and Game.buy_gun("ammo_pistol") and Game.arsenal.ammo_pistol == 2, "ammunition by the box")
	Game.money = 10
	check(not Game.buy_gun("carbine") and Game.money == 10 and not Game.arsenal.has("carbine"), "no money, no gun")
	check(not Game.buy_gun("bazooka"), "only the catalogue is sold")
	var saved := Game.to_dict()
	Game.reset_new_game()
	check(Game.arsenal.is_empty() and Game.from_dict(saved) and Game.arsenal.get("schofield", 0) == 1 and Game.arsenal.get("ammo_pistol", 0) == 2,
		"the arsenal is saved")
	for k: String in ["SIGN_GUNSMITH", "BLD_GUNSMITH", "PROMPT_GUNSMITH", "GUNSMITH_TITLE", "GUN_TAG"] + GunStock.ITEMS.keys().map(func(id: String) -> String: return "GUN_" + id.to_upper()):
		check(tr(k) != k, "%s is written" % k)
	Game.reset_new_game()
	w.queue_free()
	await _frames(2)


## Owner playtest 1 (B8 hotbar, B10 glasses, B11 broom and stains): the checks live in tests/test_props.gd.
func test_props() -> void:
	await load("res://tests/test_props.gd").new().run(self)


## Owner playtest 1 (C5 talk in the world, C3 the map): the checks live in tests/test_talk_map.gd.
func test_talk_map() -> void:
	await load("res://tests/test_talk_map.gd").new().run(self)


## Owner playtest 1 (B13 real darts, D2 the lasso): the checks live in tests/test_throwing.gd.
func test_throwing() -> void:
	await load("res://tests/test_throwing.gd").new().run(self)


## LOT 1 (lasso outcome method, led creatures vs walls, the hygiene inspection from the real saloon): tests/test_lot1.gd.
func test_lot1() -> void:
	await load("res://tests/test_lot1.gd").new().run(self)


## LOT 8 (concept sheets integration, ending illustrations and the full-screen ending): tests/test_lot8.gd.
func test_lot8() -> void:
	await load("res://tests/test_lot8.gd").new().run(self)


## Owner feedback of 2026-12-16: tests/test_look2.gd.
func test_look2() -> void:
	await load("res://tests/test_look2.gd").new().run(self)


## Co-op pieces and the arrival on horseback: tests/test_coop.gd.
func test_coop() -> void:
	await load("res://tests/test_coop.gd").new().run(self)


## Cigars and cigarettes: tests/test_smoking.gd.
func test_smoking() -> void:
	await load("res://tests/test_smoking.gd").new().run(self)


## The weed garden: tests/test_garden.gd.
func test_garden() -> void:
	await load("res://tests/test_garden.gd").new().run(self)


## The train: tests/test_train.gd.
func test_train() -> void:
	await load("res://tests/test_train.gd").new().run(self)


## The owner's slap: tests/test_slap.gd.
func test_slap() -> void:
	await load("res://tests/test_slap.gd").new().run(self)


## Free darts: tests/test_dart_throw.gd.
func test_dart_throw() -> void:
	await load("res://tests/test_dart_throw.gd").new().run(self)


## LOT 9 (alpha stabilisation: save compatibility, playtest quick route): tests/test_lot9.gd.
func test_lot9() -> void:
	await load("res://tests/test_lot9.gd").new().run(self)


## Lot 34 (game feel: darts, card room, spontaneous situations): tests/test_lot34.gd.
func test_lot34() -> void:
	await load("res://tests/test_lot34.gd").new().run(self)


## Owner playtest 1, art pass (B2/B4 bunting and walls, C6 stove and tumbleweed, D3 snakes): tests/test_art.gd.
func test_art() -> void:
	await load("res://tests/test_art.gd").new().run(self)


## Lots 5 and 7 (game feel): the checks live in tests/test_lot57.gd.
func test_lot57() -> void:
	await load("res://tests/test_lot57.gd").new().run(self)


## Lot 26 (game feel, reactive props): the checks live in tests/test_feel.gd.
func test_feel() -> void:
	await load("res://tests/test_feel.gd").new().run(self)


## Save slots, credits, demo, tips, curiosities, regulars' stories, music: tests/test_lot10.gd.
func test_lot10() -> void:
	await load("res://tests/test_lot10.gd").new().run(self)
