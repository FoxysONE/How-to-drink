class_name Snake
extends Node3D
## Desert snake (owner playtest 1, D3: "snakes of several colours"). Slithers over the open ground around
## Dusty Spur and never into a lot (buildings, yards, pens) nor out of the play area; when the player comes
## close it stops, coils, raises its head towards them and rattles (rattlers) or hisses (the others), strikes
## at the air if they step closer, and slithers off once they have gone. Harmless: a warning, no damage.
## Bone-less chain (tools/forge/families/snake.py): "Head" and the body segments S00..S13 follow the trail of
## the head (follow-the-leader), so the sinuous path of the head becomes the body's S-curves.

const VARIANTS := ["diamondback", "coral", "green", "black"]
const RATTLERS := ["diamondback"]
const SEGMENTS := 14
const SEG_LEN := 0.09
const TRAIL_STEP := 0.03
const SPEED := 0.5            ## m/s along its path
const WAVELENGTH := 0.9       ## m per S-curve
const ALERT := 3.6            ## player distance that makes it coil
const CALM := 6.0             ## ... and the distance at which it lets go
const STRIKE := 1.6
const ACTIVE := 70.0          ## beyond this distance from the player it does nothing at all
const MARGIN := 2.0           ## kept off lot rectangles and the edge of the play area
## [design position, variant]: open ground at the edges of town, away from the street (Town.at at spawn).
const HOMES := [[Vector3(-36, 0, 26), "diamondback"], [Vector3(48, 0, 24), "coral"], [Vector3(-14, 0, -21), "green"],
	[Vector3(20, 0, -17), "black"], [Vector3(30, 0, 31), "diamondback"]]

enum State { SLITHER, REST, COIL }

var variant := "diamondback"
var home := Vector3.ZERO
var roam := 7.0
var player: Node3D
var state := State.SLITHER
var rng := RandomNumberGenerator.new()

var _head: Node3D
var _tongue: Node3D
var _rattle: Node3D
var _segs: Array[Node3D] = []
var _trail := PackedVector3Array() ## head positions, newest first; [0] is the head itself
var _pos := Vector3.ZERO
var _yaw := 0.0                    ## heading of the path (forward = (-sin, 0, -cos), like the model's -Z)
var _wave := 0.0
var _target := Vector3.ZERO
var _timer := 0.0
var _coil := 0.0                   ## 0 stretched on its trail .. 1 coiled
var _coil_at := Vector3.ZERO
var _coil_face := 0.0
var _calm_t := 0.0
var _sound_t := 0.0
var _strike_t := 0.0
var _lunge := 0.0
var _t := 0.0


## The town's snakes under one node, a few only (performance): one per HOMES entry.
static func populate(world: Node3D, the_player: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "Snakes"
	world.add_child(root)
	for i in HOMES.size():
		var s := Snake.make(HOMES[i][1], Town.at(HOMES[i][0]), 4100 + i)
		s.player = the_player
		root.add_child(s)
	return root


static func make(kind: String, at: Vector3, seed_value: int) -> Snake:
	var s := Snake.new()
	s.variant = kind
	s.home = at
	s.rng.seed = seed_value
	s.name = "Snake_" + kind
	return s


## True where a snake may not go: any lot rectangle (with a margin) or the edge of the play area.
static func blocked(p: Vector3) -> bool:
	for id: String in Town.LOTS:
		var r: Array = Town.LOTS[id][1]
		var s := Town.shift(id)
		if p.x > r[0] + s.x - MARGIN and p.x < r[2] + s.x + MARGIN and p.z > r[1] + s.z - MARGIN and p.z < r[3] + s.z + MARGIN:
			return true
	var lo: Vector2 = SaloonWorld.PLAY_MIN
	var hi: Vector2 = SaloonWorld.PLAY_MAX
	return p.x < lo.x + MARGIN or p.x > hi.x - MARGIN or p.z < lo.y + MARGIN or p.z > hi.y - MARGIN


func _ready() -> void:
	var model: Node3D = load("res://assets/models/snake_%s.glb" % variant).instantiate()
	add_child(model)
	_head = model.find_child("Head", true, false)
	_tongue = model.find_child("Tongue", true, false)
	_rattle = model.find_child("Rattle", true, false)
	for i in SEGMENTS:
		_segs.append(model.find_child("S%02d" % i, true, false))
	_pos = home
	_yaw = rng.randf() * TAU
	var back := -_dir(_yaw)
	for k in int((SEGMENTS + 2) * SEG_LEN / TRAIL_STEP) + 2:
		_trail.append(_pos + back * k * TRAIL_STEP)
	_pick_target()
	_pose()


func head_position() -> Vector3:
	return to_global(_pos)


func is_rattler() -> bool:
	return variant in RATTLERS


func _process(delta: float) -> void:
	var near := INF
	if player and is_instance_valid(player):
		var pp := to_local(player.global_position)
		near = Vector2(pp.x - _pos.x, pp.z - _pos.z).length()
	if near > ACTIVE:
		return
	step(delta, near)


## One update; `near` is the player's ground distance to the head (INF when there is none). Public for tests.
func step(delta: float, near: float) -> void:
	_t += delta
	_strike_t -= delta
	_sound_t -= delta
	if near < ALERT and state != State.COIL:
		state = State.COIL
		_coil_at = _pos - _dir(_yaw) * 0.25
		_coil_face = _yaw
		_sound_t = 0.0
		_calm_t = 0.0
	if state == State.COIL:
		_coil_step(delta, near)
	else:
		_coil = maxf(0.0, _coil - delta * 1.5)
		if _coil <= 0.0:
			if state == State.REST:
				_timer -= delta
				if _timer <= 0.0:
					state = State.SLITHER
					_pick_target()
			else:
				_slither(delta)
	_pose()


func _coil_step(delta: float, near: float) -> void:
	_coil = minf(1.0, _coil + delta * 2.2)
	if player and is_instance_valid(player):
		var pp := to_local(player.global_position)
		var want := atan2(-(pp.x - _coil_at.x), -(pp.z - _coil_at.z))
		_coil_face = lerp_angle(_coil_face, want, minf(1.0, delta * 4.0))
	if _sound_t <= 0.0:
		_sound_t = 1.5 if is_rattler() else 2.6
		Game.sfx("snake_rattle" if is_rattler() else "snake_hiss", head_position(), -4.0 if is_rattler() else -8.0)
	if near < STRIKE and _strike_t <= 0.0:
		_strike_t = 2.0
		_lunge = 1.0
		Game.sfx("snake_hiss", head_position(), -3.0)
	_lunge = maxf(0.0, _lunge - delta * 3.5)
	if near > CALM:
		_calm_t += delta
		if _calm_t > 1.5: # the player has gone: uncoil and slither away from where they were
			state = State.SLITHER
			_yaw = _coil_face + PI
			_pick_target(true)
	else:
		_calm_t = 0.0


func _slither(delta: float) -> void:
	var to := _target - _pos
	to.y = 0.0
	if to.length() < 0.4:
		if rng.randf() < 0.45:
			state = State.REST
			_timer = rng.randf_range(4.0, 12.0)
			return
		_pick_target()
		return
	var want := atan2(-to.x, -to.z)
	_yaw = lerp_angle(_yaw, want, minf(1.0, delta * 0.8))
	var dist := SPEED * delta
	_wave += dist * TAU / WAVELENGTH
	var heading := _yaw + 1.05 * sin(_wave) # serpentine: the head swings, the body follows its trail
	var next := _pos + _dir(heading) * dist
	if blocked(to_global(next)):
		_pick_target(true)
		_yaw += PI * 0.5
		return
	_pos = next
	_trail[0] = _pos
	if _trail.size() > 1 and _trail[0].distance_to(_trail[1]) >= TRAIL_STEP:
		_trail.insert(0, _pos)
		_trail.resize(int((SEGMENTS + 2) * SEG_LEN / TRAIL_STEP) + 2)


func _pick_target(away := false) -> void:
	for i in 12:
		var a := rng.randf() * TAU
		var p := home + Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(1.5, roam)
		if away and (p - _pos).dot(_dir(_yaw)) < 0.0:
			continue
		if not blocked(to_global(p)):
			_target = p
			return
	_target = home


static func _dir(yaw: float) -> Vector3:
	return Vector3(-sin(yaw), 0.0, -cos(yaw))


## Point `d` metres back along the trail from the head.
func _trail_at(d: float) -> Vector3:
	var acc := 0.0
	for i in range(1, _trail.size()):
		var seg := _trail[i - 1].distance_to(_trail[i])
		if acc + seg >= d and seg > 0.0001:
			return _trail[i - 1].lerp(_trail[i], (d - acc) / seg)
		acc += seg
	return _trail[_trail.size() - 1]


## Places every part from a chain of joints: the trail of the head (stretched) blended into the coil
## (a flat spiral on the ground, the neck rising at its front towards the player, the tail lifted).
## Each part sits on its front joint and points from the joint behind it (yaw and pitch).
func _pose() -> void:
	var c := _coil
	var coil: Array[Vector3] = []
	if c > 0.0:
		coil = _coil_joints()
	var joints: Array[Vector3] = []
	for k in SEGMENTS + 1:
		var p := _trail_at(k * SEG_LEN)
		if c > 0.0:
			p = p.lerp(coil[k], c)
		joints.append(p)
	for i in range(-1, SEGMENTS):
		var part: Node3D = _head if i < 0 else _segs[i]
		var j := maxi(i, 0)
		var d := joints[j] - joints[j + 1]
		part.position = joints[j]
		part.rotation = Vector3(atan2(d.y, Vector2(d.x, d.z).length()), atan2(-d.x, -d.z), 0.0)
	if c > 0.0: # the head looks level at the player and lunges on a strike
		_head.rotation.x = lerpf(_head.rotation.x, -0.1, c) + 0.35 * _lunge
		_head.rotation.y = lerp_angle(_head.rotation.y, _coil_face, c)
		_head.position += _dir(_coil_face) * 0.3 * _lunge
	var flick := 1.0 if fmod(_t, 1.7) < 0.35 or (c > 0.5 and fmod(_t, 0.8) < 0.3) else 0.15
	if _tongue:
		_tongue.scale.z = flick
	if _rattle:
		_rattle.rotation.z = sin(_t * 70.0) * 0.5 * c
		_rattle.position.x = sin(_t * 90.0) * 0.006 * c


## Joints of the coiled pose: 0..2 the neck rising over the front of the coil, then a flat spiral
## winding inwards, the last joints lifted so the tail (and its rattle) stands up in the middle.
func _coil_joints() -> Array[Vector3]:
	var fwd := _dir(_coil_face)
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var p0 := _coil_at + fwd * 0.24
	var out: Array[Vector3] = [p0 + fwd * 0.05 + Vector3(0, 0.24, 0), p0 + fwd * 0.02 + Vector3(0, 0.16, 0),
		p0 - fwd * 0.02 + Vector3(0, 0.07, 0)]
	var phi := 0.0
	var r := 0.24
	for k in range(3, SEGMENTS + 1):
		var q := _coil_at + (fwd * cos(phi) + right * sin(phi)) * r
		if k >= SEGMENTS - 1:
			q.y = 0.06 * (k - SEGMENTS + 2)
		out.append(q)
		phi += SEG_LEN / r
		r = maxf(0.09, r - 0.013)
	return out
