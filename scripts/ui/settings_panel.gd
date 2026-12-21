class_name SettingsPanel
extends Control
## Settings screen shared by the main menu and the pause menu.

signal closed

var _waiting_action := ""
var _key_buttons := {}
var _panel: PanelContainer
var _tab := "game"
const TABS := ["game", "controls", "audio", "display"]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	var shade := ColorRect.new()
	shade.color = Color(UITheme.INK, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	add_child(_panel)
	resized.connect(_layout_panel)
	_build()
	_layout_panel()


func _layout_panel() -> void:
	var panel_size := Vector2(minf(size.x - 40, 780), minf(size.y - 40, 760)).max(Vector2.ZERO)
	_panel.size = panel_size
	_panel.position = (size - _panel.size) / 2.0


func _build() -> void:
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", UITheme.SP_M)
	_panel.add_child(content)
	UITheme.header(content, tr("SET_TITLE"), "", _close)
	var names := TABS.map(func(t: String) -> String: return tr("SET_TAB_" + t.to_upper()))
	content.add_child(UITheme.tabs(TABS, names, _tab, func(t: String) -> void:
		_tab = t
		_rebuild()))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	content.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", UITheme.SP_S)
	scroll.add_child(box)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UITheme.SP_XL)
	grid.add_theme_constant_override("v_separation", UITheme.SP_S)
	box.add_child(grid)
	match _tab:
		"game":
			var lang := OptionButton.new()
			lang.add_item("Français")
			lang.add_item("English")
			lang.selected = 0 if TranslationServer.get_locale().begins_with("fr") else 1
			lang.item_selected.connect(func(i: int) -> void:
				Settings.locale = "fr" if i == 0 else "en"
				_commit()
				_rebuild())
			_row(grid, "SET_LANGUAGE", lang)
			_row(grid, "SET_MOTION", _slider(0.0, 1.0, Settings.motion, func(v: float) -> void: Settings.motion = v))
			var tel := CheckBox.new() # LOT 7: local playtest telemetry, never sent anywhere
			tel.button_pressed = Settings.telemetry
			tel.toggled.connect(func(v: bool) -> void:
				Settings.telemetry = v
				_commit())
			_row(grid, "SET_TELEMETRY", tel)
			var rep := UITheme.button(tr("SET_TELEMETRY_EXPORT"), func() -> void:
				var path := Telemetry.export_report()
				Game.notify(tr("NOTE_TELEMETRY_EXPORTED") % path if path != "" else tr("NOTE_SAVE_FAILED")), "ghost")
			rep.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			box.add_child(rep)
			box.add_child(UITheme.muted(tr("SET_TELEMETRY_NOTE")))
		"controls":
			_row(grid, "SET_SENSITIVITY", _slider(0.05, 1.0, Settings.mouse_sensitivity, func(v: float) -> void: Settings.mouse_sensitivity = v))
			var inv := CheckBox.new()
			inv.button_pressed = Settings.invert_y
			inv.toggled.connect(func(v: bool) -> void:
				Settings.invert_y = v
				_commit())
			_row(grid, "SET_INVERT_Y", inv)
			_row(grid, "SET_LOOK_SPEED", _slider(0.3, 2.0, Settings.look_speed, func(v: float) -> void: Settings.look_speed = v))
			_row(grid, "SET_DEADZONE", _slider(0.05, 0.5, Settings.deadzone, func(v: float) -> void:
				Settings.deadzone = v
				Settings.setup_inputs()))
			box.add_child(UITheme.muted(tr("SET_PAD_NOTE")))
			_keys(box, "SET_GROUP_MOVE", Settings.REBINDABLE.filter(func(a: String) -> bool: return not a.begins_with("build_")))
			_keys(box, "SET_GROUP_BUILD", Settings.REBINDABLE.filter(func(a: String) -> bool: return a.begins_with("build_")))
			_refresh_keys()
			var reset := UITheme.button(tr("SET_RESET_KEYS"), _reset_keys, "ghost")
			reset.custom_minimum_size.x = 0
			reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			box.add_child(reset)
		"audio":
			_row(grid, "SET_VOLUME", _slider(0.0, 1.0, Settings.master_volume, func(v: float) -> void: Settings.master_volume = v))
			_row(grid, "SET_MUSIC", _slider(0.0, 1.0, Settings.music_volume, func(v: float) -> void: Settings.music_volume = v))
			_row(grid, "SET_SFX", _slider(0.0, 1.0, Settings.sfx_volume, func(v: float) -> void: Settings.sfx_volume = v))
			_row(grid, "SET_AMBIENCE", _slider(0.0, 1.0, Settings.ambience_volume, func(v: float) -> void: Settings.ambience_volume = v))
		"display":
			var q := OptionButton.new()
			for k: String in ["SET_Q_LOW", "SET_Q_MED", "SET_Q_HIGH", "SET_Q_ULTRA"]:
				q.add_item(tr(k))
			q.selected = Settings.quality
			q.item_selected.connect(func(i: int) -> void:
				Settings.quality = i
				_commit())
			_row(grid, "SET_QUALITY", q)
			var fs := CheckBox.new()
			fs.button_pressed = Settings.fullscreen
			fs.toggled.connect(func(v: bool) -> void:
				Settings.fullscreen = v
				_commit())
			_row(grid, "SET_FULLSCREEN", fs)
			_row(grid, "SET_UI_SCALE", _slider(0.8, 1.5, Settings.ui_scale, func(v: float) -> void: Settings.ui_scale = snappedf(v, 0.05)))
	content.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_child(UITheme.hint(Settings.key_label("pause"), tr("MENU_BACK")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var back := UITheme.button(tr("MENU_BACK"), _close, "primary")
	back.custom_minimum_size.x = 200
	row.add_child(back)
	content.add_child(row)
	(func() -> void: if is_instance_valid(back) and back.is_inside_tree(): back.grab_focus()).call_deferred()


## One group of rebindable keys, two columns of (label, key button).
func _keys(box: VBoxContainer, group: String, actions: Array) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = UITheme.SP_S
	box.add_child(gap)
	box.add_child(UITheme.overline(tr(group), UITheme.GOLD))
	var keys := GridContainer.new()
	keys.columns = 4
	keys.add_theme_constant_override("h_separation", UITheme.SP_L)
	keys.add_theme_constant_override("v_separation", UITheme.SP_XS)
	box.add_child(keys)
	for action: String in actions:
		var l := UITheme.label(tr(Settings.ACTION_LABELS[action]), UITheme.FS_SMALL, UITheme.MUTED)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		keys.add_child(l)
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 34)
		b.pressed.connect(func() -> void:
			_waiting_action = action
			b.text = tr("SET_PRESS_KEY"))
		keys.add_child(b)
		_key_buttons[action] = b


func _row(grid: GridContainer, key: String, control: Control) -> void:
	var l := UITheme.label(tr(key))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(l)
	if not control is CheckBox:
		control.custom_minimum_size.x = 300
	grid.add_child(control)


## Slider with its value printed on the right (percent for 0..1 ranges).
func _slider(lo: float, hi: float, value: float, setter: Callable) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITheme.SP_M)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = value
	s.custom_minimum_size.y = 28
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var v := UITheme.label("", UITheme.FS_SMALL, UITheme.MUTED)
	v.custom_minimum_size.x = 48
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(v)
	var show := func(x: float) -> void: v.text = ("%d %%" % roundi(x * 100)) if hi <= 1.0 else ("%.2f" % x)
	show.call(value)
	s.value_changed.connect(func(x: float) -> void:
		show.call(x)
		setter.call(x)
		_commit())
	return row


func _commit() -> void:
	Settings.apply()
	Settings.save()


func _rebuild() -> void:
	for c in _panel.get_children():
		_panel.remove_child(c)
		c.queue_free()
	_waiting_action = ""
	_key_buttons.clear()
	_build()


func _refresh_keys() -> void:
	for action: String in _key_buttons:
		_key_buttons[action].text = Settings.key_label(action)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _waiting_action == "":
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			_close()
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode != KEY_ESCAPE:
		Settings.rebind(_waiting_action, event.physical_keycode)
	_waiting_action = ""
	_refresh_keys()


func _reset_keys() -> void:
	Settings.reset_bindings()
	_refresh_keys()


func _close() -> void:
	hide()
	closed.emit()
	queue_free()
