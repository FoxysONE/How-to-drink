extends RefCounted
## Lots 5 and 7 (game feel): the talk camera never in a wall in small rooms and never snapping, interruptions
## closing a talk cleanly, footsteps by surface, ambience zone by place and hour, babble voices.
## Run from tests/test_runner.gd (test_lot57); TEST_ONLY=test_lot57 runs it alone.

var r: Node # the test runner (check, _frames, _until)
var world: SaloonWorld


func run(runner: Node) -> void:
	r = runner
	Game.reset_new_game()
	world = load("res://scenes/game.tscn").instantiate()
	r.add_child(world)
	world.story.enabled = false
	world._spawn_timer = 99999.0
	await r._frames(3)
	world.ui.close_modal()
	_voices()
	_surfaces()
	_zones()
	await _spots()
	await _talk_in_barber()
	await _interruptions()
	await _director()
	world.ui.close_modal()
	Game.reset_new_game()
	world.queue_free()
	await r._frames(2)


func _voices() -> void:
	r.check(TalkView.voice_for("sheriff") == "gruff" and TalkView.voice_for("banker") == "posh" and TalkView.voice_for("barber") == "chirpy"
		and TalkView.voice_for("undertaker") == "wheeze" and TalkView.voice_for("nobody_knows") == "drawl", "voices: one babble voice per archetype")
	var missing := []
	for v: String in TalkView.VOICE_GAP:
		for k in range(1, 5):
			if not ResourceLoader.exists("res://assets/audio/voice_%s_%d.wav" % [v, k]):
				missing.append("%s_%d" % [v, k])
	for s: String in ["step_stone_1", "step_carpet_3", "amb_clock_loop", "amb_cellar_loop", "amb_mine_loop", "amb_church_loop", "amb_barber_loop", "crow_caw", "coyote_howl"]:
		if not ResourceLoader.exists("res://assets/audio/%s.wav" % s):
			missing.append(s)
	r.check(missing.is_empty(), "voices and places: every generated sound is imported (missing %s)" % [missing])


func _inside(kind: String) -> Vector3:
	var b: Building = world.buildings.get(kind)
	if b == null:
		return Vector3(9999, 0, 9999)
	var c := b.interior.get_center()
	return b.to_global(Vector3(c.x, b.interior.position.y + 0.1, c.z))


func _surfaces() -> void:
	var cases := {
		"saloon hall": [Vector3(0, 0.05, -6), "wood"], "porch": [Vector3(0, 0.3, 1.5), "wood"], "street": [Vector3(0, 0.05, 8), "sand"],
		"cellar": [Vector3(-2.0, SaloonCellar.FLOOR_Y + 0.05, -6.0), "stone"], "card room": [Vector3(3.0, SaloonCellar.FLOOR_Y + 0.05, -6.0), "stone"],
		"mine gallery": [Mine.to_world(Vector3(0, 0.05, 6.0)), "stone"], "upstairs room": [Vector3(0.3, SaloonUpstairs.FLOOR_Y + 0.05, -13.5), "carpet"],
		"hotel": [_inside("hotel"), "carpet"], "bank": [_inside("bank"), "wood"], "barber": [_inside("barber"), "wood"],
	}
	var bad := []
	for k: String in cases:
		var got := Surface.at(world, cases[k][0])
		if got != cases[k][1]:
			bad.append("%s=%s" % [k, got])
	r.check(bad.is_empty(), "footsteps: the surface under the boots by place (wrong: %s)" % [bad])


func _zones() -> void:
	var cases := {
		"bank": [_inside("bank"), 12.0, "bank"], "church": [_inside("church"), 12.0, "church"], "barber": [_inside("barber"), 12.0, "barber"],
		"hotel": [_inside("hotel"), 12.0, "hotel"], "cellar": [Vector3(-2.0, -1.5, -6.0), 12.0, "cellar"], "mine": [Mine.to_world(Vector3(0, 1, 6)), 12.0, "mine"],
		"saloon": [Vector3(0, 1, -6), 12.0, "saloon"], "rooms": [Vector3(0.3, SaloonUpstairs.FLOOR_Y + 1.0, -13.5), 12.0, "rooms"],
		"street day": [Vector3(0, 1, 8), 12.0, "street"], "street night": [Vector3(0, 1, 8), 23.0, "night"], "small hours": [Vector3(0, 1, 8), 3.0, "night"],
		"sheriff": [_inside("sheriff"), 12.0, "indoors"],
	}
	var bad := []
	for k: String in cases:
		var got := AmbienceZones.zone_at(world, cases[k][0], cases[k][1])
		if got != cases[k][2]:
			bad.append("%s=%s" % [k, got])
	r.check(bad.is_empty(), "ambience: the zone by place and hour (wrong: %s)" % [bad])
	r.check(not AmbienceZones.is_inside("street") and not AmbienceZones.is_inside("night") and AmbienceZones.is_inside("bank"), "ambience: indoor zones muffle the outdoors")


## A point is a fair camera spot: no wall within a ball around it, the head and the eye both see it.
func _spot_ok(space: PhysicsDirectSpaceState3D, head: Vector3, eye: Vector3, spot: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 0.1
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	q.transform = Transform3D(Basis(), spot)
	var ex: Array[RID] = [world.player.get_rid()]
	q.exclude = ex
	if not space.intersect_shape(q, 1).is_empty():
		return false
	if spot.distance_to(eye) > 0.06 and not space.intersect_ray(PhysicsRayQueryParameters3D.create(head, spot, 1, ex)).is_empty():
		return false
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, spot, 1, ex)).is_empty()


## Head/eye pairs in the small rooms: in the middle, and with the player's back to a wall (the shot pulls in).
func _spots() -> void:
	await r._frames(2)
	var space := world.get_world_3d().direct_space_state
	var cases := {} # name -> [head, eye, room check]
	for kind: String in ["barber", "hotel", "bank"]:
		var b: Building = world.buildings.get(kind)
		if b == null:
			r.check(false, "camera: the %s exists" % kind)
			continue
		var a := b.interior
		var cx := a.get_center().x
		var y := a.position.y + 1.6
		cases[kind + " middle"] = [b.to_global(Vector3(cx, y, a.get_center().z - 0.6)), b.to_global(Vector3(cx, y, a.get_center().z + 0.7)), b]
		cases[kind + " back to the wall"] = [b.to_global(Vector3(cx, y, a.position.z + 1.6)), b.to_global(Vector3(cx, y, a.position.z + 0.35)), b]
		cases[kind + " back to the front"] = [b.to_global(Vector3(cx + 0.4, y, a.end.z - 1.5)), b.to_global(Vector3(cx + 0.4, y, a.end.z - 0.35)), b]
	var fy := SaloonCellar.FLOOR_Y + 1.6
	cases["cellar"] = [Vector3(-2.0, fy, -6.5), Vector3(-2.0, fy, -5.2), null]
	cases["card room corner"] = [Vector3(4.2, fy, -6.0), Vector3(5.2, fy, -5.0), null]
	var uy := SaloonUpstairs.FLOOR_Y + 1.6
	cases["upstairs room, back to the wall"] = [Vector3(0.3, uy, -14.3), Vector3(0.3, uy, -15.5), null]
	cases["across the bar"] = [Vector3(-4.0, 1.65, -7.0), Vector3(-2.6, 1.6, -6.0), null]
	cases["mine gallery"] = [Mine.to_world(Vector3(0, 1.6, 7.0)), Mine.to_world(Vector3(0.9, 1.6, 5.8)), null]
	var bad := []
	for k: String in cases:
		var c: Array = cases[k]
		var spot := TalkView.camera_spot(space, c[0], c[1])
		var ok := _spot_ok(space, c[0], c[1], spot)
		if ok and c[2] is Building: # still inside the room, not behind its wall
			var b: Building = c[2]
			ok = b.interior.grow(0.05).has_point(b.to_local(spot))
		if not ok:
			bad.append(k)
	r.check(bad.is_empty(), "camera: never in or behind a wall in small rooms (bad: %s)" % [bad])


## A real talk in the barber's, the player's back to the wall: every frame a fair spot, no jump.
func _talk_in_barber() -> void:
	var b: Building = world.buildings.get("barber")
	if b == null:
		return
	var a := b.interior
	var p := world.player
	p.global_position = b.to_global(Vector3(a.get_center().x, a.position.y + 0.05, a.position.z + 0.5))
	var v := CharacterVisual.make("barber", 13)
	world.add_child(v)
	v.global_position = b.to_global(Vector3(a.get_center().x + 0.3, a.position.y, a.position.z + 1.6))
	await r._frames(4)
	var t := TalkView.open(world.ui, v, "Silas", "Barber")
	t.say("A shave, a trim and the news, all for one dollar.")
	var space := world.get_world_3d().direct_space_state
	var last := t.cam.global_position if t.cam else Vector3.ZERO
	var worst_step := 0.0
	var bad := 0
	for i in 50:
		await r.get_tree().process_frame
		if t.cam == null:
			break
		var cp := t.cam.global_position
		worst_step = maxf(worst_step, cp.distance_to(last))
		last = cp
		if i > 2 and not _spot_ok(space, TalkView.head_of(v), p.camera.global_position, cp):
			bad += 1
	r.check(t.cam != null and bad == 0, "camera: a talk in the barber's, back to the wall: never in a wall (%d bad frames)" % bad)
	r.check(worst_step < 0.2, "camera: eased in, no snap (largest step %.2f m)" % worst_step)
	r.check(t._voice == "chirpy" and t._voice_player != null, "voice: the barber babbles in his own voice")
	t.react("danger")
	r.check(v.face == null or v.face.expression == "annoyed", "face: a rude answer annoys the speaker")
	world.ui.close_modal()
	await r._frames(30)
	r.check(p.camera.current and v.pose == CharacterVisual.Pose.STAND and (v.face == null or v.face.expression != "annoyed"), "talk: view, gesture and face given back")
	v.queue_free()


func _open_test_talk() -> TalkView:
	var v := CharacterVisual.make("cowboy", 5)
	world.add_child(v)
	world.player.global_position = Vector3(0, 0.05, 9.0)
	v.global_position = Vector3(0, 0.0, 7.4)
	var t := TalkView.open(world.ui, v, "Test", "")
	t.say("Hello there, partner.")
	return t


func _closed_cleanly(t: Variant, what: String) -> void:
	await r._frames(40)
	r.check(not is_instance_valid(t) or (t as Node).is_queued_for_deletion() or not (t as Node).is_inside_tree(), "interrupt (%s): the talk is closed" % what)
	r.check(not world.ui.is_modal_open() and not Game.ui_blocking, "interrupt (%s): control is given back" % what)
	r.check(world.player.camera.current and world.get_children().filter(func(n: Node) -> bool: return n.name == "TalkCamera" and not n.is_queued_for_deletion()).is_empty(),
		"interrupt (%s): the view is the player's eye again" % what)


func _interruptions() -> void:
	# shoved / hit away
	var t := _open_test_talk()
	var v := t.speaker
	await r._frames(10)
	world.player.global_position += Vector3(2.0, 0, 0)
	await _closed_cleanly(t, "shoved")
	v.queue_free()
	# the speaker starts a fight / runs
	t = _open_test_talk()
	v = t.speaker
	await r._frames(10)
	(v as CharacterVisual).pose = CharacterVisual.Pose.DUEL
	await _closed_cleanly(t, "fight")
	v.queue_free()
	# closing time
	t = _open_test_talk()
	v = t.speaker
	await r._frames(10)
	t._on_phase(Game.Phase.LAST_CALL)
	await _closed_cleanly(t, "closing time")
	v.queue_free()
	# a cutscene takes the screen
	t = _open_test_talk()
	v = t.speaker
	await r._frames(10)
	var other := Camera3D.new()
	world.add_child(other)
	other.make_current()
	await r._frames(3)
	r.check(not world.ui.is_modal_open(), "interrupt (cutscene): the talk gives way")
	world.player.camera.make_current()
	other.queue_free()
	await _closed_cleanly(t, "cutscene")
	v.queue_free()
	# any event, through the public call; and the speaker vanishing
	t = _open_test_talk()
	v = t.speaker
	await r._frames(5)
	r.check(TalkView.interrupt_open(r.get_tree(), "") and not TalkView.interrupt_open(r.get_tree(), ""), "interrupt: TalkView.interrupt_open ends the open talk (once)")
	await _closed_cleanly(t, "event")
	t = TalkView.open(world.ui, v, "Test", "")
	await r._frames(5)
	v.queue_free()
	await _closed_cleanly(t, "speaker gone")


## The director plays the room tone of where the player stands.
func _director() -> void:
	var d := world.audio_director
	var z := d.zones if d else null
	r.check(z != null, "ambience: the director runs the zones")
	if z == null or not world.buildings.has("bank"):
		return
	world.player.global_position = _inside("bank") + Vector3(0, 0.05, 0)
	await r._frames(90)
	var clock: AudioStreamPlayer = z._players.get("amb_clock_loop")
	r.check(z.zone == "bank" and clock != null and clock.playing and clock.volume_db > AmbienceZones.SILENT + 10.0 and d.inside, "ambience: the bank ticks, the street is muffled")
	world.player.global_position = Vector3(0, 0.05, 8)
	await r._frames(150)
	r.check(z.zone in ["street", "night"] and (clock.volume_db < AmbienceZones.SILENT + 5.0 or not clock.playing), "ambience: the clock fades out in the street")
