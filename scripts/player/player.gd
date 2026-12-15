class_name Player
extends CharacterBody3D
## First-person controller: walk/run/jump/crouch, mouse look, raycast interaction,
## one carried item (a drink id from Game.DRINKS, or "dirty_mugs").

signal target_changed(prompt: String)
signal held_changed(item: String)
const HouseDrink := preload("res://scripts/world/house_drink.gd")

const WALK := 3.6
const RUN := 6.2
const CROUCH := 1.8
const JUMP := 4.6
const STAND_HEIGHT := 1.75
const CROUCH_HEIGHT := 1.1
const EYE := 1.6
const CROUCH_EYE := 0.95
const REACH := 2.6
const ACCEL := 11.0      ## ground response when pushing a direction (1/s)
const DECEL := 17.0      ## ground response when letting go: stops fast, no ice skating
const AIR := 3.0
const COYOTE := 0.12     ## a jump still works this long after walking off an edge
const JUMP_BUFFER := 0.12 ## a jump pressed this long before landing still fires
const STEP_MAX := 0.32   ## ledges up to this high (stairs, thresholds, porches) are walked up without a jump

var held := ""
var tray: Tray ## while held == "tray": the drinks on it (Tray.drinks)
var hotbar: Hotbar ## slots 1-6 / mouse wheel: the hand, the tray, the broom, registered tools (scripts/player/hotbar.gd)
var activity: Node = null ## a first-person activity holding the feet (Darts on the oche): the view still turns
## Owner playtest 2026-12-13: the owner can drink. 0 sober .. 3 legless; each drink adds, it wears off with time.
var drunk := 0.0
const DRUNK_DECAY := 0.006 ## per second: a glass (0.3) wears off in about 50 s (0.012 before: the owner never felt drunk)
const DRUNK_MAX := 3.0
## A joint's puffs (Smoking "high"): 0 straight .. 2 very high. Colours swell, the pace slows a little, and from
## RED_EYES_FROM the owner's eyes go bloodshot (seen by co-op partners; HighView reddens the edges of the view).
var high := 0.0
const HIGH_DECAY := 0.004 ## per second: a whole joint (~1.3) wears off in about five minutes
const HIGH_MAX := 2.0
const RED_EYES_FROM := 0.8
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
var _air_t := 0.0
var _jump_buf := 0.0
var _fall_v := 0.0
var _roll := 0.0      # camera lean into strafes
var tilt := 0.0 ## extra camera roll set from outside (tornado shake)
var _base_fov := 75.0
var _last_prompt := ""
var mount: Horse = null ## riding (mount_horse / dismount)
var _ride_box: CollisionShape3D
var _ride_arm: RideArm ## the veiny forearm on the reins at a gallop (scripts/player/ride_arm.gd)
var slap: Slap ## the empty hand's slap (slap key, scripts/interaction/slap.gd)
var drunk_view: DrunkView ## the swimming double image when drunk (scripts/fx/drunk_view.gd)
var blackout: Blackout ## dead drunk: passed out on the floor (scripts/player/blackout.gd)
var puffs_left := 0 ## the cigar / cigarette in hand (Smoking): puffs left, kept while it is put away in the hotbar
const RIDE_EYE := 2.5
const RIDE_HEIGHT := 2.7
const RIDE_ACCEL := 3.2 ## a horse picks up speed and stops with some weight
const MOUNT_BLOCK := 16 ## physics layer 5: doorways a horse cannot go through (Building, saloon door)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | Horse.BODY_LAYER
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
	_hand.position = Vector3(0.36, -0.36, -0.55)
	camera.add_child(_hand)
	_ride_arm = RideArm.new()
	camera.add_child(_ride_arm)
	slap = Slap.new(self)
	camera.add_child(slap)
	drunk_view = DrunkView.new(self)
	add_child(drunk_view)
	blackout = Blackout.new(self)
	add_child(blackout)
	camera.make_current()
	hotbar = Hotbar.new()
	hotbar.name = "Hotbar"
	add_child(hotbar)


func _unhandled_input(event: InputEvent) -> void:
	if Game.ui_blocking or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or blackout.down:
		return
	if event is InputEventMouseMotion:
		var s := Settings.mouse_sensitivity * 0.01
		rotate_y(-event.relative.x * s)
		_sway = (_sway + event.relative * 0.0003).limit_length(0.06)
		_pitch = clampf(_pitch - event.relative.y * s * (-1.0 if Settings.invert_y else 1.0), -1.45, 1.45)
		camera.rotation.x = _pitch
	elif Game.build_active:
		return
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT \
			and event.is_pressed() and held == "" and slap.target_in_reach() != null:
		slap.swing() # owner 2026-12-15: empty hand + left click on a person slaps (E still talks / serves)
	elif event.is_action_pressed("interact"):
		_kick = 1.0
		if target and target.has_method("interact") and target.get_prompt(self) != "":
			target.interact(self)
			_refresh_prompt(true)
		elif Placing.try_place(self) != null: # a drink set down on the table / counter in view (lot 26)
			_refresh_prompt(true)
		elif mount:
			dismount()
	elif event.is_action_pressed("drop") and held != "":
		if held in Game.DRINKS or (held == "tray" and tray and tray.count() > 0):
			Game.notify_minor(tr("NOTE_POURED"))
		Game.sfx("whoosh", global_position, -14.0)
		throw_held()
	elif event.is_action_pressed("drink"):
		drink()
	elif event.is_action_pressed("slap"):
		slap.swing()


func _physics_process(delta: float) -> void:
	if blackout.down: # lying on the floor: no legs, no hands, the camera is Blackout's
		velocity.x = 0.0
		velocity.z = 0.0
		velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta
		move_and_slide()
		return
	var active := not Game.ui_blocking and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if not is_on_floor():
		velocity.y -= gravity * delta
	if active:
		var look := Input.get_vector("look_left", "look_right", "look_up", "look_down")
		if look != Vector2.ZERO:
			rotate_y(-look.x * delta * 2.6 * Settings.look_speed)
			_pitch = clampf(_pitch - look.y * delta * 2.0 * Settings.look_speed * (-1.0 if Settings.invert_y else 1.0), -1.45, 1.45)
			camera.rotation.x = _pitch
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if active and activity == null else Vector2.ZERO
	var want_crouch := active and Input.is_action_pressed("crouch") and mount == null and activity == null
	if want_crouch != crouching and (want_crouch or not test_move(global_transform, Vector3.UP * (STAND_HEIGHT - CROUCH_HEIGHT))):
		crouching = want_crouch
		_shape.height = CROUCH_HEIGHT if crouching else STAND_HEIGHT
		_col.position.y = _shape.height / 2
	_air_t = 0.0 if is_on_floor() else _air_t + delta
	_jump_buf = JUMP_BUFFER if active and activity == null and Input.is_action_just_pressed("jump") else maxf(0.0, _jump_buf - delta)
	if _jump_buf > 0.0 and _air_t < COYOTE and not crouching and velocity.y <= 0.01 and mount == null:
		velocity.y = JUMP
		_jump_buf = 0.0
		_air_t = COYOTE # no second jump from the coyote window
	var speed := (CROUCH if crouching else (RUN if active and Input.is_action_pressed("sprint") else WALK)) * Game.skill_mult("speed") \
		* (1.0 - 0.12 * minf(high, 1.0)) # stoned: no hurry
	if mount: # crouch = walk, default = trot, sprint = gallop; no strafing gallop
		speed = Horse.WALK if active and Input.is_action_pressed("crouch") else (Horse.GALLOP if active and Input.is_action_pressed("sprint") else Horse.TROT)
		input.x *= 0.4
	var dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	if drunk > 0.05 and dir != Vector3.ZERO and mount == null: # the legs have their own idea of straight
		dir = dir.rotated(Vector3.UP, sin(Time.get_ticks_msec() * 0.0011) * 0.22 * minf(drunk, 2.0))
	var k := ((ACCEL if dir != Vector3.ZERO else DECEL) if mount == null else RIDE_ACCEL) if is_on_floor() else AIR
	var w := 1.0 - exp(-k * delta) # frame-rate independent ease toward the wanted velocity
	velocity.x = lerpf(velocity.x, dir.x * speed, w)
	velocity.z = lerpf(velocity.z, dir.z * speed, w)
	if not is_on_floor():
		_fall_v = maxf(_fall_v, -velocity.y)
	_step_up(delta)
	move_and_slide()

	# camera height, bob and footsteps
	var flat_speed := Vector2(velocity.x, velocity.z).length()
	var moving := is_on_floor() and flat_speed > 0.5
	if moving and Game.tutorial == 0 and mount == null: # on foot: the arrival is in the saddle
		_walked += flat_speed * delta
		if _walked > 4.0:
			Game.tutorial_event("moved")
	_bob += delta * flat_speed * 2.2 if moving else 0.0
	var eye := RIDE_EYE if mount else (CROUCH_EYE if crouching else EYE)
	var m := Settings.motion
	if is_on_floor() and _was_air:
		_dip = clampf(_fall_v * 0.012, 0.015, 0.09) # a small hop barely dips, a real fall lands heavier
		_fall_v = 0.0
	_was_air = not is_on_floor()
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-7.0 * delta))
	_roll = lerpf(_roll, -input.x * 0.022 * m, 1.0 - exp(-6.0 * delta))
	drunk = maxf(0.0, drunk - DRUNK_DECAY * delta)
	high = maxf(0.0, high - HIGH_DECAY * delta)
	var tipsy_roll := sin(Time.get_ticks_msec() * 0.0008) * 0.045 * drunk * m
	camera.rotation.z = _roll + tilt + tipsy_roll
	if tray:
		tray.step(delta, velocity, rotation.y, drunk)
	var bob_y := (mount.ride_bob() if mount else (sin(_bob) * 0.035 if moving else 0.0)) * m
	camera.position.y = lerpf(camera.position.y, eye + bob_y - _dip * m, clampf(delta * 12, 0, 1))
	var running := active and Input.is_action_pressed("sprint") and flat_speed > 4.0
	if mount: # the horse's own rhythm replaces the walking bob and the boots
		running = flat_speed > Horse.TROT + 1.0
		_step_dist = 0.0
	_ride_arm.step(delta, RideArm.wants(self), mount._phase if mount else 0.0)
	camera.fov = lerpf(camera.fov, _base_fov + (5.0 * m if running else 0.0) + drunk * 2.5 * m, clampf(delta * 6, 0, 1))
	_kick = move_toward(_kick, 0.0, delta * 7.0)
	_pop = move_toward(_pop, 0.0, delta * 5.0)
	_sway = _sway.lerp(Vector2.ZERO, clampf(delta * 8.0, 0, 1))
	_hand.position = Vector3(0.36 - _sway.x * m, -0.36 + _sway.y * m - _kick * 0.05 * m, -0.55 - _kick * 0.08 * m)
	_hand.rotation.x = -_kick * 0.25 * m
	if moving:
		_step_dist += flat_speed * delta
		if _step_dist > 1.6:
			_step_dist = 0.0
			# cowboy boots (owner's recording) plus the ground's own layer: sand, stone, carpet (scripts/audio/surface.gd)
			Surface.footstep(get_parent() as SaloonWorld, global_position)

	_update_target()
	if _held_visual:
		_held_visual.position.y = (-0.12 if held == "tray" else 0.0) + sin(_bob * 0.5) * 0.01 * Settings.motion - _pop * 0.22 * Settings.motion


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
	if p == "" and held in Game.DRINKS and not Game.build_active and not Placing.spot(self).is_empty():
		p = tr("PROMPT_PUT_DOWN") % held_name()
	if p != _last_prompt or force:
		_last_prompt = p
		target_changed.emit(p)


func set_held(item: String) -> void:
	held = item
	_pop = 1.0 if item != "" else 0.0
	if item != "":
		Game.tutorial_event("held")
	if item != "tray" and tray:
		tray = null # its node is the held visual, tweened away below
	if _held_visual: # put down: the item slips out of view instead of vanishing
		var old := _held_visual
		_held_visual = null
		var tw := old.create_tween().set_parallel()
		tw.tween_property(old, "position", old.position + Vector3(0.05, -0.28, 0.06), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(old, "scale", old.scale * 0.7, 0.16)
		tw.chain().tween_callback(old.queue_free)
	if item == "tray":
		tray = Tray.new()
		tray.glass_fell.connect(func(_d: String) -> void: Game.notify_minor(tr("NOTE_TRAY_FELL")))
		tray.position = Vector3(-0.3, -0.12, -0.2) # low in the view, a bit to the left of the hand
		_held_visual = tray
	elif item != "":
		_held_visual = make_item_visual(item, puffs_left)
	if _held_visual:
		_hand.add_child(_held_visual)
		if Settings.motion > 0.0: # switch animation (lot 26): the new item comes up tilted and settles, never blocking input
			var rest := _held_visual.rotation
			_held_visual.rotation = rest + Vector3(-0.55, 0.0, 0.3) * Settings.motion
			_held_visual.create_tween().tween_property(_held_visual, "rotation", rest, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	held_changed.emit(item)
	_refresh_prompt(true)


## The model of a held item (not the tray): a drink in its glass, a tool, a smoke, the dirty mugs. Null for
## anything else. Also what a co-op partner's thrown item looks like here (Net.throw_item).
static func make_item_visual(item: String, puffs := 0) -> Node3D:
	if item in HouseDrink.STYLES:
		var h := HouseDrink.new(item)
		h.scale = Vector3.ONE * 1.65
		return h
	if item in Game.DRINKS:
		var d: Dictionary = Game.DRINKS[item]
		var model: String = "bottle" if d.infinite else Catalog.CONTAINERS[d.container][0]
		var v: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
		v.scale = Vector3.ONE * (0.95 if d.infinite else 1.6)
		Visuals.tint(v, {"glass": d.color, "liquid": d.color})
		return v
	if Hotbar.has_tool(item) and item != "tray": # the broom, registered tools (Hotbar.make_visual)
		return Hotbar.make_visual(item)
	if Smoking.is_smoke(item):
		return Smoking.new(item, puffs)
	if item.begins_with("seed_") or item == "water_bucket": # the garden (GardenYard): a seed packet, the trough bucket
		var g: Node3D = load("res://assets/models/%s.glb" % ("seed_packet" if item != "water_bucket" else "bucket")).instantiate()
		g.scale = Vector3.ONE * (1.4 if item != "water_bucket" else 0.45)
		if item == "water_bucket":
			g.position = Vector3(0.05, -0.18, 0)
		return g
	if item == "dirty_mugs":
		var mugs := Node3D.new()
		for i in 2:
			var m: Node3D = load("res://assets/models/mug.glb").instantiate()
			m.position = Vector3(i * 0.12 - 0.06, -0.05, 0)
			mugs.add_child(m)
		return mugs
	return null


## Co-op: a partner looking at the owner lying dead drunk gives mouth-to-mouth (Blackout.revive). Nothing
## otherwise: the Player is not an interactable for itself.
func get_prompt(other: Player) -> String:
	return tr("PROMPT_CPR") if blackout and blackout.down and other != self and blackout.reviving == null else ""


func interact(other: Player) -> void:
	if blackout and other != self:
		blackout.revive(other)


## A fresh cigar or cigarette from the bar's box into the hand (Smoking).
func take_smoke(id: String) -> void:
	puffs_left = int(Smoking.ITEMS[id].puffs)
	set_held(id)


## A drink from the bar, taps or menu: onto the tray when carrying it, else into the hand.
func take_drink(id: String) -> void:
	if held == "tray" and tray:
		tray.add(id)
		_pop = 0.4
		held_changed.emit(held)
		_refresh_prompt(true)
	else:
		set_held(id)


## True when the owner has `id` to hand over (in the hand or on the tray).
func carries(id: String) -> bool:
	return held == id or (held == "tray" and tray != null and tray.drinks.has(id))


## True when anything servable is carried (a drink in hand or a non-empty tray).
func has_drink() -> bool:
	return held in Game.DRINKS or (held == "tray" and tray != null and tray.count() > 0)


## Hands `id` over (a customer takes it): from the hand, or one off the tray.
func give(id: String) -> bool:
	if held == id:
		set_held("")
		return true
	if held == "tray" and tray and tray.take(id):
		held_changed.emit(held)
		_refresh_prompt(true)
		return true
	return false


## Drink key: the owner drinks the glass in hand (or the top one of the tray). Strong drinks hit harder.
func drink() -> bool:
	if Smoking.is_smoke(held): # the same key takes a puff
		return _held_visual is Smoking and (_held_visual as Smoking).puff(self)
	var id := held if held in Game.DRINKS else (tray.top() if held == "tray" and tray else "")
	if id == "":
		return false
	var d: Dictionary = Game.DRINKS[id]
	drunk = minf(DRUNK_MAX, drunk + (0.55 if d.get("container", "") == "shot" else 0.3))
	Game.sfx("pour", global_position, -10.0, 0.7)
	Game.notify_minor(tr("NOTE_DRANK") % tr(d.name))
	if drunk >= Blackout.PASS_OUT:
		blackout.pass_out.call_deferred() # after the glass is gone from the hand
	if held == "tray":
		tray.take(id)
		held_changed.emit(held)
		_refresh_prompt(true)
		return true
	if _held_visual and Settings.motion > 0.0: # glass up to the mouth, tipped back, gone
		var vis := _held_visual
		_held_visual = null
		var tw := vis.create_tween().set_parallel()
		tw.tween_property(vis, "position", Vector3(-0.3, 0.3, 0.25), 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(vis, "rotation", Vector3(1.3, 0.0, 0.4), 0.35)
		tw.chain().tween_interval(0.35)
		tw.chain().tween_callback(vis.queue_free)
	held = "" # set_held("") below must not tween the glass a second time
	set_held("")
	return true


## Drop key: the held item flies from the hand along the view as a ThrownItem (bounces, glass breaks).
func throw_held() -> ThrownItem:
	var t: ThrownItem = null
	if held == "tray": # one glass at a time off the top; an empty tray is put away (a drink waiting in slot 1 comes back)
		if tray and tray.count() > 0 and is_inside_tree():
			t = tray.throw_top(-camera.global_basis.z * ThrownItem.THROW_SPEED + Vector3.UP * ThrownItem.LOFT + Vector3(velocity.x, 0, velocity.z))
			held_changed.emit("tray") # the count on the hotbar and the held name
			_refresh_prompt(true)
			return t
		if hotbar:
			hotbar.select(0)
		if held == "tray":
			set_held("")
		return null
	if _held_visual and is_inside_tree() and held != "tray":
		var vis := _held_visual
		_held_visual = null # set_held must not tween it away: it is the thrown body's mesh now
		var vel := -camera.global_basis.z * ThrownItem.THROW_SPEED + Vector3.UP * ThrownItem.LOFT + Vector3(velocity.x, 0, velocity.z)
		t = ThrownItem.launch(vis, get_parent(), vel, not Smoking.is_smoke(held), Contact.item_kind(held))
		t.make_pickable(held)
		Net.throw_item(held, t.global_position, vel) # co-op: the others see it fly (theirs cannot be picked up)
	set_held("")
	return t


func held_name() -> String:
	if held in Game.DRINKS:
		return tr(Game.DRINKS[held].name)
	if held == "dirty_mugs":
		return tr("ITEM_DIRTY")
	if Smoking.is_smoke(held):
		return Smoking.item_name(held)
	if held == "tray":
		return tr("ITEM_TRAY") % (tray.count() if tray else 0)
	if Hotbar.has_tool(held):
		return Hotbar.tool_name(held)
	return ""


## Gets on the horse: taller body (capsule + a box for its length), no doors (MOUNT_BLOCK), higher camera.
func mount_horse(h: Horse) -> void:
	if mount or h == null or h.rider:
		return
	set_held("")
	mount = h
	global_position = Vector3(h.global_position.x, global_position.y, h.global_position.z)
	rotation.y = h.rotation.y
	velocity = Vector3.ZERO
	_shape.height = RIDE_HEIGHT
	_shape.radius = 0.4
	_col.position.y = RIDE_HEIGHT / 2
	if _ride_box == null:
		_ride_box = CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.7, 0.9, Horse.LENGTH - 0.2)
		_ride_box.shape = b
		_ride_box.position = Vector3(0, 1.3, 0)
		add_child(_ride_box)
	_ride_box.disabled = false
	collision_mask = 1 | MOUNT_BLOCK
	h.set_rider(self)
	_refresh_prompt(true)


## Owner playtest: "as soon as the ground rises by 1 cm you have to jump". A blocked move on the floor is tried
## again STEP_MAX higher: when the body then clears the obstacle and finds walkable ground under it, it is lifted
## onto it (the camera keeps its height and eases up). Walls and tall props still stop it.
func _step_up(delta: float) -> float:
	if not is_on_floor() or velocity.y > 0.01:
		return 0.0
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	if motion.length() < 0.0005:
		return 0.0
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, motion, hit):
		return 0.0 # free (a tiny lip still blocks: trimesh edges stop move_and_slide, so it is stepped too)
	if hit.get_normal().angle_to(Vector3.UP) <= floor_max_angle:
		return 0.0 # a walkable slope (stair ramps): move_and_slide climbs it; stepping here hopped every frame
	var up := Vector3.UP * STEP_MAX
	if test_move(global_transform, up):
		return 0.0 # no headroom
	var raised := global_transform.translated(up)
	# probe one capsule radius ahead: the round bottom must be over the step, not on its edge
	var fwd := motion.normalized() * maxf(motion.length(), _shape.radius + 0.04)
	if test_move(raised, fwd):
		return 0.0 # still blocked up there: a wall, not a step
	var down := KinematicCollision3D.new()
	if not test_move(raised.translated(fwd), Vector3.DOWN * (STEP_MAX + 0.02), down):
		return 0.0 # nothing to stand on (a gap)
	var top := raised.origin + fwd + Vector3.UP * 0.05
	var ray := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * (STEP_MAX + 0.2), collision_mask, [get_rid()])
	var hit_floor := get_world_3d().direct_space_state.intersect_ray(ray)
	if hit_floor.is_empty() or (hit_floor.normal as Vector3).y < 0.7:
		return 0.0 # too steep to stand on
	var rise := STEP_MAX - down.get_travel().length()
	if rise <= 0.001:
		return 0.0
	global_position.y += rise + 0.005
	camera.position.y -= rise # the view eases up instead of popping
	return rise


## Gets off: the horse stays where it is (or hitched at `hitch_id`), the player steps down beside it.
## Returns false when there is no room on either side (try again elsewhere).
func dismount(hitch_id := "", force := false) -> bool:
	if mount == null:
		return false
	var h := mount
	var spot := Vector3.INF
	for side: Vector3 in [-basis.x, basis.x, basis.z, -basis.z]:
		var p := global_position + side.normalized() * (1.3 if absf(side.normalized().dot(basis.z)) < 0.5 else 1.9)
		if force or _stand_free(p):
			spot = p
			break
	if spot == Vector3.INF:
		Game.notify_minor(tr("NOTE_NO_ROOM_DISMOUNT"))
		return false
	var horse_at := global_position
	mount = null
	_ride_box.disabled = true
	_shape.radius = 0.32
	_shape.height = STAND_HEIGHT
	_col.position.y = STAND_HEIGHT / 2
	collision_mask = 1 | Horse.BODY_LAYER
	velocity = Vector3.ZERO
	global_position = spot
	h.set_rider(null)
	h.global_position = Vector3(horse_at.x, 0.0, horse_at.z) if horse_at.y < 0.5 else horse_at
	if hitch_id != "":
		h.park(hitch_id)
	else:
		Game.set_horse(h.global_position, h.rotation.y, "")
	_refresh_prompt(true)
	return true


func _stand_free(p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.34
	c.height = STAND_HEIGHT
	q.shape = c
	q.transform = Transform3D(Basis(), p + Vector3(0, STAND_HEIGHT / 2 + 0.05, 0))
	q.collision_mask = 1
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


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
