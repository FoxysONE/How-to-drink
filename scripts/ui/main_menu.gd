extends Node
## Main menu: the saloon in the background with a slow orbiting camera.

var _cam: Camera3D
var _t := 0.0
var _ui: Control
var _menu: Control
var _menu_locale := ""


func _ready() -> void:
	if "--autoplay" in OS.get_cmdline_user_args() and not get_tree().root.has_node("Autoplay"): # tools/autoplay_exe.ps1
		var ap: Node = load("res://scripts/debug/autoplay.gd").new()
		ap.name = "Autoplay"
		get_tree().root.add_child.call_deferred(ap)
		ap.run.call_deferred(self)
	get_tree().paused = false
	Game.ui_blocking = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Net.active() and Net.world == null: # back from a co-op game: the session ends with it
		Net.leave()
	var w := SaloonWorld.new()
	w.menu_mode = true
	add_child(w)
	_cam = Camera3D.new()
	_cam.fov = 60
	add_child(_cam)
	_cam.make_current()
	var music := AudioStreamPlayer.new()
	music.bus = "Music"
	music.stream = Game.looping_stream("music_lonely_cowboy") # the owner's welcome theme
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
	# soft ink gradient instead of a hard block: the saloon stays visible behind the menu
	var grad := Gradient.new()
	grad.set_color(0, Color(UITheme.INK, 0.92))
	grad.set_color(1, Color(UITheme.INK, 0.0))
	grad.add_point(0.55, Color(UITheme.INK, 0.78))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 4
	var shade := TextureRect.new()
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.custom_minimum_size.x = 820
	_menu.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	box.offset_left = 96
	box.offset_right = 96 + 360
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", UITheme.SP_M)
	_menu.add_child(box)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/logo/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(360, 300)
	logo.tooltip_text = tr("GAME_TITLE")
	box.add_child(logo)
	var tag := UITheme.label(tr("MENU_TAGLINE"), UITheme.FS_LEAD, UITheme.MUTED)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(tag)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = UITheme.SP_XL
	box.add_child(spacer)
	var has_save := Game.has_save()
	var cont := UITheme.button(tr("MENU_CONTINUE"), func() -> void:
		if Game.load_game():
			_start_game(), "primary")
	cont.visible = has_save # no dead button: Continue only exists when there is a save
	box.add_child(cont)
	box.add_child(UITheme.button(tr("MENU_NEW_GAME"), _ask_saloon_name, "secondary" if has_save else "primary"))
	var coop := UITheme.button(tr("MENU_COOP"), _open_coop)
	coop.name = "Coop"
	box.add_child(coop)
	box.add_child(UITheme.button(tr("MENU_SETTINGS"), _open_settings))
	box.add_child(UITheme.button(tr("MENU_QUIT"), Game.request_quit, "ghost"))
	var foot := HBoxContainer.new()
	foot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.position += Vector2(UITheme.SP_XL, -UITheme.SP_XL - 20)
	foot.add_theme_constant_override("separation", UITheme.SP_L)
	foot.add_child(UITheme.label("v%s" % ProjectSettings.get_setting("application/config/version"), UITheme.FS_CAPTION, UITheme.FAINT))
	_menu.add_child(foot)
	_intro(box)


## Staggered entrance: logo then buttons fade and rise a few pixels (0.5 s total).
func _intro(box: Control) -> void:
	var i := 0
	for c: Control in box.get_children():
		c.modulate.a = 0.0
		var tw := c.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.05 * i)
		tw.tween_property(c, "modulate:a", 1.0, UITheme.T_SLOW)
		i += 1


## Shows the loading card for two drawn frames, then builds the town (synchronous).
## New game: the owner names the saloon first (owner playtest 2026-12-13), then the arrival cinematic.
func _ask_saloon_name() -> void:
	if not _menu.visible:
		return
	_menu.hide()
	var panel := SaloonNamePanel.make("SALOON_NAME_START")
	_ui.add_child(panel)
	panel.cancelled.connect(func() -> void:
		if Net.is_host(): # hosting a new saloon, then backed out
			Net.leave()
		_menu.show())
	panel.confirmed.connect(func(n: String) -> void:
		Game.reset_new_game()
		Game.set_saloon_name(n)
		Game.intro_pending = true # SaloonWorld plays the arrival cinematic
		_start_game())


func _start_game() -> void:
	_menu.hide()
	UITheme.loading_screen(self)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_tree().change_scene_to_file("res://scenes/game.tscn")


## Co-op (CoopPanel): host the saved saloon or a new one, or join a friend's.
func _open_coop() -> void:
	if not _menu.visible:
		return
	_menu.hide()
	var panel := CoopPanel.new()
	_ui.add_child(panel)
	panel.closed.connect(_menu.show)
	panel.host_saved.connect(func() -> void:
		panel.queue_free()
		if Game.load_game():
			_start_game()
		else:
			Net.leave()
			_menu.show())
	panel.host_new.connect(func() -> void:
		panel.queue_free()
		_menu.show()
		_ask_saloon_name())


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
