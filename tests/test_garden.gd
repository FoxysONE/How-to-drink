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
	Game.day = Game.DOC_DAY # Doc Hempley brings the seeds on day 3 (lot C)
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
	Game.upgrades["garden"] = 3
	check(Customer.weed_chance() > Customer.WEED_CHANCE[1], "a bigger garden brings more smokers")
	Game.upgrades.erase("garden")
	check(Customer.weed_chance() == 0.0, "no garden, no joint asked")
	Game.upgrades["garden"] = 1
	await _lot_c(w)
	_back_door(w)
	w.queue_free()
	await r._frames(2)


## The back door: a clear walk from the hall to the yard, to Doc, and nothing may be built in front of it.
func _back_door(w: SaloonWorld) -> void:
	check(w.level.get_node_or_null("BackDoor") is SwingDoor, "a door in the back wall")
	var x := SaloonWorld.BACK_DOOR_X
	var way: Array[Vector3] = [Vector3(2.7, 0.9, -11.0), Vector3(2.4, 0.9, -12.9), Vector3(x, 0.9, -13.2), Vector3(x, 0.9, -17.4),
		Vector3(-4.2, 0.9, -17.4)]
	var space := w.get_world_3d().direct_space_state
	for i in way.size() - 1:
		var q := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.34 # the player capsule and a hair
		q.shape = s
		q.transform.origin = way[i]
		q.motion = way[i + 1] - way[i]
		q.collision_mask = 1
		check(space.cast_motion(q)[0] >= 1.0, "hall to the yard by the back door, leg %d clear" % (i + 1))
	var poster: Vector3 = Vector3(0.8, 1.0, 0.05)
	check(BuildMode.hits_opening(Vector3(x, 1.6, -15.7), poster), "no poster over the back door")
	# an old save with a solid piece in the doorway and a poster on the door: one moved, one stored
	var id := ""
	var wall_id := ""
	for k: String in Furniture.ITEMS:
		if id == "" and Furniture.ITEMS[k][0] == "floor" and Furniture.ITEMS[k][7]:
			id = k
		if wall_id == "" and Furniture.is_wall(k):
			wall_id = k
	var was := Game.placed
	Game.placed = []
	Game.furniture[id] = 1
	Game.furniture[wall_id] = 1
	Game.place_item(id, Vector3(x, 0, -15.3), 0.0, 0)
	Game.place_item(wall_id, Vector3(x, 1.8, -15.73), PI, 0)
	var fit := Game.fit_layout_to_upstairs()
	check(fit == [1, 1], "old furniture leaves the doorway (%s, %s: %s)" % [id, wall_id, fit])
	Game.placed = was


## Lot C: Doc Hempley, the smell, Amos's search, the palisade and corn, Vandermolen's cut.
func _lot_c(w: SaloonWorld) -> void:
	var y := w.garden
	var p := w.player
	Game.day = 2
	check(Game.upgrade_lock("garden") == "UPG_AFTER_DOC", "no garden before Doc Hempley")
	await r._frames(40)
	check(not y.doc.visible, "no Doc before day 3")
	Game.day = Game.DOC_DAY
	await r._frames(40)
	check(Game.upgrade_lock("garden") == "" and y.doc.visible, "day 3: Doc by his wagon, the garden opens")
	p.set_held("")
	Game.doc_gift = false
	check(Game.take_doc_gift() and not Game.take_doc_gift(), "Doc's free packet, once")
	# smell: plants by stage, less behind the palisade and the corn
	Game.garden = []
	Game.upgrades["garden"] = 3
	for i in 4:
		Game.garden.append({"s": "cactus", "g": 3, "w": false, "dry": 0}) # ripe: 5 each
	Game.smell = 0.0
	Game.upgrades.erase("garden_hide")
	Game.smell_night()
	check(is_equal_approx(Game.smell, 4 * Game.SMELL_STAGE.ready), "four ripe plants smell (%.1f)" % Game.smell)
	Game.smell = 0.0
	Game.upgrades["garden_hide"] = 2
	Game.smell_night()
	check(Game.smell < 7.0, "behind the corn the garden smells much less (%.1f)" % Game.smell)
	Game.upgrades_changed.emit()
	await r._frames(2)
	check(y._corn.visible and y._fences[0].get_child(1).visible and not y._fences[0].get_child(0).visible, "palisade and corn shown")
	# Amos
	check(not Game.amos_due(Game.SMELL_CHECK - 1.0, "", 0.0), "under the threshold Amos stays home")
	check(Game.amos_due(60.0, "", 0.5) and not Game.amos_due(60.0, "paid", 0.0), "a strong smell brings Amos, unless the mayor is paid")
	check(Game.amos_due(40.0, "refused", 0.6) and not Game.amos_due(40.0, "", 0.6), "refusing the mayor brings Amos more often")
	Game.upgrades.erase("garden_hide")
	var money := Game.money
	Game.smell = 70.0
	Game.amos_search()
	var left := 0
	for i in Game.garden.size():
		if Game.plot_stage(Game.garden_plot(i)) != "":
			left += 1
	check(left == 2 and Game.money == money - Game.AMOS_FINE and Game.smell == Game.SMELL_AFTER_SEARCH, "Amos takes half the plants and fines 25 $")
	await r._frames(40)
	check(y.amos.visible, "Amos stands in the yard that day")
	Game.upgrades["garden_hide"] = 2
	Game.amos_search()
	check(int(Game.amos_report.seized) == 0, "behind the corn Amos finds nothing to take")
	# Vandermolen's cut
	Game.joints_sold = Game.VANDER_SALES - 1
	Game.weed_deal = ""
	Game.joint_sold(16)
	check(Game.weed_deal == "offer", "after %d joints the mayor wants his cut" % Game.VANDER_SALES)
	await r._frames(40)
	check(y.vander.visible, "Vandermolen waits in the yard")
	Game.weed_answer("paid")
	money = Game.money
	Game.joint_sold(20)
	check(Game.weed_deal == "paid" and Game.money == money - roundi(20 * Game.VANDER_CUT), "paid: his share of each joint goes to him")
	await r._frames(40)
	check(not y.vander.visible, "he leaves once answered")
	# save round trip
	Game.smell = 55.0
	Game.weed_deal = "refused"
	var d := Game.to_dict()
	Game.smell = 0.0
	Game.weed_deal = ""
	Game.from_dict(d)
	check(Game.smell == 55.0 and Game.weed_deal == "refused" and Game.doc_gift, "smell, deal and Doc's gift survive a save")
	d.weed_town = {"smell": 900, "deal": "hacked"}
	Game.from_dict(d)
	check(Game.smell == 100.0 and Game.weed_deal == "", "a broken save is clamped")
