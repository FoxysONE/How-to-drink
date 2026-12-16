extends Node
## Economy simulator: virtual days for three player profiles. Run with
##   tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/econ_sim.tscn
## It reuses Catalog / Game / Story constants, so it cannot drift from the game data. It finds imbalances;
## it does not replace human playtests. Ezra's plan (Story.LOAN_GRANT, Story.PAYMENTS) is replayed over 30 days.

const OPEN_SECONDS := 240.0
const JOINT_PAID := 21 ## 16 $ and a usual tip (tests/garden_balance.gd)
var DAYS := int(OS.get_environment("SIM_DAYS")) if OS.get_environment("SIM_DAYS") != "" else 30
var garden := OS.get_environment("SIM_GARDEN") != "0" ## the weed garden is worked as soon as its beds are bought
var joints := 0
## Per profile: seconds the player needs per customer (walk, grab, serve), satisfaction, saves for Ezra.
## "poor" = slow, sloppy and impulsive (buys like the average player, never puts money aside).
const PROFILES := {
	"poor": {"serve": 14.0, "sat": 0.6, "saves": false, "buys": "average"},
	"beginner": {"serve": 7.0, "sat": 0.75, "saves": true, "buys": "beginner"},
	"average": {"serve": 7.0, "sat": 0.85, "saves": true, "buys": "average"},
	"expert": {"serve": 7.0, "sat": 0.95, "saves": true, "buys": "expert"},
}
const SAVE_AHEAD := 4 ## days before a due date a saving player stops buying upgrades
## SIM_BASELINE=1: replay the money sinks as they were before the 2026-12-13 balance lot (no rooms, taps,
## icebox, homestead or bookings) to compare before / after on the same customers.
var baseline := OS.get_environment("SIM_BASELINE") == "1"
const NEW_SINKS := ["rooms", "brass_taps", "icebox", "homestead"]
var spent := {}


func _ready() -> void:
	print("== margin per serving (cost of ingredients / BATCH) ==")
	var rows: Array = []
	for id: String in Catalog.all_ids():
		var d := Catalog.get_drink(id)
		if d.infinite:
			rows.append([id, d.price, 0.0, 0.0])
			continue
		var cost := 0.0
		for ing: String in d.recipe:
			cost += Catalog.INGREDIENTS[ing][1] * d.recipe[ing]
		cost /= Catalog.BATCH
		rows.append([id, d.sell, cost, d.sell - cost])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[3] > b[3])
	for r: Array in rows:
		print("PERF-ECON %-20s sell %3d  cost %5.2f  profit %5.2f  prep %2ds" % [r[0], r[1], r[2], r[3], Catalog.get_drink(r[0]).prep])
	for profile: String in PROFILES:
		_run(profile)
	get_tree().quit()


func _run(name: String) -> void:
	spent = {}
	joints = 0
	var prof: Dictionary = PROFILES[name]
	var profile: String = prof.buys
	Game.reset_new_game()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var log: Array[String] = []
	var plan: Array[String] = []
	for day in range(1, DAYS + 1):
		Game.day = day
		if day == Story.LOAN_OFFER_DAY + 1:
			Game.money += Story.LOAN_GRANT
		Game.reputation = clampf(Game.reputation, 0.0, 5.0)
		_restock(profile)
		var t := 0.0
		var served := 0
		var revenue := 0
		var booked := String(Game.story.get("booked", ""))
		Game.story.erase("booked")
		var spawn := float(Game.EVENTS[booked].get("spawn", 1.0)) if booked != "" else 1.0
		var tips := float(Game.EVENTS[booked].get("tips", 1.0)) if booked != "" else 1.0
		var patient := float(Game.EVENTS[booked].get("patience", 1.0)) if booked != "" else 1.0
		while t < OPEN_SECONDS:
			t += (16.0 / (1.0 + Game.reputation * 0.2)) * rng.randf_range(0.7, 1.3) * spawn
			if t >= OPEN_SECONDS or served * float(prof.serve) * Game.prep_mult() ** 0.3 > t + 30.0 * patient:
				continue # player saturated: customer walks away
			var arch: String = ["miner", "cowboy", "farmer", "merchant", "banker", "traveler", "outlaw", "commoner"][rng.randi() % 8]
			var id := Catalog.pick(arch, rng)
			var d := Catalog.get_drink(id)
			if not d.infinite:
				Game.inventory[id] = Game.stock(id) - 1
			else:
				Game.money -= d.tap_cost
			var sat: float = minf(1.0, prof.sat + (0.08 if Game.upgrade_level("icebox") > 0 else 0.0))
			var tip := roundi(d.price * 0.5 * sat * tips)
			Game.money += d.price + tip
			revenue += d.price + tip
			served += 1
			if garden and rng.randf() < Customer.weed_chance() and Game.roll_joint():
				Game.money += JOINT_PAID
				revenue += JOINT_PAID
				joints += JOINT_PAID
				Game.joint_sold(JOINT_PAID)
			Game.reputation = minf(5.0, Game.reputation + 0.012 * sat)
		if garden:
			_work_garden()
		var upkeep := 10 + 5 * Game.upgrade_count() + Game.rooms_let() * Game.ROOM_LINEN
		Game.money -= upkeep
		Game.money += Game.rooms_let() * Game.room_rent()
		for p: Array in Story.PAYMENTS:
			if day == int(p[0]):
				var ok := Game.money >= int(p[1])
				if ok:
					Game.money -= int(p[1])
				plan.append("day %d %s %d $ (cash left %d)" % [day, "PAID" if ok else "MISSED", p[1], Game.money])
		if day % 5 == 0 or day == 1:
			log.append("day %2d: served %2d revenue %4d money %5d rep %.2f licenses %s upgrades %s" % [day, served, revenue, Game.money, Game.reputation, Game.licenses, Game.upgrades])
		var reserve := 0
		if prof.saves:
			for p: Array in Story.PAYMENTS:
				if int(p[0]) >= day and int(p[0]) - day <= SAVE_AHEAD:
					reserve = int(p[1])
		Game.money -= reserve
		_buy_progress(profile)
		Game.money += reserve
	print("== profile: ", name, " (baseline sinks)" if baseline else " (with the new sinks)")
	print("PERF-ECON spent ", spent, "  joints sold for ", joints)
	for l in log:
		print("PERF-ECON ", l)
	for l in plan:
		print("PERF-ECON plan ", l)


## One garden day (same routine as tests/garden_balance.gd): harvest, replant, water, then the night.
func _work_garden() -> void:
	for i in Game.garden_beds():
		Game.garden_harvest(i)
		if Game.plot_stage(Game.garden_plot(i)) == "" and Game.money > 80 and Game.buy_seed("cactus"):
			Game.garden_plant(i, "cactus")
		Game.garden_water(i)
	Game.garden_overnight()


## What each profile does before opening.
func _restock(profile: String) -> void:
	if profile == "beginner":
		return # house taps only
	var best := _best_affordable(profile)
	for id in best:
		var d := Catalog.get_drink(id)
		var batches := 3 if profile == "average" else 5
		for i in batches:
			var cost := 0
			for ing: String in d.recipe:
				cost += Catalog.INGREDIENTS[ing][1] * d.recipe[ing]
			if Game.money < cost:
				break
			Game.money -= cost
			Game.inventory[id] = Game.stock(id) + Catalog.BATCH


func _best_affordable(profile: String) -> Array:
	var out: Array = []
	for id: String in Catalog.all_ids():
		var d := Catalog.get_drink(id)
		if d.infinite or Catalog.lock_reason(id) != "" or not Catalog.container_owned(id):
			continue
		out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool: return Catalog.get_drink(a).sell > Catalog.get_drink(b).sell)
	return out.slice(0, 2 if profile == "average" else 4)


func _buy_progress(profile: String) -> void:
	if profile == "beginner":
		return
	for id: String in Game.LICENSES:
		if not Game.licenses.has(id) and Game.reputation >= Game.LICENSES[id].rep and Game.money > Game.LICENSES[id].price + 60:
			Game.money -= Game.LICENSES[id].price
			Game.licenses.append(id)
	for id: String in Catalog.CONTAINERS:
		if not Game.containers.has(id) and Game.money > Catalog.CONTAINERS[id][1] + 80:
			Game.money -= Catalog.CONTAINERS[id][1]
			Game.containers.append(id)
	for id: String in Game.UPGRADES:
		if baseline and id in NEW_SINKS:
			continue
		var c := Game.next_upgrade_cost(id)
		if c > 0 and Game.money > c + 60 and Game.upgrade_lock(id) == "":
			Game.money -= c
			Game.upgrades[id] = Game.upgrade_level(id) + 1
			spent[id] = int(spent.get(id, 0)) + c
	# a comfortable saloon books a busy evening now and then (average: once a week, expert: twice)
	if not baseline and Game.money > 700 and Game.day > 3 and Game.day % (7 if profile == "average" else 4) == 0:
		Game.money -= Game.BOOKINGS.festival
		Game.story.booked = "festival"
		spent.booked = int(spent.get("booked", 0)) + Game.BOOKINGS.festival
