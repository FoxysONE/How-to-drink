class_name PropReact
extends Node
## Lot 26 (owner: "props physical and reactive, not decorative; cartoon chain reactions"). One small component
## put on existing Dusty Spur props BY MODEL NAME (RULES) when the world is built (PropReact.apply), no per-object code:
##   push   barrels, crates, buckets: a shove slides them (scrape / rumble), friction stops them; what they bump
##          into gets the knock (another barrel slides on, a chair goes over, a bell rings: chain reactions)
##   cart   mine carts: the same, along their own axis only
##   tip    loose chairs and stools: knocked over (clatter), set back up by hand, or by themselves once the
##          owner has walked away (customers never find a chair on its back)
##   rock   the rocking chair rocks
##   wobble signposts: a knock sets them swaying
##   lamp   lamps and lanterns: switched on / off (the street lamps too, at night); a hanging lantern swings when hit
##   piano  each press plays the next note of "Oh! Susanna" (Stephen Foster, 1848, public domain); a hard hit, a crash chord
##   bell   the church bell rope and the shop door bells (they ring when the owner walks in)
## Cheap by design: no RigidBody, a prop only runs _physics_process while it moves or sways, then sleeps.
## A hit from anything (ThrownItem, another prop) goes through the meta "react" on the prop's body: hit(impulse, at).

const RULES := {
	"barrel": "push", "barrel_v2": "push", "barrel_small": "push", "whiskey_barrel": "push", "bucket": "push",
	"crate": "push", "crate_v2": "push", "mine_crate": "push", "gstore_apple_crate": "push", "workshop_crate": "push",
	"mine_cart": "cart", "mine_cart_coal": "cart", "mine_cart_gold": "cart",
	"chair": "tip", "spindle_chair": "tip", "ladder_chair": "tip", "stool": "tip", "three_leg_stool": "tip",
	"milk_stool": "tip", "step_stool": "tip",
	"rocking_chair": "rock",
	"terrain_signpost": "wobble", "mine_signpost": "wobble",
	"lantern": "lamp", "wall_lamp": "lamp", "wall_lantern": "lamp", "street_lamp": "lamp", "mine_lantern": "lamp",
	"hotel_lamp_table": "lamp", "reading_lamp": "lamp", "barber_wall_lamp": "lamp", "cellar_pendant_lamp": "lamp",
	"piano": "piano",
}
const SURFACE := {"mine_cart": "metal", "mine_cart_coal": "metal", "mine_cart_gold": "metal", "bucket": "metal", "street_lamp": "metal"}
const PUSH_SPEED := 2.6      ## m/s a hand shove gives
const FRICTION := 3.2        ## m/s2 a sliding prop loses
const MAX_TRAVEL := 4.0      ## m from where the town put it: a barrel never ends up across the street
const CAST_MASK := 1 | 2 | 4 ## world, player, npc stop a sliding prop
const RIGHT_AFTER := 15.0    ## s before a knocked-over chair may stand back up by itself (owner far away)
const SUSANNA := [0, 2, 4, 7, 7, 9, 7, 4, 0, 2, 4, 4, 2, 0, 2, 0, 2, 4, 7, 7, 9, 7, 4, 0, 2, 4, 4, 2, 2, 0]

var kind := ""
var model := ""
var host: Node3D   ## what moves / tips (the prop's StaticBody, or the model itself)
var visual: Node3D ## the model (sways)
var surface := "wood"
var box := AABB()  ## the model's bounds in host space
var on := true     ## lamp
var lights: Array[Light3D] = []
var tipped := false
var note := 0      ## piano: next note of the tune
var rings := 0     ## bell: times rung (tests)
var home := Vector3.ZERO
var velocity := Vector3.ZERO
var _swing := Vector2.ZERO
var _swing_v := Vector2.ZERO
var _rest_rot := Vector3.ZERO
var _upright: Transform3D
var _roll := 0.0
var _interact: Interactable


## Walks `root` once and attaches a PropReact to every model named in RULES (skipping the owner's own layout,
## props that already have an interaction, and characters). Returns how many props became reactive.
static func apply(root: Node) -> int:
	var glbs: Array[Node3D] = []
	var taken: Array[Node3D] = []
	var lamps: Array[Light3D] = []
	_collect(root, glbs, taken, lamps)
	var n := 0
	for g in glbs:
		var m := g.scene_file_path.get_file().get_basename()
		if RULES.has(m) and _attach(g, m, glbs, taken, lamps):
			n += 1
	if root is SaloonWorld:
		n += _building_bells(root as SaloonWorld)
	return n


static func _collect(n: Node, glbs: Array[Node3D], taken: Array[Node3D], lamps: Array[Light3D]) -> void:
	for c in n.get_children():
		if c is Player or c is CharacterBody3D or c.name in [&"Layout", &"Customers", &"Staff"]:
			continue
		if c is Light3D:
			lamps.append(c)
		elif c.has_method("interact") and c is Node3D:
			taken.append(c)
		if c is Node3D and c.scene_file_path.ends_with(".glb"):
			glbs.append(c)
			continue # never inside a model
		_collect(c, glbs, taken, lamps)


static func _attach(g: Node3D, m: String, glbs: Array[Node3D], taken: Array[Node3D], lamps: Array[Light3D]) -> bool:
	var parent := g.get_parent()
	var h: Node3D = (parent as Node3D) if parent is StaticBody3D and parent.get_child_count() <= 3 else g
	if h.has_method("interact") or h.has_meta("react"):
		return false
	var at := g.global_position
	for t in taken: # something here already has its own interaction (cellar stock, a shop crate...)
		if is_instance_valid(t) and Vector2(t.global_position.x - at.x, t.global_position.z - at.z).length() < 0.7 \
				and absf(t.global_position.y - at.y) < 1.6:
			return false
	var pr := PropReact.new()
	pr.kind = RULES[m]
	pr.model = m
	pr.host = h
	pr.visual = g
	pr.surface = SURFACE.get(m, "wood")
	pr.box = _bounds(g, h)
	if pr.box.size == Vector3.ZERO:
		return false
	if pr.kind == "lamp":
		var c := h.global_transform * pr.box.get_center()
		for l in lamps:
			if is_instance_valid(l) and l.global_position.distance_to(c) < maxf(1.0, pr.box.size.length() * 0.6):
				pr.lights.append(l)
		if pr.lights.is_empty():
			return false # a lamp with no light: nothing to switch
	if pr.kind == "push": # what stands on a crate travels with it (the bottles on the cellar crate)
		var top := (h.global_transform * pr.box.end).y
		var r := maxf(pr.box.size.x, pr.box.size.z) * 0.5
		for o in glbs:
			if o == g or not is_instance_valid(o):
				continue
			var carry: Node3D = o.get_parent() if o.get_parent() is StaticBody3D else o # a stacked crate brings its body
			if carry == h or carry.is_ancestor_of(h) or h.is_ancestor_of(carry):
				continue
			var d := o.global_position - h.global_position
			if Vector2(d.x, d.z).length() < r and absf(o.global_position.y - top) < 0.15:
				carry.reparent(h, true)
	pr.name = "PropReact"
	h.add_child(pr)
	h.set_meta("react", pr)
	return true


## The model's merged mesh bounds in `space`'s local frame.
static func _bounds(g: Node3D, space: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var inv := space.global_transform.affine_inverse()
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false) + ([g] if g is MeshInstance3D else []):
		if mi.mesh == null:
			continue
		var b: AABB = (inv * mi.global_transform) * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


func _ready() -> void:
	home = host.global_position
	_upright = host.global_transform
	_rest_rot = visual.rotation
	_interact = Interactable.make(box.size + Vector3(0.06, 0.04, 0.06), box.get_center())
	_interact.name = "PropTouch"
	_interact.collision_layer = 8 # interact-only: the player's ray, nothing else
	_interact.collision_mask = 0
	_interact.prompt_fn = prompt
	_interact.interacted.connect(interact)
	host.add_child.call_deferred(_interact)
	set_physics_process(false)


func prompt(p: Player) -> String:
	if p.mount or not host.is_visible_in_tree():
		return ""
	match kind:
		"push", "cart":
			return tr("PROMPT_PROP_PUSH")
		"tip":
			return tr("PROMPT_PROP_STAND_UP") if tipped else tr("PROMPT_PROP_KNOCK_OVER")
		"rock":
			return tr("PROMPT_PROP_ROCK")
		"wobble":
			return tr("PROMPT_PROP_KNOCK")
		"lamp":
			if on and not lights.any(func(l: Light3D) -> bool: return is_instance_valid(l) and l.visible):
				return "" # a street lamp by day: nothing to put out
			return tr("PROMPT_PROP_DOUSE") if on else tr("PROMPT_PROP_LIGHT")
		"piano":
			return tr("PROMPT_PROP_PIANO")
		"bell":
			return tr("PROMPT_PROP_BELL")
	return ""


func interact(p: Player) -> void:
	var fwd := -p.camera.global_basis.z
	fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()
	match kind:
		"push", "cart":
			hit(fwd * PUSH_SPEED, host.global_position) # a hand shove
		"tip":
			if tipped:
				stand_up()
			else:
				knock_over(fwd)
		"rock", "wobble", "bell":
			hit(fwd * 2.0, host.global_position)
		"lamp":
			toggle()
		"piano":
			play_note()


## Something knocked into the prop (a thrown glass, a sliding barrel). `impulse` is roughly the velocity it passes on.
func hit(impulse: Vector3, _at := Vector3.INF) -> void:
	match kind:
		"push", "cart":
			push(impulse)
		"tip":
			if not tipped and Vector2(impulse.x, impulse.z).length() > 0.6:
				knock_over(impulse)
		"rock", "wobble", "bell":
			swing(impulse)
			if kind == "bell":
				ring()
		"lamp":
			if model in ["lantern", "mine_lantern", "cellar_pendant_lamp"]: # hanging ones swing
				swing(impulse)
		"piano":
			if impulse.length() > 1.2: # a glass in the piano: a crash chord
				for s: int in [-12, -11, -6]:
					Game.sfx("piano_note", host.global_position, -6.0, pow(2.0, s / 12.0))
				swing(impulse * 0.2)
			else:
				play_note()


# ---------------------------------------------------------------- push / cart
func push(v: Vector3) -> void:
	var flat := Vector3(v.x, 0.0, v.z)
	if kind == "cart":
		var ax := host.global_basis.z
		ax = Vector3(ax.x, 0.0, ax.z).normalized()
		flat = ax * flat.dot(ax)
	if flat.length() < 0.15:
		return
	var was_still := velocity == Vector3.ZERO
	velocity = flat.limit_length(4.0)
	if was_still:
		var barrel := model.contains("barrel") or kind == "cart"
		Game.sfx("barrel_rumble" if barrel else "scrape", host.global_position, -8.0, randf_range(0.9, 1.1) * (0.8 if kind == "cart" else 1.0))
	set_physics_process(true)


func _slide(delta: float) -> void:
	var motion := velocity * delta
	var space := host.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(box.size.x * 0.92, maxf(0.1, box.size.y - 0.2), box.size.z * 0.92)
	q.shape = shape
	q.transform = Transform3D(host.global_basis.orthonormalized(), host.global_transform * box.get_center() + Vector3.UP * 0.06)
	q.motion = motion
	q.collision_mask = CAST_MASK
	if host is CollisionObject3D:
		q.exclude = [(host as CollisionObject3D).get_rid()]
	var res := space.cast_motion(q)
	if res.size() == 2 and res[0] < 1.0: # bumped into something
		host.global_position += motion * res[0]
		q.transform.origin += motion * res[1]
		q.motion = Vector3.ZERO
		var info := space.get_rest_info(q)
		var other: Object = instance_from_id(info.collider_id) if info.has("collider_id") else null
		var react: Object = ThrownItem._react_of(other as Node) if other is Node else null
		Game.sfx(Contact.pick(surface), host.global_position + Vector3.UP * 0.4, -8.0, randf_range(0.8, 1.0))
		if react and react != self:
			react.hit(velocity * 0.85, host.global_position) # the chain reaction
		velocity = -velocity * 0.12
	else:
		host.global_position += motion
	_settle(space)
	velocity = velocity.move_toward(Vector3.ZERO, FRICTION * delta)
	var away := host.global_position - home
	if Vector2(away.x, away.z).length() > MAX_TRAVEL and velocity.dot(away) > 0.0:
		velocity = Vector3.ZERO
	if model.contains("barrel") or model == "bucket": # it rocks on its rim as it goes
		_roll += velocity.length() * delta * 9.0
		visual.rotation.z = _rest_rot.z + sin(_roll) * 0.06 * minf(1.0, velocity.length())
	if velocity.length() < 0.04:
		velocity = Vector3.ZERO
		visual.rotation = _rest_rot


## Off the edge of a porch: the prop drops onto whatever is under it (never hovers).
func _settle(space: PhysicsDirectSpaceState3D) -> void:
	var from := host.global_position + Vector3.UP * 0.3
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 3.0, 1)
	if host is CollisionObject3D:
		q.exclude = [(host as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and (hit.position as Vector3).y < host.global_position.y - 0.01:
		var fall := host.global_position.y - (hit.position as Vector3).y
		host.global_position.y = (hit.position as Vector3).y
		if fall > 0.06:
			Game.sfx(Contact.pick(Contact.surface_of(hit.collider, hit.position)), host.global_position, -8.0, 0.8)


# ---------------------------------------------------------------- tip (chairs)
func knock_over(dir: Vector3) -> void:
	if tipped:
		return
	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length() > 0.01 else -host.global_basis.z
	if _npc_near():
		swing(d * 1.5) # someone sits or stands on it: it only rocks
		Game.sfx(Contact.pick("wood"), host.global_position, -12.0)
		return
	tipped = true
	_upright = host.global_transform
	var axis := Vector3.UP.cross(d).normalized()
	var half := absf((host.global_basis.orthonormalized().inverse() * d).x) * box.size.x * 0.5 \
		+ absf((host.global_basis.orthonormalized().inverse() * d).z) * box.size.z * 0.5
	var pivot := host.global_position + d * half
	var from := _upright
	var fall := func(a: float) -> void:
		var r := Basis(axis, a)
		host.global_transform = Transform3D(r * from.basis, pivot + r * (from.origin - pivot))
	var tw := create_tween()
	tw.tween_method(fall, 0.0, PI / 2.0, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: Game.sfx("wood_clatter", host.global_position, -6.0, randf_range(0.9, 1.1)))
	tw.tween_method(fall, PI / 2.0, PI / 2.0 - 0.12, 0.08).set_ease(Tween.EASE_OUT)
	tw.tween_method(fall, PI / 2.0 - 0.12, PI / 2.0, 0.1).set_ease(Tween.EASE_IN)
	get_tree().create_timer(RIGHT_AFTER).timeout.connect(_maybe_right)


func stand_up(animated := true) -> void:
	if not tipped:
		return
	tipped = false
	if not animated:
		host.global_transform = _upright
		return
	var from := host.global_transform
	var to := _upright
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void: host.global_transform = from.interpolate_with(to, t), 0.0, 1.0, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Game.sfx(Contact.pick("wood"), to.origin, -10.0)


## The owner walked off: the chair is quietly back on its legs (a customer never finds it on its back).
func _maybe_right() -> void:
	if not tipped or not is_inside_tree():
		return
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p == null or p.global_position.distance_to(host.global_position) > 7.0:
		stand_up(false)
	else:
		get_tree().create_timer(5.0).timeout.connect(_maybe_right)


func _npc_near() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.55
	q.shape = s
	q.transform = Transform3D(Basis(), host.global_position + Vector3.UP * 0.5)
	q.collision_mask = 4
	return not host.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


# ---------------------------------------------------------------- swing (rock, wobble, bells, hanging lanterns)
func swing(impulse: Vector3) -> void:
	var local := host.global_basis.orthonormalized().inverse() * impulse
	var k := 0.35 if kind == "rock" else (0.5 if kind in ["bell", "lamp"] else 0.12)
	_swing_v += Vector2(local.z, -local.x) * k
	if kind == "rock":
		_swing_v = Vector2(_swing_v.x, 0.0)
		Game.sfx("door_creak", host.global_position, -16.0, 1.6)
	elif kind == "wobble":
		Game.sfx(Contact.pick("wood"), host.global_position + Vector3.UP, -10.0, 0.7)
	set_physics_process(true)


func _sway(delta: float) -> bool:
	var stiff := 18.0 if kind == "wobble" else (9.0 if kind == "rock" else 12.0)
	var damp := 3.5 if kind == "rock" else 4.5
	_swing_v += (-_swing * stiff - _swing_v * damp) * delta
	_swing += _swing_v * delta
	_swing = _swing.clamp(Vector2(-0.6, -0.6), Vector2(0.6, 0.6))
	visual.rotation = _rest_rot + Vector3(_swing.x, 0.0, _swing.y)
	if _swing.length() < 0.002 and _swing_v.length() < 0.004:
		_swing = Vector2.ZERO
		_swing_v = Vector2.ZERO
		visual.rotation = _rest_rot
		return false
	return true


func _physics_process(delta: float) -> void:
	var busy := false
	if velocity != Vector3.ZERO:
		_slide(delta)
		busy = velocity != Vector3.ZERO
	if _swing != Vector2.ZERO or _swing_v != Vector2.ZERO:
		busy = _sway(delta) or busy
	if not busy:
		set_physics_process(false) # asleep until the next knock


# ---------------------------------------------------------------- lamp, piano, bell
func toggle() -> void:
	on = not on
	for l in lights:
		if is_instance_valid(l):
			l.visible = on
			l.set_meta("off", not on) # DayNight leaves a doused street lamp dark
	Game.sfx("lantern_click", host.global_transform * box.get_center(), -8.0, 1.0 if on else 0.85)


func play_note() -> void:
	var s: int = SUSANNA[note % SUSANNA.size()]
	note += 1
	Game.sfx("piano_note", host.global_position + Vector3.UP, -4.0, pow(2.0, s / 12.0))


func ring() -> void:
	rings += 1
	var church := model == "church_rope"
	var at := host.global_position + (Vector3.UP * 6.0 if church else Vector3.ZERO)
	Game.sfx("church_bell" if church else "shop_bell", at, -4.0 if church else -10.0)


# ---------------------------------------------------------------- bells added to the buildings
## The church gets a bell rope by its door; every other enterable building a small brass bell over the
## inside of its door that rings when the owner walks in (SwingDoor.opened).
static func _building_bells(w: SaloonWorld) -> int:
	var n := 0
	for b: Building in w.buildings.values():
		if not is_instance_valid(b) or b.info.is_empty():
			continue
		var fl: float = b.info.floor
		var d: Dictionary = b.info.door
		var half_door: float = (d.x1 - d.x0) / 2.0
		var pr := PropReact.new()
		pr.kind = "bell"
		pr.surface = "metal"
		var hang := Node3D.new()
		var brass := Visuals.material(Color("c9a24a"))
		if b.kind == "church": # a rope hanging from the porch roof beside the door, a knot at hand height
			pr.model = "church_rope"
			hang.position = Vector3(b.door_x + half_door + 0.35, fl + 2.3, b.door_z - 0.25)
			var rope := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.018
			cm.bottom_radius = 0.018
			cm.height = 1.5
			cm.radial_segments = 6
			rope.mesh = cm
			rope.position.y = -0.75
			rope.material_override = Visuals.material(Color("b89a6a"))
			hang.add_child(rope)
			var knot := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.045
			sm.height = 0.09
			sm.radial_segments = 6
			sm.rings = 3
			knot.mesh = sm
			knot.position.y = -1.5
			knot.material_override = rope.material_override
			hang.add_child(knot)
		else: # a little shop bell on a bracket, inside over the door
			pr.model = "door_bell"
			hang.position = Vector3(b.door_x + half_door - 0.2, fl + 2.2, b.door_z + 0.3)
			var bell := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.025
			cm.bottom_radius = 0.06
			cm.height = 0.08
			cm.radial_segments = 8
			bell.mesh = cm
			bell.position.y = -0.08
			bell.material_override = brass
			hang.add_child(bell)
			var arm := MeshInstance3D.new()
			var am := BoxMesh.new()
			am.size = Vector3(0.02, 0.06, 0.02)
			arm.mesh = am
			arm.position.y = -0.02
			arm.material_override = Visuals.material(Color("55504a"))
			hang.add_child(arm)
		b.add_child(hang)
		pr.host = hang
		pr.visual = hang
		pr.box = PropReact._bounds(hang, hang).grow(0.08 if b.kind == "church" else 0.1)
		pr.name = "PropReact"
		hang.add_child(pr)
		hang.set_meta("react", pr)
		if pr.model == "door_bell":
			for c in b.get_children():
				if c is SwingDoor:
					(c as SwingDoor).opened.connect(func(by: Node3D) -> void:
						if by is Player:
							pr.swing(by.global_basis.z * -2.0)
							pr.ring())
		n += 1
	return n
