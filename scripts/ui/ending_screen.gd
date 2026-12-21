class_name EndingScreen
extends RefCounted
## The end of the Fair (mockup docs/ui_figma/15_ending.png): full screen and letterboxed, the ending's
## illustration as a crooked framed photo (assets/ui/endings/<id>.jpg, tests/capture_endings.gd), its number,
## the title on a plank, the epilogue on paper, the run's numbers as paper tags, the eight endings as slots
## (found ones show their picture), "keep the saloon open" (free play) or back to the main menu.
## Built on a 1600x900 frame centred in the window (the project's base size, stretch "expand").

const BASE := Vector2(1600, 900)
const BAR := 70.0 ## letterbox bars
const PAPER_INK := Color("3a2618")


static func picture(id: String) -> String:
	return "res://assets/ui/endings/%s.jpg" % id


static func open(ui: GameUI, id: String, on_close := Callable()) -> void:
	var root := Control.new()
	root.name = "EndingScreen"
	ui.adopt_modal(root, "ending")
	Game.begin_cutscene() # a moment of its own: notes wait until it is closed
	ui._on_close = func() -> void:
		Game.end_cutscene()
		if on_close.is_valid():
			on_close.call()
	var shade := ColorRect.new()
	shade.color = Color(UITheme.INK, 0.86)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	for top: bool in [true, false]:
		var bar := ColorRect.new()
		bar.color = UITheme.INK
		bar.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		bar.custom_minimum_size.y = BAR
		if not top:
			bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
		root.add_child(bar)
	var f := Control.new() # the 1600x900 composition, centred
	f.set_anchors_preset(Control.PRESET_CENTER)
	f.offset_left = -BASE.x / 2.0
	f.offset_right = BASE.x / 2.0
	f.offset_top = -BASE.y / 2.0
	f.offset_bottom = BASE.y / 2.0
	root.add_child(f)
	_build(ui, f, id)
	f.modulate.a = 0.0
	root.create_tween().tween_property(f, "modulate:a", 1.0, UITheme.T_BASE)


static func _build(ui: GameUI, f: Control, id: String) -> void:
	var s := Game.story
	var up := id.to_upper()
	# the photo
	var photo := _panel(f, "paper", Rect2(90, 120, 720, 450), -2.5, 20, 16.0)
	if ResourceLoader.exists(picture(id)):
		photo.add_child(_pic(picture(id)))
	_at(f, _tag(ui.tr("ENDING_COUNT") % [Story.ENDINGS.find(id) + 1, Story.ENDINGS.size()], UITheme.CREAM, "btn_danger", 16), Vector2(110, 545), -4.0)
	# title plank and epilogue
	var title := _panel(f, "card", Rect2(850, 110, 660, 150), 1.2, 20, 22.0)
	var tv := VBoxContainer.new()
	title.add_child(tv)
	tv.add_child(UITheme.overline(ui.tr("ENDING_OVERLINE"), UITheme.GOLD))
	tv.add_child(_text(ui.tr("ENDING_%s_TITLE" % up), UITheme.title_font(), 44 if ui.tr("ENDING_%s_TITLE" % up).length() < 24 else 34, UITheme.CREAM, 600))
	var epi := _panel(f, "paper", Rect2(860, 280, 640, 220), -0.6, 20, 26.0)
	var line := _text(ui.tr("ENDING_%s_TEXT" % up), UITheme.body_font(400), 19, PAPER_INK, 580)
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	epi.add_child(line)
	# the run's numbers
	var stats := HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 10)
	stats.add_theme_constant_override("v_separation", 10)
	stats.position = Vector2(860, 522)
	stats.size = Vector2(660, 90)
	f.add_child(stats)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	for st: Array in [["ENDING_ST_DAYS", str(Game.day)], ["ENDING_ST_SERVED", str(Game.stat_value("served"))],
			["ENDING_ST_EARNED", "$%d" % Game.stat_value("earned")], ["ENDING_ST_FRIENDS", str(Game.stat_value("friends"))],
			["ENDING_ST_PROOF", "%d / %d" % [s.evidence.size(), Story.EVIDENCE_MAX]],
			["ENDING_ST_SIGNATURES", "%d / %d" % [s.signatures.size(), Story.SIGNATURES_MAX]]]:
		var t := _tag("%s  %s" % [ui.tr(st[0]), st[1]], PAPER_INK, "keycap", 15)
		t.rotation_degrees = rng.randf_range(-2.5, 2.5)
		stats.add_child(t)
	# the eight endings: found ones show their picture, the others a question mark
	var seen := Game.endings_seen().duplicate()
	if not id in seen:
		seen.append(id)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 10)
	slots.position = Vector2(90, 640)
	f.add_child(slots)
	for e: String in Story.ENDINGS:
		var found := e in seen
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _skin("card" if found else "row", 20 if found else 16, 8.0))
		p.custom_minimum_size = Vector2(84, 84)
		p.modulate = Color.WHITE if found else Color(1, 1, 1, 0.55)
		p.tooltip_text = ui.tr("ENDING_%s_TITLE" % e.to_upper()) if found else ""
		if e == id:
			p.rotation_degrees = -3.0
			p.pivot_offset = Vector2(42, 42)
		if found and ResourceLoader.exists(picture(e)):
			p.add_child(_pic(picture(e)))
		else:
			p.add_child(_text("?", UITheme.title_font(), 34, UITheme.FAINT, 0.0, HORIZONTAL_ALIGNMENT_CENTER))
		slots.add_child(p)
	_at(f, _text(ui.tr("ENDING_DISCOVERED") % [seen.size(), Story.ENDINGS.size()], UITheme.heading_font(), 18, UITheme.CREAM), Vector2(92, 735))
	# what next
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 16)
	btns.position = Vector2(950, 650)
	f.add_child(btns)
	var keep := UITheme.button("> " + ui.tr("ENDING_KEEP_OPEN"), ui.close_modal, "primary")
	btns.add_child(keep)
	btns.add_child(UITheme.button(ui.tr("MENU_MAIN_MENU"), func() -> void:
		ui.close_modal() # free play starts (the Fair is released, the ending is saved) before leaving
		Game.ui_blocking = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Game.autosave()
		ui.get_tree().change_scene_to_file("res://scenes/main_menu.tscn"), "ghost"))
	_at(f, _text(ui.tr("ENDING_FREE_PLAY_SUB"), UITheme.body_font(400), 15, UITheme.MUTED, 540), Vector2(952, 720))
	keep.grab_focus.call_deferred()


# ------------------------------------------------------------------ building blocks (as tests/ui_mockups.gd)
static func _skin(name: String, slice: int, margin := 18.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/skin/%s.png" % name)
	s.set_texture_margin_all(slice)
	s.set_content_margin_all(margin)
	return s


static func _panel(parent: Control, skin: String, rect: Rect2, tilt := 0.0, slice := 40, margin := 22.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _skin(skin, slice, margin))
	p.position = rect.position
	p.size = rect.size
	p.custom_minimum_size = rect.size
	p.pivot_offset = rect.size / 2.0
	p.rotation_degrees = tilt
	parent.add_child(p)
	return p


static func _pic(path: String) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return t


static func _text(t: String, font: Font, size: int, color: Color, wrap := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size.x = wrap
	return l


static func _at(parent: Control, c: Control, pos: Vector2, tilt := 0.0) -> Control:
	parent.add_child(c)
	c.position = pos
	c.rotation_degrees = tilt
	return c


static func _tag(t: String, color: Color, skin: String, size: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _skin(skin, 12, 8.0))
	p.add_child(_text(t.to_upper(), UITheme.heading_font(), size, color))
	return p

