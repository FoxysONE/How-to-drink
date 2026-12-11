class_name FX
## Reusable particle effects built from the V7 GPT sprites (assets/ui/fx). One-shot bursts free
## themselves; amounts scale with the graphics profile (Low = a third, none for ambient ones).
## All textured quads are billboards drawn unshaded so they keep the flat low-poly look.

const KINDS := {
	"dust": {"tex": "dust_cloud", "amount": 8, "life": 0.9, "speed": [0.5, 1.2], "size": [0.5, 1.0], "color": Color(0.85, 0.72, 0.55, 0.8), "gravity": Vector3(0, 0.15, 0), "spread": 80.0, "grow": 2.2},
	"steam": {"tex": "smoke_puffs", "amount": 6, "life": 1.4, "speed": [0.6, 1.0], "size": [0.35, 0.6], "color": Color(1, 1, 1, 0.7), "gravity": Vector3(0, 0.5, 0), "spread": 25.0, "grow": 1.8},
	"smoke": {"tex": "smoke_curl", "amount": 6, "life": 2.2, "speed": [0.6, 1.2], "size": [0.5, 0.9], "color": Color(0.8, 0.78, 0.75, 0.75), "gravity": Vector3(-0.4, 0.4, 0), "spread": 18.0, "grow": 2.0},
	"splash": {"tex": "liquid_splash", "amount": 5, "life": 0.5, "speed": [1.0, 2.0], "size": [0.2, 0.35], "color": Color(1.0, 0.85, 0.5, 0.9), "gravity": Vector3(0, -4.0, 0), "spread": 45.0, "grow": 1.2},
	"foam": {"tex": "beer_foam", "amount": 4, "life": 0.7, "speed": [0.4, 0.8], "size": [0.2, 0.3], "color": Color(1, 1, 0.95, 0.9), "gravity": Vector3(0, 0.2, 0), "spread": 40.0, "grow": 1.5},
	"sparkle": {"tex": "sparkles", "amount": 7, "life": 0.9, "speed": [0.6, 1.3], "size": [0.1, 0.22], "color": Color(1.0, 0.9, 0.5, 1.0), "gravity": Vector3(0, -0.6, 0), "spread": 180.0, "grow": 0.4},
	"wind": {"tex": "wind_gust", "amount": 3, "life": 2.5, "speed": [1.5, 2.5], "size": [1.0, 1.6], "color": Color(1, 0.95, 0.85, 0.35), "gravity": Vector3(0.5, 0, 0), "spread": 8.0, "grow": 1.0},
}


static func _scale() -> float:
	return [0.34, 0.67, 1.0, 1.0][Settings.quality]


static func _material(tex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new() # no static cache: statics outlive the renderer and crashed the exported build at exit
	m.albedo_texture = Icons.tex("res://assets/ui/fx/%s.png" % tex)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.particles_anim_h_frames = 1
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func ramp(kind: String) -> Gradient:
	var grad := Gradient.new()
	grad.set_color(0, KINDS[kind].color)
	grad.set_color(1, Color(KINDS[kind].color, 0.0))
	return grad


static func quad(kind: String) -> QuadMesh:
	var q := QuadMesh.new()
	q.material = _material(KINDS[kind].tex)
	return q


## A configured emitter (not yet in the tree). `continuous` loops, otherwise it is a one-shot burst.
static func emitter(kind: String, continuous := false) -> CPUParticles3D:
	var d: Dictionary = KINDS[kind]
	var p := CPUParticles3D.new()
	p.amount = maxi(1, roundi(d.amount * _scale()))
	p.lifetime = d.life
	p.one_shot = not continuous
	p.explosiveness = 0.0 if continuous else 0.85
	p.direction = Vector3.UP
	p.spread = d.spread
	p.initial_velocity_min = d.speed[0]
	p.initial_velocity_max = d.speed[1]
	p.gravity = d.gravity
	p.scale_amount_min = d.size[0]
	p.scale_amount_max = d.size[1]
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, d.grow))
	p.scale_amount_curve = curve
	p.color_ramp = ramp(kind)
	p.mesh = quad(kind)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Fire-and-forget burst at a world position (no-op in headless runs and on Low for ambient kinds).
static func burst(tree: SceneTree, kind: String, pos: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or tree == null or tree.current_scene == null:
		return
	var p := emitter(kind)
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	tree.create_timer(float(KINDS[kind].life) + 0.5).timeout.connect(p.queue_free)


## Floating "+$12"-style text that rises half a metre and fades (reward feedback; no-op headless).
static func float_text(tree: SceneTree, text: String, pos: Vector3, color := Color("f2c94c")) -> void:
	if DisplayServer.get_name() == "headless" or tree == null or tree.current_scene == null:
		return
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.pixel_size = 0.0018
	Visuals.fade_at_distance(l, 8.0, 1.0)
	l.font_size = 64
	l.outline_size = 12
	l.outline_modulate = Color("2b2724")
	l.modulate = color
	l.no_depth_test = true
	tree.current_scene.add_child(l)
	l.global_position = pos
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "global_position:y", pos.y + 0.5, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.45).set_delay(0.65)
	tw.chain().tween_callback(l.queue_free)
