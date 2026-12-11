class_name StoryDirector
extends Node
## Plays the day's mandatory story event (Story.CALENDAR, Act I) in the world: the sheriff's visit on
## day 1, Bessie on the bank porch from day 3, the hygiene inspection on day 5. Game.roll_event skips
## the random event on those days; the day-2 troublemaker is timed by SaloonWorld. State goes through Game.

const INSPECTOR_SPOT := Vector3(0.6, 0, -2.7) ## just inside the saloon doors, facing the room
const INSPECTION_AFTER := 20.0 ## seconds after opening
const FAINT_TIME := 7.0

var world: SaloonWorld
var enabled := true ## tests switch the scripted scenes off
var bessie: Animal
var inspector: CharacterVisual
var inspect_left := -1.0 ## seconds left on the inspection, < 0 = none running
var _tag: Label3D
var _sheriff_due := false


func _ready() -> void:
	Game.phase_changed.connect(_on_phase)
	_on_phase.call_deferred(Game.phase)


func _on_phase(phase: int) -> void:
	if not enabled:
		return
	match phase:
		Game.Phase.PREP:
			_sheriff_due = false
			_morning()
		Game.Phase.OPEN:
			if Game.day == Story.FIRST_TROUBLE_DAY:
				Game.notify(tr("NOTE_STORY_TROUBLE"))
		Game.Phase.LAST_CALL:
			_sheriff_due = Game.day == 1 and not Game.story_flag("sheriff_visit")


func _process(delta: float) -> void:
	if not enabled:
		return
	if _sheriff_due and not world.ui.is_modal_open() and not Game.build_active \
			and not world.get_children().any(func(n: Node) -> bool: return n is Cutscene):
		_sheriff_due = false
		sheriff_visit()
	if Game.phase == Game.Phase.OPEN and Game.day == Story.INSPECTION_DAY and inspector == null \
			and not Game.story_flag("inspection") and Game.day_time > INSPECTION_AFTER:
		start_inspection()
	if inspect_left >= 0.0:
		inspect_left -= delta
		_tag.text = tr("INSPECT_TAG") % ceili(maxf(inspect_left, 0.0))
		if inspect_left < 0.0:
			_end_inspection()


# ------------------------------------------------------------------ day 1: the sheriff
## "The last owner lasted three days. The record is four." Amos at the door, very solemn.
func sheriff_visit() -> void:
	Game.set_story_flag("sheriff_visit")
	var cs := Cutscene.new(world)
	world.add_child(cs)
	var amos := CharacterVisual.make("sheriff", int(Residents.get_data("amos").seed))
	world.add_child(amos)
	amos.global_position = Vector3(0, 0, -1.2)
	amos.pose = CharacterVisual.Pose.WALK
	amos.walk_speed = 1.2
	amos.create_tween().tween_property(amos, "global_position", Vector3(0, 0, -2.8), 1.4)
	amos.create_tween().tween_callback(func() -> void: amos.pose = CharacterVisual.Pose.TALK).set_delay(1.4)
	cs.bars(true, 0.4)
	cs.shot(Vector3(1.4, 1.7, -6.4), Vector3(0, 1.6, -2.6), 3.0, Vector3(0.9, 1.65, -5.4), Vector3(0, 1.65, -2.7))
	await cs.wait(1.4)
	cs.say(tr("STORY_SHERIFF_1"))
	await cs.wait(3.2)
	cs.say(tr("STORY_SHERIFF_2"))
	await cs.wait(3.4)
	cs.skippable = false
	cs.say("")
	await cs.fade(true, 0.6)
	amos.queue_free()
	cs.bars(false, 0.01)
	cs.finish_with_fade()


# ------------------------------------------------------------------ day 3: the Reverend's cow
func _morning() -> void:
	var due := Game.day >= Story.BESSIE_DAYS.x and Game.day <= Story.BESSIE_DAYS.y and not Game.story_flag("bessie")
	if due and bessie == null and world.buildings.has("bank"):
		_spawn_bessie()
		Game.notify(tr("NOTE_BESSIE"))
	elif not due and bessie:
		bessie.queue_free()
		bessie = null


## Bessie stands on the bank porch (nobody knows how): a cow on a tiny patch, roped with the lasso.
func _spawn_bessie() -> void:
	var bank: Building = world.buildings.bank
	var pos := bank.to_global(Vector3(2.2, float(bank.info.get("porch_y", 0.5)), -2.4))
	bessie = Animal.make("cow", pos, Rect2(pos.x - 0.3, pos.z - 0.15, 0.6, 0.3), 1883)
	bessie.name = "Bessie"
	bessie.player = world.player
	world.add_child(bessie)
	bessie.rotation.y = bank.rotation.y + PI / 2.0 # along the facade
	var tag := _label3d(tr("BESSIE_NAME"), bessie, 2.0)
	tag.modulate = UITheme.GOLD
	bessie.lassoed.connect(_on_bessie_roped, CONNECT_ONE_SHOT)


func _on_bessie_roped() -> void:
	Game.set_story_flag("bessie")
	Game.notify(tr("NOTE_BESSIE_DONE"))
	Game.add_signature("ambrose")
	Game.sfx("success")
	var b := bessie
	bessie = null
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if is_instance_valid(b):
			b.queue_free())


# ------------------------------------------------------------------ day 5: hygiene inspection
func start_inspection() -> void:
	inspector = CharacterVisual.make("merchant", 505)
	world.add_child(inspector)
	inspector.global_position = INSPECTOR_SPOT
	inspector.pose = CharacterVisual.Pose.TALK
	_tag = _label3d("", inspector, 2.25)
	var dirtied := 0
	for t: SaloonTable in world.tables: # he always finds something
		if dirtied < 2 and not t.dirty and t.seats.all(func(s: Dictionary) -> bool: return s.occupant == null):
			t.set_dirty(true)
			dirtied += 1
	inspect_left = Story.INSPECTION_TIME
	Game.notify(tr("NOTE_INSPECTOR") % int(Story.INSPECTION_TIME))
	Game.sfx("shop_bell")


func _end_inspection() -> void:
	inspect_left = -1.0
	var dirty := world.tables.filter(func(t: SaloonTable) -> bool: return t.dirty).size()
	var carrying := world.player.held == "dirty_mugs" or world.staff_root.get_children().any(
		func(n: Node) -> bool: return n is Staff and n.carry == "dirty_mugs")
	Game.set_story_flag("inspection")
	var guy := inspector
	if Story.inspection_passed(dirty, carrying):
		Game.change_reputation(Story.INSPECTION_REP)
		Game.notify(tr("NOTE_INSPECT_OK"))
		Game.sfx("success")
		_tag.text = tr("INSPECT_OK_TAG")
		_leave(guy, 2.0)
		return
	Game.change_reputation(-Story.INSPECTION_REP)
	Game.notify(tr("NOTE_INSPECT_FAIL"))
	_tag.text = ""
	guy.pose = CharacterVisual.Pose.STAND
	var fall := guy.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(guy, "rotation:x", -PI / 2.0, 0.55) # stiff as a plank, backwards
	undertaker_measures(world, [world.exit_point(), world.entry_point()], guy.global_position)
	var up := guy.create_tween()
	up.tween_interval(FAINT_TIME)
	up.tween_property(guy, "rotation:x", 0.0, 0.5)
	_leave(guy, FAINT_TIME + 0.6)


## Walks out of the saloon and disappears.
func _leave(v: CharacterVisual, delay: float) -> void:
	var tw := v.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		v.rotation.y = PI
		v.pose = CharacterVisual.Pose.WALK
		v.walk_speed = 1.4)
	tw.tween_property(v, "global_position", world.entry_point(), 0.6)
	tw.tween_property(v, "global_position", world.exit_point(), 4.0)
	tw.tween_callback(v.queue_free)


# ------------------------------------------------------------------ running gag (GDD 6)
## Cornelius Graves walks along `path` to whoever fainted at `target`, takes measurements, and
## walks back, disappointed. Self-contained: he frees himself at the end.
static func undertaker_measures(parent: Node3D, path: Array, target: Vector3) -> CharacterVisual:
	var c := CharacterVisual.make("undertaker", int(Residents.get_data("cornelius").seed))
	parent.add_child(c)
	c.global_position = path[0]
	var last: Vector3 = path.back()
	var flat := Vector3(target.x - last.x, 0, target.z - last.z)
	var spot := target - flat.normalized() * 0.9
	var legs: Array = path.slice(1) + [spot]
	var tag := _label3d("", c, 2.2)
	c.pose = CharacterVisual.Pose.WALK
	c.walk_speed = 1.4
	var tw := c.create_tween()
	var from: Vector3 = path[0]
	for p: Vector3 in legs:
		tw.tween_callback(_face.bind(c, p))
		tw.tween_property(c, "global_position", p, from.distance_to(p) / 1.4)
		from = p
	tw.tween_callback(func() -> void:
		_face(c, target)
		c.pose = CharacterVisual.Pose.WORK
		tag.text = tr_static("GAG_MEASURE"))
	tw.tween_interval(2.8)
	tw.tween_callback(func() -> void:
		c.pose = CharacterVisual.Pose.WALK
		tag.text = tr_static("GAG_DISAPPOINTED"))
	legs.reverse()
	legs = legs.slice(1) + [path[0]]
	for p: Vector3 in legs:
		tw.tween_callback(_face.bind(c, p))
		tw.tween_property(c, "global_position", p, from.distance_to(p) / 1.4)
		from = p
	tw.tween_callback(c.queue_free)
	return c


static func _face(v: Node3D, p: Vector3) -> void:
	var to := p - v.global_position
	if Vector2(to.x, to.z).length() > 0.01:
		v.rotation.y = atan2(-to.x, -to.z)


static func _label3d(text: String, parent: Node3D, height: float) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 40
	l.pixel_size = 0.005
	l.outline_size = 8
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position.y = height
	parent.add_child(l)
	return l


static func tr_static(k: String) -> String:
	return TranslationServer.translate(k)
