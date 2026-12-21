extends Node
## Performance lab: same viewpoints and times of day, several NPC densities, quality profiles.
## Run: tools/perf_lab.ps1 (opens a window; needs a GPU). Output: PERFLAB lines, collected in docs/PERFORMANCE.md.
## Numbers are valid for the machine they were measured on only.

const DENSITIES := [10, 20, 35, 50] ## characters visible in the town (residents + visitors + customers)
const FRAMES := 240
const VIEWS := {"street": [Vector3(-15, 0, 6), Vector3(8, 2, 12)], "saloon": [Vector3(0, 0, -2), Vector3(0, 1.5, -12)]}
var world: SaloonWorld
var forge_comparison := OS.has_environment("HTD_FURNITURE_BENCHMARK")
var furnished := OS.has_environment("HTD_FURNISHED_BENCHMARK")


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	seed(4242)
	var qualities: Array = [int(OS.get_environment("PERF_Q"))] if OS.get_environment("PERF_Q") != "" else [0, 1, 2, 3]
	Game.reset_new_game()
	Game.money = 140
	var t0 := Time.get_ticks_msec()
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	if forge_comparison:
		world.sim.set_process(false)
		world.player.set_process_unhandled_input(false)
		world.player.set_physics_process(false)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().process_frame
	print("PERFLAB load_ms %d" % (Time.get_ticks_msec() - t0))
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Game.open_saloon()
	if forge_comparison:
		world._spawn_timer = INF
	world._trouble_sent = true
	Game.forced_hour = 17.5
	world.day_night.update_now()
	if OS.get_environment("PERF_TRACE") != "": # tools/perf_trace.ps1: per-frame trace of one cell
		var parts := OS.get_environment("PERF_TRACE").split(",") # "<npc>,<view>,<frames>"
		Settings.quality = qualities[0]
		Settings.apply()
		world._apply_quality()
		await _fill(int(parts[0]))
		await get_tree().create_timer(4.0, true, false, true).timeout
		await _trace(int(parts[0]), parts[1], int(parts[2]))
		get_tree().quit()
		return
	if furnished and not await _furnish():
		Game.request_quit(3)
		return
	var last := -1
	var densities := [26, 35, 50] if forge_comparison else DENSITIES
	for target: int in densities:
		if forge_comparison:
			_place_cohort(target)
		else:
			await _fill(target)
			await get_tree().create_timer(4.0, true, false, true).timeout
		if _count() == last:
			continue # the town already holds more than this target (residents + customers)
		last = _count()
		for q: int in qualities:
			Settings.quality = q
			Settings.apply()
			world._apply_quality()
			for view: String in VIEWS:
				await _measure(q, target, view)
			if furnished:
				for view in ["bank", "store", "night", "building"]:
					await _measure(q, target, view)
	Game.request_quit()


func _furnish() -> bool:
	await world.rebake()
	var baseline := world.reachable_seats()
	var models := ["oval_rug", "step_stool", "milk_stool", "reading_lamp", "potted_succulent", "storage_chest"]
	for i in 12:
		var id: String = models[i % models.size()]
		var at := Vector3(4.7 - (i % 2) * 9.4, 0, -2.0 - floorf(i / 2.0) * 2.5)
		var spec: Array = Furniture.ITEMS[id]
		if not world.build._floor_free(at, 0.0, spec[6], spec[7]):
			continue
		Game.furniture[id] = Game.furniture.get(id, 0) + 1
		Game.place_item(id, at, 0.0, i % Furniture.VARIANTS.size())
		await get_tree().physics_frame
	for at: Vector3 in [Vector3(-1.5, SaloonWorld.CEILING_HEIGHT, -8), Vector3(0, SaloonWorld.CEILING_HEIGHT, -12)]:
		if world.build._ceiling_free(at, 0.0, Furniture.ITEMS.chandelier[6]):
			Game.furniture["chandelier"] = Game.furniture.get("chandelier", 0) + 1
			Game.place_item("chandelier", at, 0.0, 0)
	await world.rebake()
	var reachable := world.reachable_seats()
	print("PERFLAB furnishings=%d accessible_seats=%d/%d" % [Game.placed.size(), reachable, baseline])
	return Game.placed.size() >= 7 and reachable == baseline and baseline > 0


## Fixed resident positions for paired rendering measurements in the real level.
func _place_cohort(target: int) -> void:
	world.sim.spawn_visitors(maxi(0, target - world.sim.residents.size()), 24.0)
	for i in world.sim.residents.size():
		var resident := world.sim.residents[i]
		if i >= target:
			if resident.is_inside_tree():
				resident.set_hidden_at_home(true)
			continue
		if not resident.is_inside_tree():
			world.add_child(resident)
		var pos := Vector3(-23 + (i % 15) * 3, 0.1, 5 + float(i / 15) * 1.8)
		if i < 6:
			pos = Vector3(2.4 + (i % 2) * 1.8, 0.1, -6.2 - int(i / 2.0) * 2.4)
		resident.appear_at(pos)


## Spawns visitors/customers until `target` characters are visible (never removes residents).
func _fill(target: int) -> void:
	for i in 40:
		var n := _count()
		if n >= target:
			return
		world.sim.spawn_visitors(mini(target - n, 8), 24.0)
		for r: Resident in world.sim.residents:
			r.set_meta("start", 0.0)
		await get_tree().create_timer(2.0, true, false, true).timeout


func _count() -> int:
	var n := 0
	for r: Resident in world.sim.residents:
		if r.visible and r.is_inside_tree():
			n += 1
	return n + world.customers.get_child_count()


func _measure(q: int, target: int, view: String) -> void:
	var p := world.player
	var setup: Array = VIEWS.get(view, VIEWS.saloon)
	var pos: Vector3 = setup[0]
	var look: Vector3 = setup[1]
	Game.forced_hour = 22.5 if view == "night" else 17.5
	world.day_night.update_now()
	if view == "bank" or view == "store":
		var building: Building = world.buildings["bank" if view == "bank" else "general_store"]
		pos = building.entrance()
		look = building.to_global(building.interior.get_center())
	if view == "building":
		pos = Vector3(-1.5, 0, -2.1)
		look = Vector3(-1.5, SaloonWorld.CEILING_HEIGHT, -4)
		Game.furniture["chandelier"] = maxi(Game.furniture.get("chandelier", 0), 3)
		world.build.enter()
		world.build.item = "chandelier"
		world.build._make_ghost()
	p.global_position = pos + Vector3(0, 0.05, 0)
	var d := look - (pos + Vector3(0, 1.6, 0))
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	for i in 30:
		await RenderingServer.frame_post_draw
	var ft: Array[float] = []
	var cpu := 0.0
	var gpu := 0.0
	var phys := 0.0
	var nav := 0.0
	var vp := get_viewport().get_viewport_rid()
	var last := Time.get_ticks_usec()
	for i in FRAMES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		ft.append((now - last) / 1000.0)
		last = now
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		nav += Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS)
	ft.sort()
	var avg := 0.0
	for f in ft:
		avg += f
	avg /= ft.size()
	var worst1 := ft.slice(int(ft.size() * 0.99))
	if (forge_comparison and view == "saloon") or (furnished and target == 35):
		var variant := "before" if OS.get_environment("HTD_LEGACY_FURNITURE") == "1" else "after"
		var path := "res://builds/v4_%s_%s_%d.png" % [variant, view, target] if furnished else "res://builds/furniture_%s_%d.png" % [variant, target]
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	var low := 0.0
	for f in worst1:
		low += f
	low /= worst1.size()
	print("PERFLAB q%d npc %2d (%2d) %-6s avg %5.2f ms (%4.0f fps)  1%%low %5.1f fps  cpu %5.2f gpu %5.2f ms  phys %5.2f nav %4.2f ms  draws %5d  tris %7d  vram %4.0f MB  ram %4.0f MB" % [
		q, target, _count(), view, avg, 1000.0 / avg, 1000.0 / low, cpu / FRAMES, gpu / FRAMES, phys / FRAMES * 1000.0, nav / FRAMES * 1000.0,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	print("PERFLAB percentiles npc=%d view=%s p50=%.3f p95=%.3f p99=%.3f" % [
		target, view, ft[FRAMES / 2], ft[floori(FRAMES * 0.95)], ft[floori(FRAMES * 0.99)]])
	if view == "building":
		world.build.exit()


func _place(view: String) -> void:
	var p := world.player
	var pos: Vector3 = VIEWS[view][0]
	var look: Vector3 = VIEWS[view][1]
	p.global_position = pos + Vector3(0, 0.05, 0)
	var d := look - (pos + Vector3(0, 1.6, 0))
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


## One row per frame -> asset_review/perf_trace.csv; prints percentiles and the 12 worst frames with their breakdown.
func _trace(target: int, view: String, frames: int) -> void:
	_place(view)
	for i in 30:
		await RenderingServer.frame_post_draw
	var vp := get_viewport().get_viewport_rid()
	var rows: Array = []
	var last := Time.get_ticks_usec()
	var pf := Engine.get_physics_frames()
	var objs := Performance.get_monitor(Performance.OBJECT_COUNT)
	for i in frames:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		var o := Performance.get_monitor(Performance.OBJECT_COUNT)
		rows.append({"i": i, "ft": (now - last) / 1000.0, "proc": Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
			"phys": Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, "nav": Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0,
			"steps": Engine.get_physics_frames() - pf, "rcpu": RenderingServer.viewport_get_measured_render_time_cpu(vp),
			"rgpu": RenderingServer.viewport_get_measured_render_time_gpu(vp), "dobj": o - objs, "mem": Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
			"cust": world.customers.get_child_count(), "draws": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})
		last = now
		pf = Engine.get_physics_frames()
		objs = o
	var path := ProjectSettings.globalize_path("res://asset_review/perf_trace_%d_%s.csv" % [target, view])
	var f := FileAccess.open(path, FileAccess.WRITE)
	var keys: Array = rows[0].keys()
	f.store_line(",".join(keys))
	for r: Dictionary in rows:
		f.store_line(",".join(keys.map(func(k: String) -> String: return str(snappedf(float(r[k]), 0.001)))))
	f.close()
	var ft: Array = rows.map(func(r: Dictionary) -> float: return r.ft)
	ft.sort()
	var pc := func(q: float) -> float: return ft[mini(ft.size() - 1, int(ft.size() * q))]
	print("PERFTRACE npc %d (%d) %s frames %d  p50 %.2f  p95 %.2f  p99 %.2f  max %.2f ms  >16.7ms: %d" % [target, _count(), view, frames,
		pc.call(0.5), pc.call(0.95), pc.call(0.99), ft[-1], ft.filter(func(x: float) -> bool: return x > 16.7).size()])
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.ft > b.ft)
	for r: Dictionary in rows.slice(0, 12):
		print("PERFTRACE spike #%d ft %.2f proc %.2f phys %.2f nav %.2f steps %d rcpu %.2f rgpu %.2f dobj %d cust %d draws %d" % [
			r.i, r.ft, r.proc, r.phys, r.nav, r.steps, r.rcpu, r.rgpu, r.dobj, r.cust, r.draws])
