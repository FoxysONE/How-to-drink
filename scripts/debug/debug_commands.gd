class_name DebugCommands
## LOT 7: playtest shortcuts (debug builds: F10 console, DebugConsole). Every command goes through Game, like play.
## Text commands so they can be typed, scripted and tested: run(world, "ending tycoon") -> answer line.

const HELP := "help | money N | rep X | xp N | day N | act 1-5 | event ID | evidence | signatures | vander_refused | " + \
	"fair | finale | ending ID | freeplay ID | endtime | report | quickstart | tp PLACE | inspect"
## LOT 9: the 30-minute playtest route (PLAYTEST_CHECKLIST.md) starts a mid-campaign day with money, the lasso,
## stock and a dirty floor, then `tp` hops between the new places. Debug builds only, like the whole console.
const QUICK_DAY := 12 ## Act II, a calm Thursday: after Ezra's plan, before the tornado (14) and the robberies
const QUICK_LEVEL := 6
const QUICK_MONEY := 600
const QUICK_STOCK := ["beer_classic", "beer_wheat", "beer_sheriff", "whiskey_cowboy", "whiskey_cactus"]
const QUICK_STAINS := [Vector3(-1.5, 0, -4.0), Vector3(1.2, 0, -6.5), Vector3(3.0, 0, -3.2)]
## tp places: [x, z, ray start y] in world space, or a Vector3 local to the mine (Mine.to_world)
const TP := {"saloon": [0.0, -2.8, 3.0], "cellar": [-1.6, -8.6, -1.2], "bank": "bank", "gunsmith": "gunsmith",
	"stable": "stable", "station": "station", "church": "church", "barber": "barber", "hotel": "hotel",
	"sheriff": "sheriff", "post_office": "post_office", "general_store": "general_store", "mine": Vector3(0.0, 0.0, -5.0)}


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
		"quickstart":
			return quickstart(world)
		"tp":
			return teleport(world, arg)
		"inspect":
			if world == null or world.story == null or Game.phase != Game.Phase.OPEN or world.story.inspector != null:
				return "inspect: open the saloon first (one inspector at a time)"
			world.story.start_inspection()
			return "the hygiene inspector is here"
	return "unknown command. " + HELP


static func _fair_tonight() -> void:
	if Game.story.ending != "":
		return
	Game.story.fair_day = Game.day
	Game.event = "fair"


## The quick route's start: day QUICK_DAY with Ezra's plan, level QUICK_LEVEL, money, the lasso (hotbar slot),
## the spirits license and stock, no tutorial, an ordinary day, a few stains for the broom. Only ever raises values.
static func quickstart(world: SaloonWorld) -> String:
	Game.tutorial = Game.TUTORIAL.size()
	Game.day = maxi(Game.day, QUICK_DAY)
	if Game.story.payments.is_empty():
		Game._grant_plan()
	var need := 0
	for lv in range(1, QUICK_LEVEL):
		need += Progression.xp_for(lv)
	Game.xp = maxi(Game.xp, need)
	Game.money = maxi(Game.money, QUICK_MONEY)
	Game.gear["lasso"] = true
	Lasso.sync_hotbar()
	if not Game.licenses.has("spirits"):
		Game.licenses.append("spirits")
	for id: String in QUICK_STOCK:
		if Game.DRINKS.has(id):
			Game.inventory[id] = maxi(Game.stock(id), 12)
	Game.event = ""
	for p: Vector3 in QUICK_STAINS:
		Game.add_stain(p, Stains.SPILL, 0.35)
	Game.money_changed.emit(Game.money)
	Game.upgrades_changed.emit()
	Game.phase_changed.emit(Game.phase)
	return "quickstart: day %d, level %d, $%d, lasso, spirits, stock, stains. tp %s" % [Game.day, Game.level(), Game.money, "|".join(TP.keys())]


## World position for a tp place (y = where the ground ray starts); Vector3.INF when unknown.
static func tp_spot(id: String) -> Vector3:
	var t: Variant = TP.get(id)
	if t is Array:
		return Vector3(t[0], t[2], t[1])
	if t is Vector3:
		return Mine.to_world(t) + Vector3(0, 40, 0)
	if t is String and Town.LOTS.has(t):
		var lot: Array = Town.LOTS[t]
		var rect: Array = lot[1]
		var z: float = rect[1] - 1.5 if lot[0].y > 8.0 else rect[3] + 1.5 # the street side of the lot
		var w := Town.at(Vector3(lot[0].x, 0, z))
		return Vector3(w.x, 40, w.z)
	return Vector3.INF


## Puts the player on the ground at a tp place (a ray down on the world layer). Not while riding.
static func teleport(world: SaloonWorld, id: String) -> String:
	var spot := tp_spot(id)
	if spot == Vector3.INF:
		return "tp: " + " ".join(TP.keys())
	if world == null or world.player == null:
		return "tp needs the game world"
	if TP[id] is String and world.buildings.has(TP[id]): # in front of the real door (the stable: inside, by the lasso)
		var e: Vector3 = world.buildings[TP[id]].entrance(id == "stable")
		spot = Vector3(e.x, e.y + 1.5, e.z)
	if world.player.mount:
		return "get off the horse first"
	var q := PhysicsRayQueryParameters3D.create(spot, spot - Vector3(0, 60, 0), 1)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return "tp %s: no ground" % id
	world.player.global_position = hit.position + Vector3(0, 0.05, 0)
	world.player.velocity = Vector3.ZERO
	return "tp %s (%.1f, %.1f, %.1f)" % [id, hit.position.x, hit.position.y, hit.position.z]
