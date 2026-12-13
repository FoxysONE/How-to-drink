class_name Dart
extends Node3D
## A thrown dart (owner playtest B13: "a real 3D game where you throw darts"). Ballistic flight under gravity,
## swept by a ray each physics step against the world (layer 1): the tip sticks where it lands (the board, the
## wall, a beam) along its flight line, or the dart drops flat on a floor or a table. Model: dart.glb
## (tools/forge/families/throwing.py), tip at the origin pointing -Z, so the basis just looks along the velocity.

signal landed(dart: Dart, point: Vector3, collider: Object)

const GRAVITY := 9.8
const EMBED := 0.012   ## how deep the steel point sinks in
const MAX_FLIGHT := 3.0 ## seconds: a dart that hits nothing by then counts as a miss

var velocity := Vector3.ZERO
var flying := false
var stuck_in: Object = null
var exclude: Array[RID] = []
var _age := 0.0


static func make(flights := Color("a4452c")) -> Dart:
	var d := Dart.new()
	var m: Node3D = load("res://assets/models/dart.glb").instantiate()
	d.add_child(m)
	Visuals.tint(m, {"cloth_red": flights})
	Visuals.set_shadows(m, false)
	return d


## Starts the flight from `from` (world) at `vel` (m/s). The dart must already be in the tree.
func launch(from: Vector3, vel: Vector3) -> void:
	global_position = from
	velocity = vel
	flying = true
	_age = 0.0
	_face(velocity)


func _face(dir: Vector3) -> void:
	if dir.length() < 0.001:
		return
	var n := dir.normalized()
	global_basis = Basis.looking_at(n, Vector3.UP if absf(n.y) < 0.98 else Vector3.RIGHT)


func _physics_process(delta: float) -> void:
	if flying:
		step(delta)


## One integration step; true when the dart landed (or gave up) during it.
func step(delta: float) -> bool:
	_age += delta
	var from := global_position
	var to := from + velocity * delta + Vector3.DOWN * 0.5 * GRAVITY * delta * delta # exact under gravity at any step
	velocity.y -= GRAVITY * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, 1, exclude)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		global_position = to
		_face(velocity)
		if _age > MAX_FLIGHT or to.y < -10.0:
			flying = false
			landed.emit(self, to, null)
			return true
		return false
	flying = false
	var n: Vector3 = hit.normal
	var at: Vector3 = hit.position
	stuck_in = hit.collider
	if n.y > 0.7: # a floor or a table top: it clatters and lies down
		var flat := Vector3(velocity.x, 0.0, velocity.z)
		_face(flat if flat.length() > 0.01 else Vector3.FORWARD)
		global_position = at + Vector3.UP * 0.006
		rotate_object_local(Vector3.FORWARD, randf_range(-0.6, 0.6))
		Game.sfx("thud", at, -14.0, 1.8)
	else: # the point bites along its flight line, the flights a little low from the arc
		_face(velocity)
		global_position = at + velocity.normalized() * EMBED
		Game.sfx("thud", at, -8.0, randf_range(1.7, 2.0))
	landed.emit(self, at, stuck_in)
	return true
