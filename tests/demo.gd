extends Node
## Reproducible presentation tour: menu, town, residents, shops, train, saloon, build mode, progression, sunset, night,
## then (V0.8) staff at work during the festival and the day summary.
## Run: tools/demo.ps1  (opens a window; records docs/demo/demo.avi with Godot's movie writer at a fixed 30 fps,
## so the result does not depend on the machine speed). Camera and clock are scripted; nothing is faked:
## every system shown is the live game.

# [seconds, hour, camera position, look-at, caption]
const TOUR := [
	[4.0, 11.0, Vector3(-20, 0, 9), Vector3(0, 2.0, 9), "DEMO_STREET"],
	[5.0, 11.4, Vector3(-4, 0, 9.5), Vector3(8, 2.0, 7), "DEMO_STREET"],
	[3.0, 11.8, Vector3(3.5, 0, 7.5), Vector3(9, 2.5, 3), "DEMO_TRAIN"],
	[6.0, 12.4, Vector3(11, 0, 6.5), Vector3(-2, 1.5, 6), "DEMO_TRAIN"],
	[4.0, 13.0, Vector3(-6, 0, 11), Vector3(-6, 1.7, 8.5), "DEMO_RESIDENTS"],
	[4.0, 14.0, Vector3(0, 0, 3.5), Vector3(0, 1.5, -2), "DEMO_SALOON"],
	[5.0, 14.5, Vector3(0, 0, -2), Vector3(0, 1.4, -12), "DEMO_SALOON"],
	[4.0, 14.8, Vector3(2.5, 0, -9), Vector3(0, 1.4, -2), "DEMO_BUILD"],
	[4.0, 15.0, Vector3(-3, 0, -2.8), Vector3(0.5, 0.2, -4.5), "DEMO_BUILD"],
	[6.0, 17.6, Vector3(-18, 0, 7), Vector3(6, 2.5, 12), "DEMO_SUNSET"],
	[6.0, 18.6, Vector3(-4, 0, 9.5), Vector3(8, 2.0, 7), "DEMO_SUNSET"],
	[7.0, 22.0, Vector3(-12, 0, 8), Vector3(4, 2.5, 9), "DEMO_NIGHT"],
	[5.0, 22.5, Vector3(0, 0, 3.5), Vector3(0, 1.8, -4), "DEMO_NIGHT"],
	[7.0, 23.0, Vector3(2.5, 0, -3.0), Vector3(-2.0, 1.2, -10.0), "DEMO_STAFF"],
]

var world: SaloonWorld
var _caption: Label


func _ready() -> void:
	Game.reset_new_game()
	Game.money = 1500
	Game.xp = 400
	for id in ["piano", "lanterns", "extra_table"]:
		Game.buy_upgrade(id)
	for id in ["cactus", "bookcase", "bench", "rug", "mirror", "clock"]:
		Game.furniture[id] = 1
	Game.tutorial = Game.TUTORIAL.size()
	Game.day = 3
	Game.event = "festival" # V0.8: a day with an event, and staff at work
	Game.staff = {"waiter": 1, "cleaner": 1, "musician": 1}
	var menu: Node = load("res://scenes/main_menu.tscn").instantiate()
	add_child(menu)
	await _wait(3.0)
	menu.queue_free()
	await _wait(0.2)
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	await _wait(0.5)
	Game.open_saloon()
	world._trouble_sent = true
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_caption = UITheme.label("", 30, UITheme.CREAM)
	_caption.add_theme_color_override("font_outline_color", UITheme.CHARCOAL)
	_caption.add_theme_constant_override("outline_size", 8)
	_caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_caption.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_caption.position.y -= 70
	layer.add_child(_caption)
	Game.notify(tr("EVT_FESTIVAL"))
	for i in 4:
		world.spawn_customer()
	var prev: Array = TOUR[0]
	var step := 0
	for seg: Array in TOUR:
		_caption.text = tr(seg[4])
		await _fly(prev, seg)
		step += 1
		if step == 8: # show the build ghost on the floor, then the progression panel
			Game.furniture.cactus = 2
			world.build.enter()
			world.build.item = "cactus"
			world.build._make_ghost()
		if step == 9:
			world.build.exit()
			Game.place_item("rug", Vector3(0.5, 0.008, -4.5), 0.0, 3)
			Game.place_item("bench", Vector3(-5.3, 0, -9.0), -PI / 2, 1)
			Game.place_item("mirror", Vector3(5.84, 1.9, -7.0), PI / 2, 0)
			await world.rebake()
			world.ui.open_map()
			await _wait(2.0)
			world.ui.close_modal()
			Services.open(world.ui, "progress")
			await _wait(2.5)
			world.ui.close_modal()
		prev = seg
	_caption.text = tr("DEMO_SUMMARY")
	Game.last_call()
	Game.finish_day() # the day summary explains its causes
	await _wait(5.0)
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


## Smooth move from the previous waypoint to this one over its duration.
func _fly(a: Array, b: Array) -> void:
	var t := 0.0
	var dur: float = b[0]
	while t < dur:
		var u := smoothstep(0.0, 1.0, t / dur)
		Game.forced_hour = lerpf(a[1], b[1], t / dur)
		world.day_night.update_now()
		var pos: Vector3 = a[2].lerp(b[2], u)
		var look: Vector3 = a[3].lerp(b[3], u)
		var p := world.player
		p.global_position = pos + Vector3(0, 0.05, 0)
		var d := look - (pos + Vector3(0, 1.6, 0))
		p.rotation.y = atan2(-d.x, -d.z)
		p.camera.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
		await get_tree().process_frame
		t += get_process_delta_time()
