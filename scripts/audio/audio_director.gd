class_name AudioDirector
extends Node
## Place and time aware mixing. Inside the saloon the Ambience bus is low-passed (muffled wind/birds) and
## the SFX bus gets a short room reverb; the piano switches to a slow night piece after 20:00 with a
## fade; level-ups play a short jingle. Concurrent one-shot sounds are capped in Game.sfx.

const NIGHT_FROM := 20.0
const DAY_FROM := 6.0
const RAG_FROM := 18.0 ## the saloon piano changes tune for the evening crowd

var world: SaloonWorld
var inside := false
var _lp: AudioEffectLowPassFilter
var _reverb: AudioEffectReverb
var _piece := "piano_loop"
var _check := 0.0
var zones: AmbienceZones
var score: AudioStreamPlayer ## background music outdoors and in danger (tools/audio/generate_music.py)
var _score_now := ""
var _quiet := 12.0 ## seconds of silence before the next street piece
var _score_tw: Tween
const SCORE_DB := {"music_street_day": -19.0, "music_street_evening": -18.0, "music_danger": -13.0}
const SCORE_GAP := Vector2(50.0, 110.0) ## a street piece plays once, then the town is left alone for a while


func _ready() -> void:
	_lp = AudioEffectLowPassFilter.new()
	_lp.cutoff_hz = 20000.0
	_reverb = AudioEffectReverb.new()
	_reverb.room_size = 0.35
	_reverb.damping = 0.6
	_reverb.wet = 0.0
	_reverb.dry = 1.0
	_add_effect("Ambience", _lp)
	_add_effect("SFX", _reverb)
	Game.leveled_up.connect(func(_l: int) -> void: Game.sfx("success", null, -4.0))
	score = AudioStreamPlayer.new()
	score.bus = "Music"
	add_child(score)
	zones = AmbienceZones.new() # room tone per building and hour (scripts/audio/ambience_zones.gd)
	zones.name = "AmbienceZones"
	zones.world = world
	add_child(zones)


func _exit_tree() -> void: # the buses outlive the world: remove our effects so they never stack
	for pair: Array in [["Ambience", _lp], ["SFX", _reverb]]:
		var bus := AudioServer.get_bus_index(pair[0])
		for i in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, i) == pair[1]:
				AudioServer.remove_bus_effect(bus, i)


func _add_effect(bus_name: String, fx: AudioEffect) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus >= 0:
		AudioServer.add_bus_effect(bus, fx)


func _process(delta: float) -> void:
	if world == null or world.player == null:
		return
	var p := world.player.global_position
	inside = (Furniture.ROOM.grow(0.6).has_point(Vector2(p.x, p.z)) and p.y < 3.0) or AmbienceZones.is_inside(zones.zone)
	_lp.cutoff_hz = lerpf(_lp.cutoff_hz, 1500.0 if inside else 20000.0, minf(delta * 4.0, 1.0))
	_reverb.wet = lerpf(_reverb.wet, 0.14 if inside else 0.0, minf(delta * 4.0, 1.0))
	_check -= delta
	if _check <= 0.0:
		_check = 1.0
		_update_music()
		_update_score()


func piece_for(hour: float) -> String:
	if hour >= NIGHT_FROM or hour < DAY_FROM:
		return "piano_night"
	return "piano_rag" if hour >= RAG_FROM else "piano_loop"


## What the background music should be: the danger loop during a raid, a robbery, the tornado or a getaway,
## nothing indoors (the piano's place), by the Fair's band or in a cutscene, else the street's piece for the hour.
static func score_for(hour: float, indoors: bool, danger: bool, taken: bool) -> String:
	if taken:
		return ""
	if danger:
		return "music_danger"
	if indoors or hour >= 22.5 or hour < DAY_FROM:
		return ""
	return "music_street_evening" if hour >= 18.0 else "music_street_day"


func _in_danger() -> bool:
	var s := world.story
	if s == null:
		return false
	if is_instance_valid(s.raid) and not s.raid.done: # a finished one stays until the morning
		return true
	if is_instance_valid(s.train_rob) and not s.train_rob.done:
		return true
	if is_instance_valid(s.bank_rob) and s.bank_rob.step in [BankRobbery.Step.EXIT, BankRobbery.Step.RUN]:
		return true
	return is_instance_valid(s.tornado) and s.tornado.step == Tornado.Step.PASSAGE


func _dueling() -> bool: # a duel has its own music
	return world.get_children().any(func(n: Node) -> bool: return n is Duel and not n.is_queued_for_deletion())


func _update_score() -> void:
	_quiet -= 1.0
	var taken: bool = Game.cutscenes > 0 or Game.event == "fair" or _dueling()
	var want := score_for(Game.hour(), inside, _in_danger(), taken)
	if want == _score_now:
		if want != "" and not score.playing and want != "music_danger" and _quiet <= 0.0: # the piece is over
			_score_now = ""
		return
	if want != "" and want != "music_danger" and _quiet > 0.0:
		want = ""
		if _score_now == "":
			return
	if _score_tw:
		_score_tw.kill()
	_score_tw = create_tween()
	if score.playing:
		_score_tw.tween_property(score, "volume_db", -60.0, 1.6)
		if _score_now != "music_danger":
			_quiet = randf_range(SCORE_GAP.x, SCORE_GAP.y)
	_score_now = want
	if want == "":
		_score_tw.tween_callback(score.stop)
		return
	_score_tw.tween_callback(func() -> void:
		score.stream = Game.looping_stream(want) if want == "music_danger" else load("res://assets/audio/%s.wav" % want)
		score.volume_db = -50.0
		score.play()
		if want != "music_danger":
			_quiet = score.stream.get_length() + randf_range(SCORE_GAP.x, SCORE_GAP.y))
	_score_tw.tween_property(score, "volume_db", float(SCORE_DB[want]), 2.0 if want != "music_danger" else 0.5)


func _update_music() -> void:
	var music: AudioStreamPlayer3D = world._music
	if music == null:
		return
	var want := piece_for(Game.hour())
	if want == _piece:
		return
	_piece = want
	var base := music.volume_db
	var tw := create_tween()
	tw.tween_property(music, "volume_db", -40.0, 1.5)
	tw.tween_callback(func() -> void:
		music.stream = Game.looping_stream(piece_for(Game.hour()))
		if music.playing:
			music.play())
	tw.tween_property(music, "volume_db", base, 1.5)
