class_name Train
extends Node3D
## The railway: a steam locomotive with two cars and a goods car on the track behind the station.
## Its position is a pure function of the town hour (timetable in Game.TRAINS), so it is always
## consistent with the clock and the save. When it stops it unloads travelers (TownSim) and goods
## (Game.train_arrived signal -> deliveries).
## Owner 2026-12-15 ("refais le train, développe son utilité"): the cars are solid (AnimatableBody3D, moved in
## the physics step), so players jump on the coach platforms and ride; at the town limit a rider jumps off
## (ride_limit). While it stands in the station, thirsty passengers lean in the coach windows on the station side and
## pay double for the drink they call for (WindowPassenger). Co-op: the timetable is the synced clock, a served
## passenger is told to the others through Net.train_served.

static var TRACK_Z := Town.wz(37.0) ## design z 37, moves with the station
static var STOP_X := 4.0 + Town.shift("station").x ## loco centre when stopped (the train spans the station)
const APPROACH := 0.8     ## hours of arrival run
const DWELL := 1.5        ## hours stopped
const LEAVE := 0.8        ## hours of departure run
const RUN := 110.0        ## metres of visible approach/departure run
## Wheels: [model, side x, along y (Blender), radius] - spun with the distance travelled.
const WHEELS := [
	["train_loco", [-0.5, 0.8, 2.1], 0.62, 0.98], ["train_loco", [3.7], 0.36, 0.98], ["train_loco", [-4.1, -5.7], 0.4, 0.98],
	["train_car", [-2.55, -1.65, 1.65, 2.55], 0.36, 0.92], ["train_goods", [-2.55, -1.65, 1.65, 2.55], 0.36, 0.92],
]
const CONSIST := [["train_loco", 0.0], ["train_car", -10.0], ["train_car", -17.4], ["train_goods", -24.8]]
## Solid parts per model, in model space (Godot: x = Blender x, y = Blender z, z = -Blender y): [centre, size].
const SOLIDS := {
	"train_loco": [[Vector3(0, 2.0, -0.3), Vector3(2.4, 2.4, 11.6)]],
	"train_car": [[Vector3(0, 2.23, 0), Vector3(2.36, 2.34, 6.0)], [Vector3(0, 1.0, 0), Vector3(2.4, 0.12, 7.56)],
		[Vector3(0.75, 1.56, -3.73), Vector3(0.75, 1.0, 0.06)], [Vector3(-0.75, 1.56, -3.73), Vector3(0.75, 1.0, 0.06)],
		[Vector3(0.75, 1.56, 3.73), Vector3(0.75, 1.0, 0.06)], [Vector3(-0.75, 1.56, 3.73), Vector3(0.75, 1.0, 0.06)]],
	"train_goods": [[Vector3(0, 2.0, 0), Vector3(2.4, 2.1, 7.2)]],
}
const STEP_Z := [0.27, 0.53, 0.8] ## tops of the coach side steps (train_car in vehicles.py)
const WINDOW_Y := [-2.4, -1.2, 0.0, 1.2, 2.4] ## coach window centres along the car (Blender y, vehicles.py)
const THIRSTY_MULT := 2 ## passengers pay this times the menu price
const RIDE_MARGIN := 4.0 ## m before the town's east limit where a rider jumps off

var sim: TownSim
var player: Node3D

var _fired := {}   # slot -> day the arrival was processed
var _smoke: CPUParticles3D
var _chug: AudioStreamPlayer3D
var _whistled := -1
var _was_moving := false
var _wheels: Array = [] # [pivot, radius, sign]
var _last_x := 0.0
var _coaches: Array[Node3D] = []
var _bodies: Array[AnimatableBody3D] = []
var passengers: Array = [] ## the WindowPassenger nodes of the current stop
var _thirsty_stop := "" ## "day:slot" whose passengers were placed


## A thirsty passenger in a coach window: wants one drink, pays THIRSTY_MULT times its price.
class WindowPassenger:
	extends Node3D
	var train: Train
	var index := 0
	var want := ""
	var served := false
	var visual: CharacterVisual
	var tag: Label3D

	func price() -> int:
		return int(Game.DRINKS[want].price) * THIRSTY_MULT

	func prompt(p: Node) -> String:
		if served:
			return ""
		var drink := tr(Game.DRINKS[want].name)
		if p is Player and (p as Player).carries(want):
			return tr("TRAIN_THIRSTY_SERVE") % [drink, price()]
		return tr("TRAIN_THIRSTY_WANTS") % drink

	func use(p: Node) -> void:
		if served or not (p is Player) or not (p as Player).give(want):
			return
		Game.earn(price(), 0)
		Game.sfx("coin", global_position + Vector3.UP * 2.0, -4.0)
		FX.float_text(get_tree(), "+$%d" % price(), global_position + Vector3(0, 2.7, 0), Color("f2c94c"))
		Net.train_served(index)
		mark_served()

	func mark_served() -> void:
		if served:
			return
		served = true
		tag.text = tr("TRAIN_THIRSTY_THANKS")
		tag.modulate = Color("8fd17a")
		visual.pose = CharacterVisual.Pose.CHEER


func _ready() -> void:
	position = Vector3(0, 0, TRACK_Z)
	for c: Array in CONSIST:
		var m: Node3D = load("res://assets/models/%s.glb" % c[0]).instantiate()
		m.position.x = c[1]
		m.rotation.y = -PI / 2 # model front (-Z) -> +X
		add_child(m)
		Visuals.texture(m)
		if c[0] == "train_car":
			_coaches.append(m)
		_add_solids(m, c[0])
		for w: Array in WHEELS:
			if w[0] == c[0]:
				for y: float in w[1]:
					for side: int in [-1, 1]:
						_add_wheel(m, Vector3(side * w[3], w[2], -y), w[2], side)
	_smoke = CPUParticles3D.new()
	_smoke.position = Vector3(4.3, 4.0, 0.0) # balloon stack top (Blender (0, 4.3, 3.95))
	_smoke.amount = 24
	_smoke.lifetime = 2.2
	_smoke.direction = Vector3(0.0, 1.0, 0.0)
	_smoke.spread = 18.0
	_smoke.initial_velocity_min = 1.4
	_smoke.initial_velocity_max = 2.2
	_smoke.gravity = Vector3(-0.8, 0.3, 0.0)
	_smoke.scale_amount_min = 0.7
	_smoke.scale_amount_max = 1.4
	_smoke.mesh = FX.quad("smoke") # V7 smoke_curl sprite
	_smoke.color_ramp = FX.ramp("smoke")
	_smoke.emitting = false
	_smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_smoke)
	_chug = AudioStreamPlayer3D.new()
	_chug.stream = Game.looping_stream("train_chug_loop")
	_chug.unit_size = 22.0
	_chug.volume_db = -12.0
	_chug.bus = "Ambience"
	add_child(_chug)
	visible = false
	position.x = -999.0


## Collision for one car: AnimatableBody3D on the world layer (people stand and ride on it, NPCs walk round it).
func _add_solids(m: Node3D, model: String) -> void:
	var body := AnimatableBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.sync_to_physics = false # moved through the parent: Train._carry moves riders
	var parts: Array = SOLIDS[model].duplicate()
	if model == "train_car": # side steps at both ends, both sides
		for e: int in [-1, 1]:
			for s: int in [-1, 1]:
				for i in STEP_Z.size():
					parts.append([Vector3(s * (1.15 + 0.12 * (2 - i)), STEP_Z[i] - 0.03, -e * 3.4), Vector3(0.42, 0.06, 0.6)])
	for part: Array in parts:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[1]
		shape.shape = box
		shape.position = part[0]
		body.add_child(shape)
	m.add_child(body)
	_bodies.append(body)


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


func _physics_process(_delta: float) -> void:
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
		position.x = -999.0
		_clear_passengers()
		return
	_carry(get_tree().get_first_node_in_group("player") as Player, st.x - position.x)
	position.x = st.x
	if st.state == "stopped":
		_place_passengers(st.slot)
	else:
		_clear_passengers()
		ride_limit(get_tree().get_first_node_in_group("player") as Player)
	var moving: bool = st.state != "stopped"
	_smoke.emitting = true
	if moving and not _chug.playing:
		_chug.play()
	elif not moving and _chug.playing:
		_chug.stop()
	if st.state == "arriving" and _whistled != st.slot:
		_whistled = st.slot
		Game.sfx("train_whistle", global_position + Vector3(-45, 3, 0), 2.0)
	if st.state == "stopped" and _fired.get(st.slot, -1) != Game.day:
		_fired[st.slot] = Game.day
		_unload(st.slot)


## A player standing on the train moves with it (a body moved through its parent gives no platform velocity).
func _carry(p: Player, dx: float) -> void:
	if p == null or not is_instance_valid(p) or dx == 0.0 or absf(dx) > 5.0 or not p.is_on_floor():
		return
	var at := p.global_position
	if at.y > 0.85 and absf(at.z - TRACK_Z) < 1.5 and at.x < position.x + 6.5 and at.x > position.x - 29.0:
		p.global_position.x += dx


## A player riding (or standing on the rails) close to the town's east limit jumps off beside the track, on the
## station side, before the bounds wall would pinch them against the moving cars.
func ride_limit(p: Player) -> bool:
	if p == null or not is_instance_valid(p) or not p.is_inside_tree():
		return false
	var at := p.global_position
	var limit := SaloonWorld.PLAY_MAX.x - RIDE_MARGIN
	if at.x < limit or absf(at.z - TRACK_Z) > 1.6 or at.x > position.x + 7.0 or at.x < position.x - 29.0:
		return false
	p.global_position = Vector3(limit - 1.0, maxf(at.y, 0.5), TRACK_Z - 2.6)
	p.velocity = Vector3(-2.0, 3.0, -2.5)
	Game.sfx("whoosh", p.global_position, -6.0)
	Game.notify_minor(tr("NOTE_TRAIN_JUMP_OFF"))
	return true


## Thirsty passengers for stop `slot`: 2 (3 with a good name) at seeded windows of the coaches' station side,
## each calling for a drink the saloon can pour. Same seed on every machine (co-op).
static func thirsty_for(day: int, slot: int, reputation: float) -> Array:
	var drinks: Array = Catalog.all_ids().filter(func(id: String) -> bool:
		return Catalog.lock_reason(id) == "" and Catalog.container_owned(id))
	if drinks.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 31 + slot * 7 + 3
	var seats: Array = range(2 * WINDOW_Y.size())
	var out: Array = []
	for i in 2 + (1 if reputation >= 2.0 else 0):
		var seat: int = seats.pop_at(rng.randi() % seats.size())
		out.append({"seat": seat, "want": drinks[rng.randi() % drinks.size()], "look": rng.randi()})
	return out


func _place_passengers(slot: int) -> void:
	var key := "%d:%d" % [Game.day, slot]
	if _thirsty_stop == key or _coaches.is_empty():
		return
	_clear_passengers()
	_thirsty_stop = key
	var list := thirsty_for(Game.day, slot, Game.reputation)
	for i in list.size():
		var d: Dictionary = list[i]
		var coach := _coaches[int(d.seat) / WINDOW_Y.size() % _coaches.size()]
		var wy: float = WINDOW_Y[int(d.seat) % WINDOW_Y.size()]
		var wp := WindowPassenger.new()
		wp.train = self
		wp.index = i
		wp.want = d.want
		wp.position = Vector3(-0.8, 0.62, -wy) # behind the window, feet under the floor: head and shoulders show
		wp.rotation.y = PI / 2 # faces the model's -x: the station side
		coach.add_child(wp)
		wp.visual = CharacterVisual.make("traveler", int(d.look))
		wp.add_child(wp.visual)
		wp.visual.pose = CharacterVisual.Pose.TALK
		var it := Interactable.make(Vector3(0.8, 0.9, 0.9), Vector3(0, 1.6, -0.75))
		it.collision_layer = 8 # interact-only
		it.prompt_fn = wp.prompt
		it.interacted.connect(wp.use)
		wp.add_child(it)
		wp.tag = StoryDirector._label3d(tr(Game.DRINKS[wp.want].name) + " !", wp, 2.3)
		wp.tag.font_size = 30
		wp.tag.modulate = Color("f2c94c")
		passengers.append(wp)
	if not list.is_empty():
		Game.notify(tr("NOTE_TRAIN_THIRSTY") % list.size())


func _clear_passengers() -> void:
	for wp: Node in passengers:
		if is_instance_valid(wp):
			wp.queue_free()
	passengers.clear()


## Co-op: another player served passenger `i` of this stop.
func served_remote(i: int) -> void:
	if i >= 0 and i < passengers.size() and is_instance_valid(passengers[i]):
		passengers[i].mark_served()


func _unload(slot: int) -> void:
	Game.train_arrived.emit(slot)
	if sim == null:
		return
	var next: float = Game.TRAINS[slot + 1] if slot + 1 < Game.TRAINS.size() else 22.6
	var count := 1 + int(Game.reputation * 0.6) + (1 if slot % 2 == 0 else 0)
	sim.spawn_visitors(count, next - 0.3)
	Game.notify(tr("NOTE_TRAIN_ARRIVES") % count)
