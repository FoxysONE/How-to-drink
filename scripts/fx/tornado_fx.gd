class_name TornadoFX
extends Node3D
## The tornado's look (Tornado owns the gameplay and moves this node along the street). Low poly, flat shaded,
## palette colours: a thick funnel of stacked faceted rings, each spinning at its own speed and swaying so the
## whole column twists like a snake, spiral bands in flat colours, lighter ragged dust shells at the rim; a dark
## rotating cloud ceiling; a skirt of faceted dust puffs at the foot; mesh-particle debris (planks, chunks,
## shingles, straw) in a rising helix plus a kicked-up ring; a pool of real props orbiting for the whole passage;
## lightning. `intensity` (0..1, set by Tornado) drives the dynamics. Particles are skipped headless.

const HEIGHT := 32.0
const RINGS := 8
const SIDES := 11
const PUFFS := 28 ## dust skirt (one MultiMesh)
const DEBRIS_POOL := 16 ## props orbiting the funnel the whole time (pooled instances, never freed mid-passage)
const DEBRIS_MODELS := ["plank_stack", "crate", "chair", "barrel_small", "tumbleweed", "wagon_wheel", "hay_bale", "sack"]
## Mesh-particle emitters at Ultra (FX._scale() trims them on lower profiles): [name, amount]
const PARTICLES := {"planks": 70, "chunks": 90, "shingles": 60, "kick": 40}
const PARTICLE_CAP := 300 ## funnel emitters together, Ultra
const SHEET := 160 ## wind-blown dust streaks around the camera
const RAIN := 90 ## aftermath debris rain
## Palette (ART_DIRECTION.md): wood_dark, wood, wood_light, wood_pale, ochre, sand, charcoal
## (pushed a little redder than the keys: the green storm light turns everything olive)
const CORE := [Color("4a2410"), Color("4a2410"), Color("6e3c18"), Color("9a5c2a"), Color("6e3c18")]
const RIM := [Color("b8743a"), Color("d39a58"), Color("a0602e"), Color("e0b27a")]
const CLOUD := [Color("2b2724"), Color("3b3a30"), Color("4a4636"), Color("34322a"), Color("5a5440")]
const DUST := Color("b08050")

var intensity := 0.3
var _rings: Array[Node3D] = []
var _ceiling: Node3D
var _puffs: MultiMesh
var _pool: Array[Node3D] = []
var _pool_data: Array[Vector4] = [] ## per pooled prop: angle, height phase, speed, size
var _bolt: MeshInstance3D
var _bolt_light: OmniLight3D
var _t := 0.0
var sheet: CPUParticles3D
var rain: CPUParticles3D


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1883
	var core_mat := _flat_material(false)
	for i in RINGS:
		var y0 := HEIGHT * i / RINGS
		var y1 := HEIGHT * (i + 1) / RINGS
		var pivot := Node3D.new()
		pivot.position.y = y0
		add_child(pivot)
		var h := (y1 - y0) * 1.35 # overlap the ring above: no gaps when they sway apart
		var core := MeshInstance3D.new()
		core.mesh = ring_mesh(radius_at(y0) * 0.92, radius_at(y0 + h) * 0.92, h, SIDES, 4, CORE, 1.0, i)
		core.material_override = core_mat
		pivot.add_child(core)
		var rim := MeshInstance3D.new() # ragged lighter dust wrapped around the core, spins faster
		rim.mesh = ring_mesh(radius_at(y0) * 1.12, radius_at(y0 + h) * 1.14, h * 0.9, SIDES + 2, 2, RIM, 0.55, i + 40)
		rim.material_override = core_mat
		rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.add_child(rim)
		pivot.set_meta("spin", rng.randf_range(1.6, 2.4) + 1.6 * (1.0 - float(i) / RINGS))
		pivot.set_meta("rim", rim)
		_rings.append(pivot)
	_build_ceiling(rng)
	_build_skirt()
	for i in DEBRIS_POOL:
		var m: Node3D = load("res://assets/models/%s.glb" % DEBRIS_MODELS[i % DEBRIS_MODELS.size()]).instantiate()
		Visuals.texture(m)
		Visuals.set_shadows(m, false)
		add_child(m)
		_pool.append(m)
		_pool_data.append(Vector4(rng.randf() * TAU, rng.randf() * TAU, rng.randf_range(1.2, 2.4), rng.randf_range(0.55, 0.95)))
	_build_bolt()
	if DisplayServer.get_name() != "headless":
		_build_particles()


## Funnel radius at height `y`: a narrow foot that flares into the cloud.
static func radius_at(y: float) -> float:
	var k := clampf(y / HEIGHT, 0.0, 1.0)
	return 2.2 + 9.5 * pow(k, 2.0)


## Where the twisting axis is at height `y` (local), at time `t`: the top sways and trails, the foot wanders.
static func axis_at(y: float, t: float) -> Vector3:
	var k := clampf(y / HEIGHT, 0.0, 1.0)
	var s := pow(k, 1.3)
	return Vector3(sin(t * 0.9 + k * 4.2) * 4.5 * s - 5.0 * k * k + sin(t * 1.7) * 0.7,
		0.0, cos(t * 0.7 + k * 3.6) * 3.6 * s + cos(t * 1.3) * 0.6)


func _process(delta: float) -> void:
	_t += delta
	var spin := 0.6 + 0.6 * intensity
	for i in RINGS:
		var r := _rings[i]
		var y := r.position.y
		var a := axis_at(y, _t)
		r.position = Vector3(a.x, y, a.z)
		r.rotation.y += delta * float(r.get_meta("spin")) * spin
		r.rotation.x = sin(_t * 1.9 + i) * 0.05
		r.rotation.z = cos(_t * 1.6 + i * 0.7) * 0.05
		(r.get_meta("rim") as Node3D).rotation.y += delta * 1.3 * spin
	_ceiling.rotation.y += delta * 0.12
	if rain and rain.emitting: # the debris rain falls in front of whoever is looking
		var cam := get_viewport().get_camera_3d()
		if cam:
			rain.global_position = cam.global_position + Vector3(0, 20, 0) - cam.global_basis.z * 10.0
	var top := axis_at(HEIGHT, _t)
	_ceiling.position = Vector3(top.x, HEIGHT, top.z)
	for i in PUFFS: # dust skirt: puffs orbit, rise and shrink away, then start again at the foot
		var p := fposmod(_t * 0.32 + float(i) / PUFFS, 1.0)
		var ang := i * 2.39996 + _t * (2.8 - p)
		var rad := 2.2 + 6.5 * p
		var s := (1.4 + 2.6 * p) * (1.0 - p * p * p) * (0.7 + 0.5 * intensity)
		var b := Basis.from_euler(Vector3(i, _t * 0.8 + i, 0.0)).scaled(Vector3.ONE * maxf(s, 0.01))
		_puffs.set_instance_transform(i, Transform3D(b, Vector3(cos(ang) * rad, 0.3 + 3.2 * p * p, sin(ang) * rad)))
	for i in _pool.size(): # the ambient debris: up and down the funnel, tumbling, always something in the air
		var d := _pool_data[i]
		var m := _pool[i]
		var hk := 0.5 + 0.5 * sin(_t * 0.35 + d.y)
		var y := 2.0 + (HEIGHT - 8.0) * hk
		var ang := d.x + _t * d.z * (1.0 + 0.5 * intensity)
		var rad := radius_at(y) + 1.2 + 1.5 * sin(_t * 0.9 + d.y)
		m.position = axis_at(y, _t) + Vector3(cos(ang) * rad, y, sin(ang) * rad)
		m.rotation = Vector3(_t * (1.3 + d.z), _t * 2.1 + d.x, _t * 0.9 * d.z)
		m.scale = Vector3.ONE * d.w


## Lightning in the cloud: a jagged bolt, a light and a sky flash (DayNight.flash), a thud for thunder.
func strike(world: SaloonWorld) -> void:
	var ang := randf() * TAU
	var dist := randf_range(8.0, 26.0)
	_bolt.position = Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
	_bolt.rotation.y = randf() * TAU
	_bolt_light.position = _bolt.position + Vector3(0, HEIGHT * 0.6, 0)
	var tw := create_tween()
	for k in 2:
		tw.tween_callback(func() -> void:
			_bolt.visible = true
			_bolt_light.light_energy = 8.0)
		tw.tween_interval(0.07)
		tw.tween_callback(func() -> void:
			_bolt.visible = false
			_bolt_light.light_energy = 0.0)
		tw.tween_interval(0.06)
	if world and world.day_night:
		world.day_night.flash = 1.0
		create_tween().tween_property(world.day_night, "flash", 0.0, 0.45)
	get_tree().create_timer(0.35).timeout.connect(func() -> void: Game.sfx("thud", null, -3.0))


# ------------------------------------------------------------------ meshes
## A faceted frustum of `rows` staggered rows of `sides` jittered points, flat shaded, coloured in diagonal bands
## (they wind up the cone like a spiral). `keep` < 1 drops faces at random: a ragged, gappy dust shell.
static func ring_mesh(r0: float, r1: float, h: float, sides: int, rows: int, cols: Array, keep: float, seed: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed * 7919 + 13
	var pts: Array[Vector3] = []
	for j in rows + 1:
		var r := lerpf(r0, r1, float(j) / rows)
		for k in sides:
			var a := TAU * (k + 0.5 * (j % 2)) / sides
			var rr := r * rng.randf_range(0.86, 1.14)
			pts.append(Vector3(cos(a) * rr, h * j / rows + rng.randf_range(-0.1, 0.1) * h / rows, sin(a) * rr))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rows:
		for k in sides:
			if rng.randf() > keep:
				continue
			var a := pts[j * sides + k]
			var b := pts[j * sides + (k + 1) % sides]
			var c := pts[(j + 1) * sides + k]
			var d := pts[(j + 1) * sides + (k + 1) % sides]
			var col: Color = cols[(k + j + seed) % cols.size()]
			_tri(st, a, b, c, col, Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5))
			_tri(st, b, d, c, col.darkened(0.12), Vector3((b.x + d.x) * 0.5, 0, (b.z + d.z) * 0.5))
	return st.commit()


## Flat-shaded copy of a primitive (one normal per face, pointing away from its centre): faceted puffs and chunks.
static func facet(src: PrimitiveMesh) -> ArrayMesh:
	var arr := src.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, idx.size(), 3):
		var a := v[idx[i]]
		var b := v[idx[i + 1]]
		var c := v[idx[i + 2]]
		if (b - a).cross(c - a).length_squared() > 0.0000001: # the poles' degenerate triangles
			_tri(st, a, b, c, Color.WHITE, (a + b + c) / 3.0)
	return st.commit()


## One flat triangle facing `out`: outward normal and Godot's clockwise front-face winding, so back faces cull
## (standing inside the funnel you see out through it instead of a wall of brown).
static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color, out: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot(out) > 0.0:
		var t := b
		b = c
		c = t
	else:
		n = -n
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _flat_material(unshaded: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	if unshaded: # the bolt: a ribbon seen from both sides
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## The dark wall cloud: a lumpy faceted disc that sags into a collar around the funnel top, plus hanging lumps.
func _build_ceiling(rng: RandomNumberGenerator) -> void:
	_ceiling = Node3D.new()
	add_child(_ceiling)
	var radii := [0.0, 9.0, 18.0, 30.0, 44.0, 56.0]
	var drop := [-7.0, -5.0, -1.5, 0.5, 2.0, 4.0]
	var n := 14
	var pts: Array[Vector3] = []
	for j in radii.size():
		for k in n:
			var a := TAU * (k + 0.5 * (j % 2)) / n
			var r: float = radii[j] * rng.randf_range(0.85, 1.12)
			pts.append(Vector3(cos(a) * r, float(drop[j]) + rng.randf_range(-1.6, 1.6), sin(a) * r))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in radii.size() - 1:
		for k in n:
			var a := pts[j * n + k]
			var b := pts[j * n + (k + 1) % n]
			var c := pts[(j + 1) * n + k]
			var d := pts[(j + 1) * n + (k + 1) % n]
			var col: Color = CLOUD[(k + 2 * j) % CLOUD.size()]
			_tri(st, a, b, c, col, Vector3.DOWN)
			_tri(st, b, d, c, col.lightened(0.06), Vector3.DOWN)
	var disc := MeshInstance3D.new()
	disc.mesh = st.commit()
	disc.material_override = _flat_material(false)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ceiling.add_child(disc)
	var lump := facet(_sphere(1.0, 7, 4))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = lump
	mm.instance_count = 22
	for i in mm.instance_count: # sagging lumps under the cloud, darker near the funnel
		var a := rng.randf() * TAU
		var r := rng.randf_range(8.0, 46.0)
		var s := rng.randf_range(3.0, 7.5)
		var b := Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3(s * 1.4, s * 0.6, s))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * r, -1.0 - 0.08 * (46.0 - r) + rng.randf_range(-1, 1), sin(a) * r)))
		mm.set_instance_color(i, CLOUD[i % CLOUD.size()].lightened(0.05 * (i % 3)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _flat_material(false)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ceiling.add_child(mmi)


func _build_skirt() -> void:
	_puffs = MultiMesh.new()
	_puffs.transform_format = MultiMesh.TRANSFORM_3D
	_puffs.use_colors = true
	_puffs.mesh = facet(_sphere(1.0, 6, 3))
	_puffs.instance_count = PUFFS
	for i in PUFFS:
		_puffs.set_instance_color(i, DUST.darkened(0.08 * (i % 4)) if i % 5 else Color("7d4f2a"))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _puffs
	mmi.material_override = _flat_material(false)
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-10, -1, -10), Vector3(20, 10, 20))
	add_child(mmi)


func _build_bolt() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := Vector3(0, HEIGHT - 2.0, 0)
	for i in 7: # a jagged ribbon from the cloud to the plain
		var q := Vector3(randf_range(-2.5, 2.5), HEIGHT - 2.0 - (HEIGHT - 2.0) * (i + 1) / 7.0, randf_range(-1.0, 1.0))
		var w := Vector3(0.35, 0, 0)
		for t: Array in [[p - w, p + w, q - w], [p + w, q + w, q - w]]:
			_tri(st, t[0], t[1], t[2], Color("fff6d8"), Vector3.BACK)
		p = q
	_bolt = MeshInstance3D.new()
	_bolt.mesh = st.commit()
	_bolt.material_override = _flat_material(true)
	_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bolt.visible = false
	add_child(_bolt)
	_bolt_light = OmniLight3D.new()
	_bolt_light.omni_range = 70.0
	_bolt_light.light_color = Color("e8f0ff")
	_bolt_light.light_energy = 0.0
	add_child(_bolt_light)


static func _sphere(r: float, segs: int, rings: int) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = segs
	s.rings = rings
	return s


# ------------------------------------------------------------------ particles (mesh particles, no billboards)
## Small faceted debris meshes shared by the funnel emitters and Tornado's sheet and rain.
static func debris_mesh(kind: String) -> Mesh:
	match kind:
		"plank":
			var b := BoxMesh.new()
			b.size = Vector3(0.14, 0.95, 0.04)
			return b
		"shingle":
			var b := BoxMesh.new()
			b.size = Vector3(0.32, 0.03, 0.24)
			return b
		"straw":
			var b := BoxMesh.new()
			b.size = Vector3(0.025, 0.5, 0.025)
			return b
	return facet(_sphere(0.3, 5, 3)) # chunk


## Discrete palette picks (constant gradient): each particle gets one flat colour.
static func palette(cols: Array) -> Gradient:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array(range(cols.size()).map(func(i: int) -> float: return float(i) / cols.size()))
	g.colors = PackedColorArray(cols)
	return g


## A mesh-particle emitter with the tornado's common setup (lit, flat colours, tumbling, no shadows).
static func emitter(mesh_kind: String, amount: int, cols: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = debris_mesh(mesh_kind)
	p.material_override = _flat_material(false)
	p.amount = maxi(4, roundi(amount * FX._scale()))
	p.color_initial_ramp = palette(cols)
	p.angular_velocity_min = 180.0
	p.angular_velocity_max = 620.0
	p.particle_flag_align_y = true
	p.particle_flag_rotate_y = true
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _build_particles() -> void:
	# the rising helix: emitted around the foot, upward gravity + tangential pull = a spiral up the funnel
	for spec: Array in [["planks", "plank", [Color("6b4226"), Color("9c6b3f"), Color("b88a5a"), Color("4a2c1a")], 2.4, 1.0],
			["chunks", "chunk", [DUST, Color("e8d5b0"), Color("9c6b3f"), Color("c8892e")], 3.2, 1.0],
			["shingles", "shingle", [Color("a4452c"), Color("efe3c8"), Color("c8892e"), Color("8fa37e"), Color("f3e9d2")], 2.8, 0.8]]:
		var p := emitter(spec[1], PARTICLES[spec[0]], spec[2])
		p.name = "Helix_" + spec[0]
		p.lifetime = 4.5
		p.preprocess = 4.0
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = spec[3]
		p.emission_ring_inner_radius = 1.0
		p.emission_ring_height = 3.0
		p.direction = Vector3.UP
		p.spread = 25.0
		p.initial_velocity_min = 2.0
		p.initial_velocity_max = 5.0
		p.gravity = Vector3(0, 5.0, 0)
		p.tangential_accel_min = 9.0
		p.tangential_accel_max = 16.0
		p.radial_accel_min = 0.4
		p.radial_accel_max = 1.6
		p.damping_min = 1.0
		p.damping_max = 2.0
		p.scale_amount_min = 0.6 * spec[4]
		p.scale_amount_max = 1.6 * spec[4]
		p.position.y = 0.5
		p.local_coords = true # the helix travels with the funnel
		add_child(p)
		p.emitting = true
	var kick := emitter("chunk", PARTICLES.kick, [Color("9c6b3f"), DUST, Color("6b4226")])
	kick.name = "Kick"
	kick.lifetime = 1.6
	kick.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	kick.emission_ring_axis = Vector3.UP
	kick.emission_ring_radius = 3.4
	kick.emission_ring_inner_radius = 2.4
	kick.emission_ring_height = 0.2
	kick.direction = Vector3.UP
	kick.spread = 30.0
	kick.initial_velocity_min = 5.0
	kick.initial_velocity_max = 9.0
	kick.gravity = Vector3(0, -12.0, 0)
	kick.radial_accel_min = 4.0
	kick.radial_accel_max = 9.0
	kick.scale_amount_min = 0.4
	kick.scale_amount_max = 1.1
	kick.local_coords = true
	add_child(kick)
	kick.emitting = true
	# the street: a wind-blown sheet of dust streaks around the camera, and the debris rain after the passage
	sheet = emitter("straw", SHEET, [Color("c8a678"), DUST, Color("9c6b3f")])
	sheet.name = "WindSheet"
	sheet.particle_flag_rotate_y = false
	sheet.angular_velocity_min = 0.0
	sheet.angular_velocity_max = 0.0
	sheet.lifetime = 1.1
	sheet.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sheet.emission_box_extents = Vector3(22, 4, 14)
	sheet.direction = Vector3.RIGHT
	sheet.spread = 7.0
	sheet.initial_velocity_min = 20.0
	sheet.initial_velocity_max = 32.0
	sheet.gravity = Vector3.ZERO
	sheet.scale_amount_min = 0.8
	sheet.scale_amount_max = 2.6
	sheet.top_level = true
	add_child(sheet)
	sheet.emitting = false
	rain = emitter("plank", RAIN, [Color("6b4226"), Color("9c6b3f"), Color("a4452c"), Color("e8d5b0"), Color("4a2c1a")])
	rain.name = "DebrisRain"
	rain.lifetime = 2.4
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(11, 2, 8)
	rain.direction = Vector3.DOWN
	rain.spread = 20.0
	rain.initial_velocity_min = 1.0
	rain.initial_velocity_max = 4.0
	rain.gravity = Vector3(0, -9.8, 0)
	rain.scale_amount_min = 0.6
	rain.scale_amount_max = 1.6
	rain.top_level = true
	add_child(rain)
	rain.emitting = false


## The street sheet follows the camera and blows toward the funnel (inflow), stronger with `intensity`;
## off indoors (it would stream through the walls).
func update_sheet(cam: Vector3, indoors: bool) -> void:
	if sheet == null:
		return
	sheet.emitting = intensity > 0.2 and not indoors
	sheet.global_position = cam + Vector3(0, 1.5, 0)
	sheet.direction = Vector3(signf(global_position.x - cam.x + 0.01), 0.04, 0.12)
	sheet.initial_velocity_min = 12.0 + 14.0 * intensity
	sheet.initial_velocity_max = 18.0 + 22.0 * intensity


## Debris rain over the street (aftermath): planks and shingles falling for `sec` seconds around `at`.
func rain_debris(at: Vector3, sec: float) -> void:
	if rain == null:
		return
	rain.global_position = at + Vector3(0, 20, 0)
	rain.emitting = true
	get_tree().create_timer(sec).timeout.connect(func() -> void:
		if is_instance_valid(rain):
			rain.emitting = false)
