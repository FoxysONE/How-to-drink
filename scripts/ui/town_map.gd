class_name TownMap
extends Control
## Plan of the town drawn from the real world (building bounds, player, trains), so it always
## matches the game coordinates. V11 markers show the trades; a dot says open / closed.

static var PLAY_MIN := SaloonWorld.PLAY_MIN
static var PLAY_MAX := SaloonWorld.PLAY_MAX + Vector2(0, 2)
const SALOON := Rect2(-9, -17, 18, 21) ## the saloon lot never moves (Town)
const MARKER := {
	"saloon": "saloon", "bank": "money", "sheriff": "star", "hotel": "help", "post_office": "quest", "barber": "settings",
	"undertaker": "combat", "general_store": "loc_supplies", "church": "loc_church", "station": "tracks", "stable": "loc_wagon", "ranch_stable": "loc_wagon", "offices": "pin", "gunsmith": "combat",
}
var world: SaloonWorld
var _rects := {}      # kind -> Rect2 in world xz
var _hover := ""
var _tip: Label
var _scale := 7.0
var _train_icon: TextureRect
var _parcel_icon: TextureRect


static func open(ui: GameUI) -> void:
	Game.tutorial_event("map")
	var w: SaloonWorld = ui.get_tree().get_first_node_in_group("world")
	var box := ui._open_modal("map")
	box.get_parent().custom_minimum_size.x = 760
	UITheme.header(box, TranslationServer.translate("MAP_TITLE"))
	var map := TownMap.new()
	map.world = w
	box.add_child(map)
	map._tip = UITheme.label("", 18, UITheme.GOLD)
	map._tip.custom_minimum_size.y = 28
	box.add_child(map._tip)
	Services._footer(box, ui)
	map._tip.text = map._help_text()


func _ready() -> void:
	var size := PLAY_MAX - PLAY_MIN
	_scale = minf(7.0, 720.0 / size.x) # same panel width whatever the town spacing
	custom_minimum_size = size * _scale
	mouse_filter = Control.MOUSE_FILTER_STOP
	for kind: String in world.buildings:
		var rect := _footprint(world.buildings[kind])
		if rect.size.x > 0.0:
			_rects[kind] = rect
	_rects["saloon"] = SALOON
	for kind: String in _rects: # TextureRects: draw_texture_rect rendered these sprites as white boxes
		_icon(MARKER.get(kind, "pin"), _w2m(_rects[kind].get_center()), 46.0)
	_train_icon = _icon("focus", Vector2.ZERO, 36.0)
	_parcel_icon = _icon("quest", Vector2.ZERO, 24.0)
	_parcel_icon.position = _w2m(_rects.station.get_center()) + Vector2(-12, -44) if _rects.has("station") else Vector2.ZERO


func _icon(name: String, center: Vector2, size: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Icons.tex("res://assets/ui/map/%s.png" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size = Vector2(size, size)
	t.position = center - t.size / 2.0
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(t)
	return t


static func _footprint(b: Building) -> Rect2:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var bb := mi.get_aabb()
		for i in 8:
			var p := mi.global_transform * bb.get_endpoint(i)
			lo = lo.min(Vector2(p.x, p.z))
			hi = hi.max(Vector2(p.x, p.z))
	return Rect2(lo, hi - lo) if lo.x < INF else Rect2()


func _w2m(p: Vector2) -> Vector2:
	return (p - PLAY_MIN) * _scale


func _process(_d: float) -> void:
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var wp := (event.position as Vector2) / _scale + PLAY_MIN
		_hover = ""
		for kind: String in _rects:
			if (_rects[kind] as Rect2).grow(1.0).has_point(wp):
				_hover = kind
		_tip.text = _info(_hover) if _hover != "" else _help_text()


func _help_text() -> String:
	return TranslationServer.translate("MAP_HELP")


func _info(kind: String) -> String:
	var name := TranslationServer.translate("BLD_" + kind.to_upper())
	if kind == "saloon":
		return name
	var b: Building = world.buildings[kind]
	var state := TranslationServer.translate("MAP_OPEN" if b.is_open(Game.hour()) else "MAP_CLOSED")
	return "%s  %s  (%s)" % [name, world.sim.hours_text(kind), state]


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, (PLAY_MAX - PLAY_MIN) * _scale)
	draw_rect(full, Color("d8bf8a"))
	draw_rect(Rect2(_w2m(Vector2(PLAY_MIN.x, Town.wz(3.5))), Vector2(full.size.x, (Town.wz(12.5) - Town.wz(3.5)) * _scale)), Color("e8d4a2")) # main street
	var rail_y := _w2m(Vector2(0, Train.TRACK_Z)).y
	draw_line(Vector2(0, rail_y - 4), Vector2(full.size.x, rail_y - 4), Color("55504a"), 2.0)
	draw_line(Vector2(0, rail_y + 4), Vector2(full.size.x, rail_y + 4), Color("55504a"), 2.0)
	for kind: String in _rects:
		var r: Rect2 = _rects[kind]
		var open: bool = kind == "saloon" or (world.buildings.has(kind) and world.buildings[kind].is_open(Game.hour()))
		var col := Color("a4452c") if kind == "saloon" else Color("8a6a45")
		draw_rect(Rect2(_w2m(r.position), r.size * _scale), col.lightened(0.15 if kind == _hover else 0.0))
		draw_rect(Rect2(_w2m(r.position), r.size * _scale), Color("3a2418"), false, 2.0)
		var c := _w2m(r.get_center())
		draw_circle(c + Vector2(13, -13), 5.0, Color("6aa84f") if open else Color("c0392b"))
	var trn := Train.state_at(Game.hour())
	_train_icon.visible = trn.state != "away"
	_train_icon.position = _w2m(Vector2(clampf(trn.x, PLAY_MIN.x, PLAY_MAX.x), Train.TRACK_Z)) - _train_icon.size / 2.0
	_parcel_icon.visible = Game.parcels.size() > 0
	# the player: arrow pointing where they look
	var p := world.player
	var pp := _w2m(Vector2(p.global_position.x, p.global_position.z))
	var yaw := p.rotation.y
	var dir := Vector2(-sin(yaw), -cos(yaw))
	var side := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([pp + dir * 12, pp - dir * 7 + side * 7, pp - dir * 7 - side * 7]), Color("2b6cb0"))
	draw_polyline(PackedVector2Array([pp + dir * 12, pp - dir * 7 + side * 7, pp - dir * 7 - side * 7, pp + dir * 12]), Color.WHITE, 1.5)
