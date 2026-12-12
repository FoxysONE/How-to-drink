extends Node
## LOT 7: optional local playtest telemetry. Off by default (Settings.telemetry or `-- --telemetry`); nothing ever
## leaves the computer: one JSON per session and an exportable Markdown report in user://telemetry/.
## Recorded: play time, time per act, each day's economy / customers / satisfaction / goals / event, idle
## stretches (no input for IDLE_AFTER s while playing), FPS samples, script errors and warnings.

const DIR := "user://telemetry/"
const IDLE_AFTER := 8.0 ## seconds without input before the time counts as idle
const FPS_EVERY := 10.0

var session := {}
var _since_input := 0.0
var _fps_t := 0.0
var _day_t0 := 0.0
var _day_idle := 0.0
var _act := -1
var _logger: Object = null


func enabled() -> bool:
	return Settings.telemetry or "--telemetry" in OS.get_cmdline_user_args()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	reset_session()
	Game.day_ended.connect(_on_day_ended)
	Game.campaign_ended.connect(func(id: String) -> void: event("ending", {"id": id, "day": Game.day}))
	Game.leveled_up.connect(func(l: int) -> void: event("level", {"level": l, "day": Game.day}))
	Game.phase_changed.connect(_on_phase)
	if ClassDB.class_exists("Logger") and OS.has_method("add_logger"): # Godot 4.5+: count engine/script errors
		_logger = load("res://scripts/autoload/telemetry_logger.gd").new()
		OS.call("add_logger", _logger)


func reset_session() -> void:
	session = {"version": 1, "started": Time.get_datetime_string_from_system(), "build": ProjectSettings.get_setting("application/config/version", "dev"),
		"play_s": 0.0, "idle_s": 0.0, "acts": {}, "days": [], "events": [], "fps": [], "errors": [], "warnings": 0}
	_act = -1


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton \
			or (event is InputEventMouseMotion and event.relative.length() > 2.0):
		_since_input = 0.0


func _process(delta: float) -> void:
	if not enabled() or get_tree().paused or Game.phase == Game.Phase.SUMMARY:
		return
	session.play_s += delta
	_since_input += delta
	if _since_input > IDLE_AFTER:
		session.idle_s += delta
		_day_idle += delta
	var act := Story.act_index(Game.day, Game.level())
	if act != _act:
		_act = act
		event("act", {"act": act + 1, "day": Game.day})
	session.acts[str(act + 1)] = float(session.acts.get(str(act + 1), 0.0)) + delta
	_fps_t += delta
	if _fps_t >= FPS_EVERY:
		_fps_t = 0.0
		session.fps.append(snappedf(Engine.get_frames_per_second(), 0.1))


func _on_phase(p: int) -> void:
	if p == Game.Phase.OPEN:
		_day_t0 = float(session.play_s)
		_day_idle = 0.0


func event(kind: String, data := {}) -> void:
	if not enabled():
		return
	var e := data.duplicate()
	e.kind = kind
	e.t = snappedf(float(session.play_s), 0.1)
	session.events.append(e)


func error(text: String) -> void:
	if enabled() and session.errors.size() < 200:
		session.errors.append({"t": snappedf(float(session.play_s), 0.1), "day": Game.day, "text": text.left(300)})


func warning() -> void:
	if enabled():
		session.warnings = int(session.warnings) + 1


func _on_day_ended(r: Dictionary) -> void:
	if not enabled():
		return
	var met := 0
	var failed := []
	for g: Dictionary in r.get("goals", []):
		if g.value >= g.target:
			met += 1
		else:
			failed.append(String(g.text))
	session.days.append({"day": r.day, "act": Story.act_index(Game.day, Game.level()) + 1, "event": r.event,
		"customers": r.customers, "served": r.served, "revenue": r.revenue, "tips": r.tips, "bonus": r.bonus,
		"expenses": r.expenses, "wages": r.wages, "profit": r.profit, "money": Game.money, "bank": Game.bank, "loan": Game.loan,
		"satisfaction": snappedf(float(r.satisfaction), 0.01), "reputation": snappedf(Game.reputation, 0.01), "level": Game.level(),
		"incidents": r.incidents, "unhappy": r.unhappy, "wrong": r.wrong, "goals_met": met, "goals_total": r.get("goals", []).size(),
		"goals_failed": failed, "open_s": snappedf(float(session.play_s) - _day_t0, 0.1), "idle_open_s": snappedf(_day_idle, 0.1)})
	save()


## Writes the session JSON (overwritten as the session goes on). Returns its path or "".
func save() -> String:
	DirAccess.make_dir_recursive_absolute(DIR)
	var path := DIR + "session_%s.json" % String(session.started).replace(":", "-")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(session, "\t"))
	return path


## The playtest report (Markdown) next to the session JSON. Returns its absolute path or "".
func export_report() -> String:
	save()
	var path := DIR + "report_%s.md" % String(session.started).replace(":", "-")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(report_text(session))
	return ProjectSettings.globalize_path(path)


static func report_text(s: Dictionary) -> String:
	var days: Array = s.get("days", [])
	var lines := ["# HOW TO DRINK - playtest report", "", "Session %s, build %s." % [s.get("started", "?"), s.get("build", "?")], "",
		"## Time", "",
		"- Play time: %s, idle (no input > %d s): %s (%d %%)" % [_hms(s.play_s), int(IDLE_AFTER), _hms(s.idle_s), roundi(100.0 * s.idle_s / maxf(1.0, s.play_s))]]
	var acts: Dictionary = s.get("acts", {})
	for k: String in acts:
		lines.append("- Act %s: %s" % [k, _hms(acts[k])])
	lines += ["", "## Days", "", "| Day | Act | Event | Served/customers | Revenue+tips | Profit | Money | Satisf. | Rep | Goals | Open s | Idle s |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var served := 0
	var goals_met := 0
	var goals_total := 0
	var events := {}
	for d: Dictionary in days:
		lines.append("| %d | %d | %s | %d/%d | %d | %d | %d | %.2f | %.2f | %d/%d | %.0f | %.0f |" % [d.day, d.act, d.event if d.event != "" else "-",
			d.served, d.customers, int(d.revenue) + int(d.tips), d.profit, d.money, d.satisfaction, d.reputation, d.goals_met, d.goals_total, d.open_s, d.idle_open_s])
		served += int(d.served)
		goals_met += int(d.goals_met)
		goals_total += int(d.goals_total)
		var ev := String(d.event) if d.event != "" else "(ordinary)"
		events[ev] = int(events.get(ev, 0)) + 1
	lines += ["", "## Totals", "", "- Days: %d, customers served: %d, goals met: %d/%d" % [days.size(), served, goals_met, goals_total]]
	lines.append("- Events: " + ", ".join(events.keys().map(func(k: String) -> String: return "%s x%d" % [k, events[k]])))
	var fps: Array = s.get("fps", [])
	if not fps.is_empty():
		var lo: float = fps.min()
		var sum := 0.0
		for v: float in fps:
			sum += v
		lines.append("- FPS: mean %.0f, min %.0f (%d samples)" % [sum / fps.size(), lo, fps.size()])
	lines += ["", "## Milestones", ""]
	for e: Dictionary in s.get("events", []):
		lines.append("- %s %s %s" % [_hms(e.t), e.kind, JSON.stringify(e).replace("\"", "'")])
	var errs: Array = s.get("errors", [])
	lines += ["", "## Technical errors (%d, warnings %d)" % [errs.size(), int(s.get("warnings", 0))], ""]
	for e: Dictionary in errs:
		lines.append("- %s day %d: %s" % [_hms(e.t), e.day, e.text])
	return "\n".join(lines) + "\n"


static func _hms(sec: float) -> String:
	var s := int(sec)
	return "%dh%02dm%02ds" % [s / 3600, (s / 60) % 60, s % 60]


func _exit_tree() -> void:
	if enabled() and float(session.play_s) > 5.0:
		save()
