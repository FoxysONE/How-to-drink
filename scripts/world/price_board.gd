class_name PriceBoard
extends Node3D
## The chalk price board inside the saloon (owner playtest 2026-12-13: "a board with the saloon's prices").
## Hung on the front wall between the left window and the doors, facing the hall. Lists what can be served
## right now (house taps + drinks in stock) at the price a customer pays (Customer.deliver). Rewritten only
## when the text changes (checked twice a second).

const SIZE := Vector2(0.86, 1.35) ## fits between the open/closed sign (x 1.3..2.2) and the right window (x 3.2..)
const MAX_LINES := 11

var _lines: Label3D
var _last := ""
var _t := 0.0


## Board at `pos` (centre of its face), its face toward local -Z rotated by `yaw`.
static func make(pos: Vector3, yaw: float, title_font: Font) -> PriceBoard:
	var b := PriceBoard.new()
	b.name = "PriceBoard"
	b.position = pos
	b.rotation.y = yaw
	var frame := Visuals.textured("wood_dark", Color("4a3020"), 0.5)
	var slate := StandardMaterial3D.new()
	slate.albedo_color = Color("1f2620")
	slate.roughness = 1.0
	b._box(Vector3(SIZE.x, SIZE.y, 0.03), Vector3.ZERO, slate)
	for y: float in [SIZE.y / 2, -SIZE.y / 2]:
		b._box(Vector3(SIZE.x + 0.1, 0.06, 0.04), Vector3(0, y, 0.0), frame)
	for x: float in [SIZE.x / 2, -SIZE.x / 2]:
		b._box(Vector3(0.06, SIZE.y + 0.1, 0.04), Vector3(x, 0, 0.0), frame)
	var title := b._text(TranslationServer.translate("BAR_TITLE").to_upper(), 42, Vector3(0, SIZE.y / 2 - 0.16, -0.03), title_font)
	title.modulate = Color("f2c94c")
	b._lines = b._text("", 28, Vector3(0, SIZE.y / 2 - 0.3, -0.03), null)
	b._lines.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	b._lines.autowrap_mode = TextServer.AUTOWRAP_OFF
	b._lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return b


func _box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	add_child(m)


func _text(text: String, size: int, pos: Vector3, font: Font) -> Label3D:
	var l := Label3D.new()
	l.text = text
	if font:
		l.font = font
	l.font_size = size
	l.pixel_size = 0.0022
	l.modulate = Color("e8e4d8") # chalk
	l.outline_size = 0
	l.position = pos
	l.rotation.y = PI # Label3D reads along +Z: turn it to face the board's front (-Z)
	l.double_sided = false
	add_child(l)
	return l


func _ready() -> void:
	refresh()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.5
		refresh()


## Today's board text: one "Name ..... N $" line per drink that can be served now (taps first).
static func board_text() -> String:
	var rows: Array[String] = []
	var ids: Array = Catalog.all_ids()
	ids.sort_custom(func(a: String, b: String) -> bool:
		return int(Game.DRINKS[a].infinite) > int(Game.DRINKS[b].infinite))
	for id: String in ids:
		var d: Dictionary = Game.DRINKS[id]
		if Catalog.lock_reason(id) != "" or Game.stock(id) <= 0:
			continue
		var price := roundi(d.price * Game.skill_mult("earnings"))
		var label := TranslationServer.translate(d.name)
		var dots := maxi(2, 20 - label.length() - str(price).length())
		rows.append("%s %s %d $" % [label, ".".repeat(dots), price])
		if rows.size() >= MAX_LINES:
			break
	return "\n".join(rows)


func refresh() -> void:
	var text := board_text()
	if text != _last:
		_last = text
		_lines.text = text
