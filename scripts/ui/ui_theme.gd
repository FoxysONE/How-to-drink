class_name UITheme
## Shared UI look (see ART_DIRECTION.md §UI): charcoal panels, gold hairline, cream text.

const CHARCOAL := Color("2b2724")
const CREAM := Color("efe3c8")
const GOLD := Color("e0b54a")
const WOOD := Color("6b4226")
const WOOD_LIGHT := Color("9c6b3f")
const WOOD_DARK := Color("4a2c1a")
const BRICK := Color("a4452c")
const SAGE := Color("8fa37e")

static var _theme: Theme
static var _title_font: Font


static func title_font() -> Font:
	if _title_font == null:
		_title_font = load("res://assets/fonts/Rye-Regular.ttf")
	return _title_font


static func _box(bg: Color, border := Color.TRANSPARENT, radius := 8, margin := 16.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2 if border.a > 0 else 0)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	return s


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 20
	var panel := _box(Color(CHARCOAL, 0.93), Color(GOLD, 0.8), 10, 22.0)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var c: Color = {"normal": WOOD, "hover": WOOD_LIGHT, "pressed": WOOD_DARK,
			"disabled": Color(WOOD_DARK, 0.5), "focus": Color(0, 0, 0, 0)}[state]
		var b := _box(c, GOLD if state == "focus" else Color.TRANSPARENT, 6, 10.0)
		b.content_margin_left = 18
		b.content_margin_right = 18
		t.set_stylebox(state, "Button", b)
		t.set_stylebox(state, "OptionButton", b)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", Color(CREAM, 0.4))
	t.set_color("font_color", "OptionButton", CREAM)
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_color", "CheckBox", CREAM)
	t.set_stylebox("slider", "HSlider", _box(WOOD_DARK, Color.TRANSPARENT, 4, 4.0))
	t.set_stylebox("grabber_area", "HSlider", _box(GOLD, Color.TRANSPARENT, 4, 4.0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(Color.WHITE, Color.TRANSPARENT, 4, 4.0))
	t.set_stylebox("background", "ProgressBar", _box(Color(0, 0, 0, 0.4), Color.TRANSPARENT, 4, 0.0))
	t.set_stylebox("fill", "ProgressBar", _box(GOLD, Color.TRANSPARENT, 4, 0.0))
	t.set_stylebox("separator", "HSeparator", _box(Color(GOLD, 0.35), Color.TRANSPARENT, 0, 0.0))
	_theme = t
	return t


static func title(text: String, size := 44) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", title_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", GOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func label(text: String, size := 20, color := CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 48)
	b.pressed.connect(func() -> void:
		Game.sfx("ui_click", null, -6.0)
		cb.call())
	return b


## A centered, modal panel with a VBox to fill.
## Short natural entrance for a modal: the panel eases up from 96 % and the shade fades in.
static func pop_in(root: Control, shade: Control) -> void:
	shade.modulate.a = 0.0
	var panel := root.get_child(root.get_child_count() - 1).get_child(0) as Control
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.96, 0.96)
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size / 2.0)
	var tw := root.create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(shade, "modulate:a", 1.0, 0.15)
	tw.tween_property(panel, "modulate:a", 1.0, 0.15)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18)


static func centered_panel(parent: Control, min_width := 480) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = min_width
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	return box
