class_name InfernalAura
extends Node3D
## Mr. Brimstone's red glow (owner request 2026-12-14): a red rim that hugs his silhouette (an additive
## fresnel overlay on his meshes), a pulsing red light, a glowing ring on the floor and embers rising round
## him. Everything is hand-driven (no GPU particles: they drew black blobs in captures, see SmokeWisp).
## `strength` 0..1 fades the whole aura (arrival, vanishing).

const RED := Color(1.0, 0.16, 0.06)
const EMBERS := 16
const PULSE := 1.6 ## pulses per second... slowly, like breathing
const HEIGHT := 2.1

var strength := 1.0
var _t := 0.0
var _light: OmniLight3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _rim: ShaderMaterial
var _embers: Array[MeshInstance3D] = []
var _ember_mat: StandardMaterial3D
var _life: Array[float] = []
var _rng := RandomNumberGenerator.new()

const RIM_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec4 glow : source_color = vec4(1.0, 0.16, 0.06, 1.0);
uniform float power = 1.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = glow.rgb * rim * power * 1.3;
}
"""


## Wraps `who` (a CharacterVisual or any Node3D with meshes) in the aura.
static func wrap(who: Node3D) -> InfernalAura:
	var a := InfernalAura.new()
	a.name = "InfernalAura"
	who.add_child(a)
	a.hug(who)
	return a


func _ready() -> void:
	_rng.seed = 666
	_light = OmniLight3D.new()
	_light.light_color = RED
	_light.omni_range = 2.6
	_light.light_energy = 0.8
	_light.shadow_enabled = false
	_light.position = Vector3(0, 1.0, 0.55) # behind him: a back glow, his clothes keep their colours
	add_child(_light)
	_ring = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.9, 1.9)
	q.orientation = PlaneMesh.FACE_Y
	_ring.mesh = q
	_ring_mat = _glow_mat(_radial(true))
	_ring.material_override = _ring_mat
	_ring.position.y = 0.02
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	var dot := QuadMesh.new()
	dot.size = Vector2(0.05, 0.05)
	_ember_mat = _glow_mat(_radial(false))
	_ember_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_ember_mat.vertex_color_use_as_albedo = false
	for i in EMBERS:
		var e := MeshInstance3D.new()
		e.mesh = dot
		e.material_override = _ember_mat
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(e)
		_embers.append(e)
		_life.append(_rng.randf())
		_respawn(e)
		e.position.y = _rng.randf() * HEIGHT


## The red rim on every mesh of `who` (kept as material_overlay so his own colours stay).
func hug(who: Node3D) -> void:
	if _rim == null:
		var sh := Shader.new()
		sh.code = RIM_SHADER
		_rim = ShaderMaterial.new()
		_rim.shader = sh
	for mi: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		if not _embers.has(mi) and mi != _ring:
			mi.material_overlay = _rim


func _process(delta: float) -> void:
	_t += delta
	var pulse := 0.5 + 0.5 * sin(_t * TAU * PULSE / 4.0)
	_light.light_energy = (0.5 + 0.5 * pulse) * strength
	_ring_mat.albedo_color = Color(RED, (0.45 + 0.35 * pulse) * strength)
	_ring.scale = Vector3.ONE * (0.92 + 0.12 * pulse)
	if _rim:
		_rim.set_shader_parameter("power", (0.65 + 0.5 * pulse) * strength)
	for i in _embers.size():
		var e := _embers[i]
		_life[i] += delta * 0.55
		e.position.y += delta * (0.45 + 0.25 * sin(i * 1.7))
		e.position.x += sin(_t * 2.0 + i) * delta * 0.12
		var k := _life[i]
		e.transparency = 1.0 - clampf(sin(k * PI) * strength, 0.0, 1.0)
		if k >= 1.0 or e.position.y > HEIGHT:
			_respawn(e)
			_life[i] = 0.0


func _respawn(e: MeshInstance3D) -> void:
	var a := _rng.randf() * TAU
	var r := _rng.randf_range(0.25, 0.55)
	e.position = Vector3(cos(a) * r, _rng.randf_range(0.0, 0.5), sin(a) * r)
	var s := _rng.randf_range(0.6, 1.4)
	e.scale = Vector3.ONE * s


static func _glow_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.no_depth_test = false
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = tex
	m.albedo_color = Color(1.0, 0.35, 0.1)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A soft round spot (embers) or a ring that fades in and out (the floor glow).
static func _radial(ring: bool) -> GradientTexture2D:
	var g := Gradient.new()
	if ring:
		g.offsets = PackedFloat32Array([0.0, 0.55, 0.78, 1.0])
		g.colors = PackedColorArray([Color(1, 0.3, 0.1, 0.25), Color(1, 0.25, 0.08, 0.55), Color(1, 0.4, 0.12, 1.0), Color(1, 0.2, 0.05, 0.0)])
	else:
		g.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		g.colors = PackedColorArray([Color(1, 0.85, 0.5, 1.0), Color(1, 0.35, 0.08, 0.8), Color(1, 0.15, 0.0, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	return t
