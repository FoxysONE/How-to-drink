extends RefCounted
## Save slots, credits, demo, one-time tips, curiosities, regulars' stories, background music.
## Run from tests/test_runner.gd (test_lot10); TEST_ONLY=test_lot10 runs it alone.

var r: Node


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	check(Game.save_dir != Game.SAVE_DIR, "the tests write away from the player's saves")
	if Game.save_dir == Game.SAVE_DIR:
		return # never delete a real saloon
	await _slots()
	_strings()
	_bonds()
	_tips()
	_saved_state()
	_music()
	await _world()
	for s: String in Game.SLOTS:
		Game.delete_save(s)
	Game.slot = "slot1"
	Game.reset_new_game()


func _button(root: Node, text: String) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func _slots() -> void:
	for s: String in Game.SLOTS:
		Game.delete_save(s)
	check(not Game.has_save() and Game.latest_slot() == "" and Game.save_info("slot1").is_empty(), "no saloon on file")
	Game.reset_new_game()
	Game.saloon_name = "Alpha"
	Game.money = 111
	Game.slot = "slot1"
	Game.save_game()
	Game.saloon_name = "Beta"
	Game.money = 222
	Game.slot = "slot2"
	Game.save_game()
	check(Game.save_info("slot1").money == 111 and Game.save_info("slot2").name == "Beta", "each saloon keeps its own file")
	_stamp("slot1", "2030-01-02T10:00:00")
	_stamp("slot2", "2030-01-01T10:00:00")
	check(Game.latest_slot() == "slot1", "Continue takes the saloon played last")
	check(Game.load_game("slot2") and Game.money == 222 and Game.slot == "slot2", "loading a saloon makes it the one saved to")
	Game.load_game("test_missing")
	check(Game.slot == "slot2", "a name that is no slot never becomes one")
	var f := FileAccess.open(Game.save_path("slot3"), FileAccess.WRITE)
	f.store_string("{ broken")
	f.close()
	check(Game.save_info("slot3").is_empty() and Game.has_save("slot3") and Game.latest_slot() == "slot1", "an unreadable save is listed, never continued")
	# the menu
	var menu := (load("res://scenes/main_menu.tscn") as PackedScene).instantiate()
	r.add_child(menu)
	await r.get_tree().process_frame
	(menu._menu.find_child("Saves", true, false) as Button).pressed.emit()
	var panel: SavePanel = menu._ui.get_children().back()
	check(panel.mode == "load" and panel.find_children("Play", "Button", true, false).size() == 2, "the list plays the two readable saloons")
	panel._back()
	(menu._menu.find_child("NewGame", true, false) as Button).pressed.emit()
	panel = menu._ui.get_children().back() as SavePanel
	check(panel != null and panel.mode == "new", "all places taken: a new saloon asks which one it replaces")
	if panel:
		panel._back()
	Game.delete_save("slot3")
	await r.get_tree().process_frame
	menu._new_game()
	check(Game.slot == "slot3" and menu._ui.get_children().back() is SaloonNamePanel, "a free place: straight to the saloon's name")
	check(Game.save_info("slot1").money == 111 and Game.save_info("slot2").money == 222, "the other saloons are untouched")
	menu._ui.get_children().back().free()
	menu._menu.show()
	(menu._menu.find_child("Credits", true, false) as Button).pressed.emit()
	var credits: CreditsPanel = menu._ui.get_children().back()
	var text := ""
	for l: Label in credits.find_children("*", "Label", true, false):
		text += l.text + "\n"
	for who: String in ["arielalves", "gallacs", "jsabbott", "marishka1611", "Edwin3D", "pangolinbc", "pearcewilsonking", "rodeoclash", "Godot Engine"]:
		check(text.contains(who), "credited: " + who)
	credits._back()
	check(menu._menu.visible, "back from the credits")
	menu.queue_free()
	await r.get_tree().process_frame


func _stamp(slot: String, when: String) -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Game.save_path(slot)))
	d["saved_at"] = when
	var f := FileAccess.open(Game.save_path(slot), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


## Every text of the new lists exists in both languages.
func _strings() -> void:
	var keys := ["PROMPT_CURIO", "DEMO_END_TEXT", "CREDITS_AI"]
	for id: String in Curios.ITEMS:
		for s: String in ["", "_DESC", "_CLUE"]:
			keys.append("CURIO_" + id.to_upper() + s)
		check(ResourceLoader.exists("res://assets/models/%s.glb" % Curios.ITEMS[id][0]), "curiosity model: " + id)
		check(ResourceLoader.exists("res://assets/ui/items/curio_%s.png" % id), "curiosity icon: " + id)
	for id: String in Bonds.STORIES:
		for s: String in ["1_1", "1_2", "2_1", "2_2", "3_1", "3_2", "A", "B", "A_END", "B_END"]:
			keys.append(Bonds.key(id, s))
	for t: Array in GuideTips.TIPS:
		keys.append("TIP_" + String(t[0]).to_upper())
	var was := TranslationServer.get_locale()
	for lang: String in ["en", "fr"]:
		TranslationServer.set_locale(lang)
		for k: String in keys:
			if tr(k) == k:
				check(false, "missing text %s (%s)" % [k, lang])
	check(true, "%d new texts looked up in both languages" % keys.size())
	TranslationServer.set_locale(was)


func _bonds() -> void:
	Game.reset_new_game()
	check(not Game.bond_ready("gus"), "a stranger keeps the story to themselves")
	Game.friendship["gus"] = 1.0
	check(Game.bond_ready("gus") and not Game.bond_ready("iduna"), "a friend is ready, someone without a story never is")
	Game.bond_advance("gus")
	check(Game.bonds.gus.step == 1 and not Game.bond_ready("gus"), "one chapter a day")
	Game.day += 1
	Game.bond_advance("gus")
	Game.day += 1
	Game.bond_advance("gus")
	check(Game.bonds.gus.step == 2, "the last chapter waits for the owner's answer")
	var money := Game.money
	Game.bond_advance("gus", "A")
	check(Game.bonds.gus.step == 3 and Game.money == money + Bonds.REWARD and Game.stat_value("bonds") == 1, "answer A pays, the story is told")
	Game.day += 1
	Game.bond_advance("gus", "A")
	check(Game.money == money + Bonds.REWARD, "and is paid once")


func _tips() -> void:
	Game.reset_new_game()
	GuideTips.reset()
	Game.tutorial = 0
	check(GuideTips.step(null, 100.0) == "", "no tip during the first-day guide")
	Game.tutorial = Game.TUTORIAL.size()
	Game.day = 2
	Game.phase = Game.Phase.PREP
	var first := GuideTips.step(null, 100.0)
	check(first != "" and Game.tips.size() == 1, "a tip shows once the guide is over")
	check(GuideTips.step(null, 1.0) == first, "it stays on screen")
	check(GuideTips.step(null, GuideTips.SHOW) == "", "then leaves a quiet gap")
	var seen := {}
	for i in 40:
		GuideTips.step(null, 100.0)
	for id: String in Game.tips:
		seen[id] = true
	check(seen.size() == Game.tips.size() and not "staff" in Game.tips and not "rooms" in Game.tips, "each tip once, none before its day")


func _saved_state() -> void:
	Game.reset_new_game()
	Game.tips = ["mix"]
	Game.curios = ["cup"]
	Game.bonds = {"nora": {"step": 2, "day": 5, "end": ""}}
	Game.save_game("test")
	Game.reset_new_game()
	check(Game.tips.is_empty() and Game.curios.is_empty() and Game.bonds.is_empty(), "a new saloon starts clean")
	check(Game.load_game("test") and Game.tips == ["mix"] and Game.curios == ["cup"] and Game.bonds.nora.step == 2, "tips, curiosities and stories survive save/load")
	var d := Game.to_dict()
	d["curios"] = ["cup", "cup", "nonsense", 4]
	d["bonds"] = {"nora": 3, "nobody": {"step": 2}, "pip": {"step": 99, "end": "Z"}}
	d["tips"] = "x"
	check(Game.from_dict(d) and Game.curios == ["cup"] and Game.bonds.keys() == ["pip"] and Game.bonds.pip.step == 3 and Game.bonds.pip.end == "" and Game.tips.is_empty(), "a damaged save loads cleanly")
	Game.reset_new_game()
	for id: String in Curios.ITEMS:
		Game.take_curio(id)
	var money := Game.money
	check(money >= Curios.ITEMS.size() * Curios.REWARD + Curios.SET_REWARD and not Game.take_curio("cup") and Game.money == money, "the set pays its prize, nothing twice")
	check(InventoryPanel.entries("curios").size() == Curios.ITEMS.size(), "the inventory lists the curiosities")


func _music() -> void:
	check(AudioDirector.score_for(12.0, false, false, false) == "music_street_day" and AudioDirector.score_for(19.0, false, false, false) == "music_street_evening", "the street's music follows the hour")
	check(AudioDirector.score_for(12.0, true, false, false) == "" and AudioDirector.score_for(2.0, false, false, false) == "", "none indoors (the piano) nor at night")
	check(AudioDirector.score_for(12.0, true, true, false) == "music_danger" and AudioDirector.score_for(12.0, false, true, true) == "", "danger everywhere, silence under a cutscene or the Fair")
	for m: String in ["music_street_day", "music_street_evening", "music_danger", "music_fair", "piano_rag"]:
		check(ResourceLoader.exists("res://assets/audio/%s.wav" % m), "music: " + m)


func _world() -> void:
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	var map := w.get_world_3d().navigation_map
	for i in 600:
		await r.get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_path(map, Vector3(0, 0, 6), Vector3(0, 0, 12), true).size() > 1:
			break
	var space := w.get_world_3d().direct_space_state
	check(w.curios.nodes.size() == Curios.ITEMS.size(), "the curiosities lie around town")
	for id: String in w.curios.nodes:
		var at: Vector3 = w.curios.nodes[id].global_position
		var path := NavigationServer3D.map_get_path(map, Vector3(0, 0, 8), at, true)
		var gap := path[path.size() - 1].distance_to(at) if path.size() > 1 else INF
		check(gap < 1.6, "%s can be walked to (%.1f m short, at %s)" % [id, gap, at.round()])
		var q := PhysicsShapeQueryParameters3D.new()
		var ball := SphereShape3D.new()
		ball.radius = 0.25
		q.shape = ball
		q.collision_mask = 1
		q.transform.origin = at + Vector3(0, 0.45, 0)
		var hits := space.intersect_shape(q, 4).map(func(h: Dictionary) -> String: return str(h.collider.get_path()).right(60))
		check(hits.is_empty(), "%s is not inside a wall %s" % [id, hits])
	w.curios.nodes["cup"].interact(w.player)
	await r._frames(2)
	check("cup" in Game.curios and not w.curios.nodes.has("cup"), "picked up with E")
	# danger, from the real events
	var ad := w.audio_director
	check(not ad._in_danger(), "a quiet town is no danger")
	var raid := w.story.start_raid(false)
	check(ad._in_danger(), "raiders are")
	raid.done = true
	check(not ad._in_danger(), "a raid that is over is not")
	raid.queue_free()
	await r._frames(2)
	w.story.start_bank_robbery()
	check(not ad._in_danger(), "the gentleman still drinking is not")
	w.story.bank_rob.step = BankRobbery.Step.RUN
	check(ad._in_danger(), "his getaway is")
	w.story.bank_rob.queue_free()
	await r._frames(2)
	check(not ad._in_danger(), "and a freed robbery is no error")
	# a regular's story, from the talk choices to the answer
	var res: Resident = null
	for n: Resident in w.sim.residents:
		if n.data.id == "pip":
			res = n
	check(res != null, "Pip is in town")
	if res:
		Game.friendship["pip"] = 1.0
		Game.bonds["pip"] = {"step": 2, "day": 0, "end": ""}
		w.ui.open_dialogue(res, func() -> void: pass)
		var talk := w.ui._modal as TalkView
		check(talk != null and tr("DLG_BOND_3") in talk.choice_texts(), "the last chapter is offered")
		if talk:
			talk.pick(talk.choice_texts().find(tr("DLG_BOND_3")))
			check(talk.choice_texts() == [tr("BOND_PIP_A"), tr("BOND_PIP_B")], "and asks for an answer")
			talk.pick(1)
			check(Game.bonds.pip.end == "B", "the answer is kept")
			w.ui.close_modal()
	# the demo
	OS.set_environment("HTD_DEMO", "1")
	check(Demo.active() and not Demo.over(2) and Demo.over(3), "the demo closes on day 3")
	OS.set_environment("HTD_DEMO", "")
	check(not Demo.over(3), "the full game does not")
	Game.slot = "slot2"
	w.ui.open_demo_end()
	check(_button(w.ui, tr("MENU_MAIN_MENU")) != null and Game.has_save("slot2"), "the demo's end saves and offers the menu")
	w.ui.close_modal()
	w.queue_free()
	await r._frames(2)
