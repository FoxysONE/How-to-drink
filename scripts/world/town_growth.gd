class_name TownGrowth
extends Node3D
## Free play: Dusty Spur grows where you can see it (Story.town_growth, 5 steps, one every 10 days after the Fair).
## Each step settles a family on an expansion site on the edge of town: a cabin, its fence and yard, small
## outbuildings, signs of business, and a new resident living there. The town's own layout never moves:
## sites are outside every Town.LOTS rect and off the main street (test_town_growth checks it).
## Cabins are code-built placeholders until the owner's house concepts arrive (assets/concepts/ville/):
## swap `_cabin` for the model then. Under world.level, so the navmesh bakes them (StoryDirector rebakes).

## Expansion sites: id -> [step, design position (Town.at), yaw (front = +Z after yaw), wall colour, roof colour].
const SITES := {
	"cabin_a": [1, Vector3(12, 0, -14), 0.0, "9a6a45", "6b3a2a"],
	"cabin_b": [2, Vector3(-13, 0, -15), 0.0, "b08a5e", "5a4a3a"],
	"cabin_c": [3, Vector3(-25, 0, 26), PI, "8c5a3c", "7a3b2e"],
	"cabin_d": [4, Vector3(32, 0, 26), PI, "a47c55", "4e5a5e"],
	"cabin_e": [5, Vector3(21, 0, -14), 0.0, "c19a6b", "6b3a2a"],
}
## Extras by step: [step, model or kind, design position, yaw]. Kinds: "fence:<site>", "line:<site>".
const EXTRAS := [
	[1, "fence:cabin_a", Vector3.ZERO, 0.0], [1, "barrel", Vector3(14.6, 0, -12.2), 0.0], [1, "hay_bale", Vector3(9.4, 0, -12.6), 0.3],
	[2, "fence:cabin_b", Vector3.ZERO, 0.0], [2, "line:cabin_b", Vector3.ZERO, 0.0], [2, "crate", Vector3(-10.6, 0, -13.0), 0.2],
	[3, "shed:cabin_a", Vector3(15.5, 0, -17.0), 0.0], [3, "town_wagon", Vector3(-18.5, 0, 25.5), 1.2], [3, "crate", Vector3(-17.0, 0, 24.2), 0.0],
	[3, "crate", Vector3(-17.4, 0, 24.9), 0.6], [3, "sack", Vector3(-16.4, 0, 24.6), 0.0], [3, "fence:cabin_c", Vector3.ZERO, 0.0],
	[4, "fence:cabin_d", Vector3.ZERO, 0.0], [4, "shed:cabin_d", Vector3(37.0, 0, 26.5), PI / 2.0], [4, "trough", Vector3(29.0, 0, 23.2), 0.0],
	[4, "anvil", Vector3(34.5, 0, 23.3), 0.0],
	[5, "fence:cabin_e", Vector3.ZERO, 0.0], [5, "line:cabin_e", Vector3.ZERO, 0.0], [5, "barrel", Vector3(23.4, 0, -12.0), 0.0],
	[5, "barrel_small", Vector3(23.9, 0, -12.5), 0.0], [5, "sign:LOTS", Vector3(-31.0, 0, -2.5), 0.4],
]
## Newcomers (fictional), one per cabin, two at step 4.
const SETTLERS := [
	{"id": "settler_abner", "name": "Abner Pike", "arch": "farmer", "home": "cabin_a", "step": 1, "seed": 301, "prefs": ["sarsaparilla"]},
	{"id": "settler_mae", "name": "Mae Holloway", "arch": "commoner", "home": "cabin_b", "step": 2, "seed": 302, "prefs": ["cactus_fizz"]},
	{"id": "settler_otis", "name": "Otis Crane", "arch": "miner", "home": "cabin_c", "step": 3, "seed": 303, "prefs": ["golden_dust"]},
	{"id": "settler_ida", "name": "Ida Marsh", "arch": "merchant", "home": "cabin_d", "step": 4, "seed": 304, "prefs": ["cactus_fizz"]},
	{"id": "settler_jeb", "name": "Jebediah Marsh", "arch": "cowboy", "home": "cabin_d", "step": 4, "seed": 305, "prefs": ["sarsaparilla"]},
	{"id": "settler_rosa", "name": "Rosa Bell", "arch": "traveler", "home": "cabin_e", "step": 5, "seed": 306, "prefs": ["golden_dust"]},
]
const CABIN := Vector3(5.0, 2.6, 4.2) ## footprint and wall height (m, world)
const YARD := Vector2(9.0, 8.0)       ## fenced yard around a cabin

var world: SaloonWorld
var step := 0


func _init(w: SaloonWorld) -> void:
	world = w
	name = "TownGrowth"


## The world position of a site's cabin.
static func site_pos(id: String) -> Vector3:
	return Town.at(SITES[id][1])


## Door point in front of a cabin (settlers come and go there; TownSim.GATES).
static func door_point(id: String) -> Vector3:
	var yaw: float = SITES[id][2]
	return site_pos(id) + Vector3(sin(yaw), 0, cos(yaw)) * (CABIN.z / 2.0 + 1.4)


## The yard each site keeps free (cabin + fence), world xz: used by tests and future building.
static func yard_rect(id: String) -> Rect2:
	var p := site_pos(id)
	return Rect2(Vector2(p.x, p.z) - YARD / 2.0, YARD)


## Builds everything up to `to_step` (call again with a higher step: only the new parts are added).
func grow_to(to_step: int) -> void:
	to_step = clampi(to_step, 0, Story.GROWTH_MAX)
	for s in range(step + 1, to_step + 1):
		for id: String in SITES:
			if int(SITES[id][0]) == s:
				_cabin(id)
		for e: Array in EXTRAS:
			if int(e[0]) == s:
				_extra(e)
		for d: Dictionary in SETTLERS:
			if int(d.step) == s:
				TownSim.GATES[d.home] = door_point(d.home)
				if world.sim:
					world.sim.add_settler(d)
	step = maxi(step, to_step)


# ------------------------------------------------------------------ builders
func _cabin(id: String) -> void:
	var site: Array = SITES[id]
	var root := StaticBody3D.new()
	root.name = id
	add_child(root)
	root.global_position = site_pos(id)
	root.rotation.y = site[2]
	var wall := Visuals.textured("wood_weathered", Color(site[3]), 0.7)
	var roof := Visuals.textured("wood_dark", Color(site[4]), 0.8)
	var trim := Visuals.textured("wood_dark", Color("4a3020"), 0.6)
	var w := CABIN.x
	var h := CABIN.y
	var d := CABIN.z
	_m(root, Vector3(w, h, d), Vector3(0, h / 2.0, 0), wall)
	_c(root, Vector3(w, h, d), Vector3(0, h / 2.0, 0))
	# gable roof (ridge along x), overhangs, ridge cap
	var pitch := 0.55
	var half := d / 2.0 + 0.35
	var slope := half / cos(pitch)
	for sg: float in [-1.0, 1.0]:
		var r := _m(root, Vector3(w + 0.6, 0.12, slope), Vector3(0, h + tan(pitch) * half / 2.0, sg * half / 2.0), roof)
		r.rotation.x = sg * pitch
	_m(root, Vector3(w + 0.7, 0.14, 0.2), Vector3(0, h + tan(pitch) * half + 0.02, 0), trim)
	for sx: float in [-1.0, 1.0]: # gable ends
		for k in 3:
			var gw := d * (1.0 - (k + 0.5) / 3.0)
			_m(root, Vector3(0.1, tan(pitch) * half / 3.0, gw), Vector3(sx * (w / 2.0 - 0.04), h + tan(pitch) * half * (k + 0.5) / 3.0, 0), wall)
	# front: door, two windows, porch step, a lantern; chimney at the back
	var fz := d / 2.0 + 0.02
	_m(root, Vector3(0.95, 1.95, 0.06), Vector3(0, 1.0, fz), trim)
	for x: float in [-1.55, 1.55]:
		_m(root, Vector3(0.8, 0.7, 0.05), Vector3(x, 1.45, fz), Visuals.textured("wood_dark", Color("2c2a30"), 0.3))
		_m(root, Vector3(0.95, 0.08, 0.1), Vector3(x, 1.06, fz + 0.03), trim)
		_m(root, Vector3(0.06, 0.7, 0.07), Vector3(x, 1.45, fz + 0.02), trim)
	_m(root, Vector3(1.8, 0.18, 0.7), Vector3(0, 0.09, fz + 0.35), trim)
	_c(root, Vector3(1.8, 0.18, 0.7), Vector3(0, 0.09, fz + 0.35))
	_m(root, Vector3(0.55, 1.6, 0.55), Vector3(w / 2.0 - 0.8, h + 0.9, -d / 4.0), Visuals.textured("brick", Color("8a4a3a"), 0.8) if ResourceLoader.exists("res://assets/textures/brick.png") else trim)
	var lamp := world._inst("wall_lamp", Vector3(0.8, 1.9, fz), 0.0, root)
	lamp.rotation.y = PI


func _extra(e: Array) -> void:
	var kind: String = e[1]
	if kind.begins_with("fence:"):
		_fence(kind.trim_prefix("fence:"))
	elif kind.begins_with("line:"):
		_laundry(kind.trim_prefix("line:"))
	elif kind.begins_with("shed:"):
		_shed(Town.at(e[2]), e[3])
	elif kind.begins_with("sign:"):
		var post := StaticBody3D.new()
		add_child(post)
		post.global_position = Town.at(e[2])
		post.rotation.y = e[3]
		var wood := Visuals.textured("wood_weathered", Color("a98a68"), 0.6)
		_m(post, Vector3(0.14, 2.0, 0.14), Vector3(0, 1.0, 0), wood)
		_c(post, Vector3(0.2, 2.0, 0.2), Vector3(0, 1.0, 0))
		_m(post, Vector3(1.6, 0.6, 0.06), Vector3(0, 1.75, 0.08), wood)
		var l := world._label(tr("GROWTH_SIGN_LOTS"), 60, Color("3b2416"), post, Vector3(0, 1.75, 0.12))
		l.outline_size = 0
	else:
		var size := Vector3(0.9, 1.0, 0.9) if kind != "town_wagon" else Vector3(2.0, 1.6, 4.0)
		var b := world._prop(kind, Vector3.ZERO, e[3], size, self)
		b.global_position = Town.at(e[2])


func _fence(id: String) -> void:
	var yard := yard_rect(id)
	var yaw: float = SITES[id][2]
	var front := 1.0 if cos(yaw) > 0.0 else -1.0 # the yard's open gate faces the cabin's front
	var wood := Visuals.textured("wood_weathered", Color("8a6a4a"), 0.8)
	var body := StaticBody3D.new()
	add_child(body)
	var corners := [Vector2(yard.position.x, yard.position.y), Vector2(yard.end.x, yard.position.y), Vector2(yard.end.x, yard.end.y), Vector2(yard.position.x, yard.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var gate_side := (front > 0.0 and i == 2) or (front < 0.0 and i == 0)
		var segs := [[a, b]]
		if gate_side: # leave a 2.4 m gate in the middle of the front side
			var m := (a + b) / 2.0
			var dir := (b - a).normalized()
			segs = [[a, m - dir * 1.2], [m + dir * 1.2, b]]
		for sg: Array in segs:
			var p0: Vector2 = sg[0]
			var p1: Vector2 = sg[1]
			var len := p0.distance_to(p1)
			var mid := (p0 + p1) / 2.0
			var ang := atan2(-(p1.y - p0.y), p1.x - p0.x)
			for y: float in [0.45, 0.85]:
				var r := _m(body, Vector3(len, 0.08, 0.06), Vector3(mid.x, y, mid.y), wood)
				r.rotation.y = ang
			var n := int(len / 1.8) + 1
			for k in n + 1:
				var q := p0.lerp(p1, float(k) / n)
				_m(body, Vector3(0.12, 1.05, 0.12), Vector3(q.x, 0.52, q.y), wood)
			var cs := _c(body, Vector3(len, 1.0, 0.15), Vector3(mid.x, 0.5, mid.y))
			cs.rotation.y = ang


func _laundry(id: String) -> void:
	var p := site_pos(id)
	var yaw: float = SITES[id][2]
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var a := p + side * 3.4 + Vector3(sin(yaw), 0, cos(yaw)) * 1.0
	var b := a + Vector3(sin(yaw), 0, cos(yaw)) * 2.6
	var wood := Visuals.textured("wood_weathered", Color("8a6a4a"), 0.8)
	var body := Node3D.new()
	add_child(body)
	for q: Vector3 in [a, b]:
		_m(body, Vector3(0.1, 1.9, 0.1), q + Vector3(0, 0.95, 0), wood)
	var line := _m(body, Vector3(0.02, 0.02, a.distance_to(b)), (a + b) / 2.0 + Vector3(0, 1.8, 0), wood)
	line.look_at_from_position(line.position, b + Vector3(0, 1.8, 0))
	var cloths := ["c0392b", "ede0c2", "4a6fa5", "e0b54a"]
	for k in 4:
		var c := _m(body, Vector3(0.45, 0.6, 0.02), a.lerp(b, (k + 1) / 5.0) + Vector3(0, 1.5, 0), Visuals.material(Color(cloths[k])))
		c.rotation.y = yaw + PI / 2.0


func _shed(at: Vector3, yaw: float) -> void:
	var root := StaticBody3D.new()
	add_child(root)
	root.global_position = at
	root.rotation.y = yaw
	var wood := Visuals.textured("wood_weathered", Color("7a5a3e"), 0.8)
	_m(root, Vector3(2.0, 2.0, 1.6), Vector3(0, 1.0, 0), wood)
	_c(root, Vector3(2.0, 2.0, 1.6), Vector3(0, 1.0, 0))
	var r := _m(root, Vector3(2.4, 0.1, 2.0), Vector3(0, 2.15, 0), Visuals.textured("wood_dark", Color("5a4a3a"), 0.8))
	r.rotation.x = 0.25
	_m(root, Vector3(0.8, 1.6, 0.05), Vector3(0, 0.8, 0.82), Visuals.textured("wood_dark", Color("4a3020"), 0.6))


# ------------------------------------------------------------------ helpers
func _m(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	parent.add_child(m)
	return m


func _c(body: Node3D, size: Vector3, pos: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	body.add_child(cs)
	return cs
