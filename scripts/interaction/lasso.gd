class_name Lasso
extends Node3D
## The lasso (owner playtest D2: "a modelled lasso with physics, usable"). Held item "lasso" (Player.set_held makes
## this node the hand visual). Hold the left button: the loop spins in front of the hat and opens up (power);
## release: the loop flies ballistically along the view, paying rope out of the coil (MAX_LEN). If it comes down
## over a target it closes on it: the player's horse (unhitched and led behind), an animal (Animal.lasso: it stops,
## then follows), a Monday raider (Raid.rope), the fleeing bank robber (caught: the duel outcome), a rowdy
## customer (escorted out), a resident (protests); any node in the "lasso_target" group with an optional
## on_lassoed(player) method (meta "lasso_height", "lasso_lead"). Right click reels it in (E without a prompt
## in the crosshair: a quick throw / reel in, Lasso.quick_use; the drop key puts it away in its hotbar slot).
## The rope is a verlet chain hand -> honda knot, the loop a ring; both drawn as cylinder segments like the
## horse's lead rope (Horse.sync_rope). Bought once at the stable (Lasso.stable_hook), saved in Game.gear.

signal caught(target: Node3D)

enum State { IDLE, SPIN, FLY, CAUGHT, LANDED, RETRACT }
const PRICE := 15
const MAX_LEN := 14.0     ## rope in the coil
const LINE_PTS := 22      ## verlet points hand -> honda
const LOOP_PTS := 18
const LOOP_R := 0.6       ## open loop radius in flight
const SPIN_TIME := 1.1    ## seconds of spinning to reach full power
const SPEED_MIN := 6.0
const SPEED_MAX := 14.5
const LOFT := 0.28        ## radians above the view
const LEAD := 2.6         ## a led horse or animal walks up to this far behind
const LEAD_SPEED := 5.0
const GRAVITY := 9.8
const ROPE_R := 0.013
const ROPE_COLOR := Color("d8b878")

var player: Player
var state := State.IDLE
var target: Node3D = null
var lead := false
var power := 0.0
var loop_pos := Vector3.ZERO ## world centre of the loop
var loop_vel := Vector3.ZERO
var loop_r := LOOP_R
var loop_n := Vector3.UP
var pts := PackedVector3Array() ## the verlet rope, hand -> honda
var _prev := PackedVector3Array()
var _ends := [Vector3.ZERO, Vector3.ZERO] ## last pinned ends: interior points ride along with them
var _spin_t := 0.0
var _phase := 0.0
var _timer := 0.0
var _coil: Node3D
var _segs: Array[MeshInstance3D] = []
var _candidates: Array[Node3D] = []
var _girth := 0.2


func _ready() -> void:
	var n: Node = get_parent()
	while n and not n is Player:
		n = n.get_parent()
	player = n as Player
	_coil = load("res://assets/models/lasso.glb").instantiate()
	_coil.scale = Vector3.ONE * 0.32
	_coil.rotation = Vector3(0.25, PI + 0.5, 0.0) # the coil's face toward the eye
	_coil.position = Vector3(0.0, -0.1, -0.05)
	add_child(_coil)
	Visuals.texture(_coil)
	var mat := Visuals.material(ROPE_COLOR)
	for i in (LINE_PTS - 1) + LOOP_PTS:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = ROPE_R
		cm.bottom_radius = ROPE_R
		cm.height = 1.0
		cm.radial_segments = 5
		cm.rings = 1
		m.mesh = cm
		m.material_override = mat
		m.top_level = true
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visible = false
		add_child(m)
		_segs.append(m)


func _exit_tree() -> void:
	_let_go()


## Where the rope leaves the hand (world).
func hand() -> Vector3:
	return global_transform * Vector3(0.0, 0.02, -0.05)


func _input(event: InputEvent) -> void:
	if player == null or player.held != "lasso" or Game.ui_blocking or player.activity != null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			get_viewport().set_input_as_handled()
			if mb.pressed and state == State.IDLE:
				begin_spin()
			elif not mb.pressed and state == State.SPIN:
				release(power)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			get_viewport().set_input_as_handled()
			retract()


## Starts spinning the loop over the hand (left button down).
func begin_spin() -> void:
	if state != State.IDLE:
		return
	state = State.SPIN
	_spin_t = 0.0
	power = 0.0
	loop_r = 0.3
	_candidates = find_targets()
	Game.sfx("whoosh", hand(), -18.0, 0.7)


## Lets the loop go with `pw` (0..1) along the view, lofted.
func release(pw: float) -> void:
	if player == null:
		return
	var cam := player.camera
	var dir := (-cam.global_basis.z).rotated(cam.global_basis.x.normalized(), LOFT).normalized()
	var start := _spin_centre() if state == State.SPIN else hand() + Vector3.UP * 0.3
	throw_loop(start, dir * lerpf(SPEED_MIN, SPEED_MAX, clampf(pw, 0.0, 1.0)) + Vector3(player.velocity.x, 0.0, player.velocity.z))


## Sends the open loop from `from` at `vel` (world): the flight checks for targets every step.
func throw_loop(from: Vector3, vel: Vector3) -> void:
	if _candidates.is_empty():
		_candidates = find_targets()
	state = State.FLY
	loop_pos = from
	loop_vel = vel
	loop_r = LOOP_R
	_timer = 0.0
	Game.sfx("lasso", from, -4.0)


## Reels the rope in; whatever was caught is let go (a led horse stays where it is).
func retract() -> void:
	if state in [State.FLY, State.CAUGHT, State.LANDED]:
		_let_go()
		state = State.RETRACT


func _let_go() -> void:
	if target and is_instance_valid(target):
		if target is Horse and (target as Horse).rider == null:
			var h := target as Horse
			Game.set_horse(h.global_position, h.rotation.y, "")
	target = null
	lead = false


## Every node the loop can close on, near the player's world (once per throw).
func find_targets() -> Array[Node3D]:
	var out: Array[Node3D] = []
	if player == null or player.get_parent() == null:
		return out
	for n: Node in player.get_parent().find_children("*", "Node3D", true, false):
		if n is Horse or n is Animal or n is Customer or n is Resident or n is Raid.Raider or n is BankRobbery.Gentleman or n.is_in_group("lasso_target"):
			out.append(n as Node3D)
	return out


## Where the loop closes on `t` (neck, shoulders), or Vector3.INF when it cannot be roped now.
static func catch_point(t: Node3D) -> Vector3:
	if not is_instance_valid(t) or not t.is_inside_tree() or not t.is_visible_in_tree():
		return Vector3.INF
	var p := t.global_position
	if t is Horse:
		return Vector3.INF if (t as Horse).rider else p - t.global_basis.z * 0.85 + Vector3.UP * 1.5
	if t is Animal:
		var big := (t as Animal).kind in Animal.LASSO_KINDS
		return p - t.global_basis.z * (0.55 if big else 0.1) + Vector3.UP * (1.0 if big else 0.3)
	if t is Raid.Raider:
		return Vector3.INF if (t as Raid.Raider).out != "" else p + Vector3.UP * 1.45
	if t is BankRobbery.Gentleman:
		var rob := (t as BankRobbery.Gentleman).rob
		return p + Vector3.UP * 1.45 if rob and rob.step == BankRobbery.Step.RUN else Vector3.INF
	if t is Customer:
		return Vector3.INF if (t as Customer).state == Customer.State.LEAVING else p + Vector3.UP * 1.3
	if t is Resident:
		return p + Vector3.UP * 1.45
	return p + Vector3.UP * float(t.get_meta("lasso_height", 1.0))


func _girth_of(t: Node3D) -> float:
	if t is Horse:
		return 0.24
	if t is Animal:
		return 0.3 if (t as Animal).kind in Animal.LASSO_KINDS else 0.1
	return 0.2


func _physics_process(delta: float) -> void:
	if player == null:
		return
	match state:
		State.SPIN:
			_spin_t += delta
			power = clampf(_spin_t / SPIN_TIME, 0.0, 1.0)
			loop_r = lerpf(0.3, 0.55, power)
			loop_pos = _spin_centre()
			loop_n = (player.camera.global_basis * Vector3(0.12, 1.0, 0.55)).normalized()
			_phase -= delta * lerpf(7.0, 13.0, power)
			if fmod(_spin_t, 0.55) < delta:
				Game.sfx("whoosh", loop_pos, -22.0, 0.8 + power * 0.4)
		State.FLY:
			_fly(delta)
		State.CAUGHT:
			_hold(delta)
		State.LANDED:
			_timer -= delta
			if _timer <= 0.0:
				retract()
		State.RETRACT:
			var to := hand() - loop_pos
			var d := to.length()
			loop_pos += to.normalized() * minf(d, 18.0 * delta)
			loop_r = maxf(0.08, loop_r - delta * 1.5)
			loop_n = loop_n.lerp(Vector3.UP, 0.2).normalized()
			if d < 0.35:
				state = State.IDLE
	_sync_rope(delta)


func _spin_centre() -> Vector3:
	return player.camera.global_transform * Vector3(0.28, 0.32, -0.85)


func _fly(delta: float) -> void:
	_timer += delta
	loop_vel.y -= GRAVITY * delta
	var next := loop_pos + loop_vel * delta
	loop_n = loop_n.lerp(Vector3.UP, clampf(delta * 6.0, 0.0, 1.0)).normalized()
	var off := next - hand()
	if off.length() > MAX_LEN: # out of rope: the loop is snubbed and drops
		next = hand() + off.normalized() * MAX_LEN
		var out := off.normalized()
		var along := loop_vel.dot(out)
		if along > 0.0:
			loop_vel -= out * along * 1.3
	if loop_vel.y < 0.5:
		for t in _candidates:
			var c := catch_point(t)
			if c == Vector3.INF:
				continue
			var flat := Vector2(next.x - c.x, next.z - c.z).length()
			if flat <= loop_r + 0.12 and next.y <= c.y + 0.45 and next.y >= c.y - 0.75:
				loop_pos = next
				_catch(t)
				return
	var q := PhysicsRayQueryParameters3D.create(loop_pos, next, 1, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() or _timer > 4.0:
		loop_pos = (hit.position as Vector3) + Vector3.UP * 0.03 if not hit.is_empty() else next
		state = State.LANDED
		_timer = 1.6
		Game.sfx("thud", loop_pos, -16.0, 0.6)
		return
	loop_pos = next


func _catch(t: Node3D) -> void:
	state = State.CAUGHT
	target = t
	lead = false
	_timer = 0.0
	_girth = _girth_of(t)
	Game.sfx("lasso", loop_pos, -2.0)
	if t is Horse:
		var h := t as Horse
		if h.parked_at() != "": # off the rail: it follows the rope now
			Game.set_horse(h.global_position, h.rotation.y, "")
		lead = true
		Game.sfx("horse_snort", h.global_position, -6.0)
	elif t is Animal:
		(t as Animal).lasso()
		lead = true
	elif t is Raid.Raider:
		var r := t as Raid.Raider
		r.raid.rope(r)
		_timer = 2.2
	elif t is BankRobbery.Gentleman:
		_rope_gentleman(t as BankRobbery.Gentleman)
		_timer = 2.5
	elif t is Customer:
		var c := t as Customer
		if c.state == Customer.State.ROWDY:
			Game.notify_minor(c.resolve_incident("escort"))
			_timer = 1.6
		else: # a paying guest shrugs it off
			Game.sfx("grumble", c.global_position, -6.0)
			target = null
			state = State.RETRACT
			return
	elif t is Resident:
		var res := t as Resident
		res.face_toward(player.global_position)
		res.say(tr("BARK_LASSOED_%d" % randi_range(1, 3)), 2.2)
		_timer = 2.0
	else:
		if t.has_method("on_lassoed"):
			t.call("on_lassoed", player)
		lead = bool(t.get_meta("lasso_lead", false))
		if not lead:
			_timer = 3.0
	caught.emit(t)


## The robber running off with the gold: roped, he goes down in the street. Same result as a won duel.
func _rope_gentleman(g: BankRobbery.Gentleman) -> void:
	var rob := g.rob
	g.process_mode = Node.PROCESS_MODE_DISABLED # his run (a tween bound to him) stops dead
	if g.visual:
		create_tween().tween_property(g.visual, "rotation:x", -PI / 2.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if g.tag:
		g.tag.text = tr("GENT_ROPED")
	rob.duel_won = true
	rob.finish(Story.bank_outcome(Story.bank_preps(Game.story, Game.day), true))


func _hold(delta: float) -> void:
	if target == null or not is_instance_valid(target) or catch_point(target) == Vector3.INF:
		retract()
		return
	loop_pos = catch_point(target)
	loop_r = lerpf(loop_r, _girth, clampf(delta * 8.0, 0.0, 1.0))
	loop_n = Vector3.UP
	if lead:
		var to := player.global_position - target.global_position
		to.y = 0.0
		var d := to.length()
		if d > MAX_LEN + 4.0: # left far behind (a door, a teleport): the rope slips
			retract()
			return
		if d > LEAD:
			var sp := minf((d - LEAD) * 2.5, LEAD_SPEED)
			target.global_position += to / d * sp * delta
			target.rotation.y = lerp_angle(target.rotation.y, atan2(-to.x, -to.z), clampf(delta * 5.0, 0.0, 1.0))
			if target is Horse:
				(target as Horse).gait_speed = maxf((target as Horse).gait_speed, sp)
		if target is Animal: # it stays roped instead of wandering off
			(target as Animal)._walking = false
			(target as Animal)._idle = maxf((target as Animal)._idle, 1.0)
	else:
		_timer -= delta
		if _timer <= 0.0:
			retract()


# ------------------------------------------------------------------ rope
## The honda: where the line meets the loop, on the side facing the hand.
func honda() -> Vector3:
	return _ring_point(0)


func _basis_uv() -> Array:
	var u := loop_n.cross(Vector3.FORWARD if absf(loop_n.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	return [u, loop_n.cross(u).normalized()]


func _ring_point(i: int) -> Vector3:
	var uv := _basis_uv()
	var a := _phase + TAU * i / LOOP_PTS
	return loop_pos + ((uv[0] as Vector3) * cos(a) + (uv[1] as Vector3) * sin(a)) * loop_r


func _sync_rope(delta: float) -> void:
	var on := state != State.IDLE
	if not on:
		for m in _segs:
			m.visible = false
		pts.clear()
		return
	if state != State.SPIN: # the honda faces the hand
		var uv := _basis_uv()
		var to := hand() - loop_pos
		_phase = atan2(to.dot(uv[1]), to.dot(uv[0]))
	step_rope(hand(), honda(), delta)
	var k := 0
	for i in LINE_PTS - 1:
		_seg(_segs[k], pts[i], pts[i + 1])
		k += 1
	for i in LOOP_PTS:
		_seg(_segs[k], _ring_point(i), _ring_point(i + 1))
		k += 1


## Verlet chain between two pinned ends, with some slack in flight and taut when something pulls.
func step_rope(a: Vector3, b: Vector3, delta: float) -> void:
	var length := clampf(a.distance_to(b) * (1.0 if state == State.CAUGHT and lead else 1.08), 0.2, MAX_LEN + 1.0)
	var seg := length / (LINE_PTS - 1)
	if pts.size() != LINE_PTS:
		pts.resize(LINE_PTS)
		_prev.resize(LINE_PTS)
		for i in LINE_PTS:
			pts[i] = a.lerp(b, float(i) / (LINE_PTS - 1))
			_prev[i] = pts[i]
		_ends = [a, b]
	var da: Vector3 = a - _ends[0]
	var db: Vector3 = b - _ends[1]
	_ends = [a, b]
	for i in range(1, LINE_PTS - 1): # carried by the ends first (a flying loop pays out metres a second)
		var u := float(i) / (LINE_PTS - 1)
		var carry := da.lerp(db, u)
		pts[i] += carry
		_prev[i] += carry
	var g := Vector3.DOWN * GRAVITY * delta * delta
	for i in range(1, LINE_PTS - 1):
		var p := pts[i]
		pts[i] = p + (p - _prev[i]) * 0.96 + g
		_prev[i] = p
	pts[0] = a
	pts[LINE_PTS - 1] = b
	for it in 40:
		for i in LINE_PTS - 1:
			var d := pts[i + 1] - pts[i]
			var l := d.length()
			if l <= seg or l < 0.00001:
				continue
			var corr := d * ((l - seg) / l)
			if i == 0:
				pts[i + 1] -= corr
			elif i + 1 == LINE_PTS - 1:
				pts[i] += corr
			else:
				pts[i] += corr * 0.5
				pts[i + 1] -= corr * 0.5


## Longest rope segment as a multiple of the rest length (tests: the chain follows its ends).
func rope_stretch() -> float:
	if pts.size() != LINE_PTS:
		return 0.0
	var seg := clampf(pts[0].distance_to(pts[LINE_PTS - 1]) * 1.08, 0.2, MAX_LEN + 1.0) / (LINE_PTS - 1)
	var worst := 0.0
	for i in LINE_PTS - 1:
		worst = maxf(worst, pts[i].distance_to(pts[i + 1]) / seg)
	return worst


func _seg(m: MeshInstance3D, p: Vector3, q: Vector3) -> void:
	var d := q - p
	var l := d.length()
	m.visible = l > 0.0001
	if not m.visible:
		return
	var b := Basis(Quaternion(Vector3.UP, d / l)) * Basis.from_scale(Vector3(1.0, l, 1.0))
	m.global_transform = Transform3D(b, (p + q) * 0.5)


# ------------------------------------------------------------------ the stable
## The lasso on the stable post: buy it ($PRICE, once, Game.gear), then take it down (it also has a hotbar slot).
static func stable_hook(host: Node3D, at: Vector3) -> Interactable:
	sync_hotbar()
	var it := Interactable.make(Vector3(0.5, 0.7, 0.5), Vector3(0, 0.35, 0))
	it.name = "LassoHook"
	it.collision_layer = 8
	it.position = at
	it.prompt_fn = func(p: Node) -> String:
		if not p is Player:
			return ""
		var pl := p as Player
		if pl.held == "lasso" or pl.mount or (pl.held != "" and pl.hotbar == null):
			return ""
		return TranslationServer.translate("PROMPT_LASSO_TAKE") if Game.has_gear("lasso") else TranslationServer.translate("PROMPT_LASSO_BUY") % PRICE
	it.interacted.connect(func(p: Node) -> void:
		if p is Player:
			use_hook(p as Player))
	host.add_child(it)
	return it


static func use_hook(p: Player) -> bool:
	if p.held == "lasso" or p.mount or (p.held != "" and p.hotbar == null):
		return false
	if not Game.has_gear("lasso"):
		if not Game.buy_gear("lasso", PRICE):
			Game.notify_minor(TranslationServer.translate("NOTE_NO_MONEY"))
			return false
		Game.sfx("coin")
		Game.notify(TranslationServer.translate("NOTE_LASSO_BOUGHT"))
		sync_hotbar()
	if p.hotbar and Hotbar.order.has("lasso"): # its own slot: what was in the hand waits in slot 1
		p.hotbar.select(Hotbar.order.find("lasso") + 1)
	else:
		p.set_held("lasso")
	Game.notify_minor(TranslationServer.translate("LASSO_HINT"))
	return true


## The hotbar slot (scripts/player/hotbar.gd) once the lasso is owned: the hand model is a Lasso; E (no prompt in
## the crosshair) throws at medium power or reels in. Not owned (a new game): no slot.
static func sync_hotbar() -> void:
	if Game.has_gear("lasso"):
		Hotbar.register_tool("lasso", "ITEM_LASSO", func() -> Node3D: return Lasso.new(), quick_use)
	else:
		Hotbar.tools.erase("lasso")
		Hotbar.order.erase("lasso")


static func quick_use(p: Player) -> void:
	var l := p._held_visual as Lasso
	if l == null:
		return
	if l.state == State.IDLE:
		l.begin_spin()
		l.release(0.55)
	else:
		l.retract()
