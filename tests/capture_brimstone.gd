extends RefCounted
## CAPTURE_ONLY=brimstone (tests/capture.gd) -> docs/look/brimstone/: Mr. Brimstone at the bar (front, close up,
## from the room with the red lamps), walking in from the storm, his offer (TalkView) and the card game for the pact.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/brimstone/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.day = Story.PACT_DAY
	Game.forced_hour = 21.5
	world._spawn_timer = 99999.0
	world.story.enabled = false
	await cap._wait(0.5)
	var d: StoryDirector = world.story
	var b := d.start_brimstone(true)
	await cap._wait(2.2)
	await cap._shot("walk_in", Vector3(-1.5, 0, -4.6), b.global_position + Vector3(0, 1.2, 0))
	b.queue_free()
	await cap._wait(0.3)
	Game.story.pact = Story.Pact.NONE
	b = d.start_brimstone(false)
	await cap._wait(1.6)
	await cap._shot("at_bar_front", Vector3(-0.6, 0, -5.3), Vector3(-3.05, 1.1, -5.6))
	await cap._shot("at_bar_face", Vector3(-1.75, 0, -5.5), Vector3(-3.05, 1.7, -5.6))
	await cap._shot("room_red", Vector3(3.0, 0, -1.0), Vector3(-3.1, 1.2, -5.6))
	world.ui.open_brimstone(d)
	await cap._wait(1.2)
	for i in 3: # through his three lines to the choices
		var t := world.ui._modal as TalkView
		if t:
			t.advance()
		await cap._wait(0.4)
	await cap._wait(0.8)
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + "offer.png"))
	print("SHOT offer")
	world.ui.close_modal()
	await cap._wait(0.5)
	CardDuelUI.open(world.ui, "brimstone")
	await cap._wait(1.0)
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + "cards.png"))
	print("SHOT cards")
	world.ui.close_modal()
