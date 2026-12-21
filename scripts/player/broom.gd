class_name Broom
extends Node3D
## The saloon broom (owner playtest B11: "clean the stains, or hit thieves with the broom"). Held in first person
## (Hotbar slot, Player.set_held("broom")); E / left click swings it (Hotbar.use_tool -> Broom.use):
##  - at a troublemaker (a ROWDY Customer): a whack, he flinches and runs off: the forceful outcome of an incident
##    (Customer.resolve_incident("escort")); at a quiet customer: a flinch, a frown and a bit of reputation;
##  - at the Gentleman on the bank porch (BankRobbery, EXIT step): knocked flat, the same as a won duel;
##  - at any node with broom_hit(player) -> bool (hook for other NPCs);
##  - else at the floor: the stain under the crosshair fades by Stains.SCRUB (three strokes clean it).

const REACH := 2.6        ## like the hand (Player.REACH)
const FLOOR_REACH := 3.4  ## the floor ahead is a bit further away than the hand's reach
const COOLDOWN := 0.32
const GRIP := 0.8         ## grip height on the model (bristle tips at 0)

var _pivot: Node3D
var _ready_at := 0 ## msec of the next allowed swing
static var last_result := "" ## "hit", "rude", "gent", "hook", "scrub", "clean", "air" (tests, HUD)


## The hand model: the broom angled down and ahead, the straw low in the view.
static func make() -> Broom:
	return Broom.new()


func _init() -> void:
	_pivot = Node3D.new()
	add_child(_pivot)
	var m: Node3D = load("res://assets/models/broom.glb").instantiate()
	# the handle runs from the hand down and well ahead, slightly to the left; the fan faces the camera
	var up := Vector3(-0.1, 0.35, 1.0).normalized() # tips -> grip, in hand space: the straw low ahead, in view
	var side := Vector3.RIGHT - up * up.dot(Vector3.RIGHT)
	var b := Basis(side.normalized(), up, side.normalized().cross(up))
	m.transform = Transform3D(b, -up * GRIP)
	_pivot.add_child(m)


## True when a swing at `node` (or its parents) does something: the Hotbar lets the click through to the broom
## instead of the node's own prompt (a troublemaker's "Calm" becomes a whack).
static func handles(node: Node) -> bool:
	return _hittable(node) != null


static func _hittable(node: Node) -> Node:
	var n := node
	while n:
		if n is Customer:
			return n if (n as Customer).state != Customer.State.LEAVING else null
		if n is BankRobbery.Gentleman:
			return n if (n as BankRobbery.Gentleman).rob.step == BankRobbery.Step.EXIT else null
		if n.has_method("broom_hit"):
			return n
		n = n.get_parent()
	return null


## One swing of the broom held by `p`. Returns what it did (see last_result).
static func use(p: Player) -> String:
	var b := p._held_visual as Broom
	if b and Time.get_ticks_msec() < b._ready_at:
		return ""
	var cam := p.camera
	var from := cam.global_position
	var ahead := -cam.global_basis.z
	var space := p.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, from + ahead * REACH, 1 | 4 | 8, [p.get_rid()])
	var hit := space.intersect_ray(q)
	var who: Node = _hittable(hit.collider) if not hit.is_empty() else null
	if who == null and p.target:
		who = _hittable(p.target)
	var result := "air"
	if who:
		result = _whack(p, who)
	else:
		q = PhysicsRayQueryParameters3D.create(from, from + ahead * FLOOR_REACH, 1, [p.get_rid()])
		hit = space.intersect_ray(q)
		if not hit.is_empty() and (hit.position as Vector3).y < 0.4:
			var at: Vector3 = hit.position
			var i := Stains.find(Game.stains, at)
			if i >= 0:
				result = "clean" if Game.scrub_stain(i, Stains.SCRUB) else "scrub"
				FX.burst(p.get_tree(), "sweep", at + Vector3(0, 0.05, 0)) # a puff of dust (it was the beer-mug icon)
	Game.sfx("broom_swish_%d" % randi_range(1, 3), p.global_position + ahead, -6.0 if result in ["scrub", "clean"] else -9.0)
	if b:
		b._ready_at = Time.get_ticks_msec() + int(COOLDOWN * 1000)
		b.swing(who != null)
	last_result = result
	return result


static func _whack(p: Player, who: Node) -> String:
	var at: Vector3 = (who as Node3D).global_position if who is Node3D else p.global_position
	Game.sfx("broom_thwack", at + Vector3(0, 1.2, 0), -4.0)
	if who is Customer:
		var c := who as Customer
		flinch(c.visual)
		if c.state == Customer.State.ROWDY: # the forceful way out of an incident: he runs for the door
			var text := c.resolve_incident("escort")
			c.speed *= 1.8
			Game.notify(tr_key("NOTE_BROOM_CHASED") + ("  " + text if text != "" else ""))
			return "hit"
		c.patience -= 12.0
		c.react("emote_anger", 1.4)
		Game.sfx("grumble", at, -6.0)
		Game.change_reputation(-0.05)
		Game.notify_minor(tr_key("NOTE_BROOM_RUDE"))
		return "rude"
	if who is BankRobbery.Gentleman: # knocked flat on the porch: stopped, but no duel (method "broom")
		var g := who as BankRobbery.Gentleman
		flinch(g.visual)
		g.rob.duel_over(true, "broom")
		Game.notify(tr_key("NOTE_BROOM_GENT"))
		return "gent"
	if who.has_method("broom_hit"):
		who.call("broom_hit", p)
		return "hook"
	return "air"


static func tr_key(k: String) -> String:
	return TranslationServer.translate(k)


## A whacked character jerks back and recovers.
static func flinch(v: Node3D) -> void:
	if v == null:
		return
	var tw := v.create_tween()
	tw.tween_property(v, "rotation:x", -0.3, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(v, "position:z", 0.12, 0.07)
	tw.tween_property(v, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(v, "position:z", 0.0, 0.3)


## The stroke: a sweep across the floor ahead (scrub), or a chop forward (hit).
func swing(hit: bool) -> void:
	var m := Settings.motion if Settings.motion > 0.0 else 0.3
	var tw := _pivot.create_tween()
	if hit:
		tw.tween_property(_pivot, "rotation", Vector3(0.5, 0.0, 0.25) * m, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(_pivot, "rotation", Vector3(-0.6, 0.0, -0.15) * m, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tw.tween_property(_pivot, "rotation", Vector3(0.0, -0.1, -0.35) * m, 0.08).set_trans(Tween.TRANS_SINE)
		tw.tween_property(_pivot, "rotation", Vector3(-0.08, 0.1, 0.4) * m, 0.12).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_pivot, "rotation", Vector3.ZERO, 0.14).set_trans(Tween.TRANS_SINE)
