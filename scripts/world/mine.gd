class_name Mine
extends Node3D
## La Mine de Dusty Spur (owner's concept sheet assets/concepts/ville/mine.png): out of town on the
## "mine" lot (Town.LOTS), dug into a red cliff against the south-east edge of the play area.
## A timber-framed portal opens on a short walkable gallery (mine_gallery: sealed rock shell, timber
## sets, lanterns, rails, a cart) ending in a chamber with the gold vein: E there picks a nugget, a few
## dollars through Game.mine_gold() (Game.MINE_DAILY a day). In the yard: the headframe and its hoist
## house, a shack, the sorting shelter, carts on rails, crates, dynamite, and Old Jeb the miner.
## Models: tools/forge/families/mine.py. Local space: the node is turned by YAW so every model's front
## (-Z) faces the town; local +Z runs into the cliff (the gallery is z 0 .. GALLERY_END).

const ANCHOR := Vector3(43.75, 0, -15.0) ## design position of the lot anchor (tunnel axis at the cliff face)
const YAW := PI
const GALLERY_END := 12.5
const CHAMBER := 8.4 ## the corridor widens into the end chamber here
const VEIN := Vector3(-1.45, 0, 11.75)
const MINER := Vector3(2.6, 0, -2.6)
const HEADFRAME := Vector3(-5.5, 0, -4.2)
const SHACK := Vector3(8.0, 0, -5.8)
const SHELTER := Vector3(-7.6, 0, -12.2)
const LIGHT := Color("ffc27a")

var world: SaloonWorld
var vein: Interactable
var miner: CharacterVisual
var _line := 0


## World position of the anchor (tunnel mouth, on the ground).
static func origin() -> Vector3:
	return Town.at(ANCHOR)


## Mine-local point -> world.
static func to_world(local: Vector3) -> Vector3:
	return origin() + Basis(Vector3.UP, YAW) * local


static func build(w: SaloonWorld) -> Mine:
	var m := Mine.new()
	m.name = "Mine"
	m.world = w
	m.position = origin()
	m.rotation.y = YAW
	w.level.add_child(m) # under the navigation region: the yard and the gallery are baked
	m._build()
	return m


func _build() -> void:
	for model: String in ["mine_cliff", "mine_portal", "mine_gallery"]:
		_building(model, Vector3.ZERO, 0.0)
	var mesa := world._inst("canyon_mesa", Vector3(-4.0, -0.5, 34.0), PI + 0.1, self) # the canyon the cliff belongs to (scenery, past the play bounds)
	mesa.scale = Vector3(0.75, 0.62, 0.75)
	_building("mine_headframe", HEADFRAME, 0.0)
	_building("mine_shack", SHACK, 0.0)
	_building("mine_shelter", SHELTER, 0.15)
	_ground()
	_rails()
	_carts()
	_props()
	_lights()
	_signs()
	_fences()
	_vein()
	_miner()
	var block := StaticBody3D.new() # no horse in the gallery (physics layer 5, mounted player only)
	block.name = "MountBlock"
	block.collision_layer = Player.MOUNT_BLOCK
	block.collision_mask = 0
	add_child(block)
	world._shape(block, Vector3(3.4, 3.4, 0.4), Vector3(0, 1.7, -0.6))


func _building(model: String, p: Vector3, yaw: float) -> Building:
	var b := Building.create(model, "")
	b.position = p
	b.rotation.y = yaw
	add_child(b)
	return b


## Packed dirt in the yard and a path from the east end of the main street.
func _ground() -> void:
	var dirt := Visuals.textured("street", Color("b98a62"), 0.3)
	_strip(to_world(Vector3(-0.5, 0, -7.2)), to_world(Vector3(-0.5, 0, -7.2)) + Vector3(0, 0, 0.001), 27.0, 14.6, dirt, 0.0)
	var a := to_world(Vector3(1.0, 0, -14.0))
	var mid := Vector3(Town.wx(36.0), 0, Town.wz(-1.0))
	var b := Vector3(Town.wx(32.0), 0, Town.wz(4.0)) # the street's south edge, past the barber's water tower
	_strip(a, mid, 3.6, 0.0, dirt, 0.004)
	_strip(mid, b, 3.6, 0.0, dirt, 0.004)


## Flat ground strip from a to b (width w); `length` overrides the a-b distance when > 0.
func _strip(a: Vector3, b: Vector3, w: float, length: float, mat: Material, lift: float) -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var d := b - a
	pm.size = Vector2(w, length if length > 0.0 else d.length() + w * 0.5)
	m.mesh = pm
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(m)
	m.global_position = (a + b) / 2.0 + Vector3(0, -0.008 + lift, 0)
	if length <= 0.0:
		m.rotation.y = atan2(d.x, d.z)
	else:
		m.rotation.y = YAW


## Track from the end of the gallery out of the portal, curving to the sorting shelter.
func rail_path() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var z := 10.6
	while z > -6.0:
		out.append(Transform3D(Basis(), Vector3(0, 0, z)))
		z -= 1.0
	var c := Vector3(-6.0, 0, -6.0)
	for i in 7:
		var t := (i + 0.5) / 7.0 * deg_to_rad(70.0)
		var p := c + Vector3(6.0 * cos(t), 0, -6.0 * sin(t))
		out.append(Transform3D(Basis(Vector3.UP, t), p))
	return out


func _rails() -> void:
	var mm := MultiMesh.new()
	var piece: Node3D = load("res://assets/models/mine_rail.glb").instantiate()
	var meshes := piece.find_children("*", "MeshInstance3D", true, false)
	var src := (meshes[0] as MeshInstance3D)
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = src.mesh
	var path := rail_path()
	mm.instance_count = path.size()
	for i in path.size():
		mm.set_instance_transform(i, path[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Rails"
	mmi.multimesh = mm
	add_child(mmi)
	piece.free()


func _carts() -> void:
	var path := rail_path()
	_cart("mine_cart_gold", Vector3(0, 0, -3.4), 0.0)
	_cart("mine_cart_gold", Vector3(0, 0, 8.9), 0.0) # in the chamber, under the lanterns
	_roll(_cart("mine_cart_coal", path[path.size() - 1].origin, path[path.size() - 1].basis.get_euler().y), path.slice(path.size() - 9))
	_cart("mine_cart", Vector3(5.2, -0.12, -9.6), 0.5) # off the rails by the shack


func _cart(model: String, p: Vector3, yaw: float) -> StaticBody3D:
	return world._prop(model, p, yaw, Vector3(1.1, 1.15, 1.5), self)


## The coal cart rolls out along the curve to the sorting shelter, waits, rolls back, forever (owner: "moving mine carts").
func _roll(cart: StaticBody3D, track: Array[Transform3D]) -> void:
	cart.name = "RollingCart"
	var tw := cart.create_tween().set_loops()
	var back := track.duplicate()
	back.reverse()
	for leg: Array in [track, back]:
		for t: Transform3D in leg:
			tw.tween_property(cart, "position", t.origin, 0.9)
			tw.parallel().tween_property(cart, "rotation:y", t.basis.get_euler().y, 0.9)
		tw.tween_interval(3.0)


func _props() -> void:
	for c: Array in [["mine_crate", Vector3(4.1, 0, -1.3), 0.2, Vector3(0.7, 0.7, 0.7)],
			["mine_crate", Vector3(4.9, 0, -1.0), -0.3, Vector3(0.7, 0.7, 0.7)],
			["mine_tnt", Vector3(3.7, 0, -2.4), 0.4, Vector3(0.6, 0.6, 0.45)],
			["barrel", Vector3(-3.4, 0, -1.1), 0.0, Vector3(0.65, 0.95, 0.65)],
			["barrel", Vector3(-3.3, 0, -2.0), 1.0, Vector3(0.65, 0.95, 0.65)],
			["mine_crate", Vector3(6.6, 0, -3.3), 0.1, Vector3(0.7, 0.7, 0.7)],
			["mine_crate", Vector3(1.9, 0, 11.6), 0.3, Vector3(0.7, 0.7, 0.7)], # in the chamber
			["mine_tnt", Vector3(1.9, 0, 10.6), -0.2, Vector3(0.6, 0.6, 0.45)],
			["barrel", Vector3(-9.6, 0, -11.0), 0.0, Vector3(0.65, 0.95, 0.65)]]:
		world._prop(c[0], c[1], c[2], c[3], self)
	world._inst("mine_tools", Vector3(5.6, 0, -0.5), PI, self) # leaning on the cliff
	world._inst("mine_tools", Vector3(-1.2, 0, 7.4), -PI / 2, self) # against the gallery wall
	world._inst("mine_rope", Vector3(4.6, 0.72, -1.0), 0.0, self) # on the crate
	world._inst("mine_rope", Vector3(-6.0, 0, -9.6), 0.0, self)


## Lanterns hanging under the timber caps, each with a warm light (the portal's two are in its model).
func _lights() -> void:
	for p: Vector3 in [Vector3(1.0, 2.66, 0.9), Vector3(-1.0, 2.66, 4.9), Vector3(0.9, 3.03, 9.0), Vector3(-1.2, 3.03, 11.0)]:
		world._inst("mine_lantern", p, 0.0, self)
		_light(p + Vector3(0, -0.45, 0), 6.5, 1.6)
	for s: float in [-1.0, 1.0]:
		_light(Vector3(s * 2.75, 2.9, -1.3), 5.0, 1.0)


func _light(p: Vector3, reach: float, energy: float) -> void:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = LIGHT
	l.omni_range = reach
	l.light_energy = energy
	l.shadow_enabled = false
	add_child(l)


func _signs() -> void:
	var t: String = tr("MINE_SIGN").replace("|", "\n")
	var l := world._label(t, 64, Color("efd9a8"), self, Vector3(0, 5.25, -0.81), PI)
	l.line_spacing = -6.0
	var post := StaticBody3D.new() # signpost where the path leaves the street
	post.position = to_local(Vector3(Town.wx(37.5), 0, Town.wz(3.2))) # past the gunsmith porch
	post.rotation.y = -0.6 # facing the street (local -Z is towards the town)
	add_child(post)
	world._inst("mine_signpost", Vector3.ZERO, 0.0, post)
	world._shape(post, Vector3(0.25, 2.2, 0.25), Vector3(0, 1.1, 0))
	world._label(tr("MINE_SIGNPOST"), 52, Color("efd9a8"), post, Vector3(0, 1.66, -0.17), PI)


func _fences() -> void:
	for f: Array in [[Vector3(13.4, 0, -2.6), PI / 2], [Vector3(13.4, 0, -5.7), PI / 2], [Vector3(13.4, 0, -8.8), PI / 2],
			[Vector3(13.4, 0, -11.9), PI / 2], [Vector3(11.9, 0, -14.4), 0.0], [Vector3(8.8, 0, -14.4), 0.0],
			[Vector3(5.7, 0, -14.4), 0.0], [Vector3(-11.6, 0, -14.4), 0.0], [Vector3(-13.1, 0, -12.9), PI / 2]]:
		world._prop("mine_fence", f[0], f[1], Vector3(3.0, 1.1, 0.2), self)


## The gold vein in the chamber: E picks a nugget (Game.mine_gold), worked out after MINE_DAILY a day.
func _vein() -> void:
	vein = Interactable.make(Vector3(1.7, 1.4, 1.2), Vector3(0, 0.7, -0.05))
	vein.name = "GoldVein"
	vein.collision_layer = 1 | 8
	vein.position = VEIN
	vein.rotation.y = 0.25 # its back (model +Z) against the end wall
	add_child(vein)
	world._inst("mine_ore_vein", Vector3.ZERO, 0.0, vein)
	vein.prompt_fn = func(_p: Node) -> String:
		return tr("PROMPT_MINE_VEIN") if Game.mine_left() > 0 else tr("PROMPT_MINE_VEIN_DONE")
	vein.interacted.connect(pick)


## One nugget for the player (also used by the tests). Returns the dollars earned.
func pick(_p: Node = null) -> int:
	var got := Game.mine_gold()
	if got > 0:
		Game.sfx("coin", vein.global_position)
		FX.burst(get_tree(), "sparkle", vein.global_position + Vector3(0, 1.0, 0))
		Game.notify_minor(tr("NOTE_MINE_NUGGET") % [got, Game.mine_left()])
	else:
		Game.notify_minor(tr("NOTE_MINE_DONE"))
	return got


func _miner() -> void:
	var body := Interactable.make(Vector3(0.7, 1.8, 0.7), Vector3(0, 0.9, 0))
	body.name = "Miner"
	body.collision_layer = 1 | 8
	body.position = MINER
	body.rotation.y = 0.5
	body.prompt_key = "PROMPT_MINE_MINER"
	add_child(body)
	miner = CharacterVisual.make("miner", 1849)
	body.add_child(miner)
	body.interacted.connect(func(_p: Node) -> void:
		Game.notify_minor(tr("MINE_MINER_%d" % (1 + _line % 3)))
		_line += 1)
