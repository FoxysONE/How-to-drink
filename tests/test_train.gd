extends RefCounted
## The train (scripts/world/train.gd, owner 2026-12-15): thirsty passengers in the coach windows pay double for the
## drink they call for; the cars are solid and carry a rider; a rider jumps off before the town limit.
## Run from tests/test_runner.gd (test_train); TEST_ONLY=test_train runs it alone.

var r: Node


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	var a := Train.thirsty_for(3, 1, 0.0)
	check(a == Train.thirsty_for(3, 1, 0.0), "the same stop gives the same passengers (co-op)")
	check(a.size() == 2 and Train.thirsty_for(3, 1, 2.5).size() == 3, "2 passengers, 3 with a good name")
	check(a[0].seat != a[1].seat and Game.DRINKS.has(a[0].want), "different windows, a drink the saloon pours")
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	var t := w.get_node("Train") as Train
	var t0: float = Game.TRAINS[0]
	Game.forced_hour = t0 + 0.5
	await r._frames(3)
	check(t.position.x == Train.STOP_X and t.passengers.size() >= 2, "stopped in the station with thirsty passengers")
	var wp: Train.WindowPassenger = t.passengers[0]
	check(wp.global_position.z < Train.TRACK_Z, "they lean out on the station side")
	var p := w.player
	var money := Game.money
	p.set_held(wp.want)
	check(wp.prompt(p).contains(str(wp.price())), "the prompt offers the drink at its price")
	wp.use(p)
	check(wp.served and p.held == "" and Game.money == money + int(Game.DRINKS[wp.want].price) * Train.THIRSTY_MULT,
		"served: the glass goes up, double the price comes down")
	check(wp.prompt(p) == "", "a served passenger asks for nothing more")
	# ride: on the back platform of the first coach while the train pulls out
	var coach: Node3D = t._coaches[0]
	p.global_position = coach.to_global(Vector3(0, 1.1, 3.4))
	p.velocity = Vector3.ZERO
	await r._frames(10)
	check(p.is_on_floor() and p.global_position.y > 0.9, "standing on the coach platform")
	var h := t0 + Train.DWELL + 0.1 * Train.LEAVE
	var x0 := p.global_position.x
	var tx0 := t.position.x
	for i in 40:
		h += 0.002
		Game.forced_hour = h
		await r._frames(1)
	check(t.passengers.is_empty(), "the passengers are gone when it leaves")
	var moved := t.position.x - tx0
	check(moved > 1.0 and absf((p.global_position.x - x0) - moved) < 0.6 and p.global_position.y > 0.9,
		"the rider is carried along (train %.2f m, rider %.2f m)" % [moved, p.global_position.x - x0])
	# the town limit: the rider jumps off beside the track
	Game.forced_hour = t0 + Train.DWELL + 0.9 * Train.LEAVE
	await r._frames(1)
	p.global_position = Vector3(SaloonWorld.PLAY_MAX.x - 2.0, 1.2, Train.TRACK_Z)
	check(t.ride_limit(p) and p.global_position.z < Train.TRACK_Z - 2.0 and p.global_position.x < SaloonWorld.PLAY_MAX.x - Train.RIDE_MARGIN,
		"at the town limit the rider jumps off on the station side")
	Game.forced_hour = -1.0
	w.queue_free()
	await r._frames(2)
	Game.reset_new_game()
