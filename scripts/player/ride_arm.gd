class_name RideArm
extends Node3D
## The rider's huge veiny forearm gripping the reins (owner request 2026-12-14, the "veiny forearm while driving"
## meme). A first-person model on the camera (Player._ride_arm): it rises into view when the horse goes faster
## than a trot (sprint = gallop) and drops out of view when it slows down or the player dismounts.
## Model: assets/models/ride_arm.glb (tools/blender/generate_assets.py, ride_arm).

const SHOW_SPEED := Horse.TROT + 1.0 ## flat speed above which the arm comes up (the same threshold as the FOV kick)
const RISE := 4.0  ## grip per second coming up
const DROP := 2.5  ## grip per second going down
## Camera space: the elbow low on the right (out of view), the fist just below the centre, over the horse's neck.
const ELBOW := Vector3(0.52, -0.4, -0.2)
const FIST := Vector3(0.0, -0.2, -0.6)
const KNUCKLES := Vector3(0.35, 1.0, 0.45) ## roughly up, turned towards the camera: the veiny top shows
const HIDDEN := Vector3(0.08, -0.7, 0.15) ## offset when out of view
const SIZE := 1.3 ## the meme wants it bigger than life
## A rider's sun-baked tan: the default skin vanishes against the sand at sunset.
const TAN := {"skin": Color("c07e52"), "skin_shade": Color("9c6040"), "skin_vein": Color("7a3a26")}

var grip := 0.0 ## 0 out of view .. 1 gripping the reins
var _model: Node3D
var _squeeze := 0.0


func _init() -> void:
	_model = load("res://assets/models/ride_arm.glb").instantiate()
	# the model's forward (-Z) runs from the elbow to the fist: the forearm lies diagonally across the lower right
	_model.basis = Basis.looking_at(FIST - ELBOW, KNUCKLES)
	_model.position = ELBOW
	_model.scale = Vector3.ONE * SIZE
	Visuals.tint(_model, TAN)
	add_child(_model)
	visible = false
	position = HIDDEN


## True when `p` rides fast enough to grip the reins hard.
static func wants(p: Player) -> bool:
	return p.mount != null and Vector2(p.velocity.x, p.velocity.z).length() > SHOW_SPEED


## One frame: `on` brings the arm up, `phase` is the horse's gait phase (the fist rides the rhythm).
func step(delta: float, on: bool, phase: float) -> void:
	var was := grip
	grip = move_toward(grip, 1.0 if on else 0.0, delta * (RISE if on else DROP))
	if was < 0.5 and grip >= 0.5:
		_squeeze = 1.0 # the fist clenches as it comes up
	_squeeze = move_toward(_squeeze, 0.0, delta * 3.0)
	visible = grip > 0.001
	if not visible:
		return
	var m := Settings.motion
	var e := ease(grip, -2.0) # in-out: a firm swing up, no linear slide
	var bob := Vector3(sin(phase) * 0.008, (absf(sin(phase)) - 0.5) * 0.05, cos(phase) * 0.02) * m * grip
	position = HIDDEN.lerp(Vector3.ZERO, e) + bob
	_model.scale = Vector3.ONE * SIZE * (1.0 + 0.06 * _squeeze)
