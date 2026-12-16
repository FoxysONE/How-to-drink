extends RefCounted
## Co-op pieces that run without a network (the two-process check is tools/run_net_test.ps1): solo is never a
## client, Game's mutators run locally; the live state round-trips through net_state / apply_net_state with its
## signals; a puppet customer follows its snapshots; a RemotePlayer shows a partner standing, riding, lying dead
## drunk with the mouth-to-mouth prompt; the arrival puts the player in the saddle in front of the saloon.
## Run from tests/test_runner.gd (test_coop).

var r: Node


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	check(not Net.active() and not Net.is_client() and not Net.forward(&"earn", [1, 0]), "solo: no session, nothing forwarded")
	check(not Net.upnp_enabled, "headless: no router is touched")
	for a: String in ["10.0.0.4", "192.168.1.20", "172.16.0.1", "172.31.9.9", "100.64.0.1", "100.127.1.1", "169.254.1.1"]:
		check(Net.is_private_address(a), "%s is not reachable from the internet" % a)
	for a: String in ["8.8.8.8", "172.32.0.1", "100.128.0.1", "192.169.1.1"]:
		check(not Net.is_private_address(a), "%s is a public address" % a)
	for k: String in ["NET_ROUTER_TRYING", "NET_ROUTER_OPEN", "NET_ROUTER_FAILED", "NET_ROUTER_CGNAT", "NET_COPY_ADDRESS", "NET_ADDRESS_COPIED"]:
		check(tr(k) != k, "%s has a text" % k)
	var m := Game.money
	Game.earn(10, 0)
	check(Game.money == m + 10, "solo: Game mutators run here")
	# the live state round trip
	var st := Game.net_state()
	check(st.has("money") and st.has("phase") and st.has("inventory") and not st.has("horse"), "the live state carries the economy, not the horse")
	var got := [false, false]
	var on_money := func(_v: int) -> void: got[0] = true
	var on_phase := func(_p: int) -> void: got[1] = true
	Game.money_changed.connect(on_money)
	Game.phase_changed.connect(on_phase)
	st.money = Game.money + 77
	st.phase = Game.Phase.OPEN
	st.day_time = 12.5
	Game.apply_net_state(st)
	check(Game.money == m + 87 and Game.phase == Game.Phase.OPEN and is_equal_approx(Game.day_time, 12.5), "applied: money, phase, clock")
	check(got[0] and got[1], "with their signals (HUD, world)")
	Game.money_changed.disconnect(on_money)
	Game.phase_changed.disconnect(on_phase)
	Game.reset_new_game()
	# the world: a puppet customer, a partner, the arrival in the saddle
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	await r._frames(3)
	check(Net.world == w, "the world registers with Net")
	var host_c := w.spawn_customer("traveler")
	await r._frames(2)
	check(String(host_c.name).begins_with("C"), "customers get a shared network name (%s)" % host_c.name)
	host_c.order = "cactus_fizz"
	host_c.state = Customer.State.ORDERING
	var snap := host_c.net_snap()
	var pup := Customer.new()
	pup.puppet = true
	pup.name = "PuppetTest"
	pup.setup(w, "traveler", int(host_c.get_meta("seed")))
	pup.position = Vector3(2, 0, -3)
	w.customers.add_child(pup)
	await r._frames(2)
	snap[1] = Vector3(1.0, 0.0, -6.0)
	pup.net_apply(snap)
	await r._until(func() -> bool: return pup.global_position.distance_to(Vector3(1.0, 0.0, -6.0)) < 0.1, 400)
	check(pup.global_position.distance_to(Vector3(1.0, 0.0, -6.0)) < 0.1 and pup.state == Customer.State.ORDERING and pup.order == "cactus_fizz", "a puppet follows its snapshot")
	check(pup.get_prompt(w.player).contains(tr("PROMPT_WANTS") % tr(Game.DRINKS.cactus_fizz.name)), "and asks like the real one")
	snap[3] = Customer.State.CONSUMING
	pup.net_apply(snap)
	check(is_instance_valid(pup._served_glass), "served on the host: its glass shows here")
	for i in 12:
		pup.net_missing()
	await r._frames(2)
	check(not is_instance_valid(pup) or pup.is_queued_for_deletion(), "gone from the snapshots: it leaves")
	var rp := RemotePlayer.make(2, "Lucky Joe")
	w.add_child(rp)
	await r._frames(2)
	rp.apply(Vector3(0.5, 0, -6.0), PI, "cactus_fizz", false, false, false, 0.0)
	check(rp._label.text.contains("Lucky Joe") and rp._label.text.contains(tr(Game.DRINKS.cactus_fizz.name)), "a partner: name and what they hold")
	check(rp._prompt.get_prompt(w.player) == "" and rp._prompt.collision_layer == 0, "no mouth-to-mouth while they stand")
	rp.apply(Vector3(0.5, 0, -6.0), PI, "", true, false, false, 3.0)
	check(rp.mounted and rp._horse != null and rp._horse.visible and rp.visual.pose == CharacterVisual.Pose.SIT, "riding: on a horse")
	rp.apply(Vector3(0.5, 0, -6.0), PI, "", false, false, true, 0.0)
	check(rp.down and not rp._horse.visible and rp._prompt.collision_layer == 8 and rp._prompt.get_prompt(w.player) == tr("PROMPT_CPR"), "dead drunk: lying, mouth-to-mouth offered")
	rp.queue_free()
	Cutscene.ride_in(w)
	await r._frames(2)
	check(w.player.mount == w.horse and w.player.global_position.distance_to(Cutscene.ARRIVAL) < 0.3, "the arrival: in the saddle in front of the saloon")
	w.queue_free()
	await r._frames(3)
	check(Net.world == null, "the world leaves Net")
	Game.reset_new_game()
