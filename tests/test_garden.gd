extends RefCounted
## The weed garden behind the saloon (scripts/world/garden_yard.gd, Game garden_*): beds per upgrade level, buy a
## seed, plant, water, grow overnight, dry out, harvest, dry on the rack, roll a joint, smoke it (high, red eyes),
## sell it (stoned customer: red eyes, calm, the munchies). Run from tests/test_runner.gd (test_garden).

var r: Node


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	# pure rules
	check(Game.garden_beds() == 0 and not Game.garden_plant(0, "desert"), "no garden before the upgrade")
	Game.upgrades["garden"] = 1
	check(Game.garden_beds() == 4 and not Game.garden_plant(4, "desert"), "level 1: four beds, the fifth is shut")
	check(Game.garden_plant(0, "desert") and not Game.garden_plant(0, "cactus"), "one plant per bed")
	check(Game.plot_stage(Game.garden_plot(0)) == "sprout", "a new plant is a sprout")
	check(Game.garden_water(0) and not Game.garden_water(0), "watered once a day")
	Game.garden_overnight()
	check(Game.plot_stage(Game.garden_plot(0)) == "young" and not Game.garden_plot(0).w, "a watered night: it grows, thirsty again")
	check(Game.garden_harvest(0) == 0, "not ripe: nothing to harvest")
	Game.garden_water(0)
	Game.garden_overnight()
	check(Game.plot_stage(Game.garden_plot(0)) == "ready", "Desert Dust is ripe after 2 watered nights")
	Game.garden_overnight()
	Game.garden_overnight()
	check(Game.plot_stage(Game.garden_plot(0)) == "ready", "a ripe plant waits without water")
	check(Game.garden_harvest(0) == 2 and Game.weed_wet == 2 and Game.plot_stage(Game.garden_plot(0)) == "", "harvest: 2 on the rack, bed free")
	check(not Game.roll_joint(), "wet buds do not roll")
	Game.garden_plant(1, "sheriff")
	Game.garden_overnight()
	check(Game.weed == 2 and Game.weed_wet == 0, "dry by the morning")
	Game.garden_overnight()
	check(Game.plot_stage(Game.garden_plot(1)) == "dead", "two dry nights kill a plant")
	check(Game.garden_harvest(1) == 0 and Game.plot_stage(Game.garden_plot(1)) == "", "a dead plant is pulled out")
	# save round trip and bad data
	Game.garden_plant(2, "cactus")
	var saved := Game.sanitize_garden(Game.garden.duplicate(true))
	check(saved.size() == Game.garden.size() and saved[2].s == "cactus", "the garden survives a save")
	check(Game.sanitize_garden([{"s": "oregano", "g": 99}, "x", {"s": "desert", "g": 99, "dry": 50}]) == \
		[{}, {}, {"s": "desert", "g": 9, "w": false, "dry": Game.GARDEN_DRY_DEATH}], "a broken save is cleaned")
	check(Game.sanitize_garden(null) == [], "no garden in an old save")

	# the yard in the world
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	var y := w.garden
	check(y != null and not y.built, "no yard before the upgrade")
	Game.money = 1000
	check(Game.buy_upgrade("garden") and y.built and y._beds[3].visible and not y._beds[4].visible, "the upgrade builds the yard, 4 beds open")
	var p := w.player
	var sack := y.get_node("Seeds_cactus") as Interactable
	var money := Game.money
	sack.interact(p)
	check(p.held == "seed_cactus" and Game.money == money - int(Game.WEED_STRAINS.cactus.seed), "a seed packet bought into the hand")
	check(p._held_visual != null, "the packet is shown in the hand")
	check(y.bed_prompt(0, p.held) == tr("PROMPT_PLANT") % tr("STRAIN_CACTUS"), "the bed offers to plant it")
	y.use_bed(0, p)
	check(p.held == "" and Game.garden_plot(0).s == "cactus", "planted, the hand is free")
	await r._frames(2)
	check(y._plants[0] != null and y._plants[0].get_meta("model") == "weed_sprout", "a sprout shows in the bed")
	(y.get_node("GardenTrough") as Interactable).interact(p)
	check(p.held == "water_bucket", "the bucket from the trough")
	y.use_bed(0, p)
	check(Game.garden_plot(0).w, "watered from the bucket")
	Game.garden[0].g = 3
	Game.weed = 1
	y.use_bed(0, p) # still holding the bucket: harvesting works with anything in hand
	check(Game.weed_wet == 4 and y._bundles.visible, "harvested: the rack fills up")
	p.set_held("")
	var table := y.get_node("RollingTable") as Interactable
	check(table.get_prompt(p) == tr("PROMPT_ROLL") % 1, "the table offers a joint")
	table.interact(p)
	check(p.held == "joint" and Game.weed == 0 and p._held_visual is Smoking, "a joint rolled into the hand")
	# smoking it: high, then red eyes
	var s := p._held_visual as Smoking
	for i in 4:
		p.drink()
		await r._until(func() -> bool: return not s.busy, 200)
	check(p.high >= Player.RED_EYES_FROM, "four puffs: high enough for red eyes (%.2f)" % p.high)
	check(p.drunk_view.visible, "the view goes bloodshot")
	# a customer asks for one: sold, stoned, then the munchies
	var c := w.spawn_customer("traveler")
	await r._frames(2)
	c.state = Customer.State.CONSUMING
	c.timer = 1.0
	c.trouble_at = 30.0
	c.smoke_want = "joint"
	money = Game.money
	c.interact(p)
	check(Game.money > money and c.stoned and c.trouble_at == 0.0, "sold: paid, stoned, no trouble tonight")
	check(c.visual.red_eyes == 1.0, "the customer's eyes go red")
	check(c.timer > 15.0, "a joint keeps them seated longer (%.0f s)" % c.timer)
	c.timer = 0.5
	await r._until(func() -> bool: return c.state != Customer.State.CONSUMING, 1200)
	check(c.state == Customer.State.ORDERING and c.order != "", "the munchies: one more order instead of leaving (state %d, timer %.1f)" % [c.state, c.timer])
	var rr := RandomNumberGenerator.new()
	var joints := 0
	for i in 300:
		if Customer.roll_smoke(rr) == "joint":
			joints += 1
	check(joints > 30 and joints < 95, "about one customer in five asks for a joint (%d / 300)" % joints)
	w.queue_free()
	await r._frames(2)
