extends Node
## Visual check: renders the game from fixed viewpoints and saves PNGs to
## docs/screenshots/. Run: tools/capture.ps1 (needs a GPU, opens a window).

const OUT := "res://docs/screenshots/"
var world: SaloonWorld


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED) # uncapped fps for PERF lines
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await _wait(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "00_main_menu.png"))
	print("SHOT 00_main_menu")
	menu.queue_free()
	await _wait(0.2)
	Game.reset_new_game()
	Game.money = 2000
	for id: String in ["piano", "lanterns", "extra_table"]:
		Game.buy_upgrade(id)
	Game.money = 140
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	await _wait(0.5)
	Game.open_saloon()
	world._trouble_sent = true
	for i in 5:
		world.spawn_customer()
	Engine.time_scale = 6.0
	await _wait(7.0)
	Engine.time_scale = 1.0
	await _shot("01_interior", Vector3(4.5, 0, -1.2), Vector3(0, 1, -9))
	await _shot("02_bar", Vector3(-0.5, 0, -2.5), Vector3(-4.5, 1.2, -6.5))
	await _shot("03_stage", Vector3(-1.0, 0, -7.5), Vector3(4, 1.0, -15))
	await _shot("04_exterior", Vector3(4, 0, 10.5), Vector3(0, 3.5, 0))
	await _shot("05_street", Vector3(-15, 0, 6), Vector3(8, 2, 12))
	await _shot("07_street_east", Vector3(-30, 0, 8), Vector3(10, 3, 9))
	await _shot("08_north_row", Vector3(6, 0, 4), Vector3(-10, 3, 16))
	for kind: String in world.buildings:
		var b: Building = world.buildings[kind]
		var out := b.entrance(false)
		var dir := (out - b.to_global(Vector3(b.door_x, 0, b.door_z))).normalized()
		await _shot("in_%s" % kind, b.to_global(b.at(0.0, b.depth() - 0.5)), b.to_global(b.at(0.0, 0.2, 1.1)))
		await _shot("door_%s" % kind, out + dir * 4.0 + Vector3(0, -out.y, 0), b.to_global(Vector3(b.door_x, 1.6, b.door_z)))
	var c: Customer = world.customers.get_child(0) if world.customers.get_child_count() > 0 else null
	if c:
		var f := c.global_position + c.global_transform.basis.z * -1.6
		await _shot("06_customer", Vector3(f.x, 0, f.z), c.global_position + Vector3(0, 1.5, 0))
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(name: String, pos: Vector3, look: Vector3) -> void:
	var p := world.player
	p.global_position = pos + Vector3(0, 0.05, 0)
	var eye := pos + Vector3(0, 1.6, 0)
	var d := look - eye
	p.rotation.y = atan2(-d.x, -d.z)
	p.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
	await _wait(0.6)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("SHOT ", name)
	await _perf(name)


## One PERF line per shot; tools/capture.ps1 keeps them (docs/PERFORMANCE.md). Frame time is the
## mean over 60 rendered frames at the shot's viewpoint (1600x900, vsync off, same scene each run).
func _perf(name: String) -> void:
	var t0 := Time.get_ticks_usec()
	for i in 60:
		await RenderingServer.frame_post_draw
	var ms := (Time.get_ticks_usec() - t0) / 60000.0
	print("PERF %-18s ms %5.2f  fps %5.0f  draws %5d  prims %7d  objs %5d  vram %4.0f MB  static %4.0f MB" % [name,
		ms, 1000.0 / ms,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
