class_name Resident
extends CharacterBody3D
## A townsperson: persistent identity (Residents.ROSTER) walking the town navmesh under TownSim's
## orders. Idle residents cost almost nothing: no per-frame work unless walking, and the animation
## is switched off when the player is far away.

signal arrived

var data: Dictionary = {}
var sim: TownSim
var visual: CharacterVisual
var agent: NavigationAgent3D
var activity := "home"       ## home | work | stroll | visit | sit | chat | saloon | leave
var block := -1               ## routine block the current plan was made for
var dwell := 0.0              ## seconds left on the current local action
var at_home := true           ## hidden, outside the town
var seat: Dictionary = {}     ## claimed SeatSlot (TownSim), {} if none
var visitor := false          ## traveler from the train: not persistent
var speed := 1.4
var running := false ## fleeing home (Monday raid): RUN pose, double speed
var bubble: Label3D

var _target := Vector3.ZERO
var _moving := false
var _on_arrive: Callable
var _repath := 0.0
var _stuck_t := 0.0
var _stuck_n := 0
var _last := Vector3.ZERO
var _bubble_t := 0.0


func setup(d: Dictionary, s: TownSim) -> void:
	data = d
	sim = s
	speed = 1.25 + float(d.seed % 7) * 0.05
	visitor = d.get("visitor", false)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.875
	add_child(col)
	agent = NavigationAgent3D.new()
	agent.radius = 0.4
	agent.height = 1.8
	agent.path_desired_distance = 0.5
	add_child(agent)
	visual = CharacterVisual.new()
	add_child(visual)
	var rng := RandomNumberGenerator.new()
	rng.seed = data.seed
	visual.apply_look(Archetypes.roll(data.arch, rng))
	bubble = Label3D.new()
	bubble.position.y = 2.35
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font_size = 40
	bubble.outline_size = 12
	bubble.pixel_size = 0.0022
	Visuals.fade_at_distance(bubble, 8.0, 1.0)
	bubble.outline_modulate = Color("2b2724")
	bubble.no_depth_test = false
	bubble.visible = false
	add_child(bubble)
	set_hidden_at_home(at_home)


func display_name() -> String:
	return data.name


# ---------------------------------------------------------------- visibility
func set_hidden_at_home(on: bool) -> void:
	at_home = on
	visible = not on
	process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT
	collision_layer = 0 if on else 4


## Appears at `pos` (a gate or a building entrance).
func appear_at(pos: Vector3) -> void:
	global_position = pos
	set_hidden_at_home(false)


# ---------------------------------------------------------------- movement
## Walks to `pos` over the navmesh. Returns false (and does nothing) if it cannot be reached.
func go_to(pos: Vector3, on_arrive := Callable(), arrive_dist := 0.6) -> bool:
	var map := get_world_3d().navigation_map
	var snapped := NavigationServer3D.map_get_closest_point(map, pos)
	if Vector2(snapped.x - pos.x, snapped.z - pos.z).length() > 1.2:
		return false # not on the navmesh
	var path := NavigationServer3D.map_get_path(map, global_position, snapped, true)
	if path.size() < 2 and global_position.distance_to(snapped) > 1.0:
		return false
	if path.size() >= 2 and path[path.size() - 1].distance_to(snapped) > 1.0:
		return false # partial path: blocked
	_target = snapped
	_on_arrive = on_arrive
	_moving = true
	_stuck_n = 0
	agent.target_desired_distance = arrive_dist * 0.7
	agent.target_position = snapped
	return true


func stop() -> void:
	_moving = false
	velocity = Vector3.ZERO


func face_toward(p: Vector3) -> void:
	var d := p - global_position
	rotation.y = atan2(-d.x, -d.z)


func _physics_process(delta: float) -> void:
	if _bubble_t > 0.0:
		_bubble_t -= delta
		if _bubble_t <= 0.0:
			bubble.visible = false
	if not _moving:
		return
	var to := _target - global_position
	to.y = 0.0
	if to.length() < 0.6:
		_moving = false
		velocity = Vector3.ZERO
		visual.pose = CharacterVisual.Pose.STAND
		var cb := _on_arrive
		_on_arrive = Callable()
		if cb.is_valid():
			cb.call()
		arrived.emit()
		return
	_repath -= delta
	if _repath <= 0.0:
		_repath = 1.0
		agent.target_position = _target
	var dir := agent.get_next_path_position() - global_position
	dir.y = 0.0
	if dir.length() < 0.05 or agent.is_navigation_finished():
		dir = to
	dir = dir.normalized()
	var spd := speed * (2.0 if running else 1.0)
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 8.0, 0, 1))
	visual.walk_speed = spd
	visual.pose = CharacterVisual.Pose.RUN if running else CharacterVisual.Pose.WALK
	_stuck_t += delta
	if _stuck_t > 1.5: # blocked: after ~4.5 s of no progress, repath, then skip ahead
		_stuck_n = _stuck_n + 1 if global_position.distance_to(_last) < 0.3 else 0
		_last = global_position
		_stuck_t = 0.0
		if _stuck_n == 2:
			_repath = 0.0
		elif _stuck_n >= 4:
			global_position = Vector3(_target.x, global_position.y, _target.z)


func say(text: String, seconds := 4.0) -> void:
	bubble.text = text
	bubble.visible = true
	_bubble_t = seconds


# ---------------------------------------------------------------- interaction
func get_prompt(_player: Player) -> String:
	if activity == "chat":
		return ""
	return tr("PROMPT_TALK") % data.name


func interact(_player: Player) -> void:
	sim.talk_to(self)
