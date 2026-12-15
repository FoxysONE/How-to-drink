extends RefCounted
## LOT 1: the bank robber stopped with the lasso is no won duel (its own outcome, method flag, sheriff line,
## achievement); led creatures slide along walls and never pass through them, the rope slips when a wall cuts it
## or the owner leaves (cellar, cutscene, closing time, despawn, mounting); a led horse is saved where it is;
## the hygiene inspection scores the real saloon (tables, mugs, stains, litter) and the stains fade overnight.
## Run from tests/test_runner.gd (test_lot1); TEST_ONLY=test_lot1 runs it alone.

var r: Node # the test runner (check, _frames, _until)


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	_rules()
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	await _bank(w)
	await _walls(w)
	await _releases(w)
	await _inspection(w)
	Game.reset_new_game()
	Lasso.sync_hotbar()
	w.queue_free()
	await r._frames(2)


func _rules() -> void:
	check(Story.bank_outcome([], false, "lasso") == "lasso" and Story.bank_outcome([], true, "lasso") == "duel"
		and Story.bank_outcome(["banana", "molasses"], false, "lasso") == "traps" and Story.bank_outcome([], false, "bogus") == "nothing",
		"bank: the lasso is its own outcome, below the preparations, never a duel")
	check(Story.BANK_BOUNTY.lasso < Story.BANK_BOUNTY.duel and Story.BANK_REP.lasso < Story.BANK_REP.duel, "bank: roping him pays less than a won duel")
	var clean := Story.inspection_report({})
	var two := Story.inspection_report({"tables": 2})
	var floor_only := Story.inspection_report({"floor": 24.0})
	check(clean.score == 100 and clean.passed and not two.passed and floor_only.passed and floor_only.score == 100 - int(Story.INSPECT_CAP.floor),
		"inspection: spotless 100, two dirty tables fail, a filthy floor alone costs at most %d" % int(Story.INSPECT_CAP.floor))
	var mix := Story.inspection_report({"tables": 1, "floor": 3.0, "litter": 2})
	check(not mix.passed and mix.issues[0][0] == "tables" and mix.issues.size() == 3, "inspection: a table, stains and litter add up, worst first (%s)" % [mix])
	var st := [{"x": 0.0, "z": -5.0, "r": 0.3, "c": "8a5a35", "dirt": 1.0}, {"x": 1.0, "z": -5.0, "r": 0.3, "c": "8a5a35", "dirt": 0.15}]
	var night := Stains.overnight(st)
	check(night.size() == 1 and is_equal_approx(float(night[0].dirt), 1.0 - Stains.OVERNIGHT) and float(st[0].dirt) == 1.0,
		"stains fade overnight, the faint ones go (no endless chore)")
	var nights := st
	for i in 5:
		nights = Stains.overnight(nights)
	check(nights.is_empty(), "five nights and every stain has worn off")


func _lasso_in_hand(p: Player) -> Lasso:
	Game.money = maxi(Game.money, 100)
	p.set_held("")
	Lasso.use_hook(p)
	await r._frames(2)
	return p._held_visual as Lasso


func _rope(l: Lasso, t: Node3D) -> void:
	l.state = Lasso.State.FLY
	l.loop_pos = Lasso.catch_point(t)
	l._catch(t)


func _bank(w: SaloonWorld) -> void:
	var p := w.player
	var l := await _lasso_in_hand(p)
	check(l != null, "the lasso is in hand")
	if l == null:
		return
	var b := BankRobbery.new()
	b.world = w
	w.add_child(b)
	b.start()
	b.run()
	await r._frames(2)
	var money := Game.money
	p.global_position = b.gent.global_position + Vector3(0, 0.05, 5.0)
	_rope(l, b.gent)
	await r._frames(2)
	check(b.step == BankRobbery.Step.DONE and b.outcome == "lasso" and b.method == "lasso" and not b.duel_won,
		"the roped robber: robbery stopped, outcome and method 'lasso', no duel won (%s/%s)" % [b.outcome, b.method])
	check(Game.story_flag("bank_by_lasso") and not Game.story_flag("bank_by_duel") and Game.money == money + int(Story.BANK_BOUNTY.lasso) + int(Progression.ACHIEVEMENTS.rope_justice[5]),
		"the method is kept apart (flag bank_by_lasso, not duel), with the lasso's bounty")
	check(Game.achievements.has("rope_justice") and Game.stat_value("bank_lasso") == 1, "achievement: rope justice")
	var amos_said := b._props.any(func(n: Node) -> bool: return n is CharacterVisual and n.find_children("*", "Label3D", true, false).any(
		func(lb: Label3D) -> bool: return lb.text.begins_with(tr("AMOS_BANK_LASSO_1").left(8)) or lb.text.begins_with(tr("AMOS_BANK_LASSO_2").left(8))))
	check(amos_said, "Amos turns up to take the credit (a lasso line)")
	l.retract()
	await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 300)
	b.queue_free()
	# the broom on the porch: stopped, its own method, still no duel
	Game.story.flags.erase("bank_%d" % Game.day)
	var b2 := BankRobbery.new()
	b2.world = w
	w.add_child(b2)
	b2.start()
	b2.duel_over(true, "broom")
	check(b2.outcome == "broom" and not b2.duel_won and Game.story_flag("bank_by_broom") and not Game.story_flag("bank_by_duel"), "the broom: stopped, method 'broom', no duel")
	b2.queue_free()
	Game.story.flags.erase("bank_%d" % Game.day)
	var b3 := BankRobbery.new()
	b3.world = w
	w.add_child(b3)
	b3.start()
	b3.duel_over(true)
	check(b3.outcome == "duel" and b3.duel_won and Game.story_flag("bank_by_duel"), "a real duel still counts as a won duel")
	b3.queue_free()
	await r._frames(2)


## A wall (layer 1) between the owner and a roped cow: the cow ends up against it, never in or through it, and the rope slips.
func _walls(w: SaloonWorld) -> void:
	var p := w.player
	var l := p._held_visual as Lasso
	if l == null:
		l = await _lasso_in_hand(p)
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.3, 3.0, 8.0)
	cs.shape = box
	wall.add_child(cs)
	w.add_child(wall)
	wall.global_position = Vector3(12.0, 1.5, 8.0)
	var cow := Animal.make("cow", Vector3(14.0, 0.0, 8.0), Rect2(13.5, 7.5, 1, 1), 5)
	w.add_child(cow)
	cow._walking = false
	cow._idle = 999.0
	p.global_position = Vector3(10.0, 0.05, 8.0)
	p.velocity = Vector3.ZERO
	await r._frames(3)
	# the sweep on its own: a big pull straight at the wall stops short of it
	var probe := Node3D.new()
	w.add_child(probe)
	probe.global_position = Vector3(14.0, 0.0, 6.0)
	Lasso.slide_move(probe, Vector3(-6.0, 0.0, 0.0))
	check(probe.global_position.x > 12.15 + Lasso.LEAD_RADIUS - 0.05, "a led body swept at a wall stops against it (x %.2f)" % probe.global_position.x)
	probe.global_position = Vector3(14.0, 0.0, 6.0)
	Lasso.slide_move(probe, Vector3(-3.0, 0.0, 3.0))
	check(probe.global_position.x > 12.15 and probe.global_position.z > 7.5, "pulled at an angle it slides along the wall (%s)" % probe.global_position)
	probe.queue_free()
	_rope(l, cow)
	check(l.target == cow and l.lead, "the cow is roped and led")
	var min_x := 99.0
	var slipped_at := -1
	for i in 150:
		p.global_position = Vector3(7.0, p.global_position.y, 8.0)
		p.velocity = Vector3.ZERO
		await r._frames(1)
		min_x = minf(min_x, cow.global_position.x)
		if l.target == null and slipped_at < 0:
			slipped_at = i
	check(min_x > 12.15 + 0.5, "the led cow (and its head)  never passes into or through the wall (closest x %.2f)" % min_x)
	check(slipped_at > 0 and slipped_at <= int(Lasso.SNAG_TIME * 60.0) + 20, "a wall across the rope: it slips off (frame %d)" % slipped_at)
	await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 300)
	wall.queue_free()
	cow.queue_free()
	await r._frames(2)


func _releases(w: SaloonWorld) -> void:
	var p := w.player
	var l := p._held_visual as Lasso
	if l == null:
		l = await _lasso_in_hand(p)
	check(l.is_in_group("lasso"), "the lasso answers cutscenes (group)")
	var cow := Animal.make("cow", Vector3(14.0, 0.0, 8.0), Rect2(13.5, 7.5, 1, 1), 6)
	w.add_child(cow)
	p.global_position = Vector3(10.0, 0.05, 8.0)
	await r._frames(2)
	# a cutscene starts
	_rope(l, cow)
	r.get_tree().call_group("lasso", "retract")
	check(l.target == null and l.state == Lasso.State.RETRACT, "a cutscene: the rope lets go")
	await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 300)
	# closing time
	_rope(l, cow)
	l._on_day_ended({})
	check(l.target == null, "the day ends: the rope lets go")
	await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 300)
	# down the cellar (the owner far below)
	_rope(l, cow)
	p.global_position.y -= 3.2
	await r._frames(1)
	check(l.target == null, "the owner goes down the cellar: the rope slips")
	p.global_position = Vector3(10.0, 0.05, 8.0)
	p.velocity = Vector3.ZERO
	await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 300)
	# the animal despawns
	_rope(l, cow)
	cow.queue_free()
	await r._frames(3)
	check(l.target == null and l.state in [Lasso.State.RETRACT, Lasso.State.IDLE], "the roped animal despawns: the rope comes back")
	await r._until(func() -> bool: return l.state == Lasso.State.IDLE, 300)
	# the horse: led, saved while led, then mounted
	var h := w.horse
	h.park("saloon")
	h.global_position = Vector3(0.0, 0.0, 7.0)
	p.global_position = Vector3(0.0, 0.05, 11.0)
	p.velocity = Vector3.ZERO
	await r._frames(3)
	_rope(l, h)
	for i in 150:
		p.global_position = Vector3(0.0, p.global_position.y, 16.0)
		p.velocity = Vector3.ZERO
		await r._frames(1)
	var hz := h.global_position.z
	check(hz > 9.0 and String(Game.horse.get("at", "x")) == "" and absf(float(Game.horse.get("z", 0.0)) - hz) < 1.5,
		"a led horse is saved close to where it walks (save %.1f, horse %.1f)" % [float(Game.horse.get("z", 0.0)), hz])
	Game.save_game("test")
	Game.horse = {}
	check(Game.load_game("test") and absf(float(Game.horse.get("z", 0.0)) - hz) < 1.5 and String(Game.horse.get("at", "x")) == "",
		"save/load while leading: the horse comes back off the rail, near where it was led")
	p.mount_horse(h)
	await r._frames(3)
	check(p.mount == h and h.rider == p and (not is_instance_valid(l) or l.target == null), "mounting the led horse: the rope lets go, the owner rides")
	p.dismount("", true)
	await r._frames(3)
	p.set_held("")
	await r._frames(2)


func _inspection(w: SaloonWorld) -> void:
	var p := w.player
	var d := w.story
	p.set_held("")
	Game.stains = []
	for t: SaloonTable in w.tables:
		t.set_dirty(false)
		t.broken = false
	await r._frames(2)
	var st := Inspection.state(w)
	check(st.tables == 0 and st.mugs == 0 and st.floor == 0.0 and st.litter == 0 and Inspection.report(w).score == 100, "a spotless saloon scores 100 (%s)" % [st])
	w.tables[0].set_dirty(true)
	for i in 6:
		Game.add_stain(Vector3(-3.0 + i * 1.2, 0.0, -6.0), Stains.SPILL, 0.3)
	var junk := ThrownItem.new()
	junk.freeze = true
	w.add_child(junk)
	junk.global_position = Vector3(2.0, 0.1, -7.0)
	await r._frames(1)
	st = Inspection.state(w)
	var rep := Inspection.report(w)
	check(st.tables == 1 and is_equal_approx(float(st.floor), 6.0) and st.litter == 1 and rep.score == 100 - 25 - 30 - 8 and not rep.passed,
		"the inspection reads the real saloon: a dirty table, six stains, a mug on the floor (%s -> %d)" % [st, rep.score])
	var shards: Array[Node3D] = []
	for i in 3: # one broken glass, three unswept shards: one more thing on the floor
		var s := Node3D.new()
		s.add_to_group(Stains.SHARDS_GROUP)
		s.set_meta("stain_at", Vector3(1.0, 0.0, -7.0))
		w.add_child(s)
		s.global_position = Vector3(1.0 + i * 0.1, 0.02, -7.0)
		shards.append(s)
	check(Inspection.state(w).litter == 2, "unswept glass counts once per broken glass (%s)" % [Inspection.state(w)])
	for s in shards:
		s.free()
	var list := Inspection.checklist(rep)
	check(list.contains("[ ] ") and list.contains("[x] ") and list.contains(tr("INSPECT_OK_MUGS")), "his checklist: what is wrong, what is fine")
	check(Inspection.tag_text(30, rep).contains(Inspection.issue_text(rep.issues[0])), "his tag names the worst item")
	# the visit: talk to him, then a reasonably kept saloon passes
	Game.day = Story.INSPECTION_DAY
	Game.story.flags.erase("inspection")
	d.start_inspection()
	var tv := Inspection.open_talk(d)
	check(tv != null and tv.note_label.text.contains("[ ]"), "talking to the inspector shows his checklist")
	if w.ui.is_modal_open():
		w.ui.close_modal()
	for t: SaloonTable in w.tables:
		t.set_dirty(false)
	junk.queue_free()
	await r._frames(2)
	var rep_before := Game.reputation
	d.inspect_left = -1.0
	d._end_inspection()
	check(Game.story_flag("inspection") and Game.reputation > rep_before, "tables cleared, a few stains left: the inspection passes")
	await r._frames(2)
	# the broom makes the stains glint
	var stains := w.get_node_or_null("Stains") as Stains
	if stains:
		p.set_held("broom")
		await r._frames(3)
		var lit := stains._marks.size() > 0 and (stains._marks[0].material_override as StandardMaterial3D).emission_enabled
		p.set_held("")
		await r._frames(3)
		var unlit := stains._marks.size() > 0 and not (stains._marks[0].material_override as StandardMaterial3D).emission_enabled
		check(lit and unlit, "broom in hand: the stains glint (and stop when it is put away)")
	else:
		check(false, "the saloon has its Stains node")
	Game.stains = []
	Game.stains_changed.emit()
