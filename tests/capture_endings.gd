extends RefCounted
## CAPTURE_ONLY=endings (tests/capture.gd) -> assets/ui/endings/<id>.jpg: the eight ending illustrations, staged
## in Dusty Spur at golden hour with the game's own models and characters (low poly, matte, caricatural): each one
## acts out its epilogue (ENDING_<ID>_TEXT) in front of the mark the ending leaves in town (EndingMarks).

const SIZE := Vector2i(1280, 720)
const BARKEEP_SEED := 777 ## the bronze statue's barkeep (EndingMarks._plinth): the same face

var cap: Node
var world: SaloonWorld
var stage: Node3D


func run(c: Node) -> void:
	cap = c
	world = cap.world
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ui/endings/"))
	for l: Node in cap.get_tree().root.find_children("*", "CanvasLayer", true, false): # HUD, toasts
		(l as CanvasLayer).visible = false
	world._spawn_timer = 99999.0
	Game.day = 31
	Game.set_story_flag("sheriff_visit")
	Game.story.ending_day = 30
	Game.forced_hour = 18.1
	var p := world.player
	p.global_position = Vector3(0, 0.05, -10.0) # inside the saloon, out of every shot
	p.set_physics_process(false)
	for id: String in Story.ENDINGS:
		Game.story.ending = id
		world.story.sync_fair()
		for r: Resident in world.sim.residents:
			r.visible = false
			r.process_mode = Node.PROCESS_MODE_DISABLED
		for cu: Node in world.customers.get_children():
			cu.queue_free()
		stage = Node3D.new()
		stage.name = "EndingStage"
		world.add_child(stage)
		var shot: Array = call("_" + id)
		await cap._wait(1.4)
		await _save(id, shot[0], shot[1], shot[2] if shot.size() > 2 else 42.0)
		stage.queue_free()
		await cap._wait(0.1)
	# the full-screen ending screen with its picture -> docs/look/lot8/ending_screen.png
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/look/lot8/"))
	(world.ui as CanvasLayer).visible = true
	Game.story.ending = "holds"
	world.ui.open_ending("holds")
	await cap._wait(1.0)
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://docs/look/lot8/ending_screen.png"))
	print("SHOT ending_screen")


func _save(id: String, pos: Vector3, look: Vector3, fov: float) -> void:
	var cam := Camera3D.new()
	cam.fov = fov
	cam.far = 1000.0
	cap.add_child(cam)
	cam.look_at_from_position(pos, look)
	cam.make_current()
	await cap._wait(0.5)
	await RenderingServer.frame_post_draw
	var img := cap.get_viewport().get_texture().get_image()
	img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
	img.save_jpg(ProjectSettings.globalize_path("res://assets/ui/endings/%s.jpg" % id), 0.9)
	print("SHOT ending ", id)
	world.player.camera.make_current()
	cam.queue_free()


# ------------------------------------------------------------------ cast and props
func _person(look: Dictionary, at: Vector3, face: Vector3, pose: CharacterVisual.Pose, held := "") -> CharacterVisual:
	var v := CharacterVisual.new()
	v.apply_look(look)
	stage.add_child(v)
	v.global_position = at
	var d := face - at
	v.rotation.y = atan2(-d.x, -d.z)
	v.pose = pose
	v.suspend_gaze = true
	if held != "":
		v.hold(_mesh(held))
	return v


func _arch(arch: String, seed_value: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	return Archetypes.roll(arch, r)


func _barkeep() -> Dictionary:
	return _arch("shopkeeper", BARKEEP_SEED)


func _mesh(id: String) -> Node3D:
	var n: Node3D = load("res://assets/models/%s.glb" % id).instantiate()
	Visuals.texture(n)
	return n


func _prop(id: String, at: Vector3, yaw := 0.0, scale := 1.0, paint := Color(0, 0, 0, 0)) -> Node3D:
	var n := _mesh(id)
	stage.add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	n.scale = Vector3.ONE * scale
	if paint.a > 0.0:
		EndingMarks._paint(n, paint)
	return n


func _box(at: Vector3, size: Vector3, color: Color, yaw := 0.0, tilt := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Visuals.material(color)
	stage.add_child(mi)
	mi.global_position = at
	mi.rotation = Vector3(tilt, yaw, 0)
	return mi


## A cartoon cage (iron bars and two rings) around `at`, Vandermolen inside, furious.
func _cage(at: Vector3, face: Vector3) -> void:
	_person(Vandermolen.look(), at, face, CharacterVisual.Pose.ANGRY)
	var iron := Visuals.material(Color("3a3632"))
	for i: int in 10:
		var a := TAU * i / 10.0
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.06, 2.5, 0.06)
		bar.mesh = bm
		bar.material_override = iron
		stage.add_child(bar)
		bar.global_position = at + Vector3(cos(a) * 0.75, 1.25, sin(a) * 0.75)
	for y: float in [0.05, 2.5]:
		var ring := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.82
		cm.bottom_radius = 0.82
		cm.height = 0.1
		cm.radial_segments = 10
		ring.mesh = cm
		ring.material_override = iron
		stage.add_child(ring)
		ring.global_position = at + Vector3(0, y, 0)


## A sign board with painted letters, on two posts (used where the town has no board of its own).
func _sign(at: Vector3, yaw: float, text: String, width := 2.4, board := Color("6b4428")) -> void:
	for s: float in [-1.0, 1.0]:
		_box(at + Vector3(cos(yaw), 0, -sin(yaw)) * s * (width / 2.0 - 0.1) + Vector3(0, 0.75, 0), Vector3(0.1, 1.5, 0.1), Color("4a2c1a"), yaw)
	var b := _box(at + Vector3(0, 1.55, 0), Vector3(width, 0.55, 0.06), board, yaw)
	var l := StoryDirector._label3d(text, b, 0.0)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.position = Vector3(0, 0, 0.04)
	l.font_size = 64
	l.pixel_size = 0.005
	l.outline_size = 12
	l.modulate = Color("f3e3bd")


## White puffs over a chimney: the express whistling through town.
func _steam(at: Vector3) -> void:
	for i: int in 4:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.45 + 0.25 * i
		sm.height = sm.radius * 1.7
		sm.radial_segments = 8
		sm.rings = 4
		mi.mesh = sm
		mi.material_override = Visuals.material(Color("efe6d8"))
		stage.add_child(mi)
		mi.global_position = at + Vector3(-0.9 * i, 0.6 + 0.75 * i, 0.15 * i)


func _train(at: Vector3, gold := false) -> void:
	for c: Array in [["train_loco", 0.0], ["train_car", -10.0]]:
		var m := _prop(c[0], at + Vector3(c[1], 0, 0), -PI / 2.0)
		if gold:
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				for i in mi.mesh.get_surface_count():
					mi.set_surface_override_material(i, Visuals.material(EndingMarks.GOLD if i % 3 != 2 else Color("17130f")))


# ------------------------------------------------------------------ the eight tableaux: [camera, look, fov]
## Sold!: the Express board planted in front of the saloon; Vandermolen laughs on the steps with the money sack, the barkeep
## serves him a sarsaparilla, in his new railway cap.
func _sold() -> Array:
	var a := Town.at(Vector3(0.6, 0, 8.2))
	var bk := _barkeep()
	bk.parts = bk.parts.filter(func(p: String) -> bool: return not p.begins_with("Hat_"))
	bk.parts.append("Hat_Cap")
	bk.colors.hat = Color("2c3a5a")
	_person(bk, a + Vector3(-0.9, 0, 0.2), a + Vector3(0.9, 0, 1.0), CharacterVisual.Pose.SERVE, "bottle_round")
	_person(Vandermolen.look(), a + Vector3(0.9, 0, 0.0), a + Vector3(-1.0, 0, 2.5), CharacterVisual.Pose.LAUGH)
	_prop("bank_money_sack", a + Vector3(1.6, 0, 0.5), 0.4)
	_prop("bank_money_sack", a + Vector3(1.9, 0, 0.0), -0.3, 0.8)
	_sign(a + Vector3(0.1, 0, -1.5), 0.08, tr("MARK_SOLD"), 3.4, EndingMarks.GOLD) # planted in front of the saloon like a "sold" board
	return [a + Vector3(0.4, 1.45, 3.6), a + Vector3(0.0, 1.8, -3.0), 52.0]


## The Stranger's treasure: gold everywhere by the saloon, the stranger points at the ground, the barkeep cheers
## on a mine cart full of nuggets.
func _treasure() -> Array:
	var a := Town.at(Vector3(-2.5, 0, 8.4))
	_prop("mine_cart_gold", a + Vector3(0.2, 0, 0.3), 0.3)
	for i: int in 4:
		_prop("crate_v2", a + Vector3(-1.6 - 0.15 * i, 0.62 * (i % 2), 0.9 * (i / 2) - 0.6), 0.2 * i, 0.9, EndingMarks.GOLD)
	_person(_barkeep(), a + Vector3(1.3, 0, 0.7), a + Vector3(1.0, 0, 4.0), CharacterVisual.Pose.CHEER)
	_person(_arch("stranger", 4), a + Vector3(2.6, 0, 0.1), a + Vector3(0.2, 0, 0.3), CharacterVisual.Pose.TALK)
	_prop("mine_tools", a + Vector3(2.0, 0, 1.4), 0.9)
	return [a + Vector3(1.0, 1.4, 4.8), a + Vector3(0.4, 1.0, 0.0), 50.0]


## Legend of the West: the Governor on his podium names the barkeep mayor for life (sarsaparilla in hand),
## Vandermolen fumes in his cage, the bronze barkeep stands on the plinth behind.
func _legend() -> Array:
	var pod := Town.at(Fair.PODIUM)
	var gov := _person(Fair.governor_look(), pod + Vector3(0, 0.0, 1.6), pod + Vector3(-1.2, 0, 3.4), CharacterVisual.Pose.TALK)
	gov.scale = Vector3.ONE * 1.08
	_person(_barkeep(), pod + Vector3(-1.3, 0, 2.9), pod + Vector3(0, 0, 1.6), CharacterVisual.Pose.DRINK, "glass_pint")
	_cage(pod + Vector3(2.1, 0, 2.6), pod + Vector3(-1.0, 0, 6.0))
	_person(_arch("commoner", 11), pod + Vector3(-3.0, 0, 4.4), pod + Vector3(-1.2, 0, 2.6), CharacterVisual.Pose.CHEER)
	return [pod + Vector3(-1.0, 1.5, 6.6), pod + Vector3(0.0, 1.3, 2.4), 50.0]


## The Broke Hero: Vandermolen arrested in front of the sheriff's, the sheriff proud, the town cheering, and the
## barkeep with a broom and a patched apron (the saloon still needs work).
func _unmasked() -> Array:
	var c := Town.at(EndingMarks.CAGE) # the cage of EndingMarks stands here already
	_person(_arch("sheriff", 3), c + Vector3(-1.4, 0, -0.6), c + Vector3(-1.0, 0, -4.0), CharacterVisual.Pose.CHEER)
	_person(_barkeep(), c + Vector3(-2.9, 0, -1.6), c + Vector3(-1.0, 0, -5.0), CharacterVisual.Pose.STAND, "broom")
	_person(_arch("farmer", 5), c + Vector3(0.9, 0, -2.4), c, CharacterVisual.Pose.LAUGH)
	_person(_arch("commoner", 6), c + Vector3(1.9, 0, -1.2), c, CharacterVisual.Pose.CHEER)
	return [c + Vector3(-2.2, 1.5, -6.6), c + Vector3(-0.6, 1.2, -0.4), 50.0]


## Mayor Despite Yourself: the barkeep, sash and top hat, on top of a heap of forms in front of the offices;
## Vandermolen sinks in the paperwork below, a clerk brings one more stack.
func _mayor() -> Array:
	var a := Town.at(Vector3(-12.6, 0, 6.6))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i: int in 70: # the nine hundred forms
		var r := rng.randf() * 1.5
		var t := rng.randf() * TAU
		var h := maxf(0.0, 0.9 - r * 0.55) + rng.randf() * 0.12
		_box(a + Vector3(cos(t) * r, h, sin(t) * r), Vector3(0.32, 0.04 + rng.randf() * 0.1, 0.42), Color("efe7d4") if i % 5 else Color("d9c8a0"), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))
	var bk := _barkeep()
	bk.parts = bk.parts.filter(func(p: String) -> bool: return not p.begins_with("Hat_"))
	bk.parts.append("Hat_Top")
	bk.colors.hat = Color("222020")
	_person(bk, a + Vector3(0, 0.85, 0), a + Vector3(0.6, 0, 5.0), CharacterVisual.Pose.CHEER)
	var v := _person(Vandermolen.look(), a + Vector3(1.4, -0.75, 0.9), a + Vector3(1.0, 0, 5.0), CharacterVisual.Pose.ANGRY)
	v.rotation.z = 0.12
	_person(_arch("postal_clerk", 7), a + Vector3(-1.9, 0, 1.2), a, CharacterVisual.Pose.WALK, "newspaper")
	return [a + Vector3(0.8, 1.5, 5.2), a + Vector3(0.0, 1.4, 0.0), 50.0]


## The Tseheyo Pact: Aiyana's people politely see the railway surveyors off with a basket of honey, the trading
## post busy behind them.
func _nation() -> Array:
	var t := Town.at(EndingMarks.TRADING_POST)
	var a := t + Vector3(-3.0, 0, 3.0)
	_person(Delegation.envoy_look(0), a, a + Vector3(-2.0, 0, 0.6), CharacterVisual.Pose.TALK)
	_person(Delegation.envoy_look(1), a + Vector3(0.6, 0, -1.0), a + Vector3(-2.0, 0, 0.6), CharacterVisual.Pose.STAND)
	var s1 := _arch("station_clerk", 8)
	_person(s1, a + Vector3(-2.2, 0, 0.6), a + Vector3(-6.0, 0, 2.0), CharacterVisual.Pose.WALK, "bucket")
	_person(_arch("banker", 9), a + Vector3(-3.1, 0, 1.2), a + Vector3(-7.0, 0, 2.0), CharacterVisual.Pose.WALK)
	_prop("crate_v2", a + Vector3(-3.8, 0, 0.0), 0.6) # the surveyor's tripod box, abandoned
	_prop("sack", a + Vector3(1.2, 0, 0.4), 0.0)
	_prop("gstore_apple_crate", a + Vector3(1.6, 0, -0.5), 0.3)
	return [a + Vector3(-1.2, 1.45, 5.0), a + Vector3(-0.9, 1.1, 0.0), 54.0]


## The Business Baron: Vandermolen and the barkeep arm in arm before the golden engine with the saloon's name.
func _tycoon() -> Array:
	var s := Vandermolen.SIDING # EndingMarks parks the golden train here; the pair poses on the open side
	var a := s + Vector3(-2.0, 0, 3.6)
	_person(_barkeep(), a + Vector3(-0.5, 0, 0), a + Vector3(0, 0, 5.0), CharacterVisual.Pose.CHEER)
	_person(Vandermolen.look(), a + Vector3(0.5, 0, 0.1), a + Vector3(0, 0, 5.0), CharacterVisual.Pose.LAUGH, "bottle_round")
	_sign(a + Vector3(2.6, 0, 0.6), -0.3, tr("MARK_TYCOON"), 2.8)
	return [a + Vector3(-0.4, 1.4, 4.2), a + Vector3(0.4, 1.8, -2.0), 58.0]


## The Saloon Holds: the express whistles past, and the regulars on the street hold their glasses up, not a drop spilt.
func _holds() -> Array:
	var track := Vector3(Town.wx(16.0), 0, Train.TRACK_Z)
	_train(track + Vector3(4.0, 0, 0))
	_steam(track + Vector3(6.6, 4.4, 0))
	var a := track + Vector3(0, 0, 4.0) # the open side of the line: the town behind the train
	var cam := a + Vector3(0.8, 1.5, 4.4)
	_prop("table_round", a + Vector3(0, 0, 1.0), 0.0)
	_person(_barkeep(), a + Vector3(-1.1, 0, 0.6), cam, CharacterVisual.Pose.DRINK, "glass_pint")
	_person(_arch("cowboy", 12), a + Vector3(1.0, 0, 0.4), cam, CharacterVisual.Pose.DRINK, "glass_tankard")
	_person(_arch("miner", 13), a + Vector3(0.1, 0, -0.2), cam, CharacterVisual.Pose.CHEER)
	_prop("glass_shot", a + Vector3(0.1, 0.78, 1.1))
	return [cam, a + Vector3(0.6, 1.9, -3.0), 58.0]
