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
var _guide_head: Label ## "Next step", or "Good to know" over a tip (GuideTips)
var _guide_card: Control
var _phase: Label
var _phase_chip: PanelContainer
var _smell_chip: PanelContainer ## the weed garden's smell (Game.smell), shown once the garden is bought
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
	Game.phase_changed.connect(func(ph: int) -> void: # co-op: a partner started the next day
		if ph == Game.Phase.PREP and _modal_kind == "summary":
			_modal_kind = ""
			close_modal())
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
		_held.text = "" if world.player.held == "" else tr("HUD_HOLDING") % world.player.held_name() + _held_key_hint(world.player.held))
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
	if g_text == "" and not is_modal_open() and not storm and Game.cutscenes == 0:
		g_text = GuideTips.step(world, _delta)
		_guide_head.text = tr("HUD_TIP")
	elif g_text != "":
		_guide_head.text = tr("HUD_GUIDE")
	_guide_card.visible = g_text != "" and not Game.build_active and not storm
	_goals.get_parent().visible = not Game.build_active and not storm
	_guide.text = g_text
	_day.text = "%s %s  -  %s" % [tr("WEEKDAY_%d" % Story.weekday(Game.day)), tr("HUD_DAY") % Game.day, Game.clock_text()]
	_level.text = tr("PROG_LEVEL") % Game.level()
	_smell_chip.visible = Game.upgrade_level("garden") > 0
	if _smell_chip.visible:
		var sl := _smell_chip.get_child(0) as Label
		sl.text = tr("HUD_SMELL") % int(Game.smell)
		sl.add_theme_color_override("font_color", UITheme.BRICK if Game.smell >= Game.SMELL_CHECK else UITheme.SAGE)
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
	_smell_chip = UITheme.chip("", UITheme.SAGE)
	info.add_child(_smell_chip)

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
	_guide_head = UITheme.overline(tr("HUD_GUIDE"), UITheme.GOLD)
	gv.add_child(_guide_head)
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
	_held_chip.offset_top = -UITheme.SP_XL - 84 # above the hotbar
	_held_chip.offset_bottom = -UITheme.SP_XL - 84
	_held_chip.visible = false
	_hud.add_child(_held_chip)
	if world.player.hotbar: # owner playtest B8: slots 1-6 / mouse wheel (scripts/ui/hotbar_ui.gd)
		_hud.add_child(HotbarUI.new(world.player.hotbar))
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


## A modal that builds its own full-screen root (no shade, no centred panel): the in-world conversation
## (TalkView) and the drawn town map (TownMap). Same life as _open_modal: input blocked, closed by close_modal.
func adopt_modal(root: Control, kind: String) -> void:
	close_modal()
	_modal_kind = kind
	_modal = root
	root.theme = UITheme.get_theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_capture(false)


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


## The saloon ledger on the office desk: upgrades and staff, a catalogue (scripts/ui/ledger_panel.gd).
func open_ledger(tab := "") -> void:
	var box := _open_modal("ledger", _modal_kind != "ledger")
	box.get_parent().custom_minimum_size.x = LedgerPanel.WIDTH
	LedgerPanel.build(self, box, func(t := tab) -> void: open_ledger(t), tab)


## Conversation with a resident, in the world (TalkView): the camera frames them, the lines are subtitles.
func open_dialogue(r: Resident, on_close: Callable) -> void:
	var d := r.data
	var visitor: bool = d.get("visitor", false)
	var job_key: String = "JOB_" + (String(d.job).to_upper() if d.job != "" else "NONE")
	var t := TalkView.open(self, r, d.name, tr(job_key) if not visitor else tr("VISITOR_NAME"), "dialogue", UITheme.SKY)
	_on_close = on_close
	var idx := [0]
	if visitor:
		t.say(tr("CHAT_%d" % (1 + hash(str(d.seed)) % 14)))
	else:
		if Game.befriend(d.id):
			Game.notify(tr("DLG_FRIEND") % d.name)
		t.say(tr(Dialogue.greeting(d)))
	var opts := [
		{"text": tr("DLG_CHAT"), "call": func() -> void:
			if visitor:
				t.say(tr("CHAT_%d" % (1 + randi() % 14)))
			else:
				var keys := Dialogue.chat_keys(d)
				idx[0] = (idx[0] + 1) % keys.size()
				t.say(tr(keys[idx[0]]))},
		{"text": tr("DLG_ASK"), "call": func() -> void:
			t.say(tr("HINT_" + (String(d.job).to_upper() if d.job != "" else "NONE")))},
	]
	if Game.event == "love_letter" and not visitor and not Game.story_flag("letter_%d" % Game.day):
		opts.append({"text": tr("DLG_LETTER"), "call": func() -> void:
			var ok := Game.deliver_letter(d.id)
			t.say(tr("LETTER_YES") if ok else tr("LETTER_NO"))
			if ok:
				t.drop_choice(tr("DLG_LETTER"))})
	if not visitor:
		_iduna_options(t, d, opts)
		Bonds.add_option(t, d.id, opts)
	opts.append({"text": tr("DLG_BYE"), "call": close_modal, "tone": "ghost"})
	t.set_choices(opts)


## Iduna's recruitment (Game.iduna_*): Sister Adaeze gives and closes it, the town's men get told they were chosen.
func _iduna_options(t: TalkView, d: Dictionary, opts: Array) -> void:
	if d.id == "adaeze" and not Game.story_flag("iduna_done"):
		var label := tr("DLG_IDUNA_REPORT" if Game.story_flag("iduna_quest") else "DLG_IDUNA_ASK")
		opts.append({"text": label, "call": func() -> void:
			if not Game.story_flag("iduna_quest"):
				Game.iduna_start()
				t.say(tr("IDUNA_QUEST_START") % Game.IDUNA_MEN)
			elif Game.iduna_finish():
				t.say(tr("IDUNA_DONE"))
				t.drop_choice(label)
			else:
				t.say(tr("IDUNA_PROGRESS") % [Game.iduna_count(), Game.IDUNA_MEN])})
	elif Game.story_flag("iduna_quest") and not Game.story_flag("iduna_done") and not d.id in Residents.WOMEN \
			and not Game.story_flag("iduna_m_" + d.id) and Game.iduna_count() < Game.IDUNA_MEN:
		opts.append({"text": tr("DLG_IDUNA_CHOSEN"), "call": func() -> void:
			if Game.iduna_recruit(d.id):
				t.say(tr("IDUNA_MAN_AMBROSE") if d.id == "ambrose" else tr("IDUNA_MAN_%d" % (1 + absi(hash(d.id)) % 5)))
				Game.notify(tr("NOTE_IDUNA_COUNT") % [d.name, mini(Game.iduna_count(), Game.IDUNA_MEN), Game.IDUNA_MEN])
			t.drop_choice(tr("DLG_IDUNA_CHOSEN"))})


func open_incident(c: Customer) -> void:
	var t := TalkView.open(self, c, tr(c.data.name), tr("INC_TITLE"), "incident", UITheme.BRICK)
	t.say(tr("INC_LINE_%d" % (c.rng.randi() % 3 + 1)))
	var opts := []
	for opt: String in (["calm", "escort", "sheriff"] if c.puppet else ["calm", "escort", "sheriff", "duel"]):
		opts.append({"text": tr("OPT_" + opt.to_upper()), "tone": "danger" if opt == "duel" else "", "call": func() -> void:
			if c.puppet: # co-op guest: the host settles it and says how it went
				c.resolve_incident(opt)
				close_modal()
				return
			if opt == "duel": # settled outside, in the street (Duel reports the result)
				close_modal()
				Duel.start(world, c)
				return
			var result := c.resolve_incident(opt)
			if c.state == Customer.State.ROWDY:
				t.say(result)
			else:
				Game.notify(result)
				close_modal()})
	t.set_choices(opts)


## Mad Dog Mortimer during a Monday raid (Raid): face him in a duel or send for the sheriff.
func open_raid(boss: Node3D) -> void:
	var raid: Raid = boss.get("raid")
	var t := TalkView.open(self, boss, tr("RAID_BOSS"), tr("RAID_TITLE"), "incident", UITheme.BRICK)
	t.say(tr("RAID_BOSS_LINE"))
	t.set_choices([
		{"text": tr("OPT_DUEL"), "tone": "danger", "call": func() -> void:
			close_modal()
			Duel.start(world, boss)},
		{"text": tr("OPT_RAID_SHERIFF"), "disabled": raid.sheriff_in >= 0.0, "call": func() -> void:
			raid.call_sheriff()
			close_modal()},
		{"text": tr("DLG_BYE"), "call": close_modal, "tone": "ghost"},
	])


## A passenger on the platform (TrainRobbery): "Good day, madam" (her answer may give a fake away), then accuse.
func open_passenger(p: TrainRobbery.Passenger) -> void:
	var t := TalkView.open(self, p, p.display_name(), tr("TRAIN_ROB_TITLE"), "incident")
	var look := tr(Story.passenger_caption(p.data))
	var answer := func() -> void:
		p.talked = true
		t.say(tr(Story.passenger_answer(p.data)), UITheme.CREAM, look)
	if p.out == "outraged":
		t.say(tr("LADY_OUTRAGED"), UITheme.BRICK, look)
	elif p.talked:
		answer.call()
	else:
		t.say("", UITheme.CREAM, look)
	t.set_choices([
		{"text": tr("OPT_GOOD_DAY"), "call": answer},
		{"text": tr("OPT_NO_LADY"), "disabled": p.out != "", "tone": "danger", "call": func() -> void:
			p.rob.accuse(p)
			close_modal()},
		{"text": tr("DLG_BYE"), "call": close_modal, "tone": "ghost"},
	])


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
	var t := TalkView.open(self, d.quack, tr("QUACK_NAME"), tr("TONIC_TITLE"), "incident", UITheme.SAGE)
	t.say(tr("TONIC_OFFER"), UITheme.CREAM, tr("TONIC_LETTER"))
	var has_sarsa := world.player.held == "sarsaparilla"
	var opts := []
	for path: String in Story.TONIC_PATHS:
		var text := tr("OPT_TONIC_" + path.to_upper())
		if path == "accept":
			text = text % Story.TONIC_CASH
		elif path == "sabotage" and not has_sarsa:
			text = tr("OPT_TONIC_SABOTAGE_NEED")
		opts.append({"text": text, "disabled": path == "sabotage" and not has_sarsa, "call": func() -> void:
			if d.tonic_choice(path):
				close_modal()})
	opts.append({"text": tr("OPT_TONIC_LATER"), "call": close_modal, "tone": "ghost"})
	t.set_choices(opts)


## Mr. Brimstone at the bar (StoryDirector, the devil's pact): his offer face to face, then sign, refuse, or
## play him at Twenty-One for it (CardDuelUI, rival "brimstone"); "later" leaves the offer open tonight.
func open_brimstone(d: StoryDirector) -> void:
	if d.brimstone == null:
		return
	var t := TalkView.open(self, d.brimstone.visual, tr("BRIMSTONE_NAME"), tr("BRIMSTONE_TITLE"), "incident", UITheme.BRICK)
	t.lines([tr("BRIMSTONE_HELLO"), tr("BRIMSTONE_OFFER") % Story.PACT_CASH, tr("BRIMSTONE_DEBT") % Story.PACT_DEBT_DAYS])
	t.set_choices([
		{"text": tr("OPT_PACT_REFUSE"), "call": func() -> void:
			if d.pact_choice("refuse"):
				close_modal()},
		{"text": tr("OPT_PACT_CARDS"), "call": func() -> void:
			close_modal()
			CardDuelUI.open(self, "brimstone", func(_r: String, won: bool) -> void: d.pact_cards(won))},
		{"text": tr("OPT_PACT_SIGN") % Story.PACT_CASH, "call": func() -> void:
			if d.pact_choice("sign"):
				close_modal()},
		{"text": tr("OPT_TONIC_LATER"), "call": close_modal, "tone": "ghost"},
	])


## Chief Aiyana's negotiation (Delegation, GDD 4.7), face to face (TalkView): the opening choice (talk, or listen
## to Vandermolen), then per Story.NEGOTIATION exchange her reply to the last answer and the next question as
## subtitles, then the result. Closing halfway starts over.
func open_negotiation(d: Delegation, answers: Array = [], started := false) -> void:
	var step := answers.size()
	var n := Story.NEGOTIATION.size()
	if started and step >= n:
		var score := Story.negotiation_score(answers)
		_nation_result(d.finish(score, false), score)
		return
	var role := tr("NATION_TITLE") if not started else "%s  -  %s" % [tr("NATION_TITLE"), tr("NEGO_STEP") % [step + 1, n]]
	var t := TalkView.reuse(self, d.aiyana, tr("AIYANA_NAME"), role, "incident", UITheme.SAGE)
	var said := []
	if step > 0:
		said.append([tr(Story.NEGOTIATION[step - 1][1][answers.back()][0] + "_R"), UITheme.MUTED])
	if not started:
		said.append([tr("DELEG_RETRY_OPEN" if d.market else "DELEG_OPEN"), UITheme.CREAM])
	else:
		said.append([tr(Story.NEGOTIATION[step][0]), UITheme.CREAM])
	t.set_note("")
	t.set_choices([])
	t.lines(said)
	if not started:
		t.set_choices([
			{"text": tr("OPT_NEGOTIATE"), "tone": "primary", "call": func() -> void: open_negotiation(d, [], true)},
			{"text": tr("OPT_LISTEN_VANDER"), "tone": "danger", "call": func() -> void:
				d.finish(0, true)
				_nation_result(false)},
			{"text": tr("DLG_BYE"), "call": close_modal, "tone": "ghost"},
		])
		return
	var opts := []
	var qs: Array = Story.NEGOTIATION[step][1]
	for j in qs.size():
		opts.append({"text": tr(qs[j][0]), "call": func() -> void:
			d.on_answer(step, j)
			open_negotiation(d, answers + [j], true)})
	t.set_choices(opts)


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
	var t := TalkView.reuse(self, v.baron, tr("VANDER_NAME"), tr("VANDER_TITLE"), "incident")
	t.say(tr("VANDER_SELL_WARN" if confirm else "VANDER_OFFER_LINE") % Story.VANDER_OFFER, UITheme.BRICK if confirm else UITheme.CREAM)
	var refuse := func() -> void:
		Game.vandermolen_choice(false)
		close_modal()
	var opts := [{"text": tr("OPT_VANDER_REFUSE"), "call": refuse, "tone": "primary"}]
	if confirm:
		opts.append({"text": tr("OPT_VANDER_SELL_SURE") % Story.VANDER_OFFER, "tone": "danger", "call": func() -> void:
			Game.vandermolen_choice(true)
			close_modal()})
	else:
		opts.append({"text": tr("OPT_VANDER_SELL") % Story.VANDER_OFFER, "call": func() -> void: open_vandermolen(v, true)})
		opts.append({"text": tr("OPT_VANDER_LATER"), "call": close_modal, "tone": "ghost"})
	t.set_choices(opts)


## The confrontation with Vandermolen in front of the Governor: one button per open ending (the first is the
## default); a single option goes straight on.
func open_confrontation(options: Array, pick: Callable) -> void:
	if options.size() <= 1:
		pick.call(String(options[0]) if options else "")
		return
	var box := _open_modal("incident")
	box.get_parent().custom_minimum_size.x = 1100
	for top: bool in [true, false]: # letterbox (mockup docs/ui_figma/16_confrontation.png)
		var bar := ColorRect.new()
		bar.color = UITheme.INK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = 60
		if not top:
			bar.offset_top = -60
		_modal.add_child(bar)
	box.add_child(UITheme.overline(tr("ENDING_OVERLINE"), UITheme.GOLD))
	box.add_child(UITheme.title(tr("CONFRONT_TITLE"), UITheme.FS_H2))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	box.add_child(h)
	var paper := PanelContainer.new() # Vandermolen on a scrap of paper, from his own 3D look
	paper.add_theme_stylebox_override("panel", UITheme._tex("paper", 20, 10.0))
	paper.rotation_degrees = -2.0
	var pv := VBoxContainer.new()
	paper.add_child(pv)
	var face := TextureRect.new()
	face.texture = Portrait.texture_for(self, {"key": "vandermolen", "seed": 1899, "look": Vandermolen.look()})
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.custom_minimum_size = Vector2(206, 220)
	pv.add_child(face)
	var nm := UITheme.label(tr("VANDER_NAME").to_upper(), UITheme.FS_SMALL, Journal.INK)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(nm)
	h.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var line := UITheme.label(tr("CONFRONT_LINE"), UITheme.FS_LEAD)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.custom_minimum_size.x = 760
	v.add_child(line)
	for id: String in options:
		var b := UITheme.button(tr("ENDING_%s_CHOICE" % id.to_upper()), func() -> void:
			_on_close = Callable()
			close_modal()
			pick.call(id), "primary" if id == options[0] else "secondary")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(b)


## The end of the Fair: the ending earned (Story.ENDINGS), its illustration, the run's numbers, then free play
## (full screen, mockup 15_ending: scripts/ui/ending_screen.gd).
func open_ending(id: String, on_close := Callable()) -> void:
	EndingScreen.open(self, id, on_close)


## The fake inspector (sabotage): pay his fine, or ask for his card.
func open_fake_inspector(s: Sabotage, card := false) -> void:
	var t := TalkView.reuse(self, s._fake, tr("FAKE_INSPECTOR_NAME"), tr("SABOTAGE_TITLE"), "incident", UITheme.BRICK)
	t.say(tr("FAKE_CARD" if card else "FAKE_INSPECTOR_LINE") % Story.FAKE_FINE)
	if card:
		t.set_choices([{"text": tr("DLG_BYE"), "call": close_modal, "tone": "ghost"}])
		return
	t.set_choices([
		{"text": tr("OPT_ASK_CARD"), "tone": "primary", "call": func() -> void:
			s.ask_card()
			open_fake_inspector(s, true)},
		{"text": tr("OPT_PAY_FINE") % Story.FAKE_FINE, "call": func() -> void:
			s.pay_fine()
			close_modal()},
		{"text": tr("DLG_BYE"), "call": close_modal, "tone": "ghost"},
	])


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
		if Demo.over(Game.day) and not Net.is_client():
			open_demo_end()
		else:
			Game.next_day(), "primary"))


## The demo stops after the report of its last day: the save is kept for the full game.
func open_demo_end() -> void:
	Game.save_game()
	var box := _open_modal("summary") # like the report: Escape does not close it
	box.add_child(UITheme.title(tr("DEMO_END_TITLE"), UITheme.FS_H1))
	var text := UITheme.label(tr("DEMO_END_TEXT"), UITheme.FS_LEAD)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 560
	box.add_child(text)
	box.add_child(UITheme.button(tr("MENU_MAIN_MENU"), func() -> void:
		get_tree().paused = false
		Game.ui_blocking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Net.leave()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"), "primary"))


func open_pause() -> void:
	var box := _open_modal("pause")
	get_tree().paused = not Net.active() # co-op: the saloon goes on for the others
	box.add_child(UITheme.title(tr("MENU_PAUSED"), UITheme.FS_H1))
	box.add_child(UITheme.label(tr("HUD_DAY") % Game.day + "  -  " + Game.clock_text() + "  -  $ %d" % Game.money, UITheme.FS_SMALL, UITheme.MUTED))
	box.get_child(-1).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if Net.is_host():
		_pause_address(box)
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
		Net.leave()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn"), "secondary"))
	box.add_child(UITheme.confirm_button(tr("MENU_QUIT"), Game.request_quit))


## Co-op host: the address friends type in, with a copy button, or why the router could not open the way.
func _pause_address(box: Control) -> void:
	var text: String = {"open": tr("NET_ROUTER_OPEN") % Net.public_address, "trying": tr("NET_ROUTER_TRYING"),
		"failed": tr("NET_ROUTER_FAILED"), "cgnat": tr("NET_ROUTER_CGNAT")}.get(Net.router_state, "")
	if text == "":
		return
	var l := UITheme.label(text, UITheme.FS_SMALL, UITheme.GOLD)
	l.name = "RouterState"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(l)
	if Net.router_state == "open":
		box.add_child(UITheme.button(tr("NET_COPY_ADDRESS"), func() -> void:
			DisplayServer.clipboard_set(Net.public_address)
			Game.notify(tr("NET_ADDRESS_COPIED"))))


## After "Holding: X", the key that drinks it or takes a puff ("[H] Drink"), so the owner knows they can.
func _held_key_hint(item: String) -> String:
	var act := "ACT_PUFF" if Smoking.is_smoke(item) else ("ACT_DRINK" if item in Game.DRINKS else "")
	return "" if act == "" else "   [%s] %s" % [Settings.key_label("drink"), tr(act)]
