extends Node
## Global game state: economy, day cycle, upgrades, save/load, sound helper.
## Every state mutation goes through a function here so the co-op phase can make
## the host authoritative by wrapping these calls in one place.

signal money_changed(value: int)
signal reputation_changed(value: float)
signal phase_changed(phase: int)
signal day_ended(report: Dictionary)
signal notified(text: String)
signal upgrades_changed
signal train_arrived(slot: int)

const SAVE_VERSION := 1
const SAVE_DIR := "user://saves/"
const DAY_LENGTH := 240.0 ## real seconds of the open saloon (16:00 -> 24:00)
const PREP_LENGTH := 150.0 ## real seconds of the morning (06:00 -> 16:00)
const TRAINS := [8.5, 12.0, 15.5, 18.0, 21.5] ## arrival hours (the train stops 1.5 h)
const DAY_START := 6.0
const OPEN_HOUR := 16.0
const START_MONEY := 60
const GOAL_BONUS := 25

const DRINKS := {
	"cactus_fizz": {"name": "DRINK_CACTUS", "price": 6, "color": Color("8fa37e"), "icon": "res://assets/ui/icons/drink_cactus_fizz.png"},
	"sarsaparilla": {"name": "DRINK_SARSA", "price": 5, "color": Color("8a5a35"), "icon": "res://assets/ui/icons/drink_sarsaparilla.png"},
	"golden_dust": {"name": "DRINK_GOLDEN", "price": 9, "color": Color("e0b54a"), "icon": "res://assets/ui/icons/drink_golden_dust.png"},
}
const UPGRADES := {
	"extra_table": {"name": "UPG_TABLE", "desc": "UPG_TABLE_DESC", "costs": [120, 220]},
	"lanterns": {"name": "UPG_LANTERNS", "desc": "UPG_LANTERNS_DESC", "costs": [90]},
	"piano": {"name": "UPG_PIANO", "desc": "UPG_PIANO_DESC", "costs": [250]},
	"gold_sign": {"name": "UPG_SIGN", "desc": "UPG_SIGN_DESC", "costs": [160]},
}

enum Phase { PREP, OPEN, LAST_CALL, SUMMARY }

var money := START_MONEY
var reputation := 1.0
var day := 1
var upgrades := {}
var phase := Phase.PREP
var day_time := 0.0
var prep_time := 0.0
var forced_hour := -1.0 ## debug / capture: freezes the town clock when >= 0
var stats := {}
var friendship := {}  # resident id -> 0..1, grows with daily conversations
var _talked_day := {}
var total_stats := {"customers": 0, "earned": 0}
var ui_blocking := false # a menu owns the mouse: player input is ignored

var _sfx_cache := {}


func _ready() -> void:
	_begin_prep()


func _process(delta: float) -> void:
	if phase == Phase.PREP:
		prep_time = minf(prep_time + delta, PREP_LENGTH)
	elif phase == Phase.OPEN:
		day_time += delta
		if day_time >= DAY_LENGTH:
			last_call()


# ------------------------------------------------------------------ day cycle
func reset_new_game() -> void:
	money = START_MONEY
	reputation = 1.0
	day = 1
	upgrades = {}
	total_stats = {"customers": 0, "earned": 0}
	friendship = {}
	_begin_prep()
	upgrades_changed.emit()


func _begin_prep() -> void:
	phase = Phase.PREP
	day_time = 0.0
	prep_time = 0.0
	stats = {"customers": 0, "served": 0, "unhappy": 0, "revenue": 0, "tips": 0, "expenses": 0,
		"incidents": 0, "peaceful": 0, "satisfaction_sum": 0.0, "rep_start": reputation}
	phase_changed.emit(phase)
	money_changed.emit(money)
	reputation_changed.emit(reputation)


func open_saloon() -> void:
	if phase == Phase.PREP:
		phase = Phase.OPEN
		phase_changed.emit(phase)
		notify(tr("NOTE_OPEN"))


func last_call() -> void:
	if phase == Phase.OPEN:
		phase = Phase.LAST_CALL
		phase_changed.emit(phase)
		notify(tr("NOTE_LAST_CALL"))


## Called by the world once the last customer has left after last call.
func finish_day() -> Dictionary:
	if phase != Phase.LAST_CALL:
		return {}
	var goals := day_goals()
	var bonus := 0
	for g: Dictionary in goals:
		if g.value >= g.target:
			bonus += GOAL_BONUS
	var upkeep := 10 + 5 * upgrade_count()
	money += bonus - upkeep
	stats.expenses += upkeep
	var income: int = stats.revenue + stats.tips + bonus
	total_stats.customers += stats.customers
	total_stats.earned += income
	var report := {
		"day": day, "customers": stats.customers, "served": stats.served, "revenue": stats.revenue,
		"tips": stats.tips, "bonus": bonus, "expenses": stats.expenses, "wages": 0,
		"profit": income - stats.expenses,
		"satisfaction": (stats.satisfaction_sum / stats.served) if stats.served > 0 else 0.0,
		"rep_start": stats.rep_start, "reputation": reputation, "incidents": stats.incidents, "goals": goals,
	}
	phase = Phase.SUMMARY
	phase_changed.emit(phase)
	money_changed.emit(money)
	day_ended.emit(report)
	return report


func next_day(slot := "slot1") -> void:
	day += 1
	_begin_prep()
	if save_game(slot):
		notify(tr("NOTE_SAVED"))


func day_goals() -> Array:
	return [
		{"text": tr("GOAL_SERVE") % (3 + 2 * day), "target": 3 + 2 * day, "value": stats.served},
		{"text": tr("GOAL_EARN") % (30 + 20 * day), "target": 30 + 20 * day, "value": stats.revenue + stats.tips},
		{"text": tr("GOAL_PEACE"), "target": 1, "value": stats.peaceful},
	]


## Town clock: the morning runs 06:00 -> 16:00 while the saloon is closed, the open saloon
## 16:00 -> 24:00; the night is skipped (the next day starts at sunrise).
func hour() -> float:
	if forced_hour >= 0.0:
		return forced_hour
	match phase:
		Phase.PREP: return lerpf(DAY_START, OPEN_HOUR, prep_time / PREP_LENGTH)
		Phase.SUMMARY: return 24.0
		_: return lerpf(OPEN_HOUR, 24.0, clampf(day_time / DAY_LENGTH, 0.0, 1.0))


func clock_text() -> String:
	var minutes := int(hour() * 60.0)
	return "%02d:%02d" % [(minutes / 60) % 24, minutes % 60]


## Hour of the next arrival after `h` (the first one of the day when none is left).
static func next_train(h: float) -> float:
	for t: float in TRAINS:
		if t > h:
			return t
	return TRAINS[0]


static func hour_text(h: float) -> String:
	return "%02d:%02d" % [int(h) % 24, int((h - floor(h)) * 60.0)]


## Named part of the day, used by lighting, ambience and NPC routines.
static func period_of(h: float) -> String:
	if h < 5.5: return "night"
	if h < 8.0: return "sunrise"
	if h < 11.0: return "morning"
	if h < 14.0: return "noon"
	if h < 17.0: return "afternoon"
	if h < 19.0: return "sunset"
	if h < 20.5: return "dusk"
	return "night"


# ------------------------------------------------------------------ economy
func earn(amount: int, tip: int) -> void:
	money += amount + tip
	stats.revenue += amount
	stats.tips += tip
	money_changed.emit(money)


func spend(amount: int) -> bool:
	if amount > money:
		return false
	money -= amount
	stats.expenses += amount
	money_changed.emit(money)
	return true


## Forced cost (damage, sheriff): may push cash below zero.
func pay(amount: int) -> void:
	money -= amount
	stats.expenses += amount
	money_changed.emit(money)


const SHAVE_PRICE := 3

## Barber service: a fresh look once per day costs a little and charms the regulars.
func groom() -> bool:
	if stats.get("groomed", false) or not spend(SHAVE_PRICE):
		return false
	stats.groomed = true
	change_reputation(0.05)
	return true


## First conversation of the day with a resident: raises friendship. True if it changed.
func befriend(id: String) -> bool:
	if _talked_day.get(id, 0) == day:
		return false
	_talked_day[id] = day
	friendship[id] = minf(1.0, float(friendship.get(id, 0.0)) + 0.1)
	return true


func change_reputation(delta: float) -> void:
	reputation = clampf(reputation + delta, 0.0, 5.0)
	reputation_changed.emit(reputation)


func record_customer_served(satisfaction: float) -> void:
	stats.served += 1
	stats.satisfaction_sum += satisfaction
	change_reputation(0.06 * (satisfaction - 0.45))


func record_arrival() -> void:
	stats.customers += 1


func record_unhappy() -> void:
	stats.unhappy += 1
	change_reputation(-0.1)


func record_incident(peaceful: bool) -> void:
	stats.incidents += 1
	if peaceful:
		stats.peaceful += 1


func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func upgrade_count() -> int:
	var n := 0
	for k: String in upgrades:
		n += int(upgrades[k])
	return n


func next_upgrade_cost(id: String) -> int:
	var costs: Array = UPGRADES[id].costs
	var lvl := upgrade_level(id)
	return costs[lvl] if lvl < costs.size() else -1


func buy_upgrade(id: String) -> bool:
	var cost := next_upgrade_cost(id)
	if cost < 0:
		return false
	if not spend(cost):
		notify(tr("NOTE_NO_MONEY"))
		return false
	upgrades[id] = upgrade_level(id) + 1
	upgrades_changed.emit()
	notify(tr("NOTE_BOUGHT") % tr(UPGRADES[id].name))
	return true


func notify(text: String) -> void:
	notified.emit(text)


# ------------------------------------------------------------------ save/load
func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "money": money, "reputation": reputation, "day": day,
		"upgrades": upgrades, "total_stats": total_stats, "friendship": friendship, "saved_at": Time.get_datetime_string_from_system()}


func from_dict(d: Dictionary) -> bool:
	var v := int(d.get("version", 0))
	if v < 1 or v > SAVE_VERSION:
		return false
	money = int(d.get("money", START_MONEY))
	reputation = clampf(float(d.get("reputation", 1.0)), 0.0, 5.0)
	day = maxi(1, int(d.get("day", 1)))
	upgrades = {}
	var u = d.get("upgrades", {})
	if u is Dictionary:
		for k: String in u:
			if UPGRADES.has(k):
				upgrades[k] = clampi(int(u[k]), 0, UPGRADES[k].costs.size())
	var t = d.get("total_stats", {})
	if t is Dictionary:
		total_stats = {"customers": int(t.get("customers", 0)), "earned": int(t.get("earned", 0))}
	friendship = {}
	var f = d.get("friendship", {})
	if f is Dictionary:
		for k: String in f:
			friendship[k] = clampf(float(f[k]), 0.0, 1.0)
	_begin_prep()
	upgrades_changed.emit()
	return true


func save_path(slot: String) -> String:
	return SAVE_DIR + slot + ".json"


## Writes to a temp file first, then rotates the previous save into .bak.
func save_game(slot := "slot1") -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path := save_path(slot)
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	f.close()
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".tmp", path) == OK


func load_game(slot := "slot1") -> bool:
	var path := save_path(slot)
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var d = JSON.parse_string(FileAccess.get_file_as_string(p))
		if d is Dictionary and from_dict(d):
			if p != path:
				notify(tr("NOTE_SAVE_RESTORED"))
			return true
	return false


func has_save(slot := "slot1") -> bool:
	return FileAccess.file_exists(save_path(slot)) or FileAccess.file_exists(save_path(slot) + ".bak")


# ------------------------------------------------------------------ audio
func sfx(sound: String, at: Variant = null, volume_db := 0.0) -> void:
	var s: AudioStream = _sfx_cache.get(sound)
	if s == null:
		var p := "res://assets/audio/%s.wav" % sound
		if not ResourceLoader.exists(p):
			return
		s = load(p)
		_sfx_cache[sound] = s
	var host: Node = get_tree().current_scene if get_tree().current_scene else self
	var player: Node
	if at is Vector3:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 5.0
		p3.stream = s
		p3.volume_db = volume_db
		p3.pitch_scale = randf_range(0.92, 1.08)
		host.add_child(p3)
		p3.global_position = at
		player = p3
		p3.play()
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = s
		p2.volume_db = volume_db
		host.add_child(p2)
		player = p2
		p2.play()
	player.finished.connect(player.queue_free)


## Loads a wav and makes it loop over its whole length.
func looping_stream(sound: String) -> AudioStream:
	var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % sound).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s
