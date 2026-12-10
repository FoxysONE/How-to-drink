class_name SaloonWorld
extends Node3D
## Builds the saloon, street and props from the modular GLB kit, bakes navigation,
## spawns customers and owns the scene-level gameplay (seats, upgrades, incidents).
## Layout (Godot units, metres): interior x -6..6, z -16..0, door at (0,0,0), street at +Z.

const M := "res://assets/models/"
const TABLE_SLOTS := [Vector3(1.6, 0, -4.2), Vector3(3.4, 0, -7.6), Vector3(0.8, 0, -9.8),
	Vector3(3.4, 0, -11.2), Vector3(-1.8, 0, -12.8)]
const SPAWNS := [Vector3(-26, 0, 7), Vector3(26, 0, 7)]
const TAPS := {"cactus_fizz": -3.6, "sarsaparilla": -5.6, "golden_dust": -7.6}
const WARM := Color("ffb866")

var menu_mode := false
var level: NavigationRegion3D
var tables: Array[SaloonTable] = []
var customers: Node3D
var player: Player
var ui: Node # GameUI
var env: Environment
var sun: DirectionalLight3D
var lights: Array[OmniLight3D] = []
var rng := RandomNumberGenerator.new()

var _spawn_timer := 3.0
var _trouble_due := 60.0
var _trouble_sent := false
var _sign_label: Label3D
var _saloon_label: Label3D
var _piano: Node3D
var _music: AudioStreamPlayer3D
var _crowd: AudioStreamPlayer
var _bonus_lights: Array[Node3D] = []
var _title_font: Font
var buildings := {} ## kind -> Building (enterable town buildings)
const INTERIOR_VIEW := 16.0 ## interiors further than this from the player are hidden
var _cull_t := 0.0


func _ready() -> void:
	add_to_group("world")
	rng.randomize()
	_title_font = load("res://assets/fonts/Rye-Regular.ttf")
	_build_environment()
	level = NavigationRegion3D.new()
	var nm := NavigationMesh.new()
	nm.agent_radius = 0.4
	nm.agent_height = 1.8
	nm.agent_max_climb = 0.2
	nm.cell_size = 0.1
	nm.cell_height = 0.1
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.filter_baking_aabb = AABB(Vector3(PLAY_MIN.x, -1, PLAY_MIN.y), Vector3(PLAY_MAX.x - PLAY_MIN.x, 5.6, PLAY_MAX.y - PLAY_MIN.y))
	level.navigation_mesh = nm
	add_child(level)
	_build_saloon()
	_build_bar()
	_build_decor()
	_build_exterior()
	_apply_upgrades(false)
	level.bake_navigation_mesh(false)
	customers = Node3D.new()
	customers.name = "Customers"
	add_child(customers)
	_build_audio()
	Settings.changed.connect(_apply_quality)
	_apply_quality()
	Game.upgrades_changed.connect(_apply_upgrades.bind(true))
	Game.phase_changed.connect(_on_phase)
	_on_phase(Game.phase)
	if not menu_mode:
		player = Player.new()
		player.name = "Player"
		add_child(player)
		player.global_position = Vector3(0, 0.05, -2.8)
		ui = GameUI.new()
		ui.world = self
		add_child(ui)


func _process(delta: float) -> void:
	_cull_t -= delta
	if _cull_t <= 0.0:
		_cull_t = 0.25
		_cull_interiors()
	if _crowd:
		_crowd.volume_db = lerpf(_crowd.volume_db, -34.0 + minf(customers.get_child_count(), 10) * 2.2, delta)
	if menu_mode:
		return
	match Game.phase:
		Game.Phase.OPEN:
			_spawn_timer -= delta
			if _spawn_timer <= 0.0:
				_spawn_timer = _spawn_interval()
				if customers.get_child_count() < seat_count() + 2:
					spawn_customer()
			if not _trouble_sent and Game.day_time > _trouble_due:
				_trouble_sent = true
				spawn_customer("troublemaker")
		Game.Phase.LAST_CALL:
			if customers.get_child_count() == 0:
				Game.finish_day()


func _cull_interiors() -> void:
	var p := player.global_position if player else Vector3(0, 0, 8)
	for b: Building in buildings.values():
		b.set_interior_active(b.interior_distance(p) < INTERIOR_VIEW)


# ------------------------------------------------------------ gameplay API
func spawn_customer(type_id := "") -> Customer:
	var c := Customer.new()
	c.setup(self, type_id if type_id != "" else CustomerTypes.pick(rng, Game.reputation), rng.randi())
	c.position = spawn_point(rng)
	customers.add_child(c)
	Game.record_arrival()
	return c


func _spawn_interval() -> float:
	var base := 16.0 / (1.0 + Game.reputation * 0.2)
	if Game.upgrade_level("gold_sign") > 0:
		base *= 0.8
	return base * rng.randf_range(0.7, 1.3)


func seat_count() -> int:
	return tables.size() * 2


func claim_seat(c: Node) -> Dictionary:
	var free := []
	for t in tables:
		for i in t.seats.size():
			if t.seats[i].occupant == null and not t.dirty:
				free.append({"table": t, "index": i})
	if free.is_empty():
		return {}
	var s: Dictionary = free[rng.randi() % free.size()]
	s.table.seats[s.index].occupant = c
	return s


func release_seat(c: Node) -> void:
	for t in tables:
		for s in t.seats:
			if s.occupant == c:
				s.occupant = null


func has_rowdy() -> bool:
	for c: Customer in customers.get_children():
		if c.state == Customer.State.ROWDY:
			return true
	return false


func open_incident(c: Customer) -> void:
	if ui:
		ui.open_incident(c)


func entry_point() -> Vector3:
	return Vector3(0, 0, -2.2)


func waiting_spot(r: RandomNumberGenerator) -> Vector3:
	return Vector3(r.randf_range(-2.6, -1.4), 0, r.randf_range(-2.2, -1.0))


func exit_point() -> Vector3:
	return Vector3(0, 0, 3.5)


func spawn_point(r: RandomNumberGenerator) -> Vector3:
	return SPAWNS[r.randi() % SPAWNS.size()]


func _on_phase(phase: int) -> void:
	if _sign_label:
		_sign_label.text = tr("SIGN_OPEN") if phase == Game.Phase.OPEN else tr("SIGN_CLOSED")
		_sign_label.modulate = Color("8fa37e") if phase == Game.Phase.OPEN else Color("e8735a")
	if phase == Game.Phase.PREP:
		for t in tables:
			t.set_dirty(false)
		_trouble_sent = false
		_trouble_due = rng.randf_range(40.0, 120.0)
		_spawn_timer = 2.0


# ------------------------------------------------------------ build helpers
func _inst(model: String, pos := Vector3.ZERO, rot_y := 0.0, parent: Node = null) -> Node3D:
	var n: Node3D = load(M + model + ".glb").instantiate()
	n.position = pos
	n.rotation.y = rot_y
	(parent if parent else level).add_child(n)
	Visuals.texture(n)
	return n


func _shape(body: Node, size: Vector3, offset: Vector3) -> void:
	var s := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	s.shape = b
	s.position = offset
	body.add_child(s)


## Static prop: model + box collider in its local space.
func _prop(model: String, pos: Vector3, rot_y: float, size: Vector3, parent: Node = null) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = rot_y
	(parent if parent else level).add_child(body)
	_inst(model, Vector3.ZERO, 0.0, body)
	if size != Vector3.ZERO:
		_shape(body, size, Vector3(0, size.y / 2, 0))
	return body


func _mat(hex: String) -> StandardMaterial3D:
	return Visuals.material(Color(hex))


func _label(text: String, size: int, color: Color, parent: Node, pos: Vector3, rot_y := 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = _title_font
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = color
	l.outline_size = 8
	l.outline_modulate = Color("2b2724")
	l.position = pos
	l.rotation.y = rot_y
	parent.add_child(l)
	return l


func _light(pos: Vector3, energy := 1.6, range_m := 7.5) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = pos
	o.light_color = WARM
	o.light_energy = energy
	o.omni_range = range_m
	o.omni_attenuation = 1.2
	level.add_child(o)
	lights.append(o)
	return o


# ------------------------------------------------------------ build: saloon shell
func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color("6fa3c9")
	psm.sky_horizon_color = Color("f2d6a8")
	psm.ground_horizon_color = Color("e0b98a")
	psm.ground_bottom_color = Color("a0704a")
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe2bd")
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color("e8d5b0")
	env.fog_density = 0.003
	env.fog_sky_affect = 0.3
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color("ffe8c4")
	sun.light_energy = 1.25
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


func _build_saloon() -> void:
	for x: float in [-4.0, 0.0, 4.0]:
		for z: float in [-2.0, -6.0, -10.0, -14.0]:
			_inst("floor_tile", Vector3(x, 0, z))
	var floor_body := StaticBody3D.new()
	level.add_child(floor_body)
	_shape(floor_body, Vector3(12.4, 0.2, 16.4), Vector3(0, -0.1, -8))
	var walls := [
		["wall_window", Vector3(-4, 0, 0), 0.0], ["wall_door", Vector3(0, 0, 0), 0.0], ["wall_window", Vector3(4, 0, 0), 0.0],
		["wall_plain", Vector3(-4, 0, -16), 0.0], ["wall_window", Vector3(0, 0, -16), 0.0], ["wall_plain", Vector3(4, 0, -16), 0.0],
		["wall_window", Vector3(-6, 0, -2), PI / 2], ["wall_plain", Vector3(-6, 0, -6), PI / 2],
		["wall_plain", Vector3(-6, 0, -10), PI / 2], ["wall_window", Vector3(-6, 0, -14), PI / 2],
		["wall_window", Vector3(6, 0, -2), PI / 2], ["wall_window", Vector3(6, 0, -6), PI / 2],
		["wall_plain", Vector3(6, 0, -10), PI / 2], ["wall_window", Vector3(6, 0, -14), PI / 2],
	]
	for w: Array in walls:
		var body := StaticBody3D.new()
		body.position = w[1]
		body.rotation.y = w[2]
		level.add_child(body)
		_inst(w[0], Vector3.ZERO, 0.0, body)
		if w[0] == "wall_door":
			_shape(body, Vector3(1, 4, 0.25), Vector3(-1.5, 2, 0))
			_shape(body, Vector3(1, 4, 0.25), Vector3(1.5, 2, 0))
			_shape(body, Vector3(2, 1.2, 0.25), Vector3(0, 3.4, 0))
		else:
			_shape(body, Vector3(4, 4, 0.25), Vector3(0, 2, 0))
	var ceiling := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(12.5, 0.2, 16.5)
	ceiling.mesh = cm
	ceiling.material_override = _mat("4a2c1a")
	ceiling.position = Vector3(0, 4.1, -8)
	add_child(ceiling)
	for z: float in [-2.0, -6.0, -10.0, -14.0]: # ceiling beams
		var beam := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(12.2, 0.25, 0.25)
		beam.mesh = bm
		beam.material_override = _mat("6b4226")
		beam.position = Vector3(0, 3.88, z)
		add_child(beam)
	var facade := _inst("saloon_facade", Vector3.ZERO, PI)
	_saloon_label = _label("SALOON", 220, Color("efe3c8"), facade, Vector3(0, 5.35, -0.25), PI)
	var door := SwingDoor.new()
	level.add_child(door)
	for x: float in [-5.9, -2.0, 2.0, 5.9]: # porch posts
		var post := StaticBody3D.new()
		level.add_child(post)
		_shape(post, Vector3(0.2, 3, 0.2), Vector3(x, 1.5, 2.5))
	# OPEN / CLOSED sign by the door (inside)
	var sign := Interactable.make(Vector3(0.9, 0.55, 0.12))
	sign.position = Vector3(1.75, 1.75, -0.2)
	sign.collision_layer = 8
	level.add_child(sign)
	var board := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.9, 0.5, 0.05)
	board.mesh = b
	board.material_override = _mat("9c6b3f")
	sign.add_child(board)
	_sign_label = _label("", 90, Color.WHITE, sign, Vector3(0, 0, -0.03), PI)
	_sign_label.pixel_size = 0.0025
	sign.prompt_fn = func(_p: Player) -> String:
		match Game.phase:
			Game.Phase.PREP: return tr("PROMPT_OPEN")
			Game.Phase.OPEN: return tr("PROMPT_CLOSE")
		return ""
	sign.interacted.connect(func(_p: Player) -> void:
		if Game.phase == Game.Phase.PREP:
			Game.open_saloon()
		elif Game.phase == Game.Phase.OPEN:
			Game.last_call()
		Game.sfx("whoosh", sign.global_position))
	# lights
	for p: Vector3 in [Vector3(-5.88, 2.4, -1.5), Vector3(-5.88, 2.4, -11.5)]:
		_inst("wall_lantern", p, -PI / 2)
		_light(p + Vector3(0.25, 0, 0))
	for p: Vector3 in [Vector3(5.88, 2.4, -4.0), Vector3(5.88, 2.4, -11.0)]:
		_inst("wall_lantern", p, PI / 2)
		_light(p - Vector3(0.25, 0, 0))
	for p: Vector3 in [Vector3(1.5, 3.0, -6.0), Vector3(1.5, 3.0, -12.0), Vector3(-3.0, 3.0, -6.0)]:
		_hanging_lantern(p)


func _hanging_lantern(p: Vector3) -> Node3D:
	var n := _inst("lantern", p)
	var chain := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.02, 4.0 - p.y - 0.42, 0.02)
	chain.mesh = cm
	chain.material_override = _mat("55504a")
	chain.position.y = 0.42 + cm.size.y / 2
	n.add_child(chain)
	_light(p + Vector3(0, 0.1, 0), 1.8, 8.0)
	return n


# ------------------------------------------------------------ build: bar & furniture
func _build_bar() -> void:
	for z: float in [-4.5, -7.5]:
		_inst("counter", Vector3(-4, 0, z), -PI / 2)
	var cbody := StaticBody3D.new()
	level.add_child(cbody)
	_shape(cbody, Vector3(0.86, 1.07, 6.0), Vector3(-4, 0.535, -6))
	_prop("back_shelf", Vector3(-5.75, 0, -6), -PI / 2, Vector3(3.0, 2.5, 0.4))
	for id: String in TAPS:
		var tap := Interactable.make(Vector3(0.4, 0.5, 0.4), Vector3(0, 0.25, 0))
		tap.position = Vector3(-3.85, 1.07, TAPS[id])
		tap.collision_layer = 8
		level.add_child(tap)
		var keg := _inst("keg_tap", Vector3.ZERO, -PI / 2, tap)
		Visuals.tint(keg, {"gold": Game.DRINKS[id].color})
		var l := _label(tr(Game.DRINKS[id].name), 48, Game.DRINKS[id].color.lightened(0.3), tap, Vector3(0, 0.7, 0))
		l.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		l.pixel_size = 0.0022
		tap.prompt_fn = func(p: Player) -> String:
			if p.held == "dirty_mugs":
				return tr("PROMPT_HANDS_FULL")
			return tr("PROMPT_TAKE") % tr(Game.DRINKS[id].name)
		tap.interacted.connect(func(p: Player) -> void:
			if p.held != "dirty_mugs":
				p.set_held(id)
				Game.sfx("serve", tap.global_position, -8.0))
	var tub := Interactable.make(Vector3(0.85, 0.75, 0.85), Vector3(0, 0.37, 0))
	tub.position = Vector3(-3.3, 0, -9.8)
	level.add_child(tub)
	_inst("washtub", Vector3.ZERO, 0.0, tub)
	tub.prompt_fn = func(p: Player) -> String: return tr("PROMPT_WASH") if p.held == "dirty_mugs" else ""
	tub.interacted.connect(func(p: Player) -> void:
		if p.held == "dirty_mugs":
			p.set_held("")
			Game.change_reputation(0.02)
			Game.notify(tr("NOTE_CLEANED"))
			Game.sfx("serve", tub.global_position))
	# office: ledger desk
	var desk := Interactable.make(Vector3(1.5, 0.85, 0.75), Vector3(0, 0.42, 0))
	desk.position = Vector3(-4.6, 0, -15.0)
	desk.rotation.y = PI
	level.add_child(desk)
	_inst("desk", Vector3.ZERO, 0.0, desk)
	desk.prompt_key = "PROMPT_LEDGER"
	desk.interacted.connect(func(_p: Player) -> void:
		if ui:
			ui.open_ledger())
	_prop("chair", Vector3(-4.4, 0, -15.6), 0.0, Vector3(0.46, 0.5, 0.46))
	# stage + piano (piano visible with its upgrade)
	_prop("stage", Vector3(4, 0, -14.75), PI, Vector3(4, 0.3, 2.5))
	_piano = _prop("piano", Vector3(4.0, 0.3, -15.45), PI, Vector3(1.5, 1.45, 0.6))


func _add_table(pos: Vector3) -> SaloonTable:
	var t := SaloonTable.new()
	t.position = pos
	_shape(t, Vector3(1.1, 0.8, 1.1), Vector3(0, 0.4, 0))
	level.add_child(t)
	_inst("table", Vector3.ZERO, 0.0, t)
	for side: float in [-1.0, 1.0]:
		var yaw := side * PI / 2
		_prop("chair", Vector3(side * 0.85, 0, 0), yaw, Vector3(0.46, 0.5, 0.46), t)
		t.seats.append({"pos": pos + Vector3(side * 0.85, 0, 0), "approach": pos + Vector3(side * 1.65, 0, 0),
			"facing": yaw, "occupant": null})
	tables.append(t)
	return t


func _build_decor() -> void:
	_inst("rug", Vector3(1.6, 0.002, -6.9))
	for p: Vector3 in [Vector3(-5.4, 0, -10.6), Vector3(-5.4, 0, -11.4), Vector3(5.4, 0, -1.0)]:
		_prop("barrel", p, randf() * TAU, Vector3(0.65, 0.95, 0.65))
	_prop("crate", Vector3(-2.6, 0, -15.4), 0.2, Vector3(0.6, 0.6, 0.6))
	_prop("crate", Vector3(-1.9, 0, -15.5), -0.1, Vector3(0.6, 0.6, 0.6))
	_inst("crate", Vector3(-2.3, 0.6, -15.45), 0.5)
	_inst("wagon_wheel", Vector3(0, 2.5, -15.85))
	for z: float in [-6.5, -8.0]:
		var poster := _inst("wanted_poster", Vector3(5.88, 1.9, z), PI / 2)
		_label("WANTED", 40, Color("2b2724"), poster, Vector3(0, 0.25, -0.012), PI).outline_size = 0
	var bottles := [Vector3(1.75, 0.79, -4.0), Vector3(3.2, 0.79, -7.7), Vector3(0.6, 0.79, -9.6)]
	for p: Vector3 in bottles:
		var b := _inst("bottle", p)
		Visuals.tint(b, {"glass": Color("b8732e")})


# ------------------------------------------------------------ build: exterior
## Main street runs along X at z = 8. North row faces the saloon; town_* models come from
## tools/refs/convert_refs.py (front = -Z), procedural props from tools/blender.
const HALF_W := 34.0 # main street half length (fences)
const PLAY_MIN := Vector2(-40, -24) # walkable area (x, z), includes the station and the church
const PLAY_MAX := Vector2(54, 40)
## [model, x, interior kind] (kinds: scripts/world/interiors.gd)
const NORTH_ROW := [["town_undertaker", -27.0, "undertaker"], ["town_bank", -18.0, "bank"],
	["town_post_office", -9.0, "post_office"], ["town_store", 1.0, "general_store"],
	["town_sheriff", 11.0, "sheriff"], ["town_hotel", 21.0, "hotel"]]
const SOUTH_ROW := [["town_offices", -13.0, "offices"], ["town_store", 13.5, "barber"]]


func _build_exterior() -> void:
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(320, 320)
	ground.mesh = pm
	ground.material_override = Visuals.textured("sand", Color("e2c79a"), 0.12)
	ground.position.y = -0.02
	add_child(ground)
	var gbody := StaticBody3D.new()
	level.add_child(gbody)
	_shape(gbody, Vector3(PLAY_MAX.x - PLAY_MIN.x + 12, 1, PLAY_MAX.y - PLAY_MIN.y + 12),
		Vector3((PLAY_MAX.x + PLAY_MIN.x) / 2, -0.5, (PLAY_MAX.y + PLAY_MIN.y) / 2))
	var street := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	sm.size = Vector2(HALF_W * 2 + 40, 9)
	street.mesh = sm
	street.material_override = Visuals.textured("street", Color("c9a878"), 0.3)
	street.position = Vector3(0, -0.012, 8)
	add_child(street)
	for b: Array in NORTH_ROW:
		_building(b[0], Vector3(b[1], 0, 16.6), 0.0, b[2])
	for b: Array in SOUTH_ROW:
		_building(b[0], Vector3(b[1], 0, -2.2), PI, b[2])
	_building("town_church", Vector3(46, 0, 8), PI / 2, "church")
	_building("town_station", Vector3(-6, 0, 30), 0.0, "station")
	_building("town_shed", Vector3(14, 0, 31), 0.0, "stable")
	_building("town_water_tower", Vector3(4, 0, 34), 0.0)
	_build_railway()
	_building("town_water_tower", Vector3(25, 0, -4), 0.0)
	_building("town_windmill", Vector3(-24, 0, -6), 0.4)
	_building("town_stables", Vector3(-29, 0, -14), PI / 2)
	_building("town_wagon", Vector3(-20.5, 0, 3.0), 0.08)
	_building("town_tent", Vector3(28, 0, 15.5), -0.3)
	_prop("town_campfire", Vector3(30.5, 0, 11.5), 0.0, Vector3.ZERO)
	for p: Vector3 in [Vector3(29.6, 0, 12.3), Vector3(31.0, 0, 12.6), Vector3(-25.0, 0, -8.2), Vector3(-26.1, 0, -7.4)]:
		_inst("town_chicken", p, randf() * TAU)
	for p: Vector3 in [Vector3(5.2, 0, 4.4), Vector3(-6.5, 0, 4.4)]:
		_prop("trough", p, 0.0, Vector3(1.6, 0.6, 0.6))
	_prop("barrel", Vector3(-6.6, 0, 1.0), 0.3, Vector3(0.65, 0.95, 0.65))
	_prop("barrel", Vector3(6.6, 0, 1.2), 1.1, Vector3(0.65, 0.95, 0.65))
	for x: float in [-HALF_W, HALF_W]: # broken fences mark the street ends
		for z: float in [4.0, 6.8, 9.6, 12.4]:
			_inst("town_fence_broken", Vector3(x, 0, z), PI / 2 + randf_range(-0.1, 0.1))
	var bounds := StaticBody3D.new()
	level.add_child(bounds)
	var size := PLAY_MAX - PLAY_MIN
	var mid := (PLAY_MAX + PLAY_MIN) / 2
	_shape(bounds, Vector3(1, 6, size.y), Vector3(PLAY_MIN.x - 0.5, 3, mid.y))
	_shape(bounds, Vector3(1, 6, size.y), Vector3(PLAY_MAX.x + 0.5, 3, mid.y))
	_shape(bounds, Vector3(size.x, 6, 1), Vector3(mid.x, 3, PLAY_MIN.y - 0.5))
	_shape(bounds, Vector3(size.x, 6, 1), Vector3(mid.x, 3, PLAY_MAX.y + 0.5))
	_build_landscape()


func _build_landscape() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1234
	var cactus_tint := {"CactusMaterial": Color("6e8f4e"), "CactusMaterial.001": Color("6e8f4e"),
		"CactusMaterial.003": Color("6e8f4e")}
	for p: Vector3 in [Vector3(-17, 0, -8), Vector3(16, 0, -12), Vector3(-31, 0, 18), Vector3(31, 0, -18),
			Vector3(-8, 0, -19), Vector3(9, 0, -18), Vector3(19, 0, 0)]:
		var c := _prop("town_cactus_%d" % [1, 2, 4][r.randi() % 3], p, r.randf() * TAU, Vector3(0.5, 2.2, 0.5))
		c.scale = Vector3.ONE * r.randf_range(0.8, 1.3)
		Visuals.tint(c, cactus_tint)
	for i in 70: # outside the play area: decoration only
		var a := r.randf() * TAU
		var p := Vector3(cos(a) * r.randf_range(42.0, 85.0), 0, sin(a) * r.randf_range(26.0, 85.0))
		if p.x > PLAY_MIN.x - 4 and p.x < PLAY_MAX.x + 4 and p.z > PLAY_MIN.y - 4 and p.z < PLAY_MAX.y + 4:
			continue
		var cactus := r.randf() < 0.45
		var model := "town_cactus_%d" % [1, 2, 4][r.randi() % 3] if cactus else "town_rock_%d" % (1 + r.randi() % 3)
		var n := _inst(model, p, r.randf() * TAU, self)
		n.scale = Vector3.ONE * r.randf_range(0.8, 2.2)
		if cactus:
			Visuals.tint(n, cactus_tint)
	for i in 10:
		var a := i * TAU / 10 + r.randf_range(-0.15, 0.15)
		var m := _inst("town_mountain_%d" % (1 + i % 4), Vector3(cos(a), 0, sin(a)) * r.randf_range(130, 160), r.randf() * TAU, self)
		m.scale = Vector3.ONE * r.randf_range(0.9, 1.5)
	for i in 6:
		var c := _inst("town_cloud", Vector3(r.randf_range(-120, 120), r.randf_range(45, 70), r.randf_range(-120, 120)), r.randf() * TAU, self)
		Visuals.set_shadows(c, false)


## Building or large prop with exact (trimesh) collision; enterable when `kind` is set.
func _building(model: String, pos: Vector3, rot_y: float, kind := "") -> Building:
	var b := Building.create(model, kind)
	b.position = pos
	b.rotation.y = rot_y
	level.add_child(b)
	if kind != "":
		buildings[kind] = b
	return b


## Rails behind the station (z = 37): the train itself is off-screen, passengers walk in.
func _build_railway() -> void:
	var metal := Visuals.material(Color("55504a"))
	for dz: float in [-0.72, 0.72]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(PLAY_MAX.x - PLAY_MIN.x + 120, 0.12, 0.1)
		rail.mesh = rm
		rail.material_override = metal
		rail.position = Vector3((PLAY_MAX.x + PLAY_MIN.x) / 2, 0.16, 37.0 + dz)
		add_child(rail)
	var sleepers := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := BoxMesh.new()
	sm.size = Vector3(0.28, 0.1, 2.2)
	mm.mesh = sm
	mm.instance_count = 150
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(PLAY_MIN.x - 60 + i * 1.4, 0.05, 37.0)))
	sleepers.multimesh = mm
	sleepers.material_override = Visuals.textured("wood_dark", Color("6b4226"), 0.5)
	add_child(sleepers)


func _build_audio() -> void:
	_crowd = AudioStreamPlayer.new()
	_crowd.stream = Game.looping_stream("crowd_loop")
	_crowd.volume_db = -34.0
	add_child(_crowd)
	_crowd.play()
	var wind := AudioStreamPlayer3D.new()
	wind.stream = Game.looping_stream("wind_loop")
	wind.position = Vector3(0, 2, 10)
	wind.unit_size = 14.0
	wind.volume_db = -12.0
	add_child(wind)
	wind.play()
	_music = AudioStreamPlayer3D.new()
	_music.stream = Game.looping_stream("piano_loop")
	_music.unit_size = 10.0
	_music.volume_db = -6.0
	_music.position = Vector3(4, 1.2, -15)
	add_child(_music)


# ------------------------------------------------------------ upgrades & quality
func _apply_upgrades(rebake: bool) -> void:
	var changed := false
	var want := mini(3 + Game.upgrade_level("extra_table"), TABLE_SLOTS.size())
	while tables.size() < want:
		_add_table(TABLE_SLOTS[tables.size()])
		changed = true
	var has_piano := Game.upgrade_level("piano") > 0
	_piano.visible = has_piano
	_piano.process_mode = Node.PROCESS_MODE_INHERIT if has_piano else Node.PROCESS_MODE_DISABLED
	if _music and has_piano != _music.playing:
		_music.playing = has_piano
	if Game.upgrade_level("lanterns") > 0 and _bonus_lights.is_empty():
		for p: Vector3 in [Vector3(3.8, 3.0, -3.0), Vector3(-1.0, 3.0, -11.5)]:
			_bonus_lights.append(_hanging_lantern(p))
		for l in lights:
			l.light_energy *= 1.2
		_apply_quality()
	if _saloon_label:
		var gold := Game.upgrade_level("gold_sign") > 0
		_saloon_label.modulate = Color("ffd36a") if gold else Color("efe3c8")
		_saloon_label.outline_modulate = Color("a4452c") if gold else Color("2b2724")
	if changed and rebake:
		level.bake_navigation_mesh(false)


func _apply_quality() -> void:
	var q := Settings.quality
	sun.shadow_enabled = q >= 1
	env.ssao_enabled = q >= 2
	env.glow_enabled = q >= 1
	for i in lights.size():
		lights[i].shadow_enabled = q >= 2 and i < 2
