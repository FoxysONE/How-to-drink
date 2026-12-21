extends RefCounted
## Cigars and cigarettes (scripts/player/smoking.gd): taken from the boxes on the bar, smoked with the drink key
## (lit on the first puff, shorter each puff, gone after ITEMS[id].puffs), kept half-smoked in the hotbar,
## thrown without breaking. Run from tests/test_runner.gd (test_smoking); TEST_ONLY=test_smoking alone.

var r: Node


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	var p := w.player
	var box0 := w.level.get_node_or_null("Tobacco_cigar") as Interactable
	check(box0 != null and not box0.visible and box0.collision_layer == 0, "no tobacco on the bar before the upgrade")
	Game.money = 1000
	check(Game.buy_upgrade("tobacco") and box0.visible and box0.collision_layer == 8, "the tobacco upgrade puts the boxes on the bar")
	for id: String in SaloonWorld.TOBACCO: # the bar boxes (the joint comes from the garden: test_garden)
		var box := w.level.get_node_or_null("Tobacco_" + id) as Interactable
		check(box != null and box.find_children("*", "MeshInstance3D", true, false).size() > 0, "the %s box stands on the bar" % id)
		check(ResourceLoader.exists("res://assets/ui/items/%s.png" % id) and tr(Smoking.ITEMS[id].name) != Smoking.ITEMS[id].name, "%s has its icon and name" % id)
		if box == null:
			continue
		p.set_held("dirty_mugs")
		check(box.get_prompt(p) == tr("PROMPT_HANDS_FULL"), "hands full: no %s" % id)
		p.set_held("")
		check(box.get_prompt(p) == tr("PROMPT_TAKE") % Smoking.item_name(id), "the box offers a %s" % id)
		box.interact(p)
		await r._frames(2)
		check(p.held == id and p._held_visual is Smoking and p.puffs_left == Smoking.ITEMS[id].puffs, "a fresh %s in hand" % id)
		var s := p._held_visual as Smoking
		check(not s.lit, "not lit before the first puff")
		var slot: Dictionary = p.hotbar.slots()[0]
		check(slot.label == Smoking.item_name(id) and String(slot.icon).ends_with(id + ".png"), "the hand slot shows the %s" % id)
		check(w.ui._held_key_hint(id).contains(tr("ACT_PUFF")) and w.ui._held_key_hint("cactus_fizz").contains(tr("ACT_DRINK")), "the HUD tells which key smokes / drinks")
		check(p.drink(), "the drink key takes a puff")
		check(not p.drink(), "one puff at a time")
		await r._until(func() -> bool: return not s.busy, 200)
		check(s.lit and p.puffs_left == Smoking.ITEMS[id].puffs - 1, "lit by the first puff, one puff fewer")
		var len0 := s._model.scale.x
		check(len0 < 1.0, "it burns shorter (%.2f)" % len0)
		# put away in the hotbar and taken out again: still half-smoked and lit
		p.hotbar.select(1)
		await r._frames(2)
		p.hotbar.select(0)
		await r._frames(2)
		var s2 := p._held_visual as Smoking
		check(p.held == id and s2 != null and s2.left == Smoking.ITEMS[id].puffs - 1 and s2.lit, "kept half-smoked in the hotbar")
		if id == "cigarette":
			while p.held == id:
				var cur := p._held_visual as Smoking
				if cur == null or not p.drink():
					break
				await r._until(func() -> bool: return not is_instance_valid(cur) or not cur.busy, 200)
			check(p.held == "" and p.puffs_left == 0, "smoked down to the stub, the hand is free")
		else:
			var t := p.throw_held()
			check(t != null and not t.breakable and p.held == "", "a cigar thrown away does not shatter")
	# sold to a customer who asks for one over their drink (Customer.roll_smoke / sell_smoke)
	var rr := RandomNumberGenerator.new()
	var asks := 0
	for i in 200:
		if Customer.roll_smoke(rr) != "":
			asks += 1
	check(asks > 40 and asks < 120, "about %d%% of customers ask for a smoke (%d / 200)" % [int(Customer.SMOKE_CHANCE * 100), asks])
	var c := w.spawn_customer("traveler")
	await r._frames(2)
	c.state = Customer.State.CONSUMING
	c.timer = 10.0
	c.smoke_want = "cigar"
	p.set_held("")
	check(c.get_prompt(p).contains(tr("PROMPT_WANTS") % Smoking.item_name("cigar")), "the customer asks for a cigar")
	p.take_smoke("cigarette")
	c.interact(p)
	check(p.held == "cigarette" and c.smoke_want == "cigar", "a cigarette is not the cigar they asked for")
	p.take_smoke("cigar")
	check(c.get_prompt(p).contains(tr("PROMPT_SELL_SMOKE") % [Smoking.item_name("cigar"), Smoking.ITEMS.cigar.price]), "the prompt offers to sell it with its price")
	var cash := Game.money
	c.interact(p)
	await r._frames(3)
	check(p.held == "" and c.smoke_want == "" and Game.money >= cash + int(Smoking.ITEMS.cigar.price), "sold: paid %d $ (+tip), the hand is free" % (Game.money - cash))
	check(is_instance_valid(c.smoking) and c.smoking.is_inside_tree() and c.timer > 15.0, "the customer smokes it at the table, staying longer")
	var mouth := c.smoking.global_position
	check(mouth.distance_to(c.global_position + Vector3(0, 1.4, 0)) < 0.7, "the cigar is at their mouth (%.2f m off)" % mouth.distance_to(c.global_position + Vector3(0, 1.4, 0)))
	c.leave(true)
	check(c.smoke_want == "", "leaving drops the request")
	# dead drunk: passed out on the floor, comes round alone (solo) or with mouth-to-mouth (co-op)
	p.drunk = 0.0
	await r._frames(2)
	Blackout.coop_partners = 0
	p.drunk = Blackout.PASS_OUT - 0.1
	p.set_held("golden_dust")
	p.drink()
	await r._frames(3)
	check(p.blackout.down, "one shot too many: passed out")
	check(p.get_prompt(p) == "", "no mouth-to-mouth on yourself")
	var at := p.global_position
	await r._until(func() -> bool: return p.camera.position.y < 0.5 and absf(p.camera.rotation.z) > 1.0, 3000)
	check(p.camera.position.y < 0.5 and absf(p.camera.rotation.z) > 1.0, "the view is on the floor, on its side")
	check(p.global_position.distance_to(at) < 0.05 and not p.drink(), "no walking or drinking while out")
	p.blackout.t = Blackout.WAKE_ALONE - 0.05
	await r._frames(10)
	check(not p.blackout.down and p.drunk <= Blackout.WAKE_DRUNK, "alone: comes round, still tipsy (%.1f)" % p.drunk)
	await r._until(func() -> bool: return p.camera.position.y > 1.2, 120)
	check(p.camera.position.y > 1.2, "back on the feet")
	Blackout.coop_partners = 1
	p.blackout.pass_out()
	check(p.blackout.wake_after == Blackout.WAKE_COOP, "co-op: lying there until a partner comes")
	var partner := Player.new() # stands in for the co-op partner (not in the tree: only its identity is used)
	check(p.get_prompt(partner) == tr("PROMPT_CPR"), "the partner sees the mouth-to-mouth prompt")
	p.interact(partner)
	check(p.blackout.reviving == partner and p.get_prompt(partner) == "", "mouth-to-mouth under way")
	await r._until(func() -> bool: return not p.blackout.down, 300)
	check(not p.blackout.down, "brought round by the partner")
	partner.free()
	Blackout.coop_partners = 0
	# drunk: the view swims and doubles from a couple of glasses on, nothing when sober (DrunkView)
	p.drunk = 0.0
	await r._frames(2)
	check(p.drunk_view != null and not p.drunk_view.visible, "sober: a clear view")
	p.set_held("golden_dust")
	for i in 5:
		p.set_held("golden_dust")
		p.drink()
	await r._frames(2)
	check(p.drunk > 2.0 and p.drunk_view.visible and p.drunk_view.amount > 0.7, "five shots: the view swims (%.2f)" % p.drunk_view.amount)
	check(DrunkView.strength(0.6) > 0.0 and DrunkView.strength(0.6) < 0.3, "two glasses: just a little")
	# the saloon ledger, a catalogue (LedgerPanel)
	Game.money = 1000
	w.ui.open_ledger()
	await r._frames(2)
	var cards: Node = w.ui._modal.find_child("Cards", true, false)
	check(cards != null and cards.get_child_count() == Game.UPGRADES.size(), "the ledger shows a card per upgrade")
	for id: String in LedgerPanel.MODELS:
		check(ResourceLoader.exists("res://assets/ui/items/upg_%s.png" % id), "%s has its picture" % id)
	check(LedgerPanel.MODELS.size() == Game.UPGRADES.size(), "every upgrade has a model")
	var card := w.ui._modal.find_child("Card_rooms", true, false) as Button
	card.pressed.emit()
	await r._frames(2)
	var buy := w.ui._modal.find_child("Buy", true, false) as Button
	var lv := Game.upgrade_level("rooms")
	check(buy != null and not buy.disabled and w.ui._modal.find_child("Preview", true, false) != null, "the selected upgrade: 3D preview and buy button")
	buy.pressed.emit()
	await r._frames(2)
	check(Game.upgrade_level("rooms") == lv + 1 and w.ui.is_modal_open(), "bought from the ledger, which stays open")
	var pips: Node = w.ui._modal.find_child("Card_rooms", true, false).find_child("Pips", true, false)
	check(pips != null and pips.get_child_count() == Game.UPGRADES.rooms.costs.size(), "the levels show as pips")
	w.ui.open_ledger("staff")
	await r._frames(2)
	var hire := w.ui._modal.find_child("Hire", true, false) as Button
	check(w.ui._modal.find_child("Card_cleaner", true, false) != null and hire != null, "the staff tab: cards and a hire button")
	w.ui.close_modal()
	w.queue_free()
	await r._frames(2)
	Game.reset_new_game()
