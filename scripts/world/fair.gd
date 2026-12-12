class_name Fair
extends Node3D
## Slice 8: the Great Centennial Fair in the world (StoryDirector keeps one while Story.fair_event is on, and
## on the evening of the ending). Prep: bunting and posters. Eve: + market stalls. Fair: + lanterns, the
## Governor on his podium, musicians, visitors from the valley. Last call: the runaway train (start_finale),
## the switch west of the station platform, a cartoon outcome (trough or cake), then the confrontation.
## Positions are design coordinates (Town.at), so the dressing follows the spread town.

const COLORS := [Color("b0402e"), Color("ebddbe"), Color("4f6178"), Color("c8892e")]
const LINES := [-25.0, -15.5, -6.0, 6.0, 15.5, 24.0] ## design x of the bunting strings across the street
const POLE_S := 4.4 ## design z of the south poles (saloon side), north poles at POLE_N
const POLE_N := 11.4
const POLE_H := 4.6
const STALLS := [[Vector3(-16.0, 0, 5.4), "FAIR_STALL_PIES"], [Vector3(15.5, 0, 5.4), "FAIR_STALL_GAMES"], [Vector3(-24.0, 0, 5.4), "FAIR_STALL_LEMONADE"]]
const POSTERS := [Vector3(-10.0, 0, 6.0), Vector3(30.0, 0, 9.0), Vector3(-9.0, 0, 25.0)]
const PODIUM := Vector3(4.4, 0, 7.2) ## the Governor's podium, beside the saloon door, facing the street
const MUSICIANS := [Vector3(-4.6, 0, 7.0), Vector3(-5.6, 0, 7.5)]
const VISITORS := 8
const SWITCH_OFFSET := Vector3(-4.5, 0, 1.0) ## from TrainRobbery.PLATFORM: west end of the platform, by the rails
const TROUGH_OFFSET := Vector3(-10.0, 0, -4.5) ## from the switch: where the switched train ends, nose in the water
const CAKE_OFFSET := Vector3(-14.0, 0, 0.0) ## from the switch, on the rails: the Centennial cake the runaway train eats
const GOVERNOR_SEED := 1876

signal finished(switched: bool)

var world: SaloonWorld
var stage := "" ## fair_prep | fair_eve | fair | after
var governor: CharacterVisual
var switch_node: Node3D
var train: Node3D
var busy := false ## the finale is running (StoryDirector holds the day end)
var _time_left := 0.0
var _switched := false
var _decided := false
var _train_x := 0.0
var _speed := 0.0
var _tag: Label3D
var _cake: Node3D
var _music: AudioStreamPlayer3D
var _visitors_sent := false
var _crowd: Array[Resident] = []


func _init(w: SaloonWorld, st: String) -> void:
	world = w
	stage = st
	name = "Fair"


func _ready() -> void:
	_bunting()
	for p: Vector3 in POSTERS:
		_poster(Town.at(p))
	if stage == "fair_prep":
		return
	for s: Array in STALLS:
		_stall(Town.at(s[0]), tr(s[1]))
	if stage in ["fair", "after"]:
		_podium()
		_musicians()
		_cake = _model("fair_cake", switch_spot() + CAKE_OFFSET + Vector3(0, 0, 0.6), 0.0)


## The Governor: the banker's build blown up, white top hat, sash, enormous white muttonchops. Ridiculous on purpose.
static func governor_look() -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = GOVERNOR_SEED
	var lk := Archetypes.roll("banker", r)
	lk.parts = lk.parts.filter(func(p: String) -> bool:
		return not p.begins_with("Hat_") and not p.begins_with("Mustache_") and not p.begins_with("Beard_") \
			and not p.begins_with("Hair_") and not p.begins_with("Torso_") and not p.begins_with("Jacket_") and not p.begins_with("Vest_"))
	lk.parts.append_array(["Hat_Top", "Mustache_Handlebar", "Beard_Full", "Hair_Short", "Torso_Large", "Jacket_Large", "Vest_Large"])
	lk.colors.hat = Color("f4ecdd")
	lk.colors.jacket = Color("4f6178")
	lk.colors.sleeve = Color("4f6178")
	lk.colors.vest = Color("b0402e")
	lk.colors.accent = Color("c8892e")
	lk.colors.pants = Color("ebddbe")
	lk.colors.hair = Color("f4f1ea")
	lk.colors.beard = lk.colors.hair
	lk.scale = 1.12
	return lk


static func switch_spot() -> Vector3:
	return TrainRobbery.PLATFORM + SWITCH_OFFSET


func _process(delta: float) -> void:
	if stage == "fair" and not _visitors_sent and Game.phase == Game.Phase.OPEN and world.sim:
		_visitors_sent = true
		world.sim.spawn_visitors(VISITORS, 23.5)
	if switch_node == null or _decided:
		return
	_time_left -= delta
	_train_x -= _speed * delta
	if train:
		train.global_position.x = _train_x
	_tag.text = "%s  %d" % [tr("FAIR_SWITCH_TAG"), maxi(0, ceili(_time_left))]
	if _time_left <= 0.0:
		decide(false)


# ------------------------------------------------------------------ dressing
func _bunting() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	for i: int in LINES.size():
		var a := Town.at(Vector3(LINES[i], 0, POLE_S))
		var b := Town.at(Vector3(LINES[i], 0, POLE_N))
		_pole(a)
		_pole(b)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top := Vector3(0, POLE_H - 0.1, 0)
		var n := int(a.distance_to(b) / 0.55)
		for k in n:
			var t0 := float(k) / n
			var t1 := (k + 0.8) / n
			var p0 := a.lerp(b, t0) + top + Vector3(0, -1.1 * sin(PI * t0), 0)
			var p1 := a.lerp(b, t1) + top + Vector3(0, -1.1 * sin(PI * t1), 0)
			st.set_color(COLORS[(k + i) % COLORS.size()])
			st.add_vertex(p0)
			st.add_vertex(p1)
			st.add_vertex((p0 + p1) / 2.0 + Vector3(0, -0.36, 0))
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if stage in ["fair", "after"]: # paper lanterns on the strings, lit at night by the street lamps' glow
			for t: float in [0.33, 0.67]:
				_model("lantern", a.lerp(b, t) + top + Vector3(0, -1.1 * sin(PI * t) - 0.5, 0), 0.0)


func _pole(at: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.14, POLE_H, 0.14)
	cs.shape = box
	cs.position.y = POLE_H / 2.0
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mi.mesh = bm
	mi.position.y = POLE_H / 2.0
	mi.material_override = Visuals.material(Color("6b4a30"))
	body.add_child(mi)
	add_child(body)
	body.global_position = at


func _model(id: String, at: Vector3, yaw: float) -> Node3D:
	var n: Node3D = load("res://assets/models/%s.glb" % id).instantiate()
	Visuals.texture(n)
	add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	return n


func _poster(at: Vector3) -> void:
	var yaw := atan2(-(world.exit_point().x - at.x), -(Town.wz(8.0) - at.z)) # facing the street
	var n := _model("fair_poster_board", at, yaw)
	var l := StoryDirector._label3d(tr("FAIR_POSTER") % int(Game.story.fair_day), n, 1.6)
	l.font_size = 30
	l.pixel_size = 0.004
	l.autowrap_mode = TextServer.AUTOWRAP_WORD
	l.width = 190.0
	l.modulate = Color("4a2c1a")
	l.outline_size = 0
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.position.z = -0.06
	l.rotation.y = PI


func _stall(at: Vector3, text: String) -> void:
	var n := _model("fair_stall", at, PI) # counter towards the street (+z)
	var l := StoryDirector._label3d(text, n, 0.55)
	l.font_size = 34
	l.modulate = Color("ebddbe")
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.position.z = -0.7
	l.rotation.y = PI
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.4, 1.1, 1.4)
	cs.shape = box
	cs.position.y = 0.55
	body.add_child(cs)
	n.add_child(body)


func _podium() -> void:
	var at := Town.at(PODIUM)
	var p := _model("fair_podium", at, PI)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.2, 0.55, 1.6)
	cs.shape = box
	cs.position.y = 0.27
	body.add_child(cs)
	p.add_child(body)
	governor = CharacterVisual.new()
	governor.apply_look(governor_look())
	add_child(governor)
	governor.global_position = at + Vector3(0, 0.55, 0.0)
	governor.rotation.y = PI
	governor.pose = CharacterVisual.Pose.TALK
	var tag := StoryDirector._label3d(tr("GOVERNOR_NAME"), governor, 2.5)
	tag.modulate = UITheme.GOLD
	var it := Interactable.make(Vector3(1.0, 2.0, 1.0), Vector3(0, 1.0, 0))
	it.collision_layer = 8
	it.prompt_key = "PROMPT_GOVERNOR"
	it.interacted.connect(func(_p: Node) -> void:
		governor.pose = CharacterVisual.Pose.LAUGH
		Game.notify(tr("GOVERNOR_LINE_%d" % (1 + randi() % 4))))
	governor.add_child(it)


func _musicians() -> void:
	for i: int in MUSICIANS.size():
		var r := RandomNumberGenerator.new()
		r.seed = 4400 + i
		var v := CharacterVisual.new()
		v.apply_look(Archetypes.roll(["cowboy", "traveler"][i], r))
		add_child(v)
		v.global_position = Town.at(MUSICIANS[i])
		v.rotation.y = PI
		v.pose = CharacterVisual.Pose.CHEER if i == 0 else CharacterVisual.Pose.LAUGH
	_music = AudioStreamPlayer3D.new()
	_music.stream = Game.looping_stream("music_lonely_cowboy")
	_music.volume_db = -6.0
	_music.unit_size = 6.0
	_music.max_distance = 45.0
	add_child(_music)
	_music.global_position = Town.at(MUSICIANS[0]) + Vector3(0, 1.5, 0)
	if DisplayServer.get_name() != "headless":
		_music.play()


# ------------------------------------------------------------------ the runaway train
## Seconds to reach the switch: a walk from where the player stands (Player.WALK), 1.6x for the bar, the
## doors and a wrong turn, at least 30 s. On the dev town: ~45-60 s from the bar.
static func switch_time(from: Vector3) -> float:
	var d := Vector2(from.x - switch_spot().x, from.z - switch_spot().z).length()
	return clampf(d / Player.WALK * 1.6 + 8.0, 30.0, 90.0)


func start_finale() -> void:
	if switch_node or _decided:
		return
	busy = true
	stage = "fair"
	switch_node = Node3D.new()
	switch_node.name = "FairSwitch"
	add_child(switch_node)
	switch_node.global_position = switch_spot()
	var lever := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 1.3, 0.14)
	lever.mesh = bm
	lever.material_override = Visuals.material(Color("a4452c"))
	lever.position.y = 0.65
	lever.rotation.z = 0.35
	lever.name = "Lever"
	switch_node.add_child(lever)
	_tag = StoryDirector._label3d(tr("FAIR_SWITCH_TAG"), switch_node, 1.9)
	_tag.modulate = UITheme.GOLD
	var it := Interactable.make(Vector3(1.4, 1.8, 1.4), Vector3(0, 0.9, 0))
	it.prompt_key = "PROMPT_FAIR_SWITCH"
	it.interacted.connect(func(_p: Node) -> void:
		lever.rotation.z = -0.35
		decide(true), CONNECT_ONE_SHOT)
	switch_node.add_child(it)
	_time_left = switch_time(world.player.global_position if world.player else world.exit_point())
	_build_train()
	_train_x = switch_spot().x + 120.0
	_speed = 120.0 / _time_left
	if governor:
		governor.visible = false # he boarded the evening train
	Game.sfx("train_whistle", switch_spot() + Vector3(60, 3, 2))
	Game.notify(tr("NOTE_FAIR_TRAIN") % int(_time_left))


func _build_train() -> void:
	train = Node3D.new()
	train.name = "FairTrain"
	add_child(train)
	train.global_position = Vector3(switch_spot().x + 120.0, 0, Train.TRACK_Z)
	for c: Array in [["train_loco", 0.0], ["train_car", 10.0]]:
		var m: Node3D = load("res://assets/models/%s.glb" % c[0]).instantiate()
		Visuals.texture(m)
		m.position.x = c[1]
		m.rotation.y = PI / 2.0
		train.add_child(m)
	var t := StoryDirector._label3d(tr("FAIR_TRAIN_TAG"), train, 5.0)
	t.modulate = UITheme.GOLD
	t.font_size = 34


## The switch thrown (or the time is up): a short cartoon scene, then the confrontation (StoryDirector).
func decide(switched: bool) -> void:
	if _decided or switch_node == null:
		return
	_decided = true
	_switched = switched
	Game.fair_train(switched)
	_play_outcome.call_deferred()


func _play_outcome() -> void:
	var sw := switch_spot()
	var cs: Cutscene = null
	if world.ui and DisplayServer.get_name() != "headless":
		cs = Cutscene.new(world)
		world.add_child(cs)
		cs.bars(true, 0.4)
		cs.fade(false, 0.4)
	var side := sw + Vector3(-4.0, 4.5, -11.0)
	if cs:
		cs.shot(side + Vector3(12, 0, 0), sw + Vector3(6, 1, 0), 3.0, side, sw + Vector3(-6, 1, 0))
		cs.say(tr("FAIR_CS_COMING"))
	await _roll_train_to(sw.x + 2.0, 2.2)
	Game.sfx("train_whistle", sw + Vector3(0, 3, 2))
	var end: Vector3
	if _switched:
		end = sw + TROUGH_OFFSET
		var trough := _model("trough", end + Vector3(0, 0, 0), PI / 2.0)
		trough.scale = Vector3(2.2, 1.4, 2.2)
		var tw := train.create_tween().set_parallel()
		tw.tween_property(train, "global_position", end + Vector3(4.0, -0.4, 0), 1.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(train, "rotation", Vector3(0, -0.45, 0.22), 1.6)
		await tw.finished
		FX.burst(get_tree(), "splash", end + Vector3(0, 1.0, 0))
		FX.burst(get_tree(), "steam", end + Vector3(2, 2.5, 0))
		Game.sfx("splash", end)
		if cs:
			cs.say(tr("NOTE_FAIR_SWITCHED"))
	else:
		end = sw + CAKE_OFFSET
		var tw := train.create_tween()
		tw.tween_property(train, "global_position", Vector3(end.x + 3.0, 0, Train.TRACK_Z), 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(train, "rotation:z", -0.25, 0.3)
		await tw.finished
		if _cake:
			var ct := _cake.create_tween().set_parallel()
			ct.tween_property(_cake, "global_position", _cake.global_position + Vector3(-5, 0.0, 2.5), 0.9)
			ct.tween_property(_cake, "rotation", Vector3(0.4, 2.5, 1.3), 0.9)
		FX.burst(get_tree(), "dust", end + Vector3(0, 1.0, 0))
		FX.burst(get_tree(), "foam", end + Vector3(0, 2.0, 0))
		Game.sfx("crash", end)
		if cs:
			cs.say(tr("NOTE_FAIR_CRASH"))
	_gather(end)
	if cs:
		cs.shot(end + Vector3(-3.5, 2.4, -6.5), end + Vector3(0, 1.4, 0), 4.0, end + Vector3(-2.0, 1.9, -4.5), end + Vector3(0, 1.4, 0))
		await cs.wait(4.5)
		cs.say(tr("FAIR_CS_GOVERNOR"))
		await cs.wait(3.0)
		cs.finish_with_fade()
	busy = false
	if switch_node:
		switch_node.queue_free()
		switch_node = null
	finished.emit(_switched)



func _roll_train_to(x: float, sec: float) -> void:
	var tw := train.create_tween()
	tw.tween_property(train, "global_position:x", x, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished


## The Governor climbs out (soaked or iced), Vandermolen behind him, and the town comes running to look.
func _gather(end: Vector3) -> void:
	var front := end + Vector3(-1.5, 0, -3.0)
	if governor == null:
		governor = CharacterVisual.new()
		governor.apply_look(governor_look())
		add_child(governor)
	governor.visible = true
	governor.global_position = front
	StoryDirector._face(governor, front + Vector3(0, 0, -5))
	governor.pose = CharacterVisual.Pose.CHEER if _switched else CharacterVisual.Pose.DRUNK
	var baron := CharacterVisual.new()
	baron.apply_look(Vandermolen.look())
	add_child(baron)
	baron.global_position = front + Vector3(2.2, 0, 0.4)
	StoryDirector._face(baron, front)
	baron.pose = CharacterVisual.Pose.ANGRY
	if world.sim == null:
		return
	var n := 0
	for r: Resident in world.sim.residents:
		if n >= 10 or not r.visible or not is_instance_valid(r.visual):
			continue
		r.stop()
		r.activity = "chat"
		var a := PI * (0.08 + 0.84 * n / 9.0) # a half ring behind the Governor (the camera looks at him from -z)
		r.global_position = front + Vector3(cos(a) * 4.5, 0, sin(a) * 2.2 + 1.6)
		r.face_toward(front)
		r.visual.pose = CharacterVisual.Pose.CHEER if _switched or n % 2 == 0 else CharacterVisual.Pose.LAUGH
		_crowd.append(r)
		n += 1
	Game.sfx("cheer", front)


## After the confrontation: the onlookers go back to their evening.
func release() -> void:
	for r: Resident in _crowd:
		if is_instance_valid(r):
			r.activity = "stroll"
			r.visual.pose = CharacterVisual.Pose.STAND
			r.dwell = 0.0
	_crowd.clear()
