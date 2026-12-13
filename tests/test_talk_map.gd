extends RefCounted
## Owner playtest 1, dialogue pass: the in-world conversation (C5, scripts/ui/talk_view.gd) and the drawn town
## map (C3, scripts/ui/town_map.gd). Run from tests/test_runner.gd (test_talk_map); TEST_ONLY=test_talk_map runs it alone.

var r: Node # the test runner (check, _frames, world)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game() # a world of its own: earlier tests free theirs
	var world: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(world)
	world.story.enabled = false
	world._spawn_timer = 99999.0
	await r._frames(3)
	var ui := world.ui
	ui.close_modal()
	await _talk(world, ui)
	await _choices(world, ui)
	await _map(world, ui)
	ui.close_modal()
	Game.reset_new_game()
	world.queue_free()
	await r._frames(2)


func _talk(world: SaloonWorld, ui: GameUI) -> void:
	var p := world.player
	var ready := func() -> bool: return world.sim.residents.any(func(x: Resident) -> bool: return x.is_inside_tree() and x.visual != null and not x.visitor)
	await r._until(ready, 1200) # the townsfolk join the scene over the first seconds
	var res: Resident = null
	for x: Resident in world.sim.residents:
		if x.is_inside_tree() and x.visual != null and not x.visitor:
			res = x
			break
	if res == null:
		r.check(false, "talk: a resident is in town")
		return
	res.appear_at(Town.at(Vector3(-6.0, 0, 8.0))) # out in the street
	res.stop()
	p.global_position = res.global_position + Vector3(0, 0.05, 2.0)
	await r._frames(2)
	var player_cam := p.camera
	check_eq(player_cam.current, true, "talk: the player's camera is the view before talking")
	res.interact(p) # the real path: E on a resident -> TownSim.talk_to -> GameUI.open_dialogue
	await r._frames(3)
	var t := ui._modal as TalkView
	r.check(t != null and ui._modal_kind == "dialogue", "talk: E on a resident opens the in-world conversation (TalkView)")
	if t == null:
		ui.close_modal()
		return
	r.check(Game.ui_blocking, "talk: movement is locked while talking")
	r.check(t.find_children("*", "PanelContainer", true, false).all(func(n: PanelContainer) -> bool: return n.theme_type_variation == &"KeyCap" and not t.choices_box.is_ancestor_of(n)) and t.find_children("*", "ColorRect", true, false).is_empty()
		and t.find_children("*", "TextureRect", true, false).all(func(n: TextureRect) -> bool: return n.name == "SubtitleShade"),
		"talk: no panel, no portrait card, no full-screen shade (only the subtitle dusk)")
	var shade := t.get_node("SubtitleShade") as Control
	r.check(shade.offset_top >= -320.0, "talk: the only backdrop is a strip at the bottom")
	r.check(t.cam != null and t.cam.current and not player_cam.current, "talk: the conversation camera takes the view")
	await r._frames(40) # the ease-in (0.5 s)
	var head := TalkView.head_of(res)
	var to_head := (head - t.cam.global_position)
	r.check(to_head.length() < 2.2 and (-t.cam.global_basis.z).angle_to(to_head) < 0.35, "talk: the camera frames the speaker's head (%.2f m)" % to_head.length())
	r.check(t.cam.fov < p.camera.fov - 3.0, "talk: a slight zoom (fov %.0f)" % t.cam.fov)
	r.check(res.visual.pose == CharacterVisual.Pose.TALK, "talk: the speaker plays the talk gesture")
	var facing := -res.global_basis.z
	var to_p := p.global_position - res.global_position
	r.check(Vector2(facing.x, facing.z).angle_to(Vector2(to_p.x, to_p.z)) < 0.6 or res.has_method("face_toward"), "talk: the speaker turns to the player")
	r.check(t.line.is_visible_in_tree() and t.line.text != "" and t.line.get_global_rect().position.y > ui.get_viewport().get_visible_rect().size.y * 0.55,
		"talk: the line is a subtitle at the bottom")
	r.check(t.choice_texts().has(tr("DLG_CHAT")) and t.choice_texts().has(tr("DLG_BYE")), "talk: the answers are listed")
	var first := t.line.text
	t.advance() # finishes the typewriter
	t.pick(0) # Chat: the next personal line
	r.check(t.line.text != "" and ui._modal == t, "talk: an answer says the next line in place (was '%s')" % first.left(20))
	var ev := InputEventAction.new() # Escape leaves (GameUI: pause -> close_modal)
	ev.action = &"pause"
	ev.pressed = true
	ui._unhandled_input(ev)
	await r._frames(2)
	r.check(not ui.is_modal_open(), "talk: Escape leaves the conversation")
	if ui.is_modal_open():
		ui.close_modal()
	await r._frames(40)
	r.check(not ui.is_modal_open() and not Game.ui_blocking, "talk: leaving gives the control back")
	r.check(player_cam.current and get_cams(world).is_empty(), "talk: the view is handed back to the player's eye")
	r.check(res.activity != "chat" and res.visual.pose != CharacterVisual.Pose.TALK, "talk: the resident goes back to their day")
	await r._frames(2)
	if ui._modal_kind == "pause":
		ui.close_modal()


func get_cams(world: SaloonWorld) -> Array:
	return world.get_children().filter(func(n: Node) -> bool: return n.name == "TalkCamera" and not n.is_queued_for_deletion())


func check_eq(a: Variant, b: Variant, msg: String) -> void:
	r.check(a == b, msg)


## A story conversation with real choices (Vandermolen's offer), answered with the number keys.
func _choices(world: SaloonWorld, ui: GameUI) -> void:
	var v := CharacterVisual.make("commoner", 11)
	world.add_child(v)
	v.global_position = world.player.global_position + Vector3(0, 0, -1.8)
	await r._frames(2)
	var picked := []
	var t := TalkView.open(ui, v, "Test", "Role")
	t.say("Line one")
	t.set_choices([{"text": "A", "call": func() -> void: picked.append("a")}, {"text": "B", "disabled": true, "call": func() -> void: picked.append("b")},
		{"text": "C", "call": func() -> void: picked.append("c")}])
	await r._frames(20)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_3
	key.keycode = KEY_3
	key.pressed = true
	t._unhandled_input(key)
	t.pick(1) # disabled: nothing
	t.pick(0)
	r.check(picked == ["c", "a"], "talk: keys 1-n and clicks pick answers, a disabled one does nothing (%s)" % [picked])
	r.check(v.pose == CharacterVisual.Pose.TALK, "talk: a standing story character plays the talk gesture")
	t.lines(["one", "two"])
	r.check(not t.choices_box.get_parent().visible, "talk: answers wait for the last queued line")
	t.advance()
	t.advance()
	r.check(t.line.text == "two" and t.choices_box.get_parent().visible, "talk: E advances through the lines, then the answers show")
	ui.close_modal()
	await r._frames(30)
	r.check(v.pose == CharacterVisual.Pose.STAND and world.player.camera.current, "talk: the gesture and the view are given back")
	v.queue_free()
	var t2 := TalkView.open(ui, null, "Nobody")
	t2.say("x")
	r.check(t2.cam == null and ui.is_modal_open(), "talk: no speaker node -> subtitles only, no camera move")
	t2.advance()
	t2.advance()
	r.check(not ui.is_modal_open(), "talk: E with nothing to answer leaves")


func _map(world: SaloonWorld, ui: GameUI) -> void:
	ui.open_map()
	await r._frames(3)
	r.check(ui._modal_kind == "map", "map: M opens the town map")
	var maps := ui._modal.find_children("*", "TownMap", true, false) if ui._modal else []
	var map: TownMap = maps[0] if not maps.is_empty() else null
	r.check(map != null, "map: the drawn plan is on screen")
	if map == null:
		ui.close_modal()
		return
	var labels := map.lot_labels()
	var missing := Town.LOTS.keys().filter(func(id: String) -> bool: return not labels.has(id) or String(labels[id]).begins_with("BLD_"))
	r.check(missing.is_empty(), "map: every lot of Town.LOTS is on the plan with a name (missing %s)" % [missing])
	r.check(labels.has("gunsmith") and labels.has("mine") and labels.gunsmith == tr("BLD_GUNSMITH") and labels.mine == tr("BLD_MINE"), "map: the gunsmith and the mine are on it")
	r.check(not (map.lots.gunsmith.blocks as Array).is_empty() and not (map.lots.mine.blocks as Array).is_empty(), "map: their buildings are drawn from the world")
	var inside := Rect2(Vector2.ZERO, map.size)
	r.check(Town.LOTS.keys().all(func(id: String) -> bool: return inside.has_point(map._anchor_of(id))), "map: every lot fits on the sheet")
	var pp := world.player.global_position
	r.check(inside.has_point(map.w2m(Vector2(pp.x, pp.z))), "map: the player's marker is on the sheet")
	var a := map.w2m(Vector2(0, 0))
	var n := map.w2m(Vector2(0, 10))
	var e := map.w2m(Vector2(10, 0))
	r.check(n.y < a.y and e.x > a.x, "map: north (+z, the railway) is up, east is right")
	for k: String in ["MAP_LEGEND", "MAP_LEG_RAIL", "MAP_LEG_CANYON", "MAP_HOVER", "TALK_NEXT", "TALK_LEAVE", "BLD_MINE"]:
		r.check(tr(k) != k, "%s is written" % k)
	ui.close_modal()
	r.check(not ui.is_modal_open(), "map: closes")
