class_name SaloonUpstairs
## Saloon step 2 (owner option A, 2026-12-13): a wooden stair on the right wall up to a U-shaped upper floor
## (back rooms, a gallery along the left wall, the front landing to the balcony) around a void over the main
## hall; exposed roof trusses and a grand chandelier above the void; three rentable rooms and the owner's room.
## Built in code like the hall (SaloonWorld._build_saloon): collisions are StaticBodies under `world.level`,
## so the navmesh bakes the stair and both floors. Coordinates are the saloon's (front wall z 0, back z -16).

const FLOOR_Y := 4.25          ## top of the upper floor (the hall ceiling underside stays Furniture.CEILING_Y)
const EAVE := 7.4
const RIDGE := 9.0
const IN := 5.86               ## inner faces of the side walls; front -0.14, back -15.86
const VOID := Rect2(-4.6, -10.2, 10.46, 7.2) ## open to the roof over the hall (x -4.6..5.86, z -10.2..-3.0)
const STAIR_X := Vector2(4.45, 5.86) ## 1.4 m: wide enough for the navmesh (agent radius 0.4) past the handrail
const STAIR_Z := Vector2(-4.8, -10.2) ## bottom step edge, top (meets the back floor)
const STAIR_STEPS := 18
## Ground-floor area the stair takes, with its foot landing: no furniture there (Furniture / BuildMode).
const STAIR_BLOCK := Rect2(4.2, -10.35, 1.75, 6.75)
const ROOM_CEIL := 7.3
const DOOR_H := 2.2
## Rooms: id -> [rect (x, z), door centre on its corridor wall, owner's]. Rentable rooms come later (Game.rooms).
const ROOMS := {
	"owner": [Rect2(-5.86, -15.86, 4.26, 3.86), Vector3(-3.7, FLOOR_Y, -12.0), true],
	"room1": [Rect2(-1.6, -15.86, 3.8, 3.86), Vector3(0.3, FLOOR_Y, -12.0), false],
	"room2": [Rect2(2.2, -15.86, 3.66, 3.86), Vector3(4.0, FLOOR_Y, -12.0), false],
	"room3": [Rect2(1.4, -3.0, 4.46, 2.86), Vector3(1.4, FLOOR_Y, -1.6), false],
}
const CHANDELIER := Vector3(0.6, 5.7, -6.6)
const TRUSS_Z := [-3.6, -6.6, -9.6]

var world: SaloonWorld
var body: StaticBody3D
var _wood: Material
var _dark: Material
var _plank: Material
var _paper: Material


static func in_void(p: Vector2) -> bool:
	return VOID.has_point(p)


func _init(w: SaloonWorld) -> void:
	world = w


func build() -> void:
	_wood = Visuals.textured("wood_medium", Color("7a5a3e"), 0.5)
	_dark = Visuals.textured("wood_dark", Color("4a3020"), 0.5)
	_plank = Visuals.textured("wood_medium", Color("74583f"), 0.5)
	_paper = Visuals.textured("wood_weathered", Color("a46a43"), 0.6)
	body = StaticBody3D.new()
	body.name = "SaloonUpstairs"
	world.level.add_child(body)
	_floors()
	_stair()
	_railings()
	_outer_walls()
	_rooms()
	_trusses()
	_balcony()
	_lights()
	_furnish()


# ------------------------------------------------------------------ structure
func _slab(x0: float, x1: float, z0: float, z1: float) -> void:
	var size := Vector3(x1 - x0, 0.2, z1 - z0)
	var c := Vector3((x0 + x1) / 2.0, FLOOR_Y - 0.1, (z0 + z1) / 2.0)
	_mesh(size - Vector3(0, 0.02, 0), c - Vector3(0, 0.01, 0), _dark) # the hall's ceiling
	_mesh(Vector3(size.x - 0.02, 0.02, size.z - 0.02), c + Vector3(0, 0.09, 0), _plank) # upstairs planks
	_col(size, c)


func _floors() -> void:
	_slab(-6.1, 6.1, -16.1, VOID.position.y)                     # back: rooms and corridor
	_slab(-6.1, VOID.position.x, VOID.position.y, VOID.end.y)     # gallery over the back bar
	_slab(-6.1, 6.1, VOID.end.y, 0.1)                             # front landing and room 3
	# heavy edge beams around the void (the gallery fascia) and knee braces to the walls
	var y := FLOOR_Y - 0.33
	_mesh(Vector3(VOID.size.x + 0.3, 0.3, 0.3), Vector3(VOID.get_center().x - 0.15, y, VOID.position.y), _dark)
	_mesh(Vector3(VOID.size.x + 0.3, 0.3, 0.3), Vector3(VOID.get_center().x - 0.15, y, VOID.end.y), _dark)
	_mesh(Vector3(0.3, 0.3, VOID.size.y + 0.3), Vector3(VOID.position.x, y, VOID.get_center().y), _dark)
	for z: float in [VOID.position.y, VOID.end.y]:
		var b := _mesh(Vector3(0.14, 1.1, 0.14), Vector3(IN - 0.35, y - 0.45, z), _dark)
		b.rotation.z = -0.75


func _stair() -> void:
	var run := STAIR_Z.x - STAIR_Z.y
	var rise := FLOOR_Y / STAIR_STEPS
	var tread := run / STAIR_STEPS
	var w := STAIR_X.y - STAIR_X.x
	var cx := (STAIR_X.x + STAIR_X.y) / 2.0
	for i in STAIR_STEPS:
		var top := rise * (i + 1)
		var z := STAIR_Z.x - tread * (i + 0.5)
		_mesh(Vector3(w, 0.05, tread + 0.04), Vector3(cx, top - 0.025, z), _wood)          # tread
		_mesh(Vector3(w - 0.04, rise, 0.03), Vector3(cx, top - rise / 2.0, z + tread / 2.0), _dark) # riser
	# stringers and the sloped underside
	var ang := atan2(FLOOR_Y, run)
	var len := sqrt(run * run + FLOOR_Y * FLOOR_Y)
	var mid := Vector3(cx, FLOOR_Y / 2.0, (STAIR_Z.x + STAIR_Z.y) / 2.0)
	for x: float in [STAIR_X.x + 0.04, STAIR_X.y - 0.04]:
		var s := _mesh(Vector3(0.08, 0.34, len), Vector3(x, mid.y - 0.12, mid.z), _dark)
		s.rotation.x = ang
	var under := _mesh(Vector3(w, 0.04, len), mid - Vector3(0, 0.3, 0), _dark)
	under.rotation.x = ang
	# one ramp collider over the step nosings (walkers and the navmesh climb it like a slope)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(w, 0.1, len + 0.1)
	cs.shape = box
	cs.position = mid - Vector3(0, 0.03, 0)
	cs.rotation.x = ang
	body.add_child(cs)
	# open side: newel posts, balusters and a sloped handrail
	var bx := STAIR_X.x + 0.05
	for p: Vector3 in [Vector3(bx, 0.6, STAIR_Z.x - 0.1), Vector3(bx, FLOOR_Y + 0.6, STAIR_Z.y + 0.1)]:
		_mesh(Vector3(0.16, 1.2, 0.16), p, _dark)
		_mesh(Vector3(0.22, 0.1, 0.22), p + Vector3(0, 0.62, 0), _wood)
	for i in range(1, STAIR_STEPS):
		var z := STAIR_Z.x - tread * (i + 0.5)
		var y0 := rise * (i + 1)
		_mesh(Vector3(0.045, 0.9, 0.045), Vector3(bx, y0 + 0.45, z), _wood)
	var rail := _mesh(Vector3(0.08, 0.08, len), mid + Vector3(bx - cx, 0.95, 0), _dark)
	rail.position.x = bx
	rail.rotation.x = ang
	var rc := CollisionShape3D.new()
	var rb := BoxShape3D.new()
	rb.size = Vector3(0.08, 1.0, len)
	rc.shape = rb
	rc.position = Vector3(bx, mid.y + 0.5, mid.z)
	rc.rotation.x = ang
	body.add_child(rc)


## Turned balusters (the `railing` model, 1 m) along one void edge, with a collider.
func _balustrade(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var len := d.length()
	var n := maxi(1, roundi(len))
	var yaw := atan2(-d.z, d.x)
	for i in n:
		var r := world._inst("railing", a + d * ((i + 0.5) / n), yaw, body)
		r.scale.x = len / n
	_col(Vector3(len, 1.05, 0.1) if absf(d.x) > absf(d.z) else Vector3(0.1, 1.05, len), (a + b) / 2.0 + Vector3(0, 0.52, 0))


func _railings() -> void:
	var y := FLOOR_Y
	var e := 0.1 # on the floor edge
	_balustrade(Vector3(VOID.position.x, y, VOID.position.y - e), Vector3(STAIR_X.x - 0.05, y, VOID.position.y - e))
	_balustrade(Vector3(VOID.position.x - e, y, VOID.position.y), Vector3(VOID.position.x - e, y, VOID.end.y))
	_balustrade(Vector3(VOID.position.x, y, VOID.end.y + e), Vector3(ROOMS.room3[0].position.x, y, VOID.end.y + e))


func _outer_walls() -> void:
	var uw := Vector2(1.0, 1.3)
	var win := func(c: float) -> Rect2: return Rect2(c - uw.x / 2.0, 5.75 - uw.y / 2.0, uw.x, uw.y)
	var y0 := FLOOR_Y
	Interiors._wall(body, _paper, true, -0.14, -IN, IN, y0, EAVE, [win.call(-4.3), win.call(4.3), Rect2(-0.62, y0 - 0.05, 1.24, DOOR_H + 0.05)], 0.1)
	Interiors._wall(body, _paper, true, -15.86, -IN, IN, y0, EAVE, [win.call(-3.4), win.call(3.4)], 0.1)
	for x: float in [-IN, IN]:
		Interiors._wall(body, _paper, false, x, -15.86, -0.14, y0, EAVE, [win.call(-2.5), win.call(-7.0), win.call(-11.5)], 0.1)
	for z: float in [-0.14, -15.86]: # gable ends lined in steps under the roof
		for k in 4:
			var ya := EAVE + k * 0.4
			var half := IN * (1.0 - (ya + 0.2 - EAVE) / (RIDGE - EAVE))
			_mesh(Vector3(half * 2.0, 0.4, 0.08), Vector3(0, ya + 0.2, z), _paper)
	# chair rail upstairs, like the hall
	for z: float in [-0.1, -15.82]:
		_mesh(Vector3(IN * 2.0, 0.08, 0.05), Vector3(0, y0 + 1.0, z), _dark)
	# real windows (owner playtest: they read as boarded up): pane, lined reveal and a sash frame inside.
	# [centre along the wall, along x, inner wall centre, outward sign]; same openings as saloon_exterior's
	var bays: Array = [[-4.3, true, -0.14, 1.0], [4.3, true, -0.14, 1.0], [-3.4, true, -15.86, -1.0], [3.4, true, -15.86, -1.0]]
	for x: float in [-IN, IN]:
		for c: float in [-2.5, -7.0, -11.5]:
			bays.append([c, false, x, signf(x)])
	for bay: Array in bays:
		_window_bay(bay[0], bay[1], bay[2], bay[3], uw)


## One upper-floor window: the gap between this 10 cm lining and the exterior cladding (6.12) is lined
## all round, the pane sits in the cladding plane (the model's sash bars and curtains are just inside it),
## and a scaled saloon_window frame finishes it on the room side.
func _window_bay(c: float, along_x: bool, fixed: float, out: float, size: Vector2) -> void:
	var outer := fixed + out * 0.26
	var inner := fixed - out * 0.05
	var depth := absf(outer - inner)
	var mid := (outer + inner) / 2.0
	var yc := 5.75
	var at := func(u: float, y: float, w: float) -> Vector3: return Vector3(u, y, w) if along_x else Vector3(w, y, u)
	var sz := func(su: float, sy: float) -> Vector3: return Vector3(su, sy, depth) if along_x else Vector3(depth, sy, su)
	for sg: float in [-1.0, 1.0]:
		_mesh(sz.call(size.x + 0.1, 0.05), at.call(c, yc + sg * (size.y / 2.0 + 0.025), mid), _wood)
		_mesh(sz.call(0.05, size.y), at.call(c + sg * (size.x / 2.0 + 0.025), yc, mid), _wood)
	var pane := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	pane.mesh = q
	pane.material_override = Visuals.glass()
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.position = at.call(c, yc, outer - out * 0.04)
	pane.rotation.y = 0.0 if along_x else PI / 2.0
	body.add_child(pane)
	var yaw := (0.0 if out > 0.0 else PI) if along_x else out * PI / 2.0
	var frame := world._inst("saloon_window", at.call(c, yc, fixed - out * 0.04), yaw, body)
	frame.scale = Vector3(size.x / 1.4, size.y / 1.6, 1.0)


func _rooms() -> void:
	var y0 := FLOOR_Y
	var door := func(c: float) -> Rect2: return Rect2(c - 0.5, y0 - 0.05, 1.0, DOOR_H + 0.05)
	# back partition along the corridor, with the three room doors
	var back_doors := []
	for id: String in ["owner", "room1", "room2"]:
		back_doors.append(door.call(ROOMS[id][1].x))
	Interiors._wall(body, _paper, true, -12.0, -IN, IN, y0, ROOM_CEIL, back_doors, 0.12)
	for x: float in [-1.6, 2.2]:
		Interiors._wall(body, _paper, false, x, -15.86, -12.0, y0, ROOM_CEIL, [], 0.12)
	# room 3 at the front right: its back wall faces the void, its door opens on the landing
	var r3: Rect2 = ROOMS.room3[0]
	Interiors._wall(body, _paper, true, r3.position.y, r3.position.x, IN, y0, ROOM_CEIL, [], 0.12)
	Interiors._wall(body, _paper, false, r3.position.x, r3.position.y, -0.14, y0, ROOM_CEIL, [door.call(ROOMS.room3[1].z)], 0.12)
	# flat ceilings over the rooms (the corridor, gallery and landing stay open to the trusses)
	_mesh(Vector3(IN * 2.0, 0.1, 3.9), Vector3(0, ROOM_CEIL + 0.05, -13.93), _dark)
	_mesh(Vector3(IN - r3.position.x, 0.1, r3.size.y), Vector3((IN + r3.position.x) / 2.0, ROOM_CEIL + 0.05, r3.get_center().y), _dark)
	for id: String in ROOMS:
		var d: Vector3 = ROOMS[id][1]
		var sd := SwingDoor.panel(1.0)
		sd.position = d
		sd.rotation.y = -PI / 2.0 if id == "room3" else 0.0 # the corridor / landing side is the door's outside (+Z)
		body.add_child(sd)
		# number plate over the door
		var plate := world._label("PATRON" if ROOMS[id][2] else id.trim_prefix("room"), 40, Color("f3e3bd"), body,
			d + (Vector3(-0.08, DOOR_H + 0.25, 0) if id == "room3" else Vector3(0, DOOR_H + 0.25, 0.08)), -PI / 2.0 if id == "room3" else 0.0)
		plate.pixel_size = 0.004
		if ROOMS[id][2]:
			plate.text = tr("ROOM_OWNER_PLATE")


func _trusses() -> void:
	var slope := (RIDGE - EAVE) / 6.12
	var ang := atan(slope)
	for z: float in TRUSS_Z + [-12.0]:
		if z > -11.0:
			_mesh(Vector3(IN * 2.0, 0.26, 0.24), Vector3(0, EAVE - 0.15, z), _dark)   # tie beam
			_mesh(Vector3(0.2, RIDGE - EAVE, 0.2), Vector3(0, (EAVE + RIDGE) / 2.0 - 0.05, z), _dark) # king post
		for sg: float in [-1.0, 1.0]: # rafters just under the roof boards
			var r := _mesh(Vector3(IN + 0.2, 0.22, 0.18), Vector3(sg * IN / 2.0, RIDGE - slope * IN / 2.0 + 0.0, z), _dark)
			r.rotation.z = -sg * ang
			if z > -11.0:
				var st := _mesh(Vector3(0.12, 1.0, 0.12), Vector3(sg * 1.6, EAVE + 0.45, z), _dark) # struts
				st.rotation.z = sg * 0.6
	_mesh(Vector3(0.22, 0.22, 16.0), Vector3(0, RIDGE - 0.2, -8.0), _dark) # ridge beam


func _balcony() -> void:
	var d := SwingDoor.panel(1.2)
	d.position = Vector3(0, FLOOR_Y, 0.02)
	body.add_child(d) # outside (+Z) is the balcony
	_col(Vector3(12.74, 0.2, 2.63), Vector3(0, 4.1, 1.44))       # the model's deck
	_col(Vector3(12.74, 1.2, 0.12), Vector3(0, 4.8, 2.67))       # front railing
	for x: float in [-6.31, 6.31]:
		_col(Vector3(0.12, 1.2, 2.55), Vector3(x, 4.8, 1.4))


func _lights() -> void:
	world._inst("chandelier", CHANDELIER, 0.0, body).scale = Vector3.ONE * 1.7 # the grand chandelier over the hall
	_mesh(Vector3(0.03, EAVE - 0.15 - CHANDELIER.y, 0.03), Vector3(CHANDELIER.x, (EAVE - 0.15 + CHANDELIER.y) / 2.0, CHANDELIER.z), world._mat("55504a"))
	world._light(CHANDELIER - Vector3(0, 1.3, 0), 2.2, 11.0)
	for p: Array in [[Vector3(-IN, 5.9, -6.6), -PI / 2.0], [Vector3(IN, 5.9, -11.2), PI / 2.0], [Vector3(-3.0, 5.9, -0.16), 0.0]]:
		world._inst("wall_lamp", p[0], p[1], body)
		world._light(p[0] + Vector3(0, 0.1, 0) - Vector3(sin(p[1]), 0, cos(p[1])) * 0.3, 0.8, 5.0)


const LET_ORDER := ["room1", "room2", "room3"] ## the "rooms" upgrade opens them in this order
var _guests: Node3D
const GUEST_SPOTS := {
	"room1": [Vector2(-0.1, -15.55), Vector2(-1.0, -12.8), Vector2(-0.95, -14.3)],
	"room2": [Vector2(4.4, -15.55), Vector2(5.4, -12.8), Vector2(5.25, -14.3)],
	"room3": [Vector2(4.4, -2.65), Vector2(3.0, -1.0), Vector2(5.25, -2.0)],
}


static func is_let(id: String) -> bool:
	var i := LET_ORDER.find(id)
	return i >= 0 and i < Game.upgrade_level("rooms")


## A let room shows its traveller: a carpet bag (trunk), a hat on the bed and a lamp left on.
func sync_guests() -> void:
	if not is_instance_valid(_guests):
		return
	for c in _guests.get_children():
		c.queue_free()
	for id: String in LET_ORDER:
		if not is_let(id):
			continue
		var g: Array = GUEST_SPOTS[id] # nightstand, bag on the floor, hat on the bed
		world._inst("lantern", Vector3(g[0].x, FLOOR_Y + 0.62, g[0].y), 0.0, _guests)
		world._inst("suitcase", Vector3(g[1].x, FLOOR_Y, g[1].y), 0.5, _guests)
		world._inst("hat_cowboy", Vector3(g[2].x, FLOOR_Y + 0.62, g[2].y), 0.7, _guests)
		var l := OmniLight3D.new()
		l.light_color = Color("ffc070")
		l.light_energy = 0.9
		l.omni_range = 4.0
		l.position = Vector3(g[0].x, FLOOR_Y + 1.1, g[0].y)
		_guests.add_child(l)


func _furnish() -> void:
	var y := FLOOR_Y
	# [model, x, z, yaw, collider size or ZERO]
	var items := [
		# the owner's room: bed, desk, safe, wardrobe
		["bed", -4.9, -14.75, 0.0, Vector3(1.05, 0.6, 2.08)], ["nightstand", -4.05, -15.55, 0.0, Vector3.ZERO],
		["desk", -2.45, -15.45, 0.0, Vector3(1.5, 0.86, 0.76)], ["safe", -2.05, -12.55, PI, Vector3(0.7, 0.9, 0.66)],
		["wardrobe", -5.52, -12.9, PI / 2.0, Vector3(0.62, 2.0, 1.08)], ["rug", -3.6, -13.9, 0.0, Vector3.ZERO],
		["lantern", -2.1, -15.45, 0.0, Vector3.ZERO],
		# room 1
		["bed", -0.95, -14.75, 0.0, Vector3(1.05, 0.6, 2.08)], ["nightstand", -0.1, -15.55, 0.0, Vector3.ZERO],
		["washbasin", 1.65, -15.6, 0.0, Vector3(0.7, 1.0, 0.45)], ["chair", 1.6, -12.7, PI, Vector3.ZERO], ["trunk", 1.6, -13.9, -PI / 2.0, Vector3(0.9, 0.7, 0.88)],
		# room 2
		["bed", 5.25, -14.75, 0.0, Vector3(1.05, 0.6, 2.08)], ["nightstand", 4.4, -15.55, 0.0, Vector3.ZERO],
		["washbasin", 2.75, -15.6, 0.0, Vector3(0.7, 1.0, 0.45)], ["chair", 2.8, -12.7, PI, Vector3.ZERO],
		# room 3 (front right)
		["bed", 5.25, -1.6, PI, Vector3(1.05, 0.6, 2.08)], ["nightstand", 4.4, -2.65, 0.0, Vector3.ZERO],
		["washbasin", 2.2, -2.7, PI, Vector3(0.7, 1.0, 0.45)],
		# the balcony (outside the front wall, deck z 0.13..2.75): two benches facing the street (owner playtest:
		# the bench used to stand on the landing, inside)
		["bench", -3.2, 1.95, PI, Vector3(1.8, 0.5, 0.42)], ["bench", 3.2, 1.95, PI, Vector3(1.8, 0.5, 0.42)],
	]
	for it: Array in items:
		var p := Vector3(it[1], y, it[2])
		if it[4] == Vector3.ZERO:
			world._inst(it[0], p, it[3], body)
		else:
			world._prop(it[0], p, it[3], it[4], body)
	for p: Array in [[Vector3(-4.0, y + 1.7, -11.94), 0.0], [Vector3(1.2, y + 1.7, -11.94), 0.0], [Vector3(-5.82, y + 1.7, -4.6), PI / 2.0]]:
		world._inst("picture_frame", p[0], p[1], body)
	# the owner's bed: sleep through the morning until opening time
	var bed := Interactable.make(Vector3(1.1, 0.7, 2.1))
	bed.position = Vector3(-4.9, y + 0.35, -14.75)
	bed.collision_layer = 8
	body.add_child(bed)
	bed.prompt_fn = func(_p: Player) -> String:
		return tr("PROMPT_SLEEP") if Game.phase == Game.Phase.PREP and Game.prep_time < Game.PREP_LENGTH - 5.0 else ""
	bed.interacted.connect(func(_p: Player) -> void:
		if Game.phase == Game.Phase.PREP:
			Game.prep_time = Game.PREP_LENGTH - 2.0
			Game.notify(tr("NOTE_SLEPT")))
	_guests = Node3D.new()
	_guests.name = "Guests"
	body.add_child(_guests)
	Game.upgrades_changed.connect(sync_guests)
	sync_guests()
	# room doors: let rooms (Game "rooms" upgrade, LET_ORDER) show their guest; the others wait for the upgrade
	for id: String in ROOMS:
		if ROOMS[id][2]:
			continue
		var sign := Interactable.make(Vector3(0.6, 0.4, 0.2))
		var d: Vector3 = ROOMS[id][1]
		sign.position = d + (Vector3(-0.12, 1.5, 0.6) if id == "room3" else Vector3(0.75, 1.5, 0.12))
		sign.collision_layer = 8
		body.add_child(sign)
		var rid := id
		sign.prompt_fn = func(_p: Player) -> String:
			return (tr("PROMPT_ROOM_LET") if is_let(rid) else tr("PROMPT_ROOM")) % rid.trim_prefix("room")
		sign.interacted.connect(func(_p: Player) -> void:
			Game.notify(tr("NOTE_ROOM_LET") % Game.room_rent() if is_let(rid) else tr("NOTE_ROOM_SOON")))


# ------------------------------------------------------------------ helpers
func _mesh(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	body.add_child(m)
	return m


func _col(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	body.add_child(cs)
