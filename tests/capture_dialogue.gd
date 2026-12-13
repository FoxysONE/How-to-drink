extends RefCounted
## CAPTURE_ONLY=dialogue (tests/capture.gd): owner playtest 1, C5 + C3 -> docs/look/dialogue/.
## A street conversation with a townsperson (TalkView), a story talk with choices (a rowdy customer in the
## saloon), a second townsperson indoors-ish, and the drawn town map (TownMap).

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/dialogue/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	var only := OS.get_environment("CAPTURE_DLG")
	Game.forced_hour = 11.0
	await cap._wait(1.0)
	if only in ["", "talk"]:
		await _street_talk(world, 6, Town.at(Vector3(-6.0, 0, 8.0)), Vector3(0.6, 0, 2.1), "talk_townsperson")
		await _street_talk(world, 0, Town.at(Vector3(9.0, 0, 7.0)), Vector3(-1.4, 0, 1.6), "talk_townsperson_b")
	if only in ["", "choices"]:
		await _incident(world)
	if only in ["", "map"]:
		world.player.global_position = Town.at(Vector3(4.0, 0.05, 7.5))
		world.player.rotation.y = 0.6
		world.ui.open_map()
		await cap._wait(0.6)
		await cap._png("map")
		var map: TownMap = world.ui._modal.find_children("*", "TownMap", true, false)[0]
		map._hover = "gunsmith"
		map._show_info("gunsmith")
		await cap._wait(0.2)
		await cap._png("map_hover_gunsmith")
		world.ui.close_modal()


## A resident brought out to the street, the player walks up and presses E (Resident.interact -> TownSim.talk_to).
func _street_talk(world: SaloonWorld, idx: int, at: Vector3, offset: Vector3, shot: String) -> void:
	var r: Resident = world.sim.residents[idx % world.sim.residents.size()]
	r.appear_at(at)
	r.stop()
	r.activity = "stroll"
	r.dwell = 30.0
	var p := world.player
	p.global_position = at + offset + Vector3(0, 0.05, 0)
	var to := at - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	await cap._wait(0.6)
	r.interact(p)
	await cap._wait(0.25)
	await cap._png(shot + "_easing")
	await cap._wait(1.2)
	var t := world.ui._modal as TalkView
	if t:
		t.advance() # the whole line
	await cap._wait(0.2)
	await cap._png(shot)
	if t:
		t.pick(0) # Chat: the next line
		await cap._wait(1.4)
		await cap._png(shot + "_chat")
	world.ui.close_modal()
	await cap._wait(0.6)


## A rowdy customer at a table: the incident talk and its four answers.
func _incident(world: SaloonWorld) -> void:
	Game.open_saloon()
	world._trouble_sent = true
	for t in world.tables:
		t.set_dirty(false)
	var c := world.spawn_customer("troublemaker")
	c.trouble_at = -1.0
	Engine.time_scale = 4.0
	for i in 300:
		if c.state == Customer.State.ORDERING:
			break
		await cap._wait(0.05)
	Engine.time_scale = 1.0
	c._go_rowdy()
	var p := world.player
	var front := c.global_position - c.global_basis.z * 1.5
	p.global_position = Vector3(front.x, 0.05, front.z)
	var to := c.global_position - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	await cap._wait(0.4)
	world.ui.open_incident(c)
	await cap._wait(1.6)
	var t := world.ui._modal as TalkView
	if t:
		t.advance()
	await cap._wait(0.2)
	await cap._png("talk_choices_incident")
	world.ui.close_modal()
	await cap._wait(0.5)
