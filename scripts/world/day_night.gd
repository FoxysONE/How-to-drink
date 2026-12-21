class_name DayNight
extends Node
## Day/night cycle on the town clock (Game.hour()): sun and moon, sky and fog colours, ambient light,
## stars, street lanterns, lit windows, saloon lamp level, birds / crickets / night wind, church bells,
## blowing dust and an occasional tumbleweed. Keyframes are blended; nothing here allocates per frame.

# hour, sky top, horizon, ground horizon, sun colour, sun energy, ambient colour, ambient energy, fog colour, fog density, lamps, stars
const KEYS := [
	[5.0, "16224a", "4a4f80", "2a2f50", "8090c0", 0.0, "5a6aa0", 0.30, "3a4670", 0.0035, 1.0, 1.0],
	[6.3, "5f78b0", "f2a070", "c08060", "ffae70", 0.75, "d0a898", 0.36, "f0b890", 0.0035, 0.5, 0.15],
	[8.0, "6a9cc8", "f2d8b0", "dcbf94", "ffe4c4", 1.1, "e6e0d8", 0.46, "e6d8bc", 0.0034, 0.0, 0.0],
	[12.5, "5694cc", "e6e4d2", "dcc8a0", "fff0da", 1.08, "e4e8ea", 0.50, "e4e0cc", 0.003, 0.0, 0.0],
	[16.0, "6a9ec8", "f0dcb4", "dcbf94", "ffe4c0", 1.2, "e2e0da", 0.47, "e4d8bc", 0.0034, 0.0, 0.0],
	[17.8, "5c6ca8", "f09a68", "b88060", "ffa65e", 0.9, "b8a4b4", 0.42, "d8a488", 0.0042, 0.3, 0.0],
	[18.9, "3a4684", "c86480", "7a5470", "d0766a", 0.3, "8470a0", 0.34, "a06c8c", 0.004, 0.8, 0.2],
	[19.8, "28346a", "7a5688", "4a3a62", "6a6a9a", 0.0, "50609a", 0.30, "4a4a80", 0.004, 1.0, 0.7],
	[21.0, "0c1534", "1e2c54", "141c3a", "8aa0e0", 0.0, "3c5088", 0.30, "1c2a4a", 0.004, 1.0, 1.0],
	[24.0, "0a1230", "1a2850", "121a36", "8aa0e0", 0.0, "3a4c80", 0.30, "182644", 0.004, 1.0, 1.0],
]
## Warm "premium low-poly diorama" look (default; HTD_LEGACY_LOOK=1 restores KEYS + ProceduralSkyMaterial).
## Golden hour is the reference: orange-gold sky, warm sun, warm shadows, light orange haze on the horizon.
static var WARM := OS.get_environment("HTD_LEGACY_LOOK") != "1"
# hour, sky top, sky mid, horizon, ground horizon, sun colour, sun energy, ambient colour, ambient energy,
# fog colour, fog density, lamps, stars, cloud lit, cloud shade, cloud amount
const WARM_KEYS := [
	[5.0, "0e1638", "1c2650", "34386a", "1e2240", "8090c0", 0.0, "50609a", 0.30, "262e58", 0.0022, 1.0, 1.0, "3a4070", "1a2040", 0.35],
	[6.3, "4a5a96", "c08aa0", "ffb27a", "d08e62", "ffb070", 0.8, "d8a890", 0.36, "f0b890", 0.0026, 0.5, 0.15, "ffc89a", "a87890", 0.5],
	[8.0, "7aa6c8", "e2cfb2", "f8dcb0", "e0bf92", "ffe2bc", 1.05, "e2d6c4", 0.40, "f0dcbc", 0.0018, 0.0, 0.0, "fff2de", "d8c0aa", 0.45],
	[12.5, "6e9fc4", "d6d4c4", "f2dcb6", "dcc29a", "fff0d8", 1.0, "e2dccf", 0.38, "efdcbe", 0.0016, 0.0, 0.0, "fff8ec", "e0d0bc", 0.35],
	[15.5, "8aa2b8", "eec698", "f8c88a", "e2b07a", "ffdcae", 1.12, "e8d2b8", 0.40, "f0cfa4", 0.0016, 0.0, 0.0, "fff0d0", "e8b888", 0.5],
	[17.6, "d86a2a", "ee8a36", "ffaa52", "e8a868", "ffc888", 1.3, "e6c2a8", 0.42, "f0b882", 0.0015, 0.15, 0.0, "ffd27a", "d0622a", 0.6],
	[18.6, "a8402a", "e06632", "ff8a3e", "c07048", "ff9a60", 0.75, "d09a8c", 0.38, "e09470", 0.0018, 0.6, 0.0, "ffb060", "a0443a", 0.6],
	[19.5, "363670", "84486a", "dc765a", "7a4a50", "d0766a", 0.12, "8a70a0", 0.32, "9a5e70", 0.0026, 0.9, 0.3, "f0906a", "5a3a5a", 0.5],
	[20.6, "101a3e", "1e2a56", "34386a", "1e2240", "8aa0e0", 0.0, "4a5a94", 0.30, "26305a", 0.0022, 1.0, 0.9, "3a4070", "1a2040", 0.4],
	[24.0, "0c1434", "1a2650", "303466", "1c2040", "8aa0e0", 0.0, "48588f", 0.30, "222c54", 0.0022, 1.0, 1.0, "3a4070", "1a2040", 0.35],
]
## Tornado sky (GDD 4.2), blended over the hour's key by `storm`: sickly green, low sun, thick haze, heavy clouds.
const STORM := {"top": "2e4a36", "mid": "5f7a48", "hor": "a6b06a", "ghor": "6a6e46", "sun": "d2df98", "sun_e": 0.55,
	"amb": "a4b58c", "amb_e": 0.44, "fog": "8c9c62", "fog_d": 0.0065, "lamps": 0.35, "stars": 0.0,
	"cl_lit": "9aa874", "cl_shade": "34402c", "clouds": 1.0}
const NAMES := ["top", "hor", "ghor", "sun", "sun_e", "amb", "amb_e", "fog", "fog_d", "lamps", "stars"]
const WARM_NAMES := ["top", "mid", "hor", "ghor", "sun", "sun_e", "amb", "amb_e", "fog", "fog_d", "lamps", "stars",
	"cl_lit", "cl_shade", "clouds"]
## The north-east post stands at the hotel lot edge, clear of the new hotel's front steps.
static var LAMP_POSTS: Array = Town.all([Vector3(-21, 0, 4.4), Vector3(-9, 0, 4.4), Vector3(9, 0, 4.4), Vector3(21, 0, 4.4),
	Vector3(-21, 0, 12.2), Vector3(-6, 0, 12.2), Vector3(6, 0, 12.2), Vector3(17.6, 0, 12.2)])

var world: SaloonWorld
var wind := 0.5        ## 0..1 gust strength, drives dust speed and wind volume
var storm := 0.0       ## 0..1 tornado weather (Tornado tweens it): green sky, full wind, dust at max
var flash := 0.0       ## 0..1 lightning (TornadoFX.strike): sun, ambient and haze flare white for a blink

var _moon: DirectionalLight3D
var _stars: MultiMeshInstance3D
var _star_mat: StandardMaterial3D
var _moon_disc: MeshInstance3D
var _lamps: Array[OmniLight3D] = []
var _lamp_mats: Array[StandardMaterial3D] = []
var _base_lights := {}
var _dust: CPUParticles3D
var _birds: AudioStreamPlayer
var _crickets: AudioStreamPlayer
var _night_wind: AudioStreamPlayer
var _bell: AudioStreamPlayer3D
var _last_int_hour := -1
var _tumble: Node3D
var _tumble_t := 25.0
var _tumble_roll: TumbleRoll
var _t := 0.0
var _psm: ProceduralSkyMaterial
var _sky: ShaderMaterial
var _cloud_mat: StandardMaterial3D ## shared by every 3D cloud, recoloured with the sky
var _cloud_off := Vector2.ZERO       ## painted clouds drift with the wind
const CLOUD_WRAP := 260.0            ## 3D clouds leave one side of the sky and come back on the other
var _dust_mat: StandardMaterial3D
var _post: ShaderMaterial ## poster grade over the 3D view: heat haze, posterize, vignette, grain


## Lamp posts with a small collider (called before the navmesh bake) and their lights.
static func build_lamps(w: SaloonWorld) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	for p: Vector3 in LAMP_POSTS:
		var body := StaticBody3D.new()
		body.position = p
		var m: Node3D = load("res://assets/models/street_lamp.glb").instantiate()
		m.add_to_group("street_lamp") # the tornado sways them
		m.rotation.y = 0.0 if p.z < Town.wz(8.0) else PI
		body.add_child(m)
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.3, 3.0, 0.3)
		cs.shape = box
		cs.position.y = 1.5
		body.add_child(cs)
		w.level.add_child(body)
		var o := OmniLight3D.new()
		o.position = p + Vector3(0.45 if p.z < Town.wz(8.0) else -0.45, 2.9, 0.0)
		o.light_color = Color("ffc47a")
		o.light_energy = 0.0
		o.omni_range = 9.0
		o.omni_attenuation = 1.3
		o.shadow_enabled = false
		w.level.add_child(o)
		out.append(o)
	return out


func setup(w: SaloonWorld, lamp_lights: Array[OmniLight3D]) -> void:
	world = w
	_lamps = lamp_lights
	_psm = w.env.sky.sky_material as ProceduralSkyMaterial
	_sky = w.env.sky.sky_material as ShaderMaterial
	for l in w.lights:
		_base_lights[l] = l.light_energy
	# lantern emission is shared by every instance of the model: one material to drive
	var lamp_scene: Node3D = load("res://assets/models/street_lamp.glb").instantiate()
	for mi: MeshInstance3D in lamp_scene.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m and m.emission_enabled:
				_lamp_mats.append(m)
	lamp_scene.free()
	_moon = DirectionalLight3D.new()
	_moon.light_color = Color("8aa0e0")
	_moon.light_energy = 0.0
	_moon.shadow_enabled = false
	add_child(_moon)
	_build_stars()
	_build_dust()
	_build_post()
	if WARM:
		_cloud_mat = StandardMaterial3D.new()
		_cloud_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED # flat poster tone, coloured by the hour
		for c in w.sky_clouds:
			for mi: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = _cloud_mat
	if not w.menu_mode:
		_build_audio()
	update_now()


func _build_audio() -> void:
	_birds = _ambience("birds_loop", -80.0)
	_crickets = _ambience("cricket_loop", -80.0)
	_night_wind = _ambience("night_wind_loop", -80.0)
	var church: Building = world.buildings.get("church")
	_bell = AudioStreamPlayer3D.new()
	_bell.stream = load("res://assets/audio/church_bell.wav")
	_bell.unit_size = 26.0
	_bell.volume_db = -10.0
	_bell.bus = "SFX"
	world.add_child(_bell)
	if church:
		_bell.global_position = church.global_position + Vector3(0, 8, 0)


func _ambience(sound: String, db: float) -> AudioStreamPlayer:
	var a := AudioStreamPlayer.new()
	a.stream = Game.looping_stream(sound)
	a.volume_db = db
	a.bus = "Ambience"
	add_child(a)
	a.play()
	return a


func _build_stars() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 99
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.6)
	_star_mat = StandardMaterial3D.new()
	_star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_star_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_star_mat.albedo_color = Color(1, 1, 0.92, 0.0)
	_star_mat.disable_fog = true
	_star_mat.no_depth_test = false
	q.material = _star_mat
	mm.mesh = q
	mm.instance_count = 320
	for i in mm.instance_count:
		var a := r.randf() * TAU
		var el := acos(r.randf_range(0.05, 1.0)) # upper hemisphere
		var d := Vector3(sin(el) * cos(a), cos(el), sin(el) * sin(a)) * 420.0
		var sc := r.randf_range(0.5, 1.5) if r.randf() > 0.1 else r.randf_range(1.6, 2.4)
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sc), d))
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = mm
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stars.custom_aabb = AABB(Vector3(-500, -10, -500), Vector3(1000, 600, 1000))
	add_child(_stars)
	_moon_disc = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 13.0
	sm.height = 26.0
	sm.radial_segments = 16
	sm.rings = 8
	var mm2 := StandardMaterial3D.new()
	mm2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm2.albedo_color = Color("e8ecff")
	mm2.disable_fog = true
	sm.material = mm2
	_moon_disc.mesh = sm
	_moon_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_moon_disc)


func _build_post() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -2 # under the HUD and under the drunk view (-1)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post = ShaderMaterial.new()
	_post.shader = load("res://assets/shaders/poster_post.gdshader")
	rect.material = _post
	layer.add_child(rect)
	add_child(layer)


func _build_dust() -> void:
	_dust = CPUParticles3D.new()
	_dust.amount = 90
	_dust.lifetime = 7.0
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(24, 3, 20)
	_dust.direction = Vector3(1, 0.02, 0.15)
	_dust.spread = 14.0
	_dust.gravity = Vector3.ZERO
	_dust.initial_velocity_min = 0.8
	_dust.initial_velocity_max = 2.0
	_dust.scale_amount_min = 0.5
	_dust.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.93, 0.82, 0.62, 0.55)
	var dot := GradientTexture2D.new() # a soft round speck: the bare quads showed as white squares
	dot.width = 32
	dot.height = 32
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.gradient = Gradient.new()
	dot.gradient.set_color(0, Color.WHITE)
	dot.gradient.set_color(1, Color(1, 1, 1, 0))
	m.albedo_texture = dot
	q.material = m
	_dust_mat = m
	_dust.mesh = q
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)


# ---------------------------------------------------------------- sampling
static func sample(h: float) -> Dictionary:
	return _sample(WARM_KEYS if WARM else KEYS, WARM_NAMES if WARM else NAMES, h)


static func _sample(keys: Array, names: Array, h: float) -> Dictionary:
	var a: Array = keys[0]
	var b: Array = keys[keys.size() - 1]
	for i in keys.size() - 1:
		if h >= keys[i][0] and h <= keys[i + 1][0]:
			a = keys[i]
			b = keys[i + 1]
			break
	var t := 0.0 if b[0] == a[0] else clampf((h - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var out := {}
	for i in names.size():
		var x = a[i + 1]
		var y = b[i + 1]
		out[names[i]] = Color(x).lerp(Color(y), t) if x is String else lerpf(x, y, t)
	return out


## Sun direction (unit vector towards the sun) for an hour; elevation < 0 below the horizon.
static func sun_dir(h: float) -> Vector3:
	var t := (h - 6.0) / 12.5
	var s := sin(clampf(t, -0.2, 1.2) * PI)
	# pow 1.6: the sun lingers low (the big sunset sun is up from ~16:45, not for 15 real seconds)
	var el := signf(s) * pow(absf(s), 1.6) * deg_to_rad(66.0)
	# the side lean fades as the sun drops: it rises and sets right down the axis of Main Street (x)
	return Vector3(cos(t * PI) * cos(absf(el)), sin(el), -0.35 * (0.1 + 0.9 * absf(s))).normalized()


## 0..1: how much the sun is a low, strong backlight (contre-jour grade, glowing dust, scattered haze).
static func backlight(h: float, sun_e: float) -> float:
	var y := sun_dir(h).y
	return clampf(1.0 - y / 0.3, 0.0, 1.0) * clampf(y * 12.0 + 1.0, 0.0, 1.0) * clampf(sun_e / 0.5, 0.0, 1.0)


static func moon_dir(h: float) -> Vector3:
	var hh := h if h >= 12.0 else h + 24.0
	var t := clampf((hh - 18.5) / 11.5, 0.0, 1.0)
	return Vector3(cos(t * PI + 0.4) * 0.8, sin(t * PI) * 0.8 + 0.1, 0.55).normalized()


func scale_base(f: float) -> void:
	for l in _base_lights:
		_base_lights[l] *= f


func update_now() -> void:
	_apply(Game.hour())


func _process(delta: float) -> void:
	_t += delta
	wind = lerpf(0.55 + 0.35 * sin(_t * 0.23) + 0.1 * sin(_t * 1.7), 0.85 + 0.15 * sin(_t * 2.3), storm)
	if storm > 0.5:
		_tumble_t = minf(_tumble_t, 4.0) # tumbleweeds by the dozen
	_apply(Game.hour())
	var cam := get_viewport().get_camera_3d()
	if cam:
		_stars.global_position = cam.global_position
		_moon_disc.global_position = cam.global_position + moon_dir(Game.hour()) * 380.0
		_dust.global_position = cam.global_position + Vector3(0, 1.5, 0)
	_dust.initial_velocity_max = 1.0 + 2.5 * wind + 7.0 * storm
	_dust.initial_velocity_min = 0.8 + 4.0 * storm
	_dust.scale_amount_max = 1.2 + 2.3 * storm
	_cloud_off.x += delta * 0.0012 * (0.5 + wind)
	for c in world.sky_clouds: # same wind as the dust and the painted clouds
		c.position.x += delta * (1.0 + 2.0 * wind)
		if c.position.x > CLOUD_WRAP:
			c.position.x -= 2.0 * CLOUD_WRAP
	_tumbleweed(delta)
	_update_post(cam)


func _update_post(cam: Camera3D) -> void:
	_post.set_shader_parameter("time_s", _t)
	var ultra := Settings.quality >= 3 # Ultra: a clean, crisp picture; the film grain and the poster steps stay a hint
	_post.set_shader_parameter("grain", 0.01 if ultra else 0.03)
	_post.set_shader_parameter("poster_mix", 0.12 if ultra else 0.3)
	_post.set_shader_parameter("sharpen", 0.35 if ultra else 0.0)
	var haze := 0.0
	if cam and Settings.quality >= 2 and not _player_inside():
		var fwd := -cam.global_transform.basis.z
		fwd.y = 0.0
		var far := cam.global_position + fwd.normalized() * 1000.0
		if fwd.length() > 0.01 and not cam.is_position_behind(far):
			_post.set_shader_parameter("horizon_y", cam.unproject_position(far).y / get_viewport().get_visible_rect().size.y)
			# hot hours only: strongest early afternoon, gone by sunset and in the storm
			haze = clampf(1.0 - absf(Game.hour() - 14.0) / 3.5, 0.0, 1.0) * (1.0 - storm)
	_post.set_shader_parameter("shimmer", haze)


func _apply(h: float) -> void:
	var s := sample(h)
	if storm > 0.001:
		for k: String in s:
			if STORM.has(k):
				s[k] = Color(s[k]).lerp(Color(STORM[k]), storm) if STORM[k] is String else lerpf(s[k], STORM[k], storm)
	var env := world.env
	var dir := sun_dir(h)
	var sun_up := dir.y > -0.02
	var sun_e: float = s.sun_e
	world.sun.visible = sun_e > 0.02
	var back := backlight(h, sun_e) * (1.0 - storm)
	world.sun.light_energy = sun_e * (1.0 + 0.3 * back) + flash * 1.5
	world.sun.light_color = s.sun
	if sun_up:
		world.sun.global_transform.basis = Basis.looking_at(-dir, Vector3.UP)
	var md := moon_dir(h)
	var night := 1.0 - clampf(sun_e / 0.5, 0.0, 1.0)
	_moon.visible = night > 0.05
	_moon.light_energy = 0.2 * night
	_moon.global_transform.basis = Basis.looking_at(-md, Vector3.UP)
	if _sky:
		_sky.set_shader_parameter("top_color", Color(s.top).lerp(Color("dfe6ff"), flash * 0.6))
		_sky.set_shader_parameter("mid_color", Color(s.mid).lerp(Color("dfe6ff"), flash * 0.6))
		_sky.set_shader_parameter("horizon_color", s.hor)
		_sky.set_shader_parameter("ground_color", s.ghor)
		_sky.set_shader_parameter("sun_color", s.sun)
		_sky.set_shader_parameter("sun_dir", dir)
		# the horizon cuts the disc in the shader: no fade by height, the glow lingers while the sun is just under
		_sky.set_shader_parameter("sun_glow", clampf(sun_e / 0.6, 0.0, 1.0) * clampf(dir.y * 4.0 + 1.0, 0.0, 1.0))
		_sky.set_shader_parameter("cloud_lit", s.cl_lit)
		_sky.set_shader_parameter("cloud_shade", s.cl_shade)
		_sky.set_shader_parameter("cloud_amount", s.clouds)
		_sky.set_shader_parameter("cloud_offset", _cloud_off)
		if _cloud_mat: # 3D clouds take the painted clouds' colours, between the lit and the shade tone
			_cloud_mat.albedo_color = Color(s.cl_lit).lerp(Color(s.cl_shade), 0.55)
	else:
		_psm.sky_top_color = s.top
		_psm.sky_horizon_color = s.hor
		_psm.ground_horizon_color = s.ghor
		_psm.ground_bottom_color = Color(s.ghor).darkened(0.35)
	# contre-jour: with a low sun the shaded sides sink to a dusky violet, so buildings and people read as
	# silhouettes against the sky; the haze glows towards the sun
	env.ambient_light_color = Color(s.amb).lerp(Color("6a4a7a"), 0.45 * back)
	env.ambient_light_energy = s.amb_e * (1.0 - 0.4 * back) + flash * 1.6
	env.fog_sun_scatter = 0.15 * back
	env.fog_light_color = Color(s.fog).lerp(Color("eef2ff"), flash * 0.7)
	env.fog_density = s.fog_d
	var stars: float = s.stars
	_star_mat.albedo_color.a = stars
	_stars.visible = stars > 0.02
	_moon_disc.visible = night > 0.4
	var lamps: float = s.lamps
	for m in _lamp_mats:
		m.emission_energy_multiplier = 0.2 + lamps * 4.0
	var cam := get_viewport().get_camera_3d()
	for l in _lamps:
		var near := cam == null or cam.global_position.distance_to(l.global_position) < 38.0
		l.visible = near and lamps > 0.02 and not l.get_meta("off", false) # a doused lamp stays dark (PropReact)
		l.light_energy = 1.5 * lamps
	# lit windows: glass glows warm when it gets dark
	var glass := Visuals.glass()
	var lit := clampf((lamps - 0.3) / 0.7, 0.0, 1.0)
	glass.emission_enabled = lit > 0.02
	glass.emission = Color("ffb866")
	glass.emission_energy_multiplier = lit * 0.9
	glass.albedo_color = Color(0.85, 0.9, 0.85, 0.18).lerp(Color(1.0, 0.82, 0.5, 0.5), lit)
	# saloon lamps burn lower in daylight
	var day_mult := lerpf(0.65, 1.15, lamps)
	for l in _base_lights:
		if is_instance_valid(l):
			l.light_energy = _base_lights[l] * day_mult
	var day := clampf(sun_e / 0.8, 0.0, 1.0)
	_dust_mat.albedo_color = Color(0.93, 0.82, 0.62, lerpf(lerpf(0.12, 0.5, day), 0.85, storm)).darkened(1.0 - day * 0.9)
	# a low sun lights the dust up: warm glowing motes drifting across the backlight
	_dust_mat.albedo_color = _dust_mat.albedo_color.lerp(Color(s.sun).lightened(0.3) * Color(1, 1, 1, 0.8), back * 0.8)
	if _bell == null:
		return
	_mix_audio(h, s)
	var hi := int(h)
	if hi != _last_int_hour:
		if _last_int_hour != -1 and hi in [7, 12, 18] and not _bell.playing:
			_bell.play()
		_last_int_hour = hi


func _mix_audio(h: float, s: Dictionary) -> void:
	var inside := _player_inside()
	var cut := -12.0 if inside else 0.0
	var morning := clampf(1.0 - absf(h - 8.0) / 3.5, 0.0, 1.0)
	var night: float = s.stars
	_birds.volume_db = lerpf(_birds.volume_db, linear_to_db(maxf(morning, 0.0001) * 0.32) + cut, 0.05)
	_crickets.volume_db = lerpf(_crickets.volume_db, linear_to_db(maxf(night, 0.0001) * 0.25) + cut, 0.05)
	_night_wind.volume_db = lerpf(_night_wind.volume_db, linear_to_db(maxf(night * 0.5 + wind * 0.25, 0.0001) * 0.32) + cut, 0.05)


func _player_inside() -> bool:
	var p := world.player
	if p == null:
		return false
	var g := p.global_position
	if g.z < -0.4 and g.z > -16.0 and absf(g.x) < 6.0:
		return true
	for b: Building in world.buildings.values():
		if b.interior_distance(g) < 0.05:
			return true
	return false


func _tumbleweed(delta: float) -> void:
	if _tumble == null:
		_tumble_t -= delta
		if _tumble_t > 0.0:
			return
		_tumble = load("res://assets/models/tumbleweed.glb").instantiate()
		_tumble.position = Vector3(Town.wx(-40), 0.4, Town.wz(8) + sin(_t) * 2.0)
		_tumble_roll = TumbleRoll.new(int(_t * 1000.0))
		world.add_child(_tumble)
		Game.sfx("wind_gust", _tumble.position, -6.0)
		return
	_tumble_roll.step(_tumble, delta, wind, _t) # rolls, hops and drifts with the gusts (scripts/world/tumble_roll.gd)
	if _tumble.position.x > 40.0:
		_tumble.queue_free()
		_tumble = null
		_tumble_t = randf_range(50.0, 110.0)
