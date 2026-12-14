extends RefCounted
## CAPTURE_ONLY=lot1 (tests/capture.gd) -> docs/look/lot1/: the broom making the stains glint, the hygiene
## inspector's tag (worst item) and his checklist (TalkView), Amos taking the credit for a lassoed bank robber.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/lot1/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Engine.time_scale = 1.0
	Game.forced_hour = 17.0
	world._spawn_timer = 99999.0
	world.story.enabled = false
	for cu: Node in world.customers.get_children():
		cu.queue_free()
	await cap._wait(0.5)
	var p := world.player
	# stains, broom in hand: they glint
	Game.stains = []
	Game.add_stain(Vector3(0.75, 0, -5.0), Game.DRINKS.cactus_fizz.color, 0.32)
	Game.add_stain(Vector3(0.3, 0, -6.2), Stains.MUD, 0.28)
	Game.add_stain(Vector3(1.4, 0, -6.6), Stains.SPILL, 0.3)
	p.set_held("")
	await cap._shot("stains_no_broom", Vector3(0.75, 0, -3.0), Vector3(0.75, 0.0, -5.5))
	p.hotbar.select(Hotbar.order.find("broom") + 1)
	await cap._shot("stains_broom_glint", Vector3(0.75, 0, -3.0), Vector3(0.75, 0.0, -5.5))
	p.set_held("")
	# the inspector: his tag names the worst item; talking reads his checklist
	Game.day = Story.INSPECTION_DAY
	Game.story.flags.erase("inspection")
	world.story.start_inspection()
	world.story.enabled = true
	await cap._wait(0.3)
	world.story.enabled = false
	world.story._tag.text = Inspection.tag_text(52, Inspection.report(world))
	await cap._shot("inspector_tag", Vector3(0.6, 0, -6.0), StoryDirector.INSPECTOR_SPOT + Vector3(0, 1.7, 0))
	Inspection.open_talk(world.story)
	await cap._wait(1.6)
	var t := world.ui._modal as TalkView
	if t:
		t.advance()
	await cap._wait(0.3)
	await cap._png("inspector_checklist")
	world.ui.close_modal()
	await cap._wait(0.4)
	world.story.inspect_left = -1.0
	if is_instance_valid(world.story.inspector):
		world.story.inspector.queue_free()
	Game.stains = []
	Game.stains_changed.emit()
	# the bank robber roped in the street: Amos turns up to take the credit
	var b := BankRobbery.new()
	b.world = world
	world.add_child(b)
	b.start()
	b.run()
	await cap._wait(1.2)
	Game.money = maxi(Game.money, 100)
	Lasso.use_hook(p)
	await cap._wait(0.2)
	var l := p._held_visual as Lasso
	var g := b.gent
	g.global_position = Town.at(Vector3(-18.0, 0, 8.6)) # out in the open street (at 1.2 s he is still at the saloon door)
	p.global_position = g.global_position + Vector3(0, 0.05, 6.0)
	if l:
		l.state = Lasso.State.FLY
		l.loop_pos = Lasso.catch_point(g)
		l._catch(g)
	await cap._wait(1.0)
	await cap._shot("bank_lasso_amos", g.global_position + Vector3(5.5, 0, 1.2), g.global_position + Vector3(-0.6, 0.9, 0.0)) # along the street
