class_name Town
## Dusty Spur layout. Every hard-coded exterior coordinate in the scripts is a *design*
## position, measured on the original compact town; `Town.at()` turns it into a world position.
## The town keeps its order, orientation and zones, only the open space between lots grows:
## - each lot (a building with its porch, yard or pen) moves as one rigid block, so models,
##   doors, interiors and anything placed against a building keep their exact offsets;
## - open ground is stretched by `wx` (x) and `wz` (piecewise z: wider main street, more room
##   behind the rows and before the station), both monotonic with slope >= 1, so a point
##   between two lots always stays between them.
## The saloon lot sits at the origin and never moves. HTD_COMPACT_TOWN=1 restores the old layout
## (before/after captures).

const SPREAD_X := 1.6
## [design z, world z] knots; slope 1 inside the building bands, steeper in the open bands.
const Z_KNOTS := [[-4.0, -4.0], [2.5, 2.5], [12.0, 18.4], [21.0, 27.4], [25.0, 37.4], [40.0, 52.4]]
const Z_SLOPE_BELOW := 1.5 ## behind the south row
const Z_SLOPE_ABOVE := 1.0 ## beyond the railway
## lot -> [anchor (x, z), rect (x0, z0, x1, z1)] in design coordinates. First match wins.
const LOTS := {
	"saloon": [Vector2(0, 0), [-8.0, -17.0, 8.0, 5.5]],
	"undertaker": [Vector2(-27, 16.6), [-31.9, 12.0, -22.9, 21.3]],
	"bank": [Vector2(-18, 16.6), [-21.5, 12.0, -14.5, 20.5]],
	"post_office": [Vector2(-9, 16.6), [-13.7, 11.8, -4.3, 21.6]],
	"general_store": [Vector2(1, 16.6), [-3.85, 11.8, 6.4, 21.7]],
	"sheriff": [Vector2(11, 16.6), [6.6, 12.4, 15.5, 22.2]],
	"hotel": [Vector2(21, 16.6), [17.0, 12.0, 25.0, 20.5]],
	"offices": [Vector2(-13, -2.2), [-17.1, -8.5, -8.9, 2.5]],
	"barber": [Vector2(13.5, -2.2), [9.0, -6.2, 18.0, 2.5]],
	"church": [Vector2(46, 8), [36.0, 3.0, 55.0, 17.0]], # with the churchyard
	"station": [Vector2(-6, 29.6), [-14.0, 24.0, 1.0, 36.0]], # with the robbery platform
	"stable": [Vector2(14, 30.6), [8.0, 25.0, 24.0, 36.0]], # with the yard behind it
	"tower_north": [Vector2(4, 34), [1.8, 32.0, 6.2, 36.0]],
	"tower_south": [Vector2(25, -4), [22.8, -6.0, 27.2, -2.0]],
	"pasture": [Vector2(-24, -6), [-31.5, -10.0, -21.5, 1.0]], # windmill, coop and pens
	"ranch_stable": [Vector2(-30, -16), [-38.0, -21.0, -22.0, -10.2]],
	"wagon": [Vector2(-20.5, 3), [-24.3, 1.2, -16.7, 4.8]],
	"camp": [Vector2(28, 15.5), [25.0, 10.0, 33.5, 19.5]], # tent, campfire, chicken yard
	# before "mine": its design rect reaches this corner (first match wins); in world space the lots stay apart
	"gunsmith": [Vector2(31.7, -2.2), [27.5, -11.2, 35.9, 2.5]], # east end of the south row (owner concept)
	"mine": [Vector2(43.75, -15.0), [31.0, -30.5, 61.0, -1.0]], # out of town against the south-east cliff (Mine)
}

static var _compact := -1


static func compact() -> bool:
	if _compact < 0:
		_compact = 1 if OS.get_environment("HTD_COMPACT_TOWN") == "1" else 0
	return _compact == 1


## Open-ground x stretch.
static func wx(x: float) -> float:
	return x if compact() else x * SPREAD_X


## Open-ground z stretch.
static func wz(z: float) -> float:
	if compact():
		return z
	var first: Array = Z_KNOTS[0]
	if z <= first[0]:
		return first[1] + (z - first[0]) * Z_SLOPE_BELOW
	for i in range(1, Z_KNOTS.size()):
		var a: Array = Z_KNOTS[i - 1]
		var b: Array = Z_KNOTS[i]
		if z <= b[0]:
			return lerpf(a[1], b[1], (z - a[0]) / (b[0] - a[0]))
	var last: Array = Z_KNOTS[Z_KNOTS.size() - 1]
	return last[1] + (z - last[0]) * Z_SLOPE_ABOVE


## The lot a design point belongs to ("" = open ground).
static func lot_at(x: float, z: float) -> String:
	for id: String in LOTS:
		var r: Array = LOTS[id][1]
		if x >= r[0] and x <= r[2] and z >= r[1] and z <= r[3]:
			return id
	return ""


## World displacement of a lot (rigid move).
static func shift(lot: String) -> Vector3:
	var a: Vector2 = LOTS[lot][0]
	return Vector3(wx(a.x) - a.x, 0, wz(a.y) - a.y)


## Design position -> world position (y untouched).
static func at(p: Vector3) -> Vector3:
	if compact():
		return p
	var lot := lot_at(p.x, p.z)
	if lot != "":
		return p + shift(lot)
	return Vector3(wx(p.x), p.y, wz(p.z))


## Same for an (x, z) pair.
static func at2(p: Vector2) -> Vector2:
	var w := at(Vector3(p.x, 0, p.y))
	return Vector2(w.x, w.z)


## Design rectangle (x, z) -> world rectangle through its corners.
static func rect(r: Rect2) -> Rect2:
	var a := at2(r.position)
	var b := at2(r.end)
	return Rect2(a.min(b), (b - a).abs())


## A list of design positions.
static func all(points: Array) -> Array:
	return points.map(func(p: Vector3) -> Vector3: return at(p))
