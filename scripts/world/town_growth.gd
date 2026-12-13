class_name TownGrowth
extends Node3D
## Free play: Dusty Spur grows where you can see it (Story.town_growth, 5 steps, one every 10 days after the Fair).
## Each step settles a family on an expansion site on the edge of town: a cabin, its fence and yard, small
## outbuildings, signs of business, and a new resident living there. The town's own layout never moves:
## sites are outside every Town.LOTS rect and off the main street (test_town_growth checks it).
## Houses come from the owner's houses pack (assets/concepts/ville/habitations.png, tools/forge/families/houses.py):
## house_* models <= 6 x 5 m, front = model -Z, recoloured per site by material name (Visuals.tint).
## Under world.level, so the navmesh bakes them (StoryDirector rebakes).

## Expansion sites: id -> [step, design position (Town.at), yaw (front = +Z after yaw), wall colour, roof colour, house model].
const SITES := {
	"cabin_a": [1, Vector3(12, 0, -14), 0.0, "9c6b3f", "8a4a32", "house_pioneer"],
	"cabin_b": [2, Vector3(-13, 0, -15), 0.0, "9e3d2b", "7e4a34", "house_family"],
	"cabin_c": [3, Vector3(-25, 0, 26), PI, "c99245", "8a4a32", "house_baywindow"],
	"cabin_d": [4, Vector3(32, 0, 26), PI, "8c9363", "7a4a36", "house_duplex"],
	"cabin_e": [5, Vector3(21, 0, -14), 0.0, "7c4c2e", "6b3a2a", "house_rancher"],
}
## Extras by step: [step, model or kind, design position, yaw]. Kinds: "fence:<site>", "line:<site>",
## "house:<model>" (an extra house nobody lives in yet), "sign:<key>"; anything else is a model prop.
const EXTRAS := [
	[1, "fence:cabin_a", Vector3.ZERO, 0.0], [1, "barrel", Vector3(14.6, 0, -12.2), 0.0], [1, "hay_bale", Vector3(9.4, 0, -12.6), 0.3],
	[1, "house_logpile", Vector3(14.2, 0, -14.7), PI],
	[2, "fence:cabin_b", Vector3.ZERO, 0.0], [2, "line:cabin_b", Vector3.ZERO, 0.0], [2, "crate", Vector3(-10.6, 0, -13.0), 0.2],
	[3, "house_outhouse", Vector3(15.5, 0, -17.0), PI], [3, "town_wagon", Vector3(-18.5, 0, 25.5), 1.2], [3, "crate", Vector3(-17.0, 0, 24.2), 0.0],
	[3, "crate", Vector3(-17.4, 0, 24.9), 0.6], [3, "sack", Vector3(-16.4, 0, 24.6), 0.0], [3, "fence:cabin_c", Vector3.ZERO, 0.0],
	[4, "fence:cabin_d", Vector3.ZERO, 0.0], [4, "house_woodshed", Vector3(37.0, 0, 26.5), -PI / 2.0], [4, "trough", Vector3(29.0, 0, 23.2), 0.0],
	[4, "anvil", Vector3(34.5, 0, 23.3), 0.0],
	[5, "fence:cabin_e", Vector3.ZERO, 0.0], [5, "line:cabin_e", Vector3.ZERO, 0.0], [5, "barrel", Vector3(23.4, 0, -12.0), 0.0],
	[5, "barrel_small", Vector3(23.9, 0, -12.5), 0.0], [5, "sign:LOTS", Vector3(-31.0, 0, -2.5), 0.4],
	[5, "house:house_stilts", Vector3(30.0, 0, -14.0), 0.0],
]
## Box colliders of the house-pack props placed as extras (other props keep the default 0.9 m box).
const PROP_SIZES := {
	"house_outhouse": Vector3(1.2, 2.2, 1.2), "house_woodshed": Vector3(2.4, 1.9, 1.3),
	"house_logpile": Vector3(1.5, 1.0, 1.6), "town_wagon": Vector3(2.0, 1.6, 4.0),
}
## Newcomers (fictional), one per cabin, two at step 4.
const SETTLERS := [
	{"id": "settler_abner", "name": "Abner Pike", "arch": "farmer", "home": "cabin_a", "step": 1, "seed": 301, "prefs": ["sarsaparilla"]},
	{"id": "settler_mae", "name": "Mae Holloway", "arch": "commoner", "home": "cabin_b", "step": 2, "seed": 302, "prefs": ["cactus_fizz"]},
	{"id": "settler_otis", "name": "Otis Crane", "arch": "miner", "home": "cabin_c", "step": 3, "seed": 303, "prefs": ["golden_dust"]},
	{"id": "settler_ida", "name": "Ida Marsh", "arch": "merchant", "home": "cabin_d", "step": 4, "seed": 304, "prefs": ["cactus_fizz"]},
	{"id": "settler_jeb", "name": "Jebediah Marsh", "arch": "cowboy", "home": "cabin_d", "step": 4, "seed": 305, "prefs": ["sarsaparilla"]},
	{"id": "settler_rosa", "name": "Rosa Bell", "arch": "traveler", "home": "cabin_e", "step": 5, "seed": 306, "prefs": ["golden_dust"]},
]
const CABIN := Vector3(5.0, 2.6, 4.2) ## nominal cabin size (m, world): the door point is CABIN.z / 2 + 1.4 in front
const HOUSE_BOX := Vector3(5.4, 3.0, 4.4) ## one box collider per house (body + porch + steps; models <= 6 x 5 m)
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
	_house(id, site[5], site_pos(id), site[2], Color(site[3]), Color(site[4]))


## A house-pack model under a StaticBody3D named `node_name` with one box collider; `yaw` turns its front
## to +Z after yaw (the models face -Z). Walls and roofs take the given colours (material names, Visuals.tint).
func _house(node_name: String, model: String, at: Vector3, yaw: float, wall: Color, roof: Color) -> StaticBody3D:
	var root := StaticBody3D.new()
	root.name = node_name
	add_child(root)
	root.global_position = at
	root.rotation.y = yaw
	var m := world._inst(model, Vector3.ZERO, PI, root)
	Visuals.tint(m, {"house_wall": wall, "house_wall_d": wall.darkened(0.12), "house_roof": roof, "house_roof_d": roof.darkened(0.15)})
	_c(root, HOUSE_BOX, Vector3(0, HOUSE_BOX.y / 2.0, 0))
	return root


func _extra(e: Array) -> void:
	var kind: String = e[1]
	if kind.begins_with("fence:"):
		_fence(kind.trim_prefix("fence:"))
	elif kind.begins_with("line:"):
		_laundry(kind.trim_prefix("line:"))
	elif kind.begins_with("house:"):
		var model := kind.trim_prefix("house:")
		_house(model, model, Town.at(e[2]), e[3], Color("c2a27a"), Color("7a3f2a"))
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
		var b := world._prop(kind, Vector3.ZERO, e[3], PROP_SIZES.get(kind, Vector3(0.9, 1.0, 0.9)), self)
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
		if gate_side: # leave a 2.4 m gate in the middle of the front side, its leaf swung open outward
			var m := (a + b) / 2.0
			var dir := (b - a).normalized()
			segs = [[a, m - dir * 1.2], [m + dir * 1.2, b]]
			var hinge := m + dir * 1.15
			world._inst("house_gate", Vector3(hinge.x, 0, hinge.y), -front * PI / 2.0, self)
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


## The house_laundry model (a 3 m line along its local x) beside the house, running from the front toward the gate.
func _laundry(id: String) -> void:
	var p := site_pos(id)
	var yaw: float = SITES[id][2]
	var side := Vector3(cos(yaw), 0, -sin(yaw))
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var line := world._inst("house_laundry", Vector3.ZERO, yaw - PI / 2.0, self)
	line.global_position = p + side * 3.4 + fwd * 2.2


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
