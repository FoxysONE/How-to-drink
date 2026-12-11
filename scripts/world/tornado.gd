class_name Tornado
extends Node
## The tornado (GDD 4.2), started by StoryDirector when Game.event == "tornado". PREP: the sky turns green, the
## funnel grows on the western plain and a countdown runs (HUD checklist): nail the shutters (E x3 per window),
## bring the street barrels in, tie up Bessie. PASSAGE: the funnel crosses the main street, the camera shakes,
## whatever was left outside spins up into it; seated customers keep drinking ("It's not mine"). AFTER: damage and
## debris through Game.tornado_passed (StoryDirector shows them), Amos arrives late, the sky clears.

enum Step { PREP, PASSAGE, AFTER }
const STREET_Z := 8.0
const PREP_X := -64.0 ## the funnel waits on the western plain during the prep
const TO_X := 80.0
const REACH_X := 7.0 ## anything loose this close to the funnel (along the street) takes off
## Shutters, nailed from outside: [centre on the outer face, yaw (planks along local x)]
const WINDOWS := [[Vector3(-4.0, 1.75, 0.2), 0.0], [Vector3(4.0, 1.75, 0.2), 0.0],
	[Vector3(-6.2, 1.75, -1.8), PI / 2.0], [Vector3(6.2, 1.75, -2.2), PI / 2.0]]
const BARRELS := [Vector3(-2.8, 0, 5.4), Vector3(2.6, 0, 6.2), Vector3(-0.6, 0, 7.6)]
const BARRELS_IN := [Vector3(-5.3, 0, -0.9), Vector3(-5.3, 0, -1.8), Vector3(-4.5, 0, -1.2)] ## by the front-left window
const BESSIE_AT := Vector3(-8.8, 0, 5.6) ## by the west trough
## Street clutter that flies: [model, position, yaw]. The post box goes too, "whole" (GDD 4.2).
const CLUTTER := [["plank_stack", Vector3(9.0, 0, 12.0), 0.3], ["hay_bale", Vector3(-13.0, 0, 11.8), 1.2],
	["mail_cabinet", Vector3(-9.6, 0, 12.4), PI]]
const SILAS_BARREL := Vector3(6.6, 1.2, 1.2) ## the saloon's east street barrel (the barber's hiding place)

var world: SaloonWorld
var step := Step.PREP
var time_left := Story.TORNADO_PREP
var pass_t := 0.0
var nails: Array[int] = [0, 0, 0, 0] ## hammer blows per window
var barrels_in := 0
var bessie_tied := false
var bessie: Animal
var funnel: Node3D
var _barrels: Array[Node3D] = []
var _flyers: Array[Node3D] = [] ## loose things the funnel can take
var _props: Array[Node] = [] ## everything this tornado added to the world
var _gusts: AudioStreamPlayer
var _shutters: Array[Node3D] = []
var _silas: Label3D
var _said := false


func start(cinematic: bool) -> void:
	for i in WINDOWS.size():
		_spawn_window(i)
	for i in BARRELS.size():
		var b := _model("barrel", BARRELS[i], 0.4 * i)
		var it := _interactable(b, Vector3(0.9, 1.2, 0.9), Vector3(0, 0.6, 0))
		it.prompt_fn = func(_p: Node) -> String: return tr("PROMPT_BARREL_IN") if step == Step.PREP and _flyers.has(b) else ""
		it.interacted.connect(func(_p: Node) -> void: bring_in(b))
		_barrels.append(b)
		_flyers.append(b)
	for c: Array in CLUTTER:
		_flyers.append(_model(c[0], c[1], c[2]))
	if world.story.bessie: # her encore spot can wait: Bessie is in the street today
		world.story.bessie.queue_free()
		world.story.bessie = null
	bessie = Animal.make("cow", BESSIE_AT, Rect2(BESSIE_AT.x - 1.5, BESSIE_AT.z - 0.6, 3.0, 1.6), 1883)
	bessie.name = "BessieTornado"
	bessie.player = world.player
	world.add_child(bessie)
	_props.append(bessie)
	StoryDirector._label3d(tr("BESSIE_NAME"), bessie, 2.0).modulate = UITheme.GOLD
	bessie.lassoed.connect(tie_bessie)
	_flyers.append(bessie)
	_silas = StoryDirector._label3d(tr("SILAS_BARREL"), _anchor(SILAS_BARREL), 0.0)
	_build_funnel()
	_gusts = AudioStreamPlayer.new()
	_gusts.stream = Game.looping_stream("wind_gust")
	_gusts.bus = "Ambience"
	_gusts.volume_db = -40.0
	add_child(_gusts)
	_gusts.play()
	_storm(0.65, 6.0)
	Game.notify(tr("NOTE_TORNADO_PREP") % int(Story.TORNADO_PREP))
	Game.sfx("wind_gust", null, -2.0)
	if cinematic:
		_opening()


## Pull back to the street: the funnel on the horizon, "TORNADO!", the three tasks.
func _opening() -> void:
	var cs := Cutscene.new(world)
	world.add_child(cs)
	cs.bars(true, 0.3)
	cs._fade.color.a = 0.0
	cs.shot(Vector3(-14, 1.8, 9.5), Vector3(PREP_X, 9, STREET_Z), 3.6, Vector3(-18, 2.4, 8.5), Vector3(PREP_X, 12, STREET_Z))
	cs.shout(tr("TORNADO_SHOUT"), UITheme.BRICK)
	await cs.wait(2.0)
	cs.big.modulate.a = 0.0
	cs.say(tr("TORNADO_HINT"))
	await cs.wait(3.4)
	cs.bars(false, 0.01)
	cs.finish_with_fade()


# ------------------------------------------------------------------ preparation
func _spawn_window(i: int) -> void:
	var w := Node3D.new()
	w.name = "Shutter%d" % i
	world.add_child(w)
	w.global_position = WINDOWS[i][0]
	w.rotation.y = WINDOWS[i][1]
	_props.append(w)
	_shutters.append(w)
	var it := _interactable(w, Vector3(1.7, 1.9, 1.0), Vector3.ZERO)
	it.prompt_fn = func(_p: Node) -> String:
		return tr("PROMPT_NAIL") % [nails[i] + 1, Story.TORNADO_NAILS] if step == Step.PREP and nails[i] < Story.TORNADO_NAILS else ""
	it.interacted.connect(func(_p: Node) -> void: nail(i))


## One hammer blow: one more plank across window `i`; TORNADO_NAILS blows = nailed.
func nail(i: int) -> void:
	if step != Step.PREP or nails[i] >= Story.TORNADO_NAILS:
		return
	nails[i] += 1
	var w := _shutters[i]
	var plank := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(1.75, 0.2, 0.05)
	plank.mesh = box
	plank.material_override = Visuals.material(Color("8a6646"))
	plank.position = Vector3(0, 0.55 - 0.55 * (nails[i] - 1), 0)
	plank.rotation.z = [0.14, -0.1, 0.07][nails[i] - 1]
	w.add_child(plank)
	plank.scale = Vector3(0.6, 1, 1)
	plank.create_tween().tween_property(plank, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Game.sfx("thud", w.global_position)
	if nails[i] == Story.TORNADO_NAILS:
		FX.burst(get_tree(), "sparkle", w.global_position)
		Game.sfx("success", null, -6.0)
		Game.notify(tr("NOTE_SHUTTER") % [windows_nailed(), WINDOWS.size()])


func bring_in(b: Node3D) -> void:
	if step != Step.PREP or not _flyers.has(b):
		return
	_flyers.erase(b)
	var to: Vector3 = BARRELS_IN[barrels_in]
	barrels_in += 1
	var tw := b.create_tween()
	tw.tween_property(b, "global_position", world.exit_point(), 0.5)
	tw.tween_property(b, "global_position", to, 0.7)
	tw.parallel().tween_property(b, "rotation:y", b.rotation.y + TAU, 0.7)
	Game.sfx("thud", b.global_position, -4.0)
	Game.notify(tr("NOTE_BARREL_IN") % [barrels_in, BARRELS.size()])
	if barrels_in == BARRELS.size():
		Game.sfx("success", null, -6.0)


func tie_bessie() -> void:
	if bessie_tied or step != Step.PREP:
		return
	bessie_tied = true
	_flyers.erase(bessie)
	bessie.area = Rect2(bessie.global_position.x, bessie.global_position.z, 0.01, 0.01) # stays put
	StoryDirector._label3d(tr("BESSIE_TIED_TAG"), bessie, 2.35).modulate = UITheme.SAGE
	Game.notify(tr("NOTE_BESSIE_TIED"))
	Game.sfx("success", null, -6.0)


func windows_nailed() -> int:
	return nails.filter(func(n: int) -> bool: return n >= Story.TORNADO_NAILS).size()


## HUD countdown and checklist (GameUI shows it in place of the event line), ASCII markers only.
func hud_text() -> String:
	match step:
		Step.PREP:
			var t := ceili(maxf(time_left, 0.0))
			var lines := [tr("TORNADO_HUD_PREP") % ("%d:%02d" % [t / 60, t % 60]),
				_task(windows_nailed() == WINDOWS.size(), tr("TORNADO_TASK_SHUTTERS") % [windows_nailed(), WINDOWS.size()]),
				_task(barrels_in == BARRELS.size(), tr("TORNADO_TASK_BARRELS") % [barrels_in, BARRELS.size()]),
				_task(bessie_tied, tr("TORNADO_TASK_BESSIE"))]
			return "\n".join(lines)
		Step.PASSAGE:
			return tr("TORNADO_HUD_PASS")
	return ""


static func _task(done: bool, text: String) -> String:
	return ("[x] " if done else "[ ] ") + text


# ------------------------------------------------------------------ the funnel
func _build_funnel() -> void:
	funnel = Node3D.new()
	funnel.name = "Funnel"
	world.add_child(funnel)
	funnel.global_position = Vector3(PREP_X, 0, STREET_Z)
	funnel.scale = Vector3.ONE * 0.35
	_props.append(funnel)
	var shader: Shader = load("res://assets/shaders/tornado.gdshader")
	# outer veil, inner darker core (spins faster): two draw calls, no particles needed for the body
	for layer: Array in [[8.0, 1.1, 28.0, 1.4, Color("8e8a62"), 0.75], [5.2, 0.55, 26.0, 2.6, Color("5c6048"), 0.9]]:
		var mi := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = layer[0]
		cyl.bottom_radius = layer[1]
		cyl.height = layer[2]
		cyl.radial_segments = 28
		cyl.rings = 8
		cyl.cap_top = false
		cyl.cap_bottom = false
		mi.mesh = cyl
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter("spin", layer[3])
		m.set_shader_parameter("dust_color", layer[4])
		m.set_shader_parameter("opacity", layer[5])
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = layer[2] / 2.0
		funnel.add_child(mi)
	if DisplayServer.get_name() != "headless": # one dust skirt at the foot (FX pattern, capped by quality)
		var skirt := FX.emitter("dust", true)
		skirt.amount = maxi(4, roundi(16 * FX._scale()))
		skirt.lifetime = 1.6
		skirt.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		skirt.emission_sphere_radius = 2.5
		skirt.scale_amount_min = 2.0
		skirt.scale_amount_max = 3.5
		skirt.position.y = 0.6
		funnel.add_child(skirt)
		skirt.emitting = true
	var roar := AudioStreamPlayer3D.new()
	roar.stream = Game.looping_stream("wind_loop")
	roar.unit_size = 22.0
	roar.volume_db = 4.0
	roar.bus = "Ambience"
	roar.position.y = 3.0
	funnel.add_child(roar)
	roar.play()


func _process(delta: float) -> void:
	if funnel:
		funnel.rotation.y += delta * 2.5
		funnel.rotation.z = sin(Time.get_ticks_msec() * 0.0011) * 0.07
	match step:
		Step.PREP:
			if not Game.ui_blocking: # the countdown waits during menus and cutscenes
				time_left -= delta
			funnel.scale = Vector3.ONE * lerpf(1.0, 0.35, clampf(time_left / Story.TORNADO_PREP, 0.0, 1.0))
			funnel.global_position.x = PREP_X + sin(Time.get_ticks_msec() * 0.0004) * 2.0
			_gusts.volume_db = lerpf(_gusts.volume_db, -14.0, delta * 0.5)
			if time_left <= 0.0:
				start_passage()
		Step.PASSAGE:
			pass_t += delta
			var k := clampf(pass_t / Story.TORNADO_PASS, 0.0, 1.0)
			funnel.global_position = Vector3(lerpf(PREP_X, TO_X, k), 0, STREET_Z + sin(pass_t * 0.7) * 2.5)
			_gusts.volume_db = lerpf(_gusts.volume_db, -4.0, delta)
			for f: Node3D in _flyers.duplicate():
				if is_instance_valid(f) and absf(f.global_position.x - funnel.global_position.x) < REACH_X:
					launch(f)
			if not _said and funnel.global_position.x > -4.0:
				_said = true
				_not_mine()
			_shake(0.02 + 0.16 * clampf(1.0 - _player_distance() / 45.0, 0.0, 1.0))
			if pass_t >= Story.TORNADO_PASS:
				_finish()


func start_passage() -> void:
	if step != Step.PREP:
		return
	step = Step.PASSAGE
	pass_t = 0.0
	funnel.scale = Vector3.ONE
	_storm(1.0, 3.0)
	if world.sim:
		world.sim.hide_all(true)
	Game.notify(tr("NOTE_TORNADO_PASS"))
	Game.sfx("wind_gust")


## Spins `f` up into the funnel and away (it is gone: StoryDirector's debris lands later).
func launch(f: Node3D) -> void:
	if not _flyers.has(f):
		return
	_flyers.erase(f)
	f.process_mode = Node.PROCESS_MODE_DISABLED # Bessie stops grazing mid-air
	var start := f.global_position
	var top := funnel.global_position + Vector3(12.0, 20.0, 0.0)
	var tw := create_tween() # f is disabled: its own tweens would not run
	tw.tween_method(_spiral.bind(f, start, top), 0.0, 1.0, 2.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(f, "scale", Vector3.ONE * 0.01, 0.6)
	tw.tween_callback(f.hide)
	Game.sfx("whoosh", start)
	if f == bessie:
		Game.sfx("cow_moo", start)


static func _spiral(t: float, f: Node3D, a: Vector3, b: Vector3) -> void:
	var r := 3.5 * sin(t * PI)
	f.global_position = a.lerp(b, t) + Vector3(cos(t * 4.0 * PI) * r, 0, sin(t * 4.0 * PI) * r)
	f.rotation = Vector3(t * 9.0, t * 14.0, t * 5.0)


## "It's not mine": a seated customer, perfectly calm, while the street flies past (tornado-only line).
func _not_mine() -> void:
	for c: Node in world.customers.get_children():
		if c is Customer and c.seat >= 0 and c.state in [Customer.State.ORDERING, Customer.State.CONSUMING]:
			var l := StoryDirector._label3d(tr("TORNADO_NOT_MINE"), c, 2.4)
			l.modulate = UITheme.CREAM
			get_tree().create_timer(6.0).timeout.connect(l.queue_free)
			return
	Game.notify(tr("NOTE_NOT_MINE"))


func _shake(amp: float) -> void:
	var cam := world.player.camera if world.player else null
	if cam:
		cam.h_offset = randf_range(-amp, amp)
		cam.v_offset = randf_range(-amp, amp)


func _player_distance() -> float:
	return world.player.global_position.distance_to(funnel.global_position) if world.player else 99.0


# ------------------------------------------------------------------ aftermath
func _finish() -> void:
	step = Step.AFTER
	_shake(0.0)
	_silas.text = tr("SILAS_OUT") # he climbs out of his barrel
	Game.tornado_passed(WINDOWS.size() - windows_nailed(), BARRELS.size() - barrels_in, bessie_tied)
	world.story.sync_broken()
	world.story.sync_debris(true)
	funnel.hide()
	_storm(0.0, 12.0)
	create_tween().tween_property(_gusts, "volume_db", -60.0, 10.0)
	var amos := CharacterVisual.make("sheriff", int(Residents.get_data("amos").seed))
	world.add_child(amos)
	_props.append(amos)
	amos.global_position = world.exit_point() + Vector3(2.5, 0, 1.5)
	amos.pose = CharacterVisual.Pose.TALK
	StoryDirector._label3d(Game.amos_excuse() + "\n" + tr("TORNADO_AMOS"), amos, 2.3)
	get_tree().create_timer(9.0).timeout.connect(amos.queue_free)
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if world.sim:
			world.sim.hide_all(false))


func _storm(to: float, sec: float) -> void:
	if world.day_night:
		create_tween().tween_property(world.day_night, "storm", to, sec)


# ------------------------------------------------------------------ helpers
func _model(model: String, pos: Vector3, yaw: float) -> Node3D:
	var n: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
	Visuals.texture(n)
	world.add_child(n)
	n.global_position = pos
	n.rotation.y = yaw
	_props.append(n)
	return n


func _anchor(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	world.add_child(n)
	n.global_position = pos
	_props.append(n)
	return n


static func _interactable(parent: Node3D, size: Vector3, offset: Vector3) -> Interactable:
	var it := Interactable.make(size, offset)
	it.collision_layer = 8 # interact-only
	parent.add_child(it)
	return it


func _exit_tree() -> void:
	if world == null:
		return
	if world.day_night:
		world.day_night.storm = 0.0
	_shake(0.0)
	if world.sim and world.sim.hiding:
		world.sim.hide_all(false)
	for n in _props:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
