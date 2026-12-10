class_name Progression
## Data-driven progression: XP and levels, 6 skills (V9 icons), achievements and the drink collection.
## All numbers live here; Game stores only xp, skill levels, achievements and counters.

const MAX_LEVEL := 30
const SKILL_MAX := 5
const LEVEL_BONUS_MONEY := 20 ## every level pays a little, every 5th pays more

# xp needed to go from level n to n+1
static func xp_for(level: int) -> int:
	return 40 + 25 * level

const XP := {"serve": 8, "serve_perfect": 6, "incident": 20, "mix": 4, "day": 25, "chat": 3, "new_drink": 15, "minigame": 10}

# id: [name key, desc key, effect per level, icon]
const SKILLS := {
	"earnings": ["SK_EARNINGS", "SK_EARNINGS_DESC", 0.05, "earnings"],     # drink prices +5 %
	"customers": ["SK_CUSTOMERS", "SK_CUSTOMERS_DESC", 0.05, "customers"], # arrivals come 5 % faster
	"negotiation": ["SK_NEGOTIATION", "SK_NEGOTIATION_DESC", 0.04, "negotiation"], # purchases -4 %
	"serving": ["SK_SERVING", "SK_SERVING_DESC", 0.06, "serving"],         # customer patience +6 %
	"style": ["SK_STYLE", "SK_STYLE_DESC", 0.08, "style"],                 # tips +8 %
	"speed": ["SK_SPEED", "SK_SPEED_DESC", 0.04, "speed"],                 # walking speed +4 %
}

# rank by level: [min level, name key, icon]
const RANKS := [[1, "RANK_NOVICE", "novice"], [4, "RANK_BARTENDER", "bartender"], [8, "RANK_MANAGER", "manager"],
	[14, "RANK_NOTABLE", "notable"], [20, "RANK_OWNER", "owner"], [27, "RANK_LEGEND", "legend"]]

# id: [name key, desc key, stat, target, icon, reward money]
const ACHIEVEMENTS := {
	"first_pour": ["ACH_FIRST", "ACH_FIRST_DESC", "served", 1, "serve", 10],
	"regulars": ["ACH_REGULARS", "ACH_REGULARS_DESC", "served", 25, "customers", 40],
	"hundred": ["ACH_HUNDRED", "ACH_HUNDRED_DESC", "served", 100, "saloon", 120],
	"peacemaker": ["ACH_PEACE", "ACH_PEACE_DESC", "peaceful", 5, "cowboy", 60],
	"collector": ["ACH_COLLECTOR", "ACH_COLLECTOR_DESC", "collection", 10, "accuracy", 80],
	"rich": ["ACH_RICH", "ACH_RICH_DESC", "earned", 1500, "wealth", 150],
}


static func level_for(total_xp: int) -> int:
	var lvl := 1
	var left := total_xp
	while lvl < MAX_LEVEL and left >= xp_for(lvl):
		left -= xp_for(lvl)
		lvl += 1
	return lvl


## [xp inside this level, xp this level needs]
static func progress_in_level(total_xp: int) -> Array:
	var lvl := 1
	var left := total_xp
	while lvl < MAX_LEVEL and left >= xp_for(lvl):
		left -= xp_for(lvl)
		lvl += 1
	return [left, xp_for(lvl)]


static func rank_of(level: int) -> Array:
	var r: Array = RANKS[0]
	for x: Array in RANKS:
		if level >= x[0]:
			r = x
	return r


static func skill_icon(id: String) -> String:
	return "res://assets/ui/progress/skill_%s.png" % SKILLS[id][3]
