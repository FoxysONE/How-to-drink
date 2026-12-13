class_name GameUI
extends CanvasLayer
## In-game HUD + modal panels (ledger, incident, day summary, pause, settings).

var world: SaloonWorld

var _hud: Control
var _money: Label
var _stars: StarBar
var _day: Label
var _level: Label
var _guide: Label
var _guide_card: Control
var _phase: Label
var _phase_chip: PanelContainer
var _goals: VBoxContainer
var _event_label: Label
var _prompt: HBoxContainer
var _prompt_key: Label
var _prompt_text: Label
var _held: Label
var _held_chip: Control
var _notes: VBoxContainer
var _modal: Control
var _modal_kind := ""
var _on_close := Callable()
var _last_goals := []
var _hud_tw: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.session_live = true # a real game is on screen: Game.autosave may write it
	add_to_group("game_ui") # the town counters (Interiors.service) look the UI up by this group
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.theme = UITheme.get_theme()
	add_child(_hud)
	_build_hud()
	Game.money_changed.connect(func(_v: int) -> void: _refresh(true))
	Game.reputation_changed.connect(func(_v: float) -> void: _refresh())
	Game.phase_changed.connect(func(_p: int) -> void: _refresh())
	Game.notified.connect(_note)
	Game.day_ended.connect(_open_summary)
	world.player.target_changed.connect(func(p: String) -> void:
		if p != "" and not _prompt.visible: # the prompt eases in instead of popping
			_prompt.modulate.a = 0.0
			create_tween().tween_property(_prompt, "modulate:a", 1.0, 0.12)
		_prompt.visible = p != ""
		_prompt_key.text = Settings.key_label("interact")
		_prompt_text.text = p)
	Settings.device_changed.connect(func(_pad: bool) -> void: # hints follow the device in use
		_prompt_key.text = Settings.key_label("interact")
		_refresh())
	world.player.held_changed.connect(func(_i: String) -> void:
		_held_chip.visible = world.player.held != ""
		_held.text = "" if world.player.held == "" else tr("HUD_HOLDING") % world.player.held_name())
	_refresh()
	_capture(true)
	_fade_in()


func _exit_tree() -> void:
	Game.session_live = false


## The town appears from the loading card's ink instead of popping in.
func _fade_in() -> void:
	var veil := ColorRect.new()
	veil.color = UITheme.INK
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)
	var tw := veil.create_tween()
	tw.tween_interval(0.1)
	tw.tween_property(veil, "modulate:a", 0.0, 0.45)
	tw.tween_callback(veil.queue_free)


func _guide_text() -> String:
	if Game.tutorial >= Game.TUTORIAL.size() or Game.event == "tornado": # no "walk to the bar" during a forced tornado
		return ""
	var step: String = Game.TUTORIAL[Game.tutorial]
	var text := tr("TUT_" + step.to_upper())
	if step == "map" or step == "progress":
		text = text % Settings.key_label(step)
	return text


func _process(_delta: float) -> void:
	var tor: Tornado = world.story.tornado if world and world.story else null
	var storm := tor != null and tor.step == Tornado.Step.PASSAGE # minimal HUD while the funnel crosses the street
	var g_text := _guide_text()
	_guide_card.visible = g_text != "" and not Game.build_active and not storm
	_goals.get_parent().visible = not Game.build_active and not storm
	_guide.text = g_text
	_day.text = "%s %s  -  %s" % [tr("WEEKDAY_%d" % Story.weekday(Game.day)), tr("HUD_DAY") % Game.day, Game.clock_text()]
	_level.text = tr("PROG_LEVEL") % Game.level()
	var goals := Game.day_goals()
	for i in 4:
		_goals.get_child(i + 1).visible = i < goals.size()
	_event_label.visible = Game.event != ""
	if Game.event != "":
		_event_label.text = tr("EVTS_" + Game.event.to_upper())
		if tor and tor.hud_text() != "": # countdown + prep checklist
			_event_label.text = tor.hud_text()
		var rob: TrainRobbery = world.story.train_rob if world and world.story else null
		if rob and rob.hud_text() != "": # fakes unmasked + departure countdown
			_event_label.text = rob.hud_text()
		if Game.event == "sabotage": # which sabotage, or foiled
			_event_label.text = tr("EVTS_SABOTAGE_" + Game.sabotage_kind().to_upper()) if Game.sabotage_active() else tr("EVTS_SABOTAGE_DONE")
		elif Game.event == "election": # the live tally
			_event_label.text = tr("ELECTION_HUD") % Game.votes
	for i in mini(goals.size(), 4):
		var g: Dictionary = goals[i]
		var row: HBoxContainer = _goals.get_child(i + 1)
		var done: bool = g.value >= g.target
		var box: Panel = row.get_child(0)
		(box.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = UITheme.SAGE if done else Color.TRANSPARENT
		(box.get_theme_stylebox("panel") as StyleBoxFlat).border_color = UITheme.SAGE if done else UITheme.MUTED
		var txt: Label = row.get_child(1)
		txt.text = g.text
		txt.modulate = Color(1, 1, 1, 0.55) if done else Color.WHITE
		var cnt: Label = row.get_child(2)
		cnt.text = "" if g.target <= 1 else "%d/%d" % [mini(g.value, g.target), g.target]
		if _last_goals.size() > i and not _last_goals[i] and done:
			_pulse(row) # a goal was just completed
	_last_goals = goals.map(func(g: Dictionary) -> bool: return g.value >= g.target)


# ---------------------------------------------------------------- HUD
## Layout: status card top-left, goals under it, guide bottom-left, prompt under the crosshair,
## held item bottom-centre, toasts top-right on their own layer (above modals).
func _build_hud() -> void:
	var left := VBoxContainer.new()
	left.position = Vector2(UITheme.SP_XL, UITheme.SP_XL)
	left.add_theme_constant_override("separation", UITheme.SP_M)
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(left)
	var status := PanelContainer.new()
	status.theme_type_variation = &"HudPanel"
	left.add_child(status)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", UITheme.SP_XS)
	status.add_child(sv)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UITheme.SP_M)
	sv.add_child(top)
	top.add_child(UITheme.icon("res://assets/ui/icons/money.png", 30))
	_money = UITheme.heading("", UITheme.FS_H2, UITheme.GOLD)
	_money.custom_minimum_size.x = 110
	top.add_child(_money)
	_stars = StarBar.new()
	_stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_stars)
	var info := HBoxContainer.new()
	info.add_theme_constant_override("separation", UITheme.SP_S)
	sv.add_child(info)
	_day = UITheme.label("", UITheme.FS_SMALL, UITheme.MUTED)
	_day.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info.add_child(_day)
	var lvl_chip := UITheme.chip("", UITheme.GOLD)
	_level = lvl_chip.get_child(0)
	info.add_child(lvl_chip)
	_phase_chip = UITheme.chip("", UITheme.SAGE)
	_phase = _phase_chip.get_child(0)
	info.add_child(_phase_chip)

	var goals_card := PanelContainer.new()
	goals_card.theme_type_variation = &"HudPanel"
	goals_card.custom_minimum_size.x = 330
	left.add_child(goals_card)
	_goals = VBoxContainer.new()
	_goals.add_theme_constant_override("separation", 6)
	goals_card.add_child(_goals)
	_goals.add_child(UITheme.overline(tr("HUD_GOALS"), UITheme.GOLD))
	for i in 4: # 3 daily goals + an event's exceptional order
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UITheme.SP_S)
		var box := Panel.new()
		box.custom_minimum_size = Vector2(14, 14)
		box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		box.add_theme_stylebox_override("panel", UITheme._box(Color.TRANSPARENT, UITheme.MUTED, 3, 0.0, 2))
		row.add_child(box)
		var gl := UITheme.label("", UITheme.FS_SMALL)
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD
		gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gl.custom_minimum_size.x = 230
		row.add_child(gl)
		var cnt := UITheme.label("", UITheme.FS_SMALL, UITheme.MUTED)
		cnt.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(cnt)
		_goals.add_child(row)
	_event_label = UITheme.label("", UITheme.FS_SMALL, UITheme.AMBER)
	_event_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_event_label.custom_minimum_size.x = 250
	_goals.add_child(_event_label)

	_guide_card = PanelContainer.new()
	_guide_card.theme_type_variation = &"Toast"
	_guide_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_guide_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_guide_card.position = Vector2(UITheme.SP_XL, -UITheme.SP_XL)
	_guide_card.custom_minimum_size.x = 420
	_hud.add_child(_guide_card)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 2)
	_guide_card.add_child(gv)
	gv.add_child(UITheme.overline(tr("HUD_GUIDE"), UITheme.GOLD))
	_guide = UITheme.label("", UITheme.FS_BODY)
	_guide.autowrap_mode = TextServer.AUTOWRAP_WORD
	gv.add_child(_guide)

	var cross := Panel.new() # small round dot with a dark rim, readable on any background
	cross.add_theme_stylebox_override("panel", UITheme._box(Color(1, 1, 1, 0.9), Color(0, 0, 0, 0.5), 4, 0.0, 1))
	cross.size = Vector2(6, 6)
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.position -= Vector2(3, 3)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(cross)
	_prompt = HBoxContainer.new()
	_prompt.add_theme_constant_override("separation", UITheme.SP_S)
	_prompt.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_prompt.anchor_top = 0.5
	_prompt.anchor_bottom = 0.5
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.offset_top = 34
	_prompt.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt.visible = false
	_hud.add_child(_prompt)
	var cap := UITheme.keycap("E")
	_prompt_key = cap.get_child(0)
	_prompt.add_child(cap)
	_prompt_text = UITheme.label("", UITheme.FS_LEAD)
	_prompt_text.add_theme_font_override("font", UITheme.body_font(600))
	_prompt_text.add_theme_constant_override("outline_size", 8)
	_prompt_text.add_theme_color_override("font_outline_color", Color(UITheme.INK, 0.85))
	_prompt.add_child(_prompt_text)

	_held_chip = PanelContainer.new()
	_held_chip.theme_type_variation = &"HudPanel"
	_held_chip.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_held_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_held_chip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_held_chip.offset_top = -UITheme.SP_XL
	_held_chip.offset_bottom = -UITheme.SP_XL
	_held_chip.visible = false
	_hud.add_child(_held_chip)
	_held = UITheme.label("", UITheme.FS_BODY, UITheme.GOLD)
	_held.add_theme_font_override("font", UITheme.body_font(600))
	_held_chip.add_child(_held)

	var toasts := CanvasLayer.new() # above modals so feedback is never hidden behind a panel
	toasts.layer = layer + 2
	add_child(toasts)
	var troot := Control.new()
	troot.set_anchors_preset(Control.PRESET_FULL_RECT)
	troot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	troot.theme = UITheme.get_theme()
	toasts.add_child(troot)
	_notes = VBoxContainer.new()
	_notes.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_notes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_notes.position += Vector2(-UITheme.SP_XL, UITheme.SP_XL)
	_notes.add_theme_constant_override("separation", UITheme.SP_S)
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	troot.add_child(_notes)
	_toast_root = troot
	Game.leveled_up.connect(_level_banner)


var _toast_root: Control


## Level-up banner: centred card that scales in, says what the level unlocked, and leaves after ~2.6 s.
func _level_banner(lvl: int) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Toast"
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(v)
	var title := UITheme.heading(tr("HUD_LEVEL_UP") % lvl, UITheme.FS_H1, UITheme.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)
	var n := 0
	for id: String in Furniture.ITEMS:
		if Furniture.unlock_level(id) == lvl:
			n += 1
	if n > 0:
		var sub := UITheme.label(tr("HUD_LEVEL_UNLOCKS") % n, UITheme.FS_LEAD)
		sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(sub)
	_toast_root.add_child(card)
	card.set_anchors_preset(Control.PRESET_CENTER_TOP)
	card.position.y = get_viewport().get_visible_rect().size.y * 0.22
	await get_tree().process_frame
	card.position.x = (_toast_root.size.x - card.size.x) / 2.0
	card.pivot_offset = card.size / 2.0
	card.scale = Vector2(0.85, 0.85)
	card.modulate.a = 0.0
	var tw := card.create_tween()
	tw.tween_property(card, "scale", Vector2.ONE, UITheme.T_SLOW).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(card, "modulate:a", 1.0, UITheme.T_SLOW)
	tw.tween_interval(2.2)
	tw.tween_property(card, "modulate:a", 0.0, UITheme.T_SLOW)
	tw.tween_callback(card.queue_free)


func _pulse(c: Control) -> void:
	c.pivot_offset = c.size / 2.0
	var tw := c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(c, "scale", Vector2.ONE * 1.06, UITheme.T_FAST)
	tw.tween_property(c, "scale", Vector2.ONE, UITheme.T_BASE)


func _refresh(money_moved := false) -> void:
	if money_moved and _money.text != "":
		_pulse(_money)
	_money.text = "$ %d" % Game.money
	_stars.value = Game.reputation
	match Game.phase:
		Game.Phase.PREP: _phase.text = tr("HUD_CLOSED")
		Game.Phase.OPEN: _phase.text = tr("HUD_OPEN")
		Game.Phase.LAST_CALL: _phase.text = tr("HUD_LAST_CALL")
		_: _phase.text = ""
	_phase_chip.visible = _phase.text != ""
	var col := UITheme.SAGE if Game.phase == Game.Phase.OPEN else UITheme.AMBER
	_phase.add_theme_color_override("font_color", col)
	(_phase_chip.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(col, 0.16)


## Drops every toast on screen (stale reminders, e.g. the tornado prep once the funnel arrives).
func clear_notes() -> void:
	for c: Node in _notes.get_children():
		_notes.remove_child(c)
		c.queue_free()


## Toast: slides in from the right, stays 3.5 s, max 4 on screen.
func _note(text: String) -> void:
	var p := PanelContainer.new()
	p.theme_type_variation = &"Toast"
	var l := UITheme.label(text, UITheme.FS_BODY)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.custom_minimum_size.x = 320
	p.add_child(l)
	_notes.add_child(p)
	while _notes.get_child_count() > 4:
		var old := _notes.get_child(0)
		_notes.remove_child(old)
		old.queue_free()
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, UITheme.T_FAST)
	tw.tween_interval(3.5)
	tw.tween_property(p, "modulate:a", 0.0, UITheme.T_SLOW)
	tw.tween_callback(p.queue_free)


# ---------------------------------------------------------------- modals
func _capture(on: bool) -> void:
	Game.ui_blocking = not on
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
	if _hud: # the HUD steps back while a panel is open (toasts stay, on their own layer)
		if _hud_tw:
			_hud_tw.kill()
		_hud_tw = _hud.create_tween()
		_hud_tw.tween_property(_hud, "modulate:a", 1.0 if on else 0.0, UITheme.T_FAST)


func _open_modal(kind: String, animate := true) -> VBoxContainer:
	if _modal and not animate:
		_modal.queue_free() # same screen refreshed in place: no close/open flicker
		_modal = null
	close_modal()
	_modal_kind = kind
	_modal = Control.new()
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.theme = UITheme.get_theme()
	var shade := ColorRect.new()
	shade.color = Color(UITheme.INK, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(shade)
	add_child(_modal)
	_capture(false)
	var box := UITheme.centered_panel(_modal, 560)
	if animate:
		UITheme.pop_in(_modal, shade)
	_focus_first.call_deferred(_modal)
	return box


## Gamepad / keyboard navigation: the first enabled button gets the focus.
## Tabs and ghost buttons are skipped on the first pass so the focus lands on content, not chrome.
func _focus_first(node: Node, strict := true) -> bool:
	if not is_instance_valid(node):
		return false
	if node is Button and not (node as Button).disabled and (node as Button).is_visible_in_tree() \
			and (not strict or (node as Button).theme_type_variation not in [&"TabButton", &"GhostButton"]):
		(node as Button).grab_focus()
		return true
	for c in node.get_children():
		if _focus_first(c, strict):
			return true
	if strict and node == _modal: # nothing but chrome: fall back to any button
		return _focus_first(node, false)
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
			return
		elif not event.is_action_pressed("pause"):
			return # build mode owns the keys (BuildMode); map/inventory/progress wait until it is closed
	if event.is_action_pressed("map") or event.is_action_pressed("inventory") or event.is_action_pressed("progress") or event.is_action_pressed("layout") or event.is_action_pressed("journal"):
		if _modal == null and Game.phase != Game.Phase.SUMMARY:
			get_viewport().set_input_as_handled()
			if event.is_action_pressed("map"):
				open_map()
			elif event.is_action_pressed("progress"):
				Services.open(self, "progress")
			elif event.is_action_pressed("layout"):
				world.build.enter()
			elif event.is_action_pressed("journal"):
				Journal.open(self)
			else:
				Services.open(self, "inventory")
		elif _modal_kind in ["map", "services", "journal"]:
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
	var head := UITheme.header(box, tr("LEDGER_TITLE"), tr("LEDGER_REP") % Game.reputation)
	head.add_child(UITheme.chip(tr("LEDGER_MONEY") % Game.money, UITheme.GOLD))
	box.add_child(UITheme.overline(tr("LEDGER_UPGRADES"), UITheme.GOLD))
	for id: String in Game.UPGRADES:
		var u: Dictionary = Game.UPGRADES[id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lvl := Game.upgrade_level(id)
		var name_text := tr(u.name) + ("" if u.costs.size() == 1 else "  (%d/%d)" % [lvl, u.costs.size()])
		text.add_child(UITheme.heading(name_text, UITheme.FS_BODY))
		text.add_child(UITheme.muted(tr(u.desc)))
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
	box.add_child(UITheme.overline(tr("LEDGER_STAFF"), UITheme.GOLD))
	for role: String in Game.STAFF:
		var st: Dictionary = Game.STAFF[role]
		if st.get("story", false) and not Game.staff.has(role):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var text := VBoxContainer.new()
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_child(UITheme.heading(tr(st.name) + "  -  " + tr("STAFF_WAGE") % int(st.wage), UITheme.FS_BODY))
		text.add_child(UITheme.muted(tr(st.desc) if not st.get("story", false) else tr("STAFF_DISHWASHER_DESC") % int(Game.story.quack_days)))
		row.add_child(text)
		var hired := Game.staff.has(role)
		var locked := Game.level() < int(st.level)
		var label := tr("STAFF_DISMISS") if hired else (tr("FUR_LOCKED") % int(st.level) if locked else tr("STAFF_HIRE") % int(st.wage))
		var b := UITheme.button(label, func() -> void:
			if Game.staff.has(role):
				Game.dismiss(role)
			elif Game.hire(role):
				Game.sfx("coin")
			open_ledger(), "secondary" if hired else "primary")
		b.custom_minimum_size = Vector2(170, 44)
		b.disabled = not hired and (locked or Game.money < int(st.wage))
		row.add_child(b)
		box.add_child(row)
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr("LEDGER_CLOSE"), close_modal, "ghost"))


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
	pic.custom_minimum_size = Vector2(180, 180)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_theme_constant_override("separation", UITheme.SP_S)
	var nm := UITheme.heading(d.name, UITheme.FS_H2, UITheme.GOLD)
	col.add_child(nm)
	var job_key: String = "JOB_" + (String(d.job).to_upper() if d.job != "" else "NONE")
	var who := UITheme.chip(tr(job_key) if not d.get("visitor", false) else tr("VISITOR_NAME"), UITheme.SKY)
	who.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(who)
	var line := UITheme.label("", UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size = Vector2(300, 90)
	col.add_child(line)
	var idx := [0]
	var say := func(text: String) -> void:
		line.text = "\"" + text + "\""
		line.visible_ratio = 0.0 # typewriter reveal, short enough not to slow reading
		line.create_tween().tween_property(line, "visible_ratio", 1.0, clampf(text.length() * 0.012, 0.15, 0.6))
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
	if Game.event == "love_letter" and not d.get("visitor", false) and not Game.story_flag("letter_%d" % Game.day):
		var letter_btn := UITheme.button(tr("DLG_LETTER"), func() -> void: pass)
		letter_btn.pressed.connect(func() -> void:
			var ok := Game.deliver_letter(d.id)
			say.call(tr("LETTER_YES") if ok else tr("LETTER_NO"))
			if ok:
				letter_btn.queue_free())
		box.add_child(letter_btn)
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))


func open_incident(c: Customer) -> void:
	var box := _open_modal("incident")
	box.add_child(UITheme.overline(tr("INC_TITLE"), UITheme.BRICK))
	box.add_child(UITheme.title(tr(c.data.name), UITheme.FS_H2))
	var line := UITheme.label(tr("INC_LINE_%d" % (c.rng.randi() % 3 + 1)), UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	for opt: String in ["calm", "escort", "sheriff", "duel"]:
		var b := UITheme.button(tr("OPT_" + opt.to_upper()), func() -> void:
			if opt == "duel": # settled outside, in the street (Duel reports the result)
				close_modal()
				Duel.start(world, c)
				return
			var result := c.resolve_incident(opt)
			if c.state == Customer.State.ROWDY:
				line.text = result
			else:
				Game.notify(result)
				close_modal())
		b.custom_minimum_size.x = 500
		b.autowrap_mode = TextServer.AUTOWRAP_WORD
		box.add_child(b)


## Mad Dog Mortimer during a Monday raid (Raid): face him in a duel or send for the sheriff.
func open_raid(boss: Node3D) -> void:
	var raid: Raid = boss.get("raid")
	var box := _open_modal("incident")
	box.add_child(UITheme.overline(tr("RAID_TITLE"), UITheme.BRICK))
	box.add_child(UITheme.title(tr("RAID_BOSS"), UITheme.FS_H2))
	var line := UITheme.label(tr("RAID_BOSS_LINE"), UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr("OPT_DUEL"), func() -> void:
		close_modal()
		Duel.start(world, boss)))
	var sheriff := UITheme.button(tr("OPT_RAID_SHERIFF"), func() -> void:
		raid.call_sheriff()
		close_modal())
	sheriff.disabled = raid.sheriff_in >= 0.0
	box.add_child(sheriff)
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))


## A passenger on the platform (TrainRobbery): "Good day, madam" (her answer may give a fake away), then accuse.
func open_passenger(p: TrainRobbery.Passenger) -> void:
	var box := _open_modal("incident")
	box.add_child(UITheme.overline(tr("TRAIN_ROB_TITLE"), UITheme.GOLD))
	box.add_child(UITheme.title(p.display_name(), UITheme.FS_H2))
	var look := UITheme.label(tr(Story.passenger_caption(p.data)), UITheme.FS_BODY, UITheme.MUTED)
	look.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(look)
	var line := UITheme.label("", UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size = Vector2(520, 70)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	var answer := func() -> void:
		p.talked = true
		line.text = "\"" + tr(Story.passenger_answer(p.data)) + "\""
	if p.talked:
		answer.call()
	if p.out == "outraged":
		line.text = "\"" + tr("LADY_OUTRAGED") + "\""
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr("OPT_GOOD_DAY"), answer))
	var acc := UITheme.button(tr("OPT_NO_LADY"), func() -> void:
		p.rob.accuse(p)
		close_modal())
	acc.disabled = p.out != ""
	box.add_child(acc)
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))


## The Gentleman's notebook, read while he sleeps on the bar (BankRobbery): the time and the plan.
func open_notebook() -> void:
	var box := _open_modal("incident")
	box.add_child(UITheme.overline(tr("GENT_NAME"), UITheme.GOLD))
	box.add_child(UITheme.title(tr("GENT_BOOK"), UITheme.FS_H2))
	for i in 4:
		var l := UITheme.label(tr("BANK_PLAN_%d" % (i + 1)), UITheme.FS_LEAD if i == 0 else UITheme.FS_BODY, UITheme.BRICK if i == 0 else UITheme.CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size.x = 520
		box.add_child(l)
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))


## Dr Quackenbush's offer behind the stable (StoryDirector.inspect_crate): the letter, then three answers.
func open_tonic(d: StoryDirector) -> void:
	var box := _open_modal("incident")
	box.add_child(UITheme.overline(tr("TONIC_TITLE"), UITheme.SAGE))
	box.add_child(UITheme.title(tr("QUACK_NAME"), UITheme.FS_H2))
	for key: String in ["TONIC_LETTER", "TONIC_OFFER"]:
		var line := UITheme.label(tr(key), UITheme.FS_BODY if key == "TONIC_LETTER" else UITheme.FS_LEAD, UITheme.MUTED if key == "TONIC_LETTER" else UITheme.CREAM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD
		line.custom_minimum_size.x = 520
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(line)
	box.add_child(HSeparator.new())
	var has_sarsa := world.player.held == "sarsaparilla"
	for path: String in Story.TONIC_PATHS:
		var text := tr("OPT_TONIC_" + path.to_upper())
		if path == "accept":
			text = text % Story.TONIC_CASH
		elif path == "sabotage" and not has_sarsa:
			text = tr("OPT_TONIC_SABOTAGE_NEED")
		var b := UITheme.button(text, func() -> void:
			if d.tonic_choice(path):
				close_modal())
		b.custom_minimum_size.x = 520
		b.autowrap_mode = TextServer.AUTOWRAP_WORD
		b.disabled = path == "sabotage" and not has_sarsa
		box.add_child(b)
	box.add_child(UITheme.button(tr("OPT_TONIC_LATER"), close_modal, "ghost"))


## Chief Aiyana's negotiation (Delegation, GDD 4.7): the opening choice (talk, or listen to Vandermolen), then one screen
## per Story.NEGOTIATION exchange (her reply to the last answer on top), then the result. Closing halfway starts over.
func open_negotiation(d: Delegation, answers: Array = [], started := false) -> void:
	var box := _open_modal("incident", not started)
	box.add_child(UITheme.overline(tr("NATION_TITLE"), UITheme.SAGE))
	box.add_child(UITheme.title(tr("AIYANA_NAME"), UITheme.FS_H2))
	var step := answers.size()
	var n := Story.NEGOTIATION.size()
	var lines := []
	if step > 0:
		lines.append([tr(Story.NEGOTIATION[step - 1][1][answers.back()][0] + "_R"), UITheme.MUTED])
	if not started:
		lines.append([tr("DELEG_RETRY_OPEN" if d.market else "DELEG_OPEN"), UITheme.CREAM])
	elif step < n:
		lines.append([tr(Story.NEGOTIATION[step][0]), UITheme.CREAM])
	for l: Array in lines:
		var lab := UITheme.label(l[0], UITheme.FS_LEAD, l[1])
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD
		lab.custom_minimum_size.x = 520
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lab)
	box.add_child(HSeparator.new())
	if not started:
		box.add_child(_wide(UITheme.button(tr("OPT_NEGOTIATE"), func() -> void: open_negotiation(d, [], true), "primary")))
		box.add_child(_wide(UITheme.button(tr("OPT_LISTEN_VANDER"), func() -> void:
			d.finish(0, true)
			_nation_result(false), "danger")))
		box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))
		return
	if step < n:
		box.add_child(UITheme.chip(tr("NEGO_STEP") % [step + 1, n], UITheme.SAGE))
		var opts: Array = Story.NEGOTIATION[step][1]
		for j in opts.size():
			box.add_child(_wide(UITheme.button(tr(opts[j][0]), func() -> void:
				d.on_answer(step, j)
				open_negotiation(d, answers + [j], true))))
		return
	var score := Story.negotiation_score(answers)
	_nation_result(d.finish(score, false), score)


## The end of the negotiation: alliance (and the deed) or the town's mistake, said plainly.
func _nation_result(ok: bool, score := -1) -> void:
	var box := _open_modal("incident", false)
	box.add_child(UITheme.overline(tr("NATION_TITLE"), UITheme.SAGE if ok else UITheme.BRICK))
	box.add_child(UITheme.title(tr("NATION_ALLIED_TITLE" if ok else "NATION_CHASED_TITLE"), UITheme.FS_H2))
	if score >= 0:
		box.add_child(UITheme.chip(tr("NEGO_SCORE") % [score, Story.NEGOTIATION.size(), Story.NEGO_PASS], UITheme.SAGE if ok else UITheme.BRICK))
	for key: String in (["AIYANA_DEED", "NATION_ALLIED_TEXT"] if ok else ["NATION_CHASED_TEXT"]):
		var lab := UITheme.label(tr(key), UITheme.FS_LEAD if key == "AIYANA_DEED" else UITheme.FS_BODY, UITheme.CREAM if ok else UITheme.BRICK)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD
		lab.custom_minimum_size.x = 520
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lab)
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))


static func _wide(b: Button) -> Button:
	b.custom_minimum_size.x = 520
	b.autowrap_mode = TextServer.AUTOWRAP_WORD
	return b


## Vandermolen at the bar: "water, without water", then his offer. Selling asks for a confirmation (the "Sold!" ending).
func open_vandermolen(v: Vandermolen, confirm := false) -> void:
	if Story.vander_met(Game.story):
		return
	var box := _open_modal("incident", not confirm)
	box.add_child(UITheme.overline(tr("VANDER_TITLE"), UITheme.GOLD))
	box.add_child(UITheme.title(tr("VANDER_NAME"), UITheme.FS_H2))
	var line := UITheme.label(tr("VANDER_SELL_WARN" if confirm else "VANDER_OFFER_LINE") % Story.VANDER_OFFER, UITheme.FS_LEAD, UITheme.BRICK if confirm else UITheme.CREAM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size.x = 520
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	var refuse := func() -> void:
		Game.vandermolen_choice(false)
		close_modal()
	box.add_child(_wide(UITheme.button(tr("OPT_VANDER_REFUSE"), refuse, "primary")))
	if confirm:
		box.add_child(_wide(UITheme.button(tr("OPT_VANDER_SELL_SURE") % Story.VANDER_OFFER, func() -> void:
			Game.vandermolen_choice(true)
			close_modal(), "danger")))
	else:
		box.add_child(_wide(UITheme.button(tr("OPT_VANDER_SELL") % Story.VANDER_OFFER, func() -> void: open_vandermolen(v, true))))
		box.add_child(UITheme.button(tr("OPT_VANDER_LATER"), close_modal, "ghost"))


## The confrontation with Vandermolen in front of the Governor: one button per open ending (the first is the
## default); a single option goes straight on.
func open_confrontation(options: Array, pick: Callable) -> void:
	if options.size() <= 1:
		pick.call(String(options[0]) if options else "")
		return
	var box := _open_modal("incident")
	box.add_child(UITheme.overline(tr("ENDING_OVERLINE"), UITheme.GOLD))
	box.add_child(UITheme.title(tr("CONFRONT_TITLE"), UITheme.FS_H2))
	var line := UITheme.label(tr("CONFRONT_LINE"), UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size.x = 520
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	for id: String in options:
		box.add_child(_wide(UITheme.button(tr("ENDING_%s_CHOICE" % id.to_upper()), func() -> void:
			_on_close = Callable()
			close_modal()
			pick.call(id), "primary" if id == options[0] else "secondary")))


## The end of the Fair: the ending earned (Story.ENDINGS), what led there, then free play.
func open_ending(id: String, on_close := Callable()) -> void:
	var box := _open_modal("incident")
	Game.begin_cutscene() # the ending screen is a moment of its own: notes wait until it is closed
	_on_close = func() -> void:
		Game.end_cutscene()
		if on_close.is_valid():
			on_close.call()
	box.add_child(UITheme.overline(tr("ENDING_OVERLINE"), UITheme.GOLD))
	var pic := "res://assets/ui/endings/%s.jpg" % id
	if ResourceLoader.exists(pic): # composed in town with the game's own models (CAPTURE_ONLY=endings)
		var tr_ := TextureRect.new()
		tr_.texture = load(pic)
		tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr_.custom_minimum_size = Vector2(520, 230)
		box.add_child(tr_)
	box.add_child(UITheme.title(tr("ENDING_%s_TITLE" % id.to_upper()), UITheme.FS_H2))
	var line := UITheme.label(tr("ENDING_%s_TEXT" % id.to_upper()), UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size.x = 520
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	var s := Game.story
	box.add_child(UITheme.muted(tr("ENDING_TALLY") % [s.signatures.size(), Story.SIGNATURES_MAX, s.evidence.size(),
		Story.EVIDENCE_MAX, Game.reputation, Game.level()]))
	box.add_child(UITheme.muted(tr("ENDING_RECAP") % [Game.day, Game.stat_value("served"), Game.stat_value("earned"), Game.money]))
	box.add_child(UITheme.muted(tr("ENDING_DISCOVERED") % [maxi(1, Game.endings_seen().size()), Story.ENDINGS.size()]))
	box.add_child(_wide(UITheme.button(tr("ENDING_CONTINUE"), close_modal, "primary")))


## The fake inspector (sabotage): pay his fine, or ask for his card.
func open_fake_inspector(s: Sabotage, card := false) -> void:
	var box := _open_modal("incident", not card)
	box.add_child(UITheme.overline(tr("SABOTAGE_TITLE"), UITheme.BRICK))
	box.add_child(UITheme.title(tr("FAKE_INSPECTOR_NAME"), UITheme.FS_H2))
	var line := UITheme.label(tr("FAKE_CARD" if card else "FAKE_INSPECTOR_LINE") % Story.FAKE_FINE, UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size.x = 520
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	if card:
		box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))
		return
	box.add_child(_wide(UITheme.button(tr("OPT_ASK_CARD"), func() -> void:
		s.ask_card()
		open_fake_inspector(s, true), "primary")))
	box.add_child(_wide(UITheme.button(tr("OPT_PAY_FINE") % Story.FAKE_FINE, func() -> void:
		s.pay_fine()
		close_modal())))
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))


## The brass band (sabotage): pay Rosalie for a piano duel, played as the memory game.
func open_piano_duel() -> void:
	var box := _open_modal("incident")
	box.add_child(UITheme.overline(tr("SABOTAGE_TITLE"), UITheme.BRICK))
	box.add_child(UITheme.title(tr("PIANO_DUEL_TITLE"), UITheme.FS_H2))
	var line := UITheme.label(tr("PIANO_DUEL_LINE"), UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size.x = 520
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	var b := _wide(UITheme.button(tr("OPT_PIANO_DUEL") % Story.PIANO_DUEL, func() -> void:
		if Game.hire_piano_duel() or Game.story_flag("piano_duel_%d" % Game.day):
			Minigames.open(self, "memory"), "primary"))
	b.disabled = Game.money < Story.PIANO_DUEL and not Game.story_flag("piano_duel_%d" % Game.day)
	box.add_child(b)
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))


## The price war (sabotage): a special evening, a featured drink then the music.
func open_special_evening(drink := "") -> void:
	var box := _open_modal("incident", drink == "")
	box.add_child(UITheme.overline(tr("SABOTAGE_TITLE"), UITheme.BRICK))
	box.add_child(UITheme.title(tr("SPECIAL_TITLE"), UITheme.FS_H2))
	var line := UITheme.label(tr("SPECIAL_PICK_MUSIC" if drink != "" else "SPECIAL_PICK_DRINK") % Story.SPECIAL_EVENING, UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size.x = 520
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(line)
	box.add_child(HSeparator.new())
	if drink == "":
		for id: String in Catalog.orderable("").slice(0, 4):
			box.add_child(_wide(UITheme.button(tr(Game.DRINKS[id].name), func() -> void: open_special_evening(id))))
	else:
		for m: String in ["SPECIAL_MUSIC_PIANO", "SPECIAL_MUSIC_FIDDLE"]:
			var b := _wide(UITheme.button(tr(m), func() -> void:
				if Game.special_evening(drink):
					Game.sfx("success")
					close_modal()))
			b.disabled = Game.money < Story.SPECIAL_EVENING
			box.add_child(b)
	box.add_child(UITheme.button(tr("DLG_BYE"), close_modal, "ghost"))


func _open_summary(r: Dictionary) -> void:
	var box := _open_modal("summary")
	var art := TextureRect.new() # painted backdrop behind the report
	art.texture = load("res://assets/ui/illustrations/town_sunset.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_modal.add_child(art)
	_modal.move_child(art, 0)
	box.add_child(UITheme.title(tr("SUM_TITLE") % r.day, UITheme.FS_H1))
	var profit_big := UITheme.heading("$ %d" % r.profit, UITheme.FS_DISPLAY, UITheme.GOLD if r.profit >= 0 else UITheme.BRICK)
	profit_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(profit_big)
	var pl := UITheme.overline(tr("SUM_PROFIT"))
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(pl)
	box.add_child(HSeparator.new())
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	var rows := [
		["SUM_CUSTOMERS", str(r.customers)], ["SUM_SERVED", str(r.served)],
		["SUM_REVENUE", "$ %d" % r.revenue], ["SUM_TIPS", "$ %d" % r.tips], ["SUM_GOAL_BONUS", "$ %d" % r.bonus],
		["SUM_EXPENSES", "- $ %d" % r.expenses], ["SUM_WAGES", "- $ %d" % r.wages],
	]
	if int(r.get("rooms", 0)) > 0:
		rows.append(["SUM_RENT", "$ %d  (%d)" % [r.rent, r.rooms]])
	rows += [
		["SUM_PROFIT", "$ %d" % r.profit], ["SUM_SATISFACTION", "%d %%" % roundi(r.satisfaction * 100)],
		["SUM_REPUTATION", "%.1f  >  %.1f" % [r.rep_start, r.reputation]], ["SUM_INCIDENTS", str(r.incidents)],
	]
	for row: Array in rows:
		grid.add_child(UITheme.label(tr(row[0]), UITheme.FS_BODY, UITheme.MUTED))
		var neg: bool = String(row[1]).begins_with("-")
		var v := UITheme.label(row[1], UITheme.FS_BODY, UITheme.GOLD if row[0] == "SUM_PROFIT" else (UITheme.AMBER if neg else UITheme.CREAM))
		v.add_theme_font_override("font", UITheme.body_font(600))
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(v)
	for line: String in r.get("insights", []): # why the day went the way it did
		var why := UITheme.label("- " + line, UITheme.FS_BODY, UITheme.CREAM)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD
		box.add_child(why)
	box.add_child(HSeparator.new())
	for g: Dictionary in r.goals:
		var done: bool = g.value >= g.target
		var gr := HBoxContainer.new()
		gr.add_theme_constant_override("separation", UITheme.SP_S)
		gr.add_child(UITheme.chip("OK" if done else "--", UITheme.SAGE if done else UITheme.AMBER))
		gr.add_child(UITheme.label(g.text, UITheme.FS_BODY, UITheme.CREAM if done else UITheme.MUTED))
		box.add_child(gr)
	box.add_child(UITheme.button(tr("SUM_NEXT"), func() -> void:
		_modal_kind = ""
		close_modal()
		Game.next_day(), "primary"))


func open_pause() -> void:
	var box := _open_modal("pause")
	get_tree().paused = true
	box.add_child(UITheme.title(tr("MENU_PAUSED"), UITheme.FS_H1))
	box.add_child(UITheme.label(tr("HUD_DAY") % Game.day + "  -  " + Game.clock_text() + "  -  $ %d" % Game.money, UITheme.FS_SMALL, UITheme.MUTED))
	box.get_child(-1).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr("MENU_RESUME"), close_modal, "primary"))
	box.add_child(UITheme.button(tr("MENU_SAVE"), func() -> void:
		Game.notify(tr("NOTE_SAVED") if Game.save_game() else tr("NOTE_SAVE_FAILED"))))
	box.add_child(UITheme.button(tr("SALOON_NAME_RENAME"), func() -> void:
		var np := SaloonNamePanel.make("SALOON_NAME_SAVE")
		_modal.add_child(np)
		box.get_parent().visible = false
		np.cancelled.connect(func() -> void: box.get_parent().visible = true)
		np.confirmed.connect(func(n: String) -> void:
			Game.set_saloon_name(n)
			box.get_parent().visible = true)))
	box.add_child(UITheme.button(tr("MENU_SETTINGS"), func() -> void:
		var s := SettingsPanel.new()
		_modal.add_child(s)
		box.get_parent().visible = false
		s.closed.connect(func() -> void: box.get_parent().visible = true)))
	box.add_child(UITheme.confirm_button(tr("MENU_MAIN_MENU"), func() -> void:
		get_tree().paused = false
		Game.ui_blocking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Game.autosave()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"), "secondary"))
	box.add_child(UITheme.confirm_button(tr("MENU_QUIT"), Game.request_quit))
