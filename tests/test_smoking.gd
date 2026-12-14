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
	for id: String in Smoking.ITEMS:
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
	w.queue_free()
	await r._frames(2)
	Game.reset_new_game()
