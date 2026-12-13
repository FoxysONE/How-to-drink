extends Node
## Pre-playtest check in a REAL window (debug build, not headless): drives the shipped UI the way a tester
## would and prints CHECK ok / FAIL lines, with screenshots in docs/look/playtest_check/.
## Covers: F10 console (open, commands, close), telemetry toggle in Settings and the report button,
## save / load round trip, the eight endings through the real finale (train, confrontation, ending screen),
## the move to free play (next morning, perks, growth).
## Run: tools/godot/Godot_v4.7.2-stable_win64_console.exe --path . --resolution 1600x900 res://tests/playtest_check.tscn
## Uses its own save slot ("playtest_check") and puts the telemetry setting back: the owner's saves are untouched.
## This is an automated driver, not a human playtest: it says the features work, not that they are fun.

const OUT := "res://docs/look/playtest_check/"
const SLOT := "playtest_check"
var world: SaloonWorld
var fails := 0
var passes := 0


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	# the endings counter lives in the player's profile: keep the owner's as it was
	var prof := ProjectSettings.globalize_path(Game.PROFILE)
	var had_profile := FileAccess.file_exists(prof)
	if had_profile:
		DirAccess.copy_absolute(prof, prof + ".playtest_check")
	await _console()
	await _telemetry()
	await _saves()
	for id: String in Story.ENDINGS:
		await _ending(id)
	print("PLAYTEST-CHECK done: %d ok, %d failed" % [passes, fails])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path(SLOT)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.save_path(SLOT) + ".bak"))
	if had_profile:
		DirAccess.copy_absolute(prof + ".playtest_check", prof)
		DirAccess.remove_absolute(prof + ".playtest_check")
	else:
		DirAccess.remove_absolute(prof)
	get_tree().quit(1 if fails > 0 else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
		print("CHECK ok   ", what)
	else:
		fails += 1
		print("CHECK FAIL ", what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


func _new_world() -> void:
	if world:
		world.queue_free()
		await _frames(2)
	Game.reset_new_game()
	get_tree().paused = false
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	await _frames(4)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(2)
	var u := e.duplicate() as InputEventKey
	u.pressed = false
	Input.parse_input_event(u)
	await _frames(2)


# ------------------------------------------------------------------ F10 console
func _console() -> void:
	await _new_world()
	var dc: DebugConsole = null
	for c in world.get_children():
		if c is DebugConsole:
			dc = c
	check(dc != null, "debug build: the F10 console exists")
	if dc == null:
		return
	check(not dc.visible, "console hidden at start")
	await _key(KEY_F10)
	check(dc.visible and Game.ui_blocking and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "F10 opens the console (game input paused, mouse free)")
	var run := func(line: String) -> String:
		dc._edit.text = line
		dc._edit.text_submitted.emit(line)
		return dc._out.text
	check(String(run.call("help")).begins_with("help |"), "help lists the commands")
	var m := Game.money
	run.call("money 500")
	check(Game.money == m + 500 or Game.money == 500, "money command (%d)" % Game.money)
	var r0 := Game.reputation
	run.call("rep 1.5")
	check(is_equal_approx(Game.reputation, minf(5.0, r0 + 1.5)), "rep command (adds: %.2f)" % Game.reputation)
	run.call("day 12")
	check(Game.day == 12, "day command")
	run.call("event festival")
	check(Game.event == "festival", "event command")
	var rep: String = run.call("report")
	check(rep.ends_with(".md") and FileAccess.file_exists(rep), "report command writes %s" % rep)
	check(String(run.call("nonsense")).begins_with("unknown command"), "unknown command answered")
	await _shot("console")
	await _key(KEY_F10)
	check(not dc.visible and not Game.ui_blocking and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "F10 closes it again")


# ------------------------------------------------------------------ telemetry in Settings
func _telemetry() -> void:
	var was := Settings.telemetry
	var panel := SettingsPanel.new()
	world.ui.add_child(panel)
	await _frames(3)
	var box: CheckBox = null
	var export_btn: Button = null
	for n in panel.find_children("*", "", true, false):
		if n is CheckBox and box == null:
			box = n # the game tab's only check box is the telemetry one
		if n is Button and (n as Button).text == tr("SET_TELEMETRY_EXPORT"):
			export_btn = n
	check(box != null and export_btn != null, "Settings shows the telemetry switch and the report button")
	if box and export_btn:
		box.button_pressed = not was
		await _frames(1)
		check(Settings.telemetry == not was, "the switch turns telemetry %s" % ("on" if not was else "off"))
		box.button_pressed = true
		await _frames(1)
		check(Telemetry.enabled(), "telemetry on")
		var before := DirAccess.get_files_at(ProjectSettings.globalize_path(Telemetry.DIR)).size() if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(Telemetry.DIR)) else 0
		export_btn.pressed.emit()
		await _frames(2)
		var after := DirAccess.get_files_at(ProjectSettings.globalize_path(Telemetry.DIR)).size()
		check(after >= before and after > 0, "the report button writes a report in %s" % ProjectSettings.globalize_path(Telemetry.DIR))
		await _shot("settings_telemetry")
		box.button_pressed = false
		await _frames(1)
		check(not Settings.telemetry and not Telemetry.enabled(), "the switch turns it off")
		box.button_pressed = was # put the owner's choice back
		await _frames(1)
	panel.queue_free()
	await _frames(2)


# ------------------------------------------------------------------ saves
func _saves() -> void:
	Game.money = 1234
	Game.day = 17
	Game.story.signatures = ["mabel"]
	Game.story.payments = [Story.Pay.PAID, Story.Pay.PENDING, Story.Pay.PENDING] # a day-17 game has Ezra's plan
	Game.upgrades["rooms"] = 2
	Game.horse = {"x": 3.0, "z": 9.0, "yaw": 1.0, "at": ""}
	check(Game.save_game(SLOT), "save to its own slot")
	Game.reset_new_game()
	check(Game.load_game(SLOT), "load it back")
	print("  loaded: money %d day %d signatures %s rooms %d horse %s" % [Game.money, Game.day, Game.story.signatures, Game.upgrade_level("rooms"), Game.horse])
	check(Game.money == 1234 and Game.day == 17, "money and day survive the round trip")
	check(Game.upgrade_level("rooms") == 2 and float(Game.horse.get("x", 0)) == 3.0, "upgrades and horse survive the round trip")
	check(Game.story.signatures.size() == 1, "story progress survives the round trip")


# ------------------------------------------------------------------ the eight endings and free play
func _ending(id: String) -> void:
	await _new_world()
	Game.day = 30
	Game.money = 3000
	var dc: DebugConsole = null
	for c in world.get_children():
		if c is DebugConsole:
			dc = c
	dc._edit.text_submitted.emit("ending " + id)
	var title := tr("ENDING_%s_TITLE" % id.to_upper())
	var shown := false
	for i in 900: # up to ~15 s for the train, the outcome scene and the confrontation
		await _frames(1)
		if world.ui._modal and world.ui._modal_kind == "incident":
			for l in world.ui._modal.find_children("*", "Label", true, false):
				if (l as Label).text == title:
					shown = true
		if shown:
			break
	check(shown, "ending '%s': the finale reaches its ending screen" % id)
	check(Game.story.ending == id and id in Game.endings_seen(), "ending '%s' recorded (seen %d/8)" % [id, Game.endings_seen().size()])
	check(Game.cutscenes > 0, "the ending screen holds ordinary notes (cutscene on)")
	await _wait(0.4)
	await _shot("ending_" + id)
	world.ui.close_modal()
	await _frames(3)
	check(Game.cutscenes == 0 and not world.story.holds_day_end(), "closing the ending: notes come back, the day can end")
	# next morning: free play
	var d := Game.day
	Game.next_day(SLOT)
	check(Game.day == d + 1 and Game.story.ending == id and Game.phase == Game.Phase.PREP, "free play: the next morning comes (day %d)" % Game.day)
	Game.day += Story.GROWTH_DAYS
	world.sync_growth()
	check(world.growth != null and world.growth.step >= 1, "free play: the town grows after ten days")
