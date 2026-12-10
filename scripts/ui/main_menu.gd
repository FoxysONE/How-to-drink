extends Node
## Main menu: the saloon in the background with a slow orbiting camera.

var _cam: Camera3D
var _t := 0.0
var _ui: Control
var _menu: Control
var _menu_locale := ""


func _ready() -> void:
	get_tree().paused = false
	Game.ui_blocking = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var w := SaloonWorld.new()
	w.menu_mode = true
	add_child(w)
	_cam = Camera3D.new()
	_cam.fov = 60
	add_child(_cam)
	_cam.make_current()
	var music := AudioStreamPlayer.new()
	music.bus = "Music"
	music.stream = Game.looping_stream("piano_loop")
	music.volume_db = -15.0
	add_child(music)
	music.play()
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.theme = UITheme.get_theme()
	layer.add_child(_ui)
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu = Control.new()
	_ui.add_child(_menu)
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	Settings.changed.connect(_refresh_language)


func _refresh_language() -> void:
	if TranslationServer.get_locale() != _menu_locale:
		_build()


func _build() -> void:
	_menu_locale = TranslationServer.get_locale()
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	var shade := ColorRect.new()
	shade.color = Color(0.1, 0.07, 0.05, 0.72)
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.custom_minimum_size.x = 560
	_menu.add_child(shade)
	var box := VBoxContainer.new()
	box.position = Vector2(80, 30)
	box.add_theme_constant_override("separation", 12)
	_menu.add_child(box)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/logo/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(340, 340)
	logo.tooltip_text = tr("GAME_TITLE")
	box.add_child(logo)
	box.add_child(UITheme.label(tr("MENU_TAGLINE"), 20, UITheme.CREAM))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 6
	box.add_child(spacer)
	box.add_child(UITheme.button(tr("MENU_NEW_GAME"), func() -> void:
		Game.reset_new_game()
		get_tree().change_scene_to_file("res://scenes/game.tscn")))
	var cont := UITheme.button(tr("MENU_CONTINUE"), func() -> void:
		if Game.load_game():
			get_tree().change_scene_to_file("res://scenes/game.tscn"))
	cont.disabled = not Game.has_save()
	box.add_child(cont)
	box.add_child(UITheme.button(tr("MENU_SETTINGS"), _open_settings))
	box.add_child(UITheme.button(tr("MENU_QUIT"), func() -> void: get_tree().quit()))
	var ver := UITheme.label("v%s" % ProjectSettings.get_setting("application/config/version"), 14, Color(UITheme.CREAM, 0.5))
	ver.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ver.position += Vector2(20, -30)
	_menu.add_child(ver)


func _open_settings() -> void:
	if not _menu.visible:
		return
	_menu.hide()
	var panel := SettingsPanel.new()
	_ui.add_child(panel)
	panel.closed.connect(_menu.show)


func _process(delta: float) -> void:
	_t += delta * 0.06
	# stays above the street (z 4..11), between the saloon and the stores across it
	_cam.position = Vector3(sin(_t) * 7.0 + 2.5, 2.6 + sin(_t * 0.7) * 0.5, 9.0 + cos(_t) * 2.0)
	_cam.look_at(Vector3(0, 3.2, -1))
