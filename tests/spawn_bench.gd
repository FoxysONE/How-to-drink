extends Node
## Times the steps of a customer spawn (tools/perf_trace.ps1 follow-up for BUGS #26).

func _ready() -> void:
	var world: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	for i in 10:
		await get_tree().process_frame
	Game.open_saloon()
	for k in 6:
		var t0 := Time.get_ticks_usec()
		var c := world.spawn_customer()
		var t1 := Time.get_ticks_usec()
		await get_tree().process_frame
		var t2 := Time.get_ticks_usec()
		print("SPAWN customer %d: spawn_customer %.2f ms, next frame %.2f ms" % [k, (t1 - t0) / 1000.0, (t2 - t1) / 1000.0])
	var tq := Time.get_ticks_usec()
	for k in 10:
		Game.comfort()
	print("SPAWN comfort x10 %.2f ms" % ((Time.get_ticks_usec() - tq) / 1000.0))
	tq = Time.get_ticks_usec()
	for k in 10:
		Archetypes.roll("cowboy", world.rng)
	print("SPAWN roll x10 %.2f ms" % ((Time.get_ticks_usec() - tq) / 1000.0))
	var ts: Array[float] = []
	for k in 30:
		var cv := CharacterVisual.new()
		add_child(cv)
		tq = Time.get_ticks_usec()
		cv.apply_look(Archetypes.roll(["cowboy", "miner", "merchant"][k % 3], world.rng))
		ts.append((Time.get_ticks_usec() - tq) / 1000.0)
		await get_tree().process_frame
	ts.sort()
	print("SPAWN visual in tree median %.2f ms  p90 %.2f ms" % [ts[15], ts[27]])
	for k in 4:
		var ta := Time.get_ticks_usec()
		var c := Customer.new()
		c.setup(world, CustomerTypes.pick(world.rng, Game.reputation), k)
		c.position = world.spawn_point(world.rng)
		var tb := Time.get_ticks_usec()
		world.customers.add_child(c)
		var tc := Time.get_ticks_usec()
		Game.record_arrival()
		var td := Time.get_ticks_usec()
		print("SPAWN split: new+setup %.2f  add_child(_ready) %.2f  record_arrival %.2f ms" % [(tb - ta) / 1000.0, (tc - tb) / 1000.0, (td - tc) / 1000.0])
		await get_tree().process_frame
	for k in 3:
		var tm := Time.get_ticks_usec()
		var cv := CharacterVisual.make("cowboy", k)
		print("SPAWN CharacterVisual.make %.2f ms" % ((Time.get_ticks_usec() - tm) / 1000.0))
		cv.free()
		var t0 := Time.get_ticks_usec()
		var m: Node3D = load(CharacterVisual.model_path).instantiate()
		var t1 := Time.get_ticks_usec()
		var n := 0
		var t2a := Time.get_ticks_usec()
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				mi.mesh.surface_get_arrays(s)
				n += 1
		var t2 := Time.get_ticks_usec()
		print("SPAWN parts: instantiate %.2f ms, surface_get_arrays x%d %.2f ms" % [(t1 - t0) / 1000.0, n, (t2 - t2a) / 1000.0])
		m.free()
	get_tree().quit()
