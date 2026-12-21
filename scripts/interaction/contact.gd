class_name Contact
extends RefCounted
## Contact sounds by material (lot 26, owner: "contact sounds glass / wood / metal by material").
## A surface is "wood" (planks, furniture, the wooden town), "metal" (stove, rails, lamps), "glass" or "dirt"
## (the street). A node says what it is made of with the meta "surface" (on itself or a parent up to 3 levels);
## otherwise the ground answers like the footsteps do (Surface.at: sand is dirt) and everything else is wood. Sounds: tools/audio/generate_feel_sfx.py.

const SOUNDS := {
	"wood": ["tap_wood_1", "tap_wood_2", "tap_wood_3"],
	"metal": ["tap_metal_1", "tap_metal_2"],
	"glass": ["tap_glass_1", "tap_glass_2"],
	"dirt": ["tap_dirt_1", "tap_dirt_2"],
	"stone": ["tap_dirt_2", "tap_wood_3"],
}
const FLOOR := {"sand": "dirt", "carpet": "dirt", "stone": "stone", "wood": "wood"} ## Surface.at -> contact sound set


## What `body` is made of where it was touched at `at` (global).
static func surface_of(body: Node, at: Vector3) -> String:
	var n := body
	for i in 4:
		if n == null:
			break
		if n.has_meta("surface"):
			return String(n.get_meta("surface"))
		n = n.get_parent()
	if at.y < 0.12: # the ground: the same answer as the footsteps (Surface: planks, sand, cellar stone, carpet)
		var w: SaloonWorld = body.get_tree().get_first_node_in_group("world") as SaloonWorld if body and body.is_inside_tree() else null
		if w:
			return String(FLOOR.get(Surface.at(w, at), "wood"))
	return "wood"


## What a carried item is made of: glasses and bottles are glass, the hip flask metal, the dirty mugs
## (glazed earthenware with wooden staves) count as wood: they bounce before they break.
static func item_kind(item: String) -> String:
	if item == "dirty_mugs":
		return "wood"
	if Smoking.is_smoke(item):
		return "dirt" # a soft little thud, nothing to break
	if item in Game.DRINKS:
		var d: Dictionary = Game.DRINKS[item]
		if not d.get("infinite", false) and String(d.get("container", "")) == "flask":
			return "metal"
	return "glass"


## The tap sound for `surface` (a random variant).
static func pick(surface: String) -> String:
	var list: Array = SOUNDS.get(surface, SOUNDS.wood)
	return list[randi() % list.size()]


## One contact: the surface answers, and a glass item adds its own clink. Loudness follows `speed` (m/s).
## Returns the surface sound played (tests).
static func play(item_kind_name: String, surface: String, at: Vector3, speed := 2.0) -> String:
	var vol := clampf(-20.0 + speed * 4.0, -20.0, -4.0)
	var s := pick(surface)
	Game.sfx(s, at, vol, randf_range(0.9, 1.15))
	if item_kind_name != surface and SOUNDS.has(item_kind_name) and item_kind_name != "wood":
		Game.sfx(pick(item_kind_name), at, vol - 4.0, randf_range(0.95, 1.2))
	return s
