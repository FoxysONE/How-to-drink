class_name FaceRig
extends SkeletonModifier3D
## Cheap facial expressions for the prototype characters (tools/forge/families/cowboy_proto.py):
## pupils (eye_l/eye_r rotate the eyeball), upper lids (lid_l/lid_r, folded inside the skull at rest),
## jaw (mouth opening) and a head tilt on the neck. Runs after the animation, like HeadLook.
## Values are semantic and expressed in character space; `expression` blends to a preset.

## The lids are folded back 118 degrees inside the skull in the model (cowboy_proto.py).
const PRESETS := {
	# gaze: Vector2(yaw +left, pitch +up) per eye; lid: 0 open .. 1 shut; jaw: 0 shut .. 1 open; eye: eyeball scale
	"neutral": {},
	"surprised": {"lid": [0.0, 0.0], "jaw": 0.75, "eye": 1.14, "gaze": [Vector2(0, 0.08), Vector2(0, 0.08)], "tilt": -0.04},
	"confused": {"gaze": [Vector2(0.35, 0.3), Vector2(-0.3, -0.2)], "jaw": 0.15, "tilt": 0.16, "lid": [0.0, 0.35]},
	"annoyed": {"lid": [0.62, 0.62], "lid_tilt": 0.32, "gaze": [Vector2(0, -0.05), Vector2(0, -0.05)], "jaw": 0.0},
	"satisfied": {"lid": [0.5, 0.5], "lid_tilt": -0.12, "jaw": 0.22, "tilt": -0.08, "gaze": [Vector2(0, 0.12), Vector2(0, 0.12)]},
	"tired": {"lid": [0.78, 0.84], "gaze": [Vector2(0, -0.18), Vector2(0, -0.18)], "jaw": 0.3, "tilt": 0.12},
	"side": {"gaze": [Vector2(-0.55, 0.0), Vector2(-0.55, 0.0)], "lid": [0.25, 0.25]},
	"drunk": {"lid": [0.55, 0.78], "gaze": [Vector2(0.3, 0.1), Vector2(-0.2, -0.15)], "jaw": 0.45, "tilt": 0.22, "eye": 1.04},
}

var expression := "neutral"
var _cur := {}


func _target() -> Dictionary:
	var p: Dictionary = PRESETS.get(expression, {})
	return {"gaze": p.get("gaze", [Vector2.ZERO, Vector2.ZERO]), "lid": p.get("lid", [0.0, 0.0]), "lid_tilt": p.get("lid_tilt", 0.0),
		"jaw": p.get("jaw", 0.0), "tilt": p.get("tilt", 0.0), "eye": p.get("eye", 1.0)}


## Blends toward the preset (k = 1 snaps: benches).
func step(k: float) -> void:
	var t := _target()
	if _cur.is_empty():
		_cur = t.duplicate(true)
	for key: String in t:
		var a: Variant = _cur[key]
		var b: Variant = t[key]
		if a is Array:
			for i in 2:
				a[i] = lerp(a[i], b[i], k)
		else:
			_cur[key] = lerp(a, b, k)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	step(minf(get_process_delta_time() * 8.0, 1.0))
	for i in 2:
		var s := "lr"[i]
		var side := 1.0 if i == 0 else -1.0
		var g: Vector2 = _cur.gaze[i]
		# yaw +left: around +Y a positive angle turns -Z (front) toward -X (the character's right)
		_rotate(sk, "eye_" + s, Basis(Vector3.UP, -g.x) * Basis(Vector3.RIGHT, g.y), _cur.eye)
		var lid: float = _cur.lid[i]
		# the lid shows from about 70 degrees; 0.75 puts its edge across the eye centre, 1 nearly shut
		var close := 0.0 if lid < 0.01 else -deg_to_rad(70.0 + 88.0 * clampf(lid, 0.0, 1.0))
		_rotate(sk, "lid_" + s, Basis(Vector3.BACK, side * _cur.lid_tilt * minf(lid * 3.0, 1.0)) * Basis(Vector3.RIGHT, close), _cur.eye)
	_rotate(sk, "jaw", Basis(Vector3.RIGHT, -0.32 * _cur.jaw), 1.0)
	_rotate(sk, "neck", Basis(Vector3.BACK, _cur.tilt), 1.0)


## Applies a rotation given in skeleton space at the bone's rest orientation (conjugated into bone space).
func _rotate(sk: Skeleton3D, bone_name: String, r: Basis, scale_k: float) -> void:
	var b := sk.find_bone(bone_name)
	if b < 0:
		return
	var g := sk.get_bone_global_rest(b).basis.orthonormalized()
	var local := g.inverse() * r * g
	sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b) * local.get_rotation_quaternion())
	if not is_equal_approx(scale_k, 1.0):
		sk.set_bone_pose_scale(b, Vector3.ONE * scale_k)
