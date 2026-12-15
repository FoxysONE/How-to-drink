class_name StoryDirector
extends Node
## Plays the day's mandatory story event (Story.CALENDAR, Act I) in the world: the sheriff's visit on
## day 1, Bessie on the bank porch from day 3, the hygiene inspection on day 5. Game.roll_event skips
## the random event on those days; the day-2 troublemaker is timed by SaloonWorld. Also: the bailiff's
## SEIZED tables, Bessie's encores, the photographer, Old Gus's gold rush, the Monday raid (Raid) with
## Mortimer's WANTED poster, the ambush bandits on the west road, and Dr Quackenbush's tonic quest (Act II:
## a green customer to follow, the crate of flasks behind the stable, the offer, the chase), the tornado (Tornado)
## with its broken tables and the debris it leaves around town, the train robbery (TrainRobbery) with the stolen
## locomotive by the church, and the bank robbery (BankRobbery). State goes through Game.

const INSPECTOR_SPOT := Vector3(0.6, 0, -2.7) ## just inside the saloon doors, facing the room
const INSPECTION_AFTER := 20.0 ## seconds after opening
const FAINT_TIME := 7.0
const WALK_SPEED := 1.4
const PHOTO_WALL := Vector3(5.84, 2.2, -5.2) ## east wall, near the doors
const WANTED_SPOT := Vector3(5.8, 1.8, -7.7) ## inside the frame of the first WANTED poster on the east wall
static var AMBUSH_SPOTS: Array = Town.all([Vector3(-30.0, 0, 5.4), Vector3(-31.5, 0, 11.6), Vector3(-26.0, 0, 12.8)]) ## west road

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
var _seizure_notice: Node3D
var _floor_repairs: Node3D
var _gus_told := false
var raid: Raid
var bandits: Array[CharacterVisual] = []
var _wanted: Label3D
static var TONIC_CRATE := Town.at(Vector3(17.0, 0, 34.2)) ## behind the stable (town_shed), before the rails
static var GUIDE_FROM := Town.at(Vector3(2.2, 0, 5.0)) ## a green customer waits by the saloon doors
const GUIDE_RANGE := 14.0 ## farther than this from the player and he loses interest (the step resets)
const CHASE_HOP := 0.7 ## seconds per hop; about 28 hops = the 20 s chase around the stable
static var CHASE_LOOP: Array = Town.all([Vector3(22.8, 0, 34.6), Vector3(23.2, 0, 26.6), Vector3(12.6, 0, 26.4), Vector3(12.2, 0, 34.6)])
var tonic_crate: Node3D
var quack: CharacterVisual
var guide: CharacterVisual
var guide_walking := false
var _guide_tw: Tween
var _guide_tag: Label3D
var tornado: Tornado
var brimstone: Brimstone ## Mr. Brimstone at the bar while his offer stands (Story.pact_due)
var train_rob: TrainRobbery
var bank_rob: BankRobbery
var _loco: Node3D
static var LOCO_SPOT := Town.at(Vector3(40.0, 0, 15.5)) ## parked in the churchyard, nose against the church
var debris := {} ## Story.DEBRIS id -> its node in town
## Where each piece lands: [x, z] searched for a roof (the first collider above 2.5 m from z on), or a street spot.
const DEBRIS_ROOF := {"piano": Vector2(1.6, 11.0), "cow": Vector2(11.4, 11.0)}
static var DEBRIS_STREET := {"tub": Town.at(Vector3(-4.6, 0, 10.2)), "longhorn": Town.at(Vector3(3.2, 0, 6.0)), "purse": Town.at(Vector3(3.2, 0, 6.0))}
const DEBRIS_MODEL := {"piano": "piano", "cow": "cow", "tub": "washtub", "longhorn": "longhorn_mount", "purse": "sack"}
const DEBRIS_TAG := {"piano": "DEBRIS_TAG_PIANO", "cow": "BESSIE_NAME", "tub": "DEBRIS_TAG_TUB", "longhorn": "DEBRIS_TAG_SKY", "purse": "DEBRIS_TAG_SKY"}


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
			if brimstone != null: # the night is over: he goes, his offer still stands for another night
				brimstone.say(tr("BRIMSTONE_LATER"))
				brimstone.vanish(2.5)
				brimstone = null
			_sheriff_due = Game.day == 1 and not Game.story_flag("sheriff_visit")
			if Game.event == "fair" and Game.story.ending == "":
				start_fair_finale()


func _process(delta: float) -> void:
	if not enabled:
		return
	sync_fair()
	sync_seized()
	sync_broken()
	sync_floor_repairs()
	sync_debris()
	sync_ambush()
	sync_tonic()
	if tornado == null and Game.event == "tornado" and not Game.story_flag("tornado_%d" % Game.day) \
			and (Game.phase == Game.Phase.OPEN or (Game.phase == Game.Phase.PREP and Game.hour() >= tornado_hour())) \
			and not world.ui.is_modal_open() and not Game.build_active \
			and not world.get_children().any(func(n: Node) -> bool: return n is Cutscene):
		start_tornado(true)
	if guide_walking and guide.global_position.distance_to(world.player.global_position) > GUIDE_RANGE:
		lose_guide()
	if raid == null and Game.event == "raiders" and not Game.story_flag("raid_%d" % Game.day) \
			and (Game.phase == Game.Phase.OPEN or (Game.phase == Game.Phase.PREP and Game.hour() >= Story.RAID_HOUR)) \
			and not world.ui.is_modal_open() and not Game.build_active \
			and not world.get_children().any(func(n: Node) -> bool: return n is Cutscene):
		start_raid(true)
	if train_rob == null and Game.event == "train_robbery" and not Game.story_flag("train_%d" % Game.day) \
			and TrainRobbery.due(Game.hour()) and not world.ui.is_modal_open() and not Game.build_active \
			and not world.get_children().any(func(n: Node) -> bool: return n is Cutscene):
		start_train_robbery()
	if bank_rob == null and Game.event == "bank_robbery" and not Game.story_flag("bank_%d" % Game.day) \
			and (Game.phase == Game.Phase.PREP or Game.phase == Game.Phase.OPEN):
		start_bank_robbery()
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
		_tag.text = Inspection.tag_text(ceili(maxf(inspect_left, 0.0)), Inspection.report(world))
		if inspect_left < 0.0:
			_end_inspection()
	sync_act4()
	if brimstone == null and Game.phase == Game.Phase.OPEN and Story.pact_due(Game.day, Game.story) \
			and Game.hour() >= Story.PACT_HOUR and not world.ui.is_modal_open() and not Game.build_active \
			and not world.get_children().any(func(n: Node) -> bool: return n is Cutscene):
		start_brimstone(true)


# ------------------------------------------------------------------ Mr. Brimstone (the devil's pact)
## The storm, the lamps turning red, the devil at the bar (cinematic: he walks in from the porch).
func start_brimstone(cinematic: bool) -> Brimstone:
	brimstone = Brimstone.make(world)
	world.add_child(brimstone)
	brimstone.prompt.interacted.connect(func(_p: Node) -> void: world.ui.open_brimstone(self))
	Game.pact_offer()
	if cinematic:
		brimstone.walk_in()
		Game.notify(tr("NOTE_BRIMSTONE"))
	else:
		brimstone.at_bar()
	return brimstone


## The owner's answer from the talk (GameUI.open_brimstone); he says his last word and is gone.
func pact_choice(path: String) -> bool:
	if not Game.pact_choice(path):
		return false
	var b := brimstone
	brimstone = null
	if b == null:
		return true
	match path:
		"sign", "cards_lost":
			Game.sfx("pact_seal", b.global_position)
			b.say(tr("BRIMSTONE_SIGNED"))
		"refuse":
			b.say(tr("BRIMSTONE_REFUSED"))
		"cards_won":
			b.say(tr("BRIMSTONE_BEATEN"))
	b.vanish(2.6)
	return true


## The end of the Twenty-One match against him (CardDuelUI): won or lost, the pact is settled.
func pact_cards(won: bool) -> void:
	pact_choice("cards_won" if won else "cards_lost")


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
	if Game.forced_event() == "tonic": # debug: the quest from day 1
		Game.start_tonic()
	if Game.story_flag("photo"):
		hang_photo()
	if Game.day == Story.ROSALIE_DAY: # she steps off the morning train (GDD 5.1)
		Game.notify(tr("NOTE_ROSALIE_PIANO" if Game.upgrade_level("piano") > 0 else "NOTE_ROSALIE"))
	sync_wanted()
	if raid:
		raid.queue_free()
		raid = null
	if tornado:
		tornado.queue_free()
		tornado = null
	for n: Variant in [train_rob, bank_rob]: # they free themselves after the scene: the reference may be stale
		if is_instance_valid(n):
			n.queue_free()
	train_rob = null
	bank_rob = null
	sync_loco()
	if bessie:
		bessie.queue_free()
		bessie = null
	var due := Game.day >= Story.BESSIE_DAYS.x and not Game.story_flag("bessie") # missed in Act I: she keeps waiting
	var encore := Story.bessie_encore(Game.day, Game.story.flags)
	var spot: String = "bank" if due else (Story.BESSIE_SPOTS[encore] if encore >= 0 else "")
	if spot != "" and world.buildings.has(spot):
		_spawn_bessie(world.buildings[spot], not due)
		Game.notify(tr("NOTE_BESSIE") if due else tr("NOTE_BESSIE_AGAIN_" + spot.to_upper()))
	_act4_morning()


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


# ------------------------------------------------------------------ robberies (GDD 4.3, 4.4)
func start_train_robbery() -> TrainRobbery:
	train_rob = TrainRobbery.new()
	train_rob.world = world
	world.add_child(train_rob)
	train_rob.start()
	return train_rob


func start_bank_robbery() -> BankRobbery:
	bank_rob = BankRobbery.new()
	bank_rob.world = world
	world.add_child(bank_rob)
	bank_rob.start()
	return bank_rob


## The morning after a lost train robbery: the locomotive sits in the churchyard and the Reverend preaches about it.
func sync_loco() -> void:
	var want := Game.day == int(Game.story.loco_day)
	if not want and _loco:
		_loco.queue_free()
		_loco = null
	if not want or _loco:
		return
	_loco = Node3D.new()
	_loco.name = "StolenLoco"
	world.add_child(_loco)
	_loco.global_position = LOCO_SPOT
	var m: Node3D = load("res://assets/models/train_loco.glb").instantiate()
	Visuals.texture(m)
	m.rotation = Vector3(0, -PI / 2.0 + 0.35, 0.06) # front towards the church door, a little askew
	_loco.add_child(m)
	var tag := _label3d(tr("LOCO_SERMON"), _loco, 5.4)
	tag.modulate = UITheme.CREAM
	tag.font_size = 34


# ------------------------------------------------------------------ the tornado (GDD 4.2)
static func tornado_hour() -> float:
	return Story.TORNADO_HOUR_FORCED if Game.forced_event() == "tornado" else Story.TORNADO_HOUR


func start_tornado(cinematic: bool) -> Tornado:
	tornado = Tornado.new()
	tornado.world = world
	world.add_child(tornado)
	tornado.start(cinematic)
	return tornado


## Game.story.broken tables (from the last one) lie knocked over until repaired (E, Story.REPAIR_COST).
func sync_broken() -> void:
	var want := int(Game.story.broken)
	var now := world.tables.filter(func(t: SaloonTable) -> bool: return t.broken).size()
	for i in range(world.tables.size() - 1, -1, -1):
		var t: SaloonTable = world.tables[i]
		if now < want and not t.broken:
			t.set_broken(true)
			now += 1
	for t: SaloonTable in world.tables:
		if now > want and t.broken:
			t.set_broken(false)
			now -= 1


## The debris in town follows Game.story.debris: E sells it / hands it back (Game.take_debris). `drop` (right
## after the passage) drops each piece from the sky in turn; Cornelius comes to measure Ezra in his bathtub.
func sync_debris(drop := false) -> void:
	for id: String in debris.keys():
		if not Game.story.debris.has(id):
			debris[id].queue_free()
			debris.erase(id)
	var n := 0
	for id: String in Game.story.debris:
		if debris.has(id):
			continue
		var node := Node3D.new()
		node.name = "Debris_" + id
		world.add_child(node)
		node.global_position = _debris_spot(id)
		var m: Node3D = load("res://assets/models/%s.glb" % DEBRIS_MODEL[id]).instantiate()
		Visuals.texture(m)
		node.add_child(m)
		match id:
			"piano":
				m.rotation = Vector3(0.12, 0.5, -0.18) # landed slightly askew
			"cow":
				m.rotation.y = 1.2
			"longhorn":
				m.rotation = Vector3(-PI / 2.0 + 0.2, 0.6, 0) # lying in the dust
				m.position.y = 0.12
			"tub":
				m.scale = Vector3.ONE * 1.7 # the washtub, bathtub-sized
				var ezra := CharacterVisual.make("banker", int(Residents.get_data("ezra").seed))
				m.add_child(ezra) # falls with his tub
				ezra.scale = Vector3.ONE / 1.7
				ezra.position = Vector3(0, -0.12, 0) # up to his chest in the tub
				ezra.pose = CharacterVisual.Pose.STAND
				_label3d(tr("EZRA_TUB"), node, 2.6).modulate = UITheme.CREAM
				if drop:
					undertaker_measures(world, [Town.at(Vector3(-27, 0, 12.5))], node.global_position)
		var tag := _label3d(tr(DEBRIS_TAG[id]), node, 2.1 if id != "piano" else 2.4)
		tag.modulate = UITheme.GOLD
		var height := node.global_position.y
		var it := Interactable.make(Vector3(1.8, height + 2.4, 1.8), Vector3(0, 1.2 - height / 2.0, 0)) # reaches the street under a roof
		it.collision_layer = 8
		it.prompt_fn = func(_p: Node) -> String: return tr("PROMPT_DEBRIS_" + id.to_upper()) % Story.DEBRIS[id]
		it.interacted.connect(func(_p: Node) -> void:
			if Game.take_debris(id):
				Game.sfx("coin")
				FX.burst(get_tree(), "sparkle", node.global_position + Vector3(0, 1, 0)))
		node.add_child(it)
		debris[id] = node
		if drop:
			m.position.y += 22.0
			var tw := m.create_tween()
			tw.tween_interval(0.7 * n)
			tw.tween_property(m, "position:y", m.position.y - 22.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_callback(func() -> void:
				Game.sfx("thud", node.global_position)
				FX.burst(get_tree(), "dust", node.global_position + Vector3(0, 0.3, 0)))
			n += 1
	_sync_ezra()


## Only one Ezra in town: the walking one stays home while the other sits in his tub (debris).
func _sync_ezra() -> void:
	if world.sim:
		world.sim.keep_home("ezra", debris.has("tub"))


func _debris_spot(id: String) -> Vector3:
	if DEBRIS_STREET.has(id):
		return DEBRIS_STREET[id]
	var design: Vector2 = DEBRIS_ROOF[id]
	var at := Vector2(Town.at(Vector3(design.x, 0, 16.6)).x, Town.wz(design.y)) # x on its north-row lot
	var space := world.get_world_3d().direct_space_state
	for k in 24: # walk north from the street until something roof-high is under us
		var z := at.y + 0.5 * k
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, 40, z), Vector3(at.x, -1, z), 1))
		if not hit.is_empty() and hit.position.y > 2.5:
			return hit.position + Vector3(0, 0, 0.8)
	return Vector3(at.x, 4.0, Town.wz(15.0))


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


# ------------------------------------------------------------------ Dr Quackenbush's tonic (GDD 4.5)
## Dr Quackenbush: the Reverend's archetype in a bottle-green coat with a fluo bowtie (distinct seed).
static func quack_look() -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1847
	var look := Archetypes.roll("preacher", r)
	look.colors.jacket = Color("4f6b3a")
	look.colors.sleeve = look.colors.jacket
	look.colors.accent = Color("9ccf3a")
	look.colors.hat = Color("3a4a2a")
	return look


## Props of the current step: the crate (and the green guide) while investigating, the doctor at his crate
## while the offer stands.
func sync_tonic() -> void:
	var step := int(Game.story.tonic)
	var open := step == Story.Tonic.SYMPTOMS or step == Story.Tonic.DILEMMA
	if open and tonic_crate == null:
		tonic_crate = Node3D.new()
		tonic_crate.name = "TonicCrate"
		world.add_child(tonic_crate)
		tonic_crate.global_position = TONIC_CRATE
		tonic_crate.add_child(load("res://assets/models/crate_v2.glb").instantiate())
		var flasks: Node3D = load("res://assets/models/crate_bottles.glb").instantiate()
		flasks.position.y = 0.7
		tonic_crate.add_child(flasks)
		var it := Interactable.make(Vector3(1.4, 1.6, 1.4), Vector3(0, 0.8, 0))
		it.collision_layer = 8
		it.prompt_fn = func(_p: Node) -> String: return tr("PROMPT_TONIC_CRATE" if Game.story.tonic == Story.Tonic.SYMPTOMS else "PROMPT_TONIC_QUACK")
		it.interacted.connect(func(_p: Node) -> void: inspect_crate())
		tonic_crate.add_child(it)
	elif not open and tonic_crate != null:
		tonic_crate.queue_free()
		tonic_crate = null
	if step == Story.Tonic.SYMPTOMS and guide == null:
		_spawn_guide()
	elif step != Story.Tonic.SYMPTOMS and guide != null and not guide_walking:
		guide.queue_free()
		guide = null
	if step == Story.Tonic.DILEMMA and quack == null:
		quack = CharacterVisual.new()
		quack.apply_look(quack_look())
		world.add_child(quack)
		quack.global_position = TONIC_CRATE + Vector3(1.3, 0, -0.6)
		_face(quack, TONIC_CRATE + Vector3(0, 0, -3))
		quack.pose = CharacterVisual.Pose.TALK
		_label3d(tr("QUACK_NAME"), quack, 2.3).modulate = Color("b5e86a")


## A green customer by the saloon doors: E to follow him (slowly) to the doctor's crate.
func _spawn_guide() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 1848
	var look := Archetypes.roll("commoner", r)
	look.colors.skin = look.colors.skin.lerp(Customer.GREEN_SKIN, 0.7)
	guide = CharacterVisual.new()
	guide.apply_look(look)
	world.add_child(guide)
	guide.global_position = GUIDE_FROM
	guide.rotation.y = PI
	guide.pose = CharacterVisual.Pose.DRUNK
	_guide_tag = _label3d(tr("GUIDE_TAG"), guide, 2.3)
	_guide_tag.modulate = Color("b5e86a")
	var it := Interactable.make(Vector3(0.8, 1.8, 0.8), Vector3(0, 0.9, 0))
	it.collision_layer = 8
	it.prompt_fn = func(_p: Node) -> String: return "" if guide_walking else tr("PROMPT_FOLLOW")
	it.interacted.connect(func(_p: Node) -> void: follow_guide())
	guide.add_child(it)


## The guided walk (GDD 4.5 step 2): he shuffles to the crate; stay within GUIDE_RANGE or lose him.
func follow_guide() -> void:
	if guide == null or guide_walking:
		return
	guide_walking = true
	_guide_tag.text = tr("GUIDE_WALK")
	guide.pose = CharacterVisual.Pose.WALK
	guide.walk_speed = WALK_SPEED
	_guide_tw = guide.create_tween()
	walk_tween(_guide_tw, guide, guide.global_position, TONIC_CRATE + Vector3(-1.2, 0, 0.4))
	_guide_tw.tween_callback(func() -> void:
		guide_walking = false
		guide.pose = CharacterVisual.Pose.DRUNK
		_guide_tag.text = tr("GUIDE_ARRIVED"))
	Game.notify(tr("NOTE_GUIDE"))


## Too far behind: he forgets what he was doing and shuffles back to the saloon doors (step 2 starts over).
func lose_guide() -> void:
	guide_walking = false
	_guide_tw.kill()
	Game.notify(tr("NOTE_GUIDE_LOST"))
	var g := guide
	guide = null # sync_tonic spawns a fresh one at the doors
	_guide_tag.text = tr("GUIDE_LOST")
	g.pose = CharacterVisual.Pose.STAND
	get_tree().create_timer(2.5).timeout.connect(g.queue_free)


## E on the crate: the flasks and the letter, then the doctor himself and his offer.
func inspect_crate() -> void:
	Game.tonic_found()
	sync_tonic()
	world.ui.open_tonic(self)


## The player's answer (GameUI.open_tonic). Sabotage needs a sarsaparilla in hand (painted green).
func tonic_choice(path: String) -> bool:
	if path == "sabotage" and world.player.held != "sarsaparilla":
		return false
	if not Game.tonic_choice(path):
		return false
	var q := quack
	quack = null
	sync_tonic()
	if q == null:
		return true
	match path:
		"accept":
			_label3d(tr("QUACK_DEAL"), q, 2.7)
			_leave_east(q, 3.0)
		"denounce":
			chase(q)
		"sabotage":
			world.player.set_held("")
			Game.sfx("success")
			for c: Node in world.customers.get_children():
				if c is Customer:
					c.cure()
			_label3d(tr("QUACK_RUINED"), q, 2.7)
			q.pose = CharacterVisual.Pose.STAND
			get_tree().create_timer(4.0).timeout.connect(q.queue_free) # he reports to the sink (Staff "dishwasher")
	return true


func _leave_east(v: CharacterVisual, delay: float) -> void:
	var tw := v.create_tween()
	tw.tween_interval(delay)
	tw.tween_callback(func() -> void:
		_face(v, v.global_position + Vector3(10, 0, 0))
		v.pose = CharacterVisual.Pose.WALK
		v.walk_speed = WALK_SPEED)
	tw.tween_property(v, "global_position", v.global_position + Vector3(14, 0, 0), 14.0 / WALK_SPEED)
	tw.tween_callback(v.queue_free)


## Refused and denounced: the doctor flees on one foot around the stable (~20 s), Amos strolls behind
## him with his food excuse, then the arrest.
func chase(q: CharacterVisual) -> void:
	var hops: Array[Vector3] = []
	var from := q.global_position
	var i := 0
	while hops.size() < 28:
		var to: Vector3 = CHASE_LOOP[i % CHASE_LOOP.size()]
		var n := maxi(1, roundi(from.distance_to(to) / 1.4))
		for k in n:
			hops.append(from.lerp(to, float(k + 1) / n))
		from = to
		i += 1
	hops.resize(28)
	var qtag := _label3d(tr("QUACK_HOP"), q, 2.7)
	q.pose = CharacterVisual.Pose.RUN
	q.walk_speed = 1.5
	var tw := q.create_tween()
	var a := q.global_position
	for b: Vector3 in hops:
		tw.tween_callback(_face.bind(q, b))
		tw.tween_method(_hop.bind(q, a, b), 0.0, 1.0, CHASE_HOP)
		a = b
	var amos := CharacterVisual.make("sheriff", int(Residents.get_data("amos").seed))
	world.add_child(amos)
	amos.global_position = TONIC_CRATE + Vector3(-2.5, 0, -1.0)
	amos.pose = CharacterVisual.Pose.WALK
	amos.walk_speed = 2.0
	var atag := _label3d(Game.amos_excuse(), amos, 2.4)
	var at := amos.create_tween()
	at.tween_interval(1.5)
	for b: Vector3 in hops.slice(0, hops.size() - 1):
		at.tween_callback(_face.bind(amos, b))
		at.tween_property(amos, "global_position", b, CHASE_HOP)
	tw.tween_callback(func() -> void:
		q.pose = CharacterVisual.Pose.STAND
		qtag.text = tr("QUACK_TIRED"))
	at.tween_callback(func() -> void:
		_face(amos, q.global_position)
		amos.pose = CharacterVisual.Pose.TALK
		atag.text = tr("TONIC_ARRESTED")
		qtag.text = ""
		Game.notify(tr("NOTE_TONIC_ARRESTED"))
		Game.sfx("success"))
	at.tween_interval(5.0)
	at.tween_callback(func() -> void:
		q.queue_free()
		amos.queue_free())


static func _hop(t: float, v: Node3D, a: Vector3, b: Vector3) -> void:
	v.global_position = a.lerp(b, t) + Vector3(0, absf(sin(t * PI)) * 0.45, 0)


# ------------------------------------------------------------------ Ezra's bailiff
## While a payment is late the first SEIZED_TABLES tables carry a SEIZED label (customers refuse them).
func sync_seized() -> void:
	var on := Story.seized(Game.story.payments)
	if on and not is_instance_valid(_seizure_notice):
		var paper := QuadMesh.new()
		paper.size = Vector2(0.54, 0.70)
		var notice := MeshInstance3D.new()
		notice.mesh = paper
		notice.material_override = Visuals.material(Color("d4b68c"))
		notice.position = Vector3(-3.25, 2.12, -15.80)
		notice.rotation.z = -0.07
		world.add_child(notice)
		var title := world._label(tr("SEIZED"), 48, Color("702e23"), notice, Vector3(0, 0.15, 0.004))
		title.pixel_size = 0.0032
		title.outline_size = 0
		var signature := world._label("Ezra", 28, Color("432b26"), notice, Vector3(0.14, -0.18, 0.004))
		signature.pixel_size = 0.0028
		signature.outline_size = 0
		_seizure_notice = notice
	if is_instance_valid(_seizure_notice):
		_seizure_notice.visible = on
	for i in world.tables.size():
		var t: SaloonTable = world.tables[i]
		var want := on and i < Story.SEIZED_TABLES
		if t.seized != want:
			t.set_seized(want)


func sync_floor_repairs() -> void:
	var repaired := int(Game.story.tornado_day) > 0
	if repaired and not is_instance_valid(_floor_repairs):
		_floor_repairs = Node3D.new()
		world.add_child(_floor_repairs)
		var wood := Visuals.textured("wood_medium", Color("aa7c52"), 0.5)
		for i in 4:
			var plank := world._box(Vector3(0.16, 0.006, 0.71 + i * 0.14),
				Vector3(-2.70 + i * 0.165, 0.006, -2.05 + (i % 2) * 0.13), wood)
			plank.reparent(_floor_repairs)
	if is_instance_valid(_floor_repairs):
		_floor_repairs.visible = repaired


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
	Inspection.attach_talk(self, inspector) # talk to him: his checklist
	Game.notify(tr("NOTE_INSPECTOR") % int(Story.INSPECTION_TIME))
	Game.sfx("shop_bell")


func _end_inspection() -> void:
	inspect_left = -1.0
	var rep := Inspection.report(world) # the real saloon: tables, mugs, floor stains, litter, broken furniture
	Game.set_story_flag("inspection")
	var guy := inspector
	if rep.passed:
		Game.change_reputation(Story.INSPECTION_REP)
		Game.notify(tr("NOTE_INSPECT_OK"))
		Game.sfx("success")
		_tag.text = tr("INSPECT_OK_TAG")
		_leave(guy, 2.0)
		return
	Game.change_reputation(-Story.INSPECTION_REP)
	Game.notify(tr("NOTE_INSPECT_FAIL"))
	if not rep.issues.is_empty():
		Game.notify_minor(tr("NOTE_INSPECT_SCORE") % [int(rep.score), Story.INSPECT_PASS, Inspection.issue_text(rep.issues[0])])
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
		world._wall_picture("ui/illustrations/saloon_night.png", PHOTO_WALL, PI / 2, Vector2(0.9, 0.6), true, -0.10)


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
	Visuals.fade_at_distance(l, 12.0, 2.0)
	l.position.y = height
	parent.add_child(l)
	return l


static func tr_static(k: String) -> String:
	return TranslationServer.translate(k)


# ------------------------------------------------------------------ slice 7: the Nation, Vandermolen, sabotages, election
var delegation: Delegation
var vander: Vandermolen
var sabotage: Sabotage
var _polling: Node3D
var fair: Fair ## slice 8: the Great Fair dressing and its runaway-train finale
var marks: EndingMarks ## slice 8: what the ending changed in town, for good
var _ending_open := false


func _act4_morning() -> void:
	for n: Variant in [delegation, vander, sabotage]:
		if is_instance_valid(n):
			n.queue_free()
	delegation = null
	vander = null
	sabotage = null


## Starts today's slice-7 scene once (Delegation, Vandermolen, Sabotage) and keeps the polling-station sign up on election day.
func sync_act4() -> void:
	var idle: bool = not world.ui.is_modal_open() and not Game.build_active and not world.get_children().any(func(n: Node) -> bool: return n is Cutscene)
	var day_on := Game.phase == Game.Phase.PREP or Game.phase == Game.Phase.OPEN
	if delegation == null and idle and day_on and not Game.story_flag("delegation_%d" % Game.day) \
			and (Game.event == "delegation" or Game.event == "nation_market"):
		start_delegation(Game.event == "nation_market", true)
	if vander == null and idle and day_on and Game.event == "vandermolen" and not Story.vander_met(Game.story):
		start_vandermolen(true)
	if sabotage == null and day_on and Game.sabotage_active():
		start_sabotage()
	var polls := Game.event == "election"
	if polls and _polling == null:
		_polling = Node3D.new()
		_polling.name = "PollingStation"
		world.add_child(_polling)
		_polling.global_position = Town.at(Vector3(2.2, 0, 3.4)) # by the saloon doors
		var box: Node3D = load("res://assets/models/crate_v2.glb").instantiate()
		box.scale = Vector3.ONE * 0.6
		_polling.add_child(box)
		var t := _label3d(tr("POLLING_TAG"), _polling, 1.6)
		t.modulate = UITheme.GOLD
	elif not polls and _polling:
		_polling.queue_free()
		_polling = null


func start_delegation(market: bool, cinematic: bool) -> Delegation:
	delegation = Delegation.new()
	delegation.world = world
	delegation.market = market
	world.add_child(delegation)
	delegation.start(cinematic)
	return delegation


func start_vandermolen(cinematic: bool) -> Vandermolen:
	vander = Vandermolen.new()
	vander.world = world
	world.add_child(vander)
	vander.start(cinematic)
	return vander


func start_sabotage() -> Sabotage:
	sabotage = Sabotage.new()
	sabotage.world = world
	world.add_child(sabotage)
	sabotage.start()
	return sabotage


# ------------------------------------------------------------------ slice 8: the Great Fair
## Keeps the Fair dressing (Fair) in the world while Story.fair_event is on, and on the evening of the ending.
var _nav_dirty := false ## the Fair dressing or ending marks changed: the navmesh needs a rebake


func sync_fair() -> void:
	var st := Story.fair_event(Game.day, Game.story)
	if st == "" and Game.story.ending != "" and int(Game.story.ending_day) == Game.day:
		st = "after"
	if fair and (st == "" or (fair.stage != st and not fair.busy and st != "after")):
		fair.get_parent().remove_child(fair) # out of the region now, so the rebake below no longer sees it
		fair.queue_free()
		fair = null
		_nav_dirty = true
	var ending := String(Game.story.ending)
	if marks and marks.ending != ending:
		marks.get_parent().remove_child(marks)
		marks.queue_free()
		marks = null
		_nav_dirty = true
	if marks == null and ending != "" and not (fair and fair.busy):
		marks = EndingMarks.new(world, ending)
		world.level.add_child(marks) # under the navigation region: its plinths and statues are baked as obstacles
		_nav_dirty = true
	if fair == null and st != "":
		Game.fair_goal = Story.fair_target(world.seat_count())
		fair = Fair.new(world, st)
		fair.finished.connect(_on_fair_train)
		world.level.add_child(fair) # stalls, poles and podium become navmesh obstacles (LOT 5)
		_nav_dirty = true
	if _nav_dirty and not (fair and fair.busy): # one rebake once the dressing changed (never during the finale)
		_nav_dirty = false
		world.rebake.call_deferred()


## Last call on the Fair evening: Vandermolen's last trick, the Governor's train runs wild (Fair.start_finale).
func start_fair_finale() -> void:
	sync_fair()
	if fair and Game.story.ending == "":
		fair.start_finale()


## Debug / capture: the switch thrown (true) or missed (false) right away.
func fair_done(switched: bool) -> void:
	if fair:
		fair.decide(switched)


func _on_fair_train(switched: bool) -> void:
	Game.notify(tr("NOTE_FAIR_SWITCHED" if switched else "NOTE_FAIR_CRASH"))
	if world.ui == null:
		Game.fair_end(switched)
		fair.release()
		return
	_ending_open = true
	world.ui.open_confrontation(Game.endings_open(), func(choice: String) -> void:
		var id := Game.fair_end(switched, choice)
		world.ui.open_ending(id, func() -> void:
			_ending_open = false
			Game.notify(tr("NOTE_FREE_PLAY"))
			if fair:
				fair.release()))


## The day may not end while the finale or its ending screen is on (SaloonWorld waits before finish_day).
func holds_day_end() -> bool:
	return (fair != null and fair.busy) or _ending_open
