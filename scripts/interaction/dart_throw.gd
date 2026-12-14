class_name DartThrow
extends RefCounted
## Free darts (owner request 2026-12-14: "throw darts in the mouth of my mates or customers"). A hotbar tool
## (Hotbar "darts"): a fistful of darts in the hand, E / left click throws one along the crosshair, anywhere.
## The dart flies under gravity (Dart) with a lift that cancels the drop at the aimed point, so a sober owner
## hits what the crosshair is on; Player.drunk adds spread. It bites into the world (walls, beams, tables) and
## stays WORLD_STAY s, or into a person: a customer, a townsman, the staff (layer 3) or a co-op partner (their
## RemotePlayer hurtbox, TARGET_LAYER). Along the flight line, near the mouth -> planted between the teeth
## ("mouth"), near the head -> in the skull ("head"), else in the body ("body"); it follows the bone, the person
## yelps and pulls it out after STAY s. HITS_TO_KO mouth hits in a row (Slap's chain) and they go down (Slap.knock_out).
## Co-op: every throw is sent to the others (Net.dart); their copy can hit their own Player, a dart in the mouth
## then sticks in their view for a moment (hit_me). Nothing here changes game state: only sounds and visuals.

const SPEED := 14.0       ## m/s at launch
const MAX_AIM := 28.0     ## m: beyond, the throw aims at this distance
const COOLDOWN := 0.33    ## s between two throws
const MOUTH := Vector3(0.0, -0.03, -0.12) ## from the head bone, person space (scale 1) (CustomerGlass.MOUTH)
const HEAD_UP := Vector3(0.0, 0.08, -0.02) ## head bone -> middle of the skull
const MOUTH_R := 0.1      ## m from the flight line to the mouth
const HEAD_R := 0.17      ## m from the flight line to the middle of the head
const STAY := 6.0         ## s a dart stays planted in someone
const WORLD_STAY := 25.0  ## s a dart stays in a wall
const MAX_LOOSE := 20     ## darts left around the world at most (the oldest go first)
const HITS_TO_KO := 3
const TARGET_LAYER := 64  ## layer 7: co-op partners' dart hurtbox (RemotePlayer), only darts look at it
const MASK := 1 | 4 | TARGET_LAYER
const FLIGHTS := Color("d9b23a") ## my darts' flights (the Darts lane keeps red / green)
const MOUTH_LINES := ["DART_MOUTH_1", "DART_MOUTH_2", "DART_MOUTH_3", "DART_MOUTH_4", "DART_MOUTH_5"]
const HEAD_LINES := ["DART_HEAD_1", "DART_HEAD_2", "DART_HEAD_3"]
const BODY_LINES := ["DART_BODY_1", "DART_BODY_2", "DART_BODY_3"]

static var _ready_at := 0
static var loose: Array[Dart] = []
static var last_part := "" ## where the last landed dart went: "mouth", "head", "body", "world", "" (tests)
static var last_target: Node = null
static var _hinted := false


## The hand model: three darts fanned in the fist, points ahead.
static func make_hand() -> Node3D:
	var root := Node3D.new() # Player bobs the held visual's position.y: the pose lives on a child
	root.name = "DartHand"
	var h := Node3D.new()
	h.name = "Fist"
	root.add_child(h)
	for i in 3:
		var d := Dart.make(FLIGHTS)
		d.set_physics_process(false)
		d.position = Vector3(-0.02 + i * 0.02, 0.0 + i * 0.008, 0.02 - i * 0.015)
		d.rotation = Vector3(0.12, 0.1 - i * 0.07, 0.0)
		h.add_child(d)
	# in the hand slot's space (Player._hand, low right of the view): the points up toward the middle of the
	# screen, the barrels and flights trailing down to the corner, read side on rather than end on
	h.transform = Transform3D(Basis.looking_at(Vector3(-0.07, 0.13, -0.15)), Vector3(-0.19, 0.24, 0.1))
	if not _hinted: # the first time they come out this session
		_hinted = true
		Game.notify_minor(TranslationServer.translate("DART_HINT"))
	return root


## Hotbar use (E / left click): one dart along the crosshair. Returns it (null during the cooldown).
static func use(p: Player) -> Dart:
	var now := Time.get_ticks_msec()
	if now < _ready_at or p.mount or not p.is_inside_tree():
		return null
	_ready_at = now + int(COOLDOWN * 1000.0)
	var cam := p.camera
	var from := cam.global_transform * Vector3(0.12, -0.06, -0.35)
	var aim := aim_point(p)
	var spread := 0.004 + 0.03 * p.drunk
	aim += Vector3(randfn(0.0, spread), randfn(0.0, spread), randfn(0.0, spread)) * from.distance_to(aim)
	var vel := launch_velocity(from, aim)
	var d := throw(p.get_parent(), from, vel, [p.get_rid()], FLIGHTS, "")
	p.set("_kick", 0.8)
	var hand := p._held_visual.get_node_or_null("Fist") if p._held_visual else null
	if hand and hand.get_child_count() > 0: # the front dart leaves the fist and comes back
		var front := hand.get_child(hand.get_child_count() - 1) as Node3D
		front.visible = false
		var ref: WeakRef = weakref(front) # the darts may be put away meanwhile
		p.get_tree().create_timer(COOLDOWN * 0.9).timeout.connect(func() -> void:
			var f := ref.get_ref() as Node3D
			if f:
				f.visible = true)
	Net.dart(from, vel)
	return d


## What the crosshair is on (world, people, partners), or MAX_AIM ahead.
static func aim_point(p: Player) -> Vector3:
	var cam := p.camera
	var eye := cam.global_position
	var fwd := -cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd * MAX_AIM, MASK, [p.get_rid()])
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return eye + fwd * MAX_AIM
	var at: Vector3 = hit.position
	var who := person_of(hit.collider)
	if who: # the line goes on to the face behind the capsule: aim where it crosses the head if it does
		var m := mouth_point(who)
		if _line_dist(at, fwd, m) < HEAD_R:
			return m
	return at


## Launch velocity from `from` that reaches `to` at SPEED, the gravity drop compensated.
static func launch_velocity(from: Vector3, to: Vector3) -> Vector3:
	var t := maxf(0.02, from.distance_to(to) / SPEED)
	return (to - from) / t + Vector3.UP * 0.5 * Dart.GRAVITY * t


## Spawns a flying dart in `parent`. `by` = the thrower's name for a partner's dart ("" for mine).
static func throw(parent: Node, from: Vector3, vel: Vector3, exclude: Array[RID], flights: Color, by: String) -> Dart:
	var d := Dart.make(flights)
	d.mask = MASK | (2 if by != "" else 0) # a partner's dart can hit me
	d.exclude = exclude
	parent.add_child(d)
	d.launch(from, vel)
	d.landed.connect(func(dart: Dart, at: Vector3, col: Object) -> void: land(dart, at, col, by), CONNECT_ONE_SHOT)
	Game.sfx("whoosh", from, -14.0, 1.7)
	return d


## A partner's dart (Net): the same flight on this machine.
static func remote_throw(world: Node, from: Vector3, vel: Vector3, by: String, rp: Node) -> Dart:
	var ex: Array[RID] = []
	if rp and rp.has_method("hurtbox_rid"):
		ex.append(rp.call("hurtbox_rid"))
	return throw(world, from, vel, ex, Color("4f7a46"), by)


## A customer, townsman, staff member or partner (RemotePlayer) behind `collider`, else null.
static func person_of(collider: Object) -> Node3D:
	var n := collider as Node
	if n == null:
		return null
	if Slap.slappable(n):
		return n as Node3D
	var up := n.get_parent()
	if up is RemotePlayer:
		return up as Node3D
	return null


## Darts take the click from a person's own prompt (serve, talk): with darts out, a person is a target.
static func handles(t: Node) -> bool:
	return person_of(t) != null


static func _skel(who: Node) -> Skeleton3D:
	var v := who.get("visual") as Node3D
	if v == null:
		return null
	var all := v.find_children("*", "Skeleton3D", true, false)
	return all[0] as Skeleton3D if not all.is_empty() else null


## The head bone's world transform (or a standing guess from the body).
static func head_xform(who: Node3D) -> Transform3D:
	var sk := _skel(who)
	if sk:
		var b := sk.find_bone("head")
		if b >= 0:
			return sk.global_transform * sk.get_bone_global_pose(b)
	return Transform3D(who.global_basis, who.global_position + Vector3.UP * 1.58)


static func _scale(who: Node3D) -> float:
	var v := who.get("visual") as CharacterVisual
	return float(v.look.get("scale", 1.0)) if v and v.look else 1.0


static func mouth_point(who: Node3D) -> Vector3:
	var v := who.get("visual") as Node3D
	var basis := (v.global_basis if v else who.global_basis).orthonormalized()
	return head_xform(who).origin + basis * (MOUTH * _scale(who))


static func head_point(who: Node3D) -> Vector3:
	var v := who.get("visual") as Node3D
	var basis := (v.global_basis if v else who.global_basis).orthonormalized()
	return head_xform(who).origin + basis * (HEAD_UP * _scale(who))


## Distance from point `p` to the line through `at` along `dir`.
static func _line_dist(at: Vector3, dir: Vector3, p: Vector3) -> float:
	var d := dir.normalized()
	var w := p - at
	return (w - d * w.dot(d)).length()


## Which part a dart flying along `dir` that touched `who` at `at` hits: "mouth", "head" or "body".
static func part_hit(who: Node3D, at: Vector3, dir: Vector3) -> String:
	if _line_dist(at, dir, mouth_point(who)) < MOUTH_R:
		return "mouth"
	if _line_dist(at, dir, head_point(who)) < HEAD_R:
		return "head"
	return "body"


## Where a dart landed (Dart.landed). `by` = a partner's name for their darts.
static func land(dart: Dart, at: Vector3, collider: Object, by: String) -> void:
	if not is_instance_valid(dart):
		return
	var dir := dart.velocity if dart.velocity.length() > 0.01 else -dart.global_basis.z
	var who := person_of(collider)
	if who:
		_hit_person(dart, who, at, dir, by)
		return
	if collider is Player:
		hit_me(collider as Player, dart, at, dir, by)
		return
	last_part = "world"
	last_target = null
	if collider == null:
		dart.queue_free()
		return
	loose.append(dart)
	while loose.size() > MAX_LOOSE:
		var old: Dart = loose.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	_fade_later(dart, WORLD_STAY)


static func _fade_later(dart: Dart, seconds: float) -> void:
	var ref: WeakRef = weakref(dart) # it may be freed first (the person leaves, the world closes)
	dart.get_tree().create_timer(seconds).timeout.connect(func() -> void: _fade(ref.get_ref() as Dart))


static func _fade(dart: Dart) -> void:
	if not is_instance_valid(dart):
		return
	loose.erase(dart)
	var tw := dart.create_tween()
	tw.tween_property(dart, "scale", Vector3.ONE * 0.01, 0.3)
	tw.tween_callback(dart.queue_free)


static func _hit_person(dart: Dart, who: Node3D, at: Vector3, dir: Vector3, by: String) -> void:
	var part := part_hit(who, at, dir)
	last_part = part
	last_target = who
	var d := dir.normalized()
	var tip := at + d * 0.08
	if part == "mouth":
		tip = mouth_point(who) + d * 0.03
	elif part == "head":
		var hp := head_point(who)
		tip = hp - d * (0.11 * _scale(who)) # on the skin, not in the middle of the skull
	dart.global_position = tip
	dart._rest = dart.global_basis
	dart._wobble = 0.45
	_carry(dart, who, part != "body")
	_fade_later(dart, STAY)
	var head := head_xform(who).origin
	FX.blood(who.get_tree(), tip, -d, 1.0 if part != "body" else 0.6) # it spurts back out towards the thrower
	match part:
		"mouth":
			Game.sfx("slap_%d" % (randi() % 3 + 1), head, -2.0, 0.25)
			Game.sfx("grumble", head, -6.0, 0.15)
			pop_label(who, head + Vector3.UP * 0.35, TranslationServer.translate("DART_IN_MOUTH"), Color("e0b54a"))
		"head":
			Game.sfx("thud", head, -2.0, 1.6)
			pop_label(who, head + Vector3.UP * 0.35, TranslationServer.translate("DART_IN_HEAD"), Color("efe3c8"))
		_:
			Game.sfx("thud", at, -4.0, 1.4)
	if who is RemotePlayer: # their own machine shows them the dart; here only the dart and the label
		return
	var v := who.get("visual") as CharacterVisual
	if Slap.is_out(who):
		return
	if v and v.face:
		v.face.expression = "surprised" if part == "mouth" else "annoyed"
	if v: # a flinch
		var tw := v.create_tween()
		tw.tween_property(v, "rotation:x", -0.18 if part != "body" else -0.08, 0.05)
		tw.tween_property(v, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var lines: Array = MOUTH_LINES if part == "mouth" else (HEAD_LINES if part == "head" else BODY_LINES)
	if who.has_method("say"):
		who.call("say", TranslationServer.translate(lines[randi() % lines.size()]), 2.4)
	if who.has_method("react"):
		who.call("react", "emote_anger", 1.4)
	if part == "mouth":
		SaloonLife.crowd(who.get_tree(), at, "great")
		var now := Time.get_ticks_msec() / 1000.0
		var n := Slap.hits(who) + 1 if now - float(who.get_meta("slap_at", -100.0)) <= Slap.CHAIN else 1
		who.set_meta("slap_hits", n)
		who.set_meta("slap_at", now)
		if n >= HITS_TO_KO:
			Slap.knock_out(who, d)


## The dart follows the person: the head bone for a face hit, the body visual otherwise.
static func _carry(dart: Dart, who: Node3D, on_head: bool) -> void:
	var parent: Node3D = who.get("visual") as Node3D
	if parent == null:
		parent = who
	var sk := _skel(who) if on_head else null
	if sk and sk.find_bone("head") >= 0:
		var att := BoneAttachment3D.new()
		att.bone_name = "head"
		sk.add_child(att)
		att.transform = sk.get_bone_global_pose(sk.find_bone("head"))
		parent = att
	var g := dart.global_transform
	dart.get_parent().remove_child(dart)
	parent.add_child(dart)
	dart.global_transform = g
	if parent is BoneAttachment3D: # the attachment goes with the dart (connected after the move: it leaves the tree)
		var att: WeakRef = weakref(parent)
		dart.tree_exited.connect(func() -> void:
			var a := att.get_ref() as Node
			if a:
				a.queue_free(), CONNECT_ONE_SHOT)
	dart._rest = dart.global_basis


## A partner's dart hit me (my Player). In the face: a dart sticks in my view for a moment.
static func hit_me(p: Player, dart: Dart, at: Vector3, dir: Vector3, by: String) -> void:
	var eye := p.camera.global_position
	var face := _line_dist(at, dir, eye + Vector3.DOWN * 0.1) < HEAD_R + 0.05
	last_part = "me_face" if face else "me_body"
	last_target = p
	dart.queue_free()
	p.set("_kick", 1.0)
	Game.sfx("slap_%d" % (randi() % 3 + 1), eye, 0.0, 0.2)
	if not face:
		Game.notify_minor(TranslationServer.translate("DART_HIT_ME_BODY") % by)
		return
	Game.notify_minor(TranslationServer.translate("DART_HIT_ME_FACE") % by)
	var stuck := Dart.make(Color("4f7a46"))
	stuck.set_physics_process(false)
	p.camera.add_child(stuck)
	stuck.position = Vector3(0.03, -0.12, -0.1) # the point in my lips, the barrel and flights sticking out ahead
	stuck.rotation = Vector3(-0.5, PI + 0.15, 0.15) # the barrel rises ahead into view
	var tw := stuck.create_tween()
	tw.tween_property(stuck, "rotation:z", 0.35, 0.05)
	tw.tween_property(stuck, "rotation:z", 0.15, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.2)
	tw.tween_property(stuck, "position", stuck.position + Vector3(0.1, -0.3, 0.05), 0.3)
	tw.tween_callback(stuck.queue_free)


## A floating word over the head ("In the mouth!"), rising and fading.
static func pop_label(who: Node, at: Vector3, text: String, col: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.0016
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = col
	l.outline_size = 12
	l.outline_modulate = Color("2b1d16")
	l.no_depth_test = true
	who.get_tree().current_scene.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "global_position:y", at.y + 0.3, 1.2)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.5)
	tw.tween_callback(l.queue_free)
