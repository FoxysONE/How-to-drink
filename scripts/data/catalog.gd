class_name Catalog
## Data-driven goods of the saloon. Three kinds of things, kept apart:
##  - DRINKS: what customers order (40 fictional drinks from the V13 pack + the 3 house taps).
##    Fields: name (tr key), family, container (a glass id), color, icon, buy (price of one serving
##    bought ready-made), sell (menu price), recipe {ingredient: n}, prep (seconds to mix a batch),
##    rarity, unlock {rep | day | license | story flag}, likes (customer archetypes that favour it).
##  - INGREDIENTS: raw goods bought in packs and mixed into drinks at the bar.
##  - CONTAINERS: glassware (3D models glass_*); a drink can only be served once its container is owned.
## Balance (tests/econ_sim.gd): house taps cost a keg refill per serving (tap_cost) so they are not free money.
## Prices are fictional. Base taps (cactus_fizz, sarsaparilla, golden_dust) never run out.

const PACK := 6        ## servings per bought pack
const BATCH := 3       ## servings produced by one mix
const ICON := "res://assets/ui/drinks/%s.png"

const BASE := {
	"cactus_fizz": {"name": "DRINK_CACTUS", "price": 6, "color": Color("8fa37e"), "icon": "res://assets/ui/icons/drink_cactus_fizz.png", "family": "house", "container": "tankard", "tap_cost": 2},
	"sarsaparilla": {"name": "DRINK_SARSA", "price": 5, "color": Color("8a5a35"), "icon": "res://assets/ui/icons/drink_sarsaparilla.png", "family": "house", "container": "tankard", "tap_cost": 1},
	"golden_dust": {"name": "DRINK_GOLDEN", "price": 9, "color": Color("e0b54a"), "icon": "res://assets/ui/icons/drink_golden_dust.png", "family": "house", "container": "shot", "tap_cost": 4},
}

# id: [family, v13 file, container, colour, tier 0..3, recipe, prep s, unlock, likes]
const _D := {
	# beer
	"beer_wheat": ["beer", "wheat", "pint", "e6c35a", 0, {"wheat": 2, "hops": 1}, 8, {}, ["farmer", "commoner"]],
	"beer_frost": ["beer", "frost", "pint", "cfe6ee", 0, {"hops": 2, "mint": 1}, 8, {}, ["commoner", "traveler"]],
	"beer_sheriff": ["beer", "sheriff", "tankard", "c8892e", 1, {"hops": 2, "wheat": 1}, 9, {"day": 2}, ["sheriff", "miner"]],
	"beer_clover": ["beer", "clover", "tankard", "8fa37e", 1, {"hops": 2, "lime": 1}, 9, {"day": 2}, ["farmer", "traveler"]],
	"beer_classic": ["beer", "classic", "tankard", "d9a441", 0, {"wheat": 1, "hops": 2}, 8, {}, ["miner", "cowboy", "farmer"]],
	"beer_amber": ["beer", "amber", "tankard", "b8732e", 1, {"hops": 2, "cinnamon": 1}, 10, {"rep": 1.5}, ["miner", "merchant"]],
	"beer_longhorn": ["beer", "longhorn", "tankard", "5a3a22", 1, {"hops": 2, "coffee": 1}, 10, {"rep": 1.5}, ["cowboy", "outlaw"]],
	"beer_dark": ["beer", "dark", "tankard", "3a2418", 2, {"hops": 3, "coffee": 1, "vanilla": 1}, 12, {"rep": 2.0}, ["undertaker", "stranger"]],
	# whiskey
	"whiskey_cactus": ["whiskey", "cactus", "shot", "9fb27a", 1, {"grapes": 2, "chili": 1}, 10, {"license": "spirits"}, ["cowboy", "outlaw"]],
	"whiskey_cowboy": ["whiskey", "cowboy", "rocks", "c8892e", 1, {"wheat": 2, "sugar": 1}, 10, {"license": "spirits"}, ["cowboy", "sheriff"]],
	"whiskey_barrel": ["whiskey", "barrel", "rocks", "a9672a", 2, {"wheat": 3, "cinnamon": 1}, 12, {"license": "spirits"}, ["banker", "merchant"]],
	"whiskey_gold_star": ["whiskey", "gold_star", "snifter", "e0b54a", 2, {"wheat": 3, "cacao": 1}, 12, {"license": "spirits", "rep": 2.0}, ["sheriff", "banker"]],
	"whiskey_longhorn": ["whiskey", "longhorn", "rocks", "8a5a2b", 1, {"wheat": 2, "cinnamon": 1}, 10, {"license": "spirits"}, ["miner", "farmer"]],
	"whiskey_stallion": ["whiskey", "stallion", "snifter", "3a2a20", 2, {"wheat": 3, "coffee": 1}, 12, {"license": "spirits", "rep": 2.0}, ["outlaw", "cowboy"]],
	"whiskey_mountain": ["whiskey", "mountain", "snifter", "d9b46a", 2, {"wheat": 3, "mint": 1}, 12, {"license": "spirits", "rep": 2.5}, ["traveler", "miner"]],
	"whiskey_outlaw": ["whiskey", "outlaw", "shot", "6a3a1a", 1, {"wheat": 2, "chili": 1}, 10, {"license": "spirits"}, ["outlaw", "stranger"]],
	# cocktails
	"cocktail_copper": ["cocktail", "copper_lime", "tankard", "c9a24a", 1, {"lime": 2, "sugar": 1, "mint": 1}, 14, {"rep": 1.0}, ["merchant", "traveler"]],
	"cocktail_blue": ["cocktail", "blue_tropical", "coupe", "4aa0d8", 2, {"blueberries": 2, "lime": 1, "sugar": 1}, 15, {"rep": 2.0}, ["banker", "merchant"]],
	"cocktail_orange": ["cocktail", "orange", "wine", "f09a3a", 1, {"orange": 2, "sugar": 1}, 14, {"rep": 1.0}, ["commoner", "farmer"]],
	"cocktail_margarita": ["cocktail", "margarita", "coupe", "b8d88a", 2, {"lime": 2, "chili": 1, "sugar": 1}, 15, {"rep": 2.0}, ["cowboy", "traveler"]],
	"cocktail_sunrise": ["cocktail", "sunrise", "wine", "f27a3a", 1, {"orange": 2, "cherries": 1}, 14, {"rep": 1.0}, ["commoner", "traveler"]],
	"cocktail_cherry": ["cocktail", "cherry", "coupe", "c8283a", 1, {"cherries": 2, "sugar": 1}, 14, {"rep": 1.5}, ["outlaw", "commoner"]],
	"cocktail_mint": ["cocktail", "mint", "rocks", "7ac89a", 1, {"mint": 2, "sugar": 1, "lime": 1}, 14, {"rep": 1.5}, ["sheriff", "merchant"]],
	# Act II reward (Story tonic quest): no alcohol, no effect, sells very well
	"honest_tonic": ["cocktail", "mint", "pint", "b5d98a", 1, {"mint": 1, "lime": 1, "sugar": 1}, 10, {"story": "honest_tonic"}, ["farmer", "commoner", "traveler", "merchant", "preacher", "miner", "cowboy"]],
	# Act III reward (the Tseheyo trade alliance): honey and sage
	"treaty_tea": ["craft", "honey", "pint", "e0a83a", 1, {"honey": 1, "sage": 1, "lime": 1}, 10, {"story": "nation_allied"}, ["traveler", "farmer", "preacher", "merchant", "hotelier"]],
	"cocktail_red": ["cocktail", "red_martini", "coupe", "a01830", 2, {"cherries": 2, "grapes": 1, "sugar": 1}, 15, {"rep": 2.5}, ["banker", "stranger"]],
	# craft spirits
	"craft_chili": ["craft", "chili", "shot", "d8402a", 2, {"chili": 3, "sugar": 1}, 16, {"license": "spirits", "rep": 1.5}, ["outlaw", "cowboy"]],
	"craft_vanilla": ["craft", "vanilla", "snifter", "e8d29a", 2, {"vanilla": 2, "sugar": 2}, 16, {"license": "spirits", "rep": 1.5}, ["musician", "commoner"]],
	"craft_moonshine": ["craft", "moonshine", "flask", "e8f0e8", 1, {"wheat": 3, "sugar": 1}, 14, {"license": "spirits"}, ["miner", "outlaw", "farmer"]],
	"craft_cacao": ["craft", "honey", "snifter", "e0a83a", 2, {"cacao": 2, "wheat": 2}, 16, {"license": "spirits", "rep": 2.0}, ["hotelier", "commoner"]],
	"craft_herbal": ["craft", "herbal", "snifter", "6a9a6a", 2, {"mint": 2, "lime": 1, "cinnamon": 1}, 16, {"license": "spirits", "rep": 2.0}, ["preacher", "undertaker"]],
	"craft_lavender": ["craft", "lavender", "snifter", "9a7ac8", 2, {"cacao": 1, "mint": 1, "vanilla": 1}, 16, {"license": "spirits", "rep": 2.5}, ["musician", "banker"]],
	"craft_agave": ["craft", "agave", "shot", "4aa8b8", 2, {"lime": 2, "chili": 1, "sugar": 1}, 16, {"license": "spirits", "rep": 2.0}, ["cowboy", "traveler"]],
	"craft_cherry": ["craft", "cherry", "snifter", "a8283a", 2, {"cherries": 3, "sugar": 1}, 16, {"license": "spirits", "rep": 2.0}, ["commoner", "musician"]],
	# legendary
	"legend_royal": ["legendary", "royal", "snifter", "b8a0e8", 3, {"grapes": 3, "vanilla": 2, "cacao": 1}, 22, {"license": "legendary", "rep": 3.0}, ["banker", "stranger"]],
	"legend_fire": ["legendary", "fire", "shot", "f05a1a", 3, {"chili": 3, "cinnamon": 2, "cherries": 1}, 22, {"license": "legendary", "rep": 3.0}, ["outlaw", "stranger"]],
	"legend_skull": ["legendary", "skull", "flask", "9ad8a8", 3, {"mint": 2, "coffee": 2, "chili": 1}, 22, {"license": "legendary", "rep": 3.5}, ["undertaker", "stranger"]],
	"legend_vortex": ["legendary", "vortex", "coupe", "6a5ad8", 3, {"blueberries": 3, "grapes": 2}, 24, {"license": "legendary", "rep": 3.5}, ["stranger", "musician"]],
	"legend_ice": ["legendary", "ice", "snifter", "a8e8f8", 3, {"mint": 3, "lime": 2, "sugar": 1}, 24, {"license": "legendary", "rep": 3.5}, ["banker", "traveler"]],
	"legend_cosmic": ["legendary", "cosmic", "coupe", "7a3ac8", 3, {"blueberries": 2, "grapes": 2, "vanilla": 1, "cacao": 1}, 26, {"license": "legendary", "rep": 4.0}, ["stranger", "musician"]],
	"legend_sun": ["legendary", "sun", "snifter", "f8c83a", 3, {"orange": 3, "cacao": 2, "cinnamon": 1}, 26, {"license": "legendary", "rep": 4.0}, ["banker", "sheriff"]],
	"legend_amethyst": ["legendary", "amethyst", "wine", "9a4ac8", 3, {"grapes": 4, "cherries": 2}, 26, {"license": "legendary", "rep": 4.5}, ["stranger", "banker"]],
}
const FAMILY_BUY := {"beer": 2, "whiskey": 3, "cocktail": 3, "craft": 5, "legendary": 8}
const RARITY := ["common", "rare", "epic", "legendary"]

# id: [icon file (V5/V2), price of one unit, colour]
const INGREDIENTS := {
	"hops": ["hops", 2], "wheat": ["wheat", 1], "grapes": ["grapes", 3], "sugar": ["sugar", 1], "lime": ["lime", 2],
	"orange": ["orange", 2], "mint": ["mint", 2], "cherries": ["cherries", 3], "vanilla": ["vanilla", 4], "cinnamon": ["cinnamon", 3],
	"chili": ["chili", 2], "coffee": ["coffee", 3], "cacao": ["cacao", 4], "blueberries": ["blueberries", 3],
	"honey": ["honey", 3], "sage": ["sage", 2], # Story.NATION_INGREDIENTS: only through the trade alliance
}
## Icons reused for ingredients without their own art (no new assets this slice).
const ING_ICON_ALIAS := {"mint": "res://assets/ui/ingredients/mint_forge.png", "honey": "res://assets/ui/drinks/craft_honey.png",
	"sage": "res://assets/ui/ingredients/mint.png"}
const ING_ICON := "res://assets/ui/ingredients/%s.png"


static func ingredient_icon(id: String) -> String:
	return ING_ICON_ALIAS.get(id, ING_ICON % id)


## The Tseheyo goods are sold only once the alliance is signed (lost for good when the town chased them).
static func ingredient_unlocked(id: String) -> bool:
	return not id in Story.NATION_INGREDIENTS or Game.story_flag("nation_allied")

# id: [glass model, price]
const CONTAINERS := {
	"tankard": ["glass_tankard", 0], "pint": ["glass_pint", 0], "shot": ["glass_shot", 0],
	"rocks": ["glass_rocks", 30], "wine": ["glass_wine", 35], "snifter": ["glass_snifter", 45],
	"coupe": ["glass_coupe", 50], "flask": ["hip_flask", 40],
}
const CONT_ICON := "res://assets/ui/glass/%s.png"

static var _cache := {}


static func _build() -> void:
	if not _cache.is_empty():
		return
	for id: String in BASE:
		var b: Dictionary = BASE[id].duplicate()
		b.id = id
		b.sell = b.price
		b.buy = 0
		b.recipe = {}
		b.prep = 0
		b.rarity = "common"
		b.unlock = {}
		b.likes = []
		b.infinite = true
		b.tap_cost = int(b.get("tap_cost", 0))
		_cache[id] = b
	for id: String in _D:
		var d: Array = _D[id]
		var tier: int = d[4]
		var buy: int = FAMILY_BUY[d[0]] + tier
		_cache[id] = {"id": id, "name": "DR_" + id.to_upper(), "family": d[0], "icon": ICON % (d[0] + "_" + d[1]), "container": d[2],
			"color": Color(d[3]), "buy": buy, "sell": int(round(buy * 2.4)) + tier, "price": int(round(buy * 2.4)) + tier,
			"recipe": d[5], "prep": d[6], "rarity": RARITY[mini(tier, 3)] if d[0] != "legendary" else "legendary", "unlock": d[7], "likes": d[8], "infinite": false, "tap_cost": 0}


static func table() -> Dictionary:
	_build()
	return _cache


static func has(id: String) -> bool:
	_build()
	return _cache.has(id)


static func get_drink(id: String) -> Dictionary:
	_build()
	return _cache[id]


static func all_ids() -> Array:
	_build()
	return _cache.keys()


static func ids_of(family: String) -> Array:
	_build()
	return _cache.keys().filter(func(k: String) -> bool: return _cache[k].family == family)


## Why a drink is not available yet ("" = unlocked): used by the store and the bar menu.
static func lock_reason(id: String) -> String:
	var u: Dictionary = get_drink(id).unlock
	if u.has("story") and not Game.story_flag(u.story):
		return "LOCK_STORY"
	if u.has("license") and not Game.licenses.has(u.license):
		return "LOCK_LICENSE_" + String(u.license).to_upper()
	if u.has("rep") and Game.reputation < float(u.rep):
		return "LOCK_REP"
	if u.has("day") and Game.day < int(u.day):
		return "LOCK_DAY"
	return ""


static func container_owned(id: String) -> bool:
	return Game.containers.has(get_drink(id).container)


static func pack_price(id: String) -> int:
	return Game.deal(get_drink(id).buy * PACK)


static func ing_pack_price(id: String) -> int:
	return Game.deal(INGREDIENTS[id][1] * PACK)


## Weighted random order: house taps always, shelf drinks when stocked, favourites of the archetype x3.
static func pick(arch: String, rng: RandomNumberGenerator) -> String:
	var ids := orderable(arch)
	var so := Game.special_order() # a request or exceptional order: more customers ask for that drink
	var wanted := String(so[0]) if not so.is_empty() else ""
	var total := 0.0
	var w: Array[float] = []
	for id: String in ids:
		var d := get_drink(id)
		var x := 3.0 if d.infinite else 1.0
		if arch in d.likes:
			x *= 3.0
		if id == wanted:
			x *= 3.0
		w.append(x)
		total += x
	var r := rng.randf() * total
	for i in ids.size():
		r -= w[i]
		if r <= 0.0:
			return ids[i]
	return ids[0]


## Drinks a customer of an archetype may order: unlocked, glass owned, in stock (base drinks always).
static func orderable(arch: String) -> Array:
	var out: Array = []
	for id: String in all_ids():
		var d := get_drink(id)
		if d.infinite or (Game.stock(id) - int(Game.reserved.get(id, 0)) > 0 and lock_reason(id) == "" and container_owned(id)):
			out.append(id)
	return out
