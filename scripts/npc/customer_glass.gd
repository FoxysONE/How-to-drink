class_name CustomerGlass
extends Node3D
## A seated customer's drink (owner playtest B10: "glasses and drinking animations are not done right").
## The glass stands on the table in front of them; on a sip (CharacterVisual sit_drink) it is picked up as the
## right hand rises, carried in the fist, tipped toward the mouth at the top (more for a shot or a flask than for
## a wine glass), and set back on the table. Placed every frame from the hand bone (top-level node), so each
## container sits at its own grip height (a stem is held low, a tankard by the middle). Customer drives the sip
## rhythm through step(); its _first_sip_left / _sip_pause_left keep their meaning (sip in progress / pause).

const HouseDrink := preload("res://scripts/world/house_drink.gd")
## container -> [model height (m, before SCALE), fist height as a fraction of it, tilt at the mouth (rad)]
const GRIP := {
	"tankard": [0.15, 0.5, 1.15], "pint": [0.16, 0.45, 1.25], "shot": [0.06, 0.45, 1.7], "rocks": [0.085, 0.5, 1.2],
	"wine": [0.18, 0.2, 0.95], "snifter": [0.135, 0.22, 1.0], "coupe": [0.115, 0.22, 1.0], "flask": [0.155, 0.45, 1.75],
	"bottle": [0.37, 0.35, 1.85], "house_tall": [0.115, 0.45, 1.15], "house_mug": [0.073, 0.45, 1.2], "house_shot": [0.052, 0.45, 1.7],
}
const SCALE := 1.3            ## glasses read at saloon distance (the hands are chunky)
const REST_Y := 0.6           ## hand height (m above the seat floor, scale 1) with the hand in the lap
const PEAK_Y := 1.0           ## hand height at the mouth
const TABLE_TOP := 0.752      ## table_round top
const REST_SPOT := Vector3(-0.16, 0.0, -0.5) ## glass on the table, customer space (hand side, 17 cm inside the edge)
const MOUTH := Vector3(0.0, -0.01, -0.12)      ## from the head bone, customer space (scale 1)
const FIST := 0.075           ## wrist -> middle of the fist, along the hand bone
const PAUSE := Vector2(2.5, 5.0) ## seconds between sips
const SPILL_CHANCE := 0.05    ## per sip; troublemakers slosh more (x3)

var drink := ""
var spec: Array = []
var customer: Customer
var lift := 0.0 ## 0 on the table .. 1 at the mouth (tests, captures)
var tilt := 0.0 ## current tip toward the mouth (rad)
var sips := 0
var _skel: Skeleton3D
var _hand := -1
var _head := -1
var _model: Node3D
var _was_up := false


## The served glass for `c`: built, parented to the customer (freed with them), first sip started.
static func serve(c: Customer, id: String) -> CustomerGlass:
	var g := CustomerGlass.new()
	g.customer = c
	g.drink = id
	c.add_child(g)
	g.start_sip()
	return g


## [height, grip fraction, tilt] for a drink id.
static func spec_for(id: String) -> Array:
	if id in HouseDrink.STYLES:
		var h: float = HouseDrink.STYLES[id][0]
		return [h, 0.45, 1.7 if h < 0.06 else (1.2 if h < 0.09 else 1.15)]
	var d: Dictionary = Game.DRINKS.get(id, {})
	if d.get("infinite", false) and not (id in HouseDrink.STYLES):
		return GRIP.bottle
	return GRIP.get(String(d.get("container", "tankard")), GRIP.tankard)


func _ready() -> void:
	top_level = true
	spec = spec_for(drink)
	if drink in HouseDrink.STYLES:
		_model = HouseDrink.new(drink)
	else:
		var d: Dictionary = Game.DRINKS.get(drink, {})
		var model: String = "bottle" if d.get("infinite", false) else Catalog.CONTAINERS[d.get("container", "tankard")][0]
		_model = load("res://assets/models/%s.glb" % model).instantiate()
		Visuals.tint(_model, {"glass": d.get("color", Color.WHITE), "liquid": d.get("color", Color.WHITE)})
	_model.scale = Vector3.ONE * SCALE
	add_child(_model)
	var v := customer.visual
	if v and v._model:
		var found := v._model.find_children("*", "Skeleton3D", true, false)
		if not found.is_empty():
			_skel = found[0]
			_hand = _skel.find_bone("hand_r")
			_head = _skel.find_bone("head")
	_place()


func _process(_delta: float) -> void:
	_place()


## Where the glass is this frame: on the table, in the fist, or tipped at the mouth.
func _place() -> void:
	if customer == null or not is_instance_valid(customer) or not customer.is_inside_tree():
		return
	var cx := customer.global_transform
	var s := _scale()
	var rest := cx * REST_SPOT
	rest.y = (customer.table.global_position.y if customer.table else cx.origin.y) + TABLE_TOP
	var yaw := Basis(Vector3.UP, customer.global_rotation.y)
	if _skel == null or _hand < 0:
		global_transform = Transform3D(yaw, rest)
		return
	var hand := _skel.global_transform * _skel.get_bone_global_pose(_hand)
	lift = clampf((hand.origin.y - cx.origin.y - REST_Y * s) / ((PEAK_Y - REST_Y) * s), 0.0, 1.0)
	var right := cx.basis.x.normalized()
	tilt = float(spec[2]) * smoothstep(0.55, 1.0, lift)
	var b := Basis(right, tilt) * yaw
	var up := b.y
	var h := float(spec[0]) * SCALE
	var fist := hand.origin + hand.basis.y.normalized() * FIST * s
	var held := fist - up * h * float(spec[1])
	if _head >= 0: # the rim meets the lips at the top of the sip
		var head := _skel.global_transform * _skel.get_bone_global_pose(_head)
		var mouth := head.origin + cx.basis * (MOUTH * s)
		held += (mouth - (held + up * h)) * 0.6 * smoothstep(0.75, 1.0, lift)
	var w := smoothstep(0.0, 0.3, lift) # picked up off the table as the hand comes up past its edge
	global_transform = Transform3D(yaw.slerp(b, w), rest.lerp(held, w))
	if lift > 0.7: # a sip is counted once the glass is back down (hysteresis: blends jitter around the middle)
		_was_up = true
	elif lift < 0.2 and _was_up:
		_was_up = false
		sips += 1


func _scale() -> float:
	var v := customer.visual
	return v._model.scale.y if v and v._model else 1.0


## One sip: the sit_drink cycle from its start (hand on the way up).
func start_sip() -> void:
	var c := customer
	c.visual.pose = CharacterVisual.Pose.SIT_DRINK
	c.visual.anim.seek(0.0, true)
	c._first_sip_left = c.visual.anim.current_animation_length
	c.visual.suspend_gaze = true


## Called by Customer each frame while CONSUMING: sip, set it down, look around, sip again.
func step(delta: float) -> void:
	var c := customer
	if c._first_sip_left > 0.0:
		c._first_sip_left -= delta
		if c._first_sip_left > 0.0:
			return
		c._sip_pause_left = c.rng.randf_range(PAUSE.x, PAUSE.y)
		c.visual.pose = CharacterVisual.Pose.SIT
		if c.visual.face:
			c.visual.face.expression = "neutral"
		_maybe_spill()
	if c._sip_pause_left > 0.0:
		c._sip_pause_left -= delta
		if c._sip_pause_left < 0.95 * PAUSE.x and c.visual.suspend_gaze:
			c.visual.suspend_gaze = false
			if c.visual.face:
				c.visual.face.expression = "side"
		return
	start_sip()


## A slosh on the way down: a small stain on the floor by the chair (Stains, Game.cleanliness).
func _maybe_spill() -> void:
	var c := customer
	var chance := SPILL_CHANCE * (3.0 if c.data.get("trouble", false) or c._tipsy else 1.0)
	if c.rng.randf() >= chance:
		return
	var at := c.global_transform * Vector3(c.rng.randf_range(-0.35, 0.1), 0.0, c.rng.randf_range(-0.2, 0.15))
	var col: Color = Game.DRINKS.get(drink, {}).get("color", Stains.SPILL)
	Game.add_stain(at, col, 0.22)
