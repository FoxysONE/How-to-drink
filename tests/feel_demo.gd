extends Node
## Game-feel clip for before/after comparisons (tools/feel_demo.ps1 <tag>): the same scripted inputs every run
## (walk + stop, strafe, jump, pick up and serve a drink, wrong drink, place a piece of furniture).
## Records with the movie writer at a fixed 30 fps, then saves key stills to docs/compare/v08/feel_<tag>_<n>.png.

var world: SaloonWorld
var _cover: ColorRect
var _shot := 0


func _ready() -> void:
	Game.reset_new_game()
	Game.money = 2000
	Game.tutorial = Game.TUTORIAL.size()
	Game.furniture["three_leg_stool"] = 1
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_cover = ColorRect.new() # hides the fast-forward pre-roll (trimmed by tools/feel_demo.ps1)
	_cover.color = Color.BLACK
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_cover)
	await _wait(0.3)
	Game.open_saloon()
	world._trouble_sent = true
	for i in 4:
		world.spawn_customer()
	Engine.time_scale = 6.0
	await _wait(8.0) # = 48 s of game time: customers seated and ordering
	Engine.time_scale = 1.0
	world._spawn_timer = INF
	Game.forced_hour = 15.0
	_cover.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var p := world.player
	_pose(Vector3(0, 0, -1.0), Vector3(0, 1.4, -9))
	await _wait(0.6)
	await _hold("move_forward", 1.1)
	await _wait(0.9) # deceleration
	await _still()
	await _hold("move_right", 0.7)
	await _wait(0.6)
	Input.action_press("jump")
	await _wait(0.1)
	Input.action_release("jump")
	await _wait(1.2)
	var ordering := world.customers.get_children().filter(func(c: Customer) -> bool: return c.state == Customer.State.ORDERING)
	if ordering.size() > 0:
		var c: Customer = ordering[0]
		await _face(c)
		p.set_held(c.order)
		await _wait(0.5)
		await _still()
		c.interact(p)
		await _wait(0.25)
		await _still()
		await _wait(1.8)
	if ordering.size() > 1:
		var c: Customer = ordering[1]
		await _face(c)
		p.set_held("golden_dust" if c.order != "golden_dust" else "cactus_fizz")
		await _wait(0.4)
		c.interact(p)
		await _wait(0.25)
		await _still()
		await _wait(1.3)
		Input.action_press("drop")
		await _wait(0.05)
		Input.action_release("drop")
		await _wait(0.8)
	_pose(Vector3(-2.5, 0, -10.5), Vector3(-4.5, 0.3, -14.0))
	await _wait(0.4)
	world.build.enter()
	world.build.item = "three_leg_stool"
	world.build._make_ghost()
	await _wait(0.8)
	world.build._pos = Vector3(-4.5, 0, -14.0)
	world.build.valid = true
	world.build.rot = 0.0
	world.build._place()
	await _wait(0.12)
	await _still()
	await _wait(1.5)
	world.build.exit()
	await _wait(0.5)
	get_tree().quit()


func _pose(feet: Vector3, look: Vector3) -> void:
	var p := world.player
	p.global_position = feet + Vector3(0, 0.05, 0)
	p.velocity = Vector3.ZERO
	var d := look - (feet + Vector3(0, 1.6, 0))
	p.rotation.y = atan2(-d.x, -d.z)
	p._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	p.camera.rotation.x = p._pitch


func _face(c: Customer) -> void:
	var to := (world.player.global_position - c.global_position)
	to.y = 0
	_pose(c.global_position + to.normalized() * 1.3, c.global_position + Vector3(0, 1.0, 0))
	await _wait(0.5)


func _hold(action: String, seconds: float) -> void:
	Input.action_press(action)
	await _wait(seconds)
	Input.action_release(action)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _still() -> void:
	_shot += 1
	await RenderingServer.frame_post_draw
	var dir := ProjectSettings.globalize_path("res://docs/compare/v08/")
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(dir + "feel_%s_%d.png" % [OS.get_environment("FEEL_TAG"), _shot])
