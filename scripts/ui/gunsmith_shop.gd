class_name GunsmithShop
## The gunsmith's counter panel (Services "gunsmith"), a catalogue rather than a list (owner: "you can't see the
## guns, it's ugly and flat"): one tab per kind (GunStock.KINDS), a grid of cards with each piece's icon rendered
## from its model (assets/ui/items, tests/item_icon_bench.gd), and on the right the selected piece turning in 3D
## on the gunsmith's red velvet with its description, price and the buy button.
## Every purchase goes through Game.buy_gun; the panel only lists and calls.

const WIDTH := 1100 ## the Services panel width for this shop
const CARD := Vector2(196, 176)
const COLS := 3
const VELVET := Color("5a201b")
const PLATE := Color("d8c29b") ## parchment behind each card's icon

static var _sel := "" ## the selected piece, kept across refreshes (buying rebuilds the panel)


static func build(_ui: GameUI, box: VBoxContainer, again: Callable, tab := "") -> void:
	var kind := tab if tab in GunStock.KINDS else String(GunStock.KINDS[0])
	var ids := GunStock.of_kind(kind)
	if not _sel in ids:
		_sel = String(ids[0])
	Services._header(box, "GUNSMITH_TITLE")
	box.add_child(UITheme.muted(Services._t("GUNSMITH_BLURB"), UITheme.FS_SMALL))
	var names := GunStock.KINDS.map(func(k: String) -> String: return Services._t("GUNSMITH_" + k.to_upper()))
	box.add_child(UITheme.tabs(GunStock.KINDS, names, kind, func(k: String) -> void: again.call(k)))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", UITheme.SP_M)
	box.add_child(body)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(COLS * CARD.x + (COLS - 1) * 10 + 14, 440)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(sc)
	var grid := GridContainer.new()
	grid.name = "Goods"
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
	var show := func(id: String) -> void:
		_sel = id
		for k: String in cards:
			_style_card(cards[k], k == id)
		_detail(detail, id, again.bind(kind))
	for id: String in ids:
		var c := _card(id)
		c.pressed.connect(func() -> void:
			if _sel != id:
				Game.sfx("ui_click", null, -8.0)
				show.call(id))
		grid.add_child(c)
		cards[id] = c
	show.call(_sel)


## One catalogue card: the icon on a parchment plate, the name, the price (or "owned" / the boxes in hand).
static func _card(id: String) -> Button:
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
	plate.custom_minimum_size = Vector2(0, 104)
	plate.clip_contents = true
	plate.add_theme_stylebox_override("panel", UITheme._box(PLATE, Color(UITheme.INK, 0.5), UITheme.R_M, 4.0, 1))
	v.add_child(plate)
	var pic := TextureRect.new()
	pic.texture = Icons.tex(GunStock.icon(id))
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(pic)
	var name := UITheme.label(Services._t("GUN_" + id.to_upper()), UITheme.FS_SMALL)
	name.add_theme_font_override("font", UITheme.body_font(600))
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name)
	var have := int(Game.arsenal.get(id, 0))
	var owned := not GunStock.is_ammo(id) and have > 0
	var tag := Services._t("SHOP_OWNED") if owned else Services._t("GUN_TAG") % GunStock.price(id)
	var chip := UITheme.chip(tag, UITheme.SAGE if owned else UITheme.GOLD)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(chip)
	return b


static func _style_card(b: Button, on: bool) -> void:
	var base := UITheme._box(Color(UITheme.SURFACE, 0.92), UITheme.GOLD if on else Color(UITheme.CREAM, 0.14), UITheme.R_M, 8.0, 3 if on else 1)
	var hover := UITheme._box(UITheme.SURFACE_HI, UITheme.GOLD if on else Color(UITheme.GOLD, 0.6), UITheme.R_M, 8.0, 3 if on else 2)
	for st: String in ["normal", "pressed", "disabled"]:
		b.add_theme_stylebox_override(st, base)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("focus", UITheme._focus_box())


## The selected piece: turning in 3D, its name, kind, description, what the owner has, and the buy button.
static func _detail(panel: PanelContainer, id: String, again: Callable) -> void:
	for c in panel.get_children():
		c.queue_free()
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UITheme.SP_S)
	panel.add_child(v)
	v.add_child(_preview(id))
	v.add_child(UITheme.overline(Services._t("GUNSMITH_" + String(GunStock.ITEMS[id].kind).to_upper()), UITheme.GOLD))
	v.add_child(UITheme.heading(Services._t("GUN_" + id.to_upper())))
	var desc := UITheme.muted(Services._t("GUN_%s_DESC" % id.to_upper()), UITheme.FS_SMALL)
	v.add_child(desc)
	var have := int(Game.arsenal.get(id, 0))
	var ammo := GunStock.is_ammo(id)
	if ammo and have > 0:
		v.add_child(UITheme.label(Services._t("SHOP_HAVE") % have, UITheme.FS_SMALL, UITheme.CREAM))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var price := GunStock.price(id)
	var owned := not ammo and have > 0
	var buy := UITheme.button(Services._t("SHOP_OWNED") if owned else Services._t("SHOP_BUY") % price, func() -> void:
		if Game.buy_gun(id):
			Game.sfx("coin")
		again.call(), "primary")
	buy.name = "Buy"
	buy.custom_minimum_size = Vector2(0, 48)
	buy.disabled = owned or Game.money < price
	v.add_child(buy)


## A small 3D stage: the piece on the gunsmith's red velvet, lit warm, turning slowly.
static func _preview(id: String) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.name = "Preview"
	box.stretch = true
	box.custom_minimum_size = Vector2(0, 230)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = VELVET.darkened(0.55) # the far velvet fades into it
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("e8d2b4")
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-45, -35, 0)
	key.light_color = Color("ffe6c4")
	key.light_energy = 1.2
	key.shadow_enabled = true
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 160, 0)
	rim.light_color = Color("ffc98a")
	rim.light_energy = 0.7
	vp.add_child(rim)
	var turn := Node3D.new()
	turn.name = "Turntable"
	vp.add_child(turn)
	var m: Node3D = (load("res://assets/models/%s.glb" % GunStock.ITEMS[id].model) as PackedScene).instantiate()
	var lay := Node3D.new() # the forge pieces lie along +x; the owner's revolvers point along z (a quarter turn)
	lay.add_child(m)
	turn.add_child(lay)
	Visuals.texture(m)
	if GunStock.ITEMS[id].kind == "revolver":
		m.rotation.y = -PI / 2
	var box3 := AABB()
	var first := true
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var b := (lay.transform * m.transform * _rel(mi, m)) * mi.get_aabb()
		box3 = b if first else box3.merge(b)
		first = false
	lay.position = -box3.get_center()
	var cloth := MeshInstance3D.new() # the velvet the piece lies on, so it casts a shadow and reads in depth
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * box3.size.length() * 6.0
	cloth.mesh = pm
	cloth.material_override = Visuals.material(VELVET.darkened(0.4))
	cloth.position.y = -box3.size.y * 0.5 - 0.004
	vp.add_child(cloth)
	var cam := Camera3D.new()
	cam.fov = 30.0
	var reach := box3.size.length()
	cam.position = Vector3(0, reach * 0.8, reach * 1.7)
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO)
	turn.rotation.y = -0.6
	turn.tree_entered.connect(func() -> void:
		turn.create_tween().set_loops().tween_property(turn, "rotation:y", TAU - 0.6, 9.0).from(-0.6), CONNECT_ONE_SHOT)
	return box


## `mi`'s transform relative to `root` (works before the nodes are in the tree).
static func _rel(mi: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = mi
	while n != root and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
