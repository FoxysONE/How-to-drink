extends RefCounted
## LOT 9 (alpha stabilisation): saves written before this week's systems (the 2026-12-12 shape, commit 3d5191e:
## no arsenal, gear, stains, saloon_name; story without the bank method flags) still load with safe defaults,
## a current save round-trips every new field through JSON, and the playtest quick route (DebugCommands
## quickstart / tp) sets up a mid-campaign day and lands the player on the ground at every place.
## Run from tests/test_runner.gd (test_lot9); TEST_ONLY=test_lot9 runs it alone.

var r: Node # the test runner (check, _frames)


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	_old_save()
	_round_trip()
	_quickstart()
	await _teleports()
	Game.reset_new_game()


## A day-12 save as the 3d5191e build wrote it (to_dict of that commit), through JSON like a real file.
func _old_save() -> void:
	Game.reset_new_game()
	Game.gear = {"lasso": true} # leftovers of the previous session must not survive the load
	Game.arsenal = {"schofield": 1}
	Game.saloon_name = "Leftover"
	Game.stains = [{"x": 0.0, "z": -4.0, "r": 0.3, "c": "8a5a35", "dirt": 1.0}]
	Game.mine_day = 12
	Game.mine_taken = Game.MINE_DAILY
	var old_story := {"signatures": ["ambrose"], "evidence": [], "flags": {"bessie": true}, "payments": [1, 0, 0], "help": 0, "amos": 1,
		"raids_won": 1, "tonic": 0, "tonic_path": "", "tonic_day": 0, "quack_days": 0, "tornado_day": 0, "debris": [], "broken": 0,
		"train_retry": 0, "loco_day": 0, "bank_retry": 0, "bank_day": 0, "bank_drinks": 0, "bank_prep": [], "poor_until": 0, "ghost_until": 0,
		"nation_retry": 0, "vander_day": 0, "votes_saloon": 0, "votes_baron": 0, "fair_day": 0, "election_retry": 0, "ending": "",
		"ending_day": 0, "growth": 0, "funded": 0}
	var old := {"version": 3, "money": 412, "reputation": 1.8, "day": 12, "upgrades": {}, "total_stats": {"customers": 80, "earned": 900},
		"friendship": {"nora": 0.4}, "inventory": {"beer_classic": 9}, "pantry": {"wheat": 4}, "containers": ["tankard", "pint", "shot"],
		"licenses": [], "bank": 50, "loan": 0, "brewing": {}, "orders": [], "parcels": [], "furniture": {}, "staff": {}, "event": "",
		"placed": [], "tutorial": 7, "xp": 600, "minigame_best": {"darts": 120}, "skills": {}, "spent_points": 0, "achievements": {},
		"collection": {"beer_classic": 30}, "horse": {"x": 4.0, "z": 9.0, "yaw": 0.0, "at": "Hitch_saloon"}, "story": old_story,
		"saved_at": "2026-12-12T20:00:00"}
	var d: Dictionary = JSON.parse_string(JSON.stringify(old))
	var ok := Game.from_dict(d)
	check(ok and Game.day == 12 and Game.money == 412 and Game.stock("beer_classic") == 9, "old save (3d5191e shape) loads: day, money, stock")
	check(Game.gear.is_empty() and not Game.has_gear("lasso") and Game.arsenal.is_empty(), "old save: no lasso, no guns (nothing kept from the last session)")
	check(Game.stains.is_empty() and Game.cleanliness() >= 0.99, "old save: a clean floor")
	check(Game.saloon_name == "" and Game.saloon_display_name() != "", "old save: unnamed saloon still has a sign")
	check(Game.mine_left() == Game.MINE_DAILY, "old save: the mine vein starts fresh")
	Game.mine_day = Game.day
	Game.mine_taken = 2
	var again: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	Game.mine_taken = 0
	Game.from_dict(again)
	check(Game.mine_left() == Game.MINE_DAILY - 2, "the vein count is saved: a reload never refills it")
	check(Game.story.flags.has("bessie") and Game.story.payments == [1, 0, 0] and Game.story.signatures == ["ambrose"], "old save: story kept")
	check(not Game.story_flag("bank_by_lasso") and Game.story.has("bank_prep"), "old save: no bank method flag")
	check(Game.horse.get("at", "") == "Hitch_saloon" and Game.minigame_best.get("darts", 0) == 120, "old save: horse and darts best kept")
	Lasso.sync_hotbar()
	check(not Hotbar.order.has("lasso"), "old save: no lasso slot on the hotbar")
	var junk := {"version": 3, "day": 5, "gear": {"lasso": true, "gatling": true}, "arsenal": {"schofield": 1, "cannon": 2},
		"stains": [{"x": 0.0, "z": -4.0}, {"nope": 1}, "bad", {"x": 999.0, "z": 0.0}], "saloon_name": "[b]My\nBar[/b]", "story": "broken"}
	check(Game.from_dict(junk) and Game.gear.keys() == ["lasso"] and Game.arsenal.keys() == ["schofield"] and Game.stains.size() == 1
		and not Game.saloon_name.contains("[") and Game.story == Story.fresh(), "bad new fields are sanitised, not fatal")


## Every new field of the current to_dict survives a JSON save/load.
func _round_trip() -> void:
	Game.reset_new_game()
	Game.day = 9
	Game.gear["lasso"] = true
	Game.arsenal["schofield"] = 1
	Game.saloon_name = "The Rusty Mug"
	Game.add_stain(Vector3(1.0, 0, -5.0), Stains.SPILL, 0.4)
	Game.set_story_flag("bank_by_lasso")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	Game.reset_new_game()
	check(Game.from_dict(d) and Game.has_gear("lasso") and Game.arsenal.get("schofield", 0) == 1 and Game.saloon_name == "The Rusty Mug"
		and Game.stains.size() == 1 and Game.story_flag("bank_by_lasso") and Game.day == 9, "current save round-trips gear, guns, name, stains, bank method")


func _quickstart() -> void:
	Game.reset_new_game()
	var answer := DebugCommands.run(null, "quickstart")
	check(answer.begins_with("quickstart") and Game.day == DebugCommands.QUICK_DAY and Game.level() >= DebugCommands.QUICK_LEVEL, "quickstart: mid-campaign day and level (%s)" % answer)
	check(Game.money >= DebugCommands.QUICK_MONEY and Game.has_gear("lasso") and Hotbar.order.has("lasso") and Game.licenses.has("spirits"), "quickstart: money, lasso slot, spirits license")
	check(Game.stock("whiskey_cowboy") >= 12 and Game.tutorial == Game.TUTORIAL.size() and Game.event == "" and Game.stains.size() >= 2, "quickstart: stock, no tutorial, calm day, stains")
	check(Game.story.payments.size() == Story.PAYMENTS.size() and Story.act_index(Game.day, Game.level()) >= 1, "quickstart: Ezra's plan, Act II")
	var d: Dictionary = JSON.parse_string(JSON.stringify(Game.to_dict()))
	check(Game.from_dict(d) and Game.has_gear("lasso") and Game.day == DebugCommands.QUICK_DAY, "quickstart state saves and loads")
	check(DebugCommands.run(null, "tp nowhere").begins_with("tp:"), "tp lists the places")
	Game.reset_new_game()
	Lasso.sync_hotbar()


## A player-sized sphere swept along a walk: "" when clear, else what it hits first.
func _blocked(w: SaloonWorld, from: Vector3, to: Vector3) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.34 # the player capsule (0.32) and a hair
	q.shape = s
	q.transform = Transform3D(Basis(), from)
	q.motion = to - from
	q.collision_mask = 1
	var space := w.get_world_3d().direct_space_state
	var res := space.cast_motion(q)
	if res.size() == 2 and res[0] < 1.0:
		q.transform.origin = from + (to - from) * res[1]
		q.motion = Vector3.ZERO
		var info := space.get_rest_info(q)
		var o: Object = instance_from_id(info.collider_id) if info.has("collider_id") else null
		return "%s at %s" % [(o as Node).get_path() if o is Node else "?", q.transform.origin]
	return ""


## Owner playtest 2026-12-14: a chair stood in the doorway line, a barrel across the cellar walk.
func _walkways(w: SaloonWorld) -> void:
	var hit := _blocked(w, Vector3(0, 0.9, -0.4), Vector3(0, 0.9, -10.0))
	check(hit == "", "straight in from the door down the hall aisle, nothing in the way (%s)" % hit)
	var f := SaloonCellar.FLOOR_Y + 0.9
	hit = _blocked(w, Vector3(-4.86, f, -7.5), Vector3(-0.3, f, -7.8))
	check(hit == "", "cellar: from the stair foot to the arch, nothing in the way (%s)" % hit)
	hit = _blocked(w, Vector3(-0.3, f, -7.8), Vector3(1.0, f, -7.8))
	check(hit == "", "cellar: through the arch into the card room (%s)" % hit)
	hit = _blocked(w, Vector3(-3.9, f, -7.0), Vector3(-1.2, f, -6.0))
	check(hit == "", "cellar: off the stair foot toward the stock shelf, the barrel table clear (%s)" % hit)
	# the piano stool is the piano's child: it sat in the doorway (0, 0.6, -0.85) once the piano was bought
	var stool: Node3D = null
	for c: Node in w._piano.get_children():
		if c is Node3D and String(c.scene_file_path).ends_with("piano_stool.glb"):
			stool = c
	check(stool != null and stool.global_position.distance_to(Vector3(4.0, 0.3, -14.6)) < 0.05,
		"the piano stool stands at the keys, not in the doorway (%s)" % (stool.global_position if stool else "none"))


## A shoved cellar barrel takes its collider along (it used to leave an invisible wall where it stood).
func _pushed_cellar_barrel(w: SaloonWorld) -> void:
	var cel := w.get_node("SaloonCellar") as SaloonCellar
	var pr: PropReact = null
	for n: Node in cel.find_children("PropReact", "PropReact", true, false):
		if (n as PropReact).model == "barrel_v2" and (n as PropReact).host.global_position.distance_to(Vector3(-2.2, SaloonCellar.FLOOR_Y, -4.95)) < 0.1:
			pr = n # the barrel table: open floor on its -z side
	check(pr != null and pr.host is StaticBody3D, "a cellar barrel is reactive and moves with its own body")
	if pr == null:
		return
	var from := pr.host.global_position
	pr.push(Vector3(0, 0, -2.5))
	await r._frames(40)
	var moved := pr.host.global_position.distance_to(from)
	check(moved > 0.2, "the shoved cellar barrel slid (%.2f m)" % moved)
	var shapes := pr.host.find_children("*", "CollisionShape3D", false, false)
	var shape := shapes[0] as CollisionShape3D if not shapes.is_empty() else null
	check(shape != null and Vector2(shape.global_position.x - pr.host.global_position.x, shape.global_position.z - pr.host.global_position.z).length() < 0.01,
		"its collider went with it")


## Every tp place puts the real player on walkable ground (not a roof), the cellar one down in the cellar.
func _teleports() -> void:
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	for id: String in DebugCommands.TP:
		var answer := DebugCommands.run(w, "tp " + id)
		var y := w.player.global_position.y
		var ok := answer.begins_with("tp %s (" % id) and (y < -2.0 if id == "cellar" else y > -0.6 and y < 2.5)
		check(ok, "tp %s lands on the ground (%s)" % [id, answer])
	check(DebugCommands.run(w, "inspect").begins_with("inspect:"), "inspect waits for an open saloon")
	Game.phase = Game.Phase.OPEN
	check(DebugCommands.run(w, "inspect").contains("inspector") and w.story.inspector != null and w.story.inspect_left > 0.0, "inspect brings the hygiene inspector in")
	Game.phase = Game.Phase.PREP
	_walkways(w)
	await _pushed_cellar_barrel(w)
	w.queue_free()
	await r._frames(2)
