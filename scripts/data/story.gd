class_name Story
## Story data (docs/GAME_SCRIPT.md sections 2, 3, 5.2) and pure rules. The state itself lives in
## `Game.story` (saved, v3): {"signatures": [resident ids], "evidence": [ids], "flags": {id: true},
## "payments": [] or one status per PAYMENTS entry}. Only Act I calendar entries have behaviour (StoryDirector).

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
const LOAN_GRANT := 150 ## cash Ezra hands over with the plan (shortcut: balance value, owner playtest)
## Ezra's plan: [due day, amount]. Status per payment: PENDING, PAID, MISSED.
const PAYMENTS := [[10, 80], [20, 200], [30, 350]]
enum Pay { PENDING, PAID, MISSED }


static func fresh() -> Dictionary:
	return {"signatures": [], "evidence": [], "flags": {}, "payments": []}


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


## Index of the next payment to make, -1 when none (no plan, or all settled).
static func next_payment(payments: Array) -> int:
	for i in payments.size():
		if int(payments[i]) == Pay.PENDING:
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
	return s
