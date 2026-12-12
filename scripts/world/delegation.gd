class_name Delegation
extends Node
## The Tseheyo delegation (GDD 4.7), started by StoryDirector on a "delegation" day (day 18) or a "nation_market" day.
## Delegation day: Vandermolen's telegram announces an "attack", the town barricades Main Street with whatever it can carry
## (two saloon tables lose their chairs for the day: SaloonTable.set_lent) and Silas hides in his barrel. At
## Story.DELEGATION_HOUR three envoys walk up the street, led by Chief Aiyana with a treaty: they came to complain about the
## noise and to trade. E on Aiyana opens the negotiation (GameUI.open_negotiation); the result goes through Game.nation_result.
## Market day: the envoys keep a stall by the saloon; allied, Aiyana hands over a basket (Game.nation_gift); without evidence 2
## she agrees to talk again (the retry). The Nation is a dignified, clever neighbour: the joke is always on the settlers.

static var STOP := Town.at(Vector3(10.5, 0, 8.0)) ## where Aiyana stops, east of the barricade
static var ENTER_FROM := Town.at(Vector3(34.0, 0, 8.0))
static var STALL := Town.at(Vector3(9.5, 0, 5.2)) ## market day: by the saloon porch
const BARREL := Vector3(6.4, 0, 3.7) ## Silas's barrel, against the saloon porch
## Barricade across the street east of the saloon: [position, yaw, tipped over]. Visual only: nobody is really stopped.
## Design positions, across the street.
const BARRICADE := [[Vector3(7.6, 0, 4.6), 0.3, false], [Vector3(7.9, 0, 6.3), -0.4, true], [Vector3(7.5, 0, 9.9), 1.2, false],
	[Vector3(7.8, 0, 11.6), 2.4, true]]
const LENT_TABLES := 2
const PONCHO := ["4f6178", "5f7a4e", "8a5a35"] ## slate, sage, leather: travelling clothes, nothing folkloric
const WALK := 1.3

var world: SaloonWorld
var market := false
var envoys: Array[CharacterVisual] = []
var aiyana: CharacterVisual
var tag: Label3D
var silas_tag: Label3D
var done := false
var arrived := false
var _props: Array[Node] = []
var _lent: Array[SaloonTable] = []


## Chief Aiyana and her two envoys: the traveller's archetype in sober travelling clothes, long hair, no hat.
static func envoy_look(i: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1950 + i
	var look := Archetypes.roll("traveler", r)
	look.parts = look.parts.filter(func(p: String) -> bool:
		return not (p.begins_with("Hat_") or p.begins_with("Hair_") or p.begins_with("Mustache_") or p.begins_with("Beard_")
			or p.begins_with("Acc_") or p == "Skirt" or p == "Poncho" or p.begins_with("Jacket_")))
	look.parts.append_array(["Hair_Long", "Poncho", "Acc_Satchel"])
	if i == 0:
		look.parts.append("Skirt")
	look.colors.skin = Color(["a86b4c", "c98f66", "a86b4c"][i])
	look.colors.hair = Color("2b2724")
	look.colors.poncho = Color(PONCHO[i])
	look.colors.poncho_band = Color("c8892e")
	look.colors.shirt = Color("efe3c8")
	look.colors.sleeve = look.colors.shirt
	look.colors.pants = Color("5a4636")
	look.scale = 1.04 if i == 0 else look.scale
	return look


func start(cinematic: bool) -> void:
	if not market:
		_panic(cinematic)
	for i in 3:
		var v := CharacterVisual.new()
		v.apply_look(envoy_look(i))
		world.add_child(v)
		envoys.append(v)
	aiyana = envoys[0]
	tag = StoryDirector._label3d(tr("AIYANA_NAME"), aiyana, 2.4)
	tag.modulate = UITheme.GOLD
	var treaty := StoryDirector._label3d(tr("TREATY_TAG"), aiyana, 1.35)
	treaty.font_size = 24
	treaty.modulate = UITheme.CREAM
	var it := Interactable.make(Vector3(0.9, 1.8, 0.9), Vector3(0, 0.9, 0))
	it.collision_layer = 8 # interact-only
	it.prompt_fn = prompt
	it.interacted.connect(use)
	aiyana.add_child(it)
	if market:
		_stall()
		_arrive_now(STALL)
	elif Game.hour() >= Story.DELEGATION_HOUR or Game.phase != Game.Phase.PREP:
		_arrive_now(STOP)


func _process(_delta: float) -> void:
	if not market and not arrived and not done and Game.hour() >= Story.DELEGATION_HOUR:
		_walk_in()


## Morning: the telegram, the barricade, Silas in his barrel.
func _panic(cinematic: bool) -> void:
	Game.notify(tr("NOTE_DELEG_RUMOUR"))
	for t: SaloonTable in world.tables:
		if _lent.size() < LENT_TABLES and not t.lent and t.seats.all(func(s: Dictionary) -> bool: return s.occupant == null):
			t.set_lent(true)
			_lent.append(t)
	for b: Array in BARRICADE:
		var chair: Node3D = load("res://assets/models/chair_saloon.glb").instantiate()
		world.add_child(chair)
		chair.global_position = _across(b[0])
		chair.rotation = Vector3(PI / 2.0 if b[2] else 0.0, b[1], 0)
		if b[2]:
			chair.position.y = 0.25
		_props.append(chair)
	for p: Vector3 in [Vector3(7.7, 0, 8.1), Vector3(8.0, 0, 13.2), Vector3(7.8, 0, 5.4), Vector3(7.6, 0, 10.8)]:
		var crate: Node3D = load("res://assets/models/crate_v2.glb").instantiate()
		world.add_child(crate)
		crate.global_position = _across(p)
		_props.append(crate)
	var sign := StoryDirector._label3d(tr("BARRICADE_TAG"), _props[0], 1.6)
	sign.font_size = 30
	sign.modulate = UITheme.CREAM
	var barrel: Node3D = load("res://assets/models/barrel.glb").instantiate()
	world.add_child(barrel)
	barrel.global_position = BARREL
	_props.append(barrel)
	silas_tag = StoryDirector._label3d(tr("SILAS_BARREL"), barrel, 1.5)
	silas_tag.font_size = 30
	silas_tag.modulate = UITheme.GOLD
	if world.sim:
		world.sim.keep_home("silas", true)
	if cinematic:
		_rumour_scene()


func _rumour_scene() -> void:
	var cs := Cutscene.new(world)
	world.add_child(cs)
	cs.bars(true, 0.4)
	cs.shot(Town.at(Vector3(2.0, 2.2, 15.0)), _across(Vector3(7.6, 0.6, 7.5)), 6.0, Town.at(Vector3(3.5, 2.0, 13.5)), _across(Vector3(7.8, 0.8, 6.0)))
	cs.say(tr("DELEG_RUMOUR_1"))
	await cs.wait(3.4)
	cs.say(tr("DELEG_RUMOUR_2"))
	await cs.wait(3.2)
	cs.skippable = false
	cs.say("")
	cs.finish_with_fade()


## Market day: a crate of goods and a sack by the saloon porch.
func _stall() -> void:
	for m: Array in [["crate_v2", Vector3(1.2, 0, -0.6)], ["sack", Vector3(1.9, 0, -0.3)]]:
		var n: Node3D = load("res://assets/models/%s.glb" % m[0]).instantiate()
		Visuals.texture(n)
		world.add_child(n)
		n.global_position = STALL + m[1]
		_props.append(n)
	var t := StoryDirector._label3d(tr("MARKET_TAG"), _props.back(), 1.4)
	t.font_size = 30
	t.modulate = UITheme.CREAM


## Barricade piece: its design z spans the widened street, all on one line east of the saloon.
static func _across(p: Vector3) -> Vector3:
	return Vector3(Town.wx(p.x), p.y, Town.wz(p.z))


func _spots(at: Vector3) -> Array[Vector3]:
	return [at, at + Vector3(1.1, 0, -1.0), at + Vector3(1.3, 0, 1.0)]


func _arrive_now(at: Vector3) -> void:
	arrived = true
	var spots := _spots(at)
	for i in envoys.size():
		envoys[i].global_position = spots[i]
		StoryDirector._face(envoys[i], spots[i] + Vector3(-1, 0, 0))
		envoys[i].pose = CharacterVisual.Pose.STAND


## They walk up the street in no hurry, Aiyana first.
func _walk_in() -> void:
	arrived = true
	Game.notify(tr("NOTE_DELEG_ARRIVE"))
	Game.sfx("shop_bell", STOP)
	var spots := _spots(STOP)
	for i in envoys.size():
		var v := envoys[i]
		v.global_position = ENTER_FROM + Vector3(1.6 * i, 0, spots[i].z - STOP.z)
		StoryDirector._face(v, spots[i])
		v.pose = CharacterVisual.Pose.WALK
		v.walk_speed = WALK
		var tw := v.create_tween()
		tw.tween_property(v, "global_position", spots[i], v.global_position.distance_to(spots[i]) / WALK)
		tw.tween_callback(func() -> void:
			StoryDirector._face(v, spots[i] + Vector3(-1, 0, 0))
			v.pose = CharacterVisual.Pose.STAND)


func prompt(_p: Node) -> String:
	if done or not arrived:
		return ""
	if market and Game.story_flag("nation_allied"):
		return "" if Game.story_flag("gift_%d" % Game.day) else tr("PROMPT_AIYANA_GIFT")
	if market and Game.story.evidence.has(Story.EVIDENCE_DEED):
		return tr("PROMPT_AIYANA_GREET")
	return tr("PROMPT_AIYANA_TALK")


func use(_p: Node) -> void:
	if done or not arrived:
		return
	if market and Game.story_flag("nation_allied"):
		if Game.nation_gift():
			Game.sfx("coin", aiyana.global_position)
			_say(tr("AIYANA_GIFT"))
		return
	if market and Game.story.evidence.has(Story.EVIDENCE_DEED):
		_say(tr("AIYANA_CLOSED"))
		return
	aiyana.pose = CharacterVisual.Pose.TALK
	world.ui.open_negotiation(self)


func _say(text: String) -> void:
	tag.text = "%s\n%s" % [tr("AIYANA_NAME"), text]


## One answer given (GameUI.open_negotiation): Silas pops out of his barrel when let out.
func on_answer(step: int, answer: int) -> void:
	if Story.NEGOTIATION[step][1][answer][1] < 0:
		_silas_pops()
	Game.sfx("paper", aiyana.global_position, -6.0)


func _silas_pops() -> void:
	Game.sfx("grumble", BARREL)
	if silas_tag:
		silas_tag.text = tr("SILAS_POPS")
		silas_tag.modulate = Color("ff6a4a")
		var tag_back := silas_tag
		silas_tag.create_tween().tween_callback(func() -> void:
			if not done:
				tag_back.text = tr("SILAS_BARREL")
				tag_back.modulate = UITheme.GOLD).set_delay(4.0)


## The negotiation is over (or the town listened to Vandermolen): the deed and the 50 $ line when allied, then they leave.
func finish(score: int, listened: bool) -> bool:
	if done:
		return false
	done = true
	var ok := Game.nation_result(score, listened)
	if ok:
		Game.sfx("success")
		_say(tr("AIYANA_DEED"))
		for v: CharacterVisual in envoys:
			v.pose = CharacterVisual.Pose.LAUGH
		FX.burst(get_tree(), "sparkle", aiyana.global_position + Vector3(0, 1.8, 0))
	else:
		Game.sfx("grumble", aiyana.global_position)
		_say(tr("AIYANA_LEAVES"))
		if silas_tag:
			silas_tag.text = tr("SILAS_CHASE")
	_release()
	for i in envoys.size():
		var v := envoys[i]
		var tw := v.create_tween()
		tw.tween_interval(6.0 + 0.4 * i)
		tw.tween_callback(func() -> void:
			StoryDirector._face(v, v.global_position + Vector3(10, 0, 0))
			v.pose = CharacterVisual.Pose.WALK
			v.walk_speed = WALK)
		tw.tween_property(v, "global_position", v.global_position + Vector3(26, 0, 0), 26.0 / WALK)
		tw.tween_callback(v.queue_free)
	return ok


## The barricade comes down and the chairs go back inside; Silas climbs out.
func _release() -> void:
	for t: SaloonTable in _lent:
		if is_instance_valid(t):
			t.set_lent(false)
	_lent.clear()
	if world.sim and not market:
		world.sim.keep_home("silas", false)
	for n: Node in _props:
		if is_instance_valid(n):
			var tw := n.create_tween()
			tw.tween_interval(8.0)
			tw.tween_callback(n.queue_free)
	_props.clear()


func _exit_tree() -> void:
	for t: SaloonTable in _lent:
		if is_instance_valid(t):
			t.set_lent(false)
	if world and world.sim and not market and not done:
		world.sim.keep_home("silas", false)
	for n: Node in _props + envoys:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
