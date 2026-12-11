class_name StoryDirector
extends Node
## Plays the day's mandatory story event (Story.CALENDAR, Act I) in the world: the sheriff's visit on
## day 1, Bessie on the bank porch from day 3, the hygiene inspection on day 5. Game.roll_event skips
## the random event on those days; the day-2 troublemaker is timed by SaloonWorld. Also: the bailiff's
## SEIZED tables, Bessie's encores, the photographer, Old Gus's gold rush, the Monday raid (Raid) with
## Mortimer's WANTED poster, and the ambush bandits on the west road. State goes through Game.

const INSPECTOR_SPOT := Vector3(0.6, 0, -2.7) ## just inside the saloon doors, facing the room
const INSPECTION_AFTER := 20.0 ## seconds after opening
const FAINT_TIME := 7.0
const WALK_SPEED := 1.4
const PHOTO_WALL := Vector3(5.84, 2.2, -5.2) ## east wall, near the doors
const WANTED_SPOT := Vector3(5.8, 1.8, -7.7) ## inside the frame of the first WANTED poster on the east wall
const AMBUSH_SPOTS := [Vector3(-30.0, 0, 5.4), Vector3(-31.5, 0, 11.6), Vector3(-26.0, 0, 12.8)] ## west road

var world: SaloonWorld
var enabled := true ## tests switch the scripted scenes off
var bessie: Animal
var inspector: CharacterVisual
var inspect_left := -1.0 ## seconds left on the inspection, < 0 = none running
var _tag: Label3D
var _sheriff_due := false
var photographer: CharacterVisual
var photo_left := -1.0 ## seconds left holding still, < 0 = no photo running
var _photo_tag: Label3D
var _photo_hung := false
var _gus_told := false
var raid: Raid
var bandits: Array[CharacterVisual] = []
var _wanted: Label3D


func _ready() -> void:
	Game.phase_changed.connect(_on_phase)
	_on_phase.call_deferred(Game.phase)


func _on_phase(phase: int) -> void:
	if not enabled:
		return
	match phase:
		Game.Phase.PREP:
			_sheriff_due = false
			_gus_told = false
			_morning()
		Game.Phase.OPEN:
			if Game.day == Story.FIRST_TROUBLE_DAY:
				Game.notify(tr("NOTE_STORY_TROUBLE"))
		Game.Phase.LAST_CALL:
			_sheriff_due = Game.day == 1 and not Game.story_flag("sheriff_visit")


func _process(delta: float) -> void:
	if not enabled:
		return
	sync_seized()
	sync_ambush()
	if raid == null and Game.event == "raiders" and not Game.story_flag("raid_%d" % Game.day) \
			and (Game.phase == Game.Phase.OPEN or (Game.phase == Game.Phase.PREP and Game.hour() >= Story.RAID_HOUR)) \
			and not world.ui.is_modal_open() and not Game.build_active \
			and not world.get_children().any(func(n: Node) -> bool: return n is Cutscene):
		start_raid(true)
	if Game.phase == Game.Phase.OPEN and Game.event == "photographer" and photographer == null \
			and not Game.story_flag("photo_%d" % Game.day) and Game.hour() >= Story.PHOTO_HOUR:
		start_photo()
	if photo_left >= 0.0:
		photo_left -= delta
		_photo_tag.text = tr("PHOTO_TAG") % ceili(maxf(photo_left, 0.0))
		if Vector2(world.player.velocity.x, world.player.velocity.z).length() > 0.3:
			_end_photo(false)
		elif photo_left < 0.0:
			_end_photo(true)
	if Game.event == "gold_rush" and not _gus_told and Game.phase == Game.Phase.OPEN and not world.gold_rush_out():
		_gus_told = true
		Game.notify(tr("NOTE_GOLD_RUSH_BACK"))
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
	if Game.story_flag("photo"):
		hang_photo()
	sync_wanted()
	if raid:
		raid.queue_free()
		raid = null
	if bessie:
		bessie.queue_free()
		bessie = null
	var due := Game.day >= Story.BESSIE_DAYS.x and Game.day <= Story.BESSIE_DAYS.y and not Game.story_flag("bessie")
	var encore := Story.bessie_encore(Game.day, Game.story.flags)
	var spot: String = "bank" if due else (Story.BESSIE_SPOTS[encore] if encore >= 0 else "")
	if spot != "" and world.buildings.has(spot):
		_spawn_bessie(world.buildings[spot], not due)
		Game.notify(tr("NOTE_BESSIE") if due else tr("NOTE_BESSIE_AGAIN_" + spot.to_upper()))


## Bessie stands on a porch (nobody knows how): a cow on a tiny patch, roped with the lasso. The first time
## (bank, Act I) she brings the Reverend's signature; her later encores only a small tip.
func _spawn_bessie(at: Building, encore: bool) -> void:
	var pos := at.to_global(Vector3(2.2, float(at.info.get("porch_y", 0.5)), -2.4))
	bessie = Animal.make("cow", pos, Rect2(pos.x - 0.3, pos.z - 0.15, 0.6, 0.3), 1883)
	bessie.name = "Bessie"
	bessie.player = world.player
	world.add_child(bessie)
	bessie.rotation.y = at.rotation.y + PI / 2.0 # along the facade
	var tag := _label3d(tr("BESSIE_NAME"), bessie, 2.0)
	tag.modulate = UITheme.GOLD
	bessie.lassoed.connect(_on_bessie_roped.bind(encore), CONNECT_ONE_SHOT)


func _on_bessie_roped(encore: bool) -> void:
	if encore:
		Game.earn(0, Story.BESSIE_TIP)
		Game.notify(tr("NOTE_BESSIE_TIP") % Story.BESSIE_TIP)
	else:
		Game.set_story_flag("bessie")
		Game.notify(tr("NOTE_BESSIE_DONE"))
		Game.add_signature("ambrose")
	Game.sfx("success")
	var b := bessie
	bessie = null
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if is_instance_valid(b):
			b.queue_free())


# ------------------------------------------------------------------ Monday raiders (GDD 4.1)
func start_raid(cinematic: bool) -> Raid:
	raid = Raid.new()
	raid.world = world
	world.add_child(raid)
	raid.start(cinematic)
	return raid


## Mad Dog Mortimer's poster on the saloon wall: one more bandage and a lower bounty per raid repelled.
func sync_wanted() -> void:
	if _wanted == null:
		_wanted = Label3D.new()
		_wanted.font = load("res://assets/fonts/Rye-Regular.ttf")
		_wanted.font_size = 17
		_wanted.pixel_size = 0.004
		_wanted.outline_size = 0
		_wanted.modulate = Color("2b2724")
		_wanted.position = WANTED_SPOT
		_wanted.rotation.y = PI / 2.0 # facing west, into the room
		world.add_child(_wanted)
	var won := int(Game.story.get("raids_won", 0))
	var bounty := Story.wanted_bounty(won)
	var price := tr("WANTED_PIE") if bounty == Story.WANTED_BOUNTIES.back() else "%d $" % bounty
	_wanted.text = "%s\n\n%s\n%s" % [tr("RAID_BOSS"), price, tr("WANTED_BANDAGES") % won]


# ------------------------------------------------------------------ ambushes (GDD 4.6)
## While a delayed crate is in transit, bandits lurk on the west road behind cactuses far too small.
## Spotting each one (interact) sends him off apologising; all spotted = the crates arrive whole.
func sync_ambush() -> void:
	var due := Game.orders.any(func(o: Dictionary) -> bool: return o.get("ambush", false))
	if due and bandits.is_empty():
		for i in 2 + Game.day % 2:
			_spawn_bandit(AMBUSH_SPOTS[i], 900 + i)
	elif not due and not bandits.is_empty(): # the train came first: they got their share and left
		for b in bandits:
			b.queue_free()
		bandits.clear()


func _spawn_bandit(at: Vector3, seed_value: int) -> void:
	var b := CharacterVisual.make("outlaw", seed_value)
	world.add_child(b)
	b.global_position = at
	b.rotation.y = -PI / 2.0 # watching the road east
	var cactus: Node3D = load("res://assets/models/town_cactus_1.glb").instantiate()
	cactus.scale = Vector3.ONE * 0.35
	cactus.position = Vector3(0.1, 0, -0.5) # in front, between him and the road
	Visuals.tint(cactus, {"CactusMaterial": Color("6e8f4e"), "CactusMaterial.001": Color("6e8f4e")})
	b.add_child(cactus)
	var it := Interactable.make(Vector3(1.0, 1.8, 1.0), Vector3(0, 0.9, 0))
	it.collision_layer = 8
	it.prompt_key = "PROMPT_SPOT_BANDIT"
	it.interacted.connect(func(_p: Node) -> void: spot_bandit(b), CONNECT_ONE_SHOT)
	b.add_child(it)
	bandits.append(b)


func spot_bandit(b: CharacterVisual) -> void:
	if not bandits.has(b):
		return
	bandits.erase(b)
	_label3d(tr("BANDIT_SORRY"), b, 2.2)
	b.pose = CharacterVisual.Pose.RUN
	b.walk_speed = 3.0
	var tw := b.create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(b, "global_position", b.global_position + Vector3(-9, 0, 0), 2.5)
	tw.tween_callback(b.queue_free)
	Game.sfx("whoosh", b.global_position)
	if bandits.is_empty():
		Game.clear_ambush()
		Game.sfx("success")


# ------------------------------------------------------------------ Ezra's bailiff
## While a payment is late the first SEIZED_TABLES tables carry a SEIZED label (customers refuse them).
func sync_seized() -> void:
	var on := Story.seized(Game.story.payments)
	for i in world.tables.size():
		var t: SaloonTable = world.tables[i]
		var want := on and i < Story.SEIZED_TABLES
		if t.seized != want:
			t.set_seized(want)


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


## Walks out of the saloon along the navmesh and disappears.
func _leave(v: CharacterVisual, delay: float) -> void:
	var tw := v.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		v.pose = CharacterVisual.Pose.WALK
		v.walk_speed = WALK_SPEED)
	var from := walk_tween(tw, v, v.global_position, world.entry_point())
	walk_tween(tw, v, from, world.exit_point())
	tw.tween_callback(v.queue_free)


# ------------------------------------------------------------------ comic event: the photographer
## "Nobody moves for thirty seconds." The player must stand still; moving blurs the photo.
func start_photo() -> void:
	photographer = CharacterVisual.make("traveler", 1888)
	world.add_child(photographer)
	photographer.global_position = INSPECTOR_SPOT
	photographer.pose = CharacterVisual.Pose.WORK
	_photo_tag = _label3d("", photographer, 2.25)
	photo_left = Story.PHOTO_TIME
	Game.notify(tr("NOTE_PHOTO_START") % int(Story.PHOTO_TIME))
	Game.sfx("shop_bell")


func _end_photo(sharp: bool) -> void:
	photo_left = -1.0
	Game.photo_result(sharp)
	_photo_tag.text = tr("PHOTO_OK_TAG" if sharp else "PHOTO_BLUR_TAG")
	if sharp:
		Game.sfx("success")
		hang_photo()
	_leave(photographer, 2.0)


## Hangs the photographer's sharp photo on the east wall (once per world).
func hang_photo() -> void:
	if not _photo_hung:
		_photo_hung = true
		world._wall_picture("ui/illustrations/saloon_night.png", PHOTO_WALL, PI / 2, Vector2(0.9, 0.6))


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
	c.walk_speed = WALK_SPEED
	var tw := c.create_tween()
	var from: Vector3 = path[0]
	for p: Vector3 in legs:
		from = walk_tween(tw, c, from, p)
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
		from = walk_tween(tw, c, from, p)
	tw.tween_callback(c.queue_free)
	return c


## Appends a walk from `from` to `to` along the navmesh (around tables and door frames, like the
## customers) to `tw`; straight line when the navmesh has no path. Returns the end point.
static func walk_tween(tw: Tween, v: Node3D, from: Vector3, to: Vector3) -> Vector3:
	var pts: Array = Array(NavigationServer3D.map_get_path(v.get_world_3d().navigation_map, from, to, true)).slice(1)
	if pts.is_empty() or Vector2(pts.back().x - to.x, pts.back().z - to.z).length() > 0.8:
		pts.append(to)
	for p: Vector3 in pts:
		p.y = to.y
		tw.tween_callback(_face.bind(v, p))
		tw.tween_property(v, "global_position", p, maxf(from.distance_to(p), 0.01) / WALK_SPEED)
		from = p
	return from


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
