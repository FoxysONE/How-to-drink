class_name Raid
extends Node
## Monday Raiders (GDD 4.1): Mad Dog Mortimer's gang walks in from the west road ("they forgot the horses")
## and heads for the saloon till. Counters, any mix: release a town dog (Mortimer on a barrel, the clock
## stops), serve a raider any drink (union coffee break: he sits down), lasso a henchman, duel Mortimer (the
## gang faints out of solidarity) or call the sheriff (Mortimer's menu). Nobody left raiding = won
## (Game.raid_won); the clock runs out first = the till is robbed (Game.raid_lost). Started by StoryDirector.

static var FROM := Town.at(Vector3(-27.0, 0, 8.0)) ## west end of the main street
const DOOR := Vector3(0, 0, 3.5) ## in front of the saloon doors (SaloonWorld.exit_point)
static var BARREL := Town.at(Vector3(-6.6, 0.95, 1.0)) ## street barrel by the saloon: Mortimer's refuge from the dog
const OUT_TAGS := {"served": "RAID_TAG_BREAK", "roped": "RAID_TAG_ROPED", "fainted": "", "jailed": "RAID_TAG_JAILED"}

var world: SaloonWorld
var raiders: Array[Raider] = []
var time_left := Story.RAID_TIME + GunStock.raid_bonus() ## a long gun owned buys time
var dog_used := false
var sheriff_in := -1.0 ## seconds until Amos shows up, < 0 = not called
var done := false
var _dogs: Array[Interactable] = []
var _calm := 0.0 ## seconds left of the dog freeze


## One gang member: a townsfolk look (outlaw archetype, red hat) with a lasso / serve / face-him prompt.
class Raider extends Node3D:
	var raid: Raid
	var boss := false
	var out := "" ## "" while raiding, else "served", "roped", "fainted" or "jailed"
	var visual: CharacterVisual
	var tag: Label3D
	var spot := Vector3.ZERO
	var tw: Tween

	func prompt(player: Player) -> String:
		if out != "" or raid.done:
			return ""
		if player.held in Game.DRINKS:
			return tr("PROMPT_RAID_SERVE") % player.held_name()
		return tr("PROMPT_RAID_BOSS") if boss else tr("PROMPT_LASSO")

	func use(player: Player) -> void:
		if out != "" or raid.done:
			return
		if player.held in Game.DRINKS:
			raid.serve(self, player)
		elif boss:
			raid.world.ui.open_raid(self)
		else:
			raid.rope(self)

	## Duel's report (same contract as Customer.resolve_incident).
	func resolve_incident(option: String) -> String:
		if option == "duel_won":
			raid.duel_won()
			return tr("RAID_DUEL_WON")
		Game.pay(Customer.DUEL_DOCTOR)
		return tr("INC_DUEL_LOST") % Customer.DUEL_DOCTOR


func start(cinematic: bool) -> void:
	var n := Story.raid_gang(Game.day, Game.level())
	for i in n:
		var r := Raider.new()
		r.raid = self
		r.boss = i == 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 1866 + i * 31 # Mortimer and his men keep their faces from Monday to Monday
		var look := Archetypes.roll("outlaw" if i % 2 == 0 else "cowboy", rng)
		look.colors.hat = Color("a4452c") # the gang's red hats
		r.visual = CharacterVisual.new()
		r.visual.apply_look(look)
		r.add_child(r.visual)
		var it := Interactable.make(Vector3(0.8, 1.8, 0.8), Vector3(0, 0.9, 0))
		it.collision_layer = 8 # interact-only
		it.prompt_fn = r.prompt
		it.interacted.connect(r.use)
		r.add_child(it)
		world.add_child(r)
		raiders.append(r)
		r.global_position = FROM + Vector3(-1.2 * floori(i / 2.0), 0, 1.4 * (i % 2) - 0.7)
		r.spot = DOOR + Vector3(1.6 * (i - (n - 1) / 2.0), 0, 0.8 + 0.6 * (i % 2))
		r.tag = StoryDirector._label3d(tr("RAID_BOSS") if r.boss else tr("RAID_TAG"), r, 2.3 + 0.3 * (i % 2)) # staggered: tags do not overlap
		r.tag.modulate = UITheme.GOLD if r.boss else Color("ff6a4a")
		r.visual.pose = CharacterVisual.Pose.WALK
		r.visual.walk_speed = StoryDirector.WALK_SPEED
		_walk(r, r.spot)
	for a: Node in world.get_node("Animals").get_children():
		if a is Animal and a.kind == "dog":
			var it := Interactable.make(Vector3(0.9, 1.0, 1.3), Vector3(0, 0.5, 0))
			it.collision_layer = 8
			it.prompt_fn = func(_p: Player) -> String: return "" if dog_used or done else tr("PROMPT_RAID_DOG")
			it.interacted.connect(func(_p: Player) -> void: release_dog(a))
			a.add_child(it)
			_dogs.append(it)
	if world.sim:
		world.sim.hide_all(true)
	Game.sfx("gunshot", FROM + Vector3(0, 1.5, 0))
	Game.notify(tr("NOTE_RAID"))
	if cinematic:
		_opening()


## The gunshot in the air, then "IT'S MONDAY!" over the gang at the end of the street.
func _opening() -> void:
	var cs := Cutscene.new(world)
	world.add_child(cs)
	cs.bars(true, 0.3)
	cs._fade.color.a = 0.0
	cs.shot(FROM + Vector3(9, 2.2, -3.5), FROM + Vector3(0, 1.4, 0), 3.4, FROM + Vector3(7, 1.8, -2.5), FROM + Vector3(1.5, 1.4, 0))
	cs.shout(tr("RAID_SHOUT"), UITheme.BRICK)
	await cs.wait(2.0)
	cs.big.modulate.a = 0.0
	cs.say(tr("RAID_HINT"))
	await cs.wait(3.0)
	cs.bars(false, 0.01)
	cs.finish_with_fade()


func _walk(r: Raider, to: Vector3) -> void:
	if r.tw:
		r.tw.kill()
	r.tw = r.create_tween()
	StoryDirector.walk_tween(r.tw, r, r.global_position, to)
	r.tw.tween_callback(func() -> void:
		StoryDirector._face(r, DOOR + Vector3(0, 0, -3))
		r.visual.pose = CharacterVisual.Pose.ANGRY)


func _process(delta: float) -> void:
	if done:
		return
	if not Game.ui_blocking: # the clock waits during the duel and other cutscenes
		if _calm > 0.0:
			_calm -= delta
			if _calm <= 0.0:
				_dog_gone()
		else:
			time_left -= delta
	if sheriff_in >= 0.0:
		sheriff_in -= delta
		if sheriff_in < 0.0:
			_sheriff_arrives()
			return
	var left := raiders_left()
	if not raiders.is_empty() and raiders[0].out == "" and _calm <= 0.0:
		raiders[0].tag.text = tr("RAID_BOSS") + "\n" + tr("RAID_CLOCK") % ceili(maxf(time_left, 0.0))
	if left == 0:
		_finish(true)
	elif time_left <= 0.0:
		_finish(false)


func raiders_left() -> int:
	return raiders.filter(func(r: Raider) -> bool: return r.out == "").size()


func _take_out(r: Raider, why: String) -> void:
	r.out = why
	if r.tw:
		r.tw.kill()
	r.tag.text = tr(OUT_TAGS[why]) if OUT_TAGS[why] != "" else ""
	r.tag.modulate = UITheme.CREAM


## Coffee break: any drink will do. He sits down on the boardwalk and stops raiding.
func serve(r: Raider, player: Player) -> void:
	player.set_held("")
	_take_out(r, "served")
	r.visual.pose = CharacterVisual.Pose.SIT_DRINK
	r.visual.position.y = -0.45 # on the ground: no chair in the street
	Game.sfx("glass_clink", r.global_position)
	FX.burst(get_tree(), "sparkle", r.global_position + Vector3(0, 1.2, 0))


func rope(r: Raider) -> void:
	_take_out(r, "roped")
	r.visual.pose = CharacterVisual.Pose.STAND
	Game.sfx("lasso", r.global_position, -2.0)


## The town dog runs at Mortimer: he jumps on a barrel, screaming, and the gang does not know what to do.
func release_dog(dog: Animal) -> void:
	if dog_used or done:
		return
	dog_used = true
	_calm = Story.DOG_TIME
	var boss := raiders[0]
	Game.sfx("dog_bark", dog.global_position)
	dog.process_mode = Node.PROCESS_MODE_DISABLED
	dog.create_tween().tween_property(dog, "global_position", BARREL + Vector3(1.0, -0.95, 0.8), 1.2)
	for r: Raider in raiders:
		if r.out == "" and r.tw:
			r.tw.pause()
			r.visual.pose = CharacterVisual.Pose.STAND
	if boss.out == "":
		if boss.tw:
			boss.tw.kill()
		boss.tw = boss.create_tween()
		boss.tw.tween_property(boss, "global_position", BARREL, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		boss.visual.pose = CharacterVisual.Pose.ANGRY
		boss.tag.text = tr("RAID_SCREAM")
	Game.notify(tr("NOTE_RAID_DOG") % int(Story.DOG_TIME))


func _dog_gone() -> void:
	_free_dogs()
	for r: Raider in raiders:
		if r.out == "":
			if r.boss:
				r.global_position = Vector3(BARREL.x, 0, BARREL.z)
			_walk(r, r.spot)
			r.visual.pose = CharacterVisual.Pose.WALK


## Mortimer lost the duel: the whole gang faints out of solidarity, Cornelius comes to measure.
func duel_won() -> void:
	for r: Raider in raiders:
		if r.out == "":
			_take_out(r, "fainted")
			r.visual.pose = CharacterVisual.Pose.STAND
			r.visual.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).tween_property(r.visual, "rotation:x", -PI / 2.0, 0.55)
	StoryDirector.undertaker_measures(world, [FROM], raiders[0].global_position)


func _free_dogs() -> void:
	for a: Node in world.get_node("Animals").get_children():
		a.process_mode = Node.PROCESS_MODE_INHERIT


func call_sheriff() -> void:
	if sheriff_in < 0.0:
		sheriff_in = Story.SHERIFF_DELAY
		Game.notify(tr("NOTE_RAID_SHERIFF") % int(Story.SHERIFF_DELAY))


## Amos strolls in with his food excuse and takes whoever is still raiding.
func _sheriff_arrives() -> void:
	var amos := CharacterVisual.make("sheriff", int(Residents.get_data("amos").seed))
	world.add_child(amos)
	amos.global_position = DOOR + Vector3(2.5, 0, 2.0)
	amos.pose = CharacterVisual.Pose.TALK
	StoryDirector._label3d(Game.amos_excuse(), amos, 2.3)
	get_tree().create_timer(8.0).timeout.connect(amos.queue_free)
	for r: Raider in raiders:
		if r.out == "":
			_take_out(r, "jailed")
			r.visual.pose = CharacterVisual.Pose.STAND
	_finish(true, true)


func _finish(won: bool, sheriff := false) -> void:
	done = true
	_free_dogs()
	for it in _dogs:
		if is_instance_valid(it):
			it.queue_free()
	if won:
		var all_served := raiders.all(func(r: Raider) -> bool: return r.out == "served")
		var tip := Story.RAID_TIP * raiders.size() if all_served else 0
		Game.raid_won(tip, sheriff)
		if all_served:
			Game.notify(tr("NOTE_RAID_TIP"))
		Game.sfx("success")
	else:
		Game.raid_lost()
		Game.sfx("grumble")
		for r: Raider in raiders:
			if r.out == "":
				r.tag.text = tr("RAID_TAG_LOOT")
				r.visual.pose = CharacterVisual.Pose.CHEER
	world.story.sync_wanted()
	var tw := create_tween()
	tw.tween_interval(6.0)
	tw.tween_callback(_leave)


## Everybody walks back west (the fainted get up first); the town comes out again.
func _leave() -> void:
	if world.sim:
		world.sim.hide_all(false)
	for r: Raider in raiders:
		r.visual.rotation.x = 0.0
		r.visual.position.y = 0.0
		r.tag.text = ""
		r.visual.pose = CharacterVisual.Pose.WALK
		if r.tw:
			r.tw.kill()
		r.tw = r.create_tween()
		StoryDirector.walk_tween(r.tw, r, r.global_position, FROM + Vector3(-6, 0, 0))
		r.tw.tween_callback(r.queue_free)
	get_tree().create_timer(40.0).timeout.connect(queue_free)


func _exit_tree() -> void:
	if world and world.sim and world.sim.hiding:
		world.sim.hide_all(false)
	for r: Raider in raiders:
		if is_instance_valid(r) and not r.is_queued_for_deletion():
			r.queue_free()
	for it in _dogs:
		if is_instance_valid(it):
			it.queue_free()
