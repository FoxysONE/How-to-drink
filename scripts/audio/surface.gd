class_name Surface
extends RefCounted
## What the ground is made of at a world point, for footsteps (and anything else that wants to sound right):
## "stone" (saloon cellar, mine gallery), "carpet" (the saloon's rooms upstairs, the hotel), "wood" (the saloon,
## its porch, every other building interior), "sand" (the rest of the town and the desert).
## Sounds: tools/audio/sfx_world.py (step_stone_N, step_carpet_N); boots and sand are the older sets.

const CARPET_KINDS := ["hotel"]
const STONE_KINDS := [] ## no stone-floored town building yet (the church and the bank are planked)
## Per surface: boot layer gain (dB, -INF = none), extra layer sound prefix, its gain (dB).
const MIX := {
	"wood": [-8.0, "", 0.0],
	"sand": [-14.0, "step_sand_", -14.0],
	"stone": [-11.0, "step_stone_", -9.0],
	"carpet": [-80.0, "step_carpet_", -6.0],
}


static func at(w: SaloonWorld, p: Vector3) -> String:
	# the saloon cellar (under the hall) and the mine gallery: stone
	if p.y < SaloonCellar.CEIL_Y - 0.4:
		var p2 := Vector2(p.x, p.z)
		if SaloonCellar.CELLAR.grow(0.3).has_point(p2) or SaloonCellar.GAME_ROOM.grow(0.3).has_point(p2) \
				or Rect2(SaloonCellar.STAIR_X - 0.6, SaloonCellar.STAIR_TOP_Z - SaloonCellar.STAIR_RUN, 1.2, SaloonCellar.STAIR_RUN + 0.5).has_point(p2):
			return "stone"
	if in_mine(p):
		return "stone"
	# the saloon: the rooms upstairs are carpeted, the hall and the porch are planks
	if p.z < 3.0 and absf(p.x) < 9.5 and p.y > -1.0:
		if p.y > SaloonUpstairs.FLOOR_Y - 0.3 and Furniture.ROOM.has_point(Vector2(p.x, p.z)) \
				and not SaloonUpstairs.in_void(Vector2(p.x, p.z)):
			return "carpet"
		return "wood"
	var b := building_at(w, p)
	if b:
		if b.kind in CARPET_KINDS:
			return "carpet"
		if b.kind in STONE_KINDS:
			return "stone"
		return "wood"
	return "sand"


## The enterable town building whose interior holds `p`, or null.
static func building_at(w: SaloonWorld, p: Vector3) -> Building:
	if w == null:
		return null
	for b: Building in w.buildings.values():
		if is_instance_valid(b) and b.interior.grow(0.1).has_point(b.to_local(p) + Vector3(0, 0.5, 0)):
			return b
	return null


## Inside the mine gallery (the walkable tunnel into the cliff).
static func in_mine(p: Vector3) -> bool:
	var l := Basis(Vector3.UP, -Mine.YAW) * (p - Mine.origin())
	return l.z > 0.3 and l.z < Mine.GALLERY_END + 0.5 and absf(l.x) < 3.0 and l.y < 4.0 and l.y > -1.0


## One footstep of the player at `p`: the boots (owner's recording) plus the ground's own layer.
static func footstep(w: SaloonWorld, p: Vector3) -> String:
	var s := at(w, p)
	var m: Array = MIX[s]
	if m[0] > -60.0:
		Game.sfx("boot_%d" % randi_range(1, 6), p, m[0])
	if m[1] != "":
		Game.sfx("%s%d" % [m[1], randi_range(1, 3)], p, m[2])
	return s
