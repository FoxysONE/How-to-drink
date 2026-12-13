class_name ThrownItem
extends RigidBody3D
## Something the owner let go of (drop key): it leaves the hand as a real body, flies, bounces, and glass breaks
## on a hard hit (splash, crash, a few shards). Owner playtest 2026-12-13: "no physics when you throw an object".
## World-only collisions (layer 0, mask 1): it never blocks the player or a customer. Frees itself after a while.

const THROW_SPEED := 6.0   ## m/s along the view
const LOFT := 1.2          ## m/s upward added to a throw
const BREAK_SPEED := 3.2   ## impact speed (m/s) that breaks glass
const LIFETIME := 25.0     ## an unbroken item lies there this long
const SHARDS := 6

var breakable := true
var _prev_v := Vector3.ZERO
var _age := 0.0
var _broken := false


## Takes over `visual` (already in the scene, e.g. the hand model): it keeps its world pose and scale.
static func launch(visual: Node3D, host: Node, vel: Vector3, glass := true) -> ThrownItem:
	var t := ThrownItem.new()
	t.breakable = glass
	host.add_child(t)
	var xf := visual.global_transform
	t.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	visual.get_parent().remove_child(visual)
	t.add_child(visual)
	visual.transform = Transform3D(Basis.from_scale(xf.basis.get_scale()), Vector3.ZERO)
	t.linear_velocity = vel
	t.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
	return t


func _init() -> void:
	collision_layer = 0
	collision_mask = 1
	mass = 0.4
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.06
	sh.height = 0.18
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_prev_v = linear_velocity
	_age += delta
	if _age > LIFETIME or global_position.y < -20.0:
		queue_free()


func _on_hit(_body: Node) -> void:
	var speed := _prev_v.length()
	if breakable and not _broken and speed > BREAK_SPEED:
		shatter()
	elif speed > 1.0:
		Game.sfx("thud", global_position, -10.0, randf_range(1.1, 1.4))


## Glass on the floor: a splash of what was in it, the crash, shards that skid and fade.
func shatter() -> void:
	_broken = true
	var at := global_position
	Game.sfx("crash", at, -6.0, randf_range(1.2, 1.5))
	FX.burst(get_tree(), "splash", at + Vector3(0, 0.1, 0))
	Game.add_stain(at, Stains.SPILL, 0.32) # what was in it ends on the planks (Stains, the broom cleans it)
	var host := get_parent()
	for i in SHARDS:
		var s := RigidBody3D.new()
		s.collision_layer = 0
		s.collision_mask = 1
		s.mass = 0.05
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.04, 0.01, 0.03)
		cs.shape = box
		s.add_child(cs)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = box.size
		m.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.95, 1.0, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.metallic_specular = 1.0
		mat.roughness = 0.05
		m.material_override = mat
		s.add_child(m)
		host.add_child(s)
		s.global_position = at + Vector3(randf_range(-0.05, 0.05), 0.08, randf_range(-0.05, 0.05))
		s.linear_velocity = Vector3(randf_range(-1.5, 1.5), randf_range(0.8, 2.0), randf_range(-1.5, 1.5)) + _prev_v * 0.2
		s.angular_velocity = Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10))
		var tw := s.create_tween()
		tw.tween_interval(2.5)
		tw.tween_property(mat, "albedo_color:a", 0.0, 1.0)
		tw.tween_callback(s.queue_free)
	queue_free()
