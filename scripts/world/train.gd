class_name Train
extends Node3D
## The railway: a steam locomotive with two cars and a goods car on the track behind the station.
## Its position is a pure function of the town hour (timetable in Game.TRAINS), so it is always
## consistent with the clock and the save. When it stops it unloads travelers (TownSim) and goods
## (Game.train_arrived signal -> deliveries).

const TRACK_Z := 37.0
const STOP_X := 4.0       ## loco centre when stopped (the train spans the station)
const APPROACH := 0.8     ## hours of arrival run
const DWELL := 1.5        ## hours stopped
const LEAVE := 0.8        ## hours of departure run
const RUN := 75.0         ## metres of visible approach/departure run
## Wheels: [model, side x, along y (Blender), radius] - spun with the distance travelled.
const WHEELS := [
	["train_loco", [-0.5, 0.8, 2.1], 0.62, 0.98], ["train_loco", [3.7], 0.36, 0.98], ["train_loco", [-4.1, -5.7], 0.4, 0.98],
	["train_car", [-2.55, -1.65, 1.65, 2.55], 0.36, 0.92], ["train_goods", [-2.55, -1.65, 1.65, 2.55], 0.36, 0.92],
]
const CONSIST := [["train_loco", 0.0], ["train_car", -10.0], ["train_car", -17.4], ["train_goods", -24.8]]

var sim: TownSim
var player: Node3D

var _fired := {}   # slot -> day the arrival was processed
var _smoke: CPUParticles3D
var _chug: AudioStreamPlayer3D
var _whistled := -1
var _was_moving := false
var _wheels: Array = [] # [pivot, radius, sign]
var _last_x := 0.0


func _ready() -> void:
	position = Vector3(0, 0, TRACK_Z)
	for c: Array in CONSIST:
		var m: Node3D = load("res://assets/models/%s.glb" % c[0]).instantiate()
		m.position.x = c[1]
		m.rotation.y = -PI / 2 # model front (-Z) -> +X
		add_child(m)
		Visuals.texture(m)
		for w: Array in WHEELS:
			if w[0] == c[0]:
				for y: float in w[1]:
					for side: int in [-1, 1]:
						_add_wheel(m, Vector3(side * w[3], w[2], -y), w[2], side)
	_smoke = CPUParticles3D.new()
	_smoke.position = Vector3(0.0, 3.4, -4.15).rotated(Vector3.UP, -PI / 2)
	_smoke.position = Vector3(4.15, 3.4, 0.0)
	_smoke.amount = 24
	_smoke.lifetime = 2.2
	_smoke.direction = Vector3(0.0, 1.0, 0.0)
	_smoke.spread = 18.0
	_smoke.initial_velocity_min = 1.4
	_smoke.initial_velocity_max = 2.2
	_smoke.gravity = Vector3(-0.8, 0.3, 0.0)
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.4
	var sm := SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.5
	sm.radial_segments = 6
	sm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.83, 0.8, 0.7)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = mat
	_smoke.mesh = sm
	_smoke.emitting = false
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke)
	_chug = AudioStreamPlayer3D.new()
	_chug.stream = Game.looping_stream("train_chug_loop")
	_chug.unit_size = 22.0
	_chug.volume_db = -4.0
	add_child(_chug)
	visible = false


## Returns {x, state: "away"|"arriving"|"stopped"|"leaving", slot}.
static func state_at(h: float) -> Dictionary:
	for i in Game.TRAINS.size():
		var t: float = Game.TRAINS[i]
		if h >= t - APPROACH and h < t:
			var u := (h - (t - APPROACH)) / APPROACH
			return {"x": STOP_X - RUN * (1.0 - u) * (1.0 - u), "state": "arriving", "slot": i}
		if h >= t and h < t + DWELL:
			return {"x": STOP_X, "state": "stopped", "slot": i}
		if h >= t + DWELL and h < t + DWELL + LEAVE:
			var u := (h - t - DWELL) / LEAVE
			return {"x": STOP_X + RUN * u * u, "state": "leaving", "slot": i}
	return {"x": -999.0, "state": "away", "slot": -1}


func _add_wheel(parent: Node3D, pos: Vector3, r: float, side: int) -> void:
	var pivot := Node3D.new()
	pivot.position = pos
	pivot.scale = Vector3.ONE * r
	if side < 0:
		pivot.rotation.y = PI # hub faces outward
	var mesh: Node3D = load("res://assets/models/train_wheel.glb").instantiate()
	mesh.position.y = -1.0
	pivot.add_child(mesh)
	parent.add_child(pivot)
	Visuals.texture(mesh)
	_wheels.append([pivot, r, side])


func _process(_delta: float) -> void:
	var st := state_at(Game.hour())
	var away: bool = st.state == "away"
	if not away:
		var dx: float = st.x - _last_x if _last_x != 0.0 else 0.0
		_last_x = st.x
		if absf(dx) < 5.0: # forward rolling = negative turn about the model's X axle
			for w: Array in _wheels:
				w[0].rotation.x -= w[2] * 0.0 + (dx / w[1]) * float(w[2])
	else:
		_last_x = 0.0
	if visible == away:
		visible = not away
	if away:
		_smoke.emitting = false
		_chug.stop()
		_was_moving = false
		return
	position.x = st.x
	var moving: bool = st.state != "stopped"
	_smoke.emitting = true
	if moving and not _chug.playing:
		_chug.play()
	elif not moving and _chug.playing:
		_chug.stop()
	if st.state == "arriving" and _whistled != st.slot:
		_whistled = st.slot
		Game.sfx("train_whistle", global_position + Vector3(-30, 3, 0), 2.0)
	if st.state == "stopped" and _fired.get(st.slot, -1) != Game.day:
		_fired[st.slot] = Game.day
		_unload(st.slot)


func _unload(slot: int) -> void:
	Game.train_arrived.emit(slot)
	if sim == null:
		return
	var next: float = Game.TRAINS[slot + 1] if slot + 1 < Game.TRAINS.size() else 22.6
	var count := 1 + int(Game.reputation * 0.6) + (1 if slot % 2 == 0 else 0)
	sim.spawn_visitors(count, next - 0.3)
	Game.notify(tr("NOTE_TRAIN_ARRIVES") % count)
