class_name GuideTips
## After the first-day guide (Game.TUTORIAL), the same card introduces the other systems one at a time, when each one
## starts to matter. A tip shows once per saloon (Game.tips), never in an event, with a quiet gap in between.

const SHOW := 16.0
const GAP := 35.0
## [id, first day, key action named in the text ("" = none)]. Strings: TIP_<ID>. Order = priority.
const TIPS := [
	["dirty", 1, ""], ["stains", 1, ""], ["mix", 2, ""], ["journal", 2, "journal"], ["map", 2, "map"], ["store", 2, ""],
	["horse", 2, ""], ["friends", 3, ""], ["garden", 3, ""], ["ledger", 3, ""], ["build", 3, "layout"], ["staff", 4, ""],
	["curios", 4, ""], ["smell", 4, ""], ["payments", 6, "journal"], ["cellar", 6, ""], ["rooms", 8, ""], ["bonds", 4, ""],
]

static var _left := 0.0
static var _wait := 20.0
static var _now := ""


## The tip to show right now ("" = none). Call every frame with the HUD's delta.
static func step(world: SaloonWorld, delta: float) -> String:
	if _now != "":
		_left -= delta
		if _left > 0.0:
			return text(_now)
		_now = ""
		_wait = GAP
	_wait -= delta
	if _wait > 0.0 or Game.tutorial < Game.TUTORIAL.size() or Game.event in ["tornado", "raiders", "train_robbery", "bank_robbery"]:
		return ""
	var id := next(world)
	if id == "":
		_wait = 4.0
		return ""
	Game.tips.append(id)
	_now = id
	_left = SHOW
	return text(id)


static func reset() -> void:
	_now = ""
	_wait = 20.0


## First unseen tip whose moment has come.
static func next(world: SaloonWorld) -> String:
	for t: Array in TIPS:
		if not t[0] in Game.tips and Game.day >= int(t[1]) and due(t[0], world):
			return t[0]
	return ""


static func due(id: String, world: SaloonWorld) -> bool:
	var prep: bool = Game.phase == Game.Phase.PREP
	match id:
		"dirty": return world != null and world.tables.any(func(t: Node) -> bool: return t.dirty)
		"stains": return not Game.stains.is_empty()
		"mix", "journal", "store", "ledger", "curios", "horse", "map": return prep
		"friends": return prep and Game.friendship.is_empty()
		"garden": return prep and Game.upgrade_level("garden") == 0 and Game.money >= 100
		"build": return Game.furniture.size() > 0 and Game.placed.is_empty()
		"staff": return prep and Game.staff.is_empty() and Game.money >= 120
		"smell": return Game.smell >= Game.SMELL_CHECK * 0.6
		"payments": return prep and not Game.story.payments.is_empty()
		"cellar": return prep
		"rooms": return prep and Game.upgrade_level("rooms") == 0 and Game.money >= 250
		"bonds": return Bonds.STORIES.any(func(r: String) -> bool: return Game.bond_ready(r))
	return false


static func text(id: String) -> String:
	var s: String = TranslationServer.translate("TIP_" + id.to_upper())
	for t: Array in TIPS:
		if t[0] == id and t[2] != "":
			return s % Settings.key_label(t[2])
	return s
