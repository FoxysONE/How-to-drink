class_name UITheme
## How to Drink design system (docs/UI_DESIGN_SYSTEM.md): tokens + reusable components.
## Sober dark-ink base, cream text, one gold accent; western flavour only in the display face (Rye),
## the slab headings (Bitter) and thin brass hairlines. Every screen builds from these helpers.

# ---------------------------------------------------------------- colour tokens
const INK := Color("1d1916")          ## deepest background (shades, HUD panels)
const SURFACE := Color("27211d")      ## modal / card background
const SURFACE_HI := Color("342c26")   ## raised rows, hovered rows
const SURFACE_LO := Color("1a1613")   ## inset (inputs, tracks)
const LINE := Color(0.94, 0.89, 0.78, 0.12) ## hairlines, separators
const BRASS := Color("b8924a")        ## western accent: panel rims
const CREAM := Color("f1e6cf")        ## primary text
const MUTED := Color(0.94, 0.89, 0.78, 0.66)
const FAINT := Color(0.94, 0.89, 0.78, 0.42)
const GOLD := Color("e6b84c")         ## primary accent (money, primary actions, focus)
const GOLD_HI := Color("f3cd6a")
const GOLD_LO := Color("b8892e")
const SAGE := Color("94b583")         ## success / open
const BRICK := Color("d4694c")        ## danger / errors
const SKY := Color("8fb6cc")          ## information
const AMBER := Color("e8b38a")        ## warning / closed

# legacy aliases (older call sites)
const CHARCOAL := SURFACE
const WOOD := Color("6b4226")
const WOOD_LIGHT := Color("9c6b3f")
const WOOD_DARK := Color("4a2c1a")

# ---------------------------------------------------------------- type scale (px at UI scale 1)
const FS_CAPTION := 13
const FS_SMALL := 15
const FS_BODY := 18
const FS_LEAD := 20
const FS_H3 := 22
const FS_H2 := 28
const FS_H1 := 38
const FS_DISPLAY := 52

# ---------------------------------------------------------------- spacing, radii, motion
const SP_XS := 4
const SP_S := 8
const SP_M := 12
const SP_L := 16
const SP_XL := 24
const SP_XXL := 32
const R_S := 4
const R_M := 8
const R_L := 12
const T_FAST := 0.12
const T_BASE := 0.18
const T_SLOW := 0.3

static var _theme: Theme
static var _fonts := {}


# ---------------------------------------------------------------- fonts
static func title_font() -> Font:
	return _font("res://assets/fonts/Rye-Regular.ttf", 0)


## Slab serif for headings and numbers (Bitter, weight 600).
static func heading_font() -> Font:
	return _font("res://assets/fonts/Bitter-Variable.ttf", 600)


static func body_font(weight := 400) -> Font:
	return _font("res://assets/fonts/SourceSans3-Variable.ttf", weight)


static func _font(path: String, weight: int) -> Font:
	var key := "%s@%d" % [path, weight]
	if not _fonts.has(key):
		var base: FontFile = load(path)
		if weight == 0:
			_fonts[key] = base
		else:
			var fv := FontVariation.new()
			fv.base_font = base
			fv.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("weight"): weight}
			_fonts[key] = fv
	return _fonts[key]


# ---------------------------------------------------------------- style boxes
static func _box(bg: Color, border := Color.TRANSPARENT, radius := R_M, margin := 16.0, border_w := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w if border.a > 0 else 0)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(margin)
	s.anti_aliasing = true
	return s


static func _panel_box(bg: Color, rim: Color, radius: int, margin: float, shadow := 18) -> StyleBoxFlat:
	var s := _box(bg, rim, radius, margin)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = shadow
	s.shadow_offset = Vector2(0, 6)
	return s


static func _button_boxes(t: Theme, type: String, normal: Color, hover: Color, pressed: Color, border := Color.TRANSPARENT, h_margin := 20.0) -> void:
	var states := {"normal": normal, "hover": hover, "pressed": pressed, "disabled": Color(normal, normal.a * 0.35), "focus": Color.TRANSPARENT}
	for st: String in states:
		var b := _box(states[st], border if st != "focus" else GOLD, R_M, 10.0, 1 if st != "focus" else 2)
		if st == "focus":
			b.set_expand_margin_all(3)
			b.border_color = GOLD
			b.set_border_width_all(2)
		b.content_margin_left = h_margin
		b.content_margin_right = h_margin
		t.set_stylebox(st, type, b)


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = FS_BODY
	# panels
	var panel := _panel_box(Color(SURFACE, 0.97), Color(BRASS, 0.55), R_L, 28.0)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", _box(SURFACE_HI, Color.TRANSPARENT, R_M, 14.0))
	t.set_type_variation("HudPanel", "PanelContainer")
	t.set_stylebox("panel", "HudPanel", _box(Color(INK, 0.78), LINE, R_L, 14.0))
	t.set_type_variation("Toast", "PanelContainer")
	var toast := _panel_box(Color(INK, 0.94), LINE, R_M, 12.0, 10)
	toast.border_width_left = 4
	toast.border_color = GOLD
	t.set_stylebox("panel", "Toast", toast)
	t.set_type_variation("Chip", "PanelContainer")
	var chip := _box(Color(CREAM, 0.08), Color.TRANSPARENT, 20, 4.0)
	chip.content_margin_left = 10
	chip.content_margin_right = 10
	t.set_stylebox("panel", "Chip", chip)
	t.set_type_variation("KeyCap", "PanelContainer")
	var key := _box(Color(CREAM, 0.92), Color.TRANSPARENT, R_S, 2.0)
	key.content_margin_left = 7
	key.content_margin_right = 7
	key.border_width_bottom = 3
	key.border_color = Color(0.55, 0.48, 0.38)
	t.set_stylebox("panel", "KeyCap", key)
	t.set_type_variation("Row", "PanelContainer")
	t.set_stylebox("panel", "Row", _box(Color(CREAM, 0.035), Color.TRANSPARENT, R_M, 10.0))
	# buttons: secondary (default), primary, ghost, danger, tab
	_button_boxes(t, "Button", SURFACE_HI, Color("43392f"), SURFACE_LO, LINE)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_disabled_color", "Button", FAINT)
	t.set_font("font", "Button", body_font(600))
	t.set_type_variation("PrimaryButton", "Button")
	_button_boxes(t, "PrimaryButton", GOLD, GOLD_HI, GOLD_LO)
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		t.set_color(c, "PrimaryButton", Color("231a10"))
	t.set_color("font_disabled_color", "PrimaryButton", Color(INK, 0.6))
	t.set_type_variation("GhostButton", "Button")
	_button_boxes(t, "GhostButton", Color.TRANSPARENT, Color(CREAM, 0.07), Color(CREAM, 0.12), Color.TRANSPARENT, 12.0)
	t.set_color("font_color", "GhostButton", MUTED)
	t.set_type_variation("DangerButton", "Button")
	_button_boxes(t, "DangerButton", Color(BRICK, 0.18), Color(BRICK, 0.32), Color(BRICK, 0.45), Color(BRICK, 0.6))
	t.set_type_variation("TabButton", "Button")
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var b := _box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 8.0)
		b.content_margin_left = 14
		b.content_margin_right = 14
		b.border_width_bottom = 3
		b.border_color = {"normal": Color.TRANSPARENT, "hover": Color(CREAM, 0.25), "pressed": GOLD, "disabled": GOLD, "focus": Color.TRANSPARENT}[st]
		if st == "focus": # keyboard / pad focus: a soft plate, never mistaken for the open tab's gold underline
			b.bg_color = Color(CREAM, 0.08)
			b.set_corner_radius_all(R_S)
		t.set_stylebox(st, "TabButton", b)
	t.set_color("font_color", "TabButton", MUTED)
	t.set_color("font_disabled_color", "TabButton", GOLD) # the current tab is disabled (already open)
	t.set_color("font_hover_color", "TabButton", CREAM)
	t.set_color("font_focus_color", "TabButton", CREAM)
	# other controls
	for c: String in ["OptionButton", "CheckBox", "CheckButton"]:
		t.set_color("font_color", c, CREAM)
	_button_boxes(t, "OptionButton", SURFACE_LO, SURFACE_HI, SURFACE_LO, LINE, 14.0)
	t.set_color("font_color", "Label", CREAM)
	for st: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: # do not inherit Button plates
		t.set_stylebox(st, "CheckBox", StyleBoxEmpty.new() if st != "focus" else _box(Color.TRANSPARENT, GOLD, R_S, 2.0, 2))
	t.set_stylebox("slider", "HSlider", _box(SURFACE_LO, LINE, R_S, 3.0))
	t.set_stylebox("grabber_area", "HSlider", _box(GOLD, Color.TRANSPARENT, R_S, 3.0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD_HI, Color.TRANSPARENT, R_S, 3.0))
	t.set_stylebox("background", "ProgressBar", _box(Color(0, 0, 0, 0.4), Color.TRANSPARENT, R_S, 0.0))
	t.set_stylebox("fill", "ProgressBar", _box(GOLD, Color.TRANSPARENT, R_S, 0.0))
	var sep := StyleBoxLine.new()
	sep.color = LINE
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", SP_M)
	t.set_stylebox("panel", "TooltipPanel", _box(INK, LINE, R_S, 8.0))
	# scrollbars: thin, quiet
	t.set_stylebox("scroll", "VScrollBar", _box(Color(CREAM, 0.05), Color.TRANSPARENT, 3, 0.0))
	for g: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(g, "VScrollBar", _box(Color(CREAM, 0.25 if g == "grabber" else 0.4), Color.TRANSPARENT, 3, 3.0))
	_theme = t
	return t


# ---------------------------------------------------------------- text components
## Screen / modal title in the western display face. Use once per screen.
static func title(text: String, size := FS_H1) -> Label:
	var l := label(text, size, GOLD)
	l.add_theme_font_override("font", title_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Section heading (slab serif).
static func heading(text: String, size := FS_H3, color := CREAM) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", heading_font())
	return l


## Small uppercase label above a group ("OBJECTIFS DU JOUR").
static func overline(text: String, color := FAINT) -> Label:
	var l := label(text.to_upper(), FS_CAPTION, color)
	l.add_theme_font_override("font", body_font(700))
	return l


static func label(text: String, size := FS_BODY, color := CREAM) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func muted(text: String, size := FS_SMALL) -> Label:
	var l := label(text, size, MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	return l


## Empty state: a calm centred line instead of a blank list.
static func empty_state(text: String) -> Label:
	var l := muted(text, FS_BODY)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.y = 80
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


# ---------------------------------------------------------------- interactive components
## variant: "secondary" (default), "primary", "ghost", "danger".
static func button(text: String, cb: Callable, variant := "secondary") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 46)
	match variant:
		"primary": b.theme_type_variation = &"PrimaryButton"
		"ghost": b.theme_type_variation = &"GhostButton"
		"danger": b.theme_type_variation = &"DangerButton"
	b.pressed.connect(func() -> void:
		Game.sfx("ui_click", null, -6.0)
		cb.call())
	b.mouse_entered.connect(func() -> void: _hover(b, true))
	b.mouse_exited.connect(func() -> void: _hover(b, false))
	return b


## Two-step button for destructive actions: the first press asks ("Sure? Press again"), the second acts.
## The question reverts after 3 s. No modal-on-modal, works with mouse, keyboard and pad.
static func confirm_button(text: String, cb: Callable, variant := "danger") -> Button:
	var ref := [null, false] # [button, armed]: lambdas capture locals by value, so share state through an array
	var b := button(text, func() -> void:
		var me: Button = ref[0]
		if ref[1]:
			cb.call()
			return
		ref[1] = true
		me.text = TranslationServer.translate("UI_CONFIRM_AGAIN")
		me.get_tree().create_timer(3.0, true).timeout.connect(func() -> void:
			if is_instance_valid(me):
				ref[1] = false
				me.text = text), variant)
	ref[0] = b
	return b


static func _hover(b: Button, on: bool) -> void:
	if not is_instance_valid(b) or b.disabled or not b.is_inside_tree():
		return
	b.pivot_offset = b.size / 2.0
	b.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(b, "scale", Vector2.ONE * (1.02 if on else 1.0), T_FAST)


## Underlined tab strip; the open tab is shown in gold (and is not clickable).
static func tabs(items: Array, labels: Array, current: String, cb: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SP_XS)
	for i in items.size():
		var id: String = items[i]
		var b := Button.new()
		b.text = labels[i]
		b.theme_type_variation = &"TabButton"
		b.disabled = id == current
		b.pressed.connect(func() -> void:
			Game.sfx("ui_click", null, -8.0)
			cb.call(id))
		row.add_child(b)
	return row


## Rounded pill with a short status text ("OUVERT", "Rare", "x3").
static func chip(text: String, color := CREAM) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = &"Chip"
	var sb := (get_theme().get_stylebox("panel", "Chip") as StyleBoxFlat).duplicate() as StyleBoxFlat
	sb.bg_color = Color(color, 0.16)
	p.add_theme_stylebox_override("panel", sb)
	var l := label(text, FS_CAPTION, color)
	l.add_theme_font_override("font", body_font(700))
	p.add_child(l)
	return p


## Key hint like a physical key cap: [E]. `text` is the key label from Settings.key_label().
static func keycap(text: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = &"KeyCap"
	var l := label(text, FS_SMALL, INK)
	l.add_theme_font_override("font", body_font(700))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p


## A keycap followed by its action ("[Echap] Fermer").
static func hint(key: String, action: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", SP_S)
	h.add_child(keycap(key))
	var l := label(action, FS_SMALL, MUTED)
	h.add_child(l)
	return h


static func icon(path: String, px: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path) if ResourceLoader.exists(path) else null
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(px, px)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# ---------------------------------------------------------------- modal shell
## Short natural entrance for a modal: the panel eases up from 96 % and the shade fades in.
static func pop_in(root: Control, shade: Control) -> void:
	shade.modulate.a = 0.0
	var panel := root.get_child(root.get_child_count() - 1).get_child(0) as Control
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.97, 0.97)
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size / 2.0)
	var tw := root.create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(shade, "modulate:a", 1.0, T_FAST)
	tw.tween_property(panel, "modulate:a", 1.0, T_FAST)
	tw.tween_property(panel, "scale", Vector2.ONE, T_BASE)


## A centered modal panel with a VBox to fill.
static func centered_panel(parent: Control, min_width := 480) -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = min_width
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", SP_M)
	panel.add_child(box)
	return box


## Modal header: display title on the left, optional subtitle, and a ghost close button on the right.
static func header(box: VBoxContainer, text: String, subtitle := "", on_close := Callable()) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", SP_L)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	var t := title(text, FS_H2)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(t)
	if subtitle != "":
		col.add_child(muted(subtitle))
	row.add_child(col)
	if on_close.is_valid():
		var x := button("X", on_close, "ghost")
		x.custom_minimum_size = Vector2(44, 44)
		x.tooltip_text = TranslationServer.translate("SHOP_CLOSE")
		x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(x)
	box.add_child(row)
	return row


# ---------------------------------------------------------------- loading screen
## Full-screen card shown while the town is built (the build is synchronous, so the card is drawn
## first, then the scene changes). Painted V12 illustration, logo, a tip and a pulsing caption.
static func loading_screen(parent: Node) -> Control:
	var layer := CanvasLayer.new()
	layer.layer = 50
	parent.add_child(layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = get_theme()
	layer.add_child(root)
	var art := TextureRect.new()
	art.texture = load("res://assets/ui/illustrations/saloon_night.png")
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(art)
	var shade := ColorRect.new()
	shade.color = Color(INK, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var card := PanelContainer.new()
	card.theme_type_variation = &"HudPanel"
	card.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	card.offset_top = -48
	card.offset_bottom = -48
	card.custom_minimum_size.x = 640
	root.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", SP_S)
	card.add_child(v)
	var cap := overline(TranslationServer.translate("LOAD_TITLE"), GOLD)
	v.add_child(cap)
	var tip := label(TranslationServer.translate("LOAD_TIP_%d" % (1 + randi() % 5)), FS_BODY)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD
	v.add_child(tip)
	var tw := cap.create_tween().set_loops()
	tw.tween_property(cap, "modulate:a", 0.4, 0.6)
	tw.tween_property(cap, "modulate:a", 1.0, 0.6)
	return root
