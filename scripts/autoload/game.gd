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
signal leveled_up(level: int)
signal layout_changed
signal staff_changed
signal saloon_renamed(display: String) ## the owner named the saloon (shown on the facade sign)
signal campaign_ended(ending: String) ## the Fair is over: the ending screen, then free play

const SAVE_VERSION := 3 ## v3: story state (Story)
const SAVE_DIR := "user://saves/"
var save_dir := SAVE_DIR ## the test suites point it at "user://test_saves/": they never touch the player's saloons
const DAY_LENGTH := 240.0 ## real seconds of the open saloon (16:00 -> 24:00)
const PREP_LENGTH := 150.0 ## real seconds of the morning (06:00 -> 16:00)
const TRAINS := [8.5, 12.0, 15.5, 18.0, 21.5] ## arrival hours (the train stops 1.5 h)
const DAY_START := 6.0
const OPEN_HOUR := 16.0
const START_MONEY := 60
const GOAL_BONUS := 25
const GOAL_SHARE := 0.6 ## share of the evening's capacity the customer goal asks for (serve_goal)
const SEAT_TURN := 75.0 ## seconds a seat stays taken (walk in, order, drink, leave)
const RUSH_GAIN := 1.25 ## the two train rushes add about a quarter more arrivals

var DRINKS: Dictionary = Catalog.table() ## all serveable drinks (see scripts/data/catalog.gd)
const UPGRADES := {
	"extra_table": {"name": "UPG_TABLE", "desc": "UPG_TABLE_DESC", "costs": [120, 220]},
	"lanterns": {"name": "UPG_LANTERNS", "desc": "UPG_LANTERNS_DESC", "costs": [90]},
	"piano": {"name": "UPG_PIANO", "desc": "UPG_PIANO_DESC", "costs": [250]},
	"gold_sign": {"name": "UPG_SIGN", "desc": "UPG_SIGN_DESC", "costs": [160]},
	# money sinks with a use (balance lot 2026-12-13, docs/ECONOMY.md)
	"rooms": {"name": "UPG_ROOMS", "desc": "UPG_ROOMS_DESC", "costs": [260, 380, 520]}, ## one more upstairs room let per level
	"brass_taps": {"name": "UPG_TAPS", "desc": "UPG_TAPS_DESC", "costs": [300, 560]},   ## mixing time x0.8, then x0.65
	"icebox": {"name": "UPG_ICEBOX", "desc": "UPG_ICEBOX_DESC", "costs": [340]},        ## cold drinks: +0.08 satisfaction
	"tobacco": {"name": "UPG_TOBACCO", "desc": "UPG_TOBACCO_DESC", "costs": [180]},     ## cigars and cigarettes on the bar, sold to customers (Customer.sell_smoke)
	"garden": {"name": "UPG_GARDEN", "desc": "UPG_GARDEN_DESC", "costs": [150, 230, 340]}, ## 4 weed beds a level behind the saloon (GardenYard)
	"garden_hide": {"name": "UPG_HIDE", "desc": "UPG_HIDE_DESC", "costs": [120, 200]}, ## 1 tall palisade, 2 corn rows: less smell, Amos finds less
	"homestead": {"name": "UPG_HOMESTEAD", "desc": "UPG_HOMESTEAD_DESC", "costs": [450, 650, 850, 1050, 1250], "free_play": true}, ## fund a family: one growth step sooner
}
const ROOM_RENT := 16        ## a night upstairs (+ 2 $ per reputation star)
const ROOM_LINEN := 3        ## washing and candles per let room and night
const TAPS_PREP := [1.0, 0.8, 0.65]
## Evenings the owner can book for tomorrow (an EVENTS id and its price). One booking at a time.
const BOOKINGS := {"festival": 170, "musician_visit": 90, "thirsty_miners": 130}

## Hireable staff (V0.8): daily wage (fictional $), saloon level needed, look, and what they take off your hands.
const STAFF := {
	"cleaner": {"name": "STAFF_CLEANER", "desc": "STAFF_CLEANER_DESC", "wage": 10, "level": 1, "arch": "commoner", "speed": 1.6},
	"waiter": {"name": "STAFF_WAITER", "desc": "STAFF_WAITER_DESC", "wage": 18, "level": 2, "arch": "hotelier", "speed": 1.8, "tip_share": 0.7},
	"musician": {"name": "STAFF_MUSICIAN", "desc": "STAFF_MUSICIAN_DESC", "wage": 14, "level": 3, "arch": "musician", "speed": 1.3},
	# not for hire: ruined Dr Quackenbush washes mugs for free after the tonic sabotage (works like the cleaner)
	"dishwasher": {"name": "STAFF_DISHWASHER", "desc": "STAFF_DISHWASHER_DESC", "wage": 0, "level": 99, "arch": "preacher", "speed": 1.2, "story": true},
}

## Daily events (V0.8): at most one per day, announced in the morning, never twice in a row, none on day 1.
## spawn: arrival interval multiplier, tips / patience multipliers; "goal": extra day goal [drink, count, bonus $].
## Weights per act: Story.EVENT_TABLE (GDD 5.3).
const EVENTS := {
	"festival": {"spawn": 0.7, "tips": 1.2},
	"sandstorm": {"spawn": 1.6, "patience": 1.3},
	"musician_visit": {"patience": 1.15},
	"famous_guest": {}, # a famous guest (VIP) arrives at 19:00
	"big_order": {"goal": ["golden_dust", 3, 40]},
	"thirsty_miners": {"spawn": 0.85, "tips": 1.1},
	"gold_rush": {"spawn": 0.5, "tips": 0.8}, # empty saloon until 18:00 (SaloonWorld), then dirty, disappointed diggers
	"photographer": {}, # StoryDirector: stand still 30 s at 19:00
	"love_letter": {}, # find the recipient (deliver_letter): a wedding festival tomorrow
	"raiders": {}, # Mondays (Story.raid_due): Mortimer's gang at 15:00 (Raid)
	"tornado": {"spawn": 1.3}, # day 14 + weighted (Story): prep from 14:00, then the passage (Tornado)
	"train_robbery": {}, # day 16 + weighted (Story): fake ladies on the 15:30 platform (TrainRobbery)
	"bank_robbery": {}, # day 23 + weighted (Story): the Gentleman scouts in the morning, robs the bank at 17:00 (BankRobbery)
	"delegation": {}, # day 18 (Story): the Tseheyo delegation, the barricade, the negotiation (Delegation)
	"nation_market": {"spawn": 0.85, "tips": 1.1}, # weighted after day 18: Tseheyo traders in town (Delegation, market mode)
	"vandermolen": {}, # first Act IV morning (Story.vander_day): the golden train, his offer (Vandermolen)
	"sabotage": {}, # Act IV after his offer was refused: one of Story.SABOTAGES (Sabotage)
	"election": {}, # day 25: the saloon is the polling station (votes)
	"fair": {"spawn": 0.6, "tips": 1.3},
	"train_party": {"spawn": 0.35, "tips": 1.2}, # day 6, the first Sunday train of Act II: three times the travellers
	"moustache": {"spawn": 0.9}, # day 12: Silas's contest, moustached customers order a double (Customer.deliver); the dog wins # the Governor's Fair (Story.fair_event): record evening, then the runaway train
}

var event := "" ## today's event id, "" = an ordinary day
const HELD_MAX := 4 ## important notes kept through a cutscene (the toast column holds 4)
var cutscenes := 0 ## cutscenes playing (notify holds, notify_minor drops)
var held_notes: Array[String] = []
var _layout_note := "" ## fit_layout_to_upstairs result, told once the world is up (SaloonWorld)
var debug_ending := "" ## DebugCommands: forces the next confrontation to this ending (not saved)
var _request_day := -1 ## special_order cache (one roll per day)
var _request := []
var seats := 0 ## seats in the saloon (SaloonWorld keeps it current; serve_capacity)
var fair_goal := Story.FAIR_TARGET ## customers to serve on the Fair evening (SaloonWorld sets Story.fair_target(seats))


## Picks the event of the day (deterministic per day so a reload keeps it). A delivered love letter
## forces tomorrow's festival (the wedding); a struggling player gets help events (catch-up, GDD 5.1).
func roll_event() -> void:
	var prev := event
	if money < 0 or reputation < Story.HELP_REP:
		if story.help == 0 and money < 0 and not story_flag("benefit_%d" % day): # broke: the town rallies once per slump
			set_story_flag("benefit_%d" % day)
			money += Story.BENEFIT # a gift, not takings: today's report stays honest
			money_changed.emit(money)
			notify(tr("NOTE_BENEFIT") % Story.BENEFIT)
		story.help = Story.HELP_DAYS
	event = Story.roll_event(day, level(), prev, story.help > 0, story)
	story.help = maxi(0, story.help - 1)
	if story_flag("wedding") and day >= 2 and not Story.blocks_random(day):
		story.flags.erase("wedding")
		event = "festival"
		notify(tr("NOTE_WEDDING"))
		return
	var booked := String(story.get("booked", ""))
	if booked != "":
		story.erase("booked")
		if not Story.blocks_random(day) and day > 1:
			event = booked
	_force_event()
	if event == "love_letter":
		notify(tr("EVT_LOVE_LETTER") % tr(Story.letter_clue(day)[1]))
	elif event == "sabotage":
		notify(tr("EVT_SABOTAGE_" + sabotage_kind().to_upper()))
	elif event != "":
		notify(tr("EVT_%s" % event.to_upper()))


## Debug builds only: `-- --force-event=<id>` (an EVENTS id, or "ambush" for every supply order) for playtests;
## `--force-event=sabotage=<kind>` picks a Story.SABOTAGES kind.
static func forced_event() -> String:
	if not OS.is_debug_build():
		return ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--force-event="):
			return a.trim_prefix("--force-event=")
	return ""


func _force_event() -> void:
	var f := forced_event().get_slice("=", 0)
	if EVENTS.has(f):
		event = f
		if f == "fair" and story.ending == "": # playtest: tonight is the Fair evening
			story.fair_day = day


## Today's event multiplier, plus the Tseheyo regulars (allied) and the price war (hotel beer at 1 $, or the special evening).
func event_mult(key: String) -> float:
	var m := float(EVENTS[event].get(key, 1.0)) if event != "" else 1.0
	if key == "spawn" and story_flag("nation_allied"):
		m *= Story.NATION_SPAWN
	if event == "sabotage" and sabotage_kind() == "price_war":
		if story_flag("special_%d" % day):
			m *= {"spawn": 0.8, "tips": 1.25}.get(key, 1.0)
		elif not story_flag("sabotage_%d" % day):
			m *= {"spawn": 1.6}.get(key, 1.0)
	return m


enum Phase { PREP, OPEN, LAST_CALL, SUMMARY }

var money := START_MONEY
var reputation := 1.0
var day := 1
var upgrades := {}
var phase := Phase.PREP
var day_time := 0.0
var prep_time := 0.0
var intro_pending := false ## set by the main menu's New game: SaloonWorld plays the arrival cinematic
var forced_hour := -1.0 ## debug / capture: freezes the town clock when >= 0
var rosalie_playing := false ## Rosalie is at the saloon piano now (TownSim): customers wait longer, like a hired musician
var stats := {}
var friendship := {}  # resident id -> 0..1, grows with daily conversations
var _talked_day := {}
var inventory := {}   # drink id -> servings on the shelf
var pantry := {}      # ingredient id -> units
var containers: Array = ["tankard", "pint", "shot"]
var licenses: Array = []
var bank := 0
var loan := 0
var brewing := {}     # drink id -> seconds left
var orders: Array = [] # crates in transit: {id, qty, trains}
var parcels: Array = [] # crates waiting at the station: {id, qty}
const TUTORIAL := ["moved", "held", "open", "served", "map", "buy", "progress"] ## first-day guide: one contextual hint at a time
var tutorial := TUTORIAL.size() ## step index; a new game starts at 0, old saves skip it
var furniture := {}   # item id -> owned count
var placed: Array = [] # free-placed furniture, see place_item
var _next_pid := 1
var build_active := false
var xp := 0
var minigame_best := {} # game id -> best score
var skills := {}        # skill id -> level
var spent_points := 0
var achievements := {}  # id -> true
var collection := {}    # drink id -> servings sold (the collection book)
var horse := {}         # the player's horse: {"x", "z", "yaw", "at": hitch id or ""} (Horse), saved
var arsenal := {}       # gunsmith goods (GunStock) -> owned count: guns once, ammunition by the box, saved
var gear := {}          # tools bought once ("lasso": Lasso.stable_hook) -> true, saved
var reserved := {}   # drink id -> customers waiting for it (runtime only)
var _rested_day := 0
var total_stats := {"customers": 0, "earned": 0}
var ui_blocking := false # a menu owns the mouse: player input is ignored
var clock_hold := false ## the town clock waits (the 15:30 stays at the platform during the train robbery)
var story := Story.fresh() ## act progress: signatures, evidence, flags, Ezra's payments (see Story)
var votes := [0, 0] ## election day: [saloon, Vandermolen] (runtime: a mid-day save restarts the day)
var leaked := 0 ## servings lost to today's leaking keg

var _sfx_cache := {}
var _sfx_playing := 0
const MAX_SFX := 24


func _ready() -> void:
	get_tree().auto_accept_quit = false
	_begin_prep()
	train_arrived.connect(_on_train)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		request_quit()


func _process(delta: float) -> void:
	if Net.is_client(): # co-op: the host's clock and brewing (Net state)
		return
	for id: String in brewing.keys():
		brewing[id] -= delta
		if brewing[id] <= 0.0:
			brewing.erase(id)
			inventory[id] = stock(id) + Catalog.BATCH
			notify_minor(tr("NOTE_BREWED") % [Catalog.BATCH, tr(DRINKS[id].name)])
	if clock_hold:
		pass
	elif phase == Phase.PREP:
		prep_time = minf(prep_time + delta, PREP_LENGTH)
	elif phase == Phase.OPEN:
		day_time += delta
		if day_time >= DAY_LENGTH:
			last_call()


# ------------------------------------------------------------------ day cycle
func reset_new_game() -> void:
	tips = []
	curios = []
	bonds = {}
	debug_ending = ""
	money = START_MONEY
	reputation = 1.0
	day = 1
	upgrades = {}
	total_stats = {"customers": 0, "earned": 0, "served": 0, "peaceful": 0}
	friendship = {}
	furniture = {}
	staff = {}
	event = ""
	placed = []
	_next_pid = 1
	tutorial = 0
	xp = 0
	minigame_best = {}
	skills = {}
	spent_points = 0
	achievements = {}
	collection = {}
	horse = {}
	arsenal = {}
	gear = {}
	stains = []
	saloon_name = ""
	buffs = {}
	inventory = {}
	pantry = {"wheat": 6, "hops": 6}
	containers = ["tankard", "pint", "shot"]
	licenses = []
	bank = 0
	loan = 0
	mine_day = 0
	garden = []
	weed_wet = 0
	weed = 0
	smell = 0.0
	joints_sold = 0
	weed_deal = ""
	amos_day = 0
	amos_report = {}
	doc_gift = false
	story = Story.fresh()
	brewing = {}
	orders = []
	parcels = []
	_begin_prep()
	upgrades_changed.emit()


func _begin_prep() -> void:
	phase = Phase.PREP
	clock_hold = false
	day_time = 0.0
	prep_time = 0.0
	votes = [0, 0]
	leaked = 0
	_force_event()
	stats = {"customers": 0, "served": 0, "unhappy": 0, "revenue": 0, "tips": 0, "expenses": 0,
		"incidents": 0, "peaceful": 0, "satisfaction_sum": 0.0, "rep_start": reputation, "wrong": 0, "rush_served": 0}
	phase_changed.emit(phase)
	money_changed.emit(money)
	reputation_changed.emit(reputation)


func open_saloon() -> void:
	if Net.forward(&"open_saloon", []): # co-op client: the host does it
		return
	if phase == Phase.PREP:
		phase = Phase.OPEN
		tutorial_event("open")
		autosave() # the morning's purchases and layout are kept even if the evening is never finished
		phase_changed.emit(phase)
		notify(tr("NOTE_OPEN"))
		if saloon_closed(): # the tonic deal: a lost day
			notify(tr("NOTE_TONIC_CLOSED"))
			last_call()


func last_call() -> void:
	if Net.forward(&"last_call", []): # co-op client: the host does it
		return
	if phase == Phase.OPEN:
		phase = Phase.LAST_CALL
		phase_changed.emit(phase)
		notify(tr("NOTE_LAST_CALL"))
		_act4_last_call()
		if tornado_tomorrow():
			notify(tr("TORNADO_WARN"))


## Called by the world once the last customer has left after last call.
func finish_day() -> Dictionary:
	if phase != Phase.LAST_CALL:
		return {}
	var goals := day_goals()
	var bonus := 0
	for g: Dictionary in goals:
		if g.value >= g.target:
			bonus += int(g.get("bonus", GOAL_BONUS))
	var upkeep := 10 + 5 * upgrade_count()
	var pay := wages()
	var rooms := rooms_let()
	var rent := rooms * room_rent()
	upkeep += rooms * ROOM_LINEN
	money += bonus + rent - upkeep - pay
	bank += int(bank * 0.03)
	loan += ceili(loan * 0.1)
	stats.expenses += upkeep
	stats.expenses += pay
	var income: int = stats.revenue + stats.tips + bonus + rent
	total_stats.customers += stats.customers
	total_stats.served += stats.served
	total_stats.peaceful += stats.peaceful
	add_xp("day")
	total_stats.earned += income
	var report := {
		"day": day, "customers": stats.customers, "served": stats.served, "revenue": stats.revenue,
		"tips": stats.tips, "bonus": bonus, "rent": rent, "rooms": rooms, "expenses": stats.expenses - pay, "wages": pay,
		"profit": income - stats.expenses,
		"satisfaction": (stats.satisfaction_sum / stats.served) if stats.served > 0 else 0.0,
		"rep_start": stats.rep_start, "reputation": reputation, "incidents": stats.incidents, "goals": goals,
		"event": event, "unhappy": stats.unhappy, "wrong": stats.get("wrong", 0), "rush_served": stats.get("rush_served", 0),
	}
	report.insights = day_insights(report, comfort())
	if saloon_closed():
		report.insights.insert(0, tr("INSIGHT_TONIC_CLOSED"))
	if tornado_tomorrow():
		report.insights.insert(0, tr("TORNADO_WARN"))
	phase = Phase.SUMMARY
	phase_changed.emit(phase)
	money_changed.emit(money)
	day_ended.emit(report)
	Net.day_ended(report) # co-op: the summary on every screen
	return report


func next_day(slot := "") -> void:
	if Net.forward(&"next_day", [slot]): # co-op client: the host does it
		return
	day += 1
	stains = Stains.overnight(stains) # spills dry out a little every night: no endless chore
	garden_overnight()
	stains_changed.emit()
	_story_morning()
	_begin_prep()
	roll_event()
	if save_game(slot):
		notify_minor(tr("NOTE_SAVED"))


## The day's customer goal: the first days keep the gentle ramp (3 + 2 x day), then it follows what the saloon
## can really serve in one evening (serve_capacity) so it stays reachable on day 30 as on day 200.
func serve_goal() -> int:
	return clampi(mini(3 + 2 * day, roundi(serve_capacity() * GOAL_SHARE)), 3, 3 + 2 * day)


## Customers the saloon can serve in one open evening: the lower of the arrivals (reputation, gold sign,
## skill, today's event, the two train rushes) and the seat turnover (a seat frees up every ~SEAT_TURN s).
func serve_capacity() -> float:
	var interval := 16.0 / (1.0 + reputation * 0.2) * event_mult("spawn") * arrival_mult()
	var arrivals := DAY_LENGTH / maxf(interval, 1.0) * RUSH_GAIN
	if event == "gold_rush":
		arrivals *= 0.75 # empty saloon until 18:00
	var s := seats if seats > 0 else 8
	return minf(arrivals, s * DAY_LENGTH / SEAT_TURN)


## Steady arrival speed-ups (gold sign, the customers skill, Dusty Spur growing in free play); < 1 = faster.
func arrival_mult() -> float:
	var m := 0.8 if upgrade_level("gold_sign") > 0 else 1.0
	m *= 1.0 - Story.GROWTH_STEP * Story.town_growth(day, story)
	return m / skill_mult("customers")


## Today's special order, the day's 4th goal: an event's exceptional order, or in free play a resident's
## request for a drink the saloon can sell [drink, count, bonus $, resident name or ""]. [] = none.
func special_order() -> Array:
	if event != "" and EVENTS[event].has("goal"):
		var g: Array = EVENTS[event].goal
		return [g[0], g[1], g[2], ""]
	if _request_day != day:
		_request_day = day
		_request = _roll_request()
	return _request


func _roll_request() -> Array:
	var roll := Story.request_roll(day, story)
	if roll.is_empty():
		return []
	var drinks: Array = Catalog.all_ids().filter(func(id: String) -> bool:
		return Catalog.lock_reason(id) == "" and Catalog.container_owned(id))
	var who: Array = Residents.ROSTER.filter(func(r: Dictionary) -> bool: return bool(r.get("drinker", true)))
	if drinks.is_empty() or who.is_empty():
		return []
	var id: String = drinks[int(float(roll[1]) * drinks.size()) % drinks.size()]
	var n := clampi(serve_goal() / 4, 3, 10)
	var price := int(Catalog.get_drink(id).get("price", 6))
	return [id, n, n * maxi(price, 5), String(who[int(roll[0]) % who.size()].name)]


## The money goal: the serve goal times what a served customer has really brought so far (price + tip),
## so it follows the menu and the prices instead of the calendar.
func earn_goal() -> int:
	var per := 8.0
	if int(total_stats.get("served", 0)) >= 10:
		per = clampf(float(total_stats.earned) / total_stats.served * 0.85, 5.0, 40.0)
	return clampi(mini(30 + 20 * day, roundi(serve_goal() * per / 5.0) * 5), 30, 30 + 20 * day)


func day_goals() -> Array:
	var sg := serve_goal()
	var eg := earn_goal()
	var goals := [
		{"text": tr("GOAL_SERVE") % sg, "target": sg, "value": stats.served},
		{"text": tr("GOAL_EARN") % eg, "target": eg, "value": stats.revenue + stats.tips},
		{"text": tr("GOAL_PEACE"), "target": 1, "value": stats.peaceful},
	]
	var g := special_order() # exceptional order or a resident's request: its own goal and bonus
	if not g.is_empty():
		var text := tr("GOAL_EVENT_ORDER") % [g[1], tr(DRINKS[g[0]].name), g[2]] if String(g[3]) == "" \
			else tr("GOAL_REQUEST") % [g[3], g[1], tr(DRINKS[g[0]].name), g[2]]
		goals.append({"text": text, "target": g[1], "value": int(stats.get("event_drinks", 0)), "bonus": g[2]})
	return goals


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
	if Net.forward(&"earn", [amount, tip]): # co-op client: the host does it
		return
	money += amount + tip
	stats.revenue += amount
	stats.tips += tip
	money_changed.emit(money)


func spend(amount: int) -> bool:
	if Net.forward(&"spend", [amount]): # co-op client: the host does it
		return true
	if amount > money:
		return false
	money -= amount
	stats.expenses += amount
	money_changed.emit(money)
	return true


## The cellar casino (Gamble, GambleTable): `delta` dollars won (or lost when negative). Not takings and not
## expenses: the day's report and its goals stay about the saloon.
func gamble(delta: int) -> void:
	if Net.forward(&"gamble", [delta]): # co-op client: the host does it
		return
	money += delta
	money_changed.emit(money)


## Forced cost (damage, sheriff): may push cash below zero.
func pay(amount: int) -> void:
	if Net.forward(&"pay", [amount]): # co-op client: the host does it
		return
	if has_buff("insured"):
		amount = amount / 2
	money -= amount
	stats.expenses += amount
	money_changed.emit(money)


## The mine (scripts/world/mine.gd): a few gold nuggets a day picked at the vein, pocket money
## (not saloon takings: today's report stays honest). Saved, so a reload never refills it; it refills every morning.
const MINE_NUGGET := 4
const MINE_DAILY := 3
var mine_day := 0
var mine_taken := 0


func mine_left() -> int:
	return MINE_DAILY - (mine_taken if mine_day == day else 0)


## Picks one nugget: returns the dollars earned (0 when the vein is worked out for today).
func mine_gold() -> int:
	if mine_left() <= 0:
		return 0
	if mine_day != day:
		mine_day = day
		mine_taken = 0
	mine_taken += 1 # a co-op client counts it too until the host's state (NET_KEYS) comes back
	if Net.forward(&"mine_gold", []): # co-op client: the host pays it
		return MINE_NUGGET
	money += MINE_NUGGET
	money_changed.emit(money)
	return MINE_NUGGET


## The weed garden behind the saloon (scripts/world/garden_yard.gd, owner request 2026-12-15): the "garden" upgrade
## opens GARDEN_PER_LEVEL beds a level. A seed bought at a sack is planted in an empty bed, watered once a day with
## the trough bucket; overnight a watered plant grows a day, a thirsty one dries out (dead after GARDEN_DRY_DEATH
## dry nights). A ripe plant is harvested onto the drying rack (weed_wet), dry by the morning (weed), and rolled
## into joints at the rolling table (Smoking "joint": smoked or sold to the customers who ask).
const WEED_STRAINS := {
	"desert": {"name": "STRAIN_DESERT", "days": 2, "yield": 2, "seed": 6},   ## Poussiere du Desert: quick, small
	"cactus": {"name": "STRAIN_CACTUS", "days": 3, "yield": 4, "seed": 10},  ## Vieux Cactus: the middle road
	"sheriff": {"name": "STRAIN_SHERIFF", "days": 4, "yield": 7, "seed": 18}, ## Kush du Sherif: slow, big harvest
}
const GARDEN_PER_LEVEL := 4
const GARDEN_DRY_DEATH := 2
var garden: Array = [] ## per bed: {"s": strain ("" = empty), "g": days grown, "w": watered today, "dry": dry nights}
var weed_wet := 0      ## harvested buds hanging on the rack, dry tomorrow
var weed := 0          ## dried weed, one joint each


func garden_beds() -> int:
	return upgrade_level("garden") * GARDEN_PER_LEVEL


func garden_plot(i: int) -> Dictionary:
	return garden[i] if i >= 0 and i < garden.size() and garden[i] is Dictionary else {}


## "" empty bed, "dead", "ready", "young" (half grown) or "sprout".
static func plot_stage(plot: Dictionary) -> String:
	var s := str(plot.get("s", ""))
	if not WEED_STRAINS.has(s):
		return ""
	if int(plot.get("dry", 0)) >= GARDEN_DRY_DEATH:
		return "dead"
	var g := int(plot.get("g", 0))
	var days: int = WEED_STRAINS[s].days
	if g >= days:
		return "ready"
	return "young" if g * 2 >= days else "sprout"


func _garden_size() -> void:
	while garden.size() < 3 * GARDEN_PER_LEVEL:
		garden.append({})


## Pays a seed of `strain` (the packet goes into the owner's hand: GardenYard).
func buy_seed(strain: String) -> bool:
	if Net.forward(&"buy_seed", [strain]): # co-op client: the host does it
		return true
	if not WEED_STRAINS.has(strain):
		return false
	if not spend(int(WEED_STRAINS[strain].seed)):
		notify_minor(tr("NOTE_NO_MONEY"))
		return false
	return true


func garden_plant(i: int, strain: String) -> bool:
	if Net.forward(&"garden_plant", [i, strain]): # co-op client: the host does it
		return true
	if i < 0 or i >= garden_beds() or not WEED_STRAINS.has(strain) or plot_stage(garden_plot(i)) != "":
		return false
	_garden_size()
	garden[i] = {"s": strain, "g": 0, "w": false, "dry": 0}
	return true


func garden_water(i: int) -> bool:
	if Net.forward(&"garden_water", [i]): # co-op client: the host does it
		return true
	var st := plot_stage(garden_plot(i))
	if st in ["", "dead", "ready"] or bool(garden[i].get("w", false)):
		return false
	garden[i].w = true
	return true


## Ripe: the buds go onto the rack (returns how many). Dead: the bed is cleared (0).
func garden_harvest(i: int) -> int:
	if Net.forward(&"garden_harvest", [i]): # co-op client: the host does it
		return 0
	var st := plot_stage(garden_plot(i))
	if st != "ready" and st != "dead":
		return 0
	var got: int = WEED_STRAINS[garden[i].s].yield if st == "ready" else 0
	weed_wet += got
	garden[i] = {}
	return got


func roll_joint() -> bool:
	if Net.forward(&"roll_joint", []): # co-op client: the host does it
		return true
	if weed <= 0:
		return false
	weed -= 1
	return true


## Every night (next_day): watered plants grow a day, thirsty ones dry out, the rack's harvest is dry.
func garden_overnight() -> void:
	for i in garden.size():
		var st := plot_stage(garden_plot(i))
		if st == "" or st == "dead":
			continue
		var plot: Dictionary = garden[i]
		if bool(plot.get("w", false)):
			plot.g = int(plot.g) + 1
			plot.dry = 0
		elif st != "ready": # a ripe plant waits for the harvest without water
			plot.dry = int(plot.get("dry", 0)) + 1
		plot.w = false
	weed += weed_wet
	weed_wet = 0
	smell_night()
	if day == DOC_DAY:
		notify(tr("NOTE_DOC_ARRIVED"))
	if amos_due(smell, weed_deal, _day_roll(7919)):
		amos_search()


# ---------------------------------------------------------------- lot C: the town notices
## Doc Hempley (a charlatan with a wagon of "remedies") parks behind the saloon on DOC_DAY: the garden upgrade opens
## and his first packet is free. The garden smells (smell, 0..100): growing plants every night (less behind the
## garden_hide palisade and corn), every joint sold. Past SMELL_CHECK, Sheriff Amos may come and sniff around in the
## morning: a nuisance fine and plants "taken for analysis". After VANDER_SALES joints sold, Mayor Vandermolen wants
## his cut of the "remedy": pay (VANDER_CUT of each joint, Amos looks the other way) or refuse (Amos comes more).
const DOC_DAY := 3
## Numbers measured with tests/garden_balance.tscn: a small garden is nearly safe, the big one needs the palisade,
## the corn or the mayor.
const SMELL_STAGE := {"sprout": 0.5, "young": 1.5, "ready": 3.0}
const SMELL_SALE := 1.0
const SMELL_NIGHT_KEEP := 0.6 ## the share of yesterday's smell still in the air in the morning
const SMELL_CHECK := 35.0
const SMELL_AFTER_SEARCH := 10.0
const AMOS_FINE := 25
const HIDE_SMELL := [1.0, 0.6, 0.3]  ## plant smell factor per garden_hide level
const HIDE_SEIZE := [0.5, 0.34, 0.0] ## share of the living plants Amos takes per garden_hide level
const VANDER_SALES := 6
const VANDER_CUT := 0.2
const REFUSED_ODDS := 2.0 ## Amos comes this much more often once the mayor was refused
var smell := 0.0
var joints_sold := 0
var weed_deal := "" ## "" not yet, "offer" (Vandermolen waits in the yard), "paid", "refused"
var amos_day := 0       ## the morning Amos last searched the yard (he stands there that day)
var amos_report := {}   ## that search: {"seized": plants, "fine": $}
var doc_gift := false   ## Doc Hempley's free packet already given


func _day_roll(salt: int) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash(day * salt) # the same on every machine and every reload
	return r.randf()


func smell_night() -> void:
	var add := 0.0
	for i in garden.size():
		add += float(SMELL_STAGE.get(plot_stage(garden_plot(i)), 0.0))
	add *= HIDE_SMELL[clampi(upgrade_level("garden_hide"), 0, 2)]
	smell = clampf(smell * SMELL_NIGHT_KEEP + add, 0.0, 100.0)


## Whether Amos searches the yard this morning (`roll` 0..1): never with Vandermolen's protection.
static func amos_due(s: float, deal: String, roll: float) -> bool:
	if deal == "paid" or s < SMELL_CHECK:
		return false
	var chance := clampf(0.3 + (s - SMELL_CHECK) / 40.0, 0.0, 1.0) * (REFUSED_ODDS if deal == "refused" else 1.0)
	return roll < chance


## Amos's morning search: a fine for the smell, the ripest plants taken "for analysis" (none behind the corn).
func amos_search() -> void:
	var living: Array = []
	for i in garden.size():
		var st := plot_stage(garden_plot(i))
		if st in ["sprout", "young", "ready"]:
			living.append(i)
	living.sort_custom(func(a: int, b: int) -> bool: return int(garden[a].g) > int(garden[b].g))
	var take := ceili(living.size() * float(HIDE_SEIZE[clampi(upgrade_level("garden_hide"), 0, 2)]))
	for k in take:
		garden[living[k]] = {}
	pay(AMOS_FINE)
	smell = SMELL_AFTER_SEARCH
	amos_day = day
	amos_report = {"seized": take, "fine": AMOS_FINE}
	notify(tr("NOTE_AMOS_SEARCH") % [take, AMOS_FINE])


## A joint sold at a table (Customer.smoke_sold, on the host): the saloon smells, the mayor counts, takes his cut.
func joint_sold(paid: int) -> void:
	joints_sold += 1
	smell = minf(100.0, smell + SMELL_SALE)
	if weed_deal == "paid":
		pay(roundi(paid * VANDER_CUT))
	elif weed_deal == "" and joints_sold >= VANDER_SALES:
		weed_deal = "offer"
		notify(tr("NOTE_VANDER_WEED"))


func weed_answer(choice: String) -> void:
	if Net.forward(&"weed_answer", [choice]): # co-op client: the host does it
		return
	if weed_deal == "offer" and choice in ["paid", "refused"]:
		weed_deal = choice


func take_doc_gift() -> bool:
	if Net.forward(&"take_doc_gift", []): # co-op client: the host does it
		return not doc_gift
	if doc_gift or day < DOC_DAY:
		return false
	doc_gift = true
	return true


const SHAVE_PRICE := 3
const TONIC_PRICE := 10
const INSURANCE_PRICE := 20
const COURIER_PRICE := 15
var buffs := {}   # name -> day it was bought (valid that day only)


# ------------------------------------------------------------------ progression
func level() -> int:
	return Progression.level_for(xp)


func skill_points() -> int:
	return level() - 1 - spent_points


func skill(id: String) -> int:
	return int(skills.get(id, 0))


## Multiplier from a skill (1 + level * effect).
func skill_mult(id: String) -> float:
	return 1.0 + skill(id) * float(Progression.SKILLS[id][2])


func add_xp(kind: String) -> void:
	if Net.forward(&"add_xp", [kind]): # co-op client: the host does it
		return
	var before := level()
	xp += int(Progression.XP.get(kind, 0))
	var after := level()
	for l in range(before + 1, after + 1):
		var bonus := Progression.LEVEL_BONUS_MONEY * (3 if l % 5 == 0 else 1)
		money += bonus
		money_changed.emit(money)
		notify(tr("NOTE_LEVEL") % [l, bonus])
		leveled_up.emit(l)
	_check_achievements()


func spend_skill_point(id: String) -> bool:
	if Net.forward(&"spend_skill_point", [id]): # co-op client: the host does it
		return true
	if not Progression.SKILLS.has(id) or skill_points() <= 0 or skill(id) >= Progression.SKILL_MAX:
		return false
	skills[id] = skill(id) + 1
	spent_points += 1
	return true


func stat_value(stat: String) -> int:
	match stat:
		"served": return int(total_stats.get("served", 0)) + int(stats.get("served", 0))
		"peaceful": return int(total_stats.get("peaceful", 0)) + int(stats.get("peaceful", 0))
		"collection": return collection.size()
		"days": return day
		"level": return level()
		"curios": return curios.size()
		"bonds": return bonds.values().filter(func(b: Dictionary) -> bool: return int(b.step) >= Bonds.CHAPTERS).size()
		"friends": return friendship.values().filter(func(f: float) -> bool: return f >= 1.0).size()
		"bank_lasso": return 1 if story_flag("bank_by_lasso") else 0
		"earned": return int(total_stats.get("earned", 0)) + int(stats.get("revenue", 0)) + int(stats.get("tips", 0))
	return 0


func _check_achievements() -> void:
	for id: String in Progression.ACHIEVEMENTS:
		var a: Array = Progression.ACHIEVEMENTS[id]
		if not achievements.has(id) and stat_value(a[2]) >= int(a[3]):
			achievements[id] = true
			money += int(a[5])
			money_changed.emit(money)
			notify(tr("NOTE_ACHIEVEMENT") % tr(a[0]))


## Result of a mini-game: best score, XP, and a small house prize (no stake is ever taken).
func finish_minigame(id: String, score: int) -> void:
	if Net.forward(&"finish_minigame", [id, score]): # co-op client: the host does it
		return
	minigame_best[id] = maxi(int(minigame_best.get(id, 0)), score)
	var prize := score / Minigames.PRIZE_DIV
	money += prize
	money_changed.emit(money)
	add_xp("minigame")
	if score >= 100:
		add_xp("minigame")
	notify_minor(tr("NOTE_MINIGAME") % [score, prize])
	if id == "memory" and story_flag("piano_duel_%d" % day): # Rosalie's piano duel against the brass band
		counter_sabotage()


## A drink was served: collection book, XP.
func record_drink(id: String, perfect: bool) -> void:
	if Net.forward(&"record_drink", [id, perfect]): # co-op client: the host does it
		return
	var so := special_order()
	if not so.is_empty() and id == so[0]:
		stats.event_drinks = int(stats.get("event_drinks", 0)) + 1
	if not collection.has(id):
		collection[id] = 0
		if collection.size() > 3: # the three house taps are not "discoveries"
			add_xp("new_drink")
	collection[id] = int(collection[id]) + 1
	add_xp("serve")
	if perfect:
		add_xp("serve_perfect")


func tutorial_event(name: String) -> void:
	if Net.forward(&"tutorial_event", [name]): # co-op client: the host does it
		return
	if tutorial < TUTORIAL.size() and TUTORIAL[tutorial] == name:
		tutorial += 1
		sfx("coin", null, -8.0)
		if tutorial == TUTORIAL.size():
			money += 30
			money_changed.emit(money)
			notify(tr("TUT_FINISHED"))


# ------------------------------------------------------------------ furniture layout
func buy_furniture(id: String) -> bool:
	if Net.forward(&"buy_furniture", [id]): # co-op client: the host does it
		return true
	if not Furniture.ITEMS.has(id) or level() < Furniture.unlock_level(id) or not _pay(deal(Furniture.ITEMS[id][2])):
		return false
	furniture[id] = int(furniture.get(id, 0)) + 1
	return true


## Entries of `placed`: {id, item, x, y, z, rot, mat}. `id` is unique and stable (undo/redo and nodes use it).
func free_count(item: String) -> int:
	var n := int(furniture.get(item, 0))
	for e: Dictionary in placed:
		if e.item == item:
			n -= 1
	return n


func place_item(item: String, pos: Vector3, rot: float, mat: int, id := 0) -> int:
	if not Furniture.ITEMS.has(item) or free_count(item) <= 0:
		return 0
	if id == 0:
		id = _next_pid
		if Net.is_client(): # co-op: ids of this player's pieces never meet the host's
			id = maxi(id, 1) + (Net.my_id() % 100000 + 1) * 1000
	if Net.forward(&"place_item", [item, pos, rot, mat, id]): # shown here at once, confirmed by the host's next state
		_layout_hold = Time.get_ticks_msec() + LAYOUT_HOLD_MS
	_next_pid = maxi(_next_pid, id) + 1
	placed.append({"id": id, "item": item, "x": pos.x, "y": pos.y, "z": pos.z, "rot": rot, "mat": clampi(mat, 0, Furniture.VARIANTS.size() - 1)})
	layout_changed.emit()
	return id


const LAYOUT_HOLD_MS := 1500 ## co-op client: the host's layout is ignored this long after a local edit
var _layout_hold := 0


func placed_index(id: int) -> int:
	for i in placed.size():
		if placed[i].id == id:
			return i
	return -1


func remove_placed(id: int) -> Dictionary:
	var i := placed_index(id)
	if i < 0:
		return {}
	if Net.forward(&"remove_placed", [id]):
		_layout_hold = Time.get_ticks_msec() + LAYOUT_HOLD_MS
	var e: Dictionary = placed[i]
	placed.remove_at(i)
	layout_changed.emit()
	return e


func comfort() -> int:
	var c := 0
	for e: Dictionary in placed:
		c += int(Furniture.ITEMS[e.item][3])
	return mini(c, Furniture.COMFORT_CAP)


func has_buff(name: String) -> bool:
	return int(buffs.get(name, 0)) == day


func tip_mult() -> float:
	return (1.3 if has_buff("tonic") else 1.0) * (Story.POOR_TIPS if day <= int(story.poor_until) else 1.0) * skill_mult("style") * (1.0 + comfort() * Furniture.COMFORT_STEP) * event_mult("tips")


func buy_buff(name: String, price: int) -> bool:
	if Net.forward(&"buy_buff", [name, price]): # co-op client: the host does it
		return true
	if has_buff(name) or not _pay(price):
		return false
	buffs[name] = day
	return true


## Stable courier: crates in transit reach the station right away.
func courier() -> bool:
	if Net.forward(&"courier", []): # co-op client: the host does it
		return true
	if orders.is_empty() or not _pay(COURIER_PRICE):
		return false
	for o: Dictionary in orders:
		parcels.append({"id": o.id, "qty": o.qty})
	orders = []
	notify(tr("NOTE_PARCEL"))
	return true


## Barber service: a fresh look once per day costs a little and charms the regulars.
## The gunsmith's counter (GunStock): a gun is bought once, ammunition by the box.
func has_gear(id: String) -> bool:
	return gear.has(id)


## A tool bought once (the lasso at the stable): false when already owned or too expensive.
func buy_gear(id: String, price: int) -> bool:
	if Net.forward(&"buy_gear", [id, price]): # co-op client: the host does it
		return true
	if gear.has(id) or not _pay(price):
		return false
	gear[id] = true
	return true


func buy_gun(id: String) -> bool:
	if Net.forward(&"buy_gun", [id]): # co-op client: the host does it
		return true
	if not GunStock.ITEMS.has(id) or (not GunStock.is_ammo(id) and arsenal.has(id)):
		return false
	if not _pay(GunStock.price(id)):
		return false
	arsenal[id] = int(arsenal.get(id, 0)) + 1
	return true


func groom() -> bool:
	if Net.forward(&"groom", []): # co-op client: the host does it
		return true
	if stats.get("groomed", false) or not spend(SHAVE_PRICE):
		return false
	stats.groomed = true
	change_reputation(0.05)
	return true


# ---------------------------------------------------------------- tips, curiosities, regulars' stories
var tips: Array = []    ## GuideTips already shown
var curios: Array = []  ## Curios found (ids)
var bonds := {}         ## resident id -> {"step": chapters heard, "day": the last one's day, "end": "A" | "B" | ""}


## A curiosity picked up in town (Curios): pocket money, and a prize for the whole set.
func take_curio(id: String) -> bool:
	if Net.forward(&"take_curio", [id]): # co-op client: the host does it
		return not id in curios
	if not Curios.ITEMS.has(id) or id in curios:
		return false
	curios.append(id)
	earn(Curios.REWARD, 0)
	add_xp("new_drink")
	if curios.size() == Curios.ITEMS.size():
		earn(Curios.SET_REWARD, 0)
		notify(tr("NOTE_CURIO_ALL") % Curios.SET_REWARD)
	return true


## The next chapter of a regular's story is ready: warm enough, and not the same day as the last one.
func bond_ready(id: String) -> bool:
	if not Bonds.STORIES.has(id):
		return false
	var b: Dictionary = bonds.get(id, {})
	var step := int(b.get("step", 0))
	return step < Bonds.CHAPTERS and float(friendship.get(id, 0.0)) >= float(Bonds.WARMTH[step]) - 0.001 and int(b.get("day", 0)) < day


## Chapter heard. The last one closes on the owner's answer: "A" pays, "B" raises the reputation.
func bond_advance(id: String, answer := "") -> void:
	if Net.forward(&"bond_advance", [id, answer]): # co-op client: the host does it
		return
	if not bond_ready(id):
		return
	var step := int(bonds.get(id, {}).get("step", 0)) + 1
	if step == Bonds.CHAPTERS and not answer in ["A", "B"]:
		return
	bonds[id] = {"step": step, "day": day, "end": answer if step == Bonds.CHAPTERS else ""}
	add_xp("chat")
	if step == Bonds.CHAPTERS:
		if answer == "A":
			earn(Bonds.REWARD, 0)
		else:
			change_reputation(Bonds.REPUTATION)


## First conversation of the day with a resident: raises friendship. True if it changed.
func befriend(id: String) -> bool:
	if Net.forward(&"befriend", [id]): # co-op client: the host does it
		return true
	if _talked_day.get(id, 0) == day:
		return false
	_talked_day[id] = day
	friendship[id] = minf(1.0, float(friendship.get(id, 0.0)) + 0.1)
	add_xp("chat")
	return true


func change_reputation(delta: float) -> void:
	if Net.forward(&"change_reputation", [delta]): # co-op client: the host does it
		return
	reputation = clampf(reputation + delta, 0.0, 5.0)
	reputation_changed.emit(reputation)


func record_customer_served(satisfaction: float) -> void:
	if Net.forward(&"record_customer_served", [satisfaction]): # co-op client: the host does it
		return
	stats.served += 1
	if is_rush():
		stats.rush_served = int(stats.get("rush_served", 0)) + 1
	tutorial_event("served")
	if event == "election" and satisfaction >= Story.VOTE_PERFECT:
		votes[0] += 1
	stats.satisfaction_sum += satisfaction
	change_reputation(0.06 * (satisfaction - 0.45))


var staff := {} ## role -> 1 while hired


## Hiring pays the first day's wage at once; then wages are paid at each day's close.
func hire(role: String) -> bool:
	if Net.forward(&"hire", [role]): # co-op client: the host does it
		return true
	if not STAFF.has(role) or staff.has(role) or level() < int(STAFF[role].level) or not _pay(int(STAFF[role].wage)):
		return false
	staff[role] = 1
	staff_changed.emit()
	return true


func dismiss(role: String) -> void:
	if Net.forward(&"dismiss", [role]): # co-op client: the host does it
		return
	if staff.erase(role):
		staff_changed.emit()


func wages() -> int:
	var w := 0
	for r: String in staff:
		w += int(STAFF[r].wage)
	return w


func record_wrong_drink() -> void:
	if Net.forward(&"record_wrong_drink", []): # co-op client: the host does it
		return
	stats.wrong = int(stats.get("wrong", 0)) + 1


## Rush windows (clock hours): the 18:00 and 21:30 trains fill the saloon for about an hour.
const RUSHES := [Vector2(18.2, 19.4), Vector2(21.6, 22.6)]


func is_rush(h := -1.0) -> bool:
	var t := hour() if h < 0.0 else h
	if phase != Phase.OPEN:
		return false
	for r: Vector2 in RUSHES:
		if t >= r.x and t < r.y:
			return true
	return false


## Up to three plain-language causes for the day's result, most important first (day summary).
static func day_insights(r: Dictionary, comfort_now: int) -> Array[String]:
	var out: Array[String] = []
	if int(r.get("unhappy", 0)) > 0:
		out.append(TranslationServer.translate("INS_UNHAPPY") % int(r.unhappy))
	if int(r.get("wrong", 0)) > 0:
		out.append(TranslationServer.translate("INS_WRONG") % int(r.wrong))
	if int(r.get("incidents", 0)) > 0 and int(r.get("unhappy", 0)) == 0:
		out.append(TranslationServer.translate("INS_TROUBLE"))
	if int(r.get("rush_served", 0)) > 0:
		out.append(TranslationServer.translate("INS_RUSH") % int(r.rush_served))
	if String(r.get("event", "")) != "":
		out.append(TranslationServer.translate("INS_EVENT_%s" % String(r.event).to_upper()))
	if comfort_now == 0 and int(r.get("served", 0)) >= 3:
		out.append(TranslationServer.translate("INS_COMFORT"))
	if float(r.get("satisfaction", 0.0)) >= 0.8 and int(r.get("served", 0)) >= 3:
		out.append(TranslationServer.translate("INS_GREAT"))
	if out.is_empty():
		out.append(TranslationServer.translate("INS_STEADY"))
	return out.slice(0, 3)


func record_arrival() -> void:
	if Net.forward(&"record_arrival", []): # co-op client: the host does it
		return
	stats.customers += 1


func record_unhappy() -> void:
	if Net.forward(&"record_unhappy", []): # co-op client: the host does it
		return
	stats.unhappy += 1
	if event == "election":
		votes[1] += 1
	change_reputation(-0.1)


func record_incident(peaceful: bool) -> void:
	if Net.forward(&"record_incident", [peaceful]): # co-op client: the host does it
		return
	stats.incidents += 1
	if peaceful:
		add_xp("incident")
		stats.peaceful += 1


func upgrade_level(id: String) -> int:
	return int(upgrades.get(id, 0))


func upgrade_count() -> int:
	var n := 0
	for k: String in upgrades:
		if k != "homestead": # the town's houses, not the saloon's upkeep
			n += int(upgrades[k])
	return n


func next_upgrade_cost(id: String) -> int:
	var costs: Array = UPGRADES[id].costs
	var lvl := upgrade_level(id)
	return costs[lvl] if lvl < costs.size() else -1


## Upstairs rooms let tonight: one per "rooms" level, filled when the saloon has a name (rep >= 1.5).
func rooms_let() -> int:
	return upgrade_level("rooms") if reputation >= 1.5 else 0


func room_rent() -> int:
	return ROOM_RENT + roundi(2.0 * reputation)


func prep_mult() -> float:
	return TAPS_PREP[upgrade_level("brass_taps")]


## Books tomorrow's evening (BOOKINGS): paid now, it replaces tomorrow's random event (story days keep theirs).
func book_event(id: String) -> bool:
	if Net.forward(&"book_event", [id]): # co-op client: the host does it
		return true
	if not BOOKINGS.has(id) or String(story.get("booked", "")) != "":
		return false
	if not _pay(BOOKINGS[id]):
		return false
	story.booked = id
	notify_minor(tr("NOTE_BOOKED") % tr("BOOK_" + id.to_upper()))
	return true


## Why an upgrade cannot be bought yet ("" = it can): the homestead fund waits for free play.
func upgrade_lock(id: String) -> String:
	if id == "garden" and day < DOC_DAY:
		return "UPG_AFTER_DOC" # Doc Hempley brings the seeds
	if id == "garden_hide" and upgrade_level("garden") <= 0:
		return "UPG_NEED_GARDEN"
	if UPGRADES[id].get("free_play", false) and String(story.get("ending", "")) == "":
		return "UPG_AFTER_FAIR"
	return ""


func buy_upgrade(id: String) -> bool:
	if Net.forward(&"buy_upgrade", [id]): # co-op client: the host does it
		return true
	var cost := next_upgrade_cost(id)
	if cost < 0 or upgrade_lock(id) != "":
		return false
	if not spend(cost):
		notify_minor(tr("NOTE_NO_MONEY"))
		return false
	upgrades[id] = upgrade_level(id) + 1
	if id == "homestead":
		story.funded = upgrade_level(id)
	upgrades_changed.emit()
	notify_minor(tr("NOTE_BOUGHT") % tr(UPGRADES[id].name))
	return true


# ------------------------------------------------------------------ economy (all fictional)
const LICENSES := {"spirits": {"price": 150, "rep": 2.0}, "legendary": {"price": 400, "rep": 3.5}}
const LOAN_STEP := 100
const LOAN_MAX := 300
const REST_PRICE := 4
const CRATE := 12 ## servings per crate ordered at the post office (20% cheaper than the store)


func stock(id: String) -> int:
	return 999 if DRINKS[id].infinite else int(inventory.get(id, 0))


## Price after the negotiation skill.
func deal(price: int) -> int:
	return maxi(1, int(round(price * (1.0 - 0.04 * skill("negotiation")))))


func _pay(price: int) -> bool:
	if spend(price):
		tutorial_event("buy")
		return true
	notify_minor(tr("NOTE_NO_MONEY"))
	return false


func buy_servings(id: String) -> bool:
	if Net.forward(&"buy_servings", [id]): # co-op client: the host does it
		return true
	if Catalog.lock_reason(id) != "" or DRINKS[id].infinite or not _pay(Catalog.pack_price(id)):
		return false
	inventory[id] = stock(id) + Catalog.PACK
	return true


func buy_ingredient(id: String) -> bool:
	if Net.forward(&"buy_ingredient", [id]): # co-op client: the host does it
		return true
	if not Catalog.INGREDIENTS.has(id) or not Catalog.ingredient_unlocked(id) or not _pay(Catalog.ing_pack_price(id)):
		return false
	pantry[id] = int(pantry.get(id, 0)) + Catalog.PACK
	return true


func buy_container(id: String) -> bool:
	if Net.forward(&"buy_container", [id]): # co-op client: the host does it
		return true
	if containers.has(id) or not Catalog.CONTAINERS.has(id) or not _pay(Catalog.CONTAINERS[id][1]):
		return false
	containers.append(id)
	return true


## Starts mixing a batch. Returns "" or a localisation key explaining the refusal.
func start_mix(id: String) -> String:
	if Net.forward(&"start_mix", [id]): # co-op client: the host does it
		return ""
	var d: Dictionary = DRINKS[id]
	if d.infinite or Catalog.lock_reason(id) != "":
		return "LOCK_GENERIC"
	if brewing.has(id):
		return "MIX_BUSY"
	if not Catalog.container_owned(id):
		return "MIX_NO_GLASS"
	for ing: String in d.recipe:
		if int(pantry.get(ing, 0)) < int(d.recipe[ing]):
			return "MIX_NO_INGREDIENTS"
	for ing: String in d.recipe:
		pantry[ing] = int(pantry[ing]) - int(d.recipe[ing])
	brewing[id] = float(d.prep) * prep_mult()
	add_xp("mix")
	return ""


func reserve(id: String, delta: int) -> void:
	reserved[id] = maxi(0, int(reserved.get(id, 0)) + delta)


func take_serving(id: String) -> bool:
	if Net.forward(&"take_serving", [id]): # co-op client: the host does it
		return true
	if DRINKS[id].infinite:
		var c: int = mini(int(DRINKS[id].tap_cost), money) # keg refill; never blocks the player
		money -= c
		stats.expenses += c
		money_changed.emit(money)
		return true
	if stock(id) <= 0:
		return false
	inventory[id] = stock(id) - 1
	return true


func crate_price(id: String) -> int:
	return deal(int(round(Catalog.get_drink(id).buy * CRATE * 0.8)))


func order_crate(id: String) -> bool:
	if Net.forward(&"order_crate", [id]): # co-op client: the host does it
		return true
	if Catalog.lock_reason(id) != "" or DRINKS[id].infinite or not _pay(crate_price(id)):
		return false
	var o := {"id": id, "qty": CRATE, "trains": 1}
	if Story.ambushed(day, level(), orders.size()) or forced_event() == "ambush":
		o.ambush = true # bandits on the west road (StoryDirector): spot them before the train or lose part of it
		o.trains = 2 # "the wagon is running late"
		notify(tr("NOTE_AMBUSH_WARN"))
	orders.append(o)
	return true


func _on_train(_slot: int) -> void:
	var left: Array = []
	for o: Dictionary in orders:
		o.trains -= 1
		if o.trains <= 0:
			var lost := Story.ambush_loss(o.id, o.qty) if o.get("ambush", false) else 0
			if o.get("ambush", false):
				notify(tr("NOTE_AMBUSH_LOST") % lost if lost > 0 else tr("NOTE_AMBUSH_FLOUR"))
			parcels.append({"id": o.id, "qty": o.qty - lost})
			notify(tr("NOTE_PARCEL"))
		else:
			left.append(o)
	orders = left


func collect_parcels() -> int:
	if Net.forward(&"collect_parcels", []): # co-op client: the host does it
		return 0
	var n := 0
	for p: Dictionary in parcels:
		inventory[p.id] = stock(p.id) + int(p.qty)
		n += int(p.qty)
	parcels = []
	return n


func buy_license(id: String) -> bool:
	if Net.forward(&"buy_license", [id]): # co-op client: the host does it
		return true
	var l: Dictionary = LICENSES[id]
	if licenses.has(id) or reputation < l.rep or not _pay(l.price):
		return false
	licenses.append(id)
	return true


func deposit(n: int) -> bool:
	if Net.forward(&"deposit", [n]): # co-op client: the host does it
		return true
	if n <= 0 or n > money:
		return false
	money -= n
	bank += n
	money_changed.emit(money)
	return true


func withdraw(n: int) -> bool:
	if Net.forward(&"withdraw", [n]): # co-op client: the host does it
		return true
	if n <= 0 or n > bank:
		return false
	bank -= n
	money += n
	money_changed.emit(money)
	return true


func borrow() -> bool:
	if Net.forward(&"borrow", []): # co-op client: the host does it
		return true
	if loan + LOAN_STEP > LOAN_MAX:
		return false
	loan += LOAN_STEP
	money += LOAN_STEP
	money_changed.emit(money)
	return true


func repay(n: int) -> bool:
	if Net.forward(&"repay", [n]): # co-op client: the host does it
		return true
	n = mini(n, loan)
	if n <= 0 or n > money:
		return false
	money -= n
	loan -= n
	money_changed.emit(money)
	return true


## Night at the hotel: skips the rest of the morning.
func rest() -> bool:
	if Net.forward(&"rest", []): # co-op client: the host does it
		return true
	if phase != Phase.PREP or prep_time >= PREP_LENGTH - 1.0 or not _pay(REST_PRICE):
		return false
	prep_time = PREP_LENGTH
	return true


func donate() -> bool:
	if Net.forward(&"donate", []): # co-op client: the host does it
		return true
	if _rested_day == day or not _pay(10):
		return false
	_rested_day = day
	change_reputation(0.1)
	return true


# ------------------------------------------------------------------ story
func story_flag(id: String) -> bool:
	return story.flags.has(id)


func set_story_flag(id: String) -> void:
	story.flags[id] = true


## A notable's "act of support" (GDD section 2); false when already given or the 5 are in.
func add_signature(id: String) -> bool:
	if story.signatures.has(id) or story.signatures.size() >= Story.SIGNATURES_MAX:
		return false
	story.signatures.append(id)
	notify(tr("NOTE_SIGNATURE") % [story.signatures.size(), Story.SIGNATURES_MAX])
	return true


## End of Act I: Ezra's plan (3 fixed payments) on the morning after day 5; late payments are recorded
## (StoryDirector puts SEIZED labels on tables until they are paid).
func _story_morning() -> void:
	if day == Story.LOAN_OFFER_DAY + 1 and story.payments.is_empty():
		_grant_plan()
	_tonic_morning()
	_pact_morning()
	if day <= int(story.ghost_until):
		change_reputation(Story.GHOST_REP)
		notify(tr("NOTE_GHOST_TALK"))
	if day == int(story.loco_day):
		notify(tr("NOTE_LOCO_CHURCH"))
	if int(story.vander_day) == 0 and Story.act_index(day, level()) >= 3 and not Story.events(day).any(func(e: String) -> bool: return e in Story.MANDATORY):
		story.vander_day = day # Act IV: Vandermolen's golden train this morning
	if Story.debris_expired(day, story):
		story.debris = []
		notify(tr("NOTE_DEBRIS_GONE"))
	if int(story.fair_day) == 0 and story.ending == "" and Story.act_index(day, level()) >= 4:
		story.fair_day = Story.fair_date(day) # Act V: the Governor's Fair is announced
		notify(tr("NOTE_FAIR_ANNOUNCED") % story.fair_day)
	match Story.fair_event(day, story):
		"fair_prep":
			notify(tr("NOTE_FAIR_PREP"))
		"fair_eve":
			notify(tr("NOTE_FAIR_EVE"))
		"fair":
			notify(tr("NOTE_FAIR_DAY") % fair_goal)
	_free_play_morning()
	for i: int in Story.missed_payments(day, story.payments):
		story.payments[i] = Story.Pay.MISSED
		set_story_flag("missed_payment_%d" % (i + 1))
		notify(tr("NOTE_PAYMENT_MISSED") % Story.payment_due(i, story))


## Free play (LOT 4): the ending's Monday perk, Dusty Spur growing, the resident's request of the day.
func _free_play_morning() -> void:
	var ending := String(story.ending)
	if ending == "" or day <= int(story.ending_day):
		return
	if Story.weekday(day) == 0 and Story.ENDING_PERKS.has(ending):
		var p: Array = Story.ENDING_PERKS[ending]
		money += int(p[0])
		money_changed.emit(money)
		if float(p[1]) > 0.0:
			change_reputation(float(p[1]))
		notify(tr("PERK_" + ending.to_upper()) % int(p[0]))
	var growth := Story.town_growth(day, story)
	if growth > int(story.get("growth", 0)):
		story.growth = growth
		notify(tr("NOTE_TOWN_GROW_%d" % growth))
	var r := special_order()
	if not r.is_empty() and String(r[3]) != "":
		notify(tr("NOTE_REQUEST") % [r[3], r[1], tr(DRINKS[r[0]].name)])


## Ezra hands over the cash and the plan. Saves that skipped the day-6 morning (older builds) get it on load,
## with the payments already past due waived (marked paid) rather than missed.
func _grant_plan() -> void:
	story.payments = []
	for p: Array in Story.PAYMENTS:
		story.payments.append(Story.Pay.PAID if int(p[0]) < day else Story.Pay.PENDING)
	money += Story.LOAN_GRANT
	var i := Story.next_payment(story.payments)
	if i >= 0:
		notify(tr("NOTE_LOAN_PLAN") % [Story.LOAN_GRANT, Story.PAYMENTS[i][1], Story.PAYMENTS[i][0]])


## Dr Quackenbush's Miracle Tonic (GDD 4.5): opens with Act II; the tonic's aftermath and the dishwasher's days.
func _tonic_morning() -> void:
	if Story.tonic_due(day, level(), story):
		start_tonic()
	var since := day - int(story.tonic_day)
	if story.tonic_path == "accept" and since >= 1 and since <= Story.TONIC_CLOSED_AFTER:
		change_reputation(-Story.TONIC_REP_DROP)
		notify(tr("NOTE_TONIC_SHERIFF") if since == Story.TONIC_CLOSED_AFTER else tr("NOTE_TONIC_WORSE"))
	if int(story.quack_days) > 0:
		story.quack_days -= 1
		if story.quack_days == 0:
			dismiss("dishwasher")
			notify(tr("NOTE_QUACK_GONE"))


func start_tonic() -> void:
	if int(story.tonic) == Story.Tonic.NONE:
		story.tonic = Story.Tonic.SYMPTOMS
		notify(tr("NOTE_TONIC_START"))


## The crate of flasks behind the stable is found: Quackenbush makes his offer.
func tonic_found() -> void:
	if int(story.tonic) == Story.Tonic.SYMPTOMS:
		story.tonic = Story.Tonic.DILEMMA


## The player's answer to "50 % for you, my friend" (StoryDirector plays the scene). False if not offered.
func tonic_choice(path: String) -> bool:
	if int(story.tonic) != Story.Tonic.DILEMMA or not path in Story.TONIC_PATHS:
		return false
	story.tonic = Story.Tonic.DONE
	story.tonic_path = path
	story.tonic_day = day
	if path == "accept":
		earn(Story.TONIC_CASH, 0)
		notify(tr("NOTE_TONIC_ACCEPT") % Story.TONIC_CASH)
		return true
	add_signature("hattie")
	set_story_flag("honest_tonic")
	change_reputation(Story.TONIC_REP[path])
	notify(tr("NOTE_TONIC_" + path.to_upper()))
	if path == "sabotage":
		story.quack_days = Story.QUACK_DAYS
		staff["dishwasher"] = 1
		staff_changed.emit()
	return true


## Mr. Brimstone is at the bar (StoryDirector): his offer stands until answered (he comes back the next nights).
func pact_offer() -> void:
	if Net.forward(&"pact_offer", []):
		return
	if int(story.pact) == Story.Pact.NONE:
		story.pact = Story.Pact.OFFERED


## The owner's answer (Story.PACT_PATHS). False if no offer is open.
func pact_choice(path: String) -> bool:
	if Net.forward(&"pact_choice", [path]):
		return false
	if int(story.pact) != Story.Pact.OFFERED or not path in Story.PACT_PATHS:
		return false
	match path:
		"sign", "cards_lost":
			story.pact = Story.Pact.SIGNED
			story.pact_day = day + Story.PACT_DEBT_DAYS
			set_story_flag("pact_signed")
			if path == "sign":
				earn(Story.PACT_CASH, 0)
				change_reputation(Story.PACT_REP)
				notify(tr("NOTE_PACT_SIGNED") % [Story.PACT_CASH, Story.PACT_DEBT_DAYS])
			else:
				notify(tr("NOTE_PACT_LOST") % Story.PACT_DEBT_DAYS)
		"refuse":
			story.pact = Story.Pact.REFUSED
			change_reputation(Story.PACT_REFUSE_REP)
			notify(tr("NOTE_PACT_REFUSED"))
		"cards_won":
			story.pact = Story.Pact.BEATEN
			set_story_flag("brimstone_beaten")
			earn(Story.PACT_WIN_CASH, 0)
			change_reputation(Story.PACT_WIN_REP)
			notify(tr("NOTE_PACT_BEATEN") % Story.PACT_WIN_CASH)
	return true


## The morning the debt falls due: he was there before dawn, half the till is gone.
func _pact_morning() -> void:
	if int(story.pact) != Story.Pact.SIGNED or day < int(story.pact_day):
		return
	var debt := Story.pact_debt(money)
	money -= debt
	money_changed.emit(money)
	story.pact = Story.Pact.PAID
	notify(tr("NOTE_PACT_COLLECTED") % debt)


## True on the day the sheriff closes the saloon (the accepted tonic deal).
func saloon_closed() -> bool:
	return day == Story.tonic_closed_day(story)


## The misaddressed love letter (GDD 4.9): true when `id` is today's recipient (tomorrow: the wedding festival).
func deliver_letter(id: String) -> bool:
	var flag := "letter_%d" % day
	if event != "love_letter" or story_flag(flag) or id != Story.letter_clue(day)[0]:
		return false
	set_story_flag(flag)
	set_story_flag("wedding")
	change_reputation(0.1)
	notify(tr("NOTE_LETTER_DONE"))
	return true


## Iduna's recruitment (Sister Adaeze): tell IDUNA_MEN men they were chosen, so she can refuse them all.
const IDUNA_MEN := 3
const IDUNA_REWARD := 30


func iduna_start() -> void:
	if Net.forward(&"iduna_start"): # co-op client: the host does it
		return
	set_story_flag("iduna_quest")


func iduna_count() -> int:
	return story.flags.keys().filter(func(k: String) -> bool: return k.begins_with("iduna_m_")).size()


## A man told he was chosen. False if the quest is not running, he is not a man of the roster, or already told.
func iduna_recruit(id: String) -> bool:
	if Net.forward(&"iduna_recruit", [id]): # co-op client: the host does it
		return true
	if not story_flag("iduna_quest") or story_flag("iduna_done") or story_flag("iduna_m_" + id) \
			or id in Residents.WOMEN or Residents.get_data(id).is_empty() or iduna_count() >= IDUNA_MEN:
		return false
	set_story_flag("iduna_m_" + id)
	return true


## Back to Adaeze with enough believers: she refuses them, the owner is paid.
func iduna_finish() -> bool:
	if Net.forward(&"iduna_finish"): # co-op client: the host does it
		return true
	if story_flag("iduna_done") or iduna_count() < IDUNA_MEN:
		return false
	set_story_flag("iduna_done")
	money += IDUNA_REWARD # a gift, not takings
	money_changed.emit(money)
	change_reputation(0.1)
	friendship["adaeze"] = minf(1.0, float(friendship.get("adaeze", 0.0)) + 0.3)
	notify(tr("NOTE_IDUNA_DONE") % IDUNA_REWARD)
	return true


## The photographer's verdict (StoryDirector): a sharp photo is hung in the saloon for good.
func photo_result(sharp: bool) -> void:
	set_story_flag("photo_%d" % day)
	if sharp:
		set_story_flag("photo")
		change_reputation(0.1)
	notify(tr("NOTE_PHOTO_OK" if sharp else "NOTE_PHOTO_BLUR"))


## Every bandit on the west road spotted: the delayed crates arrive whole.
func clear_ambush() -> void:
	for o: Dictionary in orders:
		o.erase("ambush")
	notify(tr("NOTE_AMBUSH_CLEAR"))


## Monday raid repelled (Raid): bounty, reputation, one more bandage on Mortimer's poster; `tip` when
## the whole gang got its coffee break; the sheriff's way pays half (Amos keeps the rest "for the forms").
func raid_won(tip: int, sheriff: bool) -> int:
	set_story_flag("raid_%d" % day)
	story.raids_won = int(story.get("raids_won", 0)) + 1
	var bounty := Story.raid_bounty(day, level()) / (2 if sheriff else 1)
	earn(0, bounty + tip)
	change_reputation(Story.RAID_REP)
	notify(tr("NOTE_RAID_WON") % (bounty + tip))
	return bounty + tip


## The gang reached the till: they take a fair share of the cash.
func raid_lost() -> int:
	set_story_flag("raid_%d" % day)
	var loss := Story.raid_loss(money)
	money -= loss
	money_changed.emit(money)
	change_reputation(-Story.RAID_REP / 2.0)
	notify(tr("NOTE_RAID_LOST") % loss)
	return loss


## Tobias the farmer, the evening before (GDD 4.2): "My hens are laying upside down. Tornado tomorrow."
## Predicts tomorrow's roll with the catch-up test the morning will run.
func tornado_tomorrow() -> bool:
	var help: bool = int(story.help) > 0 or money < 0 or reputation < Story.HELP_REP
	return Story.roll_event(day + 1, level(), event, help, story) == "tornado"


## The funnel has crossed the street (Tornado): unfinished prep breaks tables, debris lands around town.
func tornado_passed(open_windows: int, barrels_out: int, bessie_tied: bool) -> int:
	set_story_flag("tornado_%d" % day)
	var dmg := Story.tornado_damage(open_windows, barrels_out, bessie_tied)
	story.broken = mini(int(story.broken) + dmg, Story.TORNADO_BROKEN_MAX)
	story.tornado_day = day
	story.debris = Story.tornado_debris(day, bessie_tied)
	notify(tr("NOTE_TORNADO_DAMAGE") % [dmg, Story.REPAIR_COST] if dmg > 0 else tr("NOTE_TORNADO_SAFE"))
	return dmg


## Something that landed (Story.DEBRIS): sold or handed back for cash, the longhorn mount kept as decor.
func take_debris(id: String) -> bool:
	if not story.debris.has(id):
		return false
	story.debris.erase(id)
	var cash: int = Story.DEBRIS[id]
	if id == "longhorn":
		furniture["longhorn"] = int(furniture.get("longhorn", 0)) + 1
		notify(tr("NOTE_DEBRIS_DECOR"))
	else:
		earn(0, cash)
		notify(tr("NOTE_DEBRIS_" + id.to_upper()) % cash)
	return true


func repair_table() -> bool:
	if Net.forward(&"repair_table", []): # co-op client: the host does it
		return true
	if int(story.broken) <= 0 or not _pay(Story.REPAIR_COST):
		return false
	story.broken -= 1
	notify_minor(tr("NOTE_REPAIRED"))
	return true


## A piece of evidence against Vandermolen (GDD 2); false when already in the journal.
func add_evidence(id: String) -> bool:
	if story.evidence.has(id) or story.evidence.size() >= Story.EVIDENCE_MAX:
		return false
	story.evidence.append(id)
	notify(tr("NOTE_EVIDENCE") % [tr("EVIDENCE_" + id.to_upper()), story.evidence.size(), Story.EVIDENCE_MAX])
	return true


## "You're no lady!" (TrainRobbery): true when the passenger was one of Mortimer's men; a real lady is outraged.
func accuse_passenger(fake: bool) -> bool:
	if not fake:
		change_reputation(-Story.ACCUSE_REP)
	return fake


## Every fake lady unmasked: the safe opens (evidence 1 the first time), bounty and reputation.
func train_robbery_won() -> int:
	set_story_flag("train_%d" % day)
	story.train_retry = 0
	earn(0, Story.TRAIN_BOUNTY)
	change_reputation(Story.TRAIN_REP)
	notify(tr("NOTE_TRAIN_WON") % Story.TRAIN_BOUNTY)
	add_evidence(Story.EVIDENCE_MAP)
	return Story.TRAIN_BOUNTY


## The fakes stayed aboard and stole the locomotive (by the church tomorrow). Evidence 1 still missing: they try again.
func train_robbery_lost() -> void:
	set_story_flag("train_%d" % day)
	story.loco_day = day + 1
	if not story.evidence.has(Story.EVIDENCE_MAP):
		story.train_retry = day + Story.RETRY_AFTER
	notify(tr("NOTE_TRAIN_LOST"))


## The Gentleman's preparations, reset on each robbery day.
func bank_preps() -> Array:
	if int(story.bank_day) != day:
		story.bank_day = day
		story.bank_drinks = 0
		story.bank_prep = []
	return story.bank_prep


## One more drink for the Gentleman at the bar; returns the count (BANK_SLEEP = asleep over his notebook).
func bank_serve() -> int:
	bank_preps()
	story.bank_drinks = mini(int(story.bank_drinks) + 1, Story.BANK_SLEEP)
	return story.bank_drinks


## A preparation (Story.BANK_PREPS): the notebook needs him asleep, everything else needs the notebook read
## (Amos believes nothing without it). False when refused or already done.
func bank_prepare(id: String) -> bool:
	var p := bank_preps()
	if p.has(id) or not id in Story.BANK_PREPS or story_flag("bank_%d" % day):
		return false
	if id == "notebook" and int(story.bank_drinks) < Story.BANK_SLEEP:
		return false
	if id != "notebook" and not p.has("notebook"):
		return false
	p.append(id)
	return true


## 17:00 is over (BankRobbery). Stopped: bounty by outcome; the first time also evidence 3, Ezra's confession (signature 4)
## and his gratitude (next payment -30 %). Gold gone: low tips for POOR_DAYS days, and (evidence missing) he comes back.
## `method`: how he was caught (Story.BANK_METHODS), kept apart from the outcome: flag "bank_by_<method>".
func bank_robbery_end(outcome: String, method := "") -> int:
	set_story_flag("bank_%d" % day)
	if method in Story.BANK_METHODS and outcome != "nothing":
		set_story_flag("bank_by_" + method)
		_check_achievements()
	var bounty: int = Story.BANK_BOUNTY[outcome]
	change_reputation(Story.BANK_REP[outcome])
	if outcome == "nothing":
		story.poor_until = day + Story.POOR_DAYS
		if not story.evidence.has(Story.EVIDENCE_CONTRACT):
			story.bank_retry = day + Story.RETRY_AFTER
		notify(tr("NOTE_BANK_LOST"))
		return 0
	story.bank_retry = 0
	earn(0, bounty)
	if outcome == "flour":
		story.ghost_until = day + Story.GHOST_DAYS
	notify(tr("NOTE_BANK_WON_" + outcome.to_upper()) % bounty)
	if add_evidence(Story.EVIDENCE_CONTRACT):
		add_signature("ezra")
		var i := Story.next_payment(story.payments)
		if i >= 0:
			set_story_flag("ezra_discount_%d" % i)
			notify(tr("NOTE_EZRA_DISCOUNT") % Story.payment_due(i, story))
	return bounty


# ------------------------------------------------------------------ slice 7: the Nation, Vandermolen, sabotages, election
## The delegation leaves (Delegation): `score` = Story.negotiation_score, `listened` = "do what Vandermolen's telegram says".
## Alliance: signature 3 and evidence 2 the first time, the ingredients and regulars unless the town chased them before.
## Otherwise they are chased: no ingredients for the rest of the game, and (evidence 2 missing) they come back to talk.
func nation_result(score: int, listened: bool) -> bool:
	set_story_flag("delegation_%d" % day)
	if not listened and score >= Story.NEGO_PASS:
		story.nation_retry = 0
		if not story_flag("nation_chased"):
			set_story_flag("nation_allied")
		change_reputation(Story.NATION_REP)
		notify(tr("NOTE_NATION_ALLIED") if story_flag("nation_allied") else tr("NOTE_NATION_TALKED"))
		if add_evidence(Story.EVIDENCE_DEED):
			add_signature("aiyana")
		return true
	if not story_flag("nation_allied"):
		set_story_flag("nation_chased")
	change_reputation(-Story.NATION_CHASED_REP)
	if not story.evidence.has(Story.EVIDENCE_DEED):
		story.nation_retry = day + Story.NATION_RETRY
	notify(tr("NOTE_NATION_CHASED"))
	return false


## Market day, allied: Aiyana's basket of honey and sage (once per visit).
func nation_gift() -> bool:
	if not story_flag("nation_allied") or story_flag("gift_%d" % day):
		return false
	set_story_flag("gift_%d" % day)
	for id: String in Story.NATION_INGREDIENTS:
		pantry[id] = int(pantry.get(id, 0)) + Story.NATION_GIFT
	notify(tr("NOTE_NATION_GIFT") % [Story.NATION_GIFT, Story.NATION_GIFT])
	return true


## Vandermolen's offer: refuse (the sabotages start) or sell for VANDER_OFFER $ (flag vander_sold: the "Sold!" ending, slice 8).
func vandermolen_choice(sell: bool) -> bool:
	if Story.vander_met(story):
		return false
	if sell:
		set_story_flag("vander_sold")
		earn(0, Story.VANDER_OFFER)
		notify(tr("NOTE_VANDER_SOLD"))
	else:
		set_story_flag("vander_refused")
		notify(tr("NOTE_VANDER_REFUSED"))
	return true


func sabotage_kind() -> String:
	var f := forced_event()
	if f.begins_with("sabotage=") and f.get_slice("=", 1) in Story.SABOTAGES:
		return f.get_slice("=", 1)
	return Story.sabotage_kind(day)


## True while today's sabotage is running (not countered, the fine not paid).
func sabotage_active() -> bool:
	return event == "sabotage" and not story_flag("sabotage_%d" % day) and not story_flag("fine_%d" % day)


## Today's sabotage foiled: reputation and the town's thanks.
func counter_sabotage() -> bool:
	if not sabotage_active():
		return false
	set_story_flag("sabotage_%d" % day)
	change_reputation(Story.SABOTAGE_REP)
	notify(tr("NOTE_SABOTAGE_FOILED_" + sabotage_kind().to_upper()))
	return true


## The fake inspector's fine, paid (or taken at last call when nobody asked for his card).
func pay_fake_fine() -> bool:
	if not sabotage_active() or sabotage_kind() != "inspector":
		return false
	set_story_flag("fine_%d" % day)
	pay(Story.FAKE_FINE)
	notify(tr("NOTE_FAKE_FINE") % Story.FAKE_FINE)
	return true


## Rosalie takes the piano for a duel (the memory game; finishing it sends the brass band away).
func hire_piano_duel() -> bool:
	if not sabotage_active() or sabotage_kind() != "brass" or story_flag("piano_duel_%d" % day):
		return false
	if not _pay(Story.PIANO_DUEL):
		return false
	set_story_flag("piano_duel_%d" % day)
	return true


## The leaking keg: one serving of the biggest shelf stock lost; returns the drink id ("" = nothing left to lose).
func leak_tick() -> String:
	if not sabotage_active() or sabotage_kind() != "leak" or leaked >= Story.LEAK_MAX:
		return ""
	var best := ""
	for id: String in inventory:
		if int(inventory[id]) > 0 and (best == "" or int(inventory[id]) > int(inventory[best])):
			best = id
	if best != "":
		inventory[best] = int(inventory[best]) - 1
		leaked += 1
	return best


## The price war counter: a special evening with a featured drink and music (more customers, better tips today).
func special_evening(drink: String) -> bool:
	if not sabotage_active() or sabotage_kind() != "price_war" or not DRINKS.has(drink) or not _pay(Story.SPECIAL_EVENING):
		return false
	set_story_flag("special_%d" % day)
	counter_sabotage()
	notify(tr("NOTE_SPECIAL_EVENING") % tr(DRINKS[drink].name))
	return true


## Last call: the fake inspector takes his fine if nobody asked for his card; Vandermolen ignored all day takes it as a no;
## the election closes (no retry).
func _act4_last_call() -> void:
	if sabotage_active() and sabotage_kind() == "inspector":
		pay_fake_fine()
	if event == "vandermolen" and not Story.vander_met(story):
		vandermolen_choice(false)
	if event == "election":
		election_end()
	if event == "fair" and Story.fair_event(day, story) == "fair" and stats.served >= fair_goal:
		set_story_flag("fair_service")


## Telegram to the Governor (post office): the Fair moves FAIR_POSTPONE days later. Any time before its evening.
func can_postpone_fair() -> bool:
	return int(story.fair_day) > 0 and story.ending == "" and day < int(story.fair_day)


func postpone_fair() -> bool:
	if not can_postpone_fair():
		return false
	story.fair_day = int(story.fair_day) + Story.FAIR_POSTPONE
	notify(tr("NOTE_FAIR_POSTPONED") % story.fair_day)
	return true


func _ending_ctx() -> Dictionary:
	var legends := Story.LEGEND_DRINKS.filter(func(id: String) -> bool: return int(collection.get(id, 0)) > 0).size()
	return {"rep": reputation, "level": level(), "money": money, "legends": legends, "service": story_flag("fair_service")}


## The endings the player may pick from at the confrontation (Story.endings_open).
func endings_open() -> Array:
	if debug_ending != "": # DebugCommands "ending ID": that ending alone, whatever the story state
		return [debug_ending]
	return Story.endings_open(story, _ending_ctx())


## The runaway train is over (StoryDirector): the switch result, before the confrontation.
func fair_train(switched: bool) -> void:
	if story_flag("fair_switch") or story_flag("fair_crash"):
		return
	set_story_flag("fair_switch" if switched else "fair_crash")
	if switched:
		change_reputation(Story.FAIR_HERO_REP)


## The Fair is over: the chosen ending (one of endings_open(), else the default), then free play.
## Returns the ENDINGS id ("" if already played).
func fair_end(switched: bool, choice := "") -> String:
	if story.ending != "" or int(story.fair_day) <= 0:
		return ""
	fair_train(switched)
	var open := endings_open()
	story.ending = choice if choice in open else String(open[0])
	story.ending_day = day
	debug_ending = ""
	if story.ending in ["treasure", "legend", "unmasked"]:
		set_story_flag("vander_arrested")
	elif story.ending == "tycoon":
		set_story_flag("vander_partner")
	record_ending_seen(story.ending)
	campaign_ended.emit(story.ending)
	return story.ending


## Saloon upstairs (2026-12-13): older layouts may hold furniture where the stair now stands, or ceiling pieces
## over the new void. Floor pieces move to the nearest free spot of the hall; what cannot move (wall pieces behind
## the stair, ceiling pieces in the void, no room left) goes back to storage: nothing bought is lost. -> [moved, stored]
func fit_layout_to_upstairs() -> Array:
	var moved := 0
	var stored := 0
	var bar := Rect2(-5.9, -10.0, 2.7, 7.4)
	var door := Rect2(-1.4, -2.8, 2.8, 2.8)
	var keep_out: Array[Rect2] = [SaloonUpstairs.STAIR_BLOCK, bar, door, SaloonWorld.BACK_DOOR_CLEAR]
	for i in SaloonWorld.table_target():
		var t: Vector3 = SaloonWorld.TABLE_SLOTS[i]
		keep_out.append(Rect2(t.x - 2.1, t.z - 0.9, 4.2, 1.8)) # table, chairs and the seats' approach
	for e: Dictionary in placed.duplicate():
		var size: Vector3 = Furniture.ITEMS[e.item][6]
		var fp := BuildMode._ceiling_footprint(Vector3(e.x, e.y, e.z), e.rot, size)
		var out := false
		if Furniture.is_ceiling(e.item):
			out = fp.intersects(SaloonUpstairs.VOID)
		elif Furniture.is_wall(e.item):
			out = SaloonUpstairs.STAIR_BLOCK.grow(0.3).has_point(Vector2(e.x, e.z)) \
				or (e.z < Furniture.ROOM.position.y + 0.45 and BuildMode.hits_opening(Vector3(e.x, e.y, e.z), size))
		elif fp.intersects(SaloonUpstairs.STAIR_BLOCK) or (Furniture.ITEMS[e.item][7] and fp.intersects(SaloonWorld.BACK_DOOR_CLEAR)):
			var spot: Variant = _free_floor_spot(e, size, keep_out)
			if spot != null:
				e.x = spot.x
				e.z = spot.y
				moved += 1
			else:
				out = true
		if out:
			placed.erase(e)
			stored += 1
	if moved + stored > 0:
		layout_changed.emit()
	return [moved, stored]


func _free_floor_spot(e: Dictionary, size: Vector3, keep_out: Array[Rect2]) -> Variant:
	var others: Array[Rect2] = []
	for o: Dictionary in placed:
		if o != e and not Furniture.is_wall(o.item) and not Furniture.is_ceiling(o.item):
			others.append(BuildMode._ceiling_footprint(Vector3(o.x, 0, o.z), o.rot, Furniture.ITEMS[o.item][6]).grow(0.1))
	var best: Variant = null
	var best_d := INF
	var room := Furniture.ROOM
	var x := room.position.x
	while x <= room.end.x:
		var z := room.position.y
		while z <= room.end.y:
			var fp := BuildMode._ceiling_footprint(Vector3(x, 0, z), e.rot, size)
			var d := Vector2(x, z).distance_squared_to(Vector2(e.x, e.z))
			if d < best_d and room.encloses(fp) and not keep_out.any(func(r: Rect2) -> bool: return r.intersects(fp)) \
					and not others.any(func(r: Rect2) -> bool: return r.intersects(fp)):
				best = Vector2(x, z)
				best_d = d
			z += 0.2
		x += 0.2
	return best


## Endings seen on this computer, across every save (user://profile.cfg): the ending screen's "discovered" count,
## and the base for a future New Game+.
const PROFILE := "user://profile.cfg"


func endings_seen() -> Array:
	var cf := ConfigFile.new()
	cf.load(PROFILE)
	return Story.ENDINGS.filter(func(id: String) -> bool: return bool(cf.get_value("endings", id, false)))


func record_ending_seen(id: String) -> void:
	if id == "" or DisplayServer.get_name() == "headless" or OS.get_environment("CAPTURE_ONLY") != "": # tests and captures share user://
		return
	var cf := ConfigFile.new()
	cf.load(PROFILE)
	cf.set_value("endings", id, true)
	cf.save(PROFILE)


## Chapel: owning up to the tonic business. Hattie forgives and signs after all (the signature was lost by accepting).
func can_make_amends() -> bool:
	return story.tonic_path == "accept" and day > Story.tonic_closed_day(story) and not story.signatures.has("hattie")


func make_amends() -> bool:
	if not can_make_amends() or not _pay(Story.AMENDS):
		return false
	set_story_flag("amends")
	return add_signature("hattie")


func election_end() -> bool:
	if story_flag("election_won"):
		return true
	if story_flag("election_lost"):
		if int(story.election_retry) != day: # one vote a day; the recount only on its day
			return false
		story.flags.erase("election_lost") # the recount
	var won := Story.election_won(votes)
	story.votes_saloon = votes[0] # the tally outlives the day (recap, endings, saves)
	story.votes_baron = votes[1]
	set_story_flag("election_won" if won else "election_lost")
	story.election_retry = 0 if won else day + Story.ELECTION_RETRY
	notify(tr("NOTE_ELECTION_WON" if won else "NOTE_ELECTION_LOST") % votes)
	if won:
		change_reputation(Story.NATION_REP)
		add_signature("council")
	return won


## Running gag: the line Amos arrives with, a new food excuse each call.
func amos_excuse() -> String:
	story.amos += 1
	return tr(Story.amos_excuse(story.amos - 1))


func pay_installment() -> bool:
	if Net.forward(&"pay_installment", []): # co-op client: the host does it
		return true
	var i := Story.next_payment(story.payments)
	if i < 0 or not _pay(Story.payment_due(i, story)):
		return false
	story.payments[i] = Story.Pay.PAID
	notify(tr("NOTE_PAYMENT_DONE") % [i + 1, Story.PAYMENTS.size()])
	return true


## An important note: during a cutscene it is held back, then shown once the cutscene is over.
func notify(text: String) -> void:
	Net.relay_note(text, true) # co-op host: the guests read it too
	if cutscenes > 0:
		if not held_notes.has(text):
			held_notes.append(text)
		return
	notified.emit(text)


## An ordinary feedback note (served, poured, saved...): dropped while a cutscene plays.
func notify_minor(text: String) -> void:
	Net.relay_note(text, false) # co-op host: answers the guest whose action this is
	if cutscenes == 0:
		notified.emit(text)


func begin_cutscene() -> void:
	cutscenes += 1


## The last cutscene is over: the held important notes come out, the latest ones last (at most HELD_MAX).
func end_cutscene() -> void:
	cutscenes = maxi(0, cutscenes - 1)
	if cutscenes > 0:
		return
	var notes := held_notes.slice(maxi(0, held_notes.size() - HELD_MAX))
	held_notes.clear()
	for t: String in notes:
		notified.emit(t)


# ------------------------------------------------------------------ save/load
## Where the horse is (Horse): position and yaw, and the rail it is hitched to ("" = left in the open).
func set_horse(pos: Vector3, yaw: float, at := "") -> void:
	horse = {"x": snappedf(pos.x, 0.01), "z": snappedf(pos.z, 0.01), "yaw": snappedf(yaw, 0.001), "at": at}


# ------------------------------------------------------------------ floor stains (owner playtest B11)
signal stains_changed
var stains: Array = [] ## saloon floor stains (Stains draws them): {"x", "z", "r", "c": html colour, "dirt": 0..1}, saved


## A spill or muddy print at `pos` (ignored outside the saloon hall); past Stains.MAX it soaks into the closest one.
## Returns the stain's index, or -1.
func add_stain(pos: Vector3, color: Color, radius := 0.3) -> int:
	if Net.forward(&"add_stain", [pos, color, radius]): # co-op client: the host does it
		return 0
	if not Stains.inside(pos):
		return -1
	var i := Stains.find(stains, pos, 0.0)
	if i < 0 and stains.size() >= Stains.MAX:
		i = Stains.find(stains, pos, 50.0)
	if i >= 0:
		stains[i].dirt = 1.0
		stains[i].r = maxf(float(stains[i].r), radius)
	else:
		stains.append({"x": pos.x, "z": pos.z, "r": radius, "c": color.to_html(false), "dirt": 1.0})
		i = stains.size() - 1
	stains_changed.emit()
	return i


## One broom stroke (or the cleaner) on stain `i`: true when it is gone.
func scrub_stain(i: int, amount: float) -> bool:
	if Net.forward(&"scrub_stain", [i, amount]): # co-op client: the host does it
		return true
	if i < 0 or i >= stains.size():
		return false
	stains[i].dirt = float(stains[i].dirt) - amount
	var gone: bool = stains[i].dirt <= 0.05
	if gone:
		stains.remove_at(i)
	stains_changed.emit()
	return gone


## A saved garden, checked field by field (a hand-edited or old save never breaks the yard).
static func sanitize_garden(v: Variant) -> Array:
	var out: Array = []
	if not v is Array:
		return out
	for p: Variant in (v as Array).slice(0, 3 * GARDEN_PER_LEVEL):
		var d: Dictionary = p if p is Dictionary else {}
		if WEED_STRAINS.has(str(d.get("s", ""))):
			out.append({"s": str(d.s), "g": clampi(int(d.get("g", 0)), 0, 9), "w": bool(d.get("w", false)),
				"dry": clampi(int(d.get("dry", 0)), 0, GARDEN_DRY_DEATH)})
		else:
			out.append({})
	return out


## 1 = spotless saloon floor; stains lower it (customers' satisfaction, Customer.deliver).
func cleanliness() -> float:
	return Stains.cleanliness_of(stains)


## Co-op: the live state the host sends to the clients (Net) every half second, beyond the save.
const NET_KEYS := ["money", "reputation", "day", "phase", "day_time", "prep_time", "inventory", "pantry", "brewing",
	"upgrades", "staff", "stats", "reserved", "event", "containers", "licenses", "furniture", "placed", "stains", "xp",
	"skills", "spent_points", "total_stats", "collection", "arsenal", "gear", "bank", "loan", "orders", "parcels",
	"saloon_name", "tutorial", "clock_hold", "story", "buffs", "votes", "leaked", "mine_day", "mine_taken", "garden", "weed_wet",
	"weed", "smell", "joints_sold", "weed_deal", "amos_day", "amos_report", "doc_gift", "curios", "bonds", "friendship", "achievements"]


func net_state() -> Dictionary:
	var d := {}
	for k: String in NET_KEYS:
		var v: Variant = get(k)
		d[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	return d


## Co-op client: takes the host's state, with the same signals as if it had happened here.
func apply_net_state(d: Dictionary) -> void:
	var old_phase := phase
	var old_money := money
	var old_rep := reputation
	var old_up := upgrades.duplicate()
	var old_staff := staff.duplicate()
	var old_placed := placed.duplicate(true)
	var old_stains := stains.size()
	var old_name := saloon_name
	for k: String in NET_KEYS:
		if d.has(k) and not (k == "placed" and Time.get_ticks_msec() < _layout_hold):
			set(k, d[k])
	if phase != old_phase:
		phase_changed.emit(phase)
	if money != old_money:
		money_changed.emit(money)
	if not is_equal_approx(reputation, old_rep):
		reputation_changed.emit(reputation)
	if upgrades != old_up:
		upgrades_changed.emit()
	if staff != old_staff:
		staff_changed.emit()
	if placed != old_placed:
		layout_changed.emit()
	if stains.size() != old_stains:
		stains_changed.emit()
	if saloon_name != old_name:
		saloon_renamed.emit(saloon_display_name())


func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "money": money, "reputation": reputation, "day": day,
		"upgrades": upgrades, "total_stats": total_stats, "friendship": friendship,
		"inventory": inventory, "pantry": pantry, "containers": containers, "licenses": licenses, "bank": bank, "loan": loan,
		"brewing": brewing, "orders": orders, "parcels": parcels,
		"furniture": furniture, "staff": staff, "event": event, "placed": placed, "tutorial": tutorial, "xp": xp, "minigame_best": minigame_best, "skills": skills, "spent_points": spent_points, "achievements": achievements, "collection": collection, "horse": horse, "arsenal": arsenal, "gear": gear, "stains": stains.duplicate(true), "saloon_name": saloon_name, "story": story, "mine": [mine_day, mine_taken], "garden": garden.duplicate(true), "weed": [weed_wet, weed],
		"weed_town": {"smell": smell, "sold": joints_sold, "deal": weed_deal, "amos_day": amos_day, "doc_gift": doc_gift}, "tips": tips, "curios": curios,
		"bonds": bonds, "saved_at": Time.get_datetime_string_from_system()}


func from_dict(d: Dictionary) -> bool:
	var v := int(d.get("version", 0))
	if v < 1 or v > SAVE_VERSION:
		return false
	money = int(d.get("money", START_MONEY))
	reputation = clampf(float(d.get("reputation", 1.0)), 0.0, 5.0)
	horse = d.get("horse", {}) if d.get("horse") is Dictionary else {}
	arsenal = _ids(d.get("arsenal"), GunStock.ITEMS)
	gear = {}
	for k: Variant in (d.get("gear") if d.get("gear") is Dictionary else {}):
		if str(k) in ["lasso"]:
			gear[str(k)] = true
	stains = Stains.sanitize(d.get("stains"))
	stains_changed.emit()
	saloon_name = clean_saloon_name(str(d.get("saloon_name", "")))
	saloon_renamed.emit(saloon_display_name())
	mine_day = 0 # the vein's daily count is not saved: a loaded day starts with a fresh vein
	debug_ending = ""
	day = maxi(1, int(d.get("day", 1)))
	upgrades = {}
	var u = d.get("upgrades", {})
	if u is Dictionary:
		for k: String in u:
			if UPGRADES.has(k):
				upgrades[k] = clampi(int(u[k]), 0, UPGRADES[k].costs.size())
	var t = d.get("total_stats", {})
	if t is Dictionary:
		total_stats = {"customers": int(t.get("customers", 0)), "earned": int(t.get("earned", 0)), "served": int(t.get("served", 0)), "peaceful": int(t.get("peaceful", 0))}
	friendship = {}
	var f = d.get("friendship", {})
	if f is Dictionary:
		for k: String in f:
			friendship[k] = clampf(float(f[k]), 0.0, 1.0)
	inventory = _ids(d.get("inventory"), DRINKS)
	pantry = _ids(d.get("pantry"), Catalog.INGREDIENTS)
	brewing = {}
	var b = d.get("brewing", {})
	if b is Dictionary:
		for k: String in b:
			if DRINKS.has(k):
				brewing[k] = clampf(float(b[k]), 0.0, 120.0)
	containers = ["tankard", "pint", "shot"]
	var c = d.get("containers", [])
	if c is Array:
		for k in c:
			if Catalog.CONTAINERS.has(str(k)) and not containers.has(str(k)):
				containers.append(str(k))
	licenses = []
	var li = d.get("licenses", [])
	if li is Array:
		for k in li:
			if LICENSES.has(str(k)) and not licenses.has(str(k)):
				licenses.append(str(k))
	bank = maxi(0, int(d.get("bank", 0)))
	var mine: Array = d.get("mine") if d.get("mine") is Array and d.get("mine").size() == 2 else [0, 0]
	mine_day = int(mine[0])
	mine_taken = clampi(int(mine[1]), 0, MINE_DAILY)
	garden = sanitize_garden(d.get("garden"))
	var wd: Array = d.get("weed") if d.get("weed") is Array and d.get("weed").size() == 2 else [0, 0]
	weed_wet = clampi(int(wd[0]), 0, 999)
	weed = clampi(int(wd[1]), 0, 999)
	var wt: Dictionary = d.get("weed_town") if d.get("weed_town") is Dictionary else {}
	smell = clampf(float(wt.get("smell", 0.0)), 0.0, 100.0)
	joints_sold = maxi(0, int(wt.get("sold", 0)))
	weed_deal = str(wt.get("deal", "")) if str(wt.get("deal", "")) in ["", "offer", "paid", "refused"] else ""
	amos_day = maxi(0, int(wt.get("amos_day", 0)))
	amos_report = {}
	doc_gift = bool(wt.get("doc_gift", false))
	loan = clampi(int(d.get("loan", 0)), 0, 10000)
	tips = _known(d.get("tips"), GuideTips.TIPS.map(func(t: Array) -> String: return t[0]))
	curios = _known(d.get("curios"), Curios.ITEMS.keys())
	bonds = {}
	var bo: Variant = d.get("bonds", {})
	if bo is Dictionary:
		for k: Variant in bo:
			if k in Bonds.STORIES and bo[k] is Dictionary:
				bonds[k] = {"step": clampi(int(bo[k].get("step", 0)), 0, Bonds.CHAPTERS), "day": int(bo[k].get("day", 0)),
					"end": str(bo[k].get("end", "")) if str(bo[k].get("end", "")) in ["A", "B"] else ""}
	furniture = _ids(d.get("furniture"), Furniture.ITEMS)
	staff = _ids(d.get("staff"), STAFF)
	event = str(d.get("event", "")) if EVENTS.has(str(d.get("event", ""))) else ""
	placed = []
	_next_pid = 1
	var pl = d.get("placed", [])
	if pl is Array:
		for e in pl:
			if e is Dictionary and Furniture.ITEMS.has(str(e.get("item", ""))) and free_count(str(e.item)) > 0:
				var item_id := str(e.item)
				var height := Furniture.CEILING_Y if Furniture.is_ceiling(item_id) else clampf(float(e.get("y", 0)), 0, 3)
				var pos := Vector3(clampf(float(e.get("x", 0)), -6, 6), height, clampf(float(e.get("z", 0)), -16, 0))
				place_item(item_id, pos, float(e.get("rot", 0)), int(e.get("mat", 0)), maxi(int(e.get("id", 0)), 0))
	var lay = d.get("layout", {}) # V0.5 saves: fixed slots
	if lay is Dictionary and placed.is_empty():
		for k: String in lay:
			var e = lay[k]
			if Furniture.LEGACY_SLOTS.has(k) and e is Dictionary and Furniture.ITEMS.has(str(e.get("item", ""))) \
					and Furniture.ITEMS[str(e.item)][0] == Furniture.LEGACY_SLOTS[k][0]:
				place_item(str(e.item), Furniture.LEGACY_SLOTS[k][1], float(Furniture.LEGACY_SLOTS[k][2]) + int(e.get("turn", 0)) * PI / 2.0, 0)
	var fit := fit_layout_to_upstairs()
	if fit[0] + fit[1] > 0:
		_layout_note = tr("NOTE_LAYOUT_STAIR") % [fit[0], fit[1]]
	tutorial = clampi(int(d.get("tutorial", TUTORIAL.size())), 0, TUTORIAL.size())
	xp = clampi(int(d.get("xp", 0)), 0, 10000000)
	minigame_best = _ids(d.get("minigame_best"), {"darts": 1, "memory": 1, "dominoes": 1})
	skills = {}
	var sk = d.get("skills", {})
	if sk is Dictionary:
		for k: String in sk:
			if Progression.SKILLS.has(k):
				skills[k] = clampi(int(sk[k]), 0, Progression.SKILL_MAX)
	spent_points = 0
	for k: String in skills:
		spent_points += skills[k]
	spent_points = mini(spent_points, maxi(0, level() - 1))
	achievements = {}
	var ac = d.get("achievements", {})
	if ac is Dictionary:
		for k: String in ac:
			if Progression.ACHIEVEMENTS.has(k):
				achievements[k] = true
	collection = _ids(d.get("collection"), DRINKS)
	story = Story.sanitize(d.get("story")) # v2 saves: fresh story
	if day > Story.LOAN_OFFER_DAY and story.payments.is_empty(): # saved past day 6 without Ezra's plan
		_grant_plan()
	orders = _crates(d.get("orders"), true)
	parcels = _crates(d.get("parcels"), false)
	_begin_prep()
	upgrades_changed.emit()
	return true


## The entries of a saved list that still exist, once each.
func _known(src: Variant, valid: Array) -> Array:
	var out := []
	if src is Array:
		for v: Variant in src:
			if v in valid and not v in out:
				out.append(v)
	return out


func _ids(src, valid: Dictionary) -> Dictionary:
	var out := {}
	if src is Dictionary:
		for k: String in src:
			if valid.has(k) and int(src[k]) > 0:
				out[k] = mini(int(src[k]), 9999)
	return out


func _crates(src, in_transit: bool) -> Array:
	var out: Array = []
	if src is Array:
		for o in src:
			if o is Dictionary and DRINKS.has(str(o.get("id", ""))) and int(o.get("qty", 0)) > 0:
				var e := {"id": str(o.id), "qty": mini(int(o.qty), 99)}
				if in_transit:
					e.trains = clampi(int(o.get("trains", 1)), 1, 5)
					if o.get("ambush", false) == true:
						e.ambush = true
				out.append(e)
	return out


func save_path(slot: String) -> String:
	return save_dir + slot + ".json"


## Writes to a temp file first, then rotates the previous save into .bak.
const SLOTS := ["slot1", "slot2", "slot3"] ## the player's saves (SavePanel)
var slot := "slot1" ## the save being played: saving without a name writes here


func save_game(to := "") -> bool:
	if Net.is_client(): # co-op: a joined player's own save is never overwritten by the host's game
		return false
	DirAccess.make_dir_recursive_absolute(save_dir)
	var path := save_path(to if to != "" else slot)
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


func load_game(from := "") -> bool:
	if from in SLOTS:
		slot = from
	var path := save_path(from if from != "" else slot)
	for p: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var json := JSON.new() # parse() reports errors by code; parse_string() would log "Parse JSON failed"
		if json.parse(FileAccess.get_file_as_string(p)) != OK:
			continue
		var d = json.data
		if d is Dictionary and from_dict(d):
			if p != path:
				notify(tr("NOTE_SAVE_RESTORED"))
			return true
	return false


## The owner's name for the saloon (owner playtest 2026-12-13), "" = the default sign (SIGN_SALOON_SMALL). Saved.
var saloon_name := ""
const SALOON_NAME_MAX := 24


## Trimmed, single spaces, at most SALOON_NAME_MAX characters, no control or bracket characters.
static func clean_saloon_name(raw: String) -> String:
	var out := ""
	for ch in raw.strip_edges():
		if ch.unicode_at(0) < 32 or ch in "[]{}<>\\":
			continue
		if ch == " " and out.ends_with(" "):
			continue
		out += ch
	return out.substr(0, SALOON_NAME_MAX).strip_edges()


func set_saloon_name(raw: String) -> void:
	if Net.forward(&"set_saloon_name", [raw]): # co-op client: the host does it
		return
	saloon_name = clean_saloon_name(raw)
	saloon_renamed.emit(saloon_display_name())


func saloon_display_name() -> String:
	return saloon_name.to_upper() if saloon_name != "" else tr("SIGN_SALOON_SMALL")


## True while a SaloonWorld is running (set by the world): only then does autosave have a real game to write.
var session_live := false


## Saves the running game on the way out (quit, main menu) and when the doors open. Owner playtest: a game left
## mid-day used to lose everything since the morning save. Tests, captures and the menu's empty state never write.
func autosave() -> bool:
	if not session_live or DisplayServer.get_name() == "headless" or OS.get_environment("CAPTURE_ONLY") != "":
		return false
	return save_game()


## A named save, or any of the player's slots ("").
func has_save(which := "") -> bool:
	if which == "":
		return SLOTS.any(func(s: String) -> bool: return has_save(s))
	return FileAccess.file_exists(save_path(which)) or FileAccess.file_exists(save_path(which) + ".bak")


## A save read without loading it: {name, day, money, when, stamp}, {} when there is none or it cannot be read.
func save_info(which: String) -> Dictionary:
	for p: String in [save_path(which), save_path(which) + ".bak"]:
		if not FileAccess.file_exists(p):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(p)) != OK or not json.data is Dictionary:
			continue
		var d: Dictionary = json.data
		var label := clean_saloon_name(str(d.get("saloon_name", "")))
		return {"name": label if label != "" else tr("SAVES_UNNAMED"), "day": int(d.get("day", 1)), "money": int(d.get("money", 0)),
			"when": str(d.get("saved_at", "")).replace("T", "  ").left(17), "stamp": str(d.get("saved_at", ""))}
	return {}


## The slot played last (Continue), "" when there is no readable save.
func latest_slot() -> String:
	var best := ""
	var stamp := ""
	for s: String in SLOTS:
		var info := save_info(s)
		if not info.is_empty() and (best == "" or String(info.stamp) > stamp):
			best = s
			stamp = info.stamp
	return best


func delete_save(which: String) -> void:
	if not which in SLOTS:
		return
	for p: String in [save_path(which), save_path(which) + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


# ------------------------------------------------------------------ audio
# Source trims balance the WAV levels. Call-site offsets still express context and distance.
const SFX_TRIM_DB := {
	"coin": -8.0, "grumble": -8.0, "ui_click": -5.0, "train_whistle": -9.0,
	"success": -5.0, "door_creak": -4.0, "cow_moo": -3.0, "glass_clink": 2.0,
}

## Farthest a positional one-shot carries (m); default 45. Doors stay a near, indoor sound.
const SFX_RANGE := {"door_creak": 14.0, "shop_bell": 20.0, "glass_clink": 20.0, "coin": 18.0}

var _quit_requested := false


## Let the audio server release active WAV playbacks before freeing the scene tree.
func request_quit(exit_code := 0) -> void:
	if _quit_requested:
		return
	_quit_requested = true
	autosave()
	var scene_tree := get_tree()
	scene_tree.paused = true
	for node: Node in scene_tree.root.find_children("*", "", true, false):
		if node is AudioStreamPlayer or node is AudioStreamPlayer3D or node is AudioStreamPlayer2D:
			node.stop()
			node.stream = null
	await scene_tree.create_timer(0.1, true, false, true).timeout
	_sfx_cache.clear()
	scene_tree.quit(exit_code)


func sfx(sound: String, at: Variant = null, volume_db := 0.0, pitch := 0.0) -> void:
	if _quit_requested:
		return
	var s: AudioStream = _sfx_cache.get(sound)
	if s == null:
		var p := "res://assets/audio/%s.wav" % sound
		if not ResourceLoader.exists(p):
			return
		s = load(p)
		_sfx_cache[sound] = s
	if _sfx_playing >= MAX_SFX:
		return # too many one-shots at once: drop the new one
	var host: Node = get_tree().current_scene if get_tree().current_scene else self
	var gain: float = volume_db + SFX_TRIM_DB.get(sound, 0.0)
	var bus := "Ambience" if sound == "wind_gust" else "SFX"
	var player: Node
	if at is Vector3:
		var p3 := AudioStreamPlayer3D.new()
		p3.unit_size = 5.0
		p3.max_distance = SFX_RANGE.get(sound, 45.0) # owner playtest: doors were heard across the whole town
		p3.stream = s
		p3.volume_db = gain
		p3.bus = bus
		p3.pitch_scale = pitch if pitch > 0.0 else randf_range(0.92, 1.08)
		host.add_child(p3)
		p3.global_position = at
		player = p3
		p3.play()
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = s
		p2.volume_db = gain
		p2.bus = bus
		if pitch > 0.0:
			p2.pitch_scale = pitch
		host.add_child(p2)
		player = p2
		p2.play()
	_sfx_playing += 1
	player.tree_exiting.connect(_sfx_done, CONNECT_ONE_SHOT) # also fires when a scene change frees it (a method, not a lambda: safe at shutdown)
	player.finished.connect(player.queue_free)


## Game feel: drinks served close together make a streak (feedback only, no money): the coin rings higher.
const STREAK_WINDOW := 10.0 ## seconds between two serves to keep the streak
var _streak := 0
var _streak_at := -100.0


## Counts this serve in the streak and returns its length (1 = a lone serve).
func serve_streak() -> int:
	var now := Time.get_ticks_msec() / 1000.0
	_streak = _streak + 1 if now - _streak_at <= STREAK_WINDOW else 1
	_streak_at = now
	return _streak


static func streak_pitch(n: int) -> float:
	return minf(1.0 + 0.07 * (n - 1), 1.5)


func _sfx_done() -> void:
	_sfx_playing = maxi(_sfx_playing - 1, 0)


## Loads a wav and makes it loop over its whole length.
func looping_stream(sound: String) -> AudioStream:
	var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % sound).duplicate()
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	return s
