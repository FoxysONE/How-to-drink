class_name Tornado
extends Node
## The tornado (GDD 4.2), started by StoryDirector when Game.event == "tornado". PREP: the sky turns green, the
## funnel grows on the western plain and a countdown runs (HUD checklist): nail the shutters (E x3 per window),
## bring the street barrels in, tie up Bessie. PASSAGE: the funnel crosses the main street, the camera shakes,
## whatever was left outside spins up into it; seated customers keep drinking ("It's not mine"). AFTER: damage and
## debris through Game.tornado_passed (StoryDirector shows them), Amos arrives late, the sky clears.
## The look (funnel, cloud, dust, debris particles, lightning) is TornadoFX; this script drives its intensity, the
## shake, gusts, rattling doors and lamps, and the props that get sucked in.

enum Step { PREP, PASSAGE, AFTER }
static var STREET_Z := Town.wz(8.0)
static var PREP_X := Town.wx(-64.0) ## the funnel waits on the western plain during the prep
static var TO_X := Town.wx(80.0)
const REACH_X := 7.0 ## anything loose this close to the funnel (along the street) takes off
## Shutters, nailed from outside: [centre on the outer face, yaw (planks along local x)]
const WINDOWS := [[Vector3(-4.0, 1.75, 0.2), 0.0], [Vector3(4.0, 1.75, 0.2), 0.0],
	[Vector3(-6.2, 1.75, -1.8), PI / 2.0], [Vector3(6.2, 1.75, -2.2), PI / 2.0]]
static var BARRELS: Array = Town.all([Vector3(-2.8, 0, 5.4), Vector3(2.6, 0, 6.2), Vector3(-0.6, 0, 7.6)])
const BARRELS_IN := [Vector3(-5.3, 0, -0.9), Vector3(-5.3, 0, -1.8), Vector3(-4.5, 0, -1.2)] ## by the front-left window
static var BESSIE_AT := Town.at(Vector3(-8.8, 0, 5.6)) ## by the west trough
## Street clutter that flies: [model, position, yaw]. The post box goes too, "whole" (GDD 4.2), and two chickens.
## Design positions.
const CLUTTER := [["plank_stack", Vector3(9.0, 0, 12.0), 0.3], ["hay_bale", Vector3(-13.0, 0, 11.8), 1.2],
	["mail_cabinet", Vector3(-9.6, 0, 12.4), PI], ["crate", Vector3(-17.0, 0, 5.2), 0.4], ["crate_v2", Vector3(14.5, 0, 11.6), 1.0],
	["chair", Vector3(-6.5, 0, 6.3), 2.1], ["chair", Vector3(12.0, 0, 5.4), 0.6], ["hay_bale", Vector3(20.0, 0, 12.2), 0.2],
	["menu_board", Vector3(-11.5, 0, 5.0), 0.5], ["wagon_wheel", Vector3(-22.0, 0, 11.0), 1.4], ["tumbleweed", Vector3(-27.0, 0, 7.5), 0.0],
	["tumbleweed", Vector3(17.0, 0, 8.6), 0.0], ["chicken", Vector3(-15.5, 0, 9.6), 2.0], ["chicken", Vector3(5.5, 0, 11.4), 4.0],
	["barrel_small", Vector3(24.0, 0, 5.6), 0.0]]
const FLIGHT := 3.4 ## seconds from the ground to the far side of the funnel
const RELEASE := 0.68 ## share of the flight spent spiralling up before it is flung out
const OPEN_GRACE := 25.0 ## doors open, nobody seated yet: the funnel still waits this long for an audience
const WAIT_MAX := 120.0 ## past the countdown, the funnel never waits longer than this
const SLOWMO := 0.35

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
var _said := false
var fx: TornadoFX
var _rumble: AudioStreamPlayer
var _waited := 0.0 ## seconds past the countdown (waiting for customers or open doors)
var _open_for := 0.0
var _gust_t := 2.0
var _bolt_t := 6.0
var _kick := 0.0 ## gust impulse on the shake, decays
var _slowmo := false
var _slowmo_done := false
var _doors: Array[SwingDoor] = []
var _lamps: Array[Node] = []
var _t := 0.0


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
		_flyers.append(_model(c[0], Town.at(c[1]), c[2]))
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
	cs.shot(Town.at(Vector3(-14, 1.8, 9.5)), Vector3(PREP_X, 9, STREET_Z), 3.6, Town.at(Vector3(-18, 2.4, 8.5)), Vector3(PREP_X, 12, STREET_Z))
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
	_solid(b) # inside it is furniture: the player bumps into it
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


static func _solid(b: Node3D) -> void:
	var body := StaticBody3D.new()
	body.name = "Solid"
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.4
	cyl.height = 1.1
	cs.shape = cyl
	cs.position.y = 0.55
	body.add_child(cs)
	b.add_child(body)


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
			var lines := [tr("TORNADO_HUD_PREP") % ("%d:%02d" % [t / 60, t % 60]) if time_left > 0.0 else tr("TORNADO_HUD_WAIT"),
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
	fx = TornadoFX.new()
	fx.name = "Funnel"
	funnel = fx
	world.add_child(funnel)
	funnel.global_position = Vector3(PREP_X, 0, STREET_Z)
	funnel.scale = Vector3.ONE * 0.35
	_props.append(funnel)
	var roar := AudioStreamPlayer3D.new()
	roar.stream = Game.looping_stream("wind_loop")
	roar.unit_size = 22.0
	roar.volume_db = 4.0
	roar.bus = "Ambience"
	roar.position.y = 3.0
	funnel.add_child(roar)
	roar.play()
	_rumble = AudioStreamPlayer.new() # the same wind, an octave and more down: a low rumble that swells
	_rumble.stream = Game.looping_stream("wind_loop")
	_rumble.pitch_scale = 0.42
	_rumble.bus = "Ambience"
	_rumble.volume_db = -40.0
	add_child(_rumble)
	_rumble.play()
	for n: Node in get_tree().get_nodes_in_group("street_lamp"):
		_lamps.append(n)
	for n: Node in world.find_children("*", "Node3D", true, false):
		if n is SwingDoor:
			_doors.append(n)


## The funnel waits for an audience: someone seated (the "It's not mine" gag), the doors open for a while,
## or WAIT_MAX past the countdown at the latest.
static func passage_ready(seated: int, open_for: float, waited: float) -> bool:
	return seated > 0 or open_for >= OPEN_GRACE or waited >= WAIT_MAX


func _seated() -> int:
	var n := 0
	for c: Node in world.customers.get_children():
		if c is Customer and c.seat >= 0:
			n += 1
	return n


func _process(delta: float) -> void:
	_t += delta
	match step:
		Step.PREP:
			if not Game.ui_blocking: # the countdown waits during menus and cutscenes
				time_left -= delta
			var prep_k := clampf(1.0 - time_left / Story.TORNADO_PREP, 0.0, 1.0)
			funnel.scale = Vector3.ONE * lerpf(0.35, 1.0, prep_k)
			funnel.global_position.x = PREP_X + sin(_t * 0.4) * 2.0
			fx.intensity = 0.2 + 0.35 * prep_k
			_gusts.volume_db = lerpf(_gusts.volume_db, -14.0, delta * 0.5)
			if time_left <= 0.0:
				_waited += delta
				if Game.phase != Game.Phase.PREP:
					_open_for += delta
				if passage_ready(_seated(), _open_for, _waited):
					start_passage()
		Step.PASSAGE:
			pass_t += delta
			var k := clampf(pass_t / Story.TORNADO_PASS, 0.0, 1.0)
			funnel.global_position = Vector3(lerpf(PREP_X, TO_X, k), 0, STREET_Z + sin(pass_t * 0.7) * 2.5)
			_gusts.volume_db = lerpf(_gusts.volume_db, -4.0, delta)
			var prox := clampf(1.0 - _player_distance() / 50.0, 0.0, 1.0)
			fx.intensity = maxf(0.55, prox)
			for i in range(_flyers.size() - 1, -1, -1):
				var f := _flyers[i]
				if not is_instance_valid(f):
					continue
				var dx := absf(f.global_position.x - funnel.global_position.x)
				if dx < REACH_X:
					launch(f)
				elif dx < 26.0: # it rattles and leans before it goes
					var w := (1.0 - dx / 26.0) * 0.14
					f.rotation.x = sin(_t * 21.0 + i) * w
					f.rotation.z = cos(_t * 17.0 + i * 1.3) * w
			if not _said and funnel.global_position.x > -4.0:
				_said = true
				_not_mine()
			if not _slowmo_done and funnel.global_position.x > -1.0:
				_slowmo_done = true
				if prox > 0.4 and DisplayServer.get_name() != "headless":
					_slow_beat()
			_kick = maxf(0.0, _kick - delta * 2.5)
			var amp := Settings.motion * (0.01 + 0.2 * prox * prox + 0.07 * _kick)
			_shake(amp)
			_rattle(prox)
			if pass_t >= Story.TORNADO_PASS:
				_finish()
	if step != Step.AFTER and fx:
		_dynamics(delta)


## Gust bursts (doors bang, the shake kicks), lightning in the cloud, the rumble and the street dust sheet.
func _dynamics(delta: float) -> void:
	var k := fx.intensity
	_rumble.volume_db = lerpf(_rumble.volume_db, -34.0 + 30.0 * k, delta)
	_gust_t -= delta
	if _gust_t <= 0.0:
		_gust_t = randf_range(1.6, 3.6) / (0.4 + k)
		if step == Step.PASSAGE:
			_kick = 1.0
			Game.sfx("wind_gust", null, -10.0 + 8.0 * k)
			for d in _doors:
				if is_instance_valid(d):
					d.bang(randf_range(-7.0, 7.0) * k)
	_bolt_t -= delta
	if _bolt_t <= 0.0:
		_bolt_t = randf_range(3.0, 7.0) if step == Step.PASSAGE else randf_range(6.0, 11.0)
		if k > 0.35 and DisplayServer.get_name() != "headless":
			fx.strike(world)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var c := cam.global_position
		fx.update_sheet(c, Furniture.ROOM.grow(0.6).has_point(Vector2(c.x, c.z)) and c.y < 3.0)


## Street lamps sway on their posts and the nailed planks shiver; stronger as the funnel gets close.
func _rattle(prox: float) -> void:
	var w := 0.015 + 0.05 * prox
	for i in _lamps.size():
		var l := _lamps[i] as Node3D
		if is_instance_valid(l):
			l.rotation.x = sin(_t * 3.1 + i) * w
			l.rotation.z = cos(_t * 2.6 + i * 1.7) * w
	for s in _shutters:
		for c: Node in s.get_children():
			if c is MeshInstance3D:
				c.rotation.y = sin(_t * 31.0 + c.position.y * 9.0) * 0.02 * (0.3 + prox)


## A short slow-motion beat as the funnel crosses the saloon (real time, the tree keeps running).
func _slow_beat() -> void:
	_slowmo = true
	Engine.time_scale = SLOWMO
	get_tree().create_timer(1.1, true, false, true).timeout.connect(func() -> void:
		if _slowmo:
			_slowmo = false
			Engine.time_scale = 1.0)


func start_passage() -> void:
	if step != Step.PREP:
		return
	step = Step.PASSAGE
	pass_t = 0.0
	funnel.scale = Vector3.ONE
	_storm(1.0, 3.0)
	if world.sim:
		world.sim.hide_all(true)
	if world.ui and world.ui.has_method("clear_notes"):
		world.ui.clear_notes() # the prep reminders are stale now
	Game.notify(tr("NOTE_TORNADO_PASS"))
	Game.notify(tr("SILAS_BARREL"))
	Game.sfx("wind_gust")


## Sucks `f` into the funnel: it spirals up around the (moving, swaying) column, tumbling, then is flung out on
## an arc and gone (StoryDirector's debris lands later).
func launch(f: Node3D) -> void:
	if not _flyers.has(f):
		return
	_flyers.erase(f)
	f.process_mode = Node.PROCESS_MODE_DISABLED # Bessie stops grazing mid-air
	var start := f.global_position
	var rel := start - funnel.global_position
	var tw := create_tween() # f is disabled: its own tweens would not run
	tw.tween_method(_fly.bind(f, start, atan2(rel.z, rel.x), Vector2(rel.x, rel.z).length(), randf_range(0.8, 1.25), f.scale),
		0.0, 1.0, FLIGHT)
	tw.tween_callback(f.hide)
	Game.sfx("whoosh", start)
	if f == bessie:
		Game.sfx("cow_moo", start)
	elif f.scene_file_path.ends_with("chicken.glb"):
		Game.sfx("chicken_cluck", start)


func _fly(t: float, f: Node3D, start: Vector3, a0: float, r0: float, k: float, s0: Vector3) -> void:
	if not is_instance_valid(f) or funnel == null:
		return
	var u := minf(t / RELEASE, 1.0)
	var y := lerpf(start.y, 8.0 + 10.0 * k, u * u)
	var r := lerpf(r0, TornadoFX.radius_at(y) + 1.0, smoothstep(0.0, 1.0, u))
	var ang := a0 + u * u * TAU * 2.5 * k
	var pos := funnel.global_position + TornadoFX.axis_at(y, fx._t) + Vector3(cos(ang) * r, y, sin(ang) * r)
	if t > RELEASE: # flung out along the spin, on an arc, shrinking into the distance
		var v := (t - RELEASE) / (1.0 - RELEASE)
		var out := Vector3(cos(ang) - sin(ang), 0.0, sin(ang) + cos(ang)).normalized()
		pos += out * 36.0 * v + Vector3(0, 12.0 * v - 28.0 * v * v, 0)
		f.scale = s0 * maxf(1.0 - v * v, 0.02)
	f.global_position = pos
	f.rotation = Vector3(t * 9.0, t * 14.0, t * 5.0) * k


## "It's not mine": a seated customer, perfectly calm, while the street flies past (tornado-only line).
func _not_mine() -> void:
	for c: Node in world.customers.get_children():
		if c is Customer and c.seat >= 0 and c.state in [Customer.State.ORDERING, Customer.State.CONSUMING]:
			var l := StoryDirector._label3d(tr("TORNADO_NOT_MINE"), c, 2.4)
			l.modulate = UITheme.CREAM
			get_tree().create_timer(6.0).timeout.connect(l.queue_free)
			return
	Game.notify_minor(tr("NOTE_NOT_MINE"))


## Camera shake with roll: summed sines (a rumble, not white noise), scaled by distance and gusts.
func _shake(amp: float) -> void:
	var cam := world.player.camera if world.player else null
	if cam:
		cam.h_offset = (sin(_t * 37.0) + sin(_t * 23.3) * 0.6) * amp
		cam.v_offset = (sin(_t * 41.0 + 1.0) + sin(_t * 19.7) * 0.6) * amp
		world.player.tilt = sin(_t * 13.0) * amp * 0.35


func _player_distance() -> float:
	return world.player.global_position.distance_to(funnel.global_position) if world.player else 99.0


# ------------------------------------------------------------------ aftermath
func _finish() -> void:
	step = Step.AFTER
	_shake(0.0)
	Game.notify(tr("SILAS_OUT")) # he climbs out of his barrel
	Game.tornado_passed(WINDOWS.size() - windows_nailed(), BARRELS.size() - barrels_in, bessie_tied)
	world.story.sync_broken()
	world.story.sync_debris(true)
	fx.rain_debris(world.player.global_position if world.player else Vector3(0, 0, STREET_Z), 6.0)
	fx.update_sheet(Vector3.ZERO, true)
	var tw := create_tween() # the decay: the funnel thins out and lifts into the cloud
	tw.tween_property(funnel, "scale", Vector3(0.05, 1.0, 0.05), 2.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(fx, "intensity", 0.0, 2.5)
	tw.tween_callback(func() -> void:
		for c: Node in funnel.get_children():
			if c != fx.rain and c is Node3D:
				(c as Node3D).hide())
	_storm(0.0, 12.0)
	create_tween().tween_property(_gusts, "volume_db", -60.0, 10.0)
	create_tween().tween_property(_rumble, "volume_db", -60.0, 6.0)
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
		world.day_night.flash = 0.0
	if _slowmo:
		Engine.time_scale = 1.0
	_shake(0.0)
	if world.sim and world.sim.hiding:
		world.sim.hide_all(false)
	for n in _props:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
