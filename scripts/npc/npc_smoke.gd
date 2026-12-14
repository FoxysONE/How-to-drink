class_name NpcSmoke
extends Node3D
## A cigar or a cigarette a customer bought from the owner (Customer.sell_smoke, "tobacco" upgrade), stuck in the
## corner of the mouth: it follows the head bone, its ember brightens on each draw every few seconds and a little
## cloud is blown out after it, a thin wisp rises in between. It burns shorter over SMOKE_TIME and goes with them.

const MOUTH := Vector3(0.035, -0.035, -0.13) ## from the head bone, customer space (scale 1): the right corner
const SMOKE_TIME := 40.0
const DRAW_EVERY := Vector2(3.5, 6.0)

var customer: Node3D
var id := "cigar"
var _model: Node3D
var _tip: Node3D
var _ember: StandardMaterial3D
var _wisp: SmokeWisp
var _skel: Skeleton3D
var _head := -1
var _age := 0.0
var _next_draw := 2.0
var _draw := 0.0 ## 1 at the top of a draw, fades back


static func give(c: Node3D, item: String) -> NpcSmoke:
	var s := NpcSmoke.new()
	s.customer = c
	s.id = item
	c.add_child(s)
	return s


func _ready() -> void:
	name = "NpcSmoke"
	top_level = true
	_model = (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate()
	Visuals.texture(_model)
	add_child(_model)
	_tip = Node3D.new()
	add_child(_tip)
	var glow := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.0095 if id == "cigar" else 0.0045
	sm.height = sm.radius * 2.0
	glow.mesh = sm
	_ember = StandardMaterial3D.new()
	_ember.albedo_color = Smoking.EMBER.darkened(0.3)
	_ember.emission_enabled = true
	_ember.emission = Smoking.EMBER
	_ember.emission_energy_multiplier = 1.2
	glow.material_override = _ember
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tip.add_child(glow)
	_wisp = SmokeWisp.new(0.03, 0.3)
	_tip.add_child(_wisp)
	var v = customer.get("visual")
	if v and v._model:
		var found: Array = v._model.find_children("*", "Skeleton3D", true, false)
		if not found.is_empty():
			_skel = found[0]
			_head = _skel.find_bone("head")
	_burn()
	_place()


func _process(delta: float) -> void:
	if not is_instance_valid(customer):
		return
	_age += delta
	_next_draw -= delta
	if _next_draw <= 0.0:
		_next_draw = randf_range(DRAW_EVERY.x, DRAW_EVERY.y)
		_draw = 1.0
		get_tree().create_timer(0.7).timeout.connect(_blow)
	_draw = maxf(0.0, _draw - delta * 1.2)
	_ember.emission_energy_multiplier = 1.2 + 3.0 * _draw
	_wisp.on = _draw < 0.4
	_burn()
	_place()


## The smoke of a draw blown out ahead, a little after the ember brightened.
func _blow() -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var e := FX.emitter("exhale")
	e.amount = 3
	e.direction = Vector3(0, 0.3, -1)
	var room: Node = customer.get("world") # never among the customers: that list is typed Customer
	if room == null or not room.is_inside_tree():
		e.queue_free()
		return
	room.add_child(e)
	e.global_transform = Transform3D(Basis(Vector3.UP, customer.global_rotation.y), global_transform * Vector3(-float(Smoking.ITEMS[id].len) * 0.5, 0, 0)) # from the lips
	e.emitting = true
	get_tree().create_timer(float(FX.KINDS.exhale.life) + 0.5).timeout.connect(e.queue_free)


## Shorter as it burns: the model shrinks from the lit end (its mouth end stays at the lips), the ember follows.
func _burn() -> void:
	var length: float = Smoking.ITEMS[id].len
	var cut := clampf(_age / SMOKE_TIME, 0.0, 1.0) * Smoking.BURN
	_model.scale.x = 1.0 - cut
	_model.position.x = -length * cut * 0.5
	_tip.position = Vector3(length * 0.5 - length * cut + 0.002, 0, 0)


## In the corner of the mouth, the lit end out ahead and a little down; on the head bone when there is one.
func _place() -> void:
	var cx := customer.global_transform
	var s := 1.0
	var v = customer.get("visual")
	if v and v._model:
		s = v._model.scale.y
	var yaw := Basis(Vector3.UP, customer.global_rotation.y)
	var at := cx.origin + Vector3(0, 1.5 * s, 0) + yaw * (MOUTH * s)
	if _skel and _head >= 0:
		var head := _skel.global_transform * _skel.get_bone_global_pose(_head)
		at = head.origin + yaw * (MOUTH * s)
	# +x of the model points forward (-z of the customer), turned a little to the right and tipped down
	var b := yaw * Basis(Vector3.UP, PI / 2 - 0.35) * Basis(Vector3.FORWARD, -0.18)
	global_transform = Transform3D(b.scaled(Vector3.ONE * s), at + b * Vector3(Smoking.ITEMS[id].len * 0.5 * s, 0, 0))
