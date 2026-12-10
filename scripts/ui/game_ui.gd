class_name GameUI
extends CanvasLayer
## In-game HUD + modal panels (ledger, incident, day summary, pause, settings).

var world: SaloonWorld

var _hud: Control
var _money: Label
var _stars: StarBar
var _day: Label
var _guide: Label
var _phase: Label
var _phase_icon: TextureRect
var _goals: VBoxContainer
var _prompt: Label
var _held: Label
var _notes: VBoxContainer
var _modal: Control
var _modal_kind := ""
var _on_close := Callable()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.theme = UITheme.get_theme()
	add_child(_hud)
	_build_hud()
	Game.money_changed.connect(func(_v: int) -> void: _refresh())
	Game.reputation_changed.connect(func(_v: float) -> void: _refresh())
	Game.phase_changed.connect(func(_p: int) -> void: _refresh())
	Game.notified.connect(_note)
	Game.day_ended.connect(_open_summary)
	world.player.target_changed.connect(func(p: String) -> void:
		_prompt.text = "" if p == "" else "[%s]  %s" % [Settings.key_label("interact"), p])
	world.player.held_changed.connect(func(_i: String) -> void:
		_held.text = "" if world.player.held == "" else tr("HUD_HOLDING") % world.player.held_name())
	_refresh()
	_capture(true)


func _guide_text() -> String:
	if Game.tutorial >= Game.TUTORIAL.size():
		return ""
	var step: String = Game.TUTORIAL[Game.tutorial]
	var text := tr("TUT_" + step.to_upper())
	if step == "map" or step == "progress":
		text = text % Settings.key_label(step)
	return "> " + text


func _process(_delta: float) -> void:
	_guide.text = _guide_text()
	_day.text = "%s  ·  %s  ·  %s" % [tr("HUD_DAY") % Game.day, Game.clock_text(), tr("PROG_LEVEL") % Game.level()]
	for i in _goals.get_child_count() - 1:
		var g: Dictionary = Game.day_goals()[i]
		var l: Label = _goals.get_child(i + 1)
		var done: bool = g.value >= g.target
		l.text = ("[x] " if done else "[  ] ") + g.text + ("" if g.target <= 1 else "  (%d/%d)" % [mini(g.value, g.target), g.target])
		l.modulate = Color("8fa37e") if done else Color.WHITE


# ---------------------------------------------------------------- HUD
func _build_hud() -> void:
	var top := PanelContainer.new()
	top.position = Vector2(20, 20)
	_hud.add_child(top)
	var tv := VBoxContainer.new()
	top.add_child(tv)
	_money = UITheme.label("", 30, UITheme.GOLD)
	_money.add_theme_font_override("font", UITheme.title_font())
	_icon_row(tv, "money", _money, 40)
	_stars = StarBar.new()
	_icon_row(tv, "reputation", _stars, 32)
	_day = UITheme.label("", 18)
	_icon_row(tv, "clock", _day, 28)
	_phase = UITheme.label("", 16)
	_phase.autowrap_mode = TextServer.AUTOWRAP_WORD
	_phase.custom_minimum_size.x = 270
	_phase_icon = _icon_row(tv, "closed", _phase, 28)
	tv.add_child(HSeparator.new())
	_goals = VBoxContainer.new()
	tv.add_child(_goals)
	_goals.add_child(UITheme.label(tr("HUD_GOALS"), 16, UITheme.GOLD))
	for i in 3:
		var gl := UITheme.label("", 15)
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD
		gl.custom_minimum_size.x = 340
		_goals.add_child(gl)
	_guide = UITheme.label("", 15, Color("f2d27a"))
	_guide.autowrap_mode = TextServer.AUTOWRAP_WORD
	_guide.custom_minimum_size.x = 340
	tv.add_child(_guide)

	var cross := ColorRect.new()
	cross.color = Color(1, 1, 1, 0.8)
	cross.size = Vector2(6, 6)
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position -= Vector2(3, 3)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(cross)
	_prompt = UITheme.label("", 22)
	_prompt.set_anchors_preset(Control.PRESET_CENTER)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.position.y += 30
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.add_theme_color_override("font_outline_color", UITheme.CHARCOAL)
	_hud.add_child(_prompt)
	_held = UITheme.label("", 22, UITheme.GOLD)
	_held.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_held.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_held.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_held.position += Vector2(-30, -30)
	_held.add_theme_constant_override("outline_size", 6)
	_held.add_theme_color_override("font_outline_color", UITheme.CHARCOAL)
	_hud.add_child(_held)
	_notes = VBoxContainer.new()
	_notes.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_notes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_notes.position += Vector2(-20, 20)
	_notes.alignment = BoxContainer.ALIGNMENT_END
	_hud.add_child(_notes)


## Adds `control` to `parent` behind a painted HUD icon (assets/ui/icons); returns the icon.
func _icon_row(parent: Control, icon: String, control: Control, px: int) -> TextureRect:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var t := TextureRect.new()
	t.texture = load("res://assets/ui/icons/%s.png" % icon)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	row.add_child(t)
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	return t


func _refresh() -> void:
	_money.text = "$ %d" % Game.money
	_stars.value = Game.reputation
	_phase_icon.texture = load("res://assets/ui/icons/%s.png" % ("open" if Game.phase in [Game.Phase.OPEN, Game.Phase.LAST_CALL] else "closed"))
	match Game.phase:
		Game.Phase.PREP: _phase.text = tr("HUD_CLOSED")
		Game.Phase.OPEN: _phase.text = tr("HUD_OPEN")
		Game.Phase.LAST_CALL: _phase.text = tr("HUD_LAST_CALL")
		_: _phase.text = ""
	_phase.modulate = Color("8fa37e") if Game.phase == Game.Phase.OPEN else Color("e8b38a")


func _note(text: String) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme._box(Color(UITheme.CHARCOAL, 0.85), Color.TRANSPARENT, 6, 10.0))
	var l := UITheme.label(text, 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = 380
	p.add_child(l)
	_notes.add_child(p)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.15)
	if _notes.get_child_count() > 5:
		_notes.get_child(0).queue_free()
	var tw := p.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)


# ---------------------------------------------------------------- modals
func _capture(on: bool) -> void:
	Game.ui_blocking = not on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func _open_modal(kind: String) -> VBoxContainer:
	close_modal()
	_modal_kind = kind
	_modal = Control.new()
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.theme = UITheme.get_theme()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(shade)
	add_child(_modal)
	_capture(false)
	var box := UITheme.centered_panel(_modal, 560)
	UITheme.pop_in(_modal, shade)
	_focus_first.call_deferred(_modal)
	return box


## Gamepad / keyboard navigation: the first enabled button gets the focus.
func _focus_first(node: Node) -> bool:
	if not is_instance_valid(node):
		return false
	if node is Button and not (node as Button).disabled and (node as Button).is_visible_in_tree():
		(node as Button).grab_focus()
		return true
	for c in node.get_children():
		if _focus_first(c):
			return true
	return false


func close_modal() -> void:
	if _modal:
		_modal.queue_free()
		_modal = null
	if _modal_kind == "pause":
		get_tree().paused = false
	if _on_close.is_valid():
		var cb := _on_close
		_on_close = Callable()
		cb.call()
	_modal_kind = ""
	_capture(true)


func is_modal_open() -> bool:
	return _modal != null


func open_map() -> void:
	TownMap.open(self)


func _unhandled_input(event: InputEvent) -> void:
	if Game.build_active and _modal == null:
		if event.is_action_pressed("layout"):
			get_viewport().set_input_as_handled()
			world.build.exit()
		elif not event.is_action_pressed("pause"):
			return # build mode owns the keys (BuildMode); map/inventory/progress wait until it is closed
	if event.is_action_pressed("map") or event.is_action_pressed("inventory") or event.is_action_pressed("progress") or event.is_action_pressed("layout"):
		if _modal == null and Game.phase != Game.Phase.SUMMARY:
			get_viewport().set_input_as_handled()
			if event.is_action_pressed("map"):
				open_map()
			elif event.is_action_pressed("progress"):
				Services.open(self, "progress")
			elif event.is_action_pressed("layout"):
				world.build.enter()
			else:
				Services.open(self, "inventory")
		elif _modal_kind in ["map", "services"]:
			get_viewport().set_input_as_handled()
			close_modal()
		return
	if not event.is_action_pressed("pause"):
		return
	get_viewport().set_input_as_handled()
	if _modal_kind == "summary":
		return
	if _modal:
		close_modal()
	else:
		open_pause()


func open_ledger() -> void:
	var box := _open_modal("ledger")
	box.add_child(UITheme.title(tr("LEDGER_TITLE"), 34))
	box.add_child(UITheme.label(tr("LEDGER_MONEY") % Game.money, 22, UITheme.GOLD))
	box.add_child(UITheme.label(tr("LEDGER_REP") % Game.reputation, 18))
	box.add_child(HSeparator.new())
	box.add_child(UITheme.label(tr("LEDGER_UPGRADES"), 22, UITheme.GOLD))
	for id: String in Game.UPGRADES:
		var u: Dictionary = Game.UPGRADES[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lvl := Game.upgrade_level(id)
		var name_text := tr(u.name) + ("" if u.costs.size() == 1 else "  (%d/%d)" % [lvl, u.costs.size()])
		text.add_child(UITheme.label(name_text, 20))
		text.add_child(UITheme.label(tr(u.desc), 15, Color(UITheme.CREAM, 0.7)))
		row.add_child(text)
		var cost := Game.next_upgrade_cost(id)
		var b := UITheme.button(tr("LEDGER_MAXED") if cost < 0 else tr("LEDGER_BUY") % cost, func() -> void:
			if Game.buy_upgrade(id):
				Game.sfx("coin")
			open_ledger())
		b.custom_minimum_size = Vector2(170, 44)
		b.disabled = cost < 0 or cost > Game.money
		row.add_child(b)
		box.add_child(row)
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr("LEDGER_CLOSE"), close_modal))


## Conversation with a resident: painted V6 portrait when the archetype has one, else a live 3D bust.
func open_dialogue(r: Resident, on_close: Callable) -> void:
	var box := _open_modal("dialogue")
	_on_close = on_close
	var d := r.data
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)
	var pic := TextureRect.new()
	pic.texture = Portrait.texture_for(self, d)
	pic.custom_minimum_size = Vector2(170, 170)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UITheme.title(d.name, 26))
	var job_key: String = "JOB_" + (String(d.job).to_upper() if d.job != "" else "NONE")
	col.add_child(UITheme.label(tr(job_key) if not d.get("visitor", false) else tr("VISITOR_NAME"), 16, Color(UITheme.CREAM, 0.7)))
	var line := UITheme.label("", 20)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size = Vector2(300, 90)
	col.add_child(line)
	var idx := [0]
	var say := func(text: String) -> void: line.text = "\"" + text + "\""
	if d.get("visitor", false):
		say.call(tr("CHAT_%d" % (1 + hash(str(d.seed)) % 14)))
	else:
		if Game.befriend(d.id):
			Game.notify(tr("DLG_FRIEND") % d.name)
		say.call(tr(Dialogue.greeting(d)))
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr("DLG_CHAT"), func() -> void:
		if d.get("visitor", false):
			say.call(tr("CHAT_%d" % (1 + randi() % 14)))
		else:
			var keys := Dialogue.chat_keys(d)
			idx[0] = (idx[0] + 1) % keys.size()
			say.call(tr(keys[idx[0]]))))
	box.add_child(UITheme.button(tr("DLG_ASK"), func() -> void:
		say.call(tr("HINT_" + (String(d.job).to_upper() if d.job != "" else "NONE")))))
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal))


func open_incident(c: Customer) -> void:
	var box := _open_modal("incident")
	box.add_child(UITheme.title(tr(c.data.name), 30))
	var line := UITheme.label(tr("INC_LINE_%d" % (c.rng.randi() % 3 + 1)), 20)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	for opt: String in ["calm", "escort", "sheriff"]:
		var b := UITheme.button(tr("OPT_" + opt.to_upper()), func() -> void:
			var result := c.resolve_incident(opt)
			if c.state == Customer.State.ROWDY:
				line.text = result
			else:
				Game.notify(result)
				close_modal())
		b.custom_minimum_size.x = 500
		b.autowrap_mode = TextServer.AUTOWRAP_WORD
		box.add_child(b)


func _open_summary(r: Dictionary) -> void:
	var box := _open_modal("summary")
	var art := TextureRect.new() # painted backdrop behind the report
	art.texture = load("res://assets/ui/illustrations/town_sunset.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_modal.add_child(art)
	_modal.move_child(art, 0)
	box.add_child(UITheme.title(tr("SUM_TITLE") % r.day, 36))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	box.add_child(grid)
	var rows := [
		["SUM_CUSTOMERS", str(r.customers)], ["SUM_SERVED", str(r.served)],
		["SUM_REVENUE", "$ %d" % r.revenue], ["SUM_TIPS", "$ %d" % r.tips], ["SUM_GOAL_BONUS", "$ %d" % r.bonus],
		["SUM_EXPENSES", "- $ %d" % r.expenses], ["SUM_WAGES", "- $ %d" % r.wages],
		["SUM_PROFIT", "$ %d" % r.profit], ["SUM_SATISFACTION", "%d %%" % roundi(r.satisfaction * 100)],
		["SUM_REPUTATION", "%.1f  >  %.1f" % [r.rep_start, r.reputation]], ["SUM_INCIDENTS", str(r.incidents)],
	]
	for row: Array in rows:
		grid.add_child(UITheme.label(tr(row[0]), 20))
		var v := UITheme.label(row[1], 20, UITheme.GOLD if row[0] == "SUM_PROFIT" else UITheme.CREAM)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(v)
	box.add_child(HSeparator.new())
	for g: Dictionary in r.goals:
		var done: bool = g.value >= g.target
		box.add_child(UITheme.label(("[x] " if done else "[  ] ") + g.text, 18, UITheme.SAGE if done else Color("e8b38a")))
	box.add_child(UITheme.button(tr("SUM_NEXT"), func() -> void:
		_modal_kind = ""
		close_modal()
		Game.next_day()))


func open_pause() -> void:
	var box := _open_modal("pause")
	get_tree().paused = true
	box.add_child(UITheme.title(tr("MENU_PAUSED"), 40))
	box.add_child(UITheme.button(tr("MENU_RESUME"), close_modal))
	box.add_child(UITheme.button(tr("MENU_SAVE"), func() -> void:
		Game.notify(tr("NOTE_SAVED") if Game.save_game() else tr("NOTE_SAVE_FAILED"))))
	box.add_child(UITheme.button(tr("MENU_SETTINGS"), func() -> void:
		var s := SettingsPanel.new()
		_modal.add_child(s)
		box.get_parent().visible = false
		s.closed.connect(func() -> void: box.get_parent().visible = true)))
	box.add_child(UITheme.button(tr("MENU_MAIN_MENU"), func() -> void:
		get_tree().paused = false
		Game.ui_blocking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))
	box.add_child(UITheme.button(tr("MENU_QUIT"), func() -> void: get_tree().quit()))
