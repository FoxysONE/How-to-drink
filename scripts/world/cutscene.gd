class_name Cutscene
extends Node
## Scripted sequence that takes the screen: its own camera, black bars, captions and fades. The player and
## the HUD are frozen meanwhile and given back by `finish()`. `play_intro()` is the new-game cinematic
## (the stranger reaching town at sunrise, music_intro); Duel extends this for the street duels.
## Pause/Escape skips a skippable sequence: `wait()` returns at once and the script jumps to its end.

var world: SaloonWorld
var cam: Camera3D
var skippable := true
var skipping := false
var caption: Label
var big: Label
var _layer: CanvasLayer
var _bars: Array[ColorRect] = []
var _fade: ColorRect
var _cam_tw: Tween
var _ui_mode: Node.ProcessMode   ## GameUI runs ALWAYS (pause menu): give back what it had, not INHERIT
var _player_mode: Node.ProcessMode


func _init(w: SaloonWorld) -> void:
	world = w


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 50.0
	world.add_child(cam)
	cam.make_current()
	if world.player.mount: # cutscenes stage the owner on foot
		world.player.dismount("", true)
	get_tree().call_group("lasso", "retract") # whatever was led on the rope stays where it stands
	_player_mode = world.player.process_mode
	_ui_mode = world.ui.process_mode
	world.player.process_mode = Node.PROCESS_MODE_DISABLED
	world.ui.visible = false
	world.ui.process_mode = Node.PROCESS_MODE_DISABLED
	Game.ui_blocking = true
	Game.begin_cutscene()
	_layer = CanvasLayer.new()
	_layer.layer = 50
	add_child(_layer)
	for top: bool in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if top else Control.PRESET_BOTTOM_WIDE)
		b.custom_minimum_size.y = 0.0
		if not top:
			b.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_layer.add_child(b)
		_bars.append(b)
	caption = _label(UITheme.FS_H3, Control.PRESET_CENTER_BOTTOM, -150.0)
	big = _label(UITheme.FS_DISPLAY, Control.PRESET_CENTER, 0.0)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0) # clear: a scene that opens from black sets alpha 1 itself (intro, duel)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_fade)


func _label(size: int, preset: int, dy: float) -> Label:
	var l := UITheme.heading("", size, UITheme.CREAM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 10)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_KEEP_SIZE)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.position.y += dy
	l.modulate.a = 0.0
	_layer.add_child(l)
	return l


func _unhandled_input(event: InputEvent) -> void:
	if skippable and not skipping and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		skipping = true


## Waits `sec` seconds of game time, or returns at once when the sequence is being skipped.
func wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end and not skipping:
		await get_tree().process_frame


func bars(on: bool, sec := 0.6) -> void:
	for b in _bars:
		b.create_tween().tween_property(b, "custom_minimum_size:y", 96.0 if on else 0.0, sec)


func fade(to_black: bool, sec := 0.8) -> void:
	var tw := _fade.create_tween()
	tw.tween_property(_fade, "color:a", 1.0 if to_black else 0.0, sec)
	await tw.finished


## Caption under the picture; empty text hides it.
func say(text: String) -> void:
	var tw := caption.create_tween()
	tw.tween_property(caption, "modulate:a", 0.0, 0.25)
	if text != "":
		tw.tween_callback(func() -> void: caption.text = text)
		tw.tween_property(caption, "modulate:a", 1.0, 0.5)


func shout(text: String, color := UITheme.CREAM) -> void:
	big.text = text
	big.add_theme_color_override("font_color", color)
	big.modulate.a = 1.0
	big.scale = Vector2.ONE * 1.4
	big.pivot_offset = big.size / 2.0
	big.create_tween().tween_property(big, "scale", Vector2.ONE, 0.18)


## Camera move from (pos, look) to (pos2, look2) over `sec`; a still shot when pos2 is omitted.
func shot(pos: Vector3, look: Vector3, sec := 0.0, pos2 := Vector3.INF, look2 := Vector3.INF) -> void:
	if _cam_tw:
		_cam_tw.kill()
	_aim(pos, look)
	if pos2 == Vector3.INF:
		return
	var a := cam.global_transform
	_aim(pos2, look2 if look2 != Vector3.INF else look)
	var b := cam.global_transform
	cam.global_transform = a
	_cam_tw = cam.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(cam, "global_transform", b, sec)


func _aim(pos: Vector3, look: Vector3) -> void:
	cam.global_position = pos
	cam.look_at(look)


## Gives the screen back to the player.
## Freed by finish() or with its scene: either way the held notes come out once the UI is back.
func _exit_tree() -> void:
	Game.end_cutscene()


func finish() -> void:
	if _cam_tw:
		_cam_tw.kill()
	Game.forced_hour = -1.0
	world.player.process_mode = _player_mode
	world.player.camera.make_current()
	world.ui.visible = true
	world.ui.process_mode = _ui_mode
	Game.ui_blocking = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	cam.queue_free()
	queue_free()


static func music(parent: Node, sound: String, loop: bool, volume_db := -4.0) -> AudioStreamPlayer:
	var m := AudioStreamPlayer.new()
	m.bus = "Music"
	m.stream = Game.looping_stream(sound) if loop else load("res://assets/audio/%s.wav" % sound)
	m.volume_db = volume_db
	parent.add_child(m)
	m.play()
	return m


static func fade_out(m: AudioStreamPlayer, sec: float) -> void:
	if m == null or not is_instance_valid(m):
		return
	var tw := m.create_tween()
	tw.tween_property(m, "volume_db", -60.0, sec)
	tw.tween_callback(m.queue_free)


# ------------------------------------------------------------------ new-game intro
## The stranger walks into town at sunrise (from the west, towards the sun), stops in front of the
## saloon and looks up: it is his now. ~32 s on music_intro (40 s); Escape skips.
func play_intro() -> void:
	var m := music(world, "music_intro", false, -2.0)
	Game.forced_hour = 5.3
	var sky := create_tween()
	sky.tween_property(Game, "forced_hour", 6.9, 28.0)
	var hero := CharacterVisual.make("cowboy", 1881)
	if not hero.look.parts.has("Poncho"): # the hero always wears the poncho of the style sheet
		hero.look.parts.append("Poncho")
		hero.look.colors.poncho = Color("a9493a")
		hero.look.colors.poncho_band = Color("e2c9a0")
		hero.apply_look(hero.look)
	# owner request 2026-12-14: the stranger rides into town on the horse that becomes the player's
	var horse: Horse = world.horse
	horse.add_child(hero)
	hero.position = RIDER_SEAT
	hero.pose = CharacterVisual.Pose.SIT
	horse.global_position = Town.at(Vector3(-20, 0, 8))
	horse.rotation.y = -PI / 2.0 # riding east (+X)
	Game.set_horse(horse.global_position, horse.rotation.y, "") # not hitched: no lead rope to the rail
	horse.drive_speed = Horse.WALK
	if hero.face:
		hero.face.blink = true
	bars(true, 0.01)
	_fade.color.a = 1.0 # the intro opens from black
	# A: the town at dawn, from the west end of the street
	shot(Town.at(Vector3(-40, 9, 9)), Town.at(Vector3(20, 3, 5)), 9.0, Town.at(Vector3(-31, 5.5, 10)), Town.at(Vector3(20, 3, 6)))
	fade(false, 2.5)
	await wait(1.5)
	say(tr("INTRO_1"))
	await wait(6.5)
	# B: tracking the rider down the street, the sun rising ahead of him
	var ride := horse.create_tween()
	ride.tween_property(horse, "global_position", Town.at(Vector3(-6, 0, 8)), 10.0)
	say(tr("INTRO_2"))
	var t := 0.0
	while t < 10.0 and not skipping:
		var p := horse.global_position
		_aim(p + Vector3(-3.0, 2.3, 5.2), p + Vector3(1.8, 2.0, 0))
		await get_tree().process_frame
		t += get_process_delta_time()
	# C: he turns to the saloon and walks the horse up to the porch; over the shoulder towards the facade
	if not skipping:
		ride = horse.create_tween()
		ride.tween_property(horse, "rotation:y", 0.0, 0.8)
		ride.tween_property(horse, "global_position", ARRIVAL, 6.0)
		ride.tween_callback(func() -> void: horse.drive_speed = 0.0)
		shot(Town.at(Vector3(-4.0, 2.8, 15.5)), Vector3(0, 3.6, -1), 7.0, Town.at(Vector3(-1.2, 3.0, 11.5)), Vector3(0, 4.0, -1))
		say(tr("INTRO_3"))
	await wait(7.0)
	# D: his face as he looks up at it from the saddle
	if not skipping:
		if hero.face:
			hero.face.expression = "surprised"
		var face := horse.to_global(RIDER_SEAT + Vector3(0, 1.3, 0))
		shot(face + Vector3(0.9, -0.2, -2.0), face + Vector3(0, 0.05, 0), 5.0, face + Vector3(0.55, -0.15, -1.45), face + Vector3(0, 0.1, 0))
		say(tr("INTRO_4"))
	await wait(5.0)
	skippable = false
	say("")
	fade_out(m, 1.5)
	await fade(true, 1.2)
	sky.kill()
	if ride:
		ride.kill()
	hero.queue_free()
	horse.drive_speed = -1.0
	ride_in(world)
	bars(false, 0.01)
	finish_with_fade()


const RIDER_SEAT := Vector3(0, 0.78, 0.12) ## the sitting hero's origin on the horse (CharacterVisual SIT pose)
const ARRIVAL := Vector3(0.0, 0.0, 6.6)    ## where the horse stops, facing the saloon door (-z)


## The game starts in the saddle in front of the saloon (after the arrival, or a skipped one).
static func ride_in(w: SaloonWorld) -> void:
	var horse := w.horse
	var p := w.player
	if horse == null or p == null:
		return
	if p.mount:
		p.dismount("", true)
	horse.global_position = ARRIVAL
	horse.rotation.y = 0.0
	p.global_position = ARRIVAL + Vector3(0, 0.05, 0)
	p.rotation.y = 0.0
	p.mount_horse(horse)


## finish() behind a black screen that then fades in on the player's view.
func finish_with_fade() -> void:
	var cover := CanvasLayer.new()
	cover.layer = 49
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.add_child(r)
	world.add_child(cover)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.8)
	tw.tween_callback(cover.queue_free)
	finish()
