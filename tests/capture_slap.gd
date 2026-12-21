extends RefCounted
## CAPTURE_ONLY=slap (tests/capture.gd): the owner's slap -> docs/look/slap/. The hand mid-swing on a customer's
## cheek, the knocked-out customer flat on the planks with the stars, seen by the owner and from the side.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/slap/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 17.0
	world._spawn_timer = 99999.0
	for cu: Node in world.customers.get_children():
		cu.queue_free()
	await cap._wait(0.5)
	var p := world.player
	p.set_held("")
	var cu := world.spawn_customer("traveler")
	await cap._wait(0.2)
	cu.set_physics_process(false)
	cu.global_position = Vector3(0.3, 0.0, -3.4)
	cu.rotation.y = PI # facing the owner
	cap._aim_player(Vector3(0.3, 0, -2.3), Vector3(0.3, 1.55, -3.4))
	await cap._wait(0.6)
	p.slap.swing()
	await cap._wait(Slap.HIT_AT + 0.02)
	await _grab("slap_hand")
	await cap._wait(0.6)
	await _grab("slap_reaction")
	for i in Slap.HITS_TO_KO - 1:
		await cap._wait(Slap.COOLDOWN + 0.05)
		p.slap.swing()
	await cap._wait(1.4)
	cap._aim_player(Vector3(0.3, 0, -2.0), Vector3(0.3, 0.2, -4.6))
	await cap._wait(0.3)
	await _grab("ko_first_person")
	await cap._cam_shot("ko_side", Vector3(2.4, 1.3, -4.2), Vector3(0.3, 0.3, -4.6))


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + name + ".png"))
	print("SHOT ", name)
