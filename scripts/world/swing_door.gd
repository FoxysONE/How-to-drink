class_name SwingDoor
extends Node3D
## Saloon bat-wing doors: pushed open by anyone walking through, then swing back
## with a springy wobble. No colliders, so NPC navigation ignores them.

const OPEN_ANGLE := 1.35
const SPRING := 60.0
const DAMPING := 3.5

var _left: Node3D
var _right: Node3D
var _angle := 0.0
var _vel := 0.0
var _push := 1.0
var _bodies: Array[Node3D] = []


func _ready() -> void:
	_left = Node3D.new()
	_left.position = Vector3(-0.98, 0.45, 0)
	_left.add_child(load("res://assets/models/door_wing.glb").instantiate())
	add_child(_left)
	_right = Node3D.new()
	_right.position = Vector3(0.98, 0.45, 0)
	var w: Node3D = load("res://assets/models/door_wing.glb").instantiate()
	w.rotation.y = PI
	_right.add_child(w)
	add_child(_right)
	var area := Area3D.new()
	area.collision_layer = 0
	area.collision_mask = 2 | 4
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.0, 2.4, 1.8)
	shape.shape = box
	shape.position.y = 1.2
	area.add_child(shape)
	add_child(area)
	area.body_entered.connect(_on_enter)
	area.body_exited.connect(func(b: Node3D) -> void: _bodies.erase(b))


func _on_enter(b: Node3D) -> void:
	if _bodies.is_empty():
		# coming from outside (+Z) pushes the wings inward (positive angle)
		_push = 1.0 if to_local(b.global_position).z > 0.0 else -1.0
		if absf(_angle) < 0.3:
			Game.sfx("door_creak", global_position, -8.0)
	_bodies.append(b)


func _process(delta: float) -> void:
	var target := OPEN_ANGLE * _push if not _bodies.is_empty() else 0.0
	_vel += (target - _angle) * SPRING * delta
	_vel *= maxf(0.0, 1.0 - DAMPING * delta)
	_angle += _vel * delta
	_left.rotation.y = _angle
	_right.rotation.y = -_angle
