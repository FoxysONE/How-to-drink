class_name Smoking
extends Node3D
## A cigar or a cigarette in the owner's hand (owner request 2026-12-14). Taken from the cigar box / cigarette
## tin on the bar (SaloonWorld._tobacco); the drink key (H / right click) takes a puff: the hand brings it to the
## mouth, the first puff strikes a match and lights it, the ember glows, the smoke is blown out in front of the
## view, and it burns shorter. ITEMS[id].puffs puffs, then the stub is put out. A cigar makes a greenhorn cough
## now and then. While lit, a thin wisp rises from the ember. It is the Player's held visual (Player.set_held);
## the puffs left live on the Player (puffs_left) so putting it away in the hotbar keeps it half-smoked.

const ITEMS := {
	"cigar": {"name": "ITEM_CIGAR", "puffs": 10, "len": 0.14, "cough": 0.3, "scale": 1.5},
	"cigarette": {"name": "ITEM_CIGARETTE", "puffs": 6, "len": 0.085, "cough": 0.08, "scale": 1.8},
}
const MOUTH := Vector3(-0.34, 0.25, 0.36) ## hand space: just under the eyes
const BURN := 0.65 ## the share of its length a whole smoke burns away
const EMBER := Color("ff7a2a")

var id := ""
var total := 1
var left := 1
var lit := false
var busy := false
var _carry: Node3D     ## what moves to the mouth (the Player bobs this node's own position.y every frame)
var _model: Node3D
var _tip: Node3D       ## the burning end (ember sphere + light + wisp), moves back as it burns
var _ember_mat: StandardMaterial3D
var _light: OmniLight3D
var _wisp: Array[MeshInstance3D] = [] ## a thin rising thread of smoke: a few small soft sprites (world space)
var _wisp_on := false
var _wisp_age: Array[float] = []
var _wisp_from: Array[Vector3] = []
const WISP_LIFE := 1.6


static func is_smoke(item: String) -> bool:
	return ITEMS.has(item)


static func item_name(item: String) -> String:
	return TranslationServer.translate(ITEMS[item].name) if ITEMS.has(item) else ""


func _init(item: String, puffs_left := -1) -> void:
	id = item
	name = "Smoke_" + item
	total = int(ITEMS[item].puffs)
	left = total if puffs_left <= 0 else mini(puffs_left, total)
	lit = left < total


func _ready() -> void:
	var s: float = ITEMS[id].scale
	_carry = Node3D.new()
	add_child(_carry)
	var hold := Node3D.new() # the lit end ahead and a little toward the middle of the view
	hold.rotation = Vector3(0.1, 1.95, 0.0)
	hold.scale = Vector3.ONE * s
	_carry.add_child(hold)
	_model = (load("res://assets/models/%s.glb" % id) as PackedScene).instantiate()
	Visuals.texture(_model)
	hold.add_child(_model)
	_tip = Node3D.new()
	hold.add_child(_tip)
	var glow := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.0095 if id == "cigar" else 0.0045
	sm.height = sm.radius * 2.0
	glow.mesh = sm
	_ember_mat = StandardMaterial3D.new()
	_ember_mat.albedo_color = Color("3a3632")
	_ember_mat.emission_enabled = true
	_ember_mat.emission = EMBER
	_ember_mat.emission_energy_multiplier = 0.0
	glow.material_override = _ember_mat
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tip.add_child(glow)
	_light = OmniLight3D.new()
	_light.light_color = EMBER
	_light.omni_range = 0.5
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	_tip.add_child(_light)
	if DisplayServer.get_name() != "headless":
		var q := QuadMesh.new()
		q.size = Vector2(0.018, 0.018)
		var m := StandardMaterial3D.new()
		m.albedo_texture = Icons.tex("res://assets/ui/fx/smoke_puffs.png")
		m.albedo_color = Color(0.93, 0.91, 0.88, 0.4)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = m
		for i in 4:
			var w := MeshInstance3D.new()
			w.mesh = q
			w.top_level = true
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			w.visible = false
			add_child(w)
			_wisp.append(w)
			_wisp_age.append(WISP_LIFE * i / 4.0)
			_wisp_from.append(Vector3.ZERO)
		_wisp_on = lit
	_burn_to(1.0 - float(left) / float(total))
	_glow(0.6 if lit else 0.0)


## One puff (the Player's drink key). Returns false while a puff is already under way.
func puff(p: Player) -> bool:
	if busy or left <= 0:
		return false
	busy = true
	_wisp_on = false # no wisp from the ember while it is at the lips: it would rise right in front of the eyes
	var tw := create_tween()
	tw.tween_property(_carry, "position", MOUTH, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_carry, "rotation", Vector3(0.15, 0.65, 0.0), 0.28)
	tw.tween_callback(func() -> void:
		if not lit:
			lit = true
			Game.sfx("match_strike", p.global_position, -6.0)
		Game.sfx("smoke_inhale", p.global_position, -8.0, 0.1)
		_glow(1.6))
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		left -= 1
		p.puffs_left = left
		_burn_to(1.0 - float(left) / float(total))
		_glow(0.6))
	tw.tween_property(_carry, "position", Vector3.ZERO, 0.3).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_carry, "rotation", Vector3.ZERO, 0.3)
	tw.tween_callback(func() -> void:
		_exhale(p)
		_wisp_on = lit)
	tw.tween_interval(0.25)
	tw.tween_callback(func() -> void:
		busy = false
		if left <= 0:
			Game.notify_minor(TranslationServer.translate("NOTE_SMOKED"))
			Game.sfx("tap_dirt_1", p.global_position, -12.0)
			p.set_held(""))
	return true


func _exhale(p: Player) -> void:
	var cough := randf() < float(ITEMS[id].cough)
	Game.sfx("smoke_cough" if cough else "smoke_exhale", p.global_position, -6.0 if cough else -10.0, 0.1)
	if cough:
		p.set("_dip", 0.05) # the head jerks down with it
	if DisplayServer.get_name() == "headless" or not p.is_inside_tree():
		return
	var cam := p.camera
	var e := FX.emitter("exhale")
	e.direction = Vector3(0, 0.15, -1)
	if cough:
		e.amount = maxi(2, e.amount * 2)
		e.explosiveness = 1.0
	p.get_parent().add_child(e)
	e.global_transform = Transform3D(cam.global_basis, cam.global_position + cam.global_basis * Vector3(0, -0.14, -0.6))
	e.emitting = true
	get_tree().create_timer(float(FX.KINDS.exhale.life) + 0.5).timeout.connect(e.queue_free)


func _process(delta: float) -> void:
	for i in _wisp.size():
		_wisp_age[i] += delta
		if _wisp_age[i] >= WISP_LIFE: # a new puff of the thread leaves the ember
			_wisp_age[i] -= WISP_LIFE
			_wisp_from[i] = _tip.global_position
			_wisp[i].visible = _wisp_on and _tip.is_visible_in_tree()
		var k := _wisp_age[i] / WISP_LIFE
		var drift := Vector3(sin(k * 6.0 + i) * 0.012, k * 0.16, cos(k * 5.0 + i) * 0.008)
		_wisp[i].global_position = _wisp_from[i] + drift
		_wisp[i].scale = Vector3.ONE * (0.6 + k * 2.2)
		_wisp[i].transparency = clampf(0.25 + k * 0.75, 0.0, 1.0)


## Burnt share `k` (0 new .. 1 done): the model shortens from the lit end, the ember follows it back.
func _burn_to(k: float) -> void:
	var length: float = ITEMS[id].len
	var cut := clampf(k, 0.0, 1.0) * BURN
	_model.scale.x = 1.0 - cut
	_model.position.x = -length * cut * 0.5 # the mouth end stays in the fingers
	_tip.position = Vector3(length * 0.5 - length * cut + 0.002, 0, 0)


func _glow(energy: float) -> void:
	if not lit:
		energy = 0.0
	_ember_mat.emission_energy_multiplier = energy * 2.0
	_ember_mat.albedo_color = Color("3a3632") if energy <= 0.0 else EMBER.darkened(0.3)
	_light.light_energy = energy * 0.35
