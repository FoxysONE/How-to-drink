class_name Horse
extends Node3D
## The player's horse (v1): mount with E, ride at walk / trot / gallop (crouch / default / sprint), E again to
## get off (anywhere outside), or hitch it at the saloon rail or the stable. Ridden, the horse just follows the
## Player body (Player.mount_horse switches the player's shape, speeds and camera); parked, it is a solid
## static obstacle with a prompt. The state (where it is parked) lives in Game.horse and is saved.
## Model: riding_horse (tools/forge/families/nature.py), jointed Body/Head/Tail/Leg* animated here.

const WALK := 3.2
const TROT := 6.6
const GALLOP := 10.5
const LENGTH := 2.3
const BODY_LAYER := 32 ## physics layer 6: the parked horse blocks the player on foot only (residents walk round it or through it)
const SALOON_HITCH := Vector3(3.15, 0, 5.3) ## facing the right hitching rail of the porch

var world: SaloonWorld
var rider: Player
var gait_speed := 0.0 ## current flat speed, set from the rider each frame
var drive_speed := -1.0 ## >= 0: moved by a cutscene (the arrival), legs and hooves at this speed with no rider
var _body: StaticBody3D
var _prompt: Interactable
var _model: Node3D
var _legs: Array[Node3D] = []
var _leg_rest: Array[float] = []
var _head: Node3D
var _tail: Node3D
var _phase := 0.0
var _idle := 0.0
var _clop := 0.0
var _save_t := 0.0
var _startle_t := 0.0
## Owner playtest 2026-12-13: a hitched horse shows the lead rope from its bit to the rail.
const ROPE_SEGS := 10
const ROPE_SAG := 0.22
const RAIL_Y := 0.85 ## height of the hitching rails
const BIT := Vector3(0.14, 0.05, -0.15) ## bridle ring, in the Head joint's space (riding_horse, nature.py)
var _rope: Array[MeshInstance3D] = []


## Camera bob for the rider: the gait's own rhythm (Player adds it to the eye height).
func ride_bob() -> float:
	var k := clampf(gait_speed / GALLOP, 0.0, 1.0)
	return (absf(sin(_phase)) - 0.5) * (0.03 + 0.07 * k * k)


## Galloping past residents: they jump aside with a shout (one shout each per few seconds).
func _startle() -> void:
	if world == null or world.sim == null:
		return
	var now := Time.get_ticks_msec() / 1000.0
	for r: Resident in world.sim.residents:
		if not r.is_inside_tree() or not r.visible or r.bubble == null or r.global_position.distance_to(global_position) > 2.6:
			continue
		if now - float(r.get_meta("startled", -100.0)) < 6.0:
			continue
		r.set_meta("startled", now)
		r.face_toward(global_position)
		r.say(tr("BARK_HORSE_%d" % randi_range(1, 4)), 2.2)
		if r.visual: # a comic hop
			var tw := r.create_tween()
			tw.tween_property(r.visual, "position:y", 0.4, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(r.visual, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


## Where the horse stands when hitched: [position, yaw]. "saloon" rail or "stable" (beside its door, facing it).
func hitch(id: String) -> Array:
	if id == "stable" and world and world.buildings.has("stable"):
		var b: Building = world.buildings.stable
		var d := b.global_basis * Vector3(0, 0, -1) # outward
		var p := b.entrance(false) + b.global_basis.x.normalized() * 2.8
		return [Vector3(p.x, 0, p.z), atan2(d.x, d.z)]
	return [SALOON_HITCH, 0.0]


## Hitches the (parked) horse at a rail; saved.
func park(id: String) -> void:
	var t := hitch(id)
	global_position = t[0]
	rotation.y = t[1]
	Game.set_horse(global_position, rotation.y, id)


## The rail the horse is hitched to, or "".
func parked_at() -> String:
	return "" if rider else String(Game.horse.get("at", ""))


func _ready() -> void:
	name = "Horse"
	_model = load("res://assets/models/riding_horse.glb").instantiate()
	add_child(_model)
	Visuals.texture(_model)
	for n: Node in _model.find_children("*", "Node3D", true, false):
		if n.name.begins_with("Leg"):
			_legs.append(n)
			_leg_rest.append((n as Node3D).rotation.x)
		elif n.name == "Head":
			_head = n
		elif n.name == "Tail":
			_tail = n
	_body = StaticBody3D.new()
	_body.collision_layer = BODY_LAYER
	_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.8, 1.5, LENGTH)
	cs.shape = box
	cs.position = Vector3(0, 0.95, 0)
	_body.add_child(cs)
	add_child(_body)
	_prompt = Interactable.make(Vector3(1.2, 2.0, 2.6), Vector3(0, 1.0, 0))
	_prompt.collision_layer = 8
	_prompt.prompt_fn = func(p: Node) -> String:
		return tr("PROMPT_MOUNT") if rider == null and p is Player and not (p as Player).crouching and p.held == "" else ""
	_prompt.interacted.connect(func(p: Node) -> void:
		if p is Player:
			(p as Player).mount_horse(self))
	add_child(_prompt)
	_phase = randf() * TAU


## Puts the parked horse at a saved place (Game.horse) or at the saloon rail.
func place_from_save() -> void:
	var h: Dictionary = Game.horse
	if String(h.get("at", "")) != "":
		park(h.at)
	elif h.has("x"):
		global_position = Vector3(float(h.x), 0.0, float(h.z))
		rotation.y = float(h.get("yaw", 0.0))
	else:
		park("saloon")


func set_rider(p: Player) -> void:
	rider = p
	_body.process_mode = Node.PROCESS_MODE_DISABLED if p else Node.PROCESS_MODE_INHERIT
	_prompt.process_mode = _body.process_mode
	_body.collision_layer = 0 if p else BODY_LAYER
	_prompt.collision_layer = 0 if p else 8
	Game.sfx("horse_snort", global_position, -6.0)
	if p == null:
		Game.set_horse(global_position, rotation.y)


func _process(delta: float) -> void:
	if rider:
		if not is_instance_valid(rider):
			set_rider(null)
			return
		global_position = rider.global_position
		rotation.y = rider.rotation.y
		var v := rider.velocity
		gait_speed = Vector2(v.x, v.z).length()
		_save_t += delta
		if _save_t > 2.0:
			_save_t = 0.0
			Game.set_horse(global_position, rotation.y, "")
	elif drive_speed >= 0.0:
		gait_speed = drive_speed
	else:
		gait_speed = move_toward(gait_speed, 0.0, delta * 8.0)
	_animate(delta)
	sync_rope()


## Where the lead rope is tied: on the rail in front of the hitched horse.
func rail_point(id: String) -> Vector3:
	var t := hitch(id)
	return t[0] + Vector3(-sin(t[1]), 0.0, -cos(t[1])) * 1.4 + Vector3(0, RAIL_Y, 0)


## Draws the sagging rope bit -> rail while the horse is hitched; hidden when ridden or left loose.
func sync_rope() -> void:
	var at := parked_at()
	var on := at != "" and _head != null and is_inside_tree()
	if _rope.is_empty():
		if not on:
			return
		var mat := Visuals.material(Color("d8b878")) # pale hemp: reads against the coat
		for i in ROPE_SEGS:
			var m := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.024
			cm.bottom_radius = 0.024
			cm.height = 1.0
			cm.radial_segments = 5
			cm.rings = 1
			m.mesh = cm
			m.material_override = mat
			m.top_level = true
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			_rope.append(m)
	for m in _rope:
		m.visible = on
	if not on:
		return
	var a := _head.global_transform * BIT
	var b := rail_point(at)
	var prev := a
	for i in ROPE_SEGS:
		var u := float(i + 1) / ROPE_SEGS
		var p := a.lerp(b, u) + Vector3.DOWN * ROPE_SAG * 4.0 * u * (1.0 - u)
		var d := p - prev
		var seg_len := d.length()
		if seg_len > 0.0001:
			var b2 := Basis(Quaternion(Vector3.UP, d / seg_len)) * Basis.from_scale(Vector3(1.0, seg_len, 1.0))
			_rope[i].global_transform = Transform3D(b2, (prev + p) * 0.5)
		prev = p


## Gait from the speed: legs swing in diagonal pairs (walk/trot), front and back pairs at a gallop;
## the body rocks, the head nods, the tail lifts with speed. Idle: weight shifts and head dips.
func _animate(delta: float) -> void:
	var s := gait_speed
	var gallop := s > (TROT + GALLOP) / 2.0 - 1.0
	var freq := 1.2 + s * 0.38
	_phase += delta * freq * TAU * (0.5 if s > 0.3 else 0.0)
	var swing := clampf(s / 4.0, 0.0, 1.0) * (0.75 if gallop else 0.5)
	for i in _legs.size():
		var leg := _legs[i]
		var off := 0.0
		match String(leg.name):
			"LegFL": off = 0.0 if not gallop else 0.0
			"LegFR": off = PI if not gallop else 0.35
			"LegBL": off = PI if not gallop else 2.6
			"LegBR": off = 0.0 if not gallop else 2.95
		leg.rotation.x = _leg_rest[i] + sin(_phase + off) * swing
	var bob := absf(sin(_phase)) * (0.05 + (0.08 if gallop else 0.0)) * clampf(s / 3.0, 0.0, 1.0)
	_model.position.y = bob
	_model.rotation.x = (sin(_phase * (1.0 if gallop else 2.0)) * 0.05 if gallop else 0.0)
	if _head:
		_idle += delta
		var graze := 0.0 if s > 0.3 or rider else maxf(0.0, sin(_idle * 0.35)) * 0.6
		_head.rotation.x = sin(_phase * 2.0) * 0.08 * clampf(s / 3.0, 0.0, 1.0) + graze
	if _tail:
		_tail.rotation.x = lerpf(_tail.rotation.x, -clampf(s / GALLOP, 0.0, 1.0) * 0.9, 1.0 - exp(-4.0 * delta))
		_tail.rotation.z = sin(_idle * 1.7) * 0.15
	if s > 1.0 and (rider or drive_speed > 0.0):
		_clop += delta * freq * (2.0 if gallop else 2.0)
		if _clop > 1.0:
			_clop = 0.0
			var hard := (rider.on_wood() if rider else false) or global_position.z < 3.0
			Game.sfx(("hoof_%d" if hard else "hoof_sand_%d") % randi_range(1, 3), global_position, -10.0 if hard else -12.0)
			if gallop and not hard:
				FX.burst(get_tree(), "dust", global_position - global_basis.z * -0.9 + Vector3(0, 0.15, 0))
		_startle_t -= delta
		if gallop and rider and _startle_t <= 0.0:
			_startle_t = 0.25
			_startle()
