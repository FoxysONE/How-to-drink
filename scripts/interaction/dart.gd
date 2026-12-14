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
var mask := 1 ## what the flight hits (DartThrow adds people and partners)
var trail := true ## a faint dotted wake while flying (owner lot 3: readable flight)
var _age := 0.0
var _dot_t := 0.0
var _wobble := 0.0 ## seconds of quiver left after biting in
var _rest: Basis
static var _dot_mesh: SphereMesh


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
		_drop_dot(delta)
	elif _wobble > 0.0: # the flights quiver after the point bites, dying out fast
		_wobble = maxf(0.0, _wobble - delta)
		var k := _wobble / 0.45
		global_basis = _rest * Basis(Vector3.RIGHT, sin(_wobble * 55.0) * 0.09 * k) * Basis(Vector3.UP, cos(_wobble * 47.0) * 0.06 * k)


## A tiny cream dot left behind every few centimetres of flight; it shrinks away in a third of a second.
func _drop_dot(delta: float) -> void:
	_dot_t -= delta
	if not trail or _dot_t > 0.0 or not is_inside_tree():
		return
	_dot_t = 0.02
	if _dot_mesh == null:
		_dot_mesh = SphereMesh.new()
		_dot_mesh.radius = 0.0045
		_dot_mesh.height = 0.009
		_dot_mesh.radial_segments = 6
		_dot_mesh.rings = 3
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("efe3c8")
		_dot_mesh.material = m
	var dot := MeshInstance3D.new()
	dot.mesh = _dot_mesh
	dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(dot)
	dot.global_position = global_transform * Vector3(0, 0, 0.13) # at the flights
	var tw := dot.create_tween()
	tw.tween_property(dot, "scale", Vector3.ONE * 0.05, 0.32).set_ease(Tween.EASE_IN)
	tw.tween_callback(dot.queue_free)


## One integration step; true when the dart landed (or gave up) during it.
func step(delta: float) -> bool:
	_age += delta
	var from := global_position
	var to := from + velocity * delta + Vector3.DOWN * 0.5 * GRAVITY * delta * delta # exact under gravity at any step
	velocity.y -= GRAVITY * delta
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, exclude)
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
		_rest = global_basis
		_wobble = 0.45
		Game.sfx("thud", at, -6.0, randf_range(1.35, 1.55)) # a dull thunk; Darts adds the clatter of a miss
	landed.emit(self, at, stuck_in)
	return true
