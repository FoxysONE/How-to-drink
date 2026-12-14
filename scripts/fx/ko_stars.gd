class_name KoStars
extends Node3D
## Cartoon stars turning round a knocked-out head (Slap.knock_out). Follows the head of `visual` (its 1.7 m point,
## wherever the body lies), each star a flat yellow five-point star facing the camera, bobbing on its orbit.

const COUNT := 5
const RADIUS := 0.32
const SPEED := 3.2 ## rad/s
const COLOR := Color("ffd84a")

var visual: Node3D
var _stars: Array[MeshInstance3D] = []
var _a := 0.0


func _init(v: Node3D) -> void:
	visual = v
	name = "KoStars"
	top_level = true


func _ready() -> void:
	var mesh := star_mesh(0.085, 0.036)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = COLOR
	mat.emission_enabled = true
	mat.emission = COLOR
	mat.emission_energy_multiplier = 0.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in COUNT:
		var s := MeshInstance3D.new()
		s.mesh = mesh
		s.material_override = mat
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(s)
		_stars.append(s)
	scale = Vector3.ONE * 0.2
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_follow()


func _process(delta: float) -> void:
	_a += delta * SPEED
	_follow()


func _follow() -> void:
	if not is_instance_valid(visual):
		return
	global_position = visual.to_global(Vector3(0, 1.72, 0)) + Vector3.UP * 0.22
	for i in _stars.size():
		var a := _a + TAU * i / _stars.size()
		_stars[i].position = Vector3(cos(a) * RADIUS, sin(a * 2.0 + i) * 0.05, sin(a) * RADIUS)
		_stars[i].scale = Vector3.ONE * (0.8 + 0.25 * sin(_a * 3.0 + i))


## A flat five-point star in the XY plane (front face +Z), `outer` / `inner` radii.
static func star_mesh(outer: float, inner: float) -> ArrayMesh:
	var v := PackedVector3Array()
	for i in 10:
		var r := outer if i % 2 == 0 else inner
		var a := PI / 2 + TAU * i / 10.0
		var p := Vector3(cos(a) * r, sin(a) * r, 0)
		var a2 := PI / 2 + TAU * (i + 1) / 10.0
		var r2 := outer if (i + 1) % 2 == 0 else inner
		var q := Vector3(cos(a2) * r2, sin(a2) * r2, 0)
		v.append_array([Vector3.ZERO, q, p])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
