class_name Player
extends CharacterBody3D
## First-person controller: walk/run/jump/crouch, mouse look, raycast interaction,
## one carried item (a drink id from Game.DRINKS, or "dirty_mugs").

signal target_changed(prompt: String)
signal held_changed(item: String)

const WALK := 3.6
const RUN := 6.2
const CROUCH := 1.8
const JUMP := 4.6
const STAND_HEIGHT := 1.75
const CROUCH_HEIGHT := 1.1
const EYE := 1.6
const CROUCH_EYE := 0.95
const REACH := 2.6

var held := ""
var target: Node = null
var crouching := false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

var camera: Camera3D
var ray: RayCast3D
var _shape: CapsuleShape3D
var _col: CollisionShape3D
var _hand: Node3D
var _held_visual: Node3D
var _pitch := 0.0
var _bob := 0.0
var _step_dist := 0.0
var _walked := 0.0
var _kick := 0.0      # hand punch on interaction
var _pop := 0.0       # held item rising into the hand
var _sway := Vector2.ZERO # hand lag behind the mouse
var _dip := 0.0       # camera dip on landing
var _was_air := false
var _base_fov := 75.0
var _last_prompt := ""


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.32
	_shape.height = STAND_HEIGHT
	_col = CollisionShape3D.new()
	_col.shape = _shape
	_col.position.y = STAND_HEIGHT / 2
	add_child(_col)
	add_to_group("player")
	camera = Camera3D.new()
	camera.position.y = EYE
	camera.fov = 75
	camera.near = 0.05
	add_child(camera)
	ray = RayCast3D.new()
	ray.target_position = Vector3(0, 0, -REACH)
	ray.collision_mask = 1 | 4 | 8
	camera.add_child(ray)
	_hand = Node3D.new()
	_hand.position = Vector3(0.32, -0.32, -0.55)
	camera.add_child(_hand)
	camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	if Game.ui_blocking or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var s := Settings.mouse_sensitivity * 0.01
		rotate_y(-event.relative.x * s)
		_sway = (_sway + event.relative * 0.0003).limit_length(0.06)
		_pitch = clampf(_pitch - event.relative.y * s * (-1.0 if Settings.invert_y else 1.0), -1.45, 1.45)
		camera.rotation.x = _pitch
	elif Game.build_active:
		return
	elif event.is_action_pressed("interact"):
		_kick = 1.0
		if target and target.has_method("interact") and target.get_prompt(self) != "":
			target.interact(self)
			_refresh_prompt(true)
	elif event.is_action_pressed("drop") and held != "":
		if held in Game.DRINKS:
			Game.notify(tr("NOTE_POURED"))
		set_held("")


func _physics_process(delta: float) -> void:
	var active := not Game.ui_blocking and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if not is_on_floor():
		velocity.y -= gravity * delta
	if active:
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if look != Vector2.ZERO:
			rotate_y(-look.x * delta * 2.6 * Settings.look_speed)
			_pitch = clampf(_pitch - look.y * delta * 2.0 * Settings.look_speed * (-1.0 if Settings.invert_y else 1.0), -1.45, 1.45)
			camera.rotation.x = _pitch
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if active else Vector2.ZERO
	var want_crouch := active and Input.is_action_pressed("crouch")
	if want_crouch != crouching and (want_crouch or not test_move(global_transform, Vector3.UP * (STAND_HEIGHT - CROUCH_HEIGHT))):
		crouching = want_crouch
		_shape.height = CROUCH_HEIGHT if crouching else STAND_HEIGHT
		_col.position.y = _shape.height / 2
	if active and Input.is_action_just_pressed("jump") and is_on_floor() and not crouching:
		velocity.y = JUMP
	var speed := (CROUCH if crouching else (RUN if active and Input.is_action_pressed("sprint") else WALK)) * Game.skill_mult("speed")
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var accel := 14.0 if is_on_floor() else 3.0
	velocity.x = lerpf(velocity.x, dir.x * speed, clampf(accel * delta, 0, 1))
	velocity.z = lerpf(velocity.z, dir.z * speed, clampf(accel * delta, 0, 1))
	move_and_slide()

	# camera height, bob and footsteps
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	var moving := is_on_floor() and flat_speed > 0.5
	if moving and Game.tutorial == 0:
		_walked += flat_speed * delta
		if _walked > 4.0:
			Game.tutorial_event("moved")
	_bob += delta * flat_speed * 2.2 if moving else 0.0
	var eye := CROUCH_EYE if crouching else EYE
	var m := Settings.motion
	if is_on_floor() and _was_air:
		_dip = 0.07
	_was_air = not is_on_floor()
	_dip = move_toward(_dip, 0.0, delta * 0.4)
	camera.position.y = lerpf(camera.position.y, eye + (sin(_bob) * 0.035 * m if moving else 0.0) - _dip * m, clampf(delta * 12, 0, 1))
	var running := active and Input.is_action_pressed("sprint") and flat_speed > 4.0
	camera.fov = lerpf(camera.fov, _base_fov + (5.0 * m if running else 0.0), clampf(delta * 6, 0, 1))
	_kick = move_toward(_kick, 0.0, delta * 7.0)
	_pop = move_toward(_pop, 0.0, delta * 5.0)
	_sway = _sway.lerp(Vector2.ZERO, clampf(delta * 8.0, 0, 1))
	_hand.position = Vector3(0.32 - _sway.x * m, -0.32 + _sway.y * m - _kick * 0.05 * m, -0.55 - _kick * 0.08 * m)
	_hand.rotation.x = -_kick * 0.25 * m
	if moving:
		_step_dist += flat_speed * delta
		if _step_dist > 1.6:
			_step_dist = 0.0
			Game.sfx(("step_wood_%d" if on_wood() else "step_sand_%d") % randi_range(1, 3), global_position, -10.0)

	_update_target()
	if _held_visual:
		_held_visual.position.y = sin(_bob * 0.5) * 0.01 * Settings.motion - _pop * 0.22 * Settings.motion


func _update_target() -> void:
	var hit: Node = ray.get_collider() if ray.is_colliding() else null
	var found: Node = hit
	while found and not found.has_method("interact"):
		found = found.get_parent()
	if found != target:
		target = found
	_refresh_prompt()


func _refresh_prompt(force := false) -> void:
	var p := ""
	if target and is_instance_valid(target) and not Game.build_active:
		p = target.get_prompt(self)
	if p != _last_prompt or force:
		_last_prompt = p
		target_changed.emit(p)


func set_held(item: String) -> void:
	held = item
	_pop = 1.0 if item != "" else 0.0
	if item != "":
		Game.tutorial_event("held")
	if _held_visual:
		_held_visual.queue_free()
		_held_visual = null
	if item in Game.DRINKS:
		var d: Dictionary = Game.DRINKS[item]
		var model: String = "bottle" if d.infinite else Catalog.CONTAINERS[d.container][0]
		_held_visual = load("res://assets/models/%s.glb" % model).instantiate()
		_held_visual.scale = Vector3.ONE * (1.4 if d.infinite else 2.2)
		Visuals.tint(_held_visual, {"glass": d.color, "liquid": d.color})
	elif item == "dirty_mugs":
		_held_visual = Node3D.new()
		for i in 2:
			var m: Node3D = load("res://assets/models/mug.glb").instantiate()
			m.position = Vector3(i * 0.12 - 0.06, -0.05, 0)
			_held_visual.add_child(m)
	if _held_visual:
		_hand.add_child(_held_visual)
	held_changed.emit(item)
	_refresh_prompt(true)


func held_name() -> String:
	if held in Game.DRINKS:
		return tr(Game.DRINKS[held].name)
	if held == "dirty_mugs":
		return tr("ITEM_DIRTY")
	return ""


## Wooden floor under the player: the saloon or any building interior (footstep sound by surface).
func on_wood() -> bool:
	if global_position.z < 3.0 and absf(global_position.x) < 9.5:
		return true
	var w := get_parent() as SaloonWorld
	if w:
		for b: Building in w.buildings.values():
			if b.interior.grow(0.1).has_point(b.to_local(global_position) + Vector3(0, 0.5, 0)):
				return true
	return false
