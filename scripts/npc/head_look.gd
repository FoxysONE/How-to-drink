class_name HeadLook
extends SkeletonModifier3D
## Turns the head bone toward `target` (the player's camera) on top of the current animation pose.
## Yaw only, clamped, smoothed; weight fades in/out so the head never snaps.

const MAX_YAW := 1.0 ## about 57 degrees
const MAX_PITCH := 0.35

var target: Node3D
var _yaw := 0.0
var _pitch := 0.0
var _weight := 0.0


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var bone := sk.find_bone("head")
	if bone < 0:
		return
	var dt := get_process_delta_time()
	var want_yaw := 0.0
	var want_pitch := 0.0
	var want_w := 0.0
	if target != null and is_instance_valid(target) and target.is_inside_tree():
		var head := sk.get_bone_global_pose(bone).origin
		var d := sk.global_transform.affine_inverse() * target.global_position - head
		var flat := Vector2(d.x, d.z).length()
		if flat > 0.05:
			want_yaw = clampf(atan2(-d.x, -d.z), -MAX_YAW, MAX_YAW)
			want_pitch = clampf(atan2(d.y, flat), -MAX_PITCH, MAX_PITCH)
			want_w = 1.0
	_weight = move_toward(_weight, want_w, dt * 3.0)
	if _weight <= 0.001:
		return
	_yaw = lerpf(_yaw, want_yaw, minf(dt * 6.0, 1.0))
	_pitch = lerpf(_pitch, want_pitch, minf(dt * 6.0, 1.0))
	var q := sk.get_bone_pose_rotation(bone)
	var turn := Quaternion(Vector3.UP, _yaw * _weight) * Quaternion(Vector3.RIGHT, -_pitch * _weight)
	sk.set_bone_pose_rotation(bone, q * turn)
