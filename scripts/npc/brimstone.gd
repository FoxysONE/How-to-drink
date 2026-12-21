class_name Brimstone
extends Node3D
## Mr. Brimstone (owner request 2026-12-14): the devil walks into the saloon one stormy night. Coral velvet
## dinner jacket with black satin peak lapels, black shirt and bow tie, black trousers, oxblood shoes, a
## short crop, two small horns, and a red glow round him (InfernalAura). Thunder and lightning as he comes
## in, the saloon's lamps turn red, he stands at the bar with a drink that burns, and waits for the owner
## (E: his offer, GameUI.open_brimstone). StoryDirector starts him (Story.pact_due) and sends him away.

const DOOR_OUT := Vector3(0.6, 0, 1.6) ## out on the porch, in the storm
const BAR_SPOT := Vector3(-3.05, 0, -5.6) ## at the counter, his back to it, facing the room (+x)
const GLASS_AT := Vector3(-3.72, 1.1, -5.25)
const LAMP_RED := Color(1.0, 0.22, 0.12)
const LAMP_TINT := 0.4 ## how far the saloon's lamps turn red while he is there

var visual: CharacterVisual
var aura: InfernalAura
var prompt: Interactable
var world: SaloonWorld
var arrived := false
var _tag: Label3D
var _glass: Node3D
var _flame: MeshInstance3D
var _lamps := {} ## OmniLight3D -> its own colour, given back when he goes
var _t := 0.0


## His look: fixed, never rolled (Archetypes parts; Hair_Crop, Acc_Lapels and Acc_Horns are his own).
static func look() -> Dictionary:
	var parts: Array[String] = ["Head", "Jaw", "Eye_L", "Eye_R", "Lid_L", "Lid_R", "Torso_Slim", "Nose_Round",
		"Jacket_Slim", "Hair_Crop", "Acc_Lapels", "Acc_Bowtie", "Acc_Horns"]
	for l: String in ["Arm", "Hand", "Leg", "Boot", "Foot"]:
		parts.append(l + "_L")
		parts.append(l + "_R")
	var cols := {"skin": Color("5a3626"), "shirt": Color("1b1a1d"), "pants": Color("1b1a1d"), "boots": Color("5a1a16"),
		"jacket": Color("cf5a45"), "hair": Color("141214"), "beard": Color("141214"), "accent": Color("0f0e10")}
	cols.sleeve = cols.jacket
	return {"arch": "brimstone", "morph": "Slim", "scale": 1.07, "parts": parts, "colors": cols}


static func make(w: SaloonWorld) -> Brimstone:
	var b := Brimstone.new()
	b.name = "Brimstone"
	b.world = w
	return b


func _ready() -> void:
	visual = CharacterVisual.new()
	visual.apply_look(look())
	add_child(visual)
	aura = InfernalAura.wrap(visual)
	_tag = StoryDirector._label3d(tr("BRIMSTONE_NAME"), self, 2.45)
	_tag.modulate = Color("ff7a5c")
	prompt = Interactable.make(Vector3(0.9, 1.9, 0.9), Vector3(0, 0.95, 0))
	prompt.collision_layer = 0 # only once he stands at the bar
	prompt.prompt_fn = func(_p: Node) -> String: return tr("PROMPT_BRIMSTONE") if arrived else ""
	add_child(prompt)
	tree_exiting.connect(_give_lamps_back)


## The entrance: thunder, a flash, the lamps turn red, he walks in from the porch to the bar and lights his drink.
func walk_in() -> void:
	global_position = DOOR_OUT
	strike()
	Game.sfx("devil_sting", null, -2.0)
	_redden(true)
	visual.pose = CharacterVisual.Pose.WALK
	visual.walk_speed = StoryDirector.WALK_SPEED
	var tw := create_tween()
	tw.tween_interval(0.6)
	StoryDirector.walk_tween(tw, self, DOOR_OUT, BAR_SPOT)
	tw.tween_callback(at_bar)


## Straight at the bar (an offer still open from an earlier night, tests, captures).
func at_bar() -> void:
	global_position = BAR_SPOT
	rotation.y = -PI / 2.0 # his back to the counter, facing the room
	visual.pose = CharacterVisual.Pose.STAND
	_redden(true)
	if _glass == null:
		_light_drink()
	arrived = true
	prompt.collision_layer = 8


## Turns to the owner and says a line over his head.
func say(text: String) -> void:
	_tag.text = text
	visual.pose = CharacterVisual.Pose.TALK


## Gone in a clap of thunder: the glow swells, he shrinks into it, the lamps come back.
func vanish(delay := 0.0) -> void:
	arrived = false
	prompt.collision_layer = 0
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		strike()
		Game.sfx("hellfire", global_position, -2.0))
	tw.tween_property(aura, "strength", 2.0, 0.25)
	tw.tween_property(visual, "scale", Vector3(0.05, 1.3, 0.05), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _redden(false))
	tw.tween_property(aura, "strength", 0.0, 0.6)
	tw.tween_callback(queue_free)


## Thunder right over the roof, with a lightning flash through the windows (DayNight.flash).
func strike() -> void:
	Game.sfx("thunder", null, -1.0)
	if world and world.day_night:
		world.day_night.flash = 1.0
		world.day_night.create_tween().tween_property(world.day_night, "flash", 0.0, 0.5)


func _process(delta: float) -> void:
	_t += delta
	if _flame:
		var f := 1.0 + 0.18 * sin(_t * 23.0) + 0.1 * sin(_t * 37.0)
		_flame.scale = Vector3(1.0 / f, f, 1.0 / f)


## The saloon's lamps toward red (on) or back to their own colour (off), over a second.
func _redden(on: bool) -> void:
	if world == null:
		return
	if on and _lamps.is_empty():
		for l: OmniLight3D in world.lights:
			if is_instance_valid(l):
				_lamps[l] = l.light_color
	for l: OmniLight3D in _lamps:
		if is_instance_valid(l):
			var to: Color = _lamps[l].lerp(LAMP_RED, LAMP_TINT) if on else _lamps[l]
			l.create_tween().tween_property(l, "light_color", to, 1.2)


func _give_lamps_back() -> void:
	for l: OmniLight3D in _lamps:
		if is_instance_valid(l):
			l.light_color = _lamps[l]


## His drink on the counter, burning: a whisky glass with a living flame on top.
func _light_drink() -> void:
	_glass = Node3D.new()
	_glass.name = "BurningGlass"
	world.add_child(_glass)
	_glass.global_position = GLASS_AT
	_glass.add_child(load("res://assets/models/glass_rocks.glb").instantiate())
	_flame = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.11, 0.2)
	_flame.mesh = q
	var m := InfernalAura._glow_mat(_flame_tex())
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.albedo_color = Color(1.0, 0.55, 0.2)
	_flame.material_override = m
	_flame.position.y = 0.17
	_flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass.add_child(_flame)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.15)
	l.light_energy = 0.8
	l.omni_range = 1.4
	l.position.y = 0.2
	_glass.add_child(l)
	tree_exiting.connect(_glass.queue_free)
	Game.sfx("hellfire", GLASS_AT, -4.0)


## A tear-drop flame: hot white at the bottom, orange, then nothing at the tip.
static func _flame_tex() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 0.95, 0.7, 1.0), Color(1, 0.6, 0.15, 0.95), Color(1, 0.25, 0.05, 0.6), Color(1, 0.1, 0.0, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.85)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 64
	return t
