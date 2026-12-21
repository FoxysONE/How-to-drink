extends RefCounted
## The owner's slap (scripts/interaction/slap.gd): the slap key swings the empty hand; a person in reach takes it;
## Slap.HITS_TO_KO slaps in a row knock them flat with stars round the head (KoStars); they get up after KO_TIME.
## Run from tests/test_runner.gd (test_slap); TEST_ONLY=test_slap runs it alone.

var r: Node # the test runner (check, _frames, _until)


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	check(InputMap.has_action("slap") and Settings.REBINDABLE.has("slap") and tr("ACT_SLAP") != "ACT_SLAP", "the slap has its rebindable key")
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	var p := w.player
	p.global_position = Vector3(0.3, 0.0, -2.2)
	p.rotation.y = 0.0 # facing -z, down the hall
	p.camera.rotation.x = 0.0
	var c := w.spawn_customer("traveler")
	await r._frames(2)
	c.set_physics_process(false) # stand still in front of the owner
	c.global_position = Vector3(0.3, 0.0, -3.3)
	c.state = Customer.State.WAITING_SEAT
	await r._frames(2)
	# a glass in hand: no slap
	p.set_held("sarsaparilla")
	check(not p.slap.swing(), "no slap with a glass in hand")
	p.set_held("")
	await r._frames(2)
	check(p.slap.target_in_reach() == c, "the person in front is in reach")
	check(p.slap.swing(), "the slap key swings the empty hand")
	await r._until(func() -> bool: return p.slap._t < 0.0, 120)
	check(p.slap.last_hit == c and Slap.hits(c) == 1 and not Slap.is_out(c), "the slap lands: one hit, still standing")
	for i in Slap.HITS_TO_KO - 1:
		await r._until(func() -> bool: return p.slap._cool <= 0.0, 120)
		p.slap.swing()
		await r._until(func() -> bool: return p.slap._t < 0.0, 120)
	check(Slap.is_out(c), "after %d slaps in a row they are knocked out" % Slap.HITS_TO_KO)
	check(not c.is_physics_processing(), "a knocked-out person stops (no walking, no patience)")
	check(not c._emote.visible and not c._caption.visible, "no icon or caption left hanging where the head was")
	await r._frames(50)
	check(absf(c.visual.rotation.x - PI / 2) < 0.15, "flat on the back (%.2f)" % c.visual.rotation.x)
	var stars := c.find_child("KoStars", false, false) as KoStars
	check(stars != null and stars.get_child_count() == KoStars.COUNT, "stars turn round the head")
	if stars:
		var head := c.visual.to_global(Vector3(0, 1.72, 0))
		check(stars.global_position.distance_to(head) < 0.5, "the stars are at the head, where it lies")
	Slap.hit(c, Vector3.FORWARD)
	check(Slap.is_out(c) and Slap.hits(c) == 0, "slapping someone already down does not count")
	await r._until(func() -> bool: return not Slap.is_out(c), 60 * 9)
	await r._frames(40)
	check(not Slap.is_out(c) and c.is_physics_processing() and absf(c.visual.rotation.x) < 0.05, "they get up after a few seconds")
	check(not is_instance_valid(stars) or stars.is_queued_for_deletion(), "the stars are gone")
	check(c._caption.visible and c._emote.visible, "the icons and captions come back with them")
	# a slow chain does not knock anyone out
	c.set_meta("slap_at", Time.get_ticks_msec() / 1000.0 - Slap.CHAIN - 1.0)
	c.set_meta("slap_hits", Slap.HITS_TO_KO - 1)
	Slap.hit(c, Vector3.FORWARD)
	check(Slap.hits(c) == 1 and not Slap.is_out(c), "a slap long after the last one starts the count again")
	check(not Slap.slappable(w.horse) if w.horse else true, "animals are not slapped")
	# a tool out: the slap key puts it away and slaps (owner 2026-12-15)
	await r._until(func() -> bool: return p.slap._cool <= 0.0, 120)
	c.set_physics_process(false) # got up and would wander off
	c.global_position = Vector3(0.3, 0.0, -3.3)
	var before := Slap.hits(c)
	await r._frames(2)
	p.hotbar.select(p.hotbar.order.find("broom") + 1)
	check(p.held == "broom", "the broom is out")
	check(p.slap.swing() and p.held == "", "with a tool out, the slap key puts it away and swings")
	await r._until(func() -> bool: return p.slap._t < 0.0, 120)
	check(Slap.hits(c) == before + 1, "and that slap lands too")
	w.queue_free()
	await r._frames(2)
	Game.reset_new_game()
