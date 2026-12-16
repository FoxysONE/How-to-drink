extends Node
## The two sides of tests/net_bench.gd (lives on the root so it survives scene changes).

const PORT := 24599
const ADDRESS_FILE := "user://net_bench_address.txt"
## `-- internet` (tools/run_net_test.ps1 -Internet): the host really opens the router, the client joins by the
## public address (needs a router with UPnP and NAT loopback).
var internet := "internet" in OS.get_cmdline_user_args()
var role := ""
var fails := 0


func check(cond: bool, what: String) -> void:
	print("NET CHECK %s %s %s" % ["ok" if cond else "FAIL", role, what])
	if not cond:
		fails += 1


func _ready() -> void:
	Game.save_dir = "user://test_saves/" # never the player's saloons
	if role == "host":
		_host()
	else:
		_client()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _until(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while t < sec:
		if cond.call():
			return true
		await _wait(0.1)
		t += 0.1
	return cond.call()


## The first morning's arrival cinematic plays here too, and gives the screen back when skipped.
func _intro() -> void:
	var found: Array[Cutscene] = []
	await _until(func() -> bool:
		for n in Net.world.get_children():
			if n is Cutscene:
				found.append(n)
				return true
		return false, 5.0)
	check(not found.is_empty(), "the arrival cinematic plays")
	if found.is_empty():
		return
	await _wait(2.0)
	found[0].skipping = true
	check(await _until(func() -> bool: return Game.cutscenes == 0 and not Game.ui_blocking, 10.0), "the cinematic gives the screen back")


func _done() -> void:
	print("NET DONE %s %d" % [role, fails])
	Net.leave()
	get_tree().quit(1 if fails > 0 else 0)


func _host() -> void:
	Game.reset_new_game()
	Game.money = 500
	Net.my_name = "Host"
	if internet:
		DirAccess.remove_absolute(ADDRESS_FILE)
		Net.upnp_enabled = true
	check(Net.host(PORT) == OK, "hosting")
	Game.intro_pending = true # what the menu does for a new saloon
	get_tree().change_scene_to_file("res://scenes/game.tscn")
	check(await _until(func() -> bool: return Net.world != null, 30.0), "host world up")
	await _intro()
	if internet:
		check(await _until(func() -> bool: return Net.router_state != "trying", 30.0) and Net.router_state == "open",
			"the router opened the port by itself (%s)" % Net.router_state)
		var f := FileAccess.open(ADDRESS_FILE, FileAccess.WRITE)
		f.store_string(Net.public_address)
		f.close()
	var w: SaloonWorld = Net.world
	w.story.enabled = false
	w._spawn_timer = 99999.0
	check(await _until(func() -> bool: return Net.names.size() == 2, 40.0), "a player joined")
	await _wait(3.0)
	Game.day = Game.DOC_DAY # Doc Hempley is there, and the mayor waits for an answer (the weed garden)
	Game.weed_deal = "offer"
	Game.furniture["three_leg_stool"] = 2
	Game.friendship["gus"] = 0.5
	Game.open_saloon()
	var c := w.spawn_customer("traveler")
	var c2 := w.spawn_customer("cowboy")
	Game.staff["cleaner"] = true
	w.sync_staff()
	await _wait(1.5)
	c._moving = false
	c.global_position = Vector3(1.0, 0.0, -6.0)
	c.order = "cactus_fizz"
	c.state = Customer.State.ORDERING
	c2._moving = false
	c2.global_position = Vector3(-2.0, 0.0, -6.0)
	c2.rowdy_time = -60.0
	c2.state = Customer.State.ROWDY
	Game.notify("HOST NOTE")
	check(await _until(func() -> bool: return c.state == Customer.State.CONSUMING, 25.0), "the client's serve reached the customer")
	check(await _until(func() -> bool: return Slap.hits(c) > 0 or Slap.is_out(c), 25.0), "the client's slap landed on the real customer")
	check(await _until(func() -> bool: return Net.remote.has(2) or Net.remote.size() > 0, 5.0), "the client is shown here")
	var rp: RemotePlayer = Net.remote.values()[0] if Net.remote.size() > 0 else null
	check(rp != null and await _until(func() -> bool: return rp.down, 25.0), "the client lies dead drunk here")
	if rp:
		check(rp._prompt.get_prompt(w.player) == tr("PROMPT_CPR"), "mouth-to-mouth offered on them")
		rp._prompt.interact(w.player)
	check(StoryMirror.collect(w).size() == 1, "only the cleaner is the host's own here (%s)" % [StoryMirror.collect(w).map(func(v: Node) -> String: return str(v.get_path()))])
	check(c2.state != Customer.State.ROWDY, "the troublemaker was settled by the client")
	check(Game.doc_gift, "the client's free packet is marked given here")
	check(Game.placed.size() == 1 and absf(float(Game.placed[0].x) - 3.0) < 0.01, "the client's furniture stands here, the piece taken back is gone (%d)" % Game.placed.size())
	check(await _until(func() -> bool: return "cup" in Game.curios and not w.curios.nodes.has("cup"), 5.0), "the curiosity the client picked is gone here")
	check(int(Game.bonds.get("gus", {}).get("step", 0)) == 1, "the story the client heard counts here")
	check(Game.weed_deal == "paid", "the client's answer to the mayor reached the host (%s)" % Game.weed_deal)
	await _wait(6.0)
	_done()


func _client() -> void:
	await _wait(4.0) # the host builds its town first
	Net.my_name = "Guest"
	Game.money = 1
	var address := "127.0.0.1"
	if internet:
		check(await _until(func() -> bool: return FileAccess.get_file_as_string(ADDRESS_FILE) != "", 60.0), "the host gave its internet address")
		address = FileAccess.get_file_as_string(ADDRESS_FILE)
		DirAccess.remove_absolute(ADDRESS_FILE)
	check(Net.join(address, PORT) == OK, "joining by the %s address" % ("internet" if internet else "local"))
	check(await _until(func() -> bool: return Net.world != null, 60.0), "client world up")
	await _intro()
	var w: SaloonWorld = Net.world
	var notes := []
	Game.notified.connect(func(t: String) -> void: notes.append(t))
	check(Net.is_client() and Game.money == 500, "the host's money arrived (%d)" % Game.money)
	check(await _until(func() -> bool: return Net.remote.has(1), 5.0), "the host is shown here")
	check(Blackout.coop_partners == 1, "one partner")
	var before := Game.money
	Game.buy_ingredient("wheat")
	check(await _until(func() -> bool: return Game.money < before, 5.0), "a purchase paid on the host (%d -> %d)" % [before, Game.money])
	var found := [] # a lambda cannot assign an outer local: it fills this instead
	await _until(func() -> bool:
		for n in w.customers.get_children():
			if n is Customer and n.puppet and n.state == Customer.State.ORDERING:
				found.append(n)
				return true
		return false, 25.0)
	var cust: Customer = found[0] if not found.is_empty() else null
	check(cust != null, "a puppet customer ordering here")
	if cust:
		var money := Game.money
		w.player.set_held(cust.order)
		cust.interact(w.player)
		check(w.player.held == "", "the drink left the hand")
		check(await _until(func() -> bool: return Game.money > money, 6.0), "the drink paid on the host (%d -> %d)" % [money, Game.money])
		var dir := -w.player.global_transform.basis.z
		Slap.hit(cust, dir) # what Slap.land does on a customer in reach
		Net.slap(cust, dir)
		check(Slap.hits(cust) == 1, "the slap shows here")
	check(await _until(func() -> bool: return Net.mirror.people.size() == 1, 8.0), "the host's cleaner is seen here (%d)" % Net.mirror.people.size())
	check("HOST NOTE" in notes, "the host's notes are read here")
	var rowdy := []
	await _until(func() -> bool:
		for n in w.customers.get_children():
			if n is Customer and n.state == Customer.State.ROWDY:
				rowdy.append(n)
				return true
		return false, 5.0)
	check(not rowdy.is_empty(), "the troublemaker shows here")
	if not rowdy.is_empty():
		rowdy[0].interact(w.player)
		var talk := w.ui._modal as TalkView
		check(talk != null and talk.choice_texts().size() == 3, "he can be handled from here (no duel)")
		if talk:
			talk.pick(1)
	var gold := Game.money
	check(Game.mine_gold() == Game.MINE_NUGGET, "a nugget picked here")
	check(await _until(func() -> bool: return Game.money >= gold + Game.MINE_NUGGET, 6.0), "the nugget paid on the host (%d -> %d)" % [gold, Game.money])
	check(await _until(func() -> bool: return Game.day == Game.DOC_DAY and Game.weed_deal == "offer" and w.garden.doc.visible and w.garden.vander.visible, 10.0),
		"Doc Hempley and the mayor stand in the yard here too")
	check(Game.take_doc_gift(), "Doc's free packet taken here")
	Game.weed_answer("paid")
	check(await _until(func() -> bool: return Game.doc_gift and Game.weed_deal == "paid" and not w.garden.vander.visible, 6.0), "the host's answer came back, the mayor leaves")
	check(not Game.take_doc_gift(), "no second packet")
	check(await _until(func() -> bool: return Game.free_count("three_leg_stool") == 2, 5.0), "the host's furniture can be placed from here")
	var a := Game.place_item("three_leg_stool", Vector3(3.0, 0, -8.0), 0.0, 0)
	var b := Game.place_item("three_leg_stool", Vector3(4.0, 0, -8.0), 0.0, 0)
	check(a > 0 and b > 0 and a != b and Game.placed.size() == 2, "two pieces placed here (%d, %d)" % [a, b])
	Game.remove_placed(b)
	await _wait(2.5)
	check(Game.placed.size() == 1 and Game.placed_index(a) >= 0, "the host kept the one left, under the same id")
	Game.take_curio("cup")
	check(await _until(func() -> bool: return "cup" in Game.curios, 5.0), "a curiosity picked here counts")
	Game.bond_advance("gus")
	check(await _until(func() -> bool: return int(Game.bonds.get("gus", {}).get("step", 0)) == 1, 5.0), "a regular's story heard here counts")
	w.player.blackout.pass_out()
	check(await _until(func() -> bool: return not w.player.blackout.down, 30.0), "brought round by the host's mouth-to-mouth")
	await _wait(1.0)
	_done()
