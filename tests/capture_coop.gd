extends RefCounted
## CAPTURE_ONLY=coop (tests/capture.gd) -> docs/look/coop/: another player as seen here (RemotePlayer) standing
## with a drink, on horseback, lying dead drunk with the mouth-to-mouth prompt; the co-op panel of the menu.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/coop/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 11.0
	world._spawn_timer = 99999.0
	await cap._wait(0.5)
	var rp := RemotePlayer.make(2, "Lucky Joe")
	world.add_child(rp)
	rp.global_position = Vector3(0.5, 0, -6.0)
	rp.apply(Vector3(0.5, 0, -6.0), PI, "cactus_fizz", false, false, false, 0.0)
	await cap._shot("remote_standing", Vector3(0.5, 0, -2.6), Vector3(0.5, 1.2, -6.0))
	rp.apply(Vector3(2.0, 0, 9.0), PI / 2.0, "", true, false, false, 4.0)
	rp.global_position = Vector3(2.0, 0, 9.0)
	await cap._shot("remote_on_horse", Vector3(7.0, 0, 13.0), Vector3(2.0, 1.8, 9.0))
	rp.apply(Vector3(0.5, 0, -6.0), PI, "", false, false, true, 0.0)
	rp.global_position = Vector3(0.5, 0, -6.0)
	await cap._wait(0.8)
	await cap._shot("remote_dead_drunk", Vector3(1.6, 0, -4.2), Vector3(0.5, 0.2, -6.2))
	rp.queue_free()
	var panel := CoopPanel.new()
	world.ui.add_child(panel)
	await cap._wait(0.6)
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + "coop_panel.png"))
	print("SHOT coop_panel")
	panel.queue_free()
	# the host's pause menu with the internet address (documentation address, no router touched)
	if Net.host(24598) == OK:
		Net.router_state = "open"
		Net.public_address = "203.0.113.20"
		world.ui.open_pause()
		await cap._wait(0.6)
		await RenderingServer.frame_post_draw
		cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + "pause_host.png"))
		print("SHOT pause_host")
		world.ui.close_modal()
		Net.leave()
