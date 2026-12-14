class_name SmokeWisp
extends Node3D
## A thin thread of smoke rising from this node (a lit cigar's ember): a few small soft sprites leave it one after
## the other, drift up, grow and fade. Hand-driven sprites rather than particles: particles under the owner's scaled
## hand drew big dark blobs in front of the eyes (2026-12-14 captures). Used by Smoking (the owner's) and NpcSmoke
## (a customer's). `on` stops new puffs; the ones in the air finish. Nothing is built headless.

const LIFE := 1.6
const COUNT := 4

var on := true
var sprite := 0.018 ## sprite size, metres
var rise := 0.16    ## how high a puff climbs over its life
var _w: Array[MeshInstance3D] = []
var _age: Array[float] = []
var _from: Array[Vector3] = []


func _init(size := 0.018, height := 0.16) -> void:
	name = "SmokeWisp"
	sprite = size
	rise = height


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var q := QuadMesh.new()
	q.size = Vector2(sprite, sprite)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Icons.tex("res://assets/ui/fx/smoke_puffs.png")
	m.albedo_color = Color(0.93, 0.91, 0.88, 0.4)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	for i in COUNT:
		var w := MeshInstance3D.new()
		w.mesh = q
		w.top_level = true
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.visible = false
		add_child(w)
		_w.append(w)
		_age.append(LIFE * i / float(COUNT))
		_from.append(Vector3.ZERO)


func _process(delta: float) -> void:
	for i in _w.size():
		_age[i] += delta
		if _age[i] >= LIFE: # a new puff of the thread leaves the ember
			_age[i] -= LIFE
			_from[i] = global_position
			_w[i].visible = on and is_visible_in_tree()
		var k := _age[i] / LIFE
		var drift := Vector3(sin(k * 6.0 + i) * sprite * 0.7, k * rise, cos(k * 5.0 + i) * sprite * 0.45)
		_w[i].global_position = _from[i] + drift
		_w[i].scale = Vector3.ONE * (0.6 + k * 2.2)
		_w[i].transparency = clampf(0.25 + k * 0.75, 0.0, 1.0)
