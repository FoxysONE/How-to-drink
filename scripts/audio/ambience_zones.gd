class_name AmbienceZones
extends Node
## Room tone by place and hour, on top of DayNight's birds / crickets / night wind and the saloon's crowd and
## piano: the bank and the hotel tick with a wall clock, the barber snips, the church hums, the cellar and the
## mine drip (the mine's timbers creak now and then). Outdoors, crows caw in the day and a far coyote howls at
## night. One looping player per zone, crossfaded (never a cut); the zone is checked a few times a second.
## Sounds: tools/audio/sfx_world.py.

const FADE := 1.6           ## seconds for a full crossfade
const SILENT := -60.0
## zone -> [loop sound, level dB]
const LOOPS := {
	"bank": ["amb_clock_loop", -16.0],
	"hotel": ["amb_clock_loop", -21.0],
	"barber": ["amb_barber_loop", -15.0],
	"church": ["amb_church_loop", -12.0],
	"cellar": ["amb_cellar_loop", -11.0],
	"mine": ["amb_mine_loop", -8.0],
}
const DAY_CALLS := Vector2(6.5, 19.0)   ## crows between these hours, coyotes outside them (after 21:00 and before 5:00)
const NIGHT_CALLS := Vector2(21.0, 5.0)

var world: SaloonWorld
var zone := "street"
var _players := {}          ## loop sound -> AudioStreamPlayer
var _check := 0.0
var _call_t := 20.0


## The ambience zone at a world point and hour: a LOOPS key, "saloon", "rooms" (saloon upstairs), "indoors"
## (any other building), "street" or "night" (outdoors after dark).
static func zone_at(w: SaloonWorld, p: Vector3, hour: float) -> String:
	if p.y < SaloonCellar.CEIL_Y - 0.4 and Surface.at(w, p) == "stone":
		return "cellar"
	if Surface.in_mine(p):
		return "mine"
	if Furniture.ROOM.has_point(Vector2(p.x, p.z)) and p.y > -1.0:
		return "rooms" if p.y > SaloonUpstairs.FLOOR_Y - 0.3 and not SaloonUpstairs.in_void(Vector2(p.x, p.z)) else "saloon"
	var b := Surface.building_at(w, p)
	if b:
		return b.kind if LOOPS.has(b.kind) else "indoors"
	return "night" if hour >= NIGHT_CALLS.x or hour < NIGHT_CALLS.y else "street"


## Indoors: the outdoor ambience is muffled (AudioDirector's low-pass).
static func is_inside(z: String) -> bool:
	return not (z in ["street", "night"])


func _ready() -> void:
	for z: String in LOOPS:
		var s: String = LOOPS[z][0]
		if _players.has(s) or not ResourceLoader.exists("res://assets/audio/%s.wav" % s):
			continue
		var a := AudioStreamPlayer.new()
		a.stream = Game.looping_stream(s)
		a.volume_db = SILENT
		a.bus = "Ambience"
		add_child(a)
		_players[s] = a


func _process(delta: float) -> void:
	if world == null or world.player == null:
		return
	_check -= delta
	if _check <= 0.0:
		_check = 0.25
		zone = zone_at(world, world.player.global_position, Game.hour())
	var want: String = LOOPS[zone][0] if LOOPS.has(zone) else ""
	for s: String in _players:
		var a: AudioStreamPlayer = _players[s]
		var target: float = LOOPS[zone][1] if s == want else SILENT
		a.volume_db = move_toward(a.volume_db, target, delta * (absf(SILENT) / FADE))
		if a.volume_db > SILENT + 1.0 and not a.playing:
			a.play()
		elif a.volume_db <= SILENT + 0.5 and a.playing:
			a.stop()
	_calls(delta)


## The odd far call: crows by day, a coyote at night, a timber creak in the mine.
func _calls(delta: float) -> void:
	_call_t -= delta
	if _call_t > 0.0:
		return
	_call_t = randf_range(25.0, 60.0)
	var p := world.player.global_position
	var h := Game.hour()
	var far := p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(28.0, 38.0) + Vector3.UP * 6.0
	if zone == "mine":
		Game.sfx("door_creak", p + Vector3(randf_range(-4, 4), 2.5, randf_range(-4, 4)), -16.0, 0.55)
	elif zone == "night":
		Game.sfx("coyote_howl", far, -6.0, randf_range(0.9, 1.1))
		_call_t += 30.0 # rarer than the crows
	elif zone == "street" and h >= DAY_CALLS.x and h < DAY_CALLS.y:
		Game.sfx("crow_caw", far, -4.0)
