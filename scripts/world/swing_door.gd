class_name SwingDoor
extends Node3D
## Door that anyone walking through pushes open, then swings back with a springy wobble.
## Defaults are the saloon bat-wings; town buildings use full-height `door_leaf` panels
## (one leaf below 1.3 m, two above). No colliders, so NPC navigation ignores doors.

signal opened(by: Node3D) ## someone walked through a closed door (shop door bells: PropReact)

const OPEN_ANGLE := 1.35

var width := 1.96          ## opening width (m)
var model := "door_wing"   ## leaf model, hinge at its origin, extending along +X
var leaf_len := 0.95       ## native leaf length of `model`
var leaf_y := 0.45         ## leaf bottom height
var spring := 60.0
var damping := 3.5

var _leaves: Array[Node3D] = []
var _angle := 0.0
var _vel := 0.0
var _push := 1.0
var _bodies: Array[Node3D] = []


## Full-height panel door for an opening `w` wide.
static func panel(w: float) -> SwingDoor:
	var d := SwingDoor.new()
	d.width = w
	d.model = "door_leaf"
	d.leaf_len = 1.0
	d.leaf_y = 0.0
	d.spring = 30.0
	d.damping = 6.0
	return d


func _ready() -> void:
	var double := width > 1.3 or model == "door_wing"
	var n := 2 if double else 1
	var leaf_w := (width - 0.04) / n
	for i in n:
		var hinge := Node3D.new()
		hinge.position = Vector3(-width / 2 + 0.02 if i == 0 else width / 2 - 0.02, leaf_y, 0)
		var w: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
		w.scale.x = leaf_w / leaf_len
		if i == 1:
			w.rotation.y = PI
		hinge.add_child(w)
		Visuals.texture(w)
		add_child(hinge)
		_leaves.append(hinge)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2 | 4
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width + 0.1, 2.4, 1.8)
	shape.shape = box
	shape.position.y = 1.2
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_enter)
	area.body_exited.connect(func(b: Node3D) -> void: _bodies.erase(b))
	# no horse through a doorway: a wall on physics layer 5 that only a mounted player collides with
	var block := StaticBody3D.new()
	block.collision_layer = Player.MOUNT_BLOCK
	block.collision_mask = 0
	var bs := CollisionShape3D.new()
	var bb := BoxShape3D.new()
	bb.size = Vector3(width + 0.4, 3.2, 0.3)
	bs.shape = bb
	bs.position.y = 1.6
	block.add_child(bs)
	add_child(block)


## A shove from outside (tornado gusts): the leaves swing and spring back.
func bang(v: float) -> void:
	_vel += v


func _on_enter(b: Node3D) -> void:
	if _bodies.is_empty():
		# coming from outside (+Z) pushes the leaves inward (positive angle)
		_push = 1.0 if to_local(b.global_position).z > 0.0 else -1.0
		if absf(_angle) < 0.3 and (b is Player or _near_player()):
			Game.sfx("door_creak", global_position, -12.0)
		if absf(_angle) < 0.3:
			opened.emit(b)
	_bodies.append(b)


## NPCs open doors all over town all day: only the ones near the player make a sound.
func _near_player() -> bool:
	var p := get_tree().get_first_node_in_group("player") as Node3D
	return p != null and p.global_position.distance_to(global_position) < 12.0


func _process(delta: float) -> void:
	var target := OPEN_ANGLE * _push if not _bodies.is_empty() else 0.0
	_vel += (target - _angle) * spring * delta
	_vel *= maxf(0.0, 1.0 - damping * delta)
	_angle += _vel * delta
	_leaves[0].rotation.y = _angle
	if _leaves.size() > 1:
		_leaves[1].rotation.y = -_angle
