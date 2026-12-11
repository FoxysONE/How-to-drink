class_name Story
## Story data (docs/GAME_SCRIPT.md sections 2, 3, 5.2) and pure rules. The state itself lives in
## `Game.story` (saved, v3): {"signatures": [resident ids], "evidence": [ids], "flags": {id: true},
## "payments": [] or one status per PAYMENTS entry, "help": catch-up days left, "amos": sheriff calls so far}.
## Only Act I calendar entries have behaviour (StoryDirector).

## Each act opens at the first of its conditions met: day OR level (level -1 = day only).
const ACTS := [
	{"name": "ACT_1_NAME", "day": 1, "level": 1},
	{"name": "ACT_2_NAME", "day": 6, "level": 5},
	{"name": "ACT_3_NAME", "day": 13, "level": 9},
	{"name": "ACT_4_NAME", "day": 21, "level": 15},
	{"name": "ACT_5_NAME", "day": 28, "level": -1},
]
const SIGNATURES_MAX := 5
const EVIDENCE_MAX := 3

## Mandatory calendar (GDD 5.2): day -> event ids, in order.
const CALENDAR := {
	1: ["sheriff_visit"], 2: ["first_trouble"], 3: ["bessie"], 5: ["inspection", "loan_offer"],
	6: ["tonic_start"], 7: ["raiders_intro"], 10: ["payment_1"], 12: ["moustache_contest"],
	13: ["rumours"], 14: ["tornado"], 16: ["train_robbery"], 18: ["delegation"], 20: ["payment_2"],
	21: ["vandermolen"], 23: ["bank_robbery"], 25: ["elections"], 26: ["big_raid"],
	28: ["fair_prep"], 29: ["fair_eve"], 30: ["fair", "payment_3"],
}
## Entries implemented today: on their day the random event roll is skipped.
const ACTIVE := ["sheriff_visit", "first_trouble", "bessie", "inspection", "loan_offer"]

const FIRST_TROUBLE_DAY := 2
const BESSIE_DAYS := Vector2i(3, 5) ## Bessie waits on the bank porch from day 3 until roped (Act I only)
const INSPECTION_DAY := 5
const INSPECTION_TIME := 60.0
const INSPECTION_REP := 0.3 ## gained when spotless, lost when he faints
const LOAN_OFFER_DAY := 5 ## Ezra's plan is granted the morning after this day
const LOAN_GRANT := 150 ## cash Ezra hands over with the plan (calibration: docs/ECONOMY.md)
## Ezra's plan: [due day, amount]. Status per payment: PENDING, PAID, MISSED (a missed one can still be paid late).
const PAYMENTS := [[10, 150], [20, 450], [30, 900]]
enum Pay { PENDING, PAID, MISSED }
const SEIZED_TABLES := 2 ## tables the bailiff labels while a payment is late (customers will not sit there)

## Random event of the day (GDD 5.3): [event ids sharing the weight, weight per column [I, II, III, IV, V / free]].
## "" = an ordinary day. Later slices add rows (raiders on Mondays, tornado, robberies, sabotage, the Nation).
const EVENT_TABLE := [
	[[""], [50, 35, 25, 20, 30]],
	[["festival", "thirsty_miners", "musician_visit"], [30, 20, 15, 10, 15]],
	[["sandstorm"], [10, 10, 10, 5, 8]],
	[["famous_guest", "big_order"], [10, 10, 10, 10, 10]],
	[["gold_rush", "photographer", "love_letter"], [10, 15, 15, 10, 20]], # comic events (4.9)
]
## Catch-up (GDD 5.1): money < 0 or reputation < HELP_REP gives a help event for HELP_DAYS days.
const HELP_EVENTS := ["festival", "thirsty_miners"]
const HELP_REP := 1.5
const HELP_DAYS := 2
const GOLD_RUSH_HOUR := 18.0 ## the town digs for Old Gus's gold until then
const PHOTO_HOUR := 19.0
const PHOTO_TIME := 30.0 ## seconds the player must stand still
## The misaddressed love letter: [recipient resident id, clue key]; one per day, by day number.
const LETTER_CLUES := [["hattie", "LETTER_CLUE_HATTIE"], ["mabel", "LETTER_CLUE_MABEL"], ["jasper", "LETTER_CLUE_JASPER"], ["silas", "LETTER_CLUE_SILAS"]]
## Bessie's encores after big (calendar) days: decorative, roped again for a small tip.
const BESSIE_SPOTS := ["station", "church", "hotel"]
const BESSIE_TIP := 5
## Running gag (GDD 6): Amos's excuse each time the sheriff is called.
const AMOS_EXCUSES := ["AMOS_SANDWICH", "AMOS_PIE", "AMOS_STEW", "AMOS_SANDWICH_2"]


static func fresh() -> Dictionary:
	return {"signatures": [], "evidence": [], "flags": {}, "payments": [], "help": 0, "amos": 0}


## Weekday index (0 = Monday ... 6 = Sunday): day 7 and every 7 days is a Monday (GDD 4.1).
static func weekday(day: int) -> int:
	return posmod(day - 7, 7)


## Event id -> weight for a column of EVENT_TABLE (act index; 4 = Act V / free play).
static func event_weights(col: int) -> Dictionary:
	var w := {}
	for row: Array in EVENT_TABLE:
		var share: float = float(row[1][col]) / row[0].size()
		if share > 0.0:
			for id: String in row[0]:
				w[id] = share
	return w


## The random event of `day` (deterministic per day): none on day 1 or on implemented story days, never
## yesterday's event again, only help events while catching up.
static func roll_event(day: int, level: int, prev: String, help: bool) -> String:
	if day < 2 or blocks_random(day):
		return ""
	var w := {}
	if help:
		for id: String in HELP_EVENTS:
			w[id] = 1.0
	else:
		w = event_weights(act_index(day, level))
	if prev != "" and w.size() > 1:
		w.erase(prev)
	var r := RandomNumberGenerator.new()
	r.seed = hash("event%d" % day)
	var total := 0.0
	for k: String in w:
		total += w[k]
	var x := r.randf() * total
	for k: String in w:
		x -= w[k]
		if x < 0.0:
			return k
	return w.keys().back()


static func letter_clue(day: int) -> Array:
	return LETTER_CLUES[day % LETTER_CLUES.size()]


static func amos_excuse(n: int) -> String:
	return AMOS_EXCUSES[n % AMOS_EXCUSES.size()]


## Index into BESSIE_SPOTS where Bessie shows up this morning, -1 when she stays home: only once she
## was roped, the day after a calendar (big) event.
static func bessie_encore(day: int, flags: Dictionary) -> int:
	if not flags.has("bessie") or day <= BESSIE_DAYS.y or events(day - 1).is_empty():
		return -1
	return CALENDAR.keys().filter(func(d: int) -> bool: return d < day).size() % BESSIE_SPOTS.size()


## True while a payment is late: the bailiff's SEIZED labels stay until it is paid at the bank.
static func seized(payments: Array) -> bool:
	return payments.has(Pay.MISSED)


## Index into ACTS of the act in progress (0 = Act I).
static func act_index(day: int, level: int) -> int:
	var idx := 0
	for i in ACTS.size():
		var a: Dictionary = ACTS[i]
		if day >= int(a.day) or (int(a.level) > 0 and level >= int(a.level)):
			idx = i
	return idx


static func events(day: int) -> Array:
	return CALENDAR.get(day, [])


## A day with an implemented mandatory event skips the random roll (GDD 5.1).
static func blocks_random(day: int) -> bool:
	return events(day).any(func(e: String) -> bool: return e in ACTIVE)


## Indices of the payments that became late on `day` (still pending after their due day).
static func missed_payments(day: int, payments: Array) -> Array:
	var out := []
	for i in payments.size():
		if int(payments[i]) == Pay.PENDING and day > int(PAYMENTS[i][0]):
			out.append(i)
	return out


## Index of the next payment to make (a late one first), -1 when none (no plan, or all settled).
static func next_payment(payments: Array) -> int:
	for i in payments.size():
		if int(payments[i]) != Pay.PAID:
			return i
	return -1


## Hygiene rule: spotless means no dirty table and nobody carrying dirty mugs.
static func inspection_passed(dirty_tables: int, carrying_mugs: bool) -> bool:
	return dirty_tables == 0 and not carrying_mugs


## Localization key of the journal's current objective.
static func objective(day: int, s: Dictionary) -> String:
	var flags: Dictionary = s.flags
	if day <= 1:
		return "OBJ_DAY1"
	if day == FIRST_TROUBLE_DAY:
		return "OBJ_TROUBLE"
	if day >= BESSIE_DAYS.x and day <= BESSIE_DAYS.y and not flags.has("bessie"):
		return "OBJ_BESSIE"
	if day < INSPECTION_DAY:
		return "OBJ_DAY4"
	if day == INSPECTION_DAY and not flags.has("inspection"):
		return "OBJ_INSPECTION"
	if seized(s.payments):
		return "OBJ_SEIZED"
	if next_payment(s.payments) >= 0:
		return "OBJ_PAYMENT"
	return "OBJ_SOON" if day <= LOAN_OFFER_DAY else "OBJ_LATER"


## Rebuilds a story dictionary from save data, dropping anything malformed (v2 saves get fresh()).
static func sanitize(src) -> Dictionary:
	var s := fresh()
	if not (src is Dictionary):
		return s
	for key: String in ["signatures", "evidence"]:
		var arr = src.get(key, [])
		if arr is Array:
			for v in arr:
				if v is String and not s[key].has(v):
					s[key].append(v)
	s.signatures = s.signatures.slice(0, SIGNATURES_MAX)
	s.evidence = s.evidence.slice(0, EVIDENCE_MAX)
	var f = src.get("flags", {})
	if f is Dictionary:
		for k in f:
			if k is String:
				s.flags[k] = true
	var p = src.get("payments", [])
	if p is Array and p.size() == PAYMENTS.size():
		for v in p:
			s.payments.append(clampi(int(v), Pay.PENDING, Pay.MISSED))
	for key: String in ["help", "amos"]:
		var n = src.get(key, 0)
		if n is int or n is float:
			s[key] = clampi(int(n), 0, 100000)
	return s
