extends RefCounted
## CAPTURE_ONLY=lot57 (tests/capture.gd): talks in small spaces (barber, cellar, hotel room, behind the bar,
## the mine gallery) with the player's back to a wall -> docs/look/lot57/.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/lot57/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 11.0
	await cap._wait(1.0)
	var barber: Building = world.buildings.get("barber")
	if barber:
		var a := barber.interior
		await _talk(world, "barber", "barber", barber.to_global(Vector3(a.get_center().x + 0.3, a.position.y, a.position.z + 1.6)),
			barber.to_global(Vector3(a.get_center().x, a.position.y + 0.05, a.position.z + 0.45)), "A shave, a trim and the news, all for one dollar. The news is free.")
	var hotel: Building = world.buildings.get("hotel")
	if hotel:
		var a := hotel.interior
		await _talk(world, "hotel", "hotelier", hotel.to_global(Vector3(a.get_center().x, a.position.y, a.end.z - 1.6)),
			hotel.to_global(Vector3(a.get_center().x, a.position.y + 0.05, a.end.z - 0.45)), "Room seven has a view of the other room seven.")
	var fy := SaloonCellar.FLOOR_Y
	await _talk(world, "cellar", "miner", Vector3(4.2, fy, -6.2), Vector3(5.2, fy + 0.05, -5.0), "Deal me in, I only lost my boots twice tonight.")
	await _talk(world, "upstairs_room", "traveler", Vector3(0.3, SaloonUpstairs.FLOOR_Y, -14.3), Vector3(0.3, SaloonUpstairs.FLOOR_Y + 0.05, -15.4), "The bed squeaks in three languages.")
	await _talk(world, "behind_bar", "cowboy", Vector3(-2.6, 0, -6.0), Vector3(-4.0, 0.05, -7.0), "Whiskey. And a glass for my hat.")
	await _talk(world, "mine", "miner", Mine.to_world(Vector3(0, 0, 7.0)), Mine.to_world(Vector3(0.9, 0.05, 5.8)), "Gold? Only the shiny kind down here.")


func _talk(world: SaloonWorld, shot: String, arch: String, at: Vector3, player_at: Vector3, text: String) -> void:
	var v := CharacterVisual.make(arch, shot.hash())
	world.add_child(v)
	v.global_position = at
	var p := world.player
	p.global_position = player_at
	var to := at - player_at
	p.rotation.y = atan2(-to.x, -to.z)
	await cap._wait(0.5)
	var t := TalkView.open(world.ui, v, shot.capitalize(), arch.capitalize())
	t.say(text)
	t.set_choices([{"text": "Sure thing.", "call": Callable()}, {"text": "Not today.", "call": Callable(), "tone": "danger"}])
	await cap._wait(0.25)
	await cap._png(shot + "_easing")
	await cap._wait(1.2)
	t.advance()
	await cap._wait(0.2)
	await cap._png(shot)
	world.ui.close_modal()
	await cap._wait(0.5)
	v.queue_free()
