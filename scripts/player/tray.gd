class_name Tray
extends Node3D
## The serving tray (owner playtest 2026-12-13): carries any number of drinks. Glasses fill a layer of
## LAYER on the tray, then stack on top of each other; the stack sways like a spring driven by how the owner
## walks, turns and stops (and by how drunk they are). A tall stack that swings too far drops its top glass,
## which falls as a ThrownItem and breaks. Held in Player._hand; the drinks are Player.held == "tray" + `drinks`.

const LAYER := 7              ## glasses per layer (one in the middle, six around)
const RING := 0.085           ## radius of the six outer places (m, in hand space)
const LAYER_H := 0.105        ## height of one layer of glasses
const STIFF := 26.0           ## spring stiffness of the stack (1/s^2), lower with height
const DAMP := 3.2
const PUSH := 0.012           ## how much the body's acceleration pushes the stack
const TOPPLE := 0.3           ## a stack of 3+ layers loses its top glass when its sway passes TOPPLE / layers
const SHOW := 2.0             ## the drawn sway is this much bigger than the simulated one (readable wobble)

signal glass_fell(drink: String)

var drinks: Array[String] = []
var _glasses: Array[Node3D] = []
var _plate: MeshInstance3D
var sway := Vector2.ZERO      ## top-of-stack offset (x right, y forward), metres
var _sway_v := Vector2.ZERO
var _prev_vel := Vector3.ZERO
var _prev_yaw := 0.0
var _topple_cd := 0.0


func _ready() -> void:
	_plate = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.17
	cm.bottom_radius = 0.16
	cm.height = 0.012
	cm.radial_segments = 16
	_plate.mesh = cm
	var m := Visuals.material(Color("b9b4a8"))
	m.metallic = 0.7
	m.roughness = 0.35
	_plate.material_override = m
	add_child(_plate)
	for g in _glasses:
		add_child(g)


func count() -> int:
	return drinks.size()


func layers() -> int:
	return ceili(float(drinks.size()) / LAYER)


func add(drink: String) -> void:
	drinks.append(drink)
	var g := _glass(drink)
	_glasses.append(g)
	if is_inside_tree():
		add_child(g)
	_place(_glasses.size() - 1)


## Takes one `drink` off the tray (the highest one, so the stack shrinks from the top); false if none.
func take(drink: String) -> bool:
	for i in range(drinks.size() - 1, -1, -1):
		if drinks[i] == drink:
			_remove_at(i)
			return true
	return false


## The top glass's drink, or "".
func top() -> String:
	return drinks.back() if not drinks.is_empty() else ""


func _remove_at(i: int) -> Node3D:
	drinks.remove_at(i)
	var g: Node3D = _glasses[i]
	_glasses.remove_at(i)
	for k in range(i, _glasses.size()):
		_place(k)
	return g


func _glass(drink: String) -> Node3D:
	var d: Dictionary = Game.DRINKS[drink]
	var model: String = Catalog.CONTAINERS[d.container][0] # served glasses, not the house bottles
	var pivot := Node3D.new()
	var g: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
	g.scale = Vector3.ONE * 0.9
	Visuals.tint(g, {"glass": d.color, "liquid": d.color})
	pivot.add_child(g)
	return pivot


## Rest place of glass i: layer i / LAYER, slot i % LAYER (centre, then the ring); upper layers sit a bit inward.
static func rest(i: int) -> Vector3:
	var layer := i / LAYER
	var slot := i % LAYER
	var r := RING * (1.0 - 0.12 * mini(layer, 4))
	var off := Vector2.ZERO if slot == 0 else Vector2.from_angle(TAU * (slot - 1) / 6.0 + layer * 0.5) * r
	return Vector3(off.x, 0.008 + layer * LAYER_H, off.y)


func _place(i: int) -> void:
	_glasses[i].position = rest(i)


## Called each physics frame by the Player with its velocity, yaw and drunkenness (0..3).
func step(delta: float, body_vel: Vector3, yaw: float, drunk: float) -> void:
	if delta <= 0.0:
		return
	var acc := (body_vel - _prev_vel) / delta
	_prev_vel = body_vel
	var turn := wrapf(yaw - _prev_yaw, -PI, PI) / delta
	_prev_yaw = yaw
	var local := acc.rotated(Vector3.UP, -yaw) # body frame from the yaw alone: the hand's basis may be scaled (pop-in tween) or pitched
	var h := maxf(layers(), 1)
	var k := STIFF / (1.0 + 0.35 * (h - 1)) # a tall stack is a soft spring
	var force := -Vector2(local.x, local.z) * PUSH * h - Vector2(turn * 0.02 * h, 0.0)
	force += Vector2(sin(Time.get_ticks_msec() * 0.0017), cos(Time.get_ticks_msec() * 0.0013)) * drunk * 0.05 * h
	_sway_v += (force - sway * k - _sway_v * DAMP) * delta
	sway += _sway_v * delta
	sway = sway.limit_length(0.5)
	if not sway.is_finite() or not _sway_v.is_finite():
		sway = Vector2.ZERO
		_sway_v = Vector2.ZERO
	_topple_cd -= delta
	var top_layer := layers() - 1
	for i in _glasses.size():
		var layer := i / LAYER
		var f := pow(float(layer) / maxf(top_layer, 1.0), 1.6) if top_layer > 0 else 0.0
		var p := rest(i)
		_glasses[i].position = p + Vector3(sway.x, 0.0, sway.y) * f * SHOW
		_glasses[i].rotation = Vector3(sway.y * 1.6 * f * SHOW, 0.0, -sway.x * 1.6 * f * SHOW)
	if top_layer >= 2 and sway.length() > TOPPLE / layers() and _topple_cd <= 0.0:
		_topple_cd = 0.35
		_drop_top()


func _drop_top() -> void:
	var drink := top()
	var g := _remove_at(drinks.size() - 1)
	var vel := global_basis * Vector3(sway.x, 0.6, sway.y).normalized() * 2.0 + _prev_vel
	if is_inside_tree() and get_tree().current_scene:
		ThrownItem.launch(g, get_tree().current_scene, vel).fragile = true
	else:
		g.queue_free()
	glass_fell.emit(drink)


## The drop key on the tray (owner 2026-12-14: "dropping items bugs, it goes to 0"): only the top glass is
## thrown, at `vel`; the tray and the rest stay in hand. Null when the tray is empty.
func throw_top(vel: Vector3) -> ThrownItem:
	if drinks.is_empty():
		return null
	var g := _remove_at(drinks.size() - 1)
	if is_inside_tree() and get_tree().current_scene:
		var t := ThrownItem.launch(g, get_tree().current_scene, vel)
		t.fragile = true
		return t
	g.queue_free()
	return null


## Everything flies off (the tray thrown or dropped): each glass as a ThrownItem; the tray empties.
func scatter(base_vel: Vector3) -> void:
	while not drinks.is_empty():
		var g := _remove_at(drinks.size() - 1)
		if is_inside_tree() and get_tree().current_scene:
			ThrownItem.launch(g, get_tree().current_scene, base_vel + Vector3(randf_range(-1.5, 1.5), randf_range(0.5, 2.0), randf_range(-1.5, 1.5))).fragile = true
		else:
			g.queue_free()
