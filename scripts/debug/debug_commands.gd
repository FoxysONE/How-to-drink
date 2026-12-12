class_name DebugCommands
## LOT 7: playtest shortcuts (debug builds: F10 console, DebugConsole). Every command goes through Game, like play.
## Text commands so they can be typed, scripted and tested: run(world, "ending tycoon") -> answer line.

const HELP := "help | money N | rep X | xp N | day N | act 1-5 | event ID | evidence | signatures | vander_refused | " + \
	"fair | finale | ending ID | freeplay ID | endtime | report"


static func run(world: SaloonWorld, line: String) -> String:
	var a := line.strip_edges().split(" ", false)
	if a.is_empty():
		return HELP
	var arg := a[1] if a.size() > 1 else ""
	match a[0]:
		"help":
			return HELP
		"money":
			Game.money += int(arg)
			Game.money_changed.emit(Game.money)
			return "money %d" % Game.money
		"rep":
			Game.change_reputation(float(arg))
			return "reputation %.2f" % Game.reputation
		"xp":
			Game.xp += int(arg)
			Game.add_xp("day")
			return "level %d" % Game.level()
		"day":
			Game.day = maxi(1, int(arg))
			Game.roll_event()
			return "day %d, event '%s'" % [Game.day, Game.event]
		"act":
			var i := clampi(int(arg), 1, Story.ACTS.size()) - 1
			Game.day = maxi(Game.day, int(Story.ACTS[i].day))
			Game.roll_event()
			return "act %d from day %d (story state not replayed)" % [i + 1, Game.day]
		"event":
			if not Game.EVENTS.has(arg):
				return "events: " + " ".join(Game.EVENTS.keys())
			Game.event = arg
			Game.phase_changed.emit(Game.phase) # the world re-reads today's event
			return "event %s today" % arg
		"evidence":
			for id: String in [Story.EVIDENCE_MAP, Story.EVIDENCE_DEED, Story.EVIDENCE_CONTRACT]:
				Game.add_evidence(id)
			return "evidence %d" % Game.story.evidence.size()
		"signatures":
			for id: String in ["ambrose", "hattie", "ezra", "aiyana", "council"]:
				Game.add_signature(id)
			return "signatures %d" % Game.story.signatures.size()
		"vander_refused":
			Game.set_story_flag("vander_refused")
			return "Vandermolen refused"
		"fair":
			_fair_tonight()
			return "the Fair is tonight (day %d)" % Game.day
		"finale":
			_fair_tonight()
			if world and world.story:
				world.story.start_fair_finale()
			return "finale started"
		"ending":
			if arg not in Story.ENDINGS:
				return "endings: " + " ".join(Story.ENDINGS)
			_fair_tonight()
			Game.debug_ending = arg
			if world and world.story:
				world.story.start_fair_finale()
				world.story.fair_done(true)
				return "ending %s: train, confrontation and ending screen" % arg
			return "ending %s: %s" % [arg, Game.fair_end(true, arg)]
		"freeplay":
			if arg not in Story.ENDINGS:
				return "endings: " + " ".join(Story.ENDINGS)
			Game.story.fair_day = Game.day
			Game.story.ending = arg
			Game.story.ending_day = Game.day
			return "free play after '%s' from tomorrow" % arg
		"endtime":
			if Game.phase == Game.Phase.OPEN:
				Game.day_time = Game.DAY_LENGTH - 1.0
				return "last call in a second"
			return "only while the saloon is open"
		"report":
			var p := Telemetry.export_report()
			return p if p != "" else "report failed"
	return "unknown command. " + HELP


static func _fair_tonight() -> void:
	if Game.story.ending != "":
		return
	Game.story.fair_day = Game.day
	Game.event = "fair"
