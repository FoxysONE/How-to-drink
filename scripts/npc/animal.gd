class_name Animal
extends Node3D
## Animated town animal (dog, cat, chicken, cow). Procedural animation of the joint-origin parts of the
## forge models: legs swing while walking, head bobs/pecks/grazes while idle, tail wags. Wanders inside
## a rectangle and only moves where the navmesh exists. Costs nothing when far from the player.

const SPECS := { # speed, step swing (rad), idle (min,max seconds), leg names, y offset of nothing
	"dog": {"speed": 1.5, "swing": 0.7, "idle": [3.0, 9.0]},
	"cat": {"speed": 1.1, "swing": 0.8, "idle": [6.0, 16.0]},
	"chicken": {"speed": 0.8, "swing": 0.9, "idle": [1.0, 4.0]},
	"cow": {"speed": 0.6, "swing": 0.45, "idle": [6.0, 14.0]},
	# Asset Forge V2 species (same joint names as the forge animals): "model" points at their GLB
	"rooster": {"speed": 0.9, "swing": 0.9, "idle": [1.5, 5.0], "model": "forge2/animal_rooster", "biped": true, "rest": "peck"},
	"donkey": {"speed": 0.7, "swing": 0.5, "idle": [8.0, 18.0], "model": "forge2/animal_donkey", "rest": "graze"},
	"rabbit": {"speed": 1.8, "swing": 0.9, "idle": [2.0, 6.0], "model": "forge2/animal_rabbit"},
}

signal lassoed

var kind := "dog"
var area := Rect2(-10, 4.8, 20, 6)
var rng := RandomNumberGenerator.new()
var player: Node3D

var _spec: Dictionary
var _legs: Array[Node3D] = []
var _head: Node3D
var _tail: Node3D
var _wings: Array[Node3D] = []
var _target := Vector3.ZERO
var _walking := false
var _idle := 1.0
var _t := 0.0
var _phase := 0.0
var _peck := 0.0


static func make(animal_kind: String, pos: Vector3, region: Rect2, seed_value: int) -> Animal:
	var a := Animal.new()
	a.kind = animal_kind
	a.area = region
	a.position = pos
	a.rng.seed = seed_value
	return a


func _ready() -> void:
	_spec = SPECS[kind]
	var m: Node3D = load("res://assets/models/%s.glb" % _spec.get("model", kind)).instantiate()
	add_child(m)
	Visuals.texture(m)
	for n: Node in m.find_children("*", "Node3D", true, false):
		if n.name.begins_with("Leg"):
			_legs.append(n)
		elif n.name.begins_with("Wing"):
			_wings.append(n)
		elif n.name == "Head":
			_head = n
		elif n.name == "Tail":
			_tail = n
	if kind in LASSO_KINDS:
		var it := Interactable.make(Vector3(0.9, 1.3, 1.8), Vector3(0, 0.8, 0))
		it.collision_layer = 8 # interact-only: the lasso does not block anyone
		it.prompt_key = "PROMPT_LASSO"
		it.interacted.connect(func(_p: Node) -> void: lasso())
		add_child(it)
	rotation.y = rng.randf() * TAU
	_phase = rng.randf() * TAU
	_idle = rng.randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	if player and global_position.distance_squared_to(player.global_position) > 3600.0:
		return # beyond 60 m: frozen
	_t += delta
	if _walking:
		_walk(delta)
	else:
		_idle -= delta
		_rest_pose(delta)
		if _idle <= 0.0:
			_pick_target()


const LASSO_KINDS := ["cow", "donkey"] ## big enough to rope


## Roped by the player: whoosh of the rope, the animal stops dead, turns to face them and protests.
func lasso() -> void:
	Game.sfx("lasso", global_position, -2.0)
	lassoed.emit()
	_walking = false
	_idle = 6.0
	if player:
		var to := player.global_position - global_position
		create_tween().tween_property(self, "rotation:y", rotation.y + wrapf(atan2(-to.x, -to.z) - rotation.y, -PI, PI), 0.6).set_delay(1.6)
	if VOICE.has(kind):
		get_tree().create_timer(2.0).timeout.connect(func() -> void: Game.sfx(VOICE[kind], global_position, -4.0))


const VOICE := {"dog": "dog_bark", "cat": "cat_meow", "chicken": "chicken_cluck", "cow": "cow_moo", "rooster": "rooster_crow", "donkey": "donkey_bray"}


func _pick_target() -> void:
	var dawn := kind == "rooster" and Game.hour() < 8.0 # the rooster earns its keep at sunrise
	if player and rng.randf() < (0.6 if dawn else 0.12) and global_position.distance_to(player.global_position) < (60.0 if dawn else 25.0):
		if VOICE.has(kind): # the rabbit stays silent
			Game.sfx(VOICE[kind], global_position, -8.0)
	var map := get_world_3d().navigation_map
	for i in 6:
		var p := Vector3(rng.randf_range(area.position.x, area.end.x), 0.0, rng.randf_range(area.position.y, area.end.y))
		var s := NavigationServer3D.map_get_closest_point(map, p)
		if Vector2(s.x - p.x, s.z - p.z).length() < 0.4:
			_target = Vector3(p.x, 0.0, p.z)
			_walking = true
			return
	_idle = 2.0


func _walk(delta: float) -> void:
	var to := _target - Vector3(global_position.x, 0.0, global_position.z)
	if to.length() < 0.2:
		_walking = false
		_idle = rng.randf_range(_spec.idle[0], _spec.idle[1])
		return
	var step: Vector3 = to.normalized() * float(_spec.speed) * delta
	global_position += step
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(delta * 6.0, 0.0, 1.0))
	_phase += delta * float(_spec.speed) * 7.0
	var sw: float = _spec.swing
	for i in _legs.size():
		var n := _legs[i]
		var sign_f := 1.0 if (n.name.ends_with("L") != n.name.begins_with("LegB")) else -1.0
		if kind == "chicken" or _spec.get("biped", false):
			sign_f = 1.0 if n.name.ends_with("L") else -1.0
		n.rotation.x = sin(_phase) * sw * sign_f
	if _head:
		_head.rotation.x = sin(_phase * 2.0) * 0.05
	if _tail:
		_tail.rotation.y = sin(_phase) * 0.3
	for w in _wings:
		w.rotation.z = 0.0


func _rest_pose(delta: float) -> void:
	for n in _legs:
		n.rotation.x = lerpf(n.rotation.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))
	if _tail:
		_tail.rotation.y = sin(_t * (6.0 if kind == "dog" else 1.5)) * 0.35
	if _head:
		match _spec.get("rest", kind):
			"chicken", "peck": # peck
				_head.rotation.x = maxf(0.0, sin(_t * 5.0 + _phase)) * 0.9
			"cow", "graze": # graze
				_head.rotation.x = 0.45 + sin(_t * 0.8) * 0.1
			_:
				_head.rotation.x = sin(_t * 0.7 + _phase) * 0.12
				_head.rotation.y = sin(_t * 0.4 + _phase) * 0.35
