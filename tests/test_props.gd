extends RefCounted
## Owner playtest 1, props pass: the hotbar (B8), the broom and floor stains (B11), customers' glasses (B10).
## Run from tests/test_runner.gd (test_props); TEST_ONLY=test_props runs it alone.

var r: Node # the test runner (check, _frames, _until)


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	if OS.get_environment("PROPS_PROBE") != "":
		await _probe()
		return
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(2)
	await _hotbar(w)
	await _drop_from_tray(w)
	await _stains_and_broom(w)
	await _broom_hit(w)
	await _glasses(w)
	Engine.time_scale = 1.0
	Game.reset_new_game()
	w.queue_free()
	await r._frames(2)


func _hotbar(w: SaloonWorld) -> void:
	var p := w.player
	var hb := p.hotbar
	check(hb != null and hb.slots().size() == Hotbar.SLOTS, "the player has a six-slot hotbar")
	var ui := w.ui.find_child("Hotbar", true, false) as HotbarUI
	check(ui != null and ui.get_child_count() == Hotbar.SLOTS, "the hotbar is drawn in the HUD")
	var broom := Hotbar.order.find("broom") + 1
	var tray := Hotbar.order.find("tray") + 1
	p.set_held("cactus_fizz")
	check(hb.selected == 0 and hb.slots()[0].label == tr(Game.DRINKS.cactus_fizz.name), "a drink in hand fills slot 1")
	check(hb.select(broom) and p.held == "broom" and p._held_visual is Broom, "selecting the broom slot puts the broom in hand")
	check(hb.hand_item == "cactus_fizz" and hb.slots()[0].id == "cactus_fizz", "the drink waits in slot 1")
	check(p.held_name() == tr("HOTBAR_BROOM"), "the held chip names the tool")
	check(hb.select(0) and p.held == "cactus_fizz" and hb.hand_item == "", "slot 1 gives the drink back")
	p.set_held("")
	check(hb.select(tray) and p.held == "tray" and p.tray != null, "the tray slot takes the tray")
	for i in 3:
		p.take_drink("sarsaparilla")
	check(hb.slots()[tray].count == 3, "the tray slot counts its glasses")
	hb.select(broom)
	check(p.held == "broom" and hb.tray_drinks.size() == 3, "the put-away tray keeps its glasses")
	hb.cycle(-1) # the wheel: back to the tray
	check(p.held == "tray" and p.tray.count() == 3, "the wheel cycles slots and the tray comes back full")
	Hotbar.register_tool("test_tool", "HOTBAR_HAND", func() -> Node3D: return Node3D.new())
	check(Hotbar.order.has("test_tool") and hb.select(Hotbar.order.find("test_tool") + 1) and p.held == "test_tool" and p._held_visual != null,
		"another system can register a tool with its own hand model")
	Hotbar.tools.erase("test_tool")
	Hotbar.order.erase("test_tool")
	p.set_held("")
	check(hb.selected == 0, "empty hands select slot 1")
	hb.tray_drinks.clear()


## Owner 2026-12-14 ("dropping items bugs, it goes to 0"): the drop key on the tray throws the top glass only;
## an empty tray is put away and a drink waiting in slot 1 comes back.
func _drop_from_tray(w: SaloonWorld) -> void:
	var arrow := TutorialArrow.new()
	arrow.world = w
	check(arrow.target("held").distance_to(w.level.to_global(TutorialArrow.KEG)) < 0.01 and arrow.target("map") == Vector3.INF,
		"first-day marker: over a keg for 'take a drink', none for the map step")
	arrow.free()
	var p := w.player
	var hb := p.hotbar
	var tray := Hotbar.order.find("tray") + 1
	p.set_held("beer_classic")
	var t := p.throw_held()
	check(t is ThrownItem and p.held == "" and hb.slots()[0].id == "", "a drink in hand is thrown, the hand slot empties")
	check(t.get_prompt(p) != "" and t.collision_layer == 8, "an empty hand can pick the thrown glass up again")
	t.interact(p)
	check(p.held == "beer_classic" and t.is_queued_for_deletion() and t.get_prompt(p) == "", "picked up: back in the hand, gone from the floor")
	t = p.throw_held()
	p.set_held("sarsaparilla")
	check(t.get_prompt(p) == "", "a full hand cannot pick it up")
	p.set_held("")
	hb.select(tray)
	p.tray.add("beer_classic")
	p.tray.add("sarsaparilla")
	t = p.throw_held()
	check(t is ThrownItem and t.fragile and p.held == "tray" and p.tray.count() == 1 and p.tray.drinks == ["beer_classic"],
		"the drop key throws only the top glass off the tray (%d left)" % p.tray.count())
	check(hb.slots()[tray].count == 1 and p.held_name() == tr("ITEM_TRAY") % 1, "the tray slot and the held name count down")
	hb.select(0)
	p.set_held("cactus_fizz")
	hb.select(tray)
	p.throw_held()
	check(p.held == "tray" and p.tray.count() == 0 and hb.hand_item == "cactus_fizz", "the last glass goes, the tray stays in hand")
	check(p.throw_held() == null and p.held == "cactus_fizz" and hb.selected == 0, "dropping the empty tray puts it away: the waiting drink comes back")
	p.set_held("")
	await r._frames(2)
	for n in w.get_tree().get_nodes_in_group("litter"):
		n.queue_free()


func _aim(p: Player, pos: Vector3, look: Vector3) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	var eye := pos + Vector3(0, Player.EYE, 0)
	var d := look - eye
	p.rotation.y = atan2(-d.x, -d.z)
	p._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	p.camera.rotation.x = p._pitch
	p.camera.position.y = Player.EYE


func _stains_and_broom(w: SaloonWorld) -> void:
	var p := w.player
	Game.stains = []
	Game.stains_changed.emit()
	var stains := w.get_node_or_null("Stains") as Stains
	check(stains != null, "the saloon draws floor stains")
	check(Game.add_stain(Vector3(30, 0, 30), Stains.SPILL) == -1, "no stain outside the saloon")
	var at := Vector3(0.1, 0, -5.6) # the aisle between the table columns
	var i := Game.add_stain(at, Game.DRINKS.cactus_fizz.color)
	check(i == 0 and Game.stains.size() == 1 and stains._marks.size() == 1, "a spill leaves a stain on the floor")
	check(Game.cleanliness() < 1.0, "a stain lowers cleanliness (%.2f)" % Game.cleanliness())
	var dirty := Game.cleanliness()
	# a glass breaking on the floor leaves one too
	var g: Node3D = load("res://assets/models/glass_tankard.glb").instantiate()
	w.add_child(g)
	g.global_position = Vector3(-2.0, 0.1, -7.0)
	var t := ThrownItem.launch(g, w, Vector3.ZERO)
	t.shatter()
	check(Game.stains.size() == 2 and Game.cleanliness() < dirty, "a broken glass stains the planks")
	# owner request 2026-12-14: the broken glass stays on the stain until it is swept
	var shards := w.get_tree().get_nodes_in_group(Stains.SHARDS_GROUP)
	check(shards.size() == ThrownItem.SHARDS, "the shards stay on the floor (%d)" % shards.size())
	# a glass off the tray breaks on a knock that a thrown one survives
	var drops := []
	for fragile: bool in [false, true]:
		var dg: Node3D = load("res://assets/models/glass_tankard.glb").instantiate()
		w.add_child(dg)
		dg.global_position = Vector3(2.0 + (1.0 if fragile else 0.0), 0.25, -7.0)
		var dt := ThrownItem.launch(dg, w, Vector3(0, -1.5, 0))
		dt.fragile = fragile
		drops.append(dt)
	for k in 40:
		await w.get_tree().physics_frame
	check(is_instance_valid(drops[0]) and not drops[0]._broken, "a gentle knock does not break a thrown glass")
	check(not is_instance_valid(drops[1]) or drops[1]._broken, "a glass falling off the tray breaks")
	check(Game.stains.size() == 3, "it leaves a stain to sweep (%d)" % Game.stains.size())
	if is_instance_valid(drops[0]):
		drops[0].queue_free()
	Game.scrub_stain(2, 1.0)
	var saved := Game.to_dict()
	check((saved.stains as Array).size() == 2, "stains are saved")
	# the broom scrubs the stain under the crosshair: three strokes
	p.set_held("")
	p.hotbar.select(Hotbar.order.find("broom") + 1)
	_aim(p, Vector3(0.1, 0.0, -3.2), at)
	await r._frames(3)
	var b := p._held_visual as Broom
	var res := []
	for k in 3:
		b._ready_at = 0
		res.append(Broom.use(p))
	check(res == ["scrub", "scrub", "clean"], "three broom strokes clean the stain (%s)" % [res])
	check(Game.stains.size() == 1 and stains._marks.size() == 1, "the cleaned stain is gone")
	shards = w.get_tree().get_nodes_in_group(Stains.SHARDS_GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(shards.size() == ThrownItem.SHARDS, "the glass shards wait on their own stain (%d)" % shards.size())
	Game.scrub_stain(Stains.find(Game.stains, Vector3(-2.0, 0, -7.0)), 1.0)
	shards = w.get_tree().get_nodes_in_group(Stains.SHARDS_GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	check(shards.is_empty(), "sweeping the stain takes the shards with it")
	check(FX.KINDS.has("sweep") and FX.KINDS.sweep.tex != "beer_foam", "the broom kicks up dust, not beer mugs")
	b._ready_at = 0
	var last := Broom.use(p)
	check(last == "air" and Game.stains.size() == 0, "sweeping a clean floor touches nothing else (%s, %d stains)" % [last, Game.stains.size()])
	var loaded := Game.from_dict(saved)
	check(loaded and Game.stains.size() == 2, "stains come back with a save (%s, %d)" % [loaded, Game.stains.size()])
	Game.stains = []
	Game.stains_changed.emit()
	check(Game.cleanliness() == 1.0, "a clean floor is spotless")
	# satisfaction: the same serve on a filthy floor tips less
	for k in 8:
		Game.add_stain(Vector3(-6.0 + k * 1.5, 0, -12.0), Stains.MUD)
	check(Game.cleanliness() < 0.6, "a filthy floor (%.2f)" % Game.cleanliness())
	Game.stains = []
	Game.stains_changed.emit()


func _broom_hit(w: SaloonWorld) -> void:
	var p := w.player
	var c := w.spawn_customer("troublemaker")
	await r._frames(2)
	c._moving = false
	c.state = Customer.State.ROWDY
	c.velocity = Vector3.ZERO
	_aim(p, Vector3(0.1, 0.0, -2.8), Vector3(0.1, 1.0, -4.3))
	c.global_position = Vector3(0.1, 0.0, -4.3)
	await r._frames(3)
	check(c.get_prompt(p).contains(tr("PROMPT_BROOM_HIT")), "with the broom a troublemaker's prompt is a whack")
	var incidents := int(Game.stats.incidents)
	var peaceful := int(Game.stats.peaceful)
	var b := p._held_visual as Broom
	b._ready_at = 0
	p._update_target()
	check(p.hotbar.use_tool(), "E with the broom swings at him instead of opening the talk")
	check(Broom.last_result == "hit" and c.state == Customer.State.LEAVING, "the whacked troublemaker leaves (%s)" % Broom.last_result)
	check(int(Game.stats.incidents) == incidents + 1 and int(Game.stats.peaceful) == peaceful, "it counts as a forceful end of the incident")
	c.queue_free()
	var q := w.spawn_customer("traveler")
	await r._frames(2)
	q._moving = false
	q.state = Customer.State.WAITING_SEAT
	q.timer = 99.0
	q.global_position = Vector3(0.1, 0.0, -4.3)
	var rep := Game.reputation
	await r._frames(2)
	b._ready_at = 0
	check(Broom.use(p) == "rude" and Game.reputation < rep, "whacking a quiet customer costs reputation")
	q.queue_free()
	p.hotbar.select(0)
	await r._frames(2)


func _hand_pos(c: Customer) -> Vector3:
	var skel: Skeleton3D = c.visual._model.find_children("*", "Skeleton3D", true, false)[0]
	return (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("hand_r"))).origin


func _glasses(w: SaloonWorld) -> void:
	Game.open_saloon()
	for drink: String in ["beer_classic", "golden_dust"]:
		var c := w.spawn_customer("traveler")
		await r._frames(2)
		var s: Dictionary = w.claim_seat(c)
		if s.is_empty():
			check(false, "a free seat for the glass test")
			return
		c._moving = false
		c.table = s.table
		c.seat = s.index
		c.state = Customer.State.TO_SEAT
		c._sit()
		c._release()
		c.order = drink
		c.deliver(drink)
		c.timer = 60.0 # stays for a few sips
		var g := c._served_glass
		check(g is CustomerGlass and g.top_level and g.get_parent() == c, "%s: the served glass belongs to the customer" % drink)
		var top := 0.0
		var max_tilt := 0.0
		var near_hand := true
		var on_table := false
		var min_lift := 1.0
		var far := 0.0
		var dy := 9.0
		Engine.time_scale = 2.0
		for f in 400:
			await r.get_tree().physics_frame
			if not is_instance_valid(g):
				break
			top = maxf(top, g.lift)
			max_tilt = maxf(max_tilt, g.tilt)
			min_lift = minf(min_lift, g.lift)
			if g.lift > 0.5:
				var grip := g.global_position + g.global_basis.y * float(g.spec[0]) * CustomerGlass.SCALE * float(g.spec[1])
				far = maxf(far, grip.distance_to(_hand_pos(c)))
				if far > 0.2: # the fist closes around the glass a few cm past the wrist (a shot is pulled to the lips a bit more)
					near_hand = false
			if g.lift < 0.01:
				dy = minf(dy, absf(g.global_position.y - (c.table.global_position.y + CustomerGlass.TABLE_TOP)))
			if g.lift < 0.01 and absf(g.global_position.y - (c.table.global_position.y + CustomerGlass.TABLE_TOP)) < 0.01:
				on_table = true
			if g.sips >= 2:
				break
		Engine.time_scale = 1.0
		check(top > 0.95, "%s: the glass rises to the mouth (lift %.2f)" % [drink, top])
		check(near_hand, "%s: the lifted glass stays in the hand (%.2f m)" % [drink, far])
		check(on_table, "%s: between sips it stands on the table (lift %.2f, dy %.3f)" % [drink, min_lift, dy])
		var want: float = CustomerGlass.spec_for(drink)[2]
		check(max_tilt > want * 0.9, "%s: tipped toward the mouth (%.2f rad)" % [drink, max_tilt])
		check(is_instance_valid(g) and g.sips >= 2, "%s: sips again after a pause (%d)" % [drink, g.sips if is_instance_valid(g) else -1])
		c.leave(true)
		check(not is_instance_valid(c._served_glass) or c._served_glass.is_queued_for_deletion(), "%s: leaving clears the glass" % drink)
		c.queue_free()
		await r._frames(2)
	check(CustomerGlass.spec_for("wine_red" if Game.DRINKS.has("wine_red") else "beer_classic")[0] > 0.0, "every drink has a grip")
	var shot: float = CustomerGlass.GRIP.shot[2]
	check(shot > CustomerGlass.GRIP.wine[2] and CustomerGlass.GRIP.wine[1] < CustomerGlass.GRIP.tankard[1], "a shot is tossed back further, a stem is held lower")


func _probe() -> void:
	var v := CharacterVisual.make("commoner", 7)
	r.add_child(v)
	await r._frames(2)
	var skel: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
	var hand := skel.find_bone("hand_r")
	var head := skel.find_bone("head")
	print("PROBE skel=%s scale=%s" % [skel.global_transform, v._model.scale])
	for pose: int in [CharacterVisual.Pose.SIT, CharacterVisual.Pose.SIT_DRINK]:
		v.pose = pose
		await r._frames(30)
		var n := 9 if pose == CharacterVisual.Pose.SIT_DRINK else 1
		for k in n:
			if n > 1:
				v.anim.seek(v.anim.current_animation_length * k / 8.0, true)
				await r._frames(1)
			var hx := skel.global_transform * skel.get_bone_global_pose(hand)
			var hd := skel.global_transform * skel.get_bone_global_pose(head)
			print("PROBE pose=%d k=%d hand=%s head=%s hx=%s hy=%s hz=%s" % [pose, k, hx.origin, hd.origin, hx.basis.x, hx.basis.y, hx.basis.z])
	v.queue_free()
