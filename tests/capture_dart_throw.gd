extends RefCounted
## CAPTURE_ONLY=dart_throw (tests/capture.gd): free darts -> docs/look/dart_throw/. The darts in hand, a dart
## planted in a customer's mouth (first person and close up from the side), and a partner's dart in my own face.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/dart_throw/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 17.0
	world._spawn_timer = 99999.0
	for cu: Node in world.customers.get_children():
		cu.queue_free()
	await cap._wait(0.5)
	var p := world.player
	p.drunk = 0.0
	p.hotbar.select(Hotbar.order.find("darts") + 1)
	var cu := world.spawn_customer("traveler")
	await cap._wait(0.2)
	cu.set_physics_process(false)
	cu.global_position = Vector3(0.3, 0.0, -5.0)
	cu.rotation.y = PI
	await cap._wait(0.4) # the skeleton posed before reading the mouth
	cap._aim_player(Vector3(0.3, 0, -2.3), DartThrow.mouth_point(cu))
	await cap._wait(0.6)
	await _grab("darts_in_hand")
	DartThrow._ready_at = 0
	DartThrow.use(p)
	await cap._wait(0.5)
	await _grab("dart_in_mouth")
	await cap._cam_shot("dart_in_mouth_side", DartThrow.mouth_point(cu) + Vector3(0.9, 0.1, 0.5), DartThrow.mouth_point(cu))
	var eye := p.camera.global_position
	var from := eye + Vector3(-3.0, 0.0, -1.0)
	DartThrow.remote_throw(world, from, DartThrow.launch_velocity(from, eye - Vector3(0, 0.1, 0)), "Pete", null)
	await cap._wait(0.5)
	await _grab("dart_in_my_face")


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + name + ".png"))
	print("SHOT ", name)
