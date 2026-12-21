class_name Slap
extends Node3D
## The owner's open-hand slap (owner request 2026-12-14): with the hand empty, the slap key (F) swings a cartoon
## hand across the view; a person in reach (a customer, a resident, the staff) takes it: a jolt, an "ouch", an
## annoyed face. HITS_TO_KO slaps in a row (each within CHAIN seconds of the last) and they fall flat on their
## back with stars turning around their head (KoStars), then get up after KO_TIME and carry on with their day.
## Lives on the Player's camera (Player._slap). The person's state is metas on its body (no game-state change:
## nothing here goes through Game but the sounds).

const REACH := 1.9        ## m from the eyes
const HITS_TO_KO := 3
const CHAIN := 4.0        ## s: a slap later than this after the previous one starts the count again
const KO_TIME := 5.0      ## s flat on the floor
const SWING := 0.32       ## s for the whole hand swing
const HIT_AT := 0.11      ## s into the swing the hand lands
const COOLDOWN := 0.38
const SKIN := Color("d9a07a")
const SLEEVE := Color("e9e1d0")
const OUCH := ["SLAP_OUCH_1", "SLAP_OUCH_2", "SLAP_OUCH_3", "SLAP_OUCH_4", "SLAP_OUCH_5"]
const GETUP := ["SLAP_GETUP_1", "SLAP_GETUP_2", "SLAP_GETUP_3"]

var player: Player
var _hand: Node3D
var _t := -1.0     ## time into the current swing, < 0 when idle
var _cool := 0.0
var _landed := false
var last_hit: Node3D = null ## the person the last swing landed on (tests)


func _init(p: Player) -> void:
	player = p
	name = "Slap"


func _ready() -> void:
	_hand = _make_hand()
	_hand.visible = false
	add_child(_hand)


## The slap key: starts a swing when the hand is free. Returns true when a swing started.
func swing() -> bool:
	if _cool > 0.0 or player.mount or player.activity != null:
		return false
	if Hotbar.has_tool(player.held) and player.hotbar: # a tool out (owner 2026-12-15): put it away, then slap
		player.hotbar.select(0)
	if player.held != "": # a glass in hand: no
		return false
	_t = 0.0
	_cool = COOLDOWN
	_landed = false
	_hand.visible = true
	Game.sfx("whoosh", player.global_position, -10.0, 0.25)
	return true


func _process(delta: float) -> void:
	_cool = maxf(0.0, _cool - delta)
	if _t < 0.0:
		return
	_t += delta
	var k := clampf(_t / SWING, 0.0, 1.0)
	# from low on the right, palm open, across the middle to the left, then away
	var a := ease(k, 0.6)
	_hand.position = Vector3(lerpf(0.42, -0.38, a), -0.2 + sin(a * PI) * 0.1, -0.42 - sin(a * PI) * 0.12)
	_hand.rotation = Vector3(0.15, lerpf(0.55, -0.35, a), lerpf(-0.5, 0.4, a))
	if not _landed and _t >= HIT_AT:
		_landed = true
		last_hit = land()
	if k >= 1.0:
		_t = -1.0
		_hand.visible = false


## Where the hand lands: the person under the crosshair (or just in front) within REACH, else the air.
func land() -> Node3D:
	var who := target_in_reach()
	if who == null:
		return null
	var dir := -player.global_transform.basis.z
	hit(who, dir)
	Net.slap(who, dir) # co-op: the same slap on every machine's copy of that customer
	player.set("_kick", 0.6)
	return who


func target_in_reach() -> Node3D:
	var cam := player.camera
	var from := cam.global_position
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.28
	q.shape = s
	q.collision_mask = 4 # npc
	q.exclude = [player.get_rid()]
	var space := player.get_world_3d().direct_space_state
	var fwd := -cam.global_transform.basis.z
	for d: float in [0.5, 0.9, 1.3, REACH - 0.25]:
		q.transform = Transform3D(Basis(), from + fwd * d)
		for r: Dictionary in space.intersect_shape(q, 4):
			var n := r.collider as Node
			if slappable(n):
				return n as Node3D
	return null


## People only: the saloon's customers, the townsfolk, the staff (not animals, not story actors).
static func slappable(n: Node) -> bool:
	return (n is Customer or n is Resident or n is Staff) and is_instance_valid(n) and n.is_inside_tree() \
		and n.get("visual") is CharacterVisual and (n.get("visual") as CharacterVisual).is_visible_in_tree()


static func is_out(n: Node) -> bool:
	return n.has_meta("slap_ko")


static func hits(n: Node) -> int:
	return int(n.get_meta("slap_hits", 0))


## One slap on `n`, coming along `dir` (the slapper's forward).
static func hit(n: Node3D, dir: Vector3) -> void:
	# the hand sweeps right to left: the spurt flies off to the slapper's left, from just in front of the mouth
	FX.blood(n.get_tree(), DartThrow.mouth_point(n) - dir * 0.12, -dir.cross(Vector3.UP), 0.6)
	if is_out(n):
		Game.sfx("slap_%d" % (randi() % 3 + 1), n.global_position + Vector3.UP * 1.5, -6.0, 0.1)
		return
	var now := Time.get_ticks_msec() / 1000.0
	var count := hits(n) + 1 if now - float(n.get_meta("slap_at", -100.0)) <= CHAIN else 1
	n.set_meta("slap_hits", count)
	n.set_meta("slap_at", now)
	Game.sfx("slap_%d" % (randi() % 3 + 1), n.global_position + Vector3.UP * 1.5, 0.0, 0.1)
	var v := n.get("visual") as CharacterVisual
	if count >= HITS_TO_KO:
		knock_out(n, dir)
		return
	# the jolt: the head (whole body) snaps aside and back, a little step back
	var side := signf(dir.cross(Vector3.UP).dot(n.global_transform.basis.x)) if dir != Vector3.ZERO else 1.0
	var tw := v.create_tween()
	tw.tween_property(v, "rotation:y", side * 0.45, 0.06)
	tw.tween_property(v, "rotation:y", 0.0, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if n is CharacterBody3D and not _seated(n):
		var flat := Vector3(dir.x, 0, dir.z).normalized() * 0.18
		var body := n as CharacterBody3D
		body.move_and_collide(flat)
	if v.face:
		v.face.expression = "annoyed"
	_say(n, TranslationServer.translate(OUCH[randi() % OUCH.size()]))
	if n.has_method("react"):
		n.call("react", "emote_anger", 1.4)


## Down for KO_TIME: stops thinking and walking, falls flat on the back, stars round the head, then gets up.
static func knock_out(n: Node3D, _dir: Vector3) -> void:
	n.set_meta("slap_ko", true)
	n.set_meta("slap_hits", 0)
	var v := n.get("visual") as CharacterVisual
	n.set_physics_process(false)
	_overhead(n, false) # the order / anger icons and captions hang where the standing head was: hidden while down
	if n is CharacterBody3D:
		(n as CharacterBody3D).velocity = Vector3.ZERO
	v.pose = CharacterVisual.Pose.STAND
	if v.anim:
		v.anim.pause()
	if v.face:
		v.face.expression = "drunk"
	var rest_y := v.position.y
	var tw := v.create_tween()
	tw.tween_property(v, "rotation:x", PI / 2, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(v, "position:y", rest_y + 0.16, 0.42)
	tw.tween_callback(func() -> void: Game.sfx("body_fall", n.global_position, 0.0, 0.08))
	tw.tween_property(v, "rotation:x", PI / 2 - 0.12, 0.1) # a small bounce on the planks
	tw.tween_property(v, "rotation:x", PI / 2, 0.12)
	var stars := KoStars.new(v)
	n.add_child(stars)
	tw.tween_callback(func() -> void: Game.sfx("ko_tweet", n.global_position + Vector3.UP * 0.3, -4.0))
	tw.tween_interval(KO_TIME)
	tw.tween_callback(stars.queue_free)
	tw.tween_property(v, "rotation:x", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(v, "position:y", rest_y, 0.55)
	tw.tween_callback(func() -> void: get_up(n))


static func get_up(n: Node3D) -> void:
	if not is_instance_valid(n):
		return
	n.remove_meta("slap_ko")
	n.set_physics_process(true)
	_overhead(n, true)
	var v := n.get("visual") as CharacterVisual
	if v.anim:
		v.anim.play()
	if v.face:
		v.face.expression = "annoyed"
	_say(n, TranslationServer.translate(GETUP[randi() % GETUP.size()]))


const OVERHEAD := ["bubble", "_emote", "_bar", "_caption"] ## Customer / Resident labels and icons over the head


static func _overhead(n: Node, on: bool) -> void:
	for prop: String in OVERHEAD:
		var o: Variant = n.get(prop)
		if o is Node3D and is_instance_valid(o):
			if on:
				(o as Node3D).visible = bool((o as Node3D).get_meta("slap_was_visible", true))
			else:
				(o as Node3D).set_meta("slap_was_visible", (o as Node3D).visible)
				(o as Node3D).visible = false


static func _seated(n: Node) -> bool:
	var v := n.get("visual") as CharacterVisual
	return v.pose in [CharacterVisual.Pose.SIT, CharacterVisual.Pose.SIT_DRINK]


static func _say(n: Node, text: String) -> void:
	if n.has_method("say"):
		n.call("say", text, 2.2)


## A cartoon open hand from boxes: palm, four fingers spread a little, the thumb out, a shirt cuff.
func _make_hand() -> Node3D:
	var h := Node3D.new()
	h.name = "SlapHand"
	var skin := Visuals.material(SKIN)
	var cloth := Visuals.material(SLEEVE)
	_box(h, Vector3(0.1, 0.12, 0.03), Vector3(0, 0, 0), Vector3.ZERO, skin) # palm
	for i in 4:
		var x := -0.036 + i * 0.024
		var l := [0.085, 0.1, 0.095, 0.075][i] as float
		_box(h, Vector3(0.02, l, 0.024), Vector3(x, 0.06 + l / 2.0, 0), Vector3(0, 0, (i - 1.5) * 0.06), skin)
	_box(h, Vector3(0.022, 0.07, 0.024), Vector3(0.065, 0.0, 0.004), Vector3(0, 0, -0.75), skin) # thumb
	_box(h, Vector3(0.11, 0.09, 0.075), Vector3(0, -0.1, 0.01), Vector3.ZERO, cloth) # cuff
	_box(h, Vector3(0.09, 0.2, 0.06), Vector3(0, -0.24, 0.02), Vector3.ZERO, skin) # wrist and forearm
	for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return h


static func _box(parent: Node3D, size: Vector3, pos: Vector3, rot: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
