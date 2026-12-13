class_name UITheme
## How to Drink design system: tokens + reusable components. RAW WESTERN direction (Figma mockups,
## docs/ui_figma/): hand-cut wood planks and paper scraps (assets/ui/skin, tools/ui/generate_ui_skin.py),
## cream slab type (Bitter), hard shadows, no rounded corners. Every screen builds from these helpers.

# ---------------------------------------------------------------- colour tokens
# RAW WESTERN palette (Figma "How to Drink - UI RAW WESTERN", docs/ui_figma/): earthy, desaturated.
const INK := Color("2b1d16")          ## deepest background (shades), outlines, hard shadows
const SURFACE := Color("4b3024")      ## dark plank
const SURFACE_HI := Color("76503a")   ## plank
const SURFACE_LO := Color("2b1d16")   ## inset (inputs, tracks)
const LINE := Color(0.95, 0.9, 0.81, 0.16) ## hairlines, separators
const BRASS := Color("c29a4b")        ## money, sparing accents
const CREAM := Color("f2e6cf")        ## primary text on wood
const MUTED := Color(0.95, 0.9, 0.81, 0.72)
const FAINT := Color(0.95, 0.9, 0.81, 0.46)
const GOLD := Color("dcb465")         ## primary accent (titles, money, focus)
const GOLD_HI := Color("ecca82")
const GOLD_LO := Color("a8843e")
const SAGE := Color("a3ad7c")         ## success / open (olive, lifted for text on wood)
const BRICK := Color("cf6a50")        ## danger / errors (earth red, lifted for text on wood)
const SKY := Color("9aa8b4")          ## information (dust blue)
const AMBER := Color("dba878")        ## warning / closed
const PAPER := Color("d8c29b")        ## paper scraps (key caps, open tab, tooltips)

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
## Chunky slab for titles and big numbers (Bitter Black).
static func title_font() -> Font:
	return _font("res://assets/fonts/Bitter-Variable.ttf", 900)


## Slab serif for headings and numbers (Bitter, weight 600).
static func heading_font() -> Font:
	return _font("res://assets/fonts/Bitter-Variable.ttf", 700)


static func body_font(weight := 400) -> Font:
	return _font("res://assets/fonts/Bitter-Variable.ttf", weight + 100)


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


## Hand-cut plank / paper 9-slice from assets/ui/skin (tools/ui/generate_ui_skin.py).
## `shadow` is the baked hard shadow at the bottom of the texture, kept out of the content area.
static func _tex(name: String, slice: int, margin := 14.0, h_margin := -1.0, shadow := 4) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/skin/%s.png" % name)
	s.set_texture_margin_all(slice)
	s.set_content_margin_all(margin)
	if h_margin >= 0.0:
		s.content_margin_left = h_margin
		s.content_margin_right = h_margin
	s.content_margin_bottom = margin + shadow
	return s


## Keyboard / pad focus: a hard gold rule under the plank (RAW WESTERN: no glow, no generic outline box).
static func _focus_box() -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color.TRANSPARENT
	b.border_color = GOLD
	b.border_width_bottom = 3
	b.expand_margin_bottom = 5.0
	b.expand_margin_left = -6.0
	b.expand_margin_right = -6.0
	return b


## Normal / hover / pressed plank textures for one button type (`base` = skin name prefix).
static func _tex_buttons(t: Theme, type: String, base: String, h_margin := 22.0) -> void:
	var normal := _tex(base, 20, 9.0, h_margin)
	t.set_stylebox("normal", type, normal)
	var has := func(suffix: String) -> bool: return ResourceLoader.exists("res://assets/ui/skin/%s_%s.png" % [base, suffix])
	t.set_stylebox("hover", type, _tex(base + "_hover", 20, 9.0, h_margin) if has.call("hover") else normal)
	var pressed := _tex(base + "_pressed", 20, 9.0, h_margin, 2) if has.call("pressed") else normal.duplicate() as StyleBoxTexture
	pressed.content_margin_top = 11.0 # the plank sinks into its shadow
	t.set_stylebox("pressed", type, pressed)
	var dis := normal.duplicate() as StyleBoxTexture
	dis.modulate_color = Color(1, 1, 1, 0.4)
	t.set_stylebox("disabled", type, dis)
	t.set_stylebox("focus", type, _focus_box())


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = FS_BODY
	# panels: hand-cut planks
	t.set_stylebox("panel", "PanelContainer", _tex("panel", 40, 30.0, -1.0, 6))
	t.set_stylebox("panel", "Panel", _tex("panel", 40, 30.0, -1.0, 6))
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", _tex("card", 20, 14.0))
	t.set_type_variation("HudPanel", "PanelContainer")
	t.set_stylebox("panel", "HudPanel", _tex("hud", 22, 14.0))
	t.set_type_variation("Toast", "PanelContainer")
	t.set_stylebox("panel", "Toast", _tex("toast", 24, 13.0, 18.0))
	t.set_type_variation("Chip", "PanelContainer")
	var chip := _box(Color(CREAM, 0.08), Color.TRANSPARENT, 0, 4.0) # flat tag; callers recolour bg_color
	chip.content_margin_left = 10
	chip.content_margin_right = 10
	chip.shadow_color = Color(INK, 0.55)
	chip.shadow_size = 1
	chip.shadow_offset = Vector2(0, 2)
	chip.skew = Vector2(-0.06, 0)
	t.set_stylebox("panel", "Chip", chip)
	t.set_type_variation("KeyCap", "PanelContainer")
	t.set_stylebox("panel", "KeyCap", _tex("keycap", 12, 3.0, 8.0, 3))
	t.set_type_variation("Row", "PanelContainer")
	t.set_stylebox("panel", "Row", _tex("row", 16, 10.0, -1.0, 0))
	# buttons: secondary (wood plank, default), primary (earth red), ghost, danger, tab
	_tex_buttons(t, "Button", "btn")
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD_HI)
	t.set_color("font_disabled_color", "Button", FAINT)
	t.set_color("font_outline_color", "Button", Color(INK, 0.55))
	t.set_constant("outline_size", "Button", 3)
	t.set_font("font", "Button", heading_font())
	t.set_type_variation("PrimaryButton", "Button")
	_tex_buttons(t, "PrimaryButton", "btn_primary")
	for c: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		t.set_color(c, "PrimaryButton", CREAM)
	t.set_color("font_disabled_color", "PrimaryButton", Color(CREAM, 0.5))
	t.set_type_variation("GhostButton", "Button")
	_button_boxes(t, "GhostButton", Color.TRANSPARENT, Color(CREAM, 0.08), Color(CREAM, 0.14), Color.TRANSPARENT, 12.0)
	t.set_color("font_color", "GhostButton", MUTED)
	t.set_constant("outline_size", "GhostButton", 0)
	t.set_type_variation("DangerButton", "Button")
	_tex_buttons(t, "DangerButton", "btn_danger")
	t.set_type_variation("TabButton", "Button")
	for st: String in ["normal", "hover", "pressed", "focus"]:
		var b := _box(Color.TRANSPARENT, Color.TRANSPARENT, 0, 8.0)
		b.content_margin_left = 14
		b.content_margin_right = 14
		if st == "hover" or st == "focus": # keyboard / pad focus: a dark plate, never mistaken for the open tab
			b.bg_color = Color(INK, 0.45)
		t.set_stylebox(st, "TabButton", b)
	t.set_stylebox("disabled", "TabButton", _tex("tab_on", 14, 8.0, 16.0, 3)) # the open tab is a paper tag
	t.set_color("font_color", "TabButton", Color("c9a77a"))
	t.set_color("font_disabled_color", "TabButton", INK) # the current tab is disabled (already open)
	t.set_color("font_hover_color", "TabButton", CREAM)
	t.set_color("font_focus_color", "TabButton", CREAM)
	t.set_constant("outline_size", "TabButton", 0)
	# other controls
	for c: String in ["OptionButton", "CheckBox", "CheckButton"]:
		t.set_color("font_color", c, CREAM)
	_tex_buttons(t, "OptionButton", "btn_input", 14.0)
	t.set_color("font_color", "Label", CREAM)
	for st: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: # do not inherit Button plates
		t.set_stylebox(st, "CheckBox", StyleBoxEmpty.new() if st != "focus" else _box(Color.TRANSPARENT, CREAM, 0, 2.0, 2))
	t.set_stylebox("slider", "HSlider", _tex("track", 8, 4.0, -1.0, 2))
	t.set_stylebox("grabber_area", "HSlider", _tex("fill", 7, 3.0, -1.0, 0))
	t.set_stylebox("grabber_area_highlight", "HSlider", _tex("fill", 7, 3.0, -1.0, 0))
	var knob: Texture2D = load("res://assets/ui/skin/grabber.png")
	for ic: String in ["grabber", "grabber_highlight"]:
		t.set_icon(ic, "HSlider", knob)
	t.set_stylebox("background", "ProgressBar", _tex("track", 8, 0.0, -1.0, 2))
	t.set_stylebox("fill", "ProgressBar", _tex("fill", 7, 0.0, -1.0, 0))
	var sep := StyleBoxLine.new()
	sep.color = Color(INK, 0.55)
	sep.thickness = 2
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", SP_M)
	t.set_stylebox("panel", "TooltipPanel", _tex("paper", 20, 8.0, 12.0))
	t.set_color("font_color", "TooltipLabel", INK)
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
