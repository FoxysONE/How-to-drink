class_name SaloonWorld
extends Node3D
## Builds the saloon, street and props from the modular GLB kit, bakes navigation,
## spawns customers and owns the scene-level gameplay (seats, upgrades, incidents).
## Layout (Godot units, metres): interior x -6..6, z -16..0, door at (0,0,0), street at +Z.

const M := "res://assets/models/"
const FORGE_PILOT := ["bar_counter", "bar_counter_end", "table_round", "chair_saloon"]
## Owner playtest 2026-12-13 ("not enough tables, change the arrangement"): two columns of tables down the hall
## (x -1.55 by the bar side, x 1.75 by the stair, 1.1 m aisle between their chairs centred on the door: at
## x -0.9 / 2.4 the front table's chair stood right in the doorway line, owner playtest 2026-12-14), one across the
## back under the dart lane, one in the back-left corner. The door aisle (z > -3) and the dart lane (x > 3, z -12.3) stay clear.
const TABLE_SLOTS := [Vector3(-1.55, 0, -4.0), Vector3(1.75, 0, -4.0), Vector3(-1.55, 0, -6.6), Vector3(1.75, 0, -6.6),
	Vector3(-1.55, 0, -9.2), Vector3(1.75, 0, -9.2), Vector3(0.9, 0, -11.8), Vector3(-1.6, 0, -13.6)]
const BASE_TABLES := 5 ## tables before any "extra_table" upgrade
static var SPAWNS: Array = Town.all([Vector3(-26, 0, 7), Vector3(26, 0, 7)])
const TAPS := {"cactus_fizz": -3.6, "sarsaparilla": -5.6, "golden_dust": -7.6}
const WARM := Color("ffcf94")
const CEILING_HEIGHT := Furniture.CEILING_Y
const CEILING_BEAM_ROWS := [-2.0, -14.0] ## under the upper floors; the void has its edge beams (SaloonUpstairs)
const CEILING_BEAM_COLUMNS := [-3.0, 3.0]
const FIXED_CHANDELIERS := [Vector3(1.0, CEILING_HEIGHT, -11.4)] ## + the grand chandelier over the void (SaloonUpstairs)

var menu_mode := false
var level: NavigationRegion3D
var tables: Array[SaloonTable] = []
var customers: Node3D
var player: Player
var ui: Node # GameUI
var env: Environment
var sun: DirectionalLight3D
var lights: Array[OmniLight3D] = []
var upstairs: SaloonUpstairs
var horse: Horse ## the player's mount (_add_horse)
var growth: TownGrowth ## free play: the visible growth of Dusty Spur (sync_growth)
var rng := RandomNumberGenerator.new()

var staff_root: Node3D
var _spawn_timer := 3.0
var _was_rush := false
var _guest_sent := false
var _trouble_due := 60.0
var _trouble_sent := false
var _sign_label: Label3D
var _saloon_label: Label3D
var _piano: Node3D
var _layout_root: Node3D
var build: BuildMode
var curios: Curios
var audio_director: AudioDirector
var _music: AudioStreamPlayer3D
var _crowd: AudioStreamPlayer
var _bonus_lights: Array[Node3D] = []
var _title_font: Font
var sim: TownSim
var _train: Train
var day_night: DayNight
var garden: GardenYard ## the weed yard behind the saloon (built when the "garden" upgrade is bought)
var sky_clouds: Array[Node3D] = [] ## 3D clouds; DayNight drifts and tints them
var _street_lamps: Array[OmniLight3D] = []
var buildings := {} ## kind -> Building (enterable town buildings)
var story: StoryDirector
var _ground_detail: GroundDetail


func _ready() -> void:
	add_to_group("world")
	rng.randomize()
	_title_font = load("res://assets/fonts/Rye-Regular.ttf")
	LoadingScreen.step(0.1)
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
	nm.filter_baking_aabb = AABB(Vector3(PLAY_MIN.x, -1, PLAY_MIN.y), Vector3(PLAY_MAX.x - PLAY_MIN.x, 8.2, PLAY_MAX.y - PLAY_MIN.y)) # up to 7.2: the saloon upstairs
	level.navigation_mesh = nm
	add_child(level)
	_build_saloon()
	_build_bar()
	LoadingScreen.step(0.2)
	_build_decor()
	_build_exterior()
	LoadingScreen.step(0.6)
	SaloonCellar.make(self) # the cellar and card room under the bar (cuts its hatch out of the floor and the ground)
	if not menu_mode:
		SaloonLife.make(self) # small unscripted moments: chats, clumsy elbows, rivals, reactions (scripts/world/saloon_life.gd)
	_apply_upgrades(false)
	if not menu_mode:
		sim = TownSim.new()
		sim.name = "TownSim"
		sim.world = self
		add_child(sim)
		for b: Array in [[Vector3(-15, 0, 4.4), PI], [Vector3(15, 0, 4.4), PI], [Vector3(-12, 0, 12.0), 0.0], [Vector3(12, 0, 12.0), 0.0]]:
			sim.add_bench(Town.at(b[0]), b[1])
	Game.leveled_up.connect(func(_l: int) -> void: FX.burst(get_tree(), "sparkle", player.global_position + Vector3(0, 1.2, 0)))
	if not menu_mode and Settings.quality >= 2: # dust motes drifting over the street, High and Ultra (owner playtest: no more sliding sprites)
		var dust := FX.motes(Vector3(Town.wx(20), 1.4, 7.0))
		dust.name = "StreetMotes"
		dust.position = Town.at(Vector3(-4, 1.6, 8.0))
		add_child(dust)
	if not menu_mode:
		audio_director = AudioDirector.new()
		audio_director.world = self
		add_child(audio_director)
	_street_lamps = DayNight.build_lamps(self)
	LoadingScreen.step(0.7)
	level.bake_navigation_mesh(false)
	if sim:
		sim.setup(self)
		_train.sim = sim
	customers = Node3D.new()
	customers.name = "Customers"
	add_child(customers)
	staff_root = Node3D.new()
	staff_root.name = "Staff"
	add_child(staff_root)
	if not menu_mode:
		Game.staff_changed.connect(sync_staff)
		sync_staff.call_deferred()
	if not menu_mode:
		_build_audio()
	Settings.changed.connect(_apply_quality)
	LoadingScreen.step(0.82)
	_ground_detail = GroundDetail.make(self)
	_apply_quality()
	day_night = DayNight.new()
	day_night.name = "DayNight"
	add_child(day_night)
	day_night.setup(self, _street_lamps)
	var mill := level.get_node_or_null("town_windmill") as Building
	if mill:
		mill.day_night = day_night # its blades follow the wind
	Game.upgrades_changed.connect(_apply_upgrades.bind(true))
	Game.phase_changed.connect(_on_phase)
	_on_phase(Game.phase)
	LoadingScreen.step(0.9)
	if not menu_mode:
		player = Player.new()
		player.name = "Player"
		add_child(player)
		player.global_position = Vector3(0, 0.05, -2.8)
		add_child(Stains.new()) # floor stains (Game.stains), the broom cleans them
		curios = Curios.make(self) # hidden curiosities around town (scripts/world/curios.gd)
		GuideTips.reset()
		PropReact.apply(self) # barrels, chairs, lamps, the piano, bells: reactive props (lot 26)
		_add_horse()
		for an: Animal in $Animals.get_children():
			an.player = player
		for sn: Snake in ($Snakes.get_children() if has_node("Snakes") else []):
			sn.player = player
		ui = GameUI.new()
		ui.world = self
		add_child(ui)
		story = StoryDirector.new()
		story.name = "StoryDirector"
		story.world = self
		add_child(story)
		var arrow := TutorialArrow.new() # first-day guide marker
		arrow.world = self
		add_child(arrow)
		if Game._layout_note != "": # an old layout was fitted around the new stair (Game.fit_layout_to_upstairs)
			Game.notify.call_deferred(Game._layout_note)
			Game._layout_note = ""
		if OS.is_debug_build() and DisplayServer.get_name() != "headless": # LOT 7: F10 debug console
			var dc := DebugConsole.new()
			dc.world = self
			add_child(dc)
		if Net.is_client(): # co-op: the story is the host's (V1: events play on the host only)
			story.enabled = false
		Net.world_ready(self)
		tree_exiting.connect(Net.world_gone.bind(self))
		if Game.intro_pending:
			Game.intro_pending = false
			var intro := Cutscene.new(self)
			add_child.call_deferred(intro)
			intro.play_intro.call_deferred()
	LoadingScreen.done()


func _process(delta: float) -> void:
	if _crowd:
		var guests := mini(customers.get_child_count(), 10)
		var crowd_gain := -80.0 if guests == 0 else -35.0 + guests * 1.5
		_crowd.volume_db = lerpf(_crowd.volume_db, crowd_gain, minf(delta * 2.0, 1.0))
	if menu_mode or Net.is_client(): # co-op: the host brings the customers in and ends the day
		return
	match Game.phase:
		Game.Phase.OPEN:
			var rush := Game.is_rush()
			if rush != _was_rush:
				_was_rush = rush
				Game.notify(tr("NOTE_RUSH_START") if rush else tr("NOTE_RUSH_END"))
				if rush:
					Game.sfx("shop_bell", null, -6.0)
					_spawn_timer = minf(_spawn_timer, 1.0)
			if gold_rush_out():
				_spawn_timer = 1.0 # the whole town is out digging: nobody comes in
			_spawn_timer -= delta
			if _spawn_timer <= 0.0:
				_spawn_timer = _spawn_interval()
				if customers.get_child_count() < seat_count() + 2:
					spawn_customer()
			if Game.event == "famous_guest" and not _guest_sent and Game.hour() >= 19.0:
				_guest_sent = true
				spawn_customer("vip")
				Game.notify(tr("NOTE_FAMOUS_GUEST"))
			if not _trouble_sent and Game.day_time > _trouble_due:
				_trouble_sent = true
				spawn_customer("troublemaker")
		Game.Phase.LAST_CALL:
			if customers.get_child_count() == 0 and not (story and story.holds_day_end()):
				Game.finish_day()


# ------------------------------------------------------------ gameplay API
func spawn_customer(type_id := "") -> Customer:
	var c := Customer.new()
	c.setup(self, type_id if type_id != "" else CustomerTypes.pick(rng, Game.reputation), rng.randi())
	c.position = spawn_point(rng)
	Net.name_customer(c)
	customers.add_child(c)
	Net.customer_spawned(c)
	Game.record_arrival()
	return c


## One Staff node per hired role (Game.staff); dismissed ones leave. Co-op clients: none (V1, host only).
func sync_staff() -> void:
	if Net.is_client():
		return
	for n: Node in staff_root.get_children():
		if not Game.staff.has(String(n.get_meta("staff_role", ""))):
			n.queue_free()
	for role: String in Game.staff:
		if staff_root.get_children().any(func(n: Node) -> bool: return n.get_meta("staff_role", "") == role and not n.is_queued_for_deletion()):
			continue
		var st := Staff.new()
		st.setup(self, role)
		st.position = Staff.REST[role]
		st.name = "Staff_" + role # the same node path on every co-op machine (Net.slap)
		staff_root.add_child(st)


func _spawn_interval() -> float:
	var base := 16.0 / (1.0 + Game.reputation * 0.2)
	base *= Game.event_mult("spawn")
	if Game.is_rush():
		base *= 0.45 # train crowd: arrivals come in a wave
	elif Game.is_rush(Game.hour() - 0.6):
		base *= 1.5 # the wave just ended: a breather to clear tables and restock
	return base * Game.arrival_mult() * rng.randf_range(0.7, 1.3)


func can_admit_resident() -> bool:
	return not Net.is_client() and Game.phase == Game.Phase.OPEN and customers.get_child_count() < seat_count() + 1 and not gold_rush_out()


## Old Gus's fake gold rush (GDD 4.9): the saloon stays empty until 18:00.
func gold_rush_out() -> bool:
	return Game.event == "gold_rush" and Game.hour() < Story.GOLD_RUSH_HOUR


## A resident enters the saloon as a customer with their own look, name and favourite drink.
func admit_resident(r: Resident) -> void:
	var prefs: Array = r.data.prefs
	var c := Customer.new()
	c.arch_override = r.data.arch
	c.display_name = r.data.name
	c.resident = r
	c.setup(self, "regular", r.data.seed)
	c.data.drink = prefs[0]
	c.position = r.global_position
	r.set_meta("in_saloon", true)
	r.set_hidden_at_home(true)
	Net.name_customer(c)
	customers.add_child(c)
	Net.customer_spawned(c)
	Game.record_arrival()
	c.tree_exiting.connect(func() -> void:
		if is_instance_valid(r):
			r.set_meta("in_saloon", false)
			r.activity = "home")


## Tables the saloon shows: BASE_TABLES plus one per "extra_table" level, within TABLE_SLOTS.
static func table_target() -> int:
	return mini(BASE_TABLES + Game.upgrade_level("extra_table"), TABLE_SLOTS.size())


func seat_count() -> int:
	return tables.size() * 2


func claim_seat(c: Node) -> Dictionary:
	var free := []
	for t in tables:
		for i in t.seats.size():
			if t.seats[i].occupant == null and not t.dirty and not t.seized and not t.broken:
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
		sync_growth()
		for t in tables:
			t.set_dirty(false)
		_trouble_sent = Game.day < Story.FIRST_TROUBLE_DAY # day 1 is the tutorial: no troublemaker yet
		_guest_sent = false
		_trouble_due = 30.0 if Game.day == Story.FIRST_TROUBLE_DAY else rng.randf_range(40.0, 120.0)
		_spawn_timer = 2.0


# ------------------------------------------------------------ build helpers
func _inst(model: String, pos := Vector3.ZERO, rot_y := 0.0, parent: Node = null) -> Node3D:
	var use_forge := model in FORGE_PILOT and OS.get_environment("HTD_LEGACY_FURNITURE") != "1"
	var folder := "res://assets/forge_pilot/" if use_forge else M
	var n: Node3D = load(folder + model + ".glb").instantiate()
	n.position = pos
	n.rotation.y = rot_y
	(parent if parent else level).add_child(n)
	if use_forge:
		Visuals.apply_forge_palette(n)
	else:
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
	if DayNight.WARM: # painted sky; colours come from DayNight.WARM_KEYS
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/shaders/warm_sky.gdshader")
		sky.sky_material = sm
		sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL # the sky changes every frame (drift, hour): spread radiance updates
	else:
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
	env.adjustment_enabled = true # slightly less saturated and a touch more contrast: keeps the palette from turning all orange
	env.adjustment_saturation = 0.97
	env.adjustment_contrast = 1.05
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color("e8d5b0")
	env.fog_density = 0.003
	env.fog_sky_affect = 0.3
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -35, 0)
	sun.light_color = Color("ffe8c4")
	sun.light_energy = 1.25
	sun.directional_shadow_max_distance = 70.0
	if DayNight.WARM: # warm diorama grade: highlights roll off instead of clipping, far shapes take the sky's colour
		env.tonemap_white = 2.6
		env.tonemap_exposure = 1.08
		env.adjustment_saturation = 1.06
		env.adjustment_contrast = 1.04
		env.fog_sky_affect = 0.0 # the sky paints its own haze; fog over it would sample the low-res radiance cubemap (seams)
		env.fog_aerial_perspective = 0.35
		sun.shadow_blur = 1.6 # softer, still readable
	we.environment = env
	add_child(we)
	add_child(sun)


## Saloon shell: thick plank walls (weathered outside), dark wainscot and muted green striped
## wallpaper inside, plank floor, beamed ceiling, sash windows. Openings: SALOON_WINDOWS.
const SALOON_WINDOWS := { # wall -> centres along the wall (x for front/back, z for sides)
	"front": [-4.0, 4.0], "back": [-3.4], "left": [-1.8, -13.6], "right": [-2.2, -6.6, -13.6]}
const WIN_SIZE := Vector2(1.4, 1.6)
const WIN_Y := 1.75
## The back door to the yard (GardenYard), between the keg rack and the stage: centre x and opening. The same hole is
## cut in the exterior model (BACK_DOOR in tools/forge/families/saloon_exterior.py).
const BACK_DOOR_X := 0.75
const BACK_DOOR_SIZE := Vector2(1.1, 2.42)
const BACK_DOOR_CLEAR := Rect2(0.1, -15.9, 1.3, 1.3) ## floor kept free of solid furniture (x, z)


func _build_saloon() -> void:
	var floor_body := StaticBody3D.new()
	level.add_child(floor_body)
	_shape(floor_body, Vector3(12.4, 0.2, 16.4), Vector3(0, -0.1, -8))
	var planks := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12.0, 16.0)
	planks.mesh = pm
	planks.material_override = Visuals.textured("wood_medium", Color("74583f"), 0.5)
	planks.position = Vector3(0, 0.005, -8)
	add_child(planks)
	var outside := Visuals.textured("wood_weathered", Color("a98a68"), 0.45)
	var wains := Visuals.textured("vertical_wood", Color("5a3c28"), 0.8)
	var paper := Visuals.textured("wallpaper", Color("dcd2c8"), 0.9) # owner playtest: wallpaper above the wainscot (tools/textures/generate_wallpaper.py)
	var body := StaticBody3D.new()
	body.name = "SaloonWalls"
	level.add_child(body)
	var outer_glass := Visuals.glass().duplicate() as StandardMaterial3D
	outer_glass.cull_mode = BaseMaterial3D.CULL_BACK
	var inner_glass := outer_glass.duplicate() as StandardMaterial3D
	inner_glass.albedo_color = Color(0.65, 0.78, 0.86, 0.08)
	inner_glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var w := WIN_SIZE
	var hole := func(c: float) -> Rect2: return Rect2(c - w.x / 2, WIN_Y - w.y / 2, w.x, w.y)
	var front: Array = SALOON_WINDOWS.front.map(hole) + [Rect2(-1.0, -0.1, 2.0, 2.9)]
	var back_door := Rect2(BACK_DOOR_X - BACK_DOOR_SIZE.x / 2, -0.1, BACK_DOOR_SIZE.x, BACK_DOOR_SIZE.y + 0.1)
	var walls := [ # [along_x, fixed (outer centre), inner sign, holes]
		[true, 0.0, -1.0, front], [true, -16.0, 1.0, SALOON_WINDOWS.back.map(hole) + [back_door]],
		[false, -6.0, 1.0, SALOON_WINDOWS.left.map(hole)], [false, 6.0, -1.0, SALOON_WINDOWS.right.map(hole)]]
	for wl: Array in walls:
		var ax: bool = wl[0]
		var s0 := -6.1 if ax else -16.1
		var s1 := 6.1 if ax else 0.1
		Interiors._wall(body, outside, ax, wl[1], s0, s1, 0.0, 4.1, wl[3].duplicate(), 0.24)
		var inner: float = wl[1] + wl[2] * 0.14
		var i0 := -5.88 if ax else -15.88
		var i1 := 5.88 if ax else -0.12
		Interiors._wall(body, wains, ax, inner, i0, i1, 0.0, 1.1, wl[3].duplicate(), 0.04, false)
		Interiors._wall(body, paper, ax, inner, i0, i1, 1.1, 4.0, wl[3].duplicate(), 0.03, false)
		for y: float in [1.1, 3.95]: # chair rail and crown moulding
			Interiors._wall(body, Visuals.textured("wood_dark", Color("4a3020"), 0.5), ax, inner + wl[2] * 0.03, i0, i1,
				y - 0.05, y + 0.05, wl[3].duplicate(), 0.05, false)
		for c in wl[3]: # sash frames inside and out (not on the doors, the only holes down to the floor)
			var r: Rect2 = c
			if r.position.y < 0.0:
				continue
			var mid := r.position.x + r.size.x / 2
			for side: float in [wl[2]]: # inside only: the exterior model (saloon_exterior) has its own frames
				var p := Vector3(mid, WIN_Y, wl[1] + side * 0.13) if ax else Vector3(wl[1] + side * 0.13, WIN_Y, mid)
				var yaw := (0.0 if side < 0 else PI) if ax else (-PI / 2 if side > 0 else PI / 2)
				_inst("saloon_window", p, yaw, body)
			var g := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = w
			g.mesh = q
			g.material_override = outer_glass
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.position = Vector3(mid, WIN_Y, wl[1]) if ax else Vector3(wl[1], WIN_Y, mid)
			var facing: float = wl[2]
			g.rotation.y = (0.0 if facing < 0 else PI) if ax else -facing * PI / 2
			body.add_child(g)
			var inside := g.duplicate() as MeshInstance3D
			inside.rotation.y += PI
			inside.material_override = inner_glass
			body.add_child(inside)
	# door frame trim
	for x: float in [-1.06, 1.06]:
		_box(Vector3(0.12, 2.9, 0.34), Vector3(x, 1.45, 0), Visuals.textured("wood_dark", Color("4a3020"), 0.5))
	_box(Vector3(2.24, 0.16, 0.34), Vector3(0, 2.88, 0), Visuals.textured("wood_dark", Color("4a3020"), 0.5))
	for side: float in [-1.0, 1.0]: # the back door's trim, inside (the exterior model has the outside one)
		_box(Vector3(0.1, BACK_DOOR_SIZE.y, 0.3), Vector3(BACK_DOOR_X + side * (BACK_DOOR_SIZE.x / 2 + 0.05), BACK_DOOR_SIZE.y / 2, -15.96),
			Visuals.textured("wood_dark", Color("4a3020"), 0.5))
	_box(Vector3(BACK_DOOR_SIZE.x + 0.2, 0.12, 0.3), Vector3(BACK_DOOR_X, BACK_DOOR_SIZE.y + 0.06, -15.96), Visuals.textured("wood_dark", Color("4a3020"), 0.5))
	# upper floor (stair, gallery, rooms, trusses, balcony): its slabs are the hall's ceiling around the void
	upstairs = SaloonUpstairs.new(self)
	upstairs.build()
	for z: float in CEILING_BEAM_ROWS:
		_box(Vector3(12.0, 0.26, 0.3), Vector3(0, 3.92, z), Visuals.textured("wood_dark", Color("4a3020"), 0.5))
	for x: float in CEILING_BEAM_COLUMNS: # joists under the back floor and the front landing only
		for zz: Vector2 in [Vector2(-16.0, SaloonUpstairs.VOID.position.y), Vector2(SaloonUpstairs.VOID.end.y, 0.0)]:
			_box(Vector3(0.24, 0.2, zz.y - zz.x), Vector3(x, 3.95, (zz.x + zz.y) / 2.0), Visuals.textured("wood_dark", Color("4a3020"), 0.5))
	var facade := _inst("saloon_exterior", Vector3.ZERO, PI) # owner's concept: two storeys, arched false front
	_saloon_label = _label("SALOON", 150, Color("3b2416"), facade, Vector3(0, 8.72, -0.56), PI)
	_saloon_label.outline_modulate = Color("e8d8b4")
	# HOW TO DRINK: a wider dark board over the model's small one, cream letters, readable across the street
	_box(Vector3(3.7, 0.6, 0.06), Vector3(0, 7.53, 0.55), Visuals.textured("wood_dark", Color("4a2c1a"), 0.6)) # world = facade-local z flipped (rot PI)
	var tagline := _label("", 88, Color("f3e3bd"), facade, Vector3(0, 7.53, -0.6), PI)
	tagline.outline_size = 14
	tagline.outline_modulate = Color("2b2724")
	_name_sign(tagline, Game.saloon_display_name()) # the owner's name for the saloon (Game.saloon_name)
	var rename := func(n: String) -> void: _name_sign(tagline, n)
	Game.saloon_renamed.connect(rename)
	tagline.tree_exiting.connect(func() -> void: Game.saloon_renamed.disconnect(rename)) # no lambda outlives the world
	var porch_props := StaticBody3D.new() # porch dressing and the firewood stack of the exterior model
	level.add_child(porch_props)
	for box: Array in [[Vector3(0.65, 0.95, 0.65), Vector3(-4.9, 0.5, 1.0)], [Vector3(0.65, 0.95, 0.65), Vector3(5.3, 0.5, 0.75)],
			[Vector3(1.7, 0.9, 0.5), Vector3(-3.0, 0.45, 0.6)], [Vector3(0.8, 1.2, 0.8), Vector3(4.2, 0.6, 0.8)],
			[Vector3(0.7, 1.7, 2.8), Vector3(-6.7, 0.85, -7.3)]]: # firewood between the left side windows
		_shape(porch_props, box[0], box[1])
	var rails := StaticBody3D.new() # hitching rails in front of the porch (facade model)
	level.add_child(rails)
	for x: float in [-3.15, 3.15]:
		_shape(rails, Vector3(2.9, 0.9, 0.2), Vector3(x, 0.45, 3.9))
	var door := SwingDoor.new()
	level.add_child(door)
	var back := SwingDoor.panel(BACK_DOOR_SIZE.x)
	back.name = "BackDoor"
	back.position = Vector3(BACK_DOOR_X, 0, -16.0)
	back.rotation.y = PI # its outside (+Z) is the yard
	level.add_child(back)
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
	# lights: oil lamps on the walls, wagon-wheel chandeliers over the room
	for p: Vector3 in [Vector3(-5.86, 2.3, -10.6), Vector3(-5.86, 2.3, -15.0)]:
		_inst("wall_lamp", p, -PI / 2)
		_light(p + Vector3(0.3, 0.1, 0), 0.95, 4.8)
	for p: Vector3 in [Vector3(5.86, 2.3, -4.4), Vector3(5.86, 2.3, -11.0)]:
		_inst("wall_lamp", p, PI / 2)
		_light(p - Vector3(0.3, -0.1, 0), 1.2, 6.0)
	for p: Vector3 in FIXED_CHANDELIERS:
		_chandelier(p)
	# the price board between the open/closed sign and the right window, facing the hall (owner playtest)
	level.add_child(PriceBoard.make(Vector3(2.75, 1.85, -0.19), 0.0, _title_font))
	# red and cream bunting over the back bar and the windows (owner's concept)
	for swag: Array in [[Vector3(-5.84, 3.82, -4.5), -PI / 2], [Vector3(-5.84, 3.82, -7.5), -PI / 2],
			[Vector3(5.84, 3.82, -2.2), PI / 2], [Vector3(5.84, 3.82, -6.6), PI / 2], [Vector3(5.84, 3.82, -13.6), PI / 2],
			[Vector3(-4.0, 3.82, -0.16), 0.0], [Vector3(4.0, 3.82, -0.16), 0.0], [Vector3(-3.4, 3.82, -15.84), PI]]:
		_inst("bunting_swag", swag[0], swag[1])


## The name board over the doors: long names get a smaller font so they stay on the 3.7 m board.
static func _name_sign(l: Label3D, text: String) -> void:
	l.text = text
	l.font_size = clampi(roundi(88.0 * 12.0 / maxf(text.length(), 12.0)), 40, 88)


func _box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	add_child(m)
	return m


func _chandelier(p: Vector3) -> Node3D:
	var n := _inst("chandelier", p)
	_light(p - Vector3(0, 0.75, 0), 1.7, 8.5)
	return n


## Hanging oil lantern (lanterns upgrade), chain up to the ceiling.
func _hanging_lantern(p: Vector3) -> Node3D:
	var n := _inst("lantern", p)
	var chain := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.02, 4.05 - p.y - 0.42, 0.02)
	chain.mesh = cm
	chain.material_override = _mat("55504a")
	chain.position.y = 0.42 + cm.size.y / 2
	n.add_child(chain)
	_light(p + Vector3(0, 0.1, 0), 1.4, 7.0)
	return n


# ------------------------------------------------------------ build: bar & furniture
func _build_bar() -> void:
	for z: float in [-4.5, -7.5]:
		_inst("bar_counter", Vector3(-4, 0, z), -PI / 2)
		var shelves := _inst("back_bar", Vector3(-5.86, 0, z), -PI / 2)
		Visuals.tint(shelves, {"mirror": Color("413a33")})
	_inst("bar_counter_end", Vector3(-4, 0, -9.4), -PI / 2)
	var cbody := StaticBody3D.new()
	level.add_child(cbody)
	_shape(cbody, Vector3(0.82, 1.1, 6.8), Vector3(-4, 0.55, -6.4))
	_shape(cbody, Vector3(0.58, 3.1, 6.0), Vector3(-5.6, 1.55, -6))
	_back_bar_bottles()
	_dress_service_counter()
	_inst("cash_register", Vector3(-4.15, 1.1, -8.8), PI / 2 + PI)
	_inst("beer_tower", Vector3(-4.2, 1.1, -6.6), -PI / 2)
	for z: float in [-2.9, -9.3]:
		_inst("spittoon", Vector3(-3.35, 0, z))
	for z: float in [-4.6, -6.6, -8.6]:
		_prop("stool_bar", Vector3(-3.15, 0, z), randf() * TAU, Vector3(0.36, 0.8, 0.36))
	for id: String in TAPS:
		var tap := Interactable.make(Vector3(0.4, 0.5, 0.4), Vector3(0, 0.25, 0))
		tap.position = Vector3(-3.85, 1.1, TAPS[id])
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
			if p.held != "dirty_mugs" and Game.take_serving(id):
				p.take_drink(id) # onto the tray when carrying it
				Game.sfx("pour", tap.global_position, -4.0)
				FX.burst(get_tree(), "foam", tap.global_position + Vector3(0, 0.2, 0))
				keg.scale = Vector3(1.03, 0.94, 1.03) # the tap gives a little as it is pulled
				keg.create_tween().tween_property(keg, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	_tray_stand(Vector3(-4.0, 1.1, -4.6))
	_tobacco()
	var menu := Interactable.make(Vector3(0.5, 0.5, 0.7), Vector3(0, 0.25, 0))
	menu.position = Vector3(-3.85, 1.1, -2.2)
	menu.collision_layer = 8
	level.add_child(menu)
	menu.prompt_key = "PROMPT_MENU"
	menu.interacted.connect(func(p: Player) -> void:
		if ui and p.held != "dirty_mugs":
			Services.open(ui, "bar"))
	var tub := Interactable.make(Vector3(0.62, 0.95, 0.92), Vector3(0, 0.47, 0))
	tub.position = Vector3(-5.4, 0, -10.7) # owner playtest: it stood in the room before the counter; now behind the bar end, against the wall
	tub.rotation.y = -PI / 2
	level.add_child(tub)
	_inst("bar_sink", Vector3.ZERO, 0.0, tub)
	tub.prompt_fn = func(p: Player) -> String: return tr("PROMPT_WASH") if p.held == "dirty_mugs" else ""
	tub.interacted.connect(func(p: Player) -> void:
		if p.held == "dirty_mugs":
			p.set_held("")
			Game.change_reputation(0.02)
			Game.notify_minor(tr("NOTE_CLEANED"))
			FX.burst(get_tree(), "splash", tub.global_position + Vector3(0, 0.9, 0))
			Game.sfx("serve", tub.global_position))
	_inst("glass_rack", Vector3(-5.86, 2.35, -12.2), -PI / 2)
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
	_prop("chair_saloon", Vector3(-4.4, 0, -15.6), 0.0, Vector3(0.46, 0.5, 0.46))
	# stage + piano (piano visible with its upgrade)
	_prop("stage", Vector3(4, 0, -14.75), PI, Vector3(4, 0.3, 2.5))
	_piano = _prop("piano", Vector3(4.0, 0.3, -15.45), PI, Vector3(1.5, 1.45, 0.6))
	# the stool is the piano's child: in the piano's own space (turned PI), 0.85 m in front of the keys; the hall
	# position written here put it at (0, 0.6, -0.85), right in the doorway, once the piano was bought (owner playtest)
	_inst("piano_stool", Vector3(0, 0, -0.85), 0.0, _piano)


## The cigar box and the cigarette tin on the counter between the last tap and the till (owner request
## 2026-12-14), there once the "tobacco" upgrade is bought (_apply_upgrades): E takes one into the free hand
## (Player.take_smoke), to smoke (Smoking, drink key) or to sell to a customer who asks (Customer.sell_smoke).
const TOBACCO := {"cigar": [Vector3(-4.22, 1.1, -8.05), "cigar_box"], "cigarette": [Vector3(-4.22, 1.1, -8.38), "cigarette_tin"]}


func _tobacco() -> void:
	for id: String in TOBACCO:
		var spot: Array = TOBACCO[id]
		var box := Interactable.make(Vector3(0.18, 0.16, 0.26), Vector3(0, 0.08, 0))
		box.name = "Tobacco_" + id
		box.position = spot[0]
		box.rotation.y = -PI / 2 # the open side and the label toward the hall
		box.collision_layer = 8
		level.add_child(box)
		_inst(spot[1], Vector3.ZERO, 0.0, box)
		box.prompt_fn = func(p: Player) -> String:
			if p.held != "" and not (Hotbar.has_tool(p.held) and p.held != "tray"):
				return tr("PROMPT_HANDS_FULL")
			return tr("PROMPT_TAKE") % Smoking.item_name(id)
		box.interacted.connect(func(p: Player) -> void:
			if p.held == "" or (Hotbar.has_tool(p.held) and p.held != "tray"):
				p.take_smoke(id)
				Game.sfx("select_hand", box.global_position, -8.0))


## Bottles on the two back bars: one MultiMesh per bottle style, tinted with the drink colours.
func _dress_service_counter() -> void:
	var key := _light(Vector3(-3.75, 2.45, -5.9), 2.4, 4.2)
	key.light_color = Color("ffc582")
	var fill := _light(Vector3(-5.05, 2.0, -7.3), 0.95, 2.5)
	fill.light_color = Color("ffe0a6")
	var polish := Visuals.material(Color("94613e")).duplicate() as StandardMaterial3D
	polish.roughness = 0.35
	for z: float in [-4.5, -7.5]:
		_box(Vector3(0.035, 0.003, 2.6), Vector3(-4.29, 1.101, z), polish)
	var stain := Visuals.material(Color("6e402b"))
	for spot: Vector3 in [Vector3(-4.16, 1.103, -5.3), Vector3(-4.20, 1.103, -5.47), Vector3(-4.05, 1.103, -7.96)]:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.037
		ring.outer_radius = 0.042
		ring.rings = 12
		ring.ring_segments = 5
		var mark := MeshInstance3D.new()
		mark.mesh = ring
		mark.material_override = stain
		mark.position = spot
		mark.scale = Vector3(1.0, 0.15, 0.92)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mark)
	for i in 3:
		var nick := _box(Vector3(0.04 - i * 0.009, 0.001, 0.003), Vector3(-4.01, 1.103, -8.67 + i * 0.025), stain)
		nick.rotation.y = 0.3 + i * 0.15


func _back_bar_bottles() -> void:
	var styles := ["bottle_whiskey", "bottle_spirit", "bottle_wine", "bottle_round", "bottle_jug", "bottle_beer"]
	var tints := [Color("b8732e"), Color("7fa387"), Color("437e6b"), Color("a4452c"), Color("a9ccc2"), Color("6b4226"), Color("e0b54a")]
	var xf := {}
	var col := {}
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for z0: float in [-4.5, -7.5]:
		for tower: float in [-1.2, 1.2]:
			for y: float in [1.535, 1.985, 2.435]:
				for k in 4:
					var s: String = styles[r.randi() % styles.size()]
					var p := Vector3(-5.86 + 0.17, y, z0 - tower + (k - 1.5) * 0.14)
					xf.get_or_add(s, []).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU), p))
					col.get_or_add(s, []).append(tints[r.randi() % tints.size()])
		for k in 9: # bottles on the back counter
			var s: String = styles[r.randi() % 4]
			var p := Vector3(-5.86 + 0.3 + r.randf() * 0.12, 0.96, z0 - 1.0 + k * 0.25)
			xf.get_or_add(s, []).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU), p))
			col.get_or_add(s, []).append(tints[r.randi() % tints.size()])
	for s: String in xf:
		var mm := Visuals.multimesh(s, xf[s], col[s], "glass_amber" if s == "bottle_whiskey" else "ceramic" if s == "bottle_jug" else "glass_clear" if s in ["bottle_spirit", "bottle_round"] else "glass")
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mm)


func _add_table(pos: Vector3) -> SaloonTable:
	var t := SaloonTable.new()
	t.position = pos
	_shape(t, Vector3(1.0, 0.78, 1.0), Vector3(0, 0.39, 0))
	level.add_child(t)
	_inst("table_round", Vector3.ZERO, 0.0, t)
	for side: float in [-1.0, 1.0]:
		var yaw := side * PI / 2
		_prop("chair_saloon", Vector3(side * 0.85, 0, 0), yaw, Vector3(0.46, 0.5, 0.46), t)
		t.seats.append({"pos": pos + Vector3(side * 0.85, 0, 0), "approach": pos + Vector3(side * 1.65, 0, 0),
			"facing": yaw, "occupant": null})
	tables.append(t)
	Game.seats = seat_count()
	return t


func _build_decor() -> void:
	_inst("rug", Vector3(1.6, 0.008, -6.9))
	_prop("keg_rack", Vector3(-1.4, 0, -15.55), 0.0, Vector3(1.8, 0.7, 0.6))
	_prop("crate_v2", Vector3(-2.95, 0, -15.5), 0.15, Vector3(0.7, 0.7, 0.7))
	_inst("crate_bottles", Vector3(-2.95, 0.7, -15.5), -0.2)
	_prop("barrel_v2", Vector3(5.4, 0, -1.0), 0.4, Vector3(0.65, 0.95, 0.65))
	_prop("ice_box", Vector3(-5.5, 0, -11.6), -PI / 2, Vector3(0.8, 0.95, 0.6))
	_inst("longhorn_mount", Vector3(BACK_DOOR_X, 3.15, -15.84), PI) # over the back door
	_inst("wall_clock", Vector3(5.84, 2.0, -10.0), PI / 2)
	level.add_child(Darts.make(Vector3(5.84, Darts.BULL_HEIGHT, -12.3), PI / 2)) # real darts from the oche (owner playtest B13)
	_inst("coat_hooks", Vector3(-2.0, 1.85, -0.16), 0.0)
	# the old standing tap menu by the door gave way to the live PriceBoard on the front wall (owner playtest)
	_wall_picture("ui/decor/landscape.png", Vector3(4.0, 2.6, -15.84), PI, Vector2(1.2, 0.84))
	_wall_picture("ui/decor/poker.png", Vector3(-4.8, 2.4, -15.84), PI, Vector2(0.8, 0.8))
	_domino_table(DOMINO_TABLE)
	for g: Array in [["memory", Vector3(-4.8, 2.4, -15.35), "PROMPT_MEMORY"], ["dominoes", DOMINO_TABLE + Vector3(-0.85, 0.45, 0), "PROMPT_DOMINOES"]]: # the 3D dartboard is on the right wall
		var it := Interactable.make(Vector3(0.9, 0.9, 1.0) if g[0] == "darts" else Vector3(1.0, 0.9, 0.5), Vector3.ZERO)
		it.position = g[1]
		it.collision_layer = 8
		level.add_child(it)
		it.prompt_key = g[2]
		var kind: String = g[0]
		it.interacted.connect(func(_p: Player) -> void:
			if ui:
				Minigames.open(ui, kind))
	for i in 2:
		_wall_picture("ui/posters/wanted_%d.png" % (i + 2), Vector3(5.84, 1.85, -7.7 - i * 0.9), PI / 2, Vector2(0.6, 0.82), false)


## The serving trays on the counter (owner playtest 2026-12-13): E takes one (the taps and the bar menu then fill
## it, without limit), E with it puts it back: what is left on it returns to the shelf (house taps just pour away).
func _tray_stand(at: Vector3) -> void:
	var stand := Interactable.make(Vector3(0.4, 0.2, 0.4), Vector3(0, 0.1, 0))
	stand.name = "TrayStand"
	stand.position = at
	stand.collision_layer = 8
	level.add_child(stand)
	var m := Visuals.material(Color("b9b4a8"))
	m.metallic = 0.7
	m.roughness = 0.35
	for i in 3:
		var t := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.17
		cm.bottom_radius = 0.16
		cm.height = 0.012
		cm.radial_segments = 16
		t.mesh = cm
		t.material_override = m
		t.position = Vector3(0.01 * i, 0.008 + i * 0.014, 0)
		stand.add_child(t)
	stand.prompt_fn = func(p: Player) -> String:
		if p.held == "tray":
			return tr("PROMPT_TRAY_PUT")
		return tr("PROMPT_TRAY_TAKE") if p.held == "" else ""
	stand.interacted.connect(func(p: Player) -> void:
		if p.held == "tray":
			for id: String in p.tray.drinks:
				if not Game.DRINKS[id].infinite:
					Game.inventory[id] = Game.stock(id) + 1
			p.set_held("")
		elif p.held == "":
			p.set_held("tray")
		Game.sfx("serve", stand.global_position, -8.0))


## Owner playtest 2026-12-13: dominoes were played "against a box standing nowhere". Now a real table in the
## front-right corner: an old-timer sits on the far chair with his tiles up, the game laid out between them, the
## empty near chair is the owner's (E there opens the game).
const DOMINO_TABLE := Vector3(4.4, 0, -2.2)


func _domino_table(at: Vector3) -> void:
	var t := StaticBody3D.new()
	t.name = "DominoTable"
	t.position = at
	level.add_child(t)
	_shape(t, Vector3(1.0, 0.78, 1.0), Vector3(0, 0.39, 0))
	_inst("table_round", Vector3.ZERO, 0.0, t)
	for side: float in [-1.0, 1.0]:
		_prop("chair_saloon", Vector3(side * 0.85, 0, 0), side * PI / 2, Vector3(0.46, 0.5, 0.46), t)
	var bone := Visuals.material(Color("efe3c8"))
	var pip := Visuals.material(Color("2b2724"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1881
	for i in 7: # the line of play across the table, and the old-timer's tiles standing on edge
		var tile := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.012, 0.1)
		tile.mesh = bm
		tile.material_override = bone
		tile.position = Vector3(-0.06, 0.785, -0.24 + i * 0.075)
		tile.rotation.y = PI / 2 if i == 3 else 0.0 # a double laid across the line
		t.add_child(tile)
		var line := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.04, 0.002, 0.006)
		line.mesh = lm
		line.material_override = pip
		line.position = Vector3(0, 0.007, 0)
		tile.add_child(line)
	for i in 5:
		var up := MeshInstance3D.new()
		var um := BoxMesh.new()
		um.size = Vector3(0.012, 0.1, 0.05)
		up.mesh = um
		up.material_override = bone
		up.position = Vector3(0.3, 0.83, -0.12 + i * 0.06)
		up.rotation.z = 0.25
		t.add_child(up)
	var gus := CharacterVisual.make("miner", 4242)
	gus.name = "DominoPlayer"
	t.add_child(gus)
	gus.position = Vector3(0.85, 0, 0)
	gus.rotation.y = PI / 2 # facing the table (-X)
	gus.pose = CharacterVisual.Pose.SIT


## GPT painting in a gilt frame (or a bare poster) on a wall; `rot` turns the picture's front (-Z).
func _wall_picture(tex: String, p: Vector3, rot: float, size: Vector2, framed := true, tilt := 0.0) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = rot + PI
	root.rotate_object_local(Vector3.BACK, tilt)
	add_child(root)
	if framed:
		var f := _inst("picture_frame", Vector3.ZERO, PI, root)
		f.scale = Vector3(size.x, size.y / 0.7, 1.0)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size * (0.9 if framed else 1.0)
	q.mesh = qm
	q.material_override = Visuals.image(tex)
	q.position.z = 0.026
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(q)


# ------------------------------------------------------------ build: exterior
## Main street runs along X at z = 8. North row faces the saloon; town_* models come from
## tools/refs/convert_refs.py (front = -Z), procedural props from tools/blender.
## Positions below are design positions (the compact town), placed through Town.at().
const HALF_W := 34.0 # main street half length (fences), design x
static var PLAY_MIN := Town.at2(Vector2(-40, -24)) # walkable area (world x, z), includes the station and the church
static var PLAY_MAX := Town.at2(Vector2(54, 40))
## [model, x, interior kind] (kinds: scripts/world/interiors.gd)
const NORTH_ROW := [["town_undertaker2", -27.0, "undertaker"], ["town_bank2", -18.0, "bank"],
	["town_post_office2", -9.0, "post_office"], ["town_general_store", 1.0, "general_store"],
	["town_sheriff2", 11.0, "sheriff"], ["town_hotel2", 21.0, "hotel"]]
const SOUTH_ROW := [["town_gazette", -13.0, "offices"], ["town_barber", 13.5, "barber"]]


func _build_exterior() -> void:
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400, 1400) # past the far ranges: no edge of the world in sight
	ground.mesh = pm
	ground.material_override = Visuals.textured("sand", Color("dcb48e") if DayNight.WARM else Color("e2c79a"), 0.12)
	ground.position.y = -0.02
	add_child(ground)
	var gbody := StaticBody3D.new()
	level.add_child(gbody)
	_shape(gbody, Vector3(PLAY_MAX.x - PLAY_MIN.x + 12, 1, PLAY_MAX.y - PLAY_MIN.y + 12),
		Vector3((PLAY_MAX.x + PLAY_MIN.x) / 2, -0.5, (PLAY_MAX.y + PLAY_MIN.y) / 2))
	var street := MeshInstance3D.new()
	var sm := PlaneMesh.new()
	var street_z := Vector2(Town.wz(3.5), Town.wz(12.5)) # design street: 9 m wide at z 8
	sm.size = Vector2(Town.wx(HALF_W) * 2 + 40, street_z.y - street_z.x)
	street.mesh = sm
	street.material_override = Visuals.textured("street", Color("c99c74") if DayNight.WARM else Color("c9a878"), 0.3)
	street.position = Vector3(0, -0.012, (street_z.x + street_z.y) / 2.0)
	add_child(street)
	for b: Array in NORTH_ROW:
		_building(b[0], Town.at(Vector3(b[1], 0, 16.6)), 0.0, b[2])
	LoadingScreen.step(0.35)
	for b: Array in SOUTH_ROW:
		_building(b[0], Town.at(Vector3(b[1], 0, -2.2)), PI, b[2])
	_building("town_church2", Town.at(Vector3(46, 0, 8)), PI / 2, "church") # owner concept sheet (tools/forge/families/church.py)
	_building("town_gunsmith", Town.at(Vector3(31.7, 0, -2.2)), PI, "gunsmith") # owner concept sheet (tools/forge/families/gunsmith.py)
	_building("town_depot", Town.at(Vector3(-6, 0, 29.6)), 0.0, "station")
	_building("town_stable", Town.at(Vector3(14, 0, 30.6)), 0.0, "stable")
	_building("town_water_tower", Town.at(Vector3(4, 0, 34)), 0.0)
	LoadingScreen.step(0.5)
	_build_railway()
	_building("town_water_tower", Town.at(Vector3(25, 0, -4)), 0.0)
	_building("town_windmill", Town.at(Vector3(-24, 0, -6)), 0.4)
	_building("town_ranch_stables", Town.at(Vector3(-30, 0, -16)), PI, "ranch_stable") # faces the street and the pens
	_building("town_wagon", Town.at(Vector3(-20.5, 0, 3.0)), 0.08)
	_building("town_tent", Town.at(Vector3(28, 0, 15.5)), -0.3)
	_prop("town_campfire", Town.at(Vector3(30.5, 0, 11.5)), 0.0, Vector3.ZERO)
	for p: Vector3 in [Vector3(5.2, 0, 4.4), Vector3(-6.5, 0, 4.4)]:
		_prop("trough", Town.at(p), 0.0, Vector3(1.6, 0.6, 0.6))
	_prop("barrel", Town.at(Vector3(-6.6, 0, 1.0)), 0.3, Vector3(0.65, 0.95, 0.65))
	_prop("barrel", Town.at(Vector3(6.6, 0, 1.2)), 1.1, Vector3(0.65, 0.95, 0.65))
	for x: float in [-HALF_W, HALF_W]: # broken fences mark the street ends
		for i in 6:
			var z := lerpf(street_z.x + 0.5, street_z.y - 0.5, i / 5.0)
			_inst("town_fence_broken", Vector3(Town.wx(x), 0, z), PI / 2 + randf_range(-0.1, 0.1))
	var bounds := StaticBody3D.new()
	level.add_child(bounds)
	var size := PLAY_MAX - PLAY_MIN
	var mid := (PLAY_MAX + PLAY_MIN) / 2
	_shape(bounds, Vector3(1, 6, size.y), Vector3(PLAY_MIN.x - 0.5, 3, mid.y))
	_shape(bounds, Vector3(1, 6, size.y), Vector3(PLAY_MAX.x + 0.5, 3, mid.y))
	_shape(bounds, Vector3(size.x, 6, 1), Vector3(mid.x, 3, PLAY_MIN.y - 0.5))
	_shape(bounds, Vector3(size.x, 6, 1), Vector3(mid.x, 3, PLAY_MAX.y + 0.5))
	_build_landscape()
	_build_animals()
	if not menu_mode and not Town.compact():
		Mine.build(self) # La Mine de Dusty Spur, south-east cliff (scripts/world/mine.gd)
	if not menu_mode:
		garden = GardenYard.build(self) # the weed garden behind the saloon ("garden" upgrade, scripts/world/garden_yard.gd)
	_train = Train.new()
	_train.name = "Train"
	add_child(_train)


func _build_animals() -> void:
	var fauna := Node3D.new()
	fauna.name = "Animals"
	add_child(fauna)
	var yard := Town.rect(Rect2(28.0, 10.0, 5.0, 4.0))
	var coop := Town.rect(Rect2(-27.5, -9.5, 3.5, 3.0))
	var street := Town.rect(Rect2(-20, 4.8, 40, 6))
	var spec := [["chicken", Vector3(29.6, 0, 12.3), yard], ["chicken", Vector3(31.0, 0, 12.6), yard], ["chicken", Vector3(-25.0, 0, -8.2), coop],
		["chicken", Vector3(-26.1, 0, -7.4), coop], ["dog", Vector3(-8, 0, 6), street], ["dog", Vector3(14, 0, 8), street],
		["cat", Vector3(3.5, 0, 3.2), Town.rect(Rect2(-8, 3.4, 16, 3))], ["cat", Vector3(-30, 0, 3), Town.rect(Rect2(-31, -3, 6, 8))],
		["cow", Vector3(-30, 0, -4), Town.rect(Rect2(-31, -6, 5, 6))], ["rooster", Vector3(30.2, 0, 11.2), yard],
		["donkey", Vector3(-28.5, 0, -2.0), Town.rect(Rect2(-31, -6, 5, 6))], ["rabbit", Vector3(-28, 0, 1.5), Town.rect(Rect2(-31, -3, 6, 8))]]
	for i in spec.size():
		var a := Animal.make(spec[i][0], Town.at(spec[i][1]), spec[i][2], 77 + i)
		a.player = player
		fauna.add_child(a)
	if not menu_mode:
		Snake.populate(self, player) # desert snakes at the edges of town (scripts/world/snake.gd)


func _build_landscape() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1234
	var cactus_tint := {"CactusMaterial": Color("6e8f4e"), "CactusMaterial.001": Color("6e8f4e"),
		"CactusMaterial.003": Color("6e8f4e")}
	for p: Vector3 in [Vector3(-17, 0, -8), Vector3(16, 0, -12), Vector3(-31, 0, 18), Vector3(31, 0, -18),
			Vector3(-8, 0, -19), Vector3(9, 0, -18), Vector3(19, 0, 0)]:
		var c := _prop("town_cactus_%d" % [1, 2, 4][r.randi() % 3], Town.at(p), r.randf() * TAU, Vector3(0.5, 2.2, 0.5))
		c.scale = Vector3.ONE * r.randf_range(0.8, 1.3)
		Visuals.tint(c, cactus_tint)
	var use_forge := OS.get_environment("HTD_LEGACY_SCENERY") != "1"
	for i in 70: # outside the play area: decoration only
		var a := r.randf() * TAU
		var p := Town.at(Vector3(cos(a) * r.randf_range(42.0, 85.0), 0, sin(a) * r.randf_range(26.0, 85.0)))
		if p.x > PLAY_MIN.x - 4 and p.x < PLAY_MAX.x + 4 and p.z > PLAY_MIN.y - 4 and p.z < PLAY_MAX.y + 4:
			continue
		var cactus := r.randf() < 0.45
		var variant_id := r.randi() % 3
		var model := "town_cactus_%d" % [1, 2, 4][variant_id] if cactus else "town_rock_%d" % (1 + variant_id)
		if use_forge:
			model = "forge4/terrain_%s_%d" % ["saguaro" if cactus else "boulder", variant_id + 1]
		var n := _inst(model, p, r.randf() * TAU, self)
		n.scale = Vector3.ONE * r.randf_range(0.8, 2.2)
		if cactus and not use_forge:
			Visuals.tint(n, cactus_tint)
	if use_forge:
		_prop("forge4/terrain_signpost", Town.at(Vector3(0.6, 0, 24.2)), -0.25, Vector3(0.25, 1.65, 0.25))
		_prop("forge4/terrain_fence", Town.at(Vector3(31.5, 0, 14.8)), 0.0, Vector3(2.4, 1.12, 0.24))
		var details := Town.all([Vector3(33, 0, 17), Vector3(-31, 0, 17), Vector3(-9, 0, 23)])
		for i in details.size():
			_inst("forge4/terrain_scrub_2", details[i], i * 0.9)
			_inst("forge4/terrain_grass_1", details[i] + Vector3(0.7, 0, 0.4), i * 1.4)
	var canyons := use_forge and not Town.compact() # the compact town keeps its old scenery (before/after)
	if canyons:
		_build_canyons(r)
	var rock_tint := {}
	if DayNight.WARM and not canyons: # terracotta faces, coral tops (ART: warm look)
		for sfx: String in ["", ".001", ".002", ".003"]:
			rock_tint["DarkBrown" + sfx] = Color("b0553a")
			rock_tint["Brown" + sfx] = Color("dc8456")
	for i in (0 if canyons else 10):
		var a := i * TAU / 10 + r.randf_range(-0.15, 0.15)
		var m := _inst("town_mountain_%d" % (1 + i % 4), Vector3(cos(a), 0, sin(a)) * r.randf_range(130, 160), r.randf() * TAU, self)
		m.scale = Vector3.ONE * r.randf_range(0.9, 1.5)
		Visuals.tint(m, rock_tint)
	if DayNight.WARM and not canyons: # monumental rocks closer in, so the town sits in a canyon rather than an empty plain
		for p: Array in [[Vector3(-38, 0, -78), 0.75], [Vector3(30, 0, -92), 0.9], [Vector3(88, 0, -30), 0.8],
				[Vector3(-92, 0, 20), 0.85], [Vector3(60, 0, 95), 0.7], [Vector3(-55, 0, 100), 0.65]]:
			var m := _inst("town_mountain_%d" % (1 + int(absf(p[0].x)) % 4), Town.at(p[0]), r.randf() * TAU, self)
			m.scale = Vector3.ONE * float(p[1])
			Visuals.tint(m, rock_tint)
	for i in 8: # owner's low-poly cloud pack (tools/refs/convert_refs.py sky_cloud_*)
		var c := _inst("sky_cloud_%d" % (1 + i % 4), Vector3(r.randf_range(-240, 240), r.randf_range(120, 165), r.randf_range(-240, 240)), r.randf() * TAU, self)
		var k := r.randf_range(2.0, 2.8)
		c.scale = Vector3(k * 1.8, k * 0.35, k) # high, big and flattened into long poster bands
		Visuals.set_shadows(c, false)
		sky_clouds.append(c)


## Canyon country in three depth layers (tools/forge/families/canyon.py, scenery only, no collision):
## near hoodoos just past the town limits, red mesas / buttes / an arch framing the street ends,
## and two rings of separate far ranges hazed towards violet, with sky between the buttes (never a closed wall).
const CANYON_MID := [ # [model, world x, z, yaw, scale] around the spread town
	["canyon_arch", 138.0, 26.0, PI / 2 + 0.15, 1.15], # framed by the east street end, behind the church
	["canyon_butte", -122.0, -6.0, 0.4, 1.15], ["canyon_butte", -140.0, 44.0, 1.9, 0.9], # west street end
	["canyon_spire", -104.0, 24.0, 0.0, 1.0], ["canyon_spire", 118.0, -30.0, 2.0, 1.25],
	["canyon_mesa_long", 20.0, 128.0, 0.05, 1.35], ["canyon_mesa", -95.0, 118.0, 0.6, 1.15], # beyond the railway
	["canyon_mesa", 125.0, 112.0, 2.5, 1.05],
	["canyon_mesa_long", -25.0, -118.0, 3.1, 1.25], ["canyon_mesa", 105.0, -112.0, 0.9, 1.1], # behind the saloon
	["canyon_butte", -105.0, -92.0, 1.2, 1.05],
]
const CANYON_NEAR := [[-92.0, -40.0, 0.7], [112.0, 58.0, 0.55], [-84.0, 72.0, 0.6], [70.0, -70.0, 0.5]] ## hoodoos [x, z, scale]
## far rings [distance, how many, start angle, height scale, rock colour]: dusty rose, then pale violet behind it
const CANYON_RINGS := [[265.0, 6, 0.35, 0.8, Color("b9755e")], [430.0, 8, 0.0, 1.15, Color("a9808c")]]


func _build_canyons(r: RandomNumberGenerator) -> void:
	for c: Array in CANYON_MID:
		var m := _inst(c[0], Vector3(c[1], 0, c[2]), c[3], self)
		m.scale = Vector3.ONE * float(c[4])
	for c: Array in CANYON_NEAR:
		var s := _inst("canyon_spire", Vector3(c[0], 0, c[1]), r.randf() * TAU, self)
		s.scale = Vector3.ONE * float(c[2])
	for k in CANYON_RINGS.size():
		var ring: Array = CANYON_RINGS[k]
		var haze := {}
		for i in 6: # a faint banding is left so the cliffs still read as strata
			var key: String = ["rock_terracotta", "rock_ochre", "rock_brick", "rock_wine", "rock_cap", "rock_talus"][i]
			haze[key] = (ring[4] as Color).darkened([0.0, -0.08, 0.1, 0.2, -0.16, -0.02][i])
		for i: int in ring[1]:
			var a: float = ring[2] + i * TAU / ring[1] + r.randf_range(-0.1, 0.1)
			var d: float = ring[0] * r.randf_range(0.94, 1.1)
			var w := _inst("canyon_range_a" if (i + k) % 2 == 0 else "canyon_range_b", Vector3(cos(a) * d + 11.0, 0, sin(a) * d + 9.0), -PI / 2 - a + r.randf_range(-0.25, 0.25), self)
			w.scale = Vector3(1.1 + 0.75 * k, float(ring[3]) * r.randf_range(0.85, 1.2), 1.0)
			Visuals.set_shadows(w, false)
			Visuals.tint(w, haze)


## Building or large prop with exact (trimesh) collision; enterable when `kind` is set.
func _building(model: String, pos: Vector3, rot_y: float, kind := "") -> Building:
	var b := Building.create(model, kind)
	b.position = pos
	b.rotation.y = rot_y
	level.add_child(b)
	if kind != "":
		buildings[kind] = b
	return b


## Rails behind the station (Train.TRACK_Z): the train itself is off-screen, passengers walk in.
func _build_railway() -> void:
	var metal := Visuals.material(Color("55504a"))
	for dz: float in [-0.72, 0.72]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(PLAY_MAX.x - PLAY_MIN.x + 120, 0.12, 0.1)
		rail.mesh = rm
		rail.material_override = metal
		rail.position = Vector3((PLAY_MAX.x + PLAY_MIN.x) / 2, 0.16, Train.TRACK_Z + dz)
		add_child(rail)
	var sleepers := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := BoxMesh.new()
	sm.size = Vector3(0.28, 0.1, 2.2)
	mm.mesh = sm
	mm.instance_count = int((PLAY_MAX.x - PLAY_MIN.x + 120) / 1.4)
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(PLAY_MIN.x - 60 + i * 1.4, 0.05, Train.TRACK_Z)))
	sleepers.multimesh = mm
	sleepers.material_override = Visuals.textured("wood_dark", Color("6b4226"), 0.5)
	add_child(sleepers)


func _build_audio() -> void:
	_crowd = AudioStreamPlayer.new()
	_crowd.stream = Game.looping_stream("crowd_loop")
	_crowd.volume_db = -80.0
	_crowd.bus = "Ambience"
	add_child(_crowd)
	_crowd.play()
	var wind := AudioStreamPlayer3D.new()
	wind.stream = Game.looping_stream("wind_loop")
	wind.position = Town.at(Vector3(0, 2, 10))
	wind.unit_size = 14.0
	wind.volume_db = -23.0
	wind.bus = "Ambience"
	add_child(wind)
	wind.play()
	_music = AudioStreamPlayer3D.new()
	_music.stream = Game.looping_stream("piano_loop")
	_music.unit_size = 10.0
	_music.volume_db = -12.0
	_music.bus = "Music"
	_music.position = Vector3(4, 1.2, -15)
	add_child(_music)


# ------------------------------------------------------------ upgrades & quality
## Builds the nodes of every placed piece. Solid pieces get a collider so the navmesh goes around them.
var _shown_ids := {}       ## placed ids already on screen (new ones get the placement pop)
var _layout_shown := false


func _refresh_layout() -> void:
	if _layout_root:
		_layout_root.queue_free()
	_layout_root = Node3D.new()
	_layout_root.name = "Layout"
	level.add_child(_layout_root)
	var first := _shown_ids.is_empty() and not _layout_shown
	var shown := {}
	for e: Dictionary in Game.placed:
		shown[int(e.id)] = true
		var item: Array = Furniture.ITEMS[e.item]
		var body := StaticBody3D.new()
		body.position = Vector3(e.x, e.y, e.z)
		body.rotation.y = e.rot
		_layout_root.add_child(body)
		var model := _inst(item[1], Vector3.ZERO, 0.0, body)
		Furniture.apply_variant(model, int(e.mat))
		if not first and not _shown_ids.has(int(e.id)): # a piece just placed settles in with a small pop
			model.scale = Vector3(0.88, 0.8, 0.88)
			model.create_tween().tween_property(model, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if item[7]:
			var size: Vector3 = item[6]
			_shape(body, size, Vector3(0, size.y / 2, 0))
		else:
			body.collision_layer = 0
	_shown_ids = shown
	_layout_shown = true


## The player's horse (Horse) and the two rails where it can be hitched or fetched with a whistle.
func _add_horse() -> void:
	horse = Horse.new()
	horse.world = self
	add_child(horse)
	horse.place_from_save()
	for id: String in ["saloon", "stable"]:
		var t := horse.hitch(id)
		var post := Interactable.make(Vector3(2.4, 1.6, 1.6), Vector3(0, 0.8, 0))
		post.name = "Hitch_" + id
		post.collision_layer = 8
		add_child(post)
		post.global_position = t[0] + Vector3(-sin(t[1]), 0, -cos(t[1])) * 1.4 # at the rail, in front of the horse
		post.prompt_fn = func(p: Node) -> String:
			if not p is Player:
				return ""
			if (p as Player).mount:
				return tr("PROMPT_HITCH")
			return tr("PROMPT_WHISTLE") if horse.rider == null and horse.parked_at() != id else ""
		post.interacted.connect(func(p: Node) -> void:
			var pl := p as Player
			if pl.mount:
				pl.dismount(id)
			elif horse.rider == null:
				horse.park(id)
				Game.sfx("horse_snort", horse.global_position, -4.0)
				Game.notify_minor(tr("NOTE_HORSE_COMES")))


## Free play: builds the town growth steps reached so far (Story.town_growth), then rebakes once.
func sync_growth() -> void:
	if menu_mode or sim == null:
		return
	var s := Story.town_growth(Game.day, Game.story)
	if growth == null:
		if s <= 0:
			return
		growth = TownGrowth.new(self)
		level.add_child(growth)
	if s > growth.step:
		growth.grow_to(s)
		rebake()


## Rebuilds the navmesh and waits until the navigation server has the new map.
func rebake() -> void:
	level.bake_navigation_mesh(false)
	await get_tree().physics_frame
	await get_tree().physics_frame


## How many seats a customer entering from the west gate can still reach.
func reachable_seats() -> int:
	var map := level.get_navigation_map()
	var n := 0
	for t in tables:
		for seat: Dictionary in t.seats:
			var path := NavigationServer3D.map_get_path(map, SPAWNS[0], seat.approach, true)
			if path.size() > 0 and path[path.size() - 1].distance_to(seat.approach) < 0.7:
				n += 1
	return n


func _apply_upgrades(rebake: bool) -> void:
	if _layout_root == null:
		Game.layout_changed.connect(_refresh_layout)
		build = BuildMode.new()
		build.world = self
		add_child(build)
	_refresh_layout()
	var changed := false
	var want := table_target()
	while tables.size() < want:
		_add_table(TABLE_SLOTS[tables.size()])
		changed = true
	var has_tobacco := Game.upgrade_level("tobacco") > 0 # the boxes on the bar come with the upgrade
	for id: String in TOBACCO:
		var box := level.get_node_or_null("Tobacco_" + id) as Interactable
		if box:
			box.visible = has_tobacco
			box.collision_layer = 8 if has_tobacco else 0
	var has_piano := Game.upgrade_level("piano") > 0
	_piano.visible = has_piano
	_piano.process_mode = Node.PROCESS_MODE_INHERIT if has_piano else Node.PROCESS_MODE_DISABLED
	if _music and has_piano != _music.playing:
		_music.playing = has_piano
	if Game.upgrade_level("lanterns") > 0 and _bonus_lights.is_empty():
		for p: Vector3 in [Vector3(3.8, 3.0, -2.4), Vector3(-1.2, 3.0, -11.0)]: # under the upper floors
			_bonus_lights.append(_hanging_lantern(p))
		if day_night:
			day_night.scale_base(1.2)
		else:
			for l in lights:
				l.light_energy *= 1.2
		_apply_quality()
	if _saloon_label:
		var gold := Game.upgrade_level("gold_sign") > 0
		_saloon_label.modulate = Color("d99a1e") if gold else Color("3b2416")
		_saloon_label.outline_modulate = Color("3b2416") if gold else Color("e8d8b4")
	if changed and rebake:
		level.bake_navigation_mesh(false)


func _apply_quality() -> void:
	var q := Settings.quality
	# Low keeps a cheap sun shadow (one orthogonal map, 30 m) so the saloon is not flat (V0.8 lot K).
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = [30.0, 70.0, 90.0, 150.0][q] # Ultra: the whole street casts shadows
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][q], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW,
		RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	Visuals.set_detail(q >= 3) # grain and relief on walls, floors and cliffs
	if _ground_detail:
		_ground_detail.apply_quality()
	env.ssao_enabled = q >= 2
	env.ssao_radius = 1.4 if q >= 3 else 1.0
	env.ssao_intensity = 2.6 if q >= 3 else 2.0
	env.ssil_enabled = q >= 3 # light bounces off the sunlit dirt onto the walls
	env.ssil_intensity = 0.7
	env.glow_enabled = q >= 3 # bloom only on ultra: it is subtle (see docs/GRAPHICS.md)
	env.fog_enabled = true
	for i in lights.size():
		lights[i].shadow_enabled = q >= 2 and i < (5 if q >= 3 else 2)
