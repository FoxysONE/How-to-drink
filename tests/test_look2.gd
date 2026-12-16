extends RefCounted
## Owner feedback of 2026-12-16: the skyline is separate ranges (no closed wall), Ultra shows the ground detail, the
## inventory tabs list what Game holds, the first morning rule of the co-op intro. Run from tests/test_runner.gd.

var r: Node


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	check(Net.first_morning(), "day 1 before opening: a co-op partner gets the arrival cinematic")
	Game.day = 2
	check(not Net.first_morning(), "not on day 2")
	Game.reset_new_game()
	# the inventory's contents
	Game.inventory = {"beer_classic": 4}
	Game.pantry = {"wheat": 3}
	Game.arsenal = {"schofield": 1}
	var ids := func(t: String) -> Array: return InventoryPanel.entries(t).map(func(e: Dictionary) -> String: return e.id)
	check("beer_classic" in ids.call("drinks") and "cactus_fizz" in ids.call("drinks"), "inventory: stock and taps")
	check(ids.call("pantry") == ["wheat"], "inventory: pantry")
	check(ids.call("glass").size() == Catalog.CONTAINERS.size(), "inventory: every glass, owned or not")
	check("schofield" in ids.call("gear") and "broom" in ids.call("gear"), "inventory: guns and tools")
	check(ids.call("papers").size() == Game.LICENSES.size(), "inventory: licences")
	check(InventoryPanel.count_text(4) == "x4" and InventoryPanel.count_text(1) == "" and InventoryPanel.count_text(InventoryPanel.TAP) != "", "slot badges")
	for t: String in InventoryPanel.TABS:
		for e: Dictionary in InventoryPanel.entries(t):
			check(not String(e.name).begins_with("INV_") and ResourceLoader.exists(e.icon), "inventory entry %s has a name and an icon" % e.id)
	# the world
	var q := Settings.quality
	Settings.quality = 3
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	await r.get_tree().process_frame
	for t: String in InventoryPanel.TABS:
		Services.open(w.ui, "inventory", t)
		check(w.ui.is_modal_open() and w.ui._modal.find_child("Slots", true, false) != null, "inventory tab opens: " + t)
	w.ui.close_modal()
	var g: GroundDetail = w._ground_detail
	var full := g.shown()
	check(full > 2000, "Ultra: the ground is dressed (%d pieces)" % full)
	check(not g.free_at(Vector2(0, -6)) and g.free_at(Vector2(0, 11)), "nothing grows inside the saloon")
	Settings.quality = 2
	w._apply_quality()
	check(g.shown() > 0 and g.shown() < full / 2, "High: a third of it")
	Settings.quality = 0
	w._apply_quality()
	check(g.shown() == 0 and not g.visible, "Low: none")
	Settings.quality = q
	w._apply_quality()
	w.queue_free()
	await r.get_tree().process_frame
	Game.reset_new_game()
