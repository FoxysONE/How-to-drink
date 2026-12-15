class_name SaloonCellar
extends Node3D
## The saloon's cellar and its clandestine game room (owner's concept sheet "SALOON - LA CAVE", 2026-12-13):
## a two-leaf trapdoor in the floor behind the bar opens on a plank stair down to a stone cellar (casks, a wine
## rack, crates and the liquor stock shelves, whose bottles follow Game.inventory), and through a stone arch hung
## with red curtains, a card room with a green-felt table, three regulars and a pendant lamp.
## Since 2026-12-14 the card room is a real casino (GambleTable): blackjack at the felt with a dealer in seat 3,
## Snake-Eyes Sam's dice on his barrel, a roulette table with its croupier by the back wall.
## Built by SaloonWorld._ready (one hook) after the town ground: it cuts its stairwell out of the hall floor and
## its volume out of the ground collider (any box collider in the way), and the hall's floor planes over the hatch.
## Its own bodies hang under this node, not under world.level, so the navmesh never covers the hatch or the cellar
## (customers and staff stay upstairs). Props: tools/forge/families/cellar.py. Saloon coordinates (hall floor y 0).

const FLOOR_Y := -2.7
const CEIL_Y := -0.2  ## underside of the hall floor slab
const HATCH := Rect2(-5.26, -6.5, 0.8, 3.3) ## the opening behind the bar (x, z): between the back bar and the counter
const STAIR_X := -4.86 ## centre line of the stair (1 m wide)
const STAIR_TOP_Z := -3.2
const STAIR_RUN := 3.6
const CELLAR := Rect2(-5.4, -10.9, 4.9, 7.9) ## storage room (x -5.4..-0.5, z -10.9..-3.0)
const GAME_ROOM := Rect2(-0.1, -10.9, 5.7, 6.3) ## card room (x -0.1..5.6, z -10.9..-4.6)
const ARCH_Z := -7.8 ## the 1.6 m arch through the dividing wall (x -0.5..-0.1)
const WALL_T := 0.3
const CARD_TABLE := Vector3(2.75, FLOOR_Y, -7.9)
const DEALER_SEAT := 3 ## the blackjack dealer's chair at the card table (the owner's is 0)
const DICE_BARREL := Vector3(5.15, FLOOR_Y + 0.95, -9.4) ## top centre of Sam's barrel, where the dice land
const ROULETTE := Vector3(1.0, FLOOR_Y, -9.95) ## roulette table centre, on the floor
## Stock shelves: [position on the cellar floor, yaw]; each has 4 levels of SLOTS_PER_LEVEL bottles.
const SHELVES := [[Vector3(-3.7, FLOOR_Y, -10.68), PI], [Vector3(-1.9, FLOOR_Y, -10.68), PI],
	[Vector3(-0.72, FLOOR_Y, -4.6), PI / 2]]
const BAR_SHELF := [Vector3(4.1, FLOOR_Y, -10.68), PI] ## the card room's own bottles (decor, not the stock)
const SHELF_LEVELS := [0.1, 0.6, 1.1, 1.6]
const SLOTS_PER_LEVEL := 10
const SERVINGS_PER_BOTTLE := 2 ## one bottle shown per 2 servings in stock (at least one, at most MAX_PER_DRINK)
const MAX_PER_DRINK := 8
const BOTTLE_BY_FAMILY := {"beer": "bottle_beer", "whiskey": "bottle_whiskey", "cocktail": "bottle_round",
	"craft": "bottle_spirit", "legendary": "bottle_wine"}
const GLASS_KEY := {"bottle_beer": "glass", "bottle_whiskey": "glass_amber", "bottle_round": "glass_clear",
	"bottle_spirit": "glass_clear", "bottle_wine": "glass"}

var world: SaloonWorld
var hatch_open := false
var hatch: Interactable ## the E target over the opening
var leaves: Array[StaticBody3D] = []
var shown := {} ## drink id -> bottles on the shelves (shelf display, see refresh_stock)
var _bottles: Array[MultiMeshInstance3D] = []
var _stock_sig := ""
var _poll := 0.0
var _stone: Material
var _floor_mat: Material
var _wood_dark: Material
var _body: StaticBody3D
var regulars := {} ## CardDuel.REGULARS id -> CharacterVisual at the card table
var slate: Label3D ## the house challenges, in chalk
var roulette: Node3D ## the wheel (GambleTable.make_wheel)
var felt_cards: Array[Sprite3D] = [] ## the cards left on the felt (decor, hidden while blackjack is dealt)
var rules: Label3D
var _talk := SituationGate.new()
var _talk_rng := RandomNumberGenerator.new()


static func make(w: SaloonWorld) -> SaloonCellar:
	var c := SaloonCellar.new()
	c.name = "SaloonCellar"
	c.world = w
	w.add_child(c)
	c.build()
	return c


func build() -> void:
	_stone = Visuals.textured("stone_bricks", Color("8a7462"), 0.55)
	_floor_mat = Visuals.textured("stone_tiles", Color("76604e"), 0.5)
	_wood_dark = Visuals.textured("wood_dark", Color("4a3020"), 0.5)
	_body = StaticBody3D.new()
	_body.name = "CellarBody"
	add_child(_body)
	_cut_openings()
	_shell()
	_stair()
	_hatch()
	_storage()
	_game_room()
	_lights()
	refresh_stock()


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = 0.5
		refresh_stock()


# ------------------------------------------------------------------ openings in the hall floor and the ground
## Splits every box collider of the world that crosses `vol` around the rect `r` (x, z), and every floor plane
## (PlaneMesh at y ~0) over the hatch: the hall floor and the town ground both get their hole.
func _cut_openings() -> void:
	var hole_vol := AABB(Vector3(HATCH.position.x, -0.3, HATCH.position.y), Vector3(HATCH.size.x, 0.25, HATCH.size.y))
	var room := Rect2(CELLAR.position - Vector2(WALL_T, WALL_T), Vector2(GAME_ROOM.end.x - CELLAR.position.x + 2 * WALL_T, CELLAR.size.y + 2 * WALL_T))
	var room_vol := AABB(Vector3(room.position.x, FLOOR_Y - 0.4, room.position.y), Vector3(room.size.x, CEIL_Y - 0.01 - FLOOR_Y + 0.4, room.size.y))
	for pass_vol: Array in [[room_vol, room], [hole_vol, HATCH]]: # the ground under the rooms, then the stairwell
		for body: Node in world.level.find_children("*", "StaticBody3D", true, false):
			for cs: Node in body.get_children():
				if cs is CollisionShape3D and (cs as CollisionShape3D).shape is BoxShape3D:
					_cut_box(cs, pass_vol[0], pass_vol[1])
	for n: Node in world.get_children() + world.level.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is PlaneMesh:
			_cut_plane(n, HATCH)


func _cut_box(cs: CollisionShape3D, vol: AABB, r: Rect2) -> void:
	var xf := cs.global_transform
	if not xf.basis.is_equal_approx(Basis.IDENTITY):
		return
	var size: Vector3 = (cs.shape as BoxShape3D).size
	var box := AABB(xf.origin - size / 2.0, size)
	if not box.intersects(vol):
		return
	var parent := cs.get_parent() as Node3D
	for piece: AABB in _around(box, r):
		var n := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = piece.size
		n.shape = b
		parent.add_child(n)
		n.global_position = piece.get_center()
	parent.remove_child(cs)
	cs.queue_free()


## Up to four boxes covering `box` minus the column over rect `r` (x, z).
static func _around(box: AABB, r: Rect2) -> Array[AABB]:
	var out: Array[AABB] = []
	var x0 := maxf(box.position.x, r.position.x)
	var x1 := minf(box.end.x, r.end.x)
	var z0 := box.position.z
	var z1 := box.end.z
	if r.position.x > box.position.x: # left strip, full depth
		out.append(AABB(box.position, Vector3(r.position.x - box.position.x, box.size.y, box.size.z)))
	if r.end.x < box.end.x: # right strip
		out.append(AABB(Vector3(r.end.x, box.position.y, z0), Vector3(box.end.x - r.end.x, box.size.y, box.size.z)))
	if r.position.y > z0: # front and back between them
		out.append(AABB(Vector3(x0, box.position.y, z0), Vector3(x1 - x0, box.size.y, r.position.y - z0)))
	if r.end.y < z1:
		out.append(AABB(Vector3(x0, box.position.y, r.end.y), Vector3(x1 - x0, box.size.y, z1 - r.end.y)))
	return out.filter(func(a: AABB) -> bool: return a.size.x > 0.001 and a.size.z > 0.001)


func _cut_plane(mi: MeshInstance3D, r: Rect2) -> void:
	var pm := mi.mesh as PlaneMesh
	if absf(mi.global_position.y) > 0.05 or not mi.global_transform.basis.is_equal_approx(Basis.IDENTITY):
		return
	var c := mi.global_position
	var box := AABB(Vector3(c.x - pm.size.x / 2.0, -0.01, c.z - pm.size.y / 2.0), Vector3(pm.size.x, 0.02, pm.size.y))
	if not Rect2(box.position.x, box.position.z, box.size.x, box.size.z).encloses(r):
		return
	var parent := mi.get_parent()
	for piece: AABB in _around(box, r):
		var m := MeshInstance3D.new()
		var p := PlaneMesh.new()
		p.size = Vector2(piece.size.x, piece.size.z)
		m.mesh = p
		m.material_override = mi.material_override
		m.cast_shadow = mi.cast_shadow
		parent.add_child(m)
		m.global_position = Vector3(piece.get_center().x, c.y, piece.get_center().z)
	parent.remove_child(mi)
	mi.queue_free()


# ------------------------------------------------------------------ shell
func _wall(size: Vector3, centre: Vector3, mat: Material = null, solid := true) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat if mat else _stone
	m.position = centre
	add_child(m)
	if solid:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		cs.shape = b
		cs.position = centre
		_body.add_child(cs)
	return m


func _shell() -> void:
	var h := CEIL_Y - FLOOR_Y
	var yc := FLOOR_Y + h / 2.0
	var a := CELLAR
	var g := GAME_ROOM
	var t := WALL_T
	var x0 := a.position.x - t
	var x1 := g.end.x + t
	var z0 := a.position.y - t
	# floor (both rooms) and the ceiling under the hall floor, open over the stair
	_wall(Vector3(x1 - x0, 0.3, a.size.y + 2 * t), Vector3((x0 + x1) / 2.0, FLOOR_Y - 0.15, a.get_center().y), _floor_mat)
	var ceil := AABB(Vector3(x0, CEIL_Y, z0), Vector3(x1 - x0, 0.17, a.size.y + 2 * t))
	for piece: AABB in _around(ceil, HATCH):
		_wall(piece.size, piece.get_center(), _wood_dark, false)
	for x: float in [-3.6, -1.6, 1.4, 3.4]: # joists under the planks
		_wall(Vector3(0.18, 0.22, a.size.y + 2 * t), Vector3(x, CEIL_Y - 0.11, a.get_center().y), _wood_dark, false)
	for z: float in [-5.2, -9.0]: # cross beams in each room (the one over the stair stops short of it)
		var bx0 := HATCH.end.x + 0.2 if z > STAIR_TOP_Z - STAIR_RUN else a.position.x
		_wall(Vector3(a.end.x - bx0, 0.24, 0.22), Vector3((a.end.x + bx0) / 2.0, CEIL_Y - 0.33, z), _wood_dark, false)
	_wall(Vector3(g.size.x, 0.24, 0.22), Vector3(g.get_center().x, CEIL_Y - 0.33, -9.2), _wood_dark, false)
	# storage room: left, front, back walls
	_wall(Vector3(t, h, a.size.y + 2 * t), Vector3(a.position.x - t / 2.0, yc, a.get_center().y))
	_wall(Vector3(a.size.x + 2 * t, h, t), Vector3(a.get_center().x, yc, a.end.y + t / 2.0))
	_wall(Vector3(x1 - x0, h, t), Vector3((x0 + x1) / 2.0, yc, a.position.y - t / 2.0))
	# card room: front and right walls
	_wall(Vector3(g.size.x + t, h, t), Vector3(g.get_center().x + t / 2.0, yc, g.end.y + t / 2.0))
	_wall(Vector3(t, h, g.size.y + 2 * t), Vector3(g.end.x + t / 2.0, yc, g.get_center().y))
	# dividing wall (x -0.5..-0.1) with the arch passage around ARCH_Z
	var dx := (a.end.x + g.position.x) / 2.0
	var dw := g.position.x - a.end.x
	var jamb := 1.22 # the arch model's half width (opening 0.8 + jamb blocks)
	_wall(Vector3(dw, h, ARCH_Z - jamb - a.position.y), Vector3(dx, yc, (a.position.y + ARCH_Z - jamb) / 2.0))
	_wall(Vector3(dw, h, a.end.y - ARCH_Z - jamb), Vector3(dx, yc, (a.end.y + ARCH_Z + jamb) / 2.0))
	for s: float in [-1.0, 1.0]: # the jambs' colliders, and the lintel over the 2.2 m passage
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.52, h, jamb - 0.8)
		cs.shape = b
		cs.position = Vector3(dx, yc, ARCH_Z + s * (0.8 + (jamb - 0.8) / 2.0))
		_body.add_child(cs)
	var lc := CollisionShape3D.new()
	var lb := BoxShape3D.new()
	lb.size = Vector3(0.52, h - 2.2, 1.6)
	lc.shape = lb
	lc.position = Vector3(dx, FLOOR_Y + 2.2 + lb.size.y / 2.0, ARCH_Z)
	_body.add_child(lc)
	_prop("cellar_arch", Vector3(dx, FLOOR_Y, ARCH_Z), PI / 2)
	for s: float in [1.0, -1.0]: # red curtains drawn back on the card-room side
		_prop("cellar_curtain", Vector3(g.position.x + 0.06, FLOOR_Y, ARCH_Z + s * 1.0), s * PI / 2)


## A solid prop gets its own StaticBody (model + box): a pushed barrel or crate (PropReact) then takes its
## collider along instead of leaving an invisible wall where it stood (owner playtest 2026-12-14).
func _prop(model: String, pos: Vector3, yaw: float, size := Vector3.ZERO, parent: Node = null) -> Node3D:
	var n: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
	var at: Node = parent if parent else self
	if size != Vector3.ZERO:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation.y = yaw
		at.add_child(body)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		cs.shape = b
		cs.position = Vector3(0, size.y / 2.0, 0)
		body.add_child(cs)
		body.add_child(n)
	else:
		n.position = pos
		n.rotation.y = yaw
		at.add_child(n)
	Visuals.texture(n)
	return n


# ------------------------------------------------------------------ stair and trapdoor
func _stair() -> void:
	var foot := STAIR_TOP_Z - STAIR_RUN
	_prop("cellar_stair", Vector3(STAIR_X, FLOOR_Y, foot), 0.0)
	# one ramp collider along the nosings (like SaloonUpstairs): from the floor just before the first step to
	# the top tread, which is level with the hall floor
	var rise := -FLOOR_Y
	var tread := STAIR_RUN / 10.0
	var z_low := foot - tread
	var z_high := STAIR_TOP_Z - tread
	var ang := atan2(rise, z_high - z_low)
	var len := Vector2(z_high - z_low, rise).length()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.0, 0.1, len)
	cs.shape = b
	cs.position = Vector3(STAIR_X, FLOOR_Y + rise / 2.0 - 0.06, (z_low + z_high) / 2.0)
	cs.rotation.x = -ang
	_body.add_child(cs)
	var top := CollisionShape3D.new() # the top tread
	var tb := BoxShape3D.new()
	tb.size = Vector3(1.0, 0.1, tread + 0.05)
	top.shape = tb
	top.position = Vector3(STAIR_X, -0.05, STAIR_TOP_Z - tread / 2.0)
	_body.add_child(top)
	var rail := CollisionShape3D.new() # the handrail side (+x), so nobody steps off into the cellar
	var rb := BoxShape3D.new()
	# 0.8 m shorter at the foot: a full-length tilted box poked its top corner out to z -7.46 at waist height and
	# caught the owner stepping off the last step (owner playtest 2026-12-14)
	rb.size = Vector3(0.08, 1.0, len - 0.8)
	rail.shape = rb
	var up_slope := Vector3(0, sin(ang), cos(ang)) * 0.4
	rail.position = Vector3(STAIR_X + 0.46, FLOOR_Y + rise / 2.0 + 0.5, (z_low + z_high) / 2.0) + up_slope
	rail.rotation.x = -ang
	_body.add_child(rail)
	# stone stairwell wall on the open side above the cellar's front part (under the counter)
	_wall(Vector3(0.12, 0.6, HATCH.size.y), Vector3(HATCH.end.x + 0.06, CEIL_Y - 0.3, HATCH.get_center().y), _wood_dark, false)


## Two plank leaves hinged on the counter side; E on the opening opens or closes them (both ways).
func _hatch() -> void:
	var half := HATCH.size.y / 2.0
	for i in 2:
		var leaf := StaticBody3D.new()
		leaf.name = "HatchLeaf%d" % i
		leaf.position = Vector3(HATCH.end.x, 0.0, HATCH.end.y - half * (i + 0.5))
		leaf.rotation.y = PI # hinged on the counter side: open, the leaves stand against the back of the counter
		add_child(leaf)
		var n: Node3D = load("res://assets/models/cellar_hatch.glb").instantiate()
		leaf.add_child(n)
		Visuals.texture(n)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(HATCH.size.x, 0.06, half)
		cs.shape = b
		cs.position = Vector3(HATCH.size.x / 2.0, -0.03, 0)
		leaf.add_child(cs)
		leaves.append(leaf)
	hatch = Interactable.make(Vector3(HATCH.size.x, 0.3, HATCH.size.y))
	hatch.name = "CellarHatch"
	hatch.collision_layer = 8
	hatch.position = Vector3(HATCH.get_center().x, 0.0, HATCH.get_center().y)
	add_child(hatch)
	hatch.prompt_fn = func(_p: Player) -> String:
		return tr("PROMPT_HATCH_CLOSE") if hatch_open else tr("PROMPT_HATCH_OPEN")
	hatch.interacted.connect(func(p: Player) -> void: set_hatch(not hatch_open, p))


## Opens or closes the trapdoor; it will not close on someone standing in the opening. Returns the new state.
func set_hatch(open: bool, p: Player = null, animate := true) -> bool:
	if open == hatch_open:
		return hatch_open
	if not open and p and _in_opening(p.global_position):
		Game.notify_minor(tr("NOTE_HATCH_BLOCKED"))
		return hatch_open
	hatch_open = open
	for leaf: StaticBody3D in leaves:
		var to := PI / 2.0 if open else 0.0
		(leaf.get_child(1) as CollisionShape3D).disabled = open
		if animate and is_inside_tree():
			leaf.create_tween().tween_property(leaf, "rotation:z", to, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			leaf.rotation.z = to
	Game.sfx("door_creak", hatch.global_position)
	return hatch_open


func _in_opening(g: Vector3) -> bool:
	return HATCH.grow(0.35).has_point(Vector2(g.x, g.z)) and g.y < 0.2 and g.y > FLOOR_Y + 0.5


# ------------------------------------------------------------------ storage room
func _storage() -> void:
	var f := FLOOR_Y
	# by the stair: barrels, a stack of crates with bottles, sacks
	for p: Vector3 in [Vector3(-3.85, f, -3.55), Vector3(-3.75, f, -4.35)]:
		_prop("barrel_v2", p, randf() * TAU, Vector3(0.65, 0.95, 0.65))
	_prop("barrel_small", Vector3(-3.85, f + 0.95, -3.55), 0.4)
	_prop("crate_v2", Vector3(-2.85, f, -3.45), 0.1, Vector3(0.72, 0.72, 0.72))
	_prop("crate_v2", Vector3(-2.1, f, -3.45), -0.08, Vector3(0.72, 0.72, 0.72))
	_prop("crate_v2", Vector3(-2.5, f + 0.72, -3.45), 0.2)
	_prop("crate_bottles", Vector3(-2.1, f + 0.72, -3.45), -0.1)
	_prop("sack", Vector3(-1.4, f, -3.4), 0.3, Vector3(0.45, 0.6, 0.35))
	# left wall past the stair foot: a cask on its cradle and the wine rack
	# (both stand back from the stair foot, owner playtest 2026-12-14: the handrail's end reaches z -7.46, the
	# cask at -8.4 left a gap narrower than the player to step off and turn)
	_prop("cellar_cask", Vector3(-4.9, f, -8.9), -PI / 2, Vector3(1.1, 1.05, 0.95))
	_prop("cellar_wine_rack", Vector3(-5.18, f, -9.9), -PI / 2, Vector3(0.4, 1.8, 1.2))
	_prop("keg_rack", Vector3(-2.8, f, -9.9), PI, Vector3(1.8, 0.7, 0.6))
	# an upturned barrel used as a table, with a bottle and a stool; off the stair-foot -> arch walk (z -7..-8.5),
	# it stood right across it (owner playtest 2026-12-14); then further toward the shelf corner, still in the way
	# coming off the stair (owner playtest 2026-12-14, round 2)
	_prop("barrel_v2", Vector3(-2.2, f, -4.95), 0.0, Vector3(0.65, 0.95, 0.65))
	_prop("bottle_wine", Vector3(-2.28, f + 0.95, -5.0), 0.0)
	_prop("bottle_whiskey", Vector3(-2.1, f + 0.95, -4.87), 0.0)
	_prop("stool", Vector3(-1.6, f, -5.25), 0.5, Vector3(0.36, 0.5, 0.36))
	for s: Array in SHELVES:
		var it := Interactable.make(Vector3(1.6, 2.1, 0.42), Vector3(0, 1.05, 0))
		it.name = "StockShelf"
		it.position = s[0]
		it.rotation.y = s[1]
		add_child(it)
		var n: Node3D = load("res://assets/models/cellar_liquor_shelf.glb").instantiate()
		it.add_child(n)
		Visuals.texture(n)
		it.add_to_group("cellar_stock")
		it.prompt_fn = func(p: Player) -> String:
			return tr("PROMPT_HANDS_FULL") if p.held == "dirty_mugs" else tr("PROMPT_CELLAR_STOCK")
		it.interacted.connect(func(p: Player) -> void:
			if p.held != "dirty_mugs" and world.ui:
				Services.open(world.ui, "bar"))


## The shelves show the drinks in stock: one bottle per SERVINGS_PER_BOTTLE servings (1..MAX_PER_DRINK per
## drink), shaped by family and tinted with the drink's colour; when the stock outgrows the shelves every
## drink shrinks in proportion. Rebuilt only when Game.inventory changes.
func refresh_stock(force := false) -> void:
	var ids: Array = []
	for id: String in Game.inventory:
		if Game.DRINKS.has(id) and not Game.DRINKS[id].infinite and Game.stock(id) > 0:
			ids.append(id)
	ids.sort_custom(func(x: String, y: String) -> bool:
		var fx: String = Game.DRINKS[x].family
		var fy: String = Game.DRINKS[y].family
		return x < y if fx == fy else fx < fy)
	var sig := ",".join(PackedStringArray(ids.map(func(id: String) -> String: return "%s=%d" % [id, Game.stock(id)])))
	if sig == _stock_sig and not force:
		return
	_stock_sig = sig
	var want := {}
	var total := 0
	for id: String in ids:
		want[id] = clampi(ceili(Game.stock(id) / float(SERVINGS_PER_BOTTLE)), 1, MAX_PER_DRINK)
		total += want[id]
	var cap := capacity()
	if total > cap:
		for id: String in ids:
			want[id] = maxi(1, int(want[id] * float(cap) / float(total)))
	shown = {}
	var slots := _slots()
	var xf := {}
	var col := {}
	var k := 0
	for id: String in ids:
		var d: Dictionary = Game.DRINKS[id]
		var style: String = BOTTLE_BY_FAMILY.get(d.family, "bottle_spirit")
		for i in int(want[id]):
			if k >= slots.size():
				break
			xf.get_or_add(style, []).append(slots[k])
			col.get_or_add(style, []).append(d.color)
			shown[id] = int(shown.get(id, 0)) + 1
			k += 1
	for mm: MultiMeshInstance3D in _bottles:
		mm.queue_free()
	_bottles.clear()
	for style: String in xf:
		var mm := Visuals.multimesh(style, xf[style], col[style], GLASS_KEY[style])
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mm)
		_bottles.append(mm)


static func _sum(d: Dictionary) -> int:
	var s := 0
	for v: int in d.values():
		s += v
	return s


static func capacity() -> int:
	return SHELVES.size() * SHELF_LEVELS.size() * SLOTS_PER_LEVEL


func bottles_shown() -> int:
	return _sum(shown)


## Bottle transforms on the shelves (local to this node = saloon space), shelf by shelf, top level first.
func _slots() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = 31
	for s: Array in SHELVES:
		var base := Transform3D(Basis(Vector3.UP, s[1]), s[0])
		for lv in range(SHELF_LEVELS.size() - 1, -1, -1):
			for i in SLOTS_PER_LEVEL:
				var x := -0.65 + i * 1.3 / (SLOTS_PER_LEVEL - 1)
				var p := Vector3(x, SHELF_LEVELS[lv], -0.04 + r.randf_range(-0.03, 0.03))
				out.append(base * Transform3D(Basis(Vector3.UP, r.randf() * TAU), p))
	return out


# ------------------------------------------------------------------ card room
func _game_room() -> void:
	var g := GAME_ROOM
	var f := FLOOR_Y
	_prop("rug", Vector3(CARD_TABLE.x, f + 0.008, CARD_TABLE.z), PI / 2)
	var table := StaticBody3D.new()
	table.name = "CardTable"
	table.position = CARD_TABLE
	add_child(table)
	var tcs := CollisionShape3D.new()
	var tb := BoxShape3D.new()
	tb.size = Vector3(1.3, 0.8, 1.3)
	tcs.shape = tb
	tcs.position = Vector3(0, 0.4, 0)
	table.add_child(tcs)
	_prop("cellar_card_table", Vector3.ZERO, 0.0, Vector3.ZERO, table)
	# five chairs around it; three named regulars (CardDuel.REGULARS), the chair towards the arch is the owner's
	for i in 5:
		var off := seat_dir(i) * 0.98
		var yaw := atan2(off.x, off.z)
		_prop("chair_saloon", off, yaw, Vector3.ZERO, table)
		if i == DEALER_SEAT:
			var dealer := CharacterVisual.make("merchant", 2512)
			dealer.name = "CardDealer"
			table.add_child(dealer)
			dealer.position = off
			dealer.rotation.y = yaw
			dealer.pose = CharacterVisual.Pose.SIT
		for id: String in CardDuel.ORDER:
			var who: Dictionary = CardDuel.REGULARS[id]
			if int(who.seat) != i:
				continue
			var v := CharacterVisual.make(String(who.arch), int(who.seed))
			v.name = "CardPlayer%d" % i
			table.add_child(v)
			v.position = off
			v.rotation.y = yaw
			v.pose = who.pose
			regulars[id] = v
			var talk := Interactable.make(Vector3(0.6, 1.4, 0.6), Vector3(0, 0.7, 0))
			talk.name = "Talk_" + id
			talk.collision_layer = 8
			talk.position = off * 1.12
			table.add_child(talk)
			talk.prompt_fn = func(_p: Node) -> String: return tr("PROMPT_TALK") % tr(String(who.name))
			talk.interacted.connect(func(_p: Node) -> void: talk_regular(id))
	_card_room_dressing(table)
	_bar_shelf()
	var seat := Interactable.make(Vector3(0.9, 1.2, 0.8), Vector3(0, 0.6, 0))
	seat.name = "CardSeat"
	seat.collision_layer = 8
	seat.position = CARD_TABLE + Vector3(-1.2, 0, 0)
	add_child(seat)
	seat.prompt_key = "PROMPT_CELLAR_CARDS"
	seat.interacted.connect(func(_p: Player) -> void:
		if world.ui:
			GambleTable.open(world.ui, self, "blackjack"))
	var col := StaticBody3D.new() # the chairs and the regulars stay solid around the table
	add_child(col)
	var cc := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.1
	cyl.height = 1.0
	cc.shape = cyl
	cc.position = CARD_TABLE + Vector3(0, 0.5, 0)
	col.add_child(cc)
	# around the room: the stock crates, a side table, the longhorn skull and pictures
	_prop("crate_v2", Vector3(g.end.x - 0.45, f, g.end.y - 0.45), 0.2, Vector3(0.72, 0.72, 0.72))
	_prop("crate_v2", Vector3(g.end.x - 1.2, f, g.end.y - 0.42), -0.1, Vector3(0.72, 0.72, 0.72))
	_prop("crate_bottles", Vector3(g.end.x - 0.45, f + 0.72, g.end.y - 0.45), 0.3)
	_dice_corner()
	_roulette()
	_prop("longhorn_mount", Vector3(2.0, f + 1.9, g.position.y + 0.02), PI)
	world._wall_picture("ui/decor/poker.png", Vector3(g.end.x - 0.02, f + 1.55, -7.0), PI / 2, Vector2(0.7, 0.7))
	world._wall_picture("ui/posters/wanted_2.png", Vector3(1.0, f + 1.6, g.end.y - 0.02), 0.0, Vector2(0.55, 0.75), false)
	_prop("lasso", Vector3(-0.1 + 0.02, f + 1.7, ARCH_Z + 1.55), PI / 2)


func show_felt_cards(on: bool) -> void:
	for s: Sprite3D in felt_cards:
		s.visible = on


## Unit vector from the card table's centre to chair `i` (0 = the owner's, towards the arch).
static func seat_dir(i: int) -> Vector3:
	var a := PI + i * TAU / 5.0
	return Vector3(cos(a), 0, sin(a))


## Snake-Eyes Sam on his stool by the barrel: two dice, highest total takes the pot (GambleTable "dice").
func _dice_corner() -> void:
	var b := DICE_BARREL
	_prop("barrel_v2", Vector3(b.x, FLOOR_Y, b.z), 0.0, Vector3(0.65, 0.95, 0.65))
	_prop("tin_cup", b + Vector3(0.18, 0, 0.12), 0.0)
	var stool := Vector3(b.x - 0.05, FLOOR_Y, b.z + 1.0)
	_prop("stool", stool, 0.0, Vector3(0.36, 0.5, 0.36))
	var sam := CharacterVisual.make("miner", 4242)
	sam.name = "DicePlayer"
	add_child(sam)
	sam.position = stool
	sam.rotation.y = 0.24
	sam.pose = CharacterVisual.Pose.SIT
	var it := Interactable.make(Vector3(0.8, 1.2, 0.8), Vector3(0, 0.6, 0))
	it.name = "DiceSpot"
	it.collision_layer = 8
	it.position = Vector3(b.x - 0.6, FLOOR_Y, b.z - 0.1)
	add_child(it)
	it.prompt_fn = func(_p: Node) -> String: return tr("PROMPT_DICE") % tr("DICE_NAME")
	it.interacted.connect(func(_p: Node) -> void:
		if world.ui:
			GambleTable.open(world.ui, self, "dice"))


## The roulette table by the back wall: wooden base, green felt, the wheel on the left, the betting pads on the
## right (red, black, green...), the croupier standing behind it (GambleTable "roulette").
func _roulette() -> void:
	var r := ROULETTE
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(1.3, 0.86, 0.84)
	cs.shape = bx
	cs.position = r + Vector3(0, 0.43, 0)
	_body.add_child(cs)
	var base := _wall(Vector3(1.22, 0.8, 0.76), r + Vector3(0, 0.4, 0), _wood_dark, false)
	base.name = "RouletteTable"
	_wall(Vector3(1.3, 0.06, 0.84), r + Vector3(0, 0.83, 0), Visuals.material(Color("2f5d3a")), false)
	roulette = GambleTable.make_wheel()
	roulette.name = "RouletteWheel"
	roulette.position = r + Vector3(-0.3, 0.86, 0)
	add_child(roulette)
	for k: String in GambleTable.PADS:
		var at: Vector2 = GambleTable.PADS[k]
		_wall(Vector3(0.12, 0.004, 0.2), r + Vector3(at.x, 0.862, at.y), Visuals.material(GambleTable.PAD_COLOR.get(k, Color("3f7a4c"))), false)
		var l := Label3D.new()
		l.text = tr("GB_PAD_" + k.to_upper())
		l.font_size = 32
		l.pixel_size = 0.0005
		l.outline_size = 0
		l.modulate = Color("efe3c8")
		l.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2), r + Vector3(at.x, 0.866, at.y)) # read from the player's side
		add_child(l)
	var croupier := CharacterVisual.make("hotelier", 905)
	croupier.name = "Croupier"
	add_child(croupier)
	croupier.position = r + Vector3(0.1, 0, -0.62)
	croupier.rotation.y = PI
	var it := Interactable.make(Vector3(1.2, 1.2, 0.6), Vector3(0, 0.6, 0))
	it.name = "RouletteSpot"
	it.collision_layer = 8
	it.position = r + Vector3(0, 0, 0.72)
	add_child(it)
	it.prompt_key = "PROMPT_ROULETTE"
	it.interacted.connect(func(_p: Node) -> void:
		if world.ui:
			GambleTable.open(world.ui, self, "roulette"))


## The card room's own identity: cards dealt on the felt, a chalk slate of house rules (no betting, ever) and the
## house challenges with the owner's record (CardDuel.challenges), refreshed after each match.
func _card_room_dressing(table: Node3D) -> void:
	var deal := [["hearts_a", Vector3(-0.32, 0, 0.12), 0.3, true], ["spades_k", Vector3(-0.22, 0, 0.2), -0.2, true], ["back", Vector3(0.1, 0, -0.25), 0.8, false],
		["back", Vector3(0.14, 0, -0.22), 1.1, false], ["clubs_7", Vector3(0.3, 0, 0.18), 2.4, true], ["back", Vector3(0.0, 0, 0.02), 0.0, false]]
	for d: Array in deal:
		var s := Sprite3D.new()
		s.texture = load("res://assets/ui/cards/%s.png" % d[0])
		s.pixel_size = 0.07 / maxf(1.0, float(s.texture.get_width()))
		s.axis = Vector3.AXIS_Y
		s.shaded = true
		s.position = d[1] + Vector3(0, 0.805 + randf() * 0.002, 0)
		s.rotation.y = d[2]
		table.add_child(s)
		felt_cards.append(s)
	var g := GAME_ROOM
	slate = _chalk_slate(Vector3(g.position.x + 0.03, FLOOR_Y + 1.5, -5.45), PI / 2, Vector2(1.05, 0.72), 0.0015)
	rules = _chalk_slate(Vector3(g.end.x - 0.03, FLOOR_Y + 1.7, -5.75), -PI / 2, Vector2(0.95, 0.7), 0.0013)
	rules.text = tr("CARDS_RULES")
	refresh_slate()


## A framed blackboard on a wall at `pos` facing `yaw` (0 = +Z); returns its chalk text.
func _chalk_slate(pos: Vector3, yaw: float, size: Vector2, px: float) -> Label3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = yaw
	add_child(root)
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(size.x + 0.05, size.y + 0.05, 0.02)
	frame.mesh = fm
	frame.material_override = _wood_dark
	root.add_child(frame)
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.01)
	board.mesh = bm
	board.material_override = Visuals.material(Color("2b2724"))
	board.position.z = 0.012
	root.add_child(board)
	var l := Label3D.new()
	l.font_size = 36
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = Color("efe3c8")
	l.double_sided = false
	l.width = (size.x - 0.08) / px
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.position = Vector3(-size.x / 2.0 + 0.05, size.y / 2.0 - 0.05, 0.019) # a left-aligned Label3D starts at its position
	root.add_child(l)
	return l


func refresh_slate() -> void:
	if slate == null:
		return
	var rows := PackedStringArray([tr("CARDS_CH_TITLE")])
	for c: Dictionary in CardDuel.challenges():
		rows.append("[%s] %s" % ["x" if c.done else " ", tr(String(c.key)) % (tr(String(c.arg)) if String(c.arg).begins_with("CARDS_") else String(c.arg))])
	if CardDuelUI.streak > 0:
		rows.append(tr("CARDS_STREAK_NOW") % CardDuelUI.streak)
	slate.text = "\n".join(rows)


## Talking to a regular at the card table (TalkView): a greeting that remembers the last match, then play,
## ask about him, or leave.
func talk_regular(id: String) -> TalkView:
	if world.ui == null or not regulars.has(id):
		return null
	var who: Dictionary = CardDuel.REGULARS[id]
	var tv := TalkView.open(world.ui, regulars[id], tr(String(who.name)), tr("CARDS_ROLE_" + id.to_upper()), "dialogue", UITheme.GOLD)
	tv.lines([tr("CARDS_%s_GREET_%s" % [id.to_upper(), CardDuel.memory_of(id).to_upper()])])
	tv.set_choices([
		{"text": tr("CARDS_BLACKJACK"), "tone": "primary", "call": func() -> void:
			GambleTable.open(world.ui, self, "blackjack")},
		{"text": tr("CARDS_POKER"), "call": func() -> void:
			GambleTable.open(world.ui, self, "poker")},
		{"text": tr("CARDS_PLAY"), "call": func() -> void:
			CardDuelUI.open(world.ui, id, func(_r: String, _w: bool) -> void: refresh_slate())},
		{"text": tr("CARDS_ASK"), "call": func() -> void:
			tv.say(tr(_talk.line("CARDS_%s_ABOUT" % id.to_upper(), 3, _talk_rng)))},
		{"text": tr("TALK_LEAVE"), "tone": "ghost", "call": world.ui.close_modal},
	])
	return tv


## The gamblers' shelf: a few bottles and glasses of their own, always there.
func _bar_shelf() -> void:
	var at: Vector3 = BAR_SHELF[0]
	var body := _prop("cellar_liquor_shelf", at, BAR_SHELF[1])
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.6, 2.1, 0.42)
	cs.shape = b
	cs.position = at + Vector3(0, 1.05, 0)
	_body.add_child(cs)
	var r := RandomNumberGenerator.new()
	r.seed = 1883
	var base := Transform3D(Basis(Vector3.UP, BAR_SHELF[1]), at)
	var xf := {}
	var col := {}
	for lv: float in [0.6, 1.1, 1.6]:
		for i in SLOTS_PER_LEVEL:
			if r.randf() < 0.35:
				continue
			var style: String = ["bottle_whiskey", "bottle_spirit", "bottle_wine", "bottle_round"][r.randi() % 4]
			var p := Vector3(-0.65 + i * 1.3 / (SLOTS_PER_LEVEL - 1), lv, -0.04)
			xf.get_or_add(style, []).append(base * Transform3D(Basis(Vector3.UP, r.randf() * TAU), p))
			col.get_or_add(style, []).append([Color("b8732e"), Color("437e6b"), Color("a4452c"), Color("6b4226")][r.randi() % 4])
	for style: String in xf:
		var mm := Visuals.multimesh(style, xf[style], col[style], GLASS_KEY[style])
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mm)
	for k in 2: # crates of spare bottles on the bottom shelf
		_prop("crate_bottles", base * Vector3(-0.36 + k * 0.72, 0.1, -0.02), BAR_SHELF[1])


# ------------------------------------------------------------------ lights
func _lights() -> void:
	var f := FLOOR_Y
	_prop("cellar_pendant_lamp", Vector3(CARD_TABLE.x, CEIL_Y, CARD_TABLE.z), 0.0)
	_omni(Vector3(CARD_TABLE.x, CEIL_Y - 1.0, CARD_TABLE.z), 2.2, 4.5, Color("ffc87a"))
	for l: Array in [[Vector3(-5.4 + 0.02, f + 1.85, -6.0), -PI / 2], [Vector3(-3.0, f + 1.85, -10.9 + 0.02), PI],
			[Vector3(-0.5 - 0.02, f + 1.85, -6.2), PI / 2], [Vector3(-1.2, f + 1.85, -3.0 - 0.02), 0.0],
			[Vector3(5.6 - 0.02, f + 1.85, -9.0), PI / 2], [Vector3(0.6, f + 1.85, -10.9 + 0.02), PI]]:
		_prop("wall_lantern", l[0], l[1])
		var out := Vector3(0, 0, -0.35).rotated(Vector3.UP, l[1])
		_omni(l[0] + out + Vector3(0, 0.1, 0), 1.1, 4.2, Color("ffb866"))


func _omni(p: Vector3, energy: float, range_m: float, c: Color) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = p
	o.light_color = c
	o.light_energy = energy
	o.omni_range = range_m
	o.omni_attenuation = 1.3
	add_child(o)
	return o
