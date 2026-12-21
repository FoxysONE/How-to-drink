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
	"sweep": {"tex": "dust_cloud", "amount": 5, "life": 0.6, "speed": [0.3, 0.7], "size": [0.15, 0.3], "color": Color(0.78, 0.66, 0.5, 0.7), "gravity": Vector3(0, 0.1, 0), "spread": 60.0, "grow": 1.8},
	"sparkle": {"tex": "sparkles", "amount": 7, "life": 0.9, "speed": [0.6, 1.3], "size": [0.1, 0.22], "color": Color(1.0, 0.9, 0.5, 1.0), "gravity": Vector3(0, -0.6, 0), "spread": 180.0, "grow": 0.4},
	"exhale": {"tex": "smoke_puffs", "amount": 4, "life": 1.5, "speed": [0.5, 0.8], "size": [0.025, 0.045], "color": Color(0.9, 0.88, 0.85, 0.4), "gravity": Vector3(0, 0.12, 0), "spread": 14.0, "grow": 2.2},
	"blood": {"tex": "liquid_splash", "amount": 6, "life": 0.55, "speed": [1.2, 2.4], "size": [0.12, 0.26], "quad": 0.28, "color": Color(0.62, 0.04, 0.03, 0.95), "gravity": Vector3(0, -7.0, 0), "spread": 35.0, "grow": 1.4},
	"blood_drops": {"tex": "liquid_splash", "amount": 10, "life": 0.7, "speed": [1.6, 3.4], "size": [0.04, 0.09], "quad": 0.09, "color": Color(0.55, 0.02, 0.02, 0.95), "gravity": Vector3(0, -9.8, 0), "spread": 50.0, "grow": 0.8},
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
	if d.has("quad"): # sized by the mesh: the billboard draw showed every particle 1 m wide (scale_amount unused)
		(p.mesh as QuadMesh).size = Vector2.ONE * float(d.quad)
		p.scale_amount_min = 1.0
		p.scale_amount_max = 1.0
		p.scale_amount_curve = null
		# flat colour on the material: through the vertex colour ramp newborn drops drew black for a few frames.
		# shortcut: no fade-out (the drops fall and vanish at the end of their life); a ramp needs that fixed first
		var m := (p.mesh as QuadMesh).material as StandardMaterial3D
		m.vertex_color_use_as_albedo = false
		m.albedo_color = d.color
		p.color_ramp = null
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Dust motes drifting in the air over `extents` (box half-size): hundreds of tiny soft specks on turbulent
## paths that fade in and out. Owner playtest 2026-12-13: the old street "wind" sprites read as static textures
## sliding by; motes catch the light instead of painting a shape.
static func motes(extents: Vector3, amount := 260) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = maxi(8, roundi(amount * _scale()))
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(-extents - Vector3.ONE * 2.0, (extents + Vector3.ONE * 2.0) * 2.0)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = extents
	pm.direction = Vector3(1, 0.15, 0.2)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.35
	pm.gravity = Vector3(0.12, -0.01, 0.0) # a light breeze along the street
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 3.0
	pm.turbulence_noise_speed = Vector3(0.1, 0.05, 0.1)
	pm.turbulence_influence_min = 0.05
	pm.turbulence_influence_max = 0.15
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.92, 0.75, 0.0))
	g.set_color(1, Color(1.0, 0.92, 0.75, 0.0))
	g.add_point(0.25, Color(1.0, 0.92, 0.75, 0.55))
	g.add_point(0.75, Color(1.0, 0.92, 0.75, 0.55))
	var gt := GradientTexture1D.new()
	gt.gradient = g
	pm.color_ramp = gt
	p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.04, 0.04)
	var m := StandardMaterial3D.new()
	var dot := GradientTexture2D.new() # soft round speck, no asset needed
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 1))
	dg.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = dg
	dot.width = 32
	dot.height = 32
	m.albedo_texture = dot
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	q.material = m
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## Fire-and-forget burst at a world position (no-op in headless runs and on Low for ambient kinds).
## `dir`: where the particles fly (world space, the emitter is not rotated).
static func burst(tree: SceneTree, kind: String, pos: Vector3, dir := Vector3.UP) -> void:
	if DisplayServer.get_name() == "headless" or tree == null or tree.current_scene == null:
		return
	var p := emitter(kind)
	p.direction = dir.normalized() if dir != Vector3.ZERO else Vector3.UP
	tree.current_scene.add_child(p)
	p.global_position = pos
	p.emitting = true
	tree.create_timer(float(KINDS[kind].life) + 0.5).timeout.connect(p.queue_free)


## A spurt of blood at `pos` flying along `dir` (the blow's direction, tipped up a little): a red splash and drops
## falling under gravity. Darts, slaps, gunfights. Every machine in co-op runs it from its own copy of the hit.
static func blood(tree: SceneTree, pos: Vector3, dir: Vector3, amount := 1.0) -> void:
	var d := Vector3(dir.x, 0.0, dir.z).normalized() * 0.8 + Vector3.UP * 0.6
	burst(tree, "blood", pos, d)
	for i in maxi(1, roundi(amount)):
		burst(tree, "blood_drops", pos, d)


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
