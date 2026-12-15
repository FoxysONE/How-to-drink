class_name LedgerPanel
## The saloon ledger on the office desk (GameUI.open_ledger), a catalogue like the gunsmith's (owner request
## 2026-12-14, "redo its interface"): two tabs, Upgrades and Staff; a grid of cards with a picture of each
## (upgrades: rendered from their model, assets/ui/items/upg_<id>.png; staff: their portrait), the level reached
## as gold pips, the price or "owned"; on the right the selected one turning in 3D on green baize with its
## description and the buy / hire button. Every purchase goes through Game (buy_upgrade, hire, dismiss).

const WIDTH := 1100
const CARD := Vector2(196, 182)
const COLS := 3
const BAIZE := Color("2f5a3a") ## the office desk's green baize behind the pieces
const PLATE := Color("d8c29b")
const TABS := ["upgrades", "staff"]
## The model shown for each upgrade (card icon and 3D preview).
const MODELS := {
	"extra_table": "table_round", "lanterns": "lantern", "piano": "piano", "gold_sign": "gold_sign",
	"rooms": "bed", "brass_taps": "keg_tap", "icebox": "ice_box", "tobacco": "cigar_box", "garden": "weed_mature", "garden_hide": "corn_stalk", "homestead": "house_family",
}

static var _sel := {"upgrades": "", "staff": ""} ## the selected card per tab, kept across refreshes


static func build(ui: GameUI, box: VBoxContainer, again: Callable, tab := "") -> void:
	var kind := tab if tab in TABS else "upgrades"
	var ids := upgrade_ids() if kind == "upgrades" else staff_ids()
	if not String(_sel[kind]) in ids:
		_sel[kind] = String(ids[0])
	var head := UITheme.header(box, _t("LEDGER_TITLE"), _t("LEDGER_REP") % Game.reputation, ui.close_modal)
	head.add_child(UITheme.chip(_t("LEDGER_MONEY") % Game.money, UITheme.GOLD))
	head.move_child(head.get_child(head.get_child_count() - 1), 1)
	var names := TABS.map(func(k: String) -> String: return _t("LEDGER_TAB_" + k.to_upper()))
	box.add_child(UITheme.tabs(TABS, names, kind, func(k: String) -> void: again.call(k)))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", UITheme.SP_M)
	box.add_child(body)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(COLS * CARD.x + (COLS - 1) * 10 + 14, 3 * CARD.y + 2 * 10 + 4) # three rows in view
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	var grid := GridContainer.new()
	grid.name = "Cards"
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(grid)
	var detail := PanelContainer.new()
	detail.name = "Detail"
	detail.theme_type_variation = &"Row"
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(detail)
	var cards := {}
	var redo := again.bind(kind)
	var show := func(id: String) -> void:
		_sel[kind] = id
		for k: String in cards:
			_style_card(cards[k], k == id)
		if kind == "upgrades":
			_upgrade_detail(detail, id, redo)
		else:
			_staff_detail(ui, detail, id, redo)
	for id: String in ids:
		var c := _upgrade_card(id) if kind == "upgrades" else _staff_card(ui, id)
		c.pressed.connect(func() -> void:
			if _sel[kind] != id:
				Game.sfx("ui_click", null, -8.0)
				show.call(id))
		grid.add_child(c)
		cards[id] = c
	show.call(String(_sel[kind]))
	var foot := HBoxContainer.new()
	foot.add_child(UITheme.hint(Settings.key_label("pause"), _t("LEDGER_CLOSE")))
	box.add_child(foot)


static func upgrade_ids() -> Array:
	return Game.UPGRADES.keys()


## The hireable staff, and a story hand only once they work here (the dishwasher).
static func staff_ids() -> Array:
	return Game.STAFF.keys().filter(func(r: String) -> bool: return not Game.STAFF[r].get("story", false) or Game.staff.has(r))


static func _t(k: String) -> String:
	return TranslationServer.translate(k)


# ---------------------------------------------------------------- cards
static func _card(id: String, pic: Texture2D) -> Array:
	var b := Button.new()
	b.name = "Card_" + id
	b.custom_minimum_size = CARD
	b.focus_mode = Control.FOCUS_ALL
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.custom_minimum_size = Vector2(0, 100)
	plate.clip_contents = true
	plate.add_theme_stylebox_override("panel", UITheme._box(PLATE, Color(UITheme.INK, 0.5), UITheme.R_M, 4.0, 1))
	v.add_child(plate)
	var tr_ := TextureRect.new()
	tr_.texture = pic
	tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(tr_)
	return [b, v]


static func _name_label(text: String) -> Label:
	var name := UITheme.label(text, UITheme.FS_SMALL)
	name.add_theme_font_override("font", UITheme.body_font(600))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return name


static func _upgrade_card(id: String) -> Button:
	var u: Dictionary = Game.UPGRADES[id]
	var parts := _card(id, Icons.tex(Hotbar.item_icon("upg_" + id)))
	var v: VBoxContainer = parts[1]
	v.add_child(_name_label(_t(u.name)))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if u.costs.size() > 1:
		row.add_child(pips(Game.upgrade_level(id), u.costs.size()))
	var chip := _upgrade_chip(id)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(chip)
	v.add_child(row)
	return parts[0]


static func _upgrade_chip(id: String) -> PanelContainer:
	var cost := Game.next_upgrade_cost(id)
	var lock := Game.upgrade_lock(id)
	if cost < 0:
		return UITheme.chip(_t("LEDGER_MAXED"), UITheme.SAGE)
	if lock != "":
		return UITheme.chip(_t("LEDGER_LOCKED"), Color(UITheme.CREAM, 0.6))
	return UITheme.chip(_t("GUN_TAG") % cost, UITheme.GOLD if cost <= Game.money else Color("d98a6a"))


## The levels reached of a multi-level upgrade: filled gold squares, then empty ones.
static func pips(have: int, of: int) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = "Pips"
	h.add_theme_constant_override("separation", 3)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in of:
		var p := Panel.new()
		p.custom_minimum_size = Vector2(11, 11)
		p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var on := i < have
		p.add_theme_stylebox_override("panel", UITheme._box(UITheme.GOLD if on else Color(UITheme.INK, 0.35), Color(UITheme.GOLD, 0.8), 2, 0.0, 1))
		h.add_child(p)
	return h


static func _staff_card(ui: GameUI, role: String) -> Button:
	var st: Dictionary = Game.STAFF[role]
	var parts := _card(role, Portrait.texture_for(ui, _staff_look(role)))
	var v: VBoxContainer = parts[1]
	v.add_child(_name_label(_t(st.name)))
	var hired := Game.staff.has(role)
	var locked := Game.level() < int(st.level)
	var chip := UITheme.chip(_t("STAFF_HIRED") if hired else (_t("FUR_LOCKED") % int(st.level) if locked else _t("STAFF_WAGE") % int(st.wage)),
		UITheme.SAGE if hired else (Color(UITheme.CREAM, 0.6) if locked else UITheme.GOLD))
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(chip)
	return parts[0]


static func _staff_look(role: String) -> Dictionary:
	return {"arch": String(Game.STAFF[role].arch), "seed": hash(role) & 0xffff}


static func _style_card(b: Button, on: bool) -> void:
	GunsmithShop._style_card(b, on)


# ---------------------------------------------------------------- detail
static func _clear(panel: PanelContainer) -> VBoxContainer:
	for c in panel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UITheme.SP_S)
	panel.add_child(v)
	return v


static func _upgrade_detail(panel: PanelContainer, id: String, again: Callable) -> void:
	var v := _clear(panel)
	var u: Dictionary = Game.UPGRADES[id]
	var m: Node3D = (load("res://assets/models/%s.glb" % MODELS.get(id, "crate")) as PackedScene).instantiate()
	Visuals.texture(m)
	m.rotation.y = PI # models face -z: turned to face the camera
	v.add_child(Showcase.stage(m, BAIZE))
	var lvl := Game.upgrade_level(id)
	var over := HBoxContainer.new()
	over.add_theme_constant_override("separation", 10)
	over.add_child(UITheme.overline(_t("LEDGER_TAB_UPGRADES"), UITheme.GOLD))
	if u.costs.size() > 1:
		over.add_child(pips(lvl, u.costs.size()))
		over.add_child(UITheme.label(_t("UPG_LEVEL") % [lvl, u.costs.size()], UITheme.FS_CAPTION, UITheme.FAINT))
	v.add_child(over)
	v.add_child(UITheme.heading(_t(u.name)))
	var desc := UITheme.muted(_t(u.desc), UITheme.FS_SMALL)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	var lock := Game.upgrade_lock(id)
	if lock != "":
		v.add_child(UITheme.label(_t(lock), UITheme.FS_SMALL, Color("d98a6a")))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var cost := Game.next_upgrade_cost(id)
	var buy := UITheme.button(_t("LEDGER_MAXED") if cost < 0 else _t("LEDGER_BUY") % cost, func() -> void:
		if Game.buy_upgrade(id):
			Game.sfx("coin")
		again.call(), "primary")
	buy.name = "Buy"
	buy.custom_minimum_size = Vector2(0, 48)
	buy.disabled = cost < 0 or lock != "" or cost > Game.money
	v.add_child(buy)


static func _staff_detail(_ui: GameUI, panel: PanelContainer, role: String, again: Callable) -> void:
	var v := _clear(panel)
	var st: Dictionary = Game.STAFF[role]
	var look := _staff_look(role)
	var who := CharacterVisual.make(look.arch, look.seed)
	who.rotation.y = PI
	v.add_child(Showcase.stage(who, BAIZE, 230.0, 14.0, AABB(Vector3(-0.35, 0, -0.25), Vector3(0.7, 1.8, 0.5))))
	v.add_child(UITheme.overline(_t("LEDGER_TAB_STAFF"), UITheme.GOLD))
	v.add_child(UITheme.heading(_t(st.name)))
	v.add_child(UITheme.label(_t("STAFF_WAGE") % int(st.wage), UITheme.FS_SMALL, UITheme.GOLD))
	var desc := UITheme.muted(_t(st.desc) if not st.get("story", false) else _t("STAFF_DISHWASHER_DESC") % int(Game.story.get("quack_days", 0)), UITheme.FS_SMALL)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(desc)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var hired := Game.staff.has(role)
	var locked := Game.level() < int(st.level)
	var label := _t("STAFF_DISMISS") if hired else (_t("FUR_LOCKED") % int(st.level) if locked else _t("STAFF_HIRE") % int(st.wage))
	var b := UITheme.button(label, func() -> void:
		if Game.staff.has(role):
			Game.dismiss(role)
		elif Game.hire(role):
			Game.sfx("coin")
		again.call(), "secondary" if hired else "primary")
	b.name = "Hire"
	b.custom_minimum_size = Vector2(0, 48)
	b.disabled = not hired and (locked or Game.money < int(st.wage))
	v.add_child(b)
