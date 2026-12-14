class_name AudioDirector
extends Node
## Place and time aware mixing. Inside the saloon the Ambience bus is low-passed (muffled wind/birds) and
## the SFX bus gets a short room reverb; the piano switches to a slow night piece after 20:00 with a
## fade; level-ups play a short jingle. Concurrent one-shot sounds are capped in Game.sfx.

const NIGHT_FROM := 20.0
const DAY_FROM := 6.0

var world: SaloonWorld
var inside := false
var _lp: AudioEffectLowPassFilter
var _reverb: AudioEffectReverb
var _night_piece := false
var _check := 0.0
var zones: AmbienceZones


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


func piece_for(hour: float) -> String:
	return "piano_night" if hour >= NIGHT_FROM or hour < DAY_FROM else "piano_loop"


func _update_music() -> void:
	var music: AudioStreamPlayer3D = world._music
	if music == null:
		return
	var want := piece_for(Game.hour()) == "piano_night"
	if want == _night_piece:
		return
	_night_piece = want
	var base := music.volume_db
	var tw := create_tween()
	tw.tween_property(music, "volume_db", -40.0, 1.5)
	tw.tween_callback(func() -> void:
		music.stream = Game.looping_stream(piece_for(Game.hour()))
		if music.playing:
			music.play())
	tw.tween_property(music, "volume_db", base, 1.5)
