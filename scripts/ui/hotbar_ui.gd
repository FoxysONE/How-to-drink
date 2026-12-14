class_name HotbarUI
extends HBoxContainer
## The hotbar strip at the bottom centre of the HUD (owner playtest B8): six slots with their key (1-6), a drink's
## icon or the tool's name, the tray's glass count; the slot in hand gets a gold halo. Reads Hotbar.slots().
## Each slot is the owner's parchment medallion (assets/ui/skin/hotbar_slot*.png, tools/textures/make_hotbar_slot.py),
## so its text is dark ink rather than the HUD's cream.

const SLOT := Vector2(84, 84)
const TEXT := Color("3a2416")      ## ink on parchment
const TEXT_ON := Color("7a2a17")   ## the slot in hand: oxblood ink
const MARGIN := 15.0               ## inside the medallion's printed frame

var _box := _skin("hotbar_slot")
var _box_on := _skin("hotbar_slot_on")

var hotbar: Hotbar
var _cells: Array[PanelContainer] = []
var _last_sel := -1


func _init(h: Hotbar) -> void:
	hotbar = h


func _ready() -> void:
	name = "Hotbar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", UITheme.SP_S)
	var w := Hotbar.SLOTS * SLOT.x + (Hotbar.SLOTS - 1) * UITheme.SP_S
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 1.0
	anchor_bottom = 1.0
	offset_left = -w * 0.5
	offset_right = w * 0.5
	offset_top = -UITheme.SP_L - SLOT.y
	offset_bottom = -UITheme.SP_L
	for i in Hotbar.SLOTS:
		var cell := PanelContainer.new()
		cell.custom_minimum_size = SLOT
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stack := Control.new()
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(stack)
		var key := UITheme.label("", UITheme.FS_CAPTION, UITheme.CREAM) # on the medallion's dark rim: inked outline
		key.add_theme_font_override("font", UITheme.body_font(700))
		_outline(key)
		key.position = Vector2(-9, -12)
		stack.add_child(key)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.offset_top = -2
		icon.offset_bottom = 2
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(icon)
		var text := UITheme.label("", UITheme.FS_CAPTION - 1, TEXT)
		text.add_theme_font_override("font", UITheme.body_font(600))
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		text.clip_text = true
		text.set_anchors_preset(Control.PRESET_FULL_RECT)
		text.offset_left = -3
		text.offset_right = 3
		text.offset_bottom = 3
		stack.add_child(text)
		var count := UITheme.label("", UITheme.FS_CAPTION, UITheme.GOLD_HI)
		count.add_theme_font_override("font", UITheme.body_font(700))
		_outline(count)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		count.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		count.position = Vector2(-18, -12)
		count.size = Vector2(28, 18)
		stack.add_child(count)
		add_child(cell)
		_cells.append(cell)
	hotbar.changed.connect(refresh)
	hotbar.player.held_changed.connect(func(_i: String) -> void: refresh())
	refresh()


func refresh() -> void:
	if hotbar == null or not is_instance_valid(hotbar.player):
		return
	var slots := hotbar.slots()
	for i in _cells.size():
		var s: Dictionary = slots[i]
		var cell := _cells[i]
		var on := i == hotbar.selected
		var empty := String(s.id) == "" and i > 0
		cell.add_theme_stylebox_override("panel", _box_on if on else _box)
		cell.modulate = Color(1, 1, 1, 0.55 if empty else 1.0)
		cell.self_modulate = Color.WHITE if on else Color(0.86, 0.82, 0.78)
		var stack := cell.get_child(0)
		(stack.get_child(0) as Label).text = String(s.key)
		var icon := stack.get_child(1) as TextureRect
		icon.texture = Icons.tex(String(s.icon)) if String(s.icon) != "" else null
		var text := stack.get_child(2) as Label
		text.text = "" if icon.texture else String(s.label) # the icon says it (the HUD's "In hand" line names it)
		text.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM if icon.texture else VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", UITheme.FS_CAPTION - (3 if icon.texture and text.text.length() > 9 else 1))
		text.add_theme_color_override("font_color", TEXT_ON if on else TEXT)
		(stack.get_child(3) as Label).text = "x%d" % s.count if int(s.count) > 0 else ""
		if on and _last_sel != i and is_inside_tree(): # a small pop on the newly selected slot
			cell.pivot_offset = SLOT * 0.5
			var tw := cell.create_tween()
			tw.tween_property(cell, "scale", Vector2(1.08, 1.08), 0.06)
			tw.tween_property(cell, "scale", Vector2.ONE, 0.12)
	_last_sel = hotbar.selected


## The medallion stretched whole over the slot (no 9-slice: it is a round badge, not a plank).
static func _skin(name: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/ui/skin/%s.png" % name)
	sb.set_content_margin_all(MARGIN)
	return sb


static func _outline(l: Label) -> void:
	l.add_theme_color_override("font_outline_color", UITheme.INK)
	l.add_theme_constant_override("outline_size", 5)
