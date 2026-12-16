class_name InventoryPanel
## The owner's inventory (Services "inventory", redone 2026-12-16: it was one long list): a tab per kind of goods, a
## shelf of square slots on parchment with their count, and on the right the selected piece: what it is, what it is
## worth, its recipe or its uses. It only shows what Game holds; nothing is changed here.

const WIDTH := 1120
const COLS := 5
const ROWS := 4
const SLOT := Vector2(116, 116)
const TABS := ["drinks", "pantry", "glass", "gear", "papers", "curios"]
const PLATE := Color("d8c29b")       ## parchment of a filled slot
const INK_TEXT := Color("3a2416")
const RARITY := {"common": Color("cbb994"), "rare": Color("8fb0bf"), "epic": Color("b394c4"), "legendary": Color("e6b84c")}
const TAP := -1 ## count of a drink on tap: never runs out

static var _tab := "drinks" ## kept between openings
static var _sel := {}       ## tab -> selected id


static func build(_ui: GameUI, box: VBoxContainer, again: Callable, tab := "") -> void:
	if tab in TABS:
		_tab = tab
	Services._header(box, "INV_TITLE")
	var all := {}
	var labels := []
	for t: String in TABS:
		all[t] = entries(t)
		var owned: int = all[t].filter(func(e: Dictionary) -> bool: return e.count != 0).size()
		labels.append("%s  %d" % [Services._t("INV_TAB_" + t.to_upper()), owned])
	box.add_child(UITheme.tabs(TABS, labels, _tab, func(t: String) -> void: again.call(t)))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", UITheme.SP_L)
	box.add_child(body)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(COLS * SLOT.x + (COLS - 1) * UITheme.SP_S + 14, ROWS * SLOT.y + (ROWS - 1) * UITheme.SP_S)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	var grid := GridContainer.new()
	grid.name = "Slots"
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", UITheme.SP_S)
	grid.add_theme_constant_override("v_separation", UITheme.SP_S)
	sc.add_child(grid)
	var detail := PanelContainer.new()
	detail.name = "Detail"
	detail.theme_type_variation = &"Row"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	var list: Array = all[_tab]
	var slots := {}
	var show := func(e: Dictionary) -> void:
		_sel[_tab] = e.id
		for id: String in slots:
			_style(slots[id], id == e.id)
		_detail(detail, e)
	for e: Dictionary in list:
		var s := _slot(e)
		s.pressed.connect(func() -> void:
			if _sel.get(_tab, "") != e.id:
				Game.sfx("ui_click", null, -8.0)
				show.call(e))
		s.focus_entered.connect(func() -> void: show.call(e)) # keyboard and pad: the card follows the focus
		grid.add_child(s)
		slots[e.id] = s
	for i in maxi(0, COLS * ROWS - list.size()) if list.size() <= COLS * ROWS else posmod(-list.size(), COLS):
		grid.add_child(_empty_slot())
	if list.is_empty():
		_nothing(detail)
		return
	var first: Dictionary = list[0]
	for e: Dictionary in list:
		if e.id == _sel.get(_tab, ""):
			first = e
	show.call(first)
	slots[first.id].grab_focus.call_deferred()


## What a tab holds: [{id, name, icon, count, kind, rarity, stats: [[label, value]], parts: [[icon, text, ok]],
## parts_title, text}]. count 0 = known but not owned (dimmed), TAP = on tap, 1 = owned once (no badge).
static func entries(tab: String) -> Array:
	var out := []
	match tab:
		"drinks":
			var ids: Array = Catalog.all_ids().filter(func(id: String) -> bool: return Game.DRINKS[id].infinite)
			for id: String in Game.inventory:
				if Game.stock(id) > 0 and not id in ids:
					ids.append(id)
			for p: Dictionary in Game.parcels: # waiting at the station, none on the shelf yet
				if not p.id in ids:
					ids.append(p.id)
			for id: String in ids:
				out.append(_drink(id))
		"pantry":
			for id: String in Game.pantry:
				if int(Game.pantry[id]) > 0:
					out.append(_ingredient(id))
			if Game.weed_wet > 0:
				out.append(_entry("weed_wet", "INV_WEED_WET", "res://assets/ui/items/joint.png", Game.weed_wet, "INV_TAB_PANTRY", "INV_WEED_WET_DESC"))
			if Game.weed > 0:
				out.append(_entry("weed", "INV_WEED", "res://assets/ui/items/joint.png", Game.weed, "INV_TAB_PANTRY", "INV_WEED_DESC"))
		"glass":
			for id: String in Catalog.CONTAINERS:
				var e := _entry(id, "CONT_" + id.to_upper(), Catalog.CONT_ICON % id, int(Game.containers.has(id)), "INV_TAB_GLASS", "")
				e.parts_title = "INV_SERVES"
				e.parts = _drinks_where(func(d: Dictionary) -> bool: return d.container == id)
				if e.count == 0:
					e.stats = [["INV_AT_STORE", "$ %d" % int(Catalog.CONTAINERS[id][1])]]
				out.append(e)
		"gear":
			for id: String in Game.arsenal:
				if int(Game.arsenal[id]) > 0 and GunStock.ITEMS.has(id):
					var e := _entry(id, "GUN_" + id.to_upper(), GunStock.icon(id), int(Game.arsenal[id]), "GUNSMITH_" + String(GunStock.ITEMS[id].kind).to_upper(), "GUN_%s_DESC" % id.to_upper())
					if GunStock.ITEMS[id].has("draw"):
						e.stats = [["", Services._t("GUN_PERK_DRAW") % float(GunStock.ITEMS[id].draw)]]
					out.append(e)
			for id: String in Hotbar.order:
				out.append(_entry(id, String(Hotbar.tools[id].name), Hotbar.item_icon(id), 1, "INV_TOOL", "INV_TOOL_DESC"))
			if Game.gear.get("lasso", false) and not "lasso" in Hotbar.order:
				out.append(_entry("lasso", "ITEM_LASSO", Hotbar.item_icon("lasso"), 1, "INV_TOOL", "INV_TOOL_DESC"))
		"papers":
			for id: String in Game.LICENSES:
				var e := _entry(id, "LICENSE_" + id.to_upper(), "res://assets/ui/decor/sheriff_star.png", int(Game.licenses.has(id)), "INV_LICENSES", "")
				e.parts_title = "INV_ALLOWS"
				e.parts = _drinks_where(func(d: Dictionary) -> bool: return (d.get("unlock", {}) as Dictionary).get("license", "") == id)
				if e.count == 0:
					e.stats = [["INV_AT_SHERIFF", "$ %d" % int(Game.LICENSES[id].price)], ["", Services._t("LICENSE_DESC") % float(Game.LICENSES[id].rep)]]
				out.append(e)
		"curios": # found: its story; missing: where to look
			for id: String in Curios.ITEMS:
				var found: bool = id in Game.curios
				var k := "CURIO_" + id.to_upper()
				var e := _entry(id, k if found else "CURIO_UNKNOWN", "res://assets/ui/items/curio_%s.png" % id, int(found), "INV_TAB_CURIOS", k + ("_DESC" if found else "_CLUE"))
				out.append(e)
	return out


static func _entry(id: String, name_key: String, icon: String, count: int, kind_key: String, text_key: String) -> Dictionary:
	return {"id": id, "name": Services._t(name_key), "icon": icon, "count": count, "kind": Services._t(kind_key), "rarity": "",
		"stats": [], "parts": [], "parts_title": "", "text": Services._t(text_key) if text_key != "" else ""}


static func _drink(id: String) -> Dictionary:
	var d := Catalog.get_drink(id)
	var e := _entry(id, d.name, d.icon, TAP if d.infinite else Game.stock(id), "RARITY_" + String(d.rarity).to_upper(), "")
	e.rarity = String(d.rarity)
	e.stats = [["INV_SELLS", "$ %d" % int(d.sell)], ["INV_GLASS_USED", Services._t("CONT_" + String(d.container).to_upper())]]
	var waiting := 0
	for p: Dictionary in Game.parcels:
		if p.id == id:
			waiting += int(p.qty)
	if waiting > 0:
		e.stats.append(["INV_AT_STATION", "x%d" % waiting])
	if d.infinite:
		e.text = Services._t("INV_TAP_DESC")
	else:
		e.parts_title = "INV_RECIPE"
		for ing: String in d.recipe:
			var have := int(Game.pantry.get(ing, 0))
			e.parts.append([Catalog.ingredient_icon(ing), "%s  %d / %d" % [Services._t("ING_" + ing.to_upper()), have, int(d.recipe[ing])], have >= int(d.recipe[ing])])
	return e


static func _ingredient(id: String) -> Dictionary:
	var e := _entry(id, "ING_" + id.to_upper(), Catalog.ingredient_icon(id), int(Game.pantry[id]), "INV_TAB_PANTRY", "")
	e.parts_title = "INV_USED_IN"
	e.parts = _drinks_where(func(d: Dictionary) -> bool: return d.has("recipe") and (d.recipe as Dictionary).has(id))
	return e


## Up to 6 drinks matching `test`, the ones that can be made today first.
static func _drinks_where(test: Callable) -> Array:
	var open := []
	var locked := []
	for id: String in Catalog.all_ids():
		var d := Catalog.get_drink(id)
		if test.call(d):
			var ok := Catalog.lock_reason(id) == ""
			(open if ok else locked).append([d.icon, Services._t(d.name), ok])
	return (open + locked).slice(0, 6)


static func _slot(e: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Slot_" + String(e.id)
	b.custom_minimum_size = SLOT
	b.tooltip_text = e.name
	var pic := TextureRect.new()
	pic.texture = Icons.tex(e.icon)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	b.add_child(pic)
	if pic.texture == null: # no picture: its name, in ink
		var l := UITheme.label(e.name, UITheme.FS_SMALL, INK_TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		b.add_child(l)
	if int(e.count) == 0:
		b.modulate = Color(1, 1, 1, 0.45)
	var badge := count_text(int(e.count))
	if badge != "":
		var tag := PanelContainer.new()
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := UITheme._box(UITheme.INK, Color.TRANSPARENT, UITheme.R_S, 0.0, 0)
		sb.content_margin_left = 7
		sb.content_margin_right = 7
		tag.add_theme_stylebox_override("panel", sb)
		var n := UITheme.label(badge, UITheme.FS_SMALL, UITheme.GOLD_HI)
		n.add_theme_font_override("font", UITheme.body_font(700))
		tag.add_child(n)
		tag.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		tag.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		tag.grow_vertical = Control.GROW_DIRECTION_BEGIN
		tag.offset_right = -7
		tag.offset_bottom = -7
		tag.offset_left = -7
		tag.offset_top = -7
		b.add_child(tag)
	if RARITY.has(e.rarity) and e.rarity != "common": # a ribbon in the corner's colour
		var r := ColorRect.new()
		r.color = RARITY[e.rarity]
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.position = Vector2(10, 8)
		r.size = Vector2(26, 5)
		b.add_child(r)
	return b


static func count_text(n: int) -> String:
	if n == TAP:
		return Services._t("INV_TAP")
	return "x%d" % n if n > 1 else ""


static func _style(b: Button, on: bool) -> void:
	var base := UITheme._box(PLATE if on else PLATE.darkened(0.12), UITheme.GOLD if on else Color(UITheme.INK, 0.7), UITheme.R_M, 6.0, 4 if on else 2)
	var hover := UITheme._box(PLATE.lightened(0.08), UITheme.GOLD if on else UITheme.GOLD_LO, UITheme.R_M, 6.0, 4 if on else 3)
	for st: String in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, base)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("hover_pressed", hover)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new()) # the gold rim already shows it


static func _empty_slot() -> Control:
	var p := Panel.new()
	p.custom_minimum_size = SLOT
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UITheme._box(Color(UITheme.INK, 0.38), Color(UITheme.INK, 0.55), UITheme.R_M, 0.0, 2))
	return p


static func _column(panel: PanelContainer) -> VBoxContainer:
	for c in panel.get_children():
		panel.remove_child(c)
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UITheme.SP_S)
	panel.add_child(v)
	return v


static func _nothing(panel: PanelContainer) -> void:
	var v := _column(panel)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(UITheme.empty_state(Services._t("INV_NONE")))
	var hint := UITheme.muted(Services._t("INV_EMPTY_HINT"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)


static func _detail(panel: PanelContainer, e: Dictionary) -> void:
	var v := _column(panel)
	var plate := PanelContainer.new()
	plate.custom_minimum_size.y = 150
	plate.add_theme_stylebox_override("panel", UITheme._box(PLATE, Color(UITheme.INK, 0.6), UITheme.R_M, 12.0, 2))
	var pic := TextureRect.new()
	pic.texture = Icons.tex(e.icon)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	plate.add_child(pic)
	v.add_child(plate)
	v.add_child(UITheme.overline(e.kind, RARITY.get(e.rarity, UITheme.GOLD)))
	var name := UITheme.heading(e.name, UITheme.FS_H2)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(name)
	var stats: Array = e.stats.duplicate()
	if int(e.count) == 0 and e.stats.size() > 0 and e.stats[0][0] != "INV_SELLS":
		v.add_child(UITheme.label(Services._t("INV_NOT_OWNED"), UITheme.FS_SMALL, UITheme.AMBER))
	elif int(e.count) != 1 or e.rarity != "":
		stats.push_front(["INV_STOCK", Services._t("INV_TAP") if int(e.count) == TAP else "x%d" % int(e.count)])
	for s: Array in stats:
		var row := HBoxContainer.new()
		if s[0] != "":
			var k := UITheme.label(Services._t(s[0]), UITheme.FS_SMALL, UITheme.MUTED)
			k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(k)
		var val := UITheme.label(s[1], UITheme.FS_BODY if s[0] != "" else UITheme.FS_SMALL, UITheme.GOLD_HI if s[0] != "" else UITheme.SAGE)
		val.add_theme_font_override("font", UITheme.body_font(600))
		if s[0] == "": # a sentence, not a value: it wraps instead of widening the board
			val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(val)
		v.add_child(row)
	if e.text != "":
		var t := UITheme.muted(e.text)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(t)
	if not e.parts.is_empty():
		v.add_child(HSeparator.new())
		v.add_child(UITheme.overline(Services._t(e.parts_title), UITheme.GOLD))
		for p: Array in e.parts:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", UITheme.SP_S)
			row.add_child(UITheme.icon(p[0], 22))
			row.add_child(UITheme.label(p[1], UITheme.FS_SMALL, UITheme.CREAM if p[2] else UITheme.FAINT))
			v.add_child(row)
