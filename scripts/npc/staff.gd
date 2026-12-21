class_name Staff
extends CharacterBody3D
## A hired employee (Game.STAFF) working in the saloon on the real navmesh:
## - waiter: takes an order nobody handles yet, pulls it at the tap, walks it to the customer (Customer.deliver);
## - cleaner: clears dirty tables and takes the mugs to the sink;
## - dishwasher: Dr Quackenbush after the tonic sabotage (free, a few days), works like the cleaner;
## - musician: plays at the piano (customers get +15 % patience, applied in Customer).
## Works while the saloon is open, otherwise waits by the bar.

const REST := {"waiter": Vector3(-2.2, 0, -3.0), "cleaner": Vector3(-2.2, 0, -11.0), "musician": Vector3(4.0, 0.3, -14.2),
	"dishwasher": Vector3(-2.2, 0, -9.0)}
const SINK := Vector3(-4.55, 0, -10.7) ## before the wash tub (SaloonWorld._build_bar), behind the bar end

var role := "waiter"
var world: SaloonWorld
var agent: NavigationAgent3D
var visual: CharacterVisual
var carry := ""
var busy := false
var rng := RandomNumberGenerator.new()

var _target := Vector3.ZERO
var _moving := false
var _on_arrive := Callable()
var _think_t := 0.5
var _repath := 0.0
var _stuck_t := 0.0
var _last := Vector3.ZERO


func setup(w: SaloonWorld, r: String) -> void:
	world = w
	role = r
	rng.seed = hash(r)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.28
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.875
	add_child(col)
	agent = NavigationAgent3D.new()
	agent.radius = 0.4
	agent.path_desired_distance = 0.5
	add_child(agent)
	visual = CharacterVisual.new()
	add_child(visual)
	visual.apply_look(StoryDirector.quack_look() if role == "dishwasher" else Archetypes.roll(String(Game.STAFF[role].arch), rng))
	set_meta("staff_role", role)


func go_to(pos: Vector3, on_arrive := Callable()) -> void:
	_target = pos
	_on_arrive = on_arrive
	_moving = true
	agent.target_position = pos


func _physics_process(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	if _moving:
		_move(delta)
		return
	velocity.x = 0.0
	velocity.z = 0.0
	move_and_slide()
	_think_t -= delta
	if _think_t <= 0.0 and not busy:
		_think_t = 0.6
		_think()


func _move(delta: float) -> void:
	var to := _target - global_position
	to.y = 0.0
	if to.length() < 0.7:
		_moving = false
		visual.pose = CharacterVisual.Pose.STAND
		var cb := _on_arrive
		_on_arrive = Callable()
		if cb.is_valid():
			cb.call()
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
	var speed := float(Game.STAFF[role].speed)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	move_and_slide()
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 10.0, 0, 1))
	visual.walk_speed = speed
	visual.pose = CharacterVisual.Pose.WALK
	# shortcut: same unstick rule as customers (teleport after ~4.5 s without progress); fine indoors.
	_stuck_t += delta
	if _stuck_t > 1.5:
		_stuck_t = 0.0
		if global_position.distance_to(_last) < 0.3:
			global_position = Vector3(_target.x, global_position.y, _target.z)
		_last = global_position


func _working() -> bool:
	return Game.phase == Game.Phase.OPEN or Game.phase == Game.Phase.LAST_CALL


func _think() -> void:
	if not _working():
		if global_position.distance_to(REST[role]) > 1.0:
			go_to(REST[role])
		return
	match role:
		"waiter": _waiter()
		"cleaner", "dishwasher": _cleaner()
		"musician": _musician()


func _waiter() -> void:
	for c: Customer in world.customers.get_children():
		if c.state != Customer.State.ORDERING or c.has_meta("waiter") or not Game.DRINKS.has(c.order):
			continue
		c.set_meta("waiter", self)
		busy = true
		var drink := c.order
		go_to(Vector3(-2.2, 0, float(SaloonWorld.TAPS.get(drink, -4.6))), func() -> void:
			if not is_instance_valid(c) or c.state != Customer.State.ORDERING or not Game.take_serving(drink):
				_done(c)
				return
			carry = drink
			visual.pose = CharacterVisual.Pose.SERVE
			go_to(c.global_position, func() -> void:
				if is_instance_valid(c):
					c.deliver(carry, float(Game.STAFF.waiter.tip_share))
				carry = ""
				_done(c)))
		return


func _done(c: Node) -> void:
	if is_instance_valid(c) and c.has_meta("waiter"):
		c.remove_meta("waiter")
	busy = false


func _cleaner() -> void:
	for t: SaloonTable in world.tables:
		if not t.dirty or t.has_meta("cleaner"):
			continue
		t.set_meta("cleaner", self)
		busy = true
		go_to(t.global_position, func() -> void:
			if is_instance_valid(t) and t.dirty:
				t.set_dirty(false)
				carry = "dirty_mugs"
			t.remove_meta("cleaner")
			go_to(SINK, func() -> void:
				if carry == "dirty_mugs":
					Game.change_reputation(0.01) # half of what the owner's own washing earns
					Game.sfx("serve", SINK, -10.0)
				carry = ""
				busy = false))
		return


func _musician() -> void:
	if global_position.distance_to(REST.musician) > 1.0:
		go_to(REST.musician)
	else:
		rotation.y = 0.0 # faces the piano (front = -Z)
		visual.pose = CharacterVisual.Pose.WORK
