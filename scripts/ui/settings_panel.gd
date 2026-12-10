class_name SettingsPanel
extends Control
## Settings screen shared by the main menu and the pause menu.

signal closed

var _waiting_action := ""
var _key_buttons := {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	var box := UITheme.centered_panel(self, 640)
	box.add_child(UITheme.title(tr("SET_TITLE"), 36))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)

	_row(grid, "SET_SENSITIVITY", _slider(0.05, 1.0, Settings.mouse_sensitivity, func(v: float) -> void: Settings.mouse_sensitivity = v))
	_row(grid, "SET_MOTION", _slider(0.0, 1.0, Settings.motion, func(v: float) -> void: Settings.motion = v))
	var inv := CheckBox.new()
	inv.button_pressed = Settings.invert_y
	inv.toggled.connect(func(v: bool) -> void:
		Settings.invert_y = v
		_commit())
	_row(grid, "SET_INVERT_Y", inv)
	_row(grid, "SET_LOOK_SPEED", _slider(0.3, 2.0, Settings.look_speed, func(v: float) -> void: Settings.look_speed = v))
	_row(grid, "SET_VOLUME", _slider(0.0, 1.0, Settings.master_volume, func(v: float) -> void: Settings.master_volume = v))
	_row(grid, "SET_MUSIC", _slider(0.0, 1.0, Settings.music_volume, func(v: float) -> void: Settings.music_volume = v))
	_row(grid, "SET_SFX", _slider(0.0, 1.0, Settings.sfx_volume, func(v: float) -> void: Settings.sfx_volume = v))
	_row(grid, "SET_AMBIENCE", _slider(0.0, 1.0, Settings.ambience_volume, func(v: float) -> void: Settings.ambience_volume = v))
	_row(grid, "SET_UI_SCALE", _slider(0.8, 1.5, Settings.ui_scale, func(v: float) -> void: Settings.ui_scale = snappedf(v, 0.05)))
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
	var lang := OptionButton.new()
	lang.add_item("Français")
	lang.add_item("English")
	lang.selected = 0 if TranslationServer.get_locale().begins_with("fr") else 1
	lang.item_selected.connect(func(i: int) -> void:
		Settings.locale = "fr" if i == 0 else "en"
		_commit()
		_rebuild())
	_row(grid, "SET_LANGUAGE", lang)

	box.add_child(HSeparator.new())
	box.add_child(UITheme.label(tr("SET_CONTROLS"), 22, UITheme.GOLD))
	var keys := GridContainer.new()
	keys.columns = 4
	keys.add_theme_constant_override("h_separation", 16)
	box.add_child(keys)
	for action: String in Settings.REBINDABLE:
		keys.add_child(UITheme.label(tr(Settings.ACTION_LABELS[action]), 18))
		var b := Button.new()
		b.custom_minimum_size = Vector2(110, 36)
		b.pressed.connect(func() -> void:
			_waiting_action = action
			b.text = tr("SET_PRESS_KEY"))
		keys.add_child(b)
		_key_buttons[action] = b
	_refresh_keys()
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	row.add_child(UITheme.button(tr("SET_RESET_KEYS"), _reset_keys))
	row.add_child(UITheme.button(tr("MENU_BACK"), _close))


func _row(grid: GridContainer, key: String, control: Control) -> void:
	grid.add_child(UITheme.label(tr(key)))
	control.custom_minimum_size.x = 260
	grid.add_child(control)


func _slider(lo: float, hi: float, value: float, setter: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.01
	s.value = value
	s.custom_minimum_size.y = 28
	s.value_changed.connect(func(v: float) -> void:
		setter.call(v)
		_commit())
	return s


func _commit() -> void:
	Settings.apply()
	Settings.save()


func _rebuild() -> void:
	for c in get_children():
		c.queue_free()
	_key_buttons.clear()
	_ready()


func _refresh_keys() -> void:
	for action: String in _key_buttons:
		_key_buttons[action].text = Settings.key_label(action)


func _input(event: InputEvent) -> void:
	if _waiting_action == "" or not (event is InputEventKey) or not event.pressed:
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
	closed.emit()
	queue_free()
