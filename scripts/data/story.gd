class_name Story
## Story data (docs/GAME_SCRIPT.md sections 2, 3, 5.2) and pure rules. The state itself lives in
## `Game.story` (saved, v3): {"signatures": [resident ids], "evidence": [ids], "flags": {id: true},
## "payments": [] or one status per PAYMENTS entry, "help": catch-up days left, "amos": sheriff calls so far,
## "raids_won": Monday raids repelled (WANTED poster), "tonic": Quackenbush quest step (Tonic), "tonic_path":
## "" or a Tonic.PATHS choice, "tonic_day": day of the choice, "quack_days": days left as the free dishwasher,
## "tornado_day": day of the last tornado, "debris": DEBRIS ids still lying around town, "broken": tables to repair,
## "train_retry" / "bank_retry": day a failed robbery comes back (0 = none), "loco_day": day the stolen locomotive sits by
## the church, "bank_day" + "bank_drinks" + "bank_prep": the Gentleman's day, drinks served and BANK_PREPS done that day,
## "poor_until": last day of low tips (gold stolen), "ghost_until": last day of the ghost's reputation bonus,
## "nation_retry": day the Tseheyo come back to negotiate (evidence 2 still missing), "vander_day": day Vandermolen arrives}.
## Flags of slice 7: nation_allied / nation_chased (the delegation), vander_refused / vander_sold (his offer; vander_sold is
## the "Sold!" bad ending for slice 8), election_won / election_lost (day 25), sabotage_<day> (today's sabotage countered).
## Calendar entries with behaviour: Act I (StoryDirector) and the Act II tonic quest (Tonic, from day 6 or level 5).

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
	1: ["sheriff_visit"], 2: ["first_trouble"], 3: ["bessie"], 4: ["rosalie"], 5: ["inspection", "loan_offer"],
	6: ["tonic_start", "train_party"], 7: ["raiders_intro"], 10: ["payment_1"], 12: ["moustache_contest"],
	13: ["rumours"], 14: ["tornado"], 16: ["train_robbery"], 18: ["delegation"], 20: ["payment_2"],
	21: ["vandermolen"], 23: ["bank_robbery"], 25: ["elections"], 26: ["big_raid"],
	30: ["payment_3"],
} ## the Fair (prep, eve, evening) is not on the calendar: it follows story.fair_day (Story.fair_event)
## Entries implemented today: on their day the random event roll is skipped.
const ACTIVE := ["sheriff_visit", "first_trouble", "bessie", "inspection", "loan_offer", "train_party", "moustache_contest", "tornado", "train_robbery",
	"delegation", "bank_robbery", "elections"]
## Calendar entries that are also today's event (Game.event) on their day, whatever the roll (calendar id -> event id).
const MANDATORY := ["train_party", "moustache_contest", "tornado", "train_robbery", "delegation", "bank_robbery", "elections"]
const MANDATORY_EVENT := {"elections": "election", "moustache_contest": "moustache"}
const ROSALIE_DAY := 4 ## Rosalie Vance comes in on the train (GDD 5.1); she plays the saloon piano once it is bought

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
## "" = an ordinary day. Later slices add rows (robberies, sabotage, the Nation). The Monday raiders
## are not weighted: raid_due() overrides the roll (100 % in Acts II-IV, 50 % in Act V / free play).
const EVENT_TABLE := [
	[[""], [50, 35, 25, 20, 30]],
	[["festival", "thirsty_miners", "musician_visit"], [30, 20, 15, 10, 15]],
	[["sandstorm"], [10, 10, 10, 5, 8]],
	[["famous_guest", "big_order"], [10, 10, 10, 10, 10]],
	[["gold_rush", "photographer", "love_letter"], [10, 15, 15, 10, 20]], # comic events (4.9)
	[["tornado"], [0, 0, 15, 10, 8]], # GDD 4.2, mandatory on day 14 (CALENDAR)
	[["train_robbery"], [0, 0, 5, 5, 5]], # GDD 4.4, mandatory on day 16
	[["bank_robbery"], [0, 0, 0, 5, 5]], # GDD 4.3, mandatory on day 23
	[["sabotage"], [0, 0, 0, 40, 0]], # GDD 4.8, only once Vandermolen's offer was refused
	[["nation_market"], [0, 0, 5, 5, 8]], # GDD 4.7, Tseheyo market visits, only after the day-18 delegation
]
## Catch-up (GDD 5.1): money < 0 or reputation < HELP_REP gives a help event for HELP_DAYS days.
const HELP_EVENTS := ["festival", "thirsty_miners"]
const HELP_REP := 1.5
const HELP_DAYS := 2
const BENEFIT := 120 ## broke: the town's benefit collection, then HELP_DAYS of busy help events (never a forced sale)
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

## Monday Raiders (GDD 4.1): every Monday from Act II (day 7 = the 2-man introduction), half of them in
## Act V / free play, never while catching up. Per column [I (forced only), II, III, IV, V / free].
const RAID_GANG := [2, 2, 4, 6, 6]
const RAID_BOUNTY := [30, 30, 55, 80, 80]
const RAID_HOUR := 15.0 ## they ride in at 15:00 (or when the doors open, if earlier)
const RAID_TIME := 75.0 ## seconds from the gunshot (about 20 s of walking) before they grab the till
const RAID_LOSS := 0.25 ## share of the cash they take on a failed defence...
const RAID_LOSS_MAX := 100 ## ...capped, to stay fair
const RAID_REP := 0.2
const RAID_TIP := 5 ## per raider, "for the service", when every one of them got his coffee break
const DOG_TIME := 20.0 ## Mortimer on his barrel: the clock stops this long
const SHERIFF_DELAY := 20.0 ## Amos "finishes his sandwich" first
## Mortimer's WANTED poster drops after each raid the player repels (GDD 6), down to "2 $ - or a pie".
const WANTED_BOUNTIES := [500, 300, 150, 60, 20, 2]
## Ambushes (GDD 4.6): chance per supply order (post office crate) by column; an ignored ambush loses
## AMBUSH_LOSS of each crate, except the flour stand-in (wheat beer): "too messy".
const AMBUSH_CHANCE := [0.0, 0.0, 0.2, 0.3, 0.15]
const AMBUSH_LOSS := 0.4
const AMBUSH_KEEP := ["beer_wheat"]

## Dr Quackenbush's Miracle Tonic (GDD 4.5), Act II: starts with Act II (day 6 or level 5). Steps: NONE, SYMPTOMS
## (green customers, find the crate behind the stable), DILEMMA (crate found, Quackenbush's offer), DONE.
enum Tonic { NONE, SYMPTOMS, DILEMMA, DONE }
const TONIC_PATHS := ["denounce", "sabotage", "accept"] ## menu order: the worst one last, never the default focus
const TONIC_CASH := 200 ## "50 % for you, my friend": the worst path pays at once...
const TONIC_REP_DROP := 0.5 ## ...then costs this much reputation each of the next mornings...
const TONIC_CLOSED_AFTER := 3 ## ...and the sheriff closes the saloon on the 3rd day
const TONIC_REP := {"denounce": 0.1, "sabotage": 0.3}
const QUACK_DAYS := 5 ## the ruined doctor washes mugs for free (sabotage)
const GREEN_DRAIN := 2.0 ## green customers lose patience twice as fast
const GREEN_CAPTIONS := 4 ## GREEN_SAY_1..n over their heads

## The tornado (GDD 4.2): mandatory on day 14, then weighted (EVENT_TABLE); Tobias warns the evening before.
## Prep (nail the shutters, bring the barrels in, tie Bessie) from TORNADO_HOUR or when the doors open, then the
## passage; unfinished tasks break saloon tables (repaired for REPAIR_COST each); DEBRIS lands around town.
const TORNADO_HOUR := 14.0
const TORNADO_HOUR_FORCED := 6.6 ## debug --force-event=tornado: right after the New game intro
const TORNADO_PREP := 120.0 ## seconds to get ready
const TORNADO_PASS := 30.0 ## seconds the funnel takes to cross the main street
const TORNADO_WINDOWS := 4
const TORNADO_BARRELS := 3
const TORNADO_NAILS := 3 ## hammer blows per shutter
const TORNADO_BROKEN_MAX := 3
const REPAIR_COST := 15
const DEBRIS_DAYS := 3 ## what landed stays this many days, then the town tidies up
## id -> cash when taken (sold or handed back); "longhorn" goes to the build inventory instead (a decor item).
const DEBRIS := {"piano": 30, "tub": 15, "cow": 5, "longhorn": 0, "purse": 20}

## The train robbery (GDD 4.4): on the 15:30 (TRAIN_SLOT) 4-6 passengers wait on the platform, 2-3 of them Mortimer's
## men dressed as ladies. Each fake has one tell: in the caption over his head (moustache, spurs) or in his answer
## (deep voice, "WHAT?"). Unmask every fake before TRAIN_TIME runs out: the safe gives evidence 1 and a bounty.
## Failed: they steal the locomotive (by the church tomorrow); without evidence 1 the robbery comes back in RETRY_AFTER days.
const TRAIN_SLOT := 2 ## Game.TRAINS index of the 15:30
const TRAIN_TIME := 90.0 ## real seconds of the stop (the town clock holds meanwhile)
const TRAIN_PASSENGERS := Vector2i(4, 6)
const TRAIN_FAKES := Vector2i(2, 3)
const TRAIN_TELLS := ["moustache", "spurs", "voice", "what"]
const CAPTION_TELLS := ["moustache", "spurs"] ## seen over the head; the others are heard (talk)
const LADY_NAMES := 8 ## LADY_NAME_n, LADY_LINE_n (innocent answers), LADY_LOOK_n (innocent captions)
const LADY_LINES := 8
const LADY_LOOKS := 6
const TRAIN_BOUNTY := 60
const TRAIN_REP := 0.2
const ACCUSE_REP := 0.1 ## accusing a real lady
const RETRY_AFTER := 2
const EVIDENCE_MAP := "railway_map" ## evidence 1
## The bank robbery (GDD 4.3): the Gentleman scouts from the saloon bar in the morning; BANK_SLEEP drinks and he
## dozes off over his notebook. Reading it unlocks the preparations (traps in front of the bank, the flour sack swap,
## Amos). At BANK_HOUR he walks out of the bank with the gold; the best preparation decides (bank_outcome).
const BANK_HOUR := 17.0
const BANK_SLEEP := 3
const BANK_PREPS := ["notebook", "banana", "molasses", "flour", "sheriff"]
const BANK_TRAPS := ["banana", "molasses"]
## Outcome = what stopped him (a preparation first, else how he was caught: a won duel, the lasso, the broom).
## The lasso and the broom stop the robbery without a duel: smaller bounty, the town laughs more than it cheers.
const BANK_BOUNTY := {"flour": 100, "traps": 80, "duel": 50, "lasso": 40, "broom": 30, "nothing": 0} ## the clever way pays most
const BANK_REP := {"flour": 0.1, "traps": 0.2, "duel": 0.1, "lasso": 0.05, "broom": 0.05, "nothing": -0.1}
const BANK_METHODS := ["duel", "lasso", "broom"] ## Game.bank_robbery_end records the method as flag "bank_by_<method>"
const POOR_DAYS := 3 ## gold gone: the town tips less...
const POOR_TIPS := 0.75
const GHOST_DAYS := 7 ## floured: "the ghost of Main Street", a little reputation every morning for a week
const GHOST_REP := 0.05
const EZRA_DISCOUNT := 0.3 ## Ezra's gratitude: the next payment of his plan
const EVIDENCE_CONTRACT := "ezra_contract" ## evidence 3 (with Ezra's signature, the 4th)

## The Tseheyo delegation (GDD 4.7): mandatory on day 18 (a Vandermolen rumour, the street barricaded with chairs, Silas in his
## barrel), then market visits (EVENT_TABLE). Chief Aiyana negotiates: NEGOTIATION exchanges, [Aiyana's line, [answer, points]...];
## NEGO_PASS points = a trade alliance (honey and sage, new regulars, signature 3, evidence 2). Otherwise (or "listen to
## Vandermolen") the town chases them: no ingredients for the rest of the game; they come back to talk on a market day.
const DELEGATION_DAY := 18
const DELEGATION_HOUR := 9.0 ## they walk up the street (the barricade stands from the morning)
const NEGOTIATION := [
	["NEGO_1", [["NEGO_1_A", 1], ["NEGO_1_B", 0], ["NEGO_1_C", 0]]], # the noise
	["NEGO_2", [["NEGO_2_A", 1], ["NEGO_2_B", 0], ["NEGO_2_C", 0]]], # the right drink
	["NEGO_3", [["NEGO_3_A", 1], ["NEGO_3_B", -1], ["NEGO_3_C", 0]]], # Silas's barrel creaks: B lets him out
	["NEGO_4", [["NEGO_4_A", 1], ["NEGO_4_B", 0], ["NEGO_4_C", 0]]], # the trade
]
const NEGO_PASS := 3
const NATION_REP := 0.3
const NATION_CHASED_REP := 0.5
const NATION_INGREDIENTS := ["honey", "sage"]
const NATION_SPAWN := 0.9 ## the new regulars: customers come a little more often for good
const NATION_RETRY := 3 ## days before they come back to talk (evidence 2 missing)
const NATION_GIFT := 3 ## units of each ingredient in Aiyana's basket on a market day
const EVIDENCE_DEED := "fake_deed" ## evidence 2
## Vandermolen (Act IV): arrives on the first Act IV morning (day 21 or level 15) that has no mandatory event, in his private
## golden train; offers VANDER_OFFER $ for everything. Refusing (or ignoring him all day) starts the sabotages.
const VANDER_OFFER := 50
## Sabotages (GDD 4.8): one kind per sabotage day, each with a simple counter (sabotage_countered).
const SABOTAGES := ["rats", "inspector", "brass", "leak", "price_war"]
const SABOTAGE_DRAIN := 0.8 ## extra patience lost per second by waiting customers (rats, brass band)
const SABOTAGE_REP := 0.15 ## countered
const FAKE_FINE := 30 ## the fake inspector's fine (paid, or taken at last call)
const PIANO_DUEL := 15 ## Rosalie's fee
const LEAK_EVERY := 6.0 ## seconds per serving lost from the biggest shelf stock while the keg leaks
const LEAK_MAX := 8
const LEAK_HOLD := 2.5 ## seconds holding Interact on the keg
const SPECIAL_EVENING := 10 ## posters and a featured drink (price war counter)
## The election (day 25, Act IV): the saloon is the polling station. A customer served with satisfaction >= VOTE_PERFECT votes
## for the saloon, an unhappy one for Vandermolen; strictly more saloon votes at last call = signature 5. No retry.
const VOTE_PERFECT := 0.7


## Mr. Brimstone's night (owner request 2026-12-14, the devilish scene): from PACT_DAY, the first open evening at
## PACT_HOUR the devil walks in (Brimstone) and offers a pact. Sign: PACT_CASH and PACT_REP at once, and
## PACT_DEBT_DAYS later he comes back for PACT_DEBT_SHARE of the till. Refuse: a little respect from the town.
## Or play him at Twenty-One (CardDuel "brimstone"): won, he pays and goes; lost, the pact stands for nothing.
## "pact": Pact step, "pact_day": the day the debt falls due.
enum Pact { NONE, OFFERED, SIGNED, REFUSED, BEATEN, PAID }
const PACT_DAY := 13
const PACT_HOUR := 21.0
const PACT_CASH := 250
const PACT_REP := 1.5
const PACT_DEBT_DAYS := 7
const PACT_DEBT_SHARE := 0.5
const PACT_REFUSE_REP := 0.3
const PACT_WIN_CASH := 150
const PACT_WIN_REP := 0.8
const PACT_PATHS := ["sign", "refuse", "cards_won", "cards_lost"]


## True when Mr. Brimstone comes tonight: from PACT_DAY until his offer is answered.
static func pact_due(day: int, s: Dictionary) -> bool:
	return day >= PACT_DAY and int(s.get("pact", Pact.NONE)) in [Pact.NONE, Pact.OFFERED]


## What he takes when the debt falls due.
static func pact_debt(money: int) -> int:
	return maxi(0, int(money * PACT_DEBT_SHARE))


static func fresh() -> Dictionary:
	return {"signatures": [], "evidence": [], "flags": {}, "payments": [], "help": 0, "amos": 0, "raids_won": 0,
		"tonic": Tonic.NONE, "tonic_path": "", "tonic_day": 0, "quack_days": 0, "tornado_day": 0, "debris": [], "broken": 0,
		"train_retry": 0, "loco_day": 0, "bank_retry": 0, "bank_day": 0, "bank_drinks": 0, "bank_prep": [], "poor_until": 0, "ghost_until": 0, "nation_retry": 0, "vander_day": 0, "votes_saloon": 0, "votes_baron": 0, ## votes_*: final election tally
		"fair_day": 0, "election_retry": 0, "ending": "", "ending_day": 0, "growth": 0, "funded": 0, "pact": Pact.NONE, "pact_day": 0} ## growth: free-play town growth announced (town_growth); fair_day: the Governor's Fair (0 = not set); ending: ENDINGS id once played


## Today's passengers on the platform (deterministic per day): [{fake, tell, name, line, look}], tell "" when real.
static func train_passengers(day: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash("train%d" % day)
	var n := r.randi_range(TRAIN_PASSENGERS.x, TRAIN_PASSENGERS.y)
	var fakes := mini(r.randi_range(TRAIN_FAKES.x, TRAIN_FAKES.y), n - 2)
	var names := _deal(LADY_NAMES, r)
	var lines := _deal(LADY_LINES, r)
	var looks := _deal(LADY_LOOKS, r)
	var tells := TRAIN_TELLS.duplicate()
	_shuffle(tells, r)
	var seats := range(n)
	_shuffle(seats, r)
	var out := []
	for i in n:
		var k: int = seats.find(i) # the first `fakes` shuffled seats are the fakes
		out.append({"fake": k < fakes, "tell": tells[k] if k < fakes else "", "name": names[i], "line": lines[i], "look": looks[i % looks.size()]})
	return out


## Caption over a passenger's head and her answer to "Good day, madam": localization keys.
static func passenger_caption(p: Dictionary) -> String:
	return "TELL_" + String(p.tell).to_upper() if p.tell in CAPTION_TELLS else "LADY_LOOK_%d" % p.look


static func passenger_answer(p: Dictionary) -> String:
	return "TELL_" + String(p.tell).to_upper() if p.fake and not p.tell in CAPTION_TELLS else "LADY_LINE_%d" % p.line


## The Gentleman's preparations done today (empty on another day).
static func bank_preps(s: Dictionary, day: int) -> Array:
	return s.bank_prep if int(s.bank_day) == day else []


## What happens at 17:00: the best of what was prepared (flour beats traps beats a won duel); `caught_by` = he was
## stopped another way ("lasso", "broom"): that is the outcome when nothing prepared decided it. Never a duel.
static func bank_outcome(preps: Array, duel_won: bool, caught_by := "") -> String:
	if preps.has("flour"):
		return "flour"
	if BANK_TRAPS.all(func(t: String) -> bool: return preps.has(t)):
		return "traps"
	if duel_won:
		return "duel"
	return caught_by if BANK_BOUNTY.has(caught_by) and caught_by != "" else "nothing"


## Amount of payment `i` of Ezra's plan (30 % off once he is grateful).
static func payment_due(i: int, s: Dictionary) -> int:
	var full: int = PAYMENTS[i][1]
	return roundi(full * (1.0 - EZRA_DISCOUNT)) if s.flags.has("ezra_discount_%d" % i) else full


static func _deal(n: int, r: RandomNumberGenerator) -> Array:
	var a := range(1, n + 1)
	_shuffle(a, r)
	return a


static func _shuffle(a: Array, r: RandomNumberGenerator) -> void: # Array.shuffle() ignores our seed
	for i in range(a.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t = a[i]
		a[i] = a[j]
		a[j] = t


## Tables the tornado breaks: half a table per window left open, one if barrels stayed out, one if Bessie
## was not tied (she takes the porch rail with her). 0 when every task is done.
static func tornado_damage(open_windows: int, barrels_out: int, bessie_tied: bool) -> int:
	return mini(TORNADO_BROKEN_MAX, ceili(open_windows / 2.0) + (1 if barrels_out > 0 else 0) + (0 if bessie_tied else 1))


## What lands around town after the passage: the piano on a roof, Ezra in his bathtub, Bessie on a roof
## if she was not tied, and the rare thing that fell from the sky (decor or a purse, by day).
static func tornado_debris(day: int, bessie_tied: bool) -> Array:
	var out := ["piano", "tub"]
	if not bessie_tied:
		out.append("cow")
	out.append("longhorn" if _chance("sky%d" % day) < 0.5 else "purse")
	return out


## True on the mornings the debris has outstayed its welcome.
static func debris_expired(day: int, s: Dictionary) -> bool:
	return not s.debris.is_empty() and day > int(s.tornado_day) + DEBRIS_DAYS


## The tonic quest opens with Act II: day 6 or level 5, whichever comes first.
static func tonic_due(day: int, level: int, s: Dictionary) -> bool:
	return int(s.tonic) == Tonic.NONE and act_index(day, level) >= 1


## Share of today's customers who come in green (tonic drinkers).
static func green_chance(s: Dictionary, day: int) -> float:
	var since := day - int(s.tonic_day)
	match int(s.tonic):
		Tonic.SYMPTOMS, Tonic.DILEMMA:
			return 0.3
		Tonic.DONE:
			match String(s.tonic_path):
				"accept": # the saloon sells it: everybody is green until the sheriff seizes the lot
					return 0.7 if since < TONIC_CLOSED_AFTER else 0.0
				"denounce": # the last flasks in town run out
					return [0.2, 0.1][since] if since < 2 else 0.0
	return 0.0


## The day the sheriff closes the saloon (accepted the deal), -1 otherwise.
static func tonic_closed_day(s: Dictionary) -> int:
	return int(s.tonic_day) + TONIC_CLOSED_AFTER if s.tonic_path == "accept" else -1


## Journal lines of the tonic quest: [key, done] per step reached so far.
static func tonic_steps(s: Dictionary) -> Array:
	var step := int(s.tonic)
	if step == Tonic.NONE:
		return []
	var out := [["TONIC_STEP_1", step > Tonic.SYMPTOMS], ["TONIC_STEP_2", step > Tonic.SYMPTOMS]]
	if step >= Tonic.DILEMMA:
		out.append(["TONIC_STEP_3", step == Tonic.DONE])
	if step == Tonic.DONE:
		out.append(["TONIC_END_" + String(s.tonic_path).to_upper(), true])
	return out


## True when Mortimer's gang rides in on `day` (deterministic per day).
static func raid_due(day: int, level: int, help: bool) -> bool:
	if help or weekday(day) != 0:
		return false
	var act := act_index(day, level)
	if act == 0:
		return false
	return act < 4 or _chance("raid%d" % day) < 0.5


static func raid_gang(day: int, level: int) -> int:
	return 2 if day == 7 else RAID_GANG[act_index(day, level)]


static func raid_bounty(day: int, level: int) -> int:
	return RAID_BOUNTY[act_index(day, level)]


## What the gang takes from the till when they win.
static func raid_loss(cash: int) -> int:
	return clampi(int(cash * RAID_LOSS), 0, RAID_LOSS_MAX)


static func wanted_bounty(raids_won: int) -> int:
	return WANTED_BOUNTIES[clampi(raids_won, 0, WANTED_BOUNTIES.size() - 1)]


## Whether the `n`-th order placed on `day` gets ambushed on the west road.
static func ambushed(day: int, level: int, n: int) -> bool:
	return _chance("ambush%d_%d" % [day, n]) < AMBUSH_CHANCE[act_index(day, level)]


## Servings lost from a crate whose ambush was ignored.
static func ambush_loss(id: String, qty: int) -> int:
	return 0 if id in AMBUSH_KEEP else int(qty * AMBUSH_LOSS)


static func _chance(key: String) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	return r.randf()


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
## yesterday's event again, only help events while catching up. `s` (Game.story) brings back a failed robbery
## whose evidence is still missing (train_retry / bank_retry), never while catching up.
static func roll_event(day: int, level: int, prev: String, help: bool, s := {}) -> String:
	for e: String in MANDATORY: # GDD 5.2: day 14 / 16 / 18 / 23 / 25, before the Monday raid it may fall on
		if events(day).has(e):
			return MANDATORY_EVENT.get(e, e)
	match fair_event(day, s): # the Fair evening; its eve brings everything at once (the raiders ride in, the train is packed)
		"fair":
			return "fair"
		"fair_eve":
			return "raiders"
	if day >= 2 and day == int(s.get("vander_day", 0)) and not vander_met(s):
		return "vandermolen"
	if day < 2 or blocks_random(day):
		return ""
	if raid_due(day, level, help): # GDD 5.3: Mondays override the weighted roll
		return "raiders"
	var ended := String(s.get("ending", "")) != ""
	for e: String in RETRIES: # the campaign is over in free play: no retry for evidence or votes any more
		var retry := int(s.get(RETRIES[e], 0))
		if not help and not ended and retry > 0 and day >= retry:
			return e
	var w := {}
	if help:
		for id: String in HELP_EVENTS:
			w[id] = 1.0
	else:
		w = event_weights(act_index(day, level))
		var flags: Dictionary = s.get("flags", {})
		if not flags.has("vander_refused"): # no sabotage before he was turned down (none at all once sold)
			w.erase("sabotage")
		if day <= DELEGATION_DAY: # market visits only after the first delegation
			w.erase("nation_market")
		if ended:
			var bias: Dictionary = ENDING_BIAS.get(String(s.ending), {})
			for k: String in bias:
				if w.has(k):
					w[k] = float(w[k]) * float(bias[k])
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


# ------------------------------------------------------------------ free play (LOT 4)
## What each ending keeps doing for the saloon every Monday morning of free play: [cash, reputation].
## Note PERK_<ID>. The cash follows the story (a wage, a dividend, gold from the mine...).
const ENDING_PERKS := {
	"sold": [60, 0.0], "treasure": [140, 0.0], "legend": [90, 0.05], "unmasked": [40, 0.1],
	"mayor": [70, 0.05], "nation": [50, 0.05], "tycoon": [120, 0.0], "holds": [50, 0.05],
}
## Free-play event weights by ending (multiplies EVENT_TABLE column V): the town the ending made.
const ENDING_BIAS := {
	"sold": {"big_order": 2.0}, "treasure": {"gold_rush": 3.0}, "legend": {"famous_guest": 3.0},
	"unmasked": {"photographer": 3.0}, "mayor": {"festival": 3.0}, "nation": {"nation_market": 3.0},
	"tycoon": {"thirsty_miners": 2.0, "big_order": 2.0}, "holds": {"musician_visit": 2.0, "thirsty_miners": 2.0},
}
const GROWTH_DAYS := 10 ## free play: Dusty Spur grows one step every GROWTH_DAYS days after the Fair
const GROWTH_MAX := 5
const GROWTH_STEP := 0.05 ## arrivals come 5 % faster per growth step (newcomers settle)
const REQUEST_SHARE := 0.6 ## share of free-play days with a resident's request


## Free play: how far Dusty Spur has grown since the Fair (0..GROWTH_MAX).
static func town_growth(day: int, s: Dictionary) -> int:
	if String(s.get("ending", "")) == "":
		return 0
	# the homestead fund (Game "homestead" upgrade) brings each family GROWTH_DAYS sooner
	return clampi((day - int(s.get("ending_day", day))) / GROWTH_DAYS + int(s.get("funded", 0)), 0, GROWTH_MAX)


## Free play: today's resident request, deterministic per day: [resident index, drink pick 0..1] or [].
static func request_roll(day: int, s: Dictionary) -> Array:
	if String(s.get("ending", "")) == "" or day <= int(s.get("ending_day", day)) or _chance("request%d" % day) >= REQUEST_SHARE:
		return []
	return [int(_chance("request_who%d" % day) * 1000.0), _chance("request_drink%d" % day)]


## Failed events that come back on their retry day (Game.story key), while their evidence is missing.
const RETRIES := {"train_robbery": "train_retry", "bank_robbery": "bank_retry", "nation_market": "nation_retry", "election": "election_retry"}


## Points of a negotiation: `answers` are indices into each NEGOTIATION exchange's answers.
static func negotiation_score(answers: Array) -> int:
	var total := 0
	for i in mini(answers.size(), NEGOTIATION.size()):
		var opts: Array = NEGOTIATION[i][1]
		total += int(opts[clampi(int(answers[i]), 0, opts.size() - 1)][1])
	return total


static func vander_met(s: Dictionary) -> bool:
	return s.flags.has("vander_refused") or s.flags.has("vander_sold")


## Today's sabotage (deterministic per day).
static func sabotage_kind(day: int) -> String:
	return SABOTAGES[int(_chance("sabotage%d" % day) * SABOTAGES.size()) % SABOTAGES.size()]


## Votes [saloon, Vandermolen] -> the saloon wins only with strictly more votes (a tie goes to the baron).
static func election_won(votes: Array) -> bool:
	return int(votes[0]) > int(votes[1])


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


## The hygiene inspection scores the real saloon (Inspection.state): 100 points, INSPECT_COST lost per dirty table,
## dirty mugs still carried, broken table, full stain of floor dirt (Stains.total_dirt), thing lying on the floor,
## each kind capped (INSPECT_CAP). A reasonably kept saloon passes: the floor alone never fails it, two dirty tables do.
const INSPECT_PASS := 60
const INSPECT_COST := {"tables": 25, "mugs": 15, "broken": 10, "floor": 5, "litter": 8}
const INSPECT_CAP := {"tables": 75, "mugs": 15, "broken": 20, "floor": 40, "litter": 24}


## {"score": 0..100, "passed", "issues": [[key, amount, points lost], ...] worst first} for a state dictionary
## with the INSPECT_COST keys ("mugs" = 1 while dirty mugs are carried).
static func inspection_report(st: Dictionary) -> Dictionary:
	var score := 100
	var issues := []
	for k: String in INSPECT_COST:
		var amount := float(st.get(k, 0))
		var lost := mini(roundi(amount * float(INSPECT_COST[k])), int(INSPECT_CAP[k]))
		if lost > 0:
			issues.append([k, amount, lost])
			score -= lost
	issues.sort_custom(func(a: Array, b: Array) -> bool: return int(a[2]) > int(b[2]))
	return {"score": maxi(score, 0), "passed": score >= INSPECT_PASS, "issues": issues}


static func inspection_passed(dirty_tables: int, carrying_mugs: bool, floor_dirt := 0.0, litter := 0, broken := 0) -> bool:
	return inspection_report({"tables": dirty_tables, "mugs": 1 if carrying_mugs else 0, "floor": floor_dirt,
		"litter": litter, "broken": broken}).passed


## Localization key of the journal's current objective.
static func objective(day: int, s: Dictionary, event := "", kind := "") -> String:
	var flags: Dictionary = s.flags
	if event == "tornado" and not flags.has("tornado_%d" % day):
		return "OBJ_TORNADO"
	if event == "train_robbery" and not flags.has("train_%d" % day):
		return "OBJ_TRAIN"
	if event == "bank_robbery" and not flags.has("bank_%d" % day):
		return "OBJ_BANK_PREP" if bank_preps(s, day).has("notebook") else "OBJ_BANK"
	if event == "delegation" and not flags.has("delegation_%d" % day):
		return "OBJ_DELEGATION"
	if event == "nation_market" and not s.evidence.has(EVIDENCE_DEED) and not flags.has("delegation_%d" % day):
		return "OBJ_NATION_RETRY"
	if event == "vandermolen" and not vander_met(s):
		return "OBJ_VANDER"
	if event == "sabotage" and not flags.has("sabotage_%d" % day):
		return "OBJ_SABOTAGE_" + (kind if kind != "" else sabotage_kind(day)).to_upper()
	if event == "election" and not flags.has("election_won") and (not flags.has("election_lost") or int(s.get("election_retry", 0)) == day):
		return "OBJ_ELECTION"
	if String(s.get("ending", "")) != "":
		return "OBJ_FREE" if int(s.broken) == 0 and not seized(s.payments) else ("OBJ_REPAIR" if int(s.broken) > 0 else "OBJ_SEIZED")
	match fair_event(day, s):
		"fair":
			return "OBJ_FAIR"
		"fair_eve":
			return "OBJ_FAIR_EVE"
		"fair_prep":
			return "OBJ_FAIR_PREP"
	if int(s.broken) > 0:
		return "OBJ_REPAIR"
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
	if int(s.tonic) == Tonic.SYMPTOMS:
		return "OBJ_TONIC_1"
	if int(s.tonic) == Tonic.DILEMMA:
		return "OBJ_TONIC_2"
	if s.tonic_path == "accept" and day <= tonic_closed_day(s):
		return "OBJ_TONIC_ACCEPT"
	if day > BESSIE_DAYS.y and not flags.has("bessie"): # missed in Act I: she still waits on the bank porch
		return "OBJ_BESSIE_LATE"
	if next_payment(s.payments) >= 0:
		return "OBJ_PAYMENT"
	if int(s.get("fair_day", 0)) > 0:
		return "OBJ_FAIR_SOON"
	return "OBJ_SOON" if day <= LOAN_OFFER_DAY else "OBJ_LATER"


# ------------------------------------------------------------------ slice 8: the Fair and the endings
## The GDD's final word: the story accompanies the sandbox, no hard deadline. The Governor's Fair is an
## appointment set when Act V opens (never before FAIR_DAY, always FAIR_NOTICE days ahead) that the player
## can push back by telegram as often as needed; essential signatures and evidence all have a second chance.
const FAIR_DAY := 30
const FAIR_NOTICE := 2 ## prep on fair_day - 2, the eve on fair_day - 1
const FAIR_POSTPONE := 3
const FAIR_TARGET := 30 ## customers served on the Fair evening, at most (fair_target)


## The Fair goal for a saloon with `seats`: the open evening lasts Game.DAY_LENGTH (240 s) and a seat turns
## over about every 70 s (walk in, order, drink, leave), so ~3 customers a seat at best; the goal asks for
## about two thirds of that, between 14 and FAIR_TARGET.
static func fair_target(seats: int) -> int:
	return clampi(seats * 2 + 4, 14, FAIR_TARGET)
const FAIR_SWITCH_TIME := 45.0 ## seconds to throw the station switch when the Fair train runs wild
const FAIR_HERO_REP := 0.3
const ELECTION_RETRY := 5 ## days before the council's recount (a lost election can be won again)
const AMENDS := 60 ## chapel: confessing the tonic business brings Hattie's signature back
const LEGEND_REP := 4.0
const LEGEND_LEVEL := 14
const LEGEND_DRINKS := ["legend_royal", "legend_fire", "legend_skull", "legend_vortex"]
## The eight endings, by precedence (ending()). Texts: ENDING_<ID>_TITLE / ENDING_<ID>_TEXT.
const ENDINGS := ["sold", "treasure", "legend", "unmasked", "mayor", "nation", "tycoon", "holds"]
const TYCOON_MONEY := 1500 ## cash on hand for Vandermolen to want you as a partner (Ezra paid off too)


## "fair_prep", "fair_eve", "fair" or "" for `day` (nothing once the campaign has ended).
static func fair_event(day: int, s: Dictionary) -> String:
	var fd := int(s.get("fair_day", 0))
	if fd <= 0 or String(s.get("ending", "")) != "":
		return ""
	match fd - day:
		0:
			return "fair"
		1:
			return "fair_eve"
		2:
			return "fair_prep"
	return ""


## Date of the Fair announced on `day` when Act V opens.
static func fair_date(day: int) -> int:
	return maxi(FAIR_DAY, day + FAIR_NOTICE)


## True when every payment of Ezra's plan is settled (the saloon is safe).
static func plan_paid(payments: Array) -> bool:
	return not payments.is_empty() and payments.all(func(p: int) -> bool: return p == Pay.PAID)


## Every ending open at the end of the Fair, by precedence (the first is the default). Selling is only ever the
## player's explicit choice (Vandermolen's offer): being broke on the Fair evening is not a sale. When several are
## open the player picks one at the confrontation (GameUI.open_confrontation). ctx: {"rep": float, "level": int,
## "money": int, "legends": legendary drinks ever sold, "service": Fair target met}.
static func endings_open(s: Dictionary, ctx: Dictionary) -> Array:
	var flags: Dictionary = s.flags
	if flags.has("vander_sold"):
		return ["sold"]
	var out := []
	var unmasked: bool = s.evidence.size() >= EVIDENCE_MAX
	var legend: bool = unmasked and plan_paid(s.payments) and float(ctx.get("rep", 0.0)) >= LEGEND_REP \
		and int(ctx.get("level", 0)) >= LEGEND_LEVEL and s.signatures.size() >= SIGNATURES_MAX and bool(ctx.get("service", false))
	if legend and int(ctx.get("legends", 0)) >= LEGEND_DRINKS.size():
		out.append("treasure")
	if legend:
		out.append("legend")
	if unmasked:
		out.append("unmasked")
	if flags.has("election_won") and s.signatures.size() >= SIGNATURES_MAX - 1:
		out.append("mayor")
	if flags.has("nation_allied"):
		out.append("nation")
	if plan_paid(s.payments) and int(ctx.get("money", 0)) >= TYCOON_MONEY and not flags.has("nation_allied"):
		out.append("tycoon") # a business partner, not a buyer: the saloon stays yours
	out.append("holds")
	return out


## The default ending (the first open one).
static func ending(s: Dictionary, ctx: Dictionary) -> String:
	return endings_open(s, ctx)[0]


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
	for key: String in ["help", "amos", "raids_won", "tonic_day", "quack_days", "tornado_day", "broken",
			"train_retry", "loco_day", "bank_retry", "bank_day", "bank_drinks", "poor_until", "ghost_until", "nation_retry", "vander_day", "votes_saloon", "votes_baron", "fair_day", "election_retry", "ending_day", "growth", "funded", "pact_day"]:
		var n = src.get(key, 0)
		if n is int or n is float:
			s[key] = clampi(int(n), 0, 100000)
	s.funded = mini(int(s.get("funded", 0)), GROWTH_MAX)
	var bk = src.get("booked", "")
	if bk is String and bk in ["festival", "musician_visit", "thirsty_miners"]:
		s.booked = bk # tomorrow's booked evening (Game.BOOKINGS)
	var pc = src.get("pact", 0)
	if pc is int or pc is float:
		s.pact = clampi(int(pc), Pact.NONE, Pact.PAID)
	var t = src.get("tonic", 0)
	if t is int or t is float:
		s.tonic = clampi(int(t), Tonic.NONE, Tonic.DONE)
	var path = src.get("tonic_path", "")
	if path is String and path in TONIC_PATHS and s.tonic == Tonic.DONE:
		s.tonic_path = path
	elif s.tonic == Tonic.DONE: # a finished quest without a valid choice: treat it as denounced
		s.tonic_path = "denounce"
	s.quack_days = mini(s.quack_days, QUACK_DAYS)
	s.broken = mini(s.broken, TORNADO_BROKEN_MAX)
	var deb = src.get("debris", [])
	if deb is Array:
		for v in deb:
			if v is String and DEBRIS.has(v) and not s.debris.has(v):
				s.debris.append(v)
	var ending = src.get("ending", "")
	if ending is String and ending in ENDINGS:
		s.ending = ending
	s.bank_drinks = mini(s.bank_drinks, BANK_SLEEP)
	var bp = src.get("bank_prep", [])
	if bp is Array:
		for v in bp:
			if v is String and v in BANK_PREPS and not s.bank_prep.has(v):
				s.bank_prep.append(v)
	return s
