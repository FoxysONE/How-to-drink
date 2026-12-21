class_name TownMap
extends Control
## The sheriff's plan of Dusty Spur (owner playtest C3, mockup docs/ui_figma/13_map): a drawn parchment sheet
## with a wooden title plank, a legend board on the right and key hints under it. Everything is measured on the
## real world so it always matches the game: every lot of Town.LOTS (its yard dashed, its buildings as inked
## blocks from their mesh bounds, a paper name tag and a trade icon), the main street and the trails, the railway,
## the canyon edge to the south, the train and parcels, the player's arrow (heading) and the horse.
## North is up (+z, the railway side), east is right (the gunsmith and the mine).

const SALOON := Rect2(-9, -17, 18, 21) ## the saloon lot never moves (Town)
const MARKER := {
	"saloon": "saloon", "bank": "money", "sheriff": "star", "hotel": "help", "post_office": "quest", "barber": "settings",
	"undertaker": "combat", "general_store": "loc_supplies", "church": "loc_church", "station": "tracks", "stable": "loc_wagon",
	"ranch_stable": "loc_wagon", "offices": "pin", "gunsmith": "combat", "mine": "mining", "tower_north": "loc_water_tower",
	"tower_south": "loc_water_tower", "pasture": "loc_windmill", "wagon": "loc_wagon", "camp": "pin",
}
const SMALL := ["tower_north", "tower_south", "wagon", "camp"] ## small lots: a smaller tag and icon
const SKIP_MODELS := ["mine_cliff", "mine_gallery"] ## scenery shells, not buildings on the plan
const PAPER := Color("ead9b0")
const PAPER_EDGE := Color("c9ad7c")
const INKC := Color("3a2418")
const BLOCK := Color("8a6a45")
const SALOON_RED := Color("a4452c")
const STREET := Color("dcc391")
const ROCK := Color("a8583a")
const YOU := Color("b8402c")
const HORSE := Color("6f8a4a")
const PAD := 34.0

var world: SaloonWorld
var lots := {}        ## lot id -> {rect: Rect2 (world xz yard), blocks: Array[Rect2], label: String}
var _hover := ""
var _info_name: Label
var _info_text: Label
var _icons := {}      ## lot id -> TextureRect
var _train_icon: TextureRect
var _parcel_icon: TextureRect
var _wmin := Vector2.ZERO
var _wmax := Vector2.ONE
var _scale := 7.0
var _origin := Vector2.ZERO
var _font: Font
var _seed := 7


static func open(ui: GameUI) -> void:
	Game.tutorial_event("map")
	var w: SaloonWorld = ui.get_tree().get_first_node_in_group("world")
	var root := Control.new()
	root.name = "TownMapScreen"
	ui.adopt_modal(root, "map")
	var shade := ColorRect.new()
	shade.color = Color(UITheme.INK, 0.6)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	var map := TownMap.new()
	map.name = "TownMap"
	map.world = w
	map.anchor_left = 0.03
	map.anchor_right = 0.735
	map.anchor_top = 0.075
	map.anchor_bottom = 0.89
	root.add_child(map)
	map._build_title(root)
	map._build_legend(root)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", UITheme.SP_XL)
	foot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	foot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	foot.grow_vertical = Control.GROW_DIRECTION_BEGIN
	foot.offset_bottom = -UITheme.SP_M
	foot.add_child(UITheme.hint("%s / %s" % [Settings.key_label("map"), Settings.key_label("pause")], TranslationServer.translate("SHOP_CLOSE")))
	root.add_child(foot)
	_fade(root)


static func _fade(c: Control) -> void:
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, UITheme.T_BASE)


## Display name of a lot (BLD_<ID>).
static func lot_name(id: String) -> String:
	return TranslationServer.translate("BLD_" + id.to_upper())


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = UITheme.body_font(700)
	_collect()
	for id: String in lots:
		var t := _icon(MARKER.get(id, "pin"), 22.0 if id in SMALL else 34.0)
		_icons[id] = t
	_train_icon = _icon("focus", 30.0)
	_parcel_icon = _icon("quest", 22.0)
	resized.connect(_layout)
	_layout()


# ---------------------------------------------------------------- data
## Every lot of Town.LOTS with its world yard and the footprints of the buildings standing on it.
func _collect() -> void:
	for id: String in Town.LOTS:
		var r: Array = Town.LOTS[id][1]
		var s := Town.shift(id)
		var yard := Rect2(Vector2(r[0], r[1]) + Vector2(s.x, s.z), Vector2(r[2] - r[0], r[3] - r[1]))
		lots[id] = {"rect": yard, "blocks": [], "label": lot_name(id)}
	if world == null:
		return
	for b: Node in world.find_children("*", "Building", true, false):
		var bb := b as Building
		if bb == null or String(bb.name) in SKIP_MODELS or not bb.is_visible_in_tree():
			continue
		var fp := _footprint(bb)
		if fp.size.x <= 0.0 or fp.size.x > 60.0:
			continue
		var c := fp.get_center()
		for id: String in lots: # first match wins, as in Town.lot_at
			if id != "saloon" and (lots[id].rect as Rect2).grow(0.5).has_point(c):
				lots[id].blocks.append(fp)
				break
	lots.saloon.blocks = [SALOON]


static func _footprint(b: Node3D) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var bb := mi.get_aabb()
		for i in 8:
			var p := mi.global_transform * bb.get_endpoint(i)
			lo = lo.min(Vector2(p.x, p.z))
			hi = hi.max(Vector2(p.x, p.z))
	return Rect2(lo, hi - lo) if lo.x < INF else Rect2()


# ---------------------------------------------------------------- layout
func _layout() -> void:
	_wmin = SaloonWorld.PLAY_MIN
	_wmax = SaloonWorld.PLAY_MAX
	for id: String in lots:
		var r: Rect2 = lots[id].rect
		_wmin = _wmin.min(r.position)
		_wmax = _wmax.max(r.end)
	_wmin -= Vector2(2, 6) # room for the canyon edge to the south
	_wmax += Vector2(2, 9) # and for the compass over the railway
	var span := _wmax - _wmin
	var inner := size - Vector2(PAD, PAD) * 2.0
	_scale = minf(inner.x / span.x, inner.y / span.y) if span.x > 0 and span.y > 0 else 7.0
	_origin = Vector2(PAD, PAD) + (inner - span * _scale) / 2.0
	for id: String in _icons:
		var t: TextureRect = _icons[id]
		t.position = _anchor_of(id) - t.size / 2.0
	queue_redraw()


## World (x, z) -> map pixel. North (+z) up, east (+x) right.
func w2m(p: Vector2) -> Vector2:
	return _origin + Vector2(p.x - _wmin.x, _wmax.y - p.y) * _scale


func _mrect(r: Rect2) -> Rect2:
	var a := w2m(r.position)
	var b := w2m(r.end)
	return Rect2(a.min(b), (b - a).abs())


func _blocks_rect(id: String) -> Rect2:
	var bl: Array = lots[id].blocks
	if bl.is_empty():
		return _mrect(lots[id].rect).grow(-_scale * 1.5)
	var u: Rect2 = _mrect(bl[0])
	for r: Rect2 in bl:
		u = u.merge(_mrect(r))
	return u


func _anchor_of(id: String) -> Vector2:
	return _blocks_rect(id).get_center()


func _icon(name: String, px: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Icons.tex("res://assets/ui/map/%s.png" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(px, px)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


# ---------------------------------------------------------------- chrome
func _build_title(root: Control) -> void:
	var plank := PanelContainer.new()
	plank.name = "TitlePlank"
	plank.position = Vector2(get_viewport_rect().size.x * 0.045, get_viewport_rect().size.y * 0.035)
	plank.rotation = deg_to_rad(-1.2)
	plank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	plank.add_child(v)
	var t := UITheme.title(TranslationServer.translate("MAP_TOWN").to_upper(), UITheme.FS_H1)
	t.add_theme_color_override("font_color", UITheme.CREAM)
	v.add_child(t)
	v.add_child(UITheme.label(TranslationServer.translate("MAP_SUB").to_upper(), UITheme.FS_CAPTION, UITheme.MUTED))
	root.add_child(plank)


func _build_legend(root: Control) -> void:
	var panel := PanelContainer.new()
	panel.name = "Legend"
	panel.anchor_left = 0.755
	panel.anchor_right = 0.975
	panel.anchor_top = 0.1
	panel.anchor_bottom = 0.1 # grows to its content
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	v.add_child(UITheme.title(TranslationServer.translate("MAP_LEGEND"), UITheme.FS_H2))
	for row: Array in [["street", "MAP_LEG_STREET"], ["trail", "MAP_LEG_TRAIL"], ["rail", "MAP_LEG_RAIL"], ["canyon", "MAP_LEG_CANYON"],
			["saloon", "BLD_SALOON"], ["block", "MAP_LEG_BUILDING"], ["lot", "MAP_LEG_LOT"], ["open", "MAP_LEG_OPEN"],
			["you", "MAP_LEG_YOU"], ["horse", "MAP_LEG_HORSE"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", UITheme.SP_M)
		var sw := Swatch.new()
		sw.kind = row[0]
		h.add_child(sw)
		h.add_child(UITheme.label(TranslationServer.translate(row[1]), UITheme.FS_SMALL, UITheme.CREAM))
		v.add_child(h)
	v.add_child(HSeparator.new())
	v.add_child(UITheme.overline(TranslationServer.translate("MAP_HERE"), UITheme.GOLD))
	_info_name = UITheme.heading("", UITheme.FS_H3, UITheme.GOLD)
	v.add_child(_info_name)
	_info_text = UITheme.label("", UITheme.FS_SMALL, UITheme.MUTED)
	_info_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	_info_text.custom_minimum_size.x = 200
	v.add_child(_info_text)
	_show_info("")


## Small legend sample, drawn like the map itself.
class Swatch extends Control:
	var kind := ""

	func _init() -> void:
		custom_minimum_size = Vector2(34, 18)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2(2, 3), Vector2(30, 12))
		match kind:
			"street":
				draw_rect(r, TownMap.STREET)
				draw_rect(r, TownMap.INKC.lerp(TownMap.STREET, 0.5), false, 1.0)
			"trail":
				for i in 4:
					draw_line(Vector2(3 + i * 8, 9), Vector2(8 + i * 8, 9), TownMap.INKC.lerp(TownMap.STREET, 0.35), 2.0)
			"rail":
				draw_line(Vector2(2, 6), Vector2(32, 6), TownMap.INKC, 1.5)
				draw_line(Vector2(2, 12), Vector2(32, 12), TownMap.INKC, 1.5)
				for i in 6:
					draw_line(Vector2(4 + i * 5.5, 4), Vector2(4 + i * 5.5, 14), TownMap.INKC, 1.0)
			"canyon":
				draw_rect(r, Color(TownMap.ROCK, 0.6))
				for i in 6:
					draw_line(Vector2(3 + i * 5, 15), Vector2(7 + i * 5, 4), Color(TownMap.INKC, 0.5), 1.0)
			"saloon":
				draw_rect(r, TownMap.SALOON_RED)
				draw_rect(r, TownMap.INKC, false, 1.5)
			"block":
				draw_rect(r, TownMap.BLOCK)
				draw_rect(r, TownMap.INKC, false, 1.5)
			"lot":
				TownMap.dashed_rect(self, r, Color(TownMap.INKC, 0.55), 1.2, 4.0)
			"open":
				draw_circle(Vector2(10, 9), 5.0, Color("6aa84f"))
				draw_circle(Vector2(24, 9), 5.0, Color("c0392b"))
			"you":
				TownMap.arrow(self, Vector2(17, 9), Vector2(1, 0), 9.0)
			"horse":
				TownMap.horse_mark(self, Vector2(17, 9), 6.0)


func _show_info(id: String) -> void:
	if id == "":
		_info_name.text = ""
		_info_text.text = TranslationServer.translate("MAP_HOVER")
		return
	_info_name.text = lots[id].label
	_info_text.text = _info(id)


func _info(kind: String) -> String:
	if kind == "saloon" or world == null or not world.buildings.has(kind):
		return ""
	var b: Building = world.buildings[kind]
	var state := TranslationServer.translate("MAP_OPEN" if b.is_open(Game.hour()) else "MAP_CLOSED")
	return "%s  (%s)" % [world.sim.hours_text(kind), state] if world.sim else state


# ---------------------------------------------------------------- input
func _process(_d: float) -> void:
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var mp: Vector2 = event.position
		var best := ""
		var best_area := INF
		for id: String in lots: # the smallest lot under the pointer (a tower inside a bigger yard wins)
			var r := _blocks_rect(id).grow(6.0)
			if r.has_point(mp) and r.get_area() < best_area:
				best = id
				best_area = r.get_area()
		if best != _hover:
			_hover = best
			_show_info(best)


# ---------------------------------------------------------------- drawing
func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	_draw_paper(rng)
	_draw_canyon(rng)
	_draw_roads()
	_draw_rail()
	_draw_lots()
	_draw_markers()
	_draw_compass()


func _draw_paper(rng: RandomNumberGenerator) -> void:
	var full := Rect2(Vector2.ZERO, size)
	draw_rect(Rect2(full.position + Vector2(8, 10), full.size), Color(0, 0, 0, 0.35)) # hard shadow
	var pts := PackedVector2Array() # slightly torn outline
	var n := 18
	for i in n:
		pts.append(Vector2(size.x * i / n, rng.randf_range(0, 5)))
	for i in n:
		pts.append(Vector2(size.x - rng.randf_range(0, 5), size.y * i / n))
	for i in n:
		pts.append(Vector2(size.x * (n - i) / n, size.y - rng.randf_range(0, 5)))
	for i in n:
		pts.append(Vector2(rng.randf_range(0, 5), size.y * (n - i) / n))
	draw_colored_polygon(pts, PAPER)
	for i in 4: # foxing and old stains
		var c := Vector2(rng.randf_range(0.1, 0.9) * size.x, rng.randf_range(0.1, 0.9) * size.y)
		draw_circle(c, rng.randf_range(30, 90), Color(PAPER_EDGE, 0.1))
	for i in 3: # the folds
		var x := size.x * (i + 1) / 4.0
		draw_line(Vector2(x, 4), Vector2(x, size.y - 4), Color(PAPER_EDGE, 0.35), 1.0)
	draw_line(Vector2(4, size.y / 2), Vector2(size.x - 4, size.y / 2), Color(PAPER_EDGE, 0.35), 1.0)
	pts.append(pts[0])
	draw_polyline(pts, Color(INKC, 0.55), 2.0)
	draw_rect(Rect2(Vector2(12, 12), size - Vector2(24, 24)), Color(INKC, 0.35), false, 1.0) # drawn frame


## The canyon rim south of town (behind the saloon, where the mine is dug in): a hatched band of rock.
func _draw_canyon(rng: RandomNumberGenerator) -> void:
	var top := w2m(Vector2(0, SaloonWorld.PLAY_MIN.y - 0.5)).y
	var bottom := size.y - 14.0
	var pts := PackedVector2Array()
	var x := 14.0
	pts.append(Vector2(14, bottom))
	while x < size.x - 14.0:
		pts.append(Vector2(x, top + rng.randf_range(-5, 7)))
		x += rng.randf_range(10, 22)
	pts.append(Vector2(size.x - 14.0, top))
	pts.append(Vector2(size.x - 14.0, bottom))
	draw_colored_polygon(pts, Color(ROCK, 0.42))
	var rim := pts.slice(1, pts.size() - 1)
	draw_polyline(rim, Color(INKC, 0.7), 2.0)
	for i in rim.size() - 1: # hachures down the slope
		var a: Vector2 = rim[i]
		var b: Vector2 = rim[i + 1]
		for k in 3:
			var p := a.lerp(b, (k + 0.5) / 3.0)
			draw_line(p, p + Vector2(-4, minf(14, bottom - p.y)), Color(INKC, 0.35), 1.0)
	var label := TranslationServer.translate("MAP_CANYON").to_upper()
	var w := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(_font, Vector2(size.x * 0.22 - w / 2, (top + bottom) / 2 + 9), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INKC, 0.6))


func _draw_roads() -> void:
	var half := Town.wx(SaloonWorld.HALF_W) + 4.0
	var street := _mrect(Rect2(Vector2(-half, Town.wz(3.5)), Vector2(half * 2, Town.wz(12.5) - Town.wz(3.5))))
	draw_rect(street, STREET)
	draw_line(street.position, Vector2(street.end.x, street.position.y), Color(INKC, 0.3), 1.0)
	draw_line(Vector2(street.position.x, street.end.y), street.end, Color(INKC, 0.3), 1.0)
	for k in [0.35, 0.65]: # wheel ruts
		var y := lerpf(street.position.y, street.end.y, k)
		_dashed(Vector2(street.position.x + 6, y), Vector2(street.end.x - 6, y), Color(INKC, 0.18), 1.0, 10.0)
	var label := TranslationServer.translate("MAP_LEG_STREET").to_upper()
	draw_string(_font, Vector2(street.position.x + 14, street.get_center().y + 5), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INKC, 0.45))
	# trails off the street (design points through Town.at2, so they follow the lots)
	for trail: Array in [
		[Vector2(4.6, 12.5), Vector2(4.6, 24.0), Vector2(2.0, 27.0)],        # to the station and the stable
		[Vector2(4.6, 24.0), Vector2(7.5, 28.0)],
		[Vector2(36.0, 3.5), Vector2(38.0, 0.0), Vector2(42.0, -4.0)],       # out to the mine
		[Vector2(-25.0, 3.5), Vector2(-26.0, -1.0), Vector2(-27.5, -9.0)],   # to the ranch
		[Vector2(-36.6, 8.0), Vector2(-40.0, 8.0)],
	]:
		var pts := PackedVector2Array()
		for p: Vector2 in trail:
			pts.append(w2m(Town.at2(p)))
		for i in pts.size() - 1:
			_dashed(pts[i], pts[i + 1], Color(INKC.lerp(STREET, 0.35), 0.8), 2.5, 7.0)


func _draw_rail() -> void:
	var y := w2m(Vector2(0, Train.TRACK_Z)).y
	var x0 := 14.0
	var x1 := size.x - 14.0
	var x := x0
	while x < x1: # ties
		draw_line(Vector2(x, y - 7), Vector2(x, y + 7), Color(INKC, 0.8), 2.0)
		x += 9.0
	draw_line(Vector2(x0, y - 4), Vector2(x1, y - 4), INKC, 1.8)
	draw_line(Vector2(x0, y + 4), Vector2(x1, y + 4), INKC, 1.8)
	draw_string(_font, Vector2(size.x * 0.5, y - 11), TranslationServer.translate("MAP_LEG_RAIL").to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(INKC, 0.55))


func _draw_lots() -> void:
	for id: String in lots: # yards first (dashed), then the buildings over them
		dashed_rect(self, _mrect(lots[id].rect), Color(INKC, 0.32), 1.0, 5.0)
	var hour := Game.hour()
	for id: String in lots:
		var col := SALOON_RED if id == "saloon" else BLOCK
		if id == _hover:
			col = col.lightened(0.18)
		for r: Rect2 in lots[id].blocks:
			var m := _mrect(r)
			draw_rect(Rect2(m.position + Vector2(3, 3), m.size), Color(INKC, 0.35)) # hard shadow
			draw_rect(m, col)
			draw_rect(m, INKC, false, 1.6)
		if world and world.buildings.has(id) and id != "saloon":
			var open: bool = world.buildings[id].is_open(hour)
			var t: TextureRect = _icons[id]
			draw_circle(t.position + Vector2(t.size.x - 2, 3), 4.5, Color("6aa84f") if open else Color("c0392b"))
	for id: String in lots: # name tags last, on top of everything
		_tag(id)


## Paper name tag centred under the lot's buildings; a name wider than its lot goes on two lines.
func _tag(id: String) -> void:
	var text := String(lots[id].label).to_upper()
	var fs := 10 if id in SMALL else 12
	var br := _blocks_rect(id)
	var room := maxf(_mrect(lots[id].rect).size.x, br.size.x) + 6.0
	var rows: Array[String] = [text]
	if _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room and text.contains(" "):
		var best := 0
		for i in text.length(): # the space closest to the middle
			if text[i] == " " and absi(i - text.length() / 2) < absi(best - text.length() / 2):
				best = i
		rows = [text.left(best), text.substr(best + 1)]
	var w := 0.0
	for row in rows:
		w = maxf(w, _font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var lh := _font.get_height(fs)
	var h := lh * rows.size()
	var top := br.end.y + 3
	if top + h + 2 > size.y - 14: # no room under it (the mine against the canyon): above instead
		top = br.position.y - h - 5
	var box := Rect2(Vector2(br.get_center().x - w / 2 - 6, top), Vector2(w + 12, h + 2))
	box.position.x = clampf(box.position.x, 16, size.x - 16 - box.size.x)
	draw_rect(Rect2(box.position + Vector2(2, 2), box.size), Color(INKC, 0.3))
	draw_rect(box, Color("f4ead0") if id != _hover else UITheme.GOLD_HI)
	draw_rect(box, Color(INKC, 0.8), false, 1.0)
	for i in rows.size():
		var rw := _font.get_string_size(rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(_font, Vector2(box.get_center().x - rw / 2, box.position.y + 1 + lh * i + _font.get_ascent(fs)), rows[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, INKC)


func _draw_markers() -> void:
	var trn := Train.state_at(Game.hour())
	_train_icon.visible = trn.state != "away"
	_train_icon.position = w2m(Vector2(clampf(trn.x, _wmin.x, _wmax.x), Train.TRACK_Z)) - _train_icon.size / 2.0
	_parcel_icon.visible = Game.parcels.size() > 0 and lots.has("station")
	if _parcel_icon.visible:
		_parcel_icon.position = _anchor_of("station") + Vector2(-11, -40)
	if world == null:
		return
	if world.horse and is_instance_valid(world.horse) and world.horse.is_inside_tree() and not world.player.mount:
		horse_mark(self, w2m(Vector2(world.horse.global_position.x, world.horse.global_position.z)), 7.0)
	var p := world.player
	var pp := w2m(Vector2(p.global_position.x, p.global_position.z))
	var yaw := p.rotation.y
	arrow(self, pp, Vector2(-sin(yaw), cos(yaw)), 13.0) # forward (-sin, -cos) in xz; map y = -z
	var you := TranslationServer.translate("MAP_YOU_HERE")
	draw_string(_font, pp + Vector2(16, 5), you, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, YOU)


func _draw_compass() -> void:
	var c := Vector2(size.x - 60, 46)
	draw_circle(c, 24, Color(PAPER_EDGE, 0.35))
	draw_arc(c, 24, 0, TAU, 32, Color(INKC, 0.6), 1.2)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -22), c + Vector2(7, 4), c, c + Vector2(-7, 4)]), INKC)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, 22), c + Vector2(6, -3), c, c + Vector2(-6, -3)]), Color(INKC, 0.35))
	draw_string(UITheme.title_font(), c + Vector2(-50, 9), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, INKC)


# ---------------------------------------------------------------- pen
static func arrow(ci: CanvasItem, at: Vector2, dir: Vector2, s: float) -> void:
	var side := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([at + dir * s, at - dir * s * 0.6 + side * s * 0.62, at - dir * s * 0.25, at - dir * s * 0.6 - side * s * 0.62])
	ci.draw_colored_polygon(pts, YOU)
	pts.append(pts[0])
	ci.draw_polyline(pts, Color("f4ead0"), 1.5)


static func horse_mark(ci: CanvasItem, at: Vector2, r: float) -> void:
	ci.draw_circle(at, r, HORSE)
	ci.draw_arc(at, r, 0, TAU, 20, Color("f4ead0"), 1.5)
	ci.draw_arc(at + Vector2(0, -1), r * 0.45, PI * 0.15, PI * 0.85, 8, Color("f4ead0"), 1.5) # horseshoe


static func dashed_rect(ci: CanvasItem, r: Rect2, col: Color, w: float, dash: float) -> void:
	var a := r.position
	var b := Vector2(r.end.x, r.position.y)
	var c := r.end
	var d := Vector2(r.position.x, r.end.y)
	for seg: Array in [[a, b], [b, c], [c, d], [d, a]]:
		_dash_on(ci, seg[0], seg[1], col, w, dash)


func _dashed(a: Vector2, b: Vector2, col: Color, w: float, dash: float) -> void:
	_dash_on(self, a, b, col, w, dash)


static func _dash_on(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float, dash: float) -> void:
	var l := a.distance_to(b)
	if l < 0.5:
		return
	var d := (b - a) / l
	var t := 0.0
	while t < l:
		ci.draw_line(a + d * t, a + d * minf(t + dash, l), col, w)
		t += dash * 2.0


## Lot id -> its name on the plan (tests: every Town.LOTS entry is on the map).
func lot_labels() -> Dictionary:
	var out := {}
	for id: String in lots:
		out[id] = lots[id].label
	return out
