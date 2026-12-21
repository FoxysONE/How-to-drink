class_name Vandermolen
extends Node
## Horace P. Vandermolen's arrival (Act IV, Story.vander_day), started by StoryDirector on a "vandermolen" day. His private
## golden train waits on a siding behind the station all day; he stands by it in the morning, walks into the saloon when it
## opens, orders "water, without water" and offers Story.VANDER_OFFER $ for everything (GameUI.open_vandermolen). Refuse:
## the sabotages start (Story "sabotage" event); accept: the "Sold!" ending flag (Game.vandermolen_choice). Ignored all day:
## he takes it as a no at last call.

static var SIDING := Vector3(Town.wx(14.0), 0, Train.TRACK_Z + 4.2) ## a private siding north of the main track
static var WAIT_SPOT := Vector3(Town.wx(19.0), 0, Train.TRACK_Z + 4.2) ## in front of his locomotive in the morning
const BAR_SPOT := Vector3(-3.25, 0, -6.0) ## at the counter, customer side (like the Gentleman)
const GOLD := Color("d4a73a")

var world: SaloonWorld
var baron: CharacterVisual
var tag: Label3D
var train: Node3D
var inside := false
var _left := false


## The baron: the banker's archetype in black and gold, white walrus moustache, top hat (distinct seed).
static func look() -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1899
	var lk := Archetypes.roll("banker", r)
	lk.parts = lk.parts.filter(func(p: String) -> bool:
		return not p.begins_with("Hat_") and not p.begins_with("Mustache_") and not p.begins_with("Beard_") and not p.begins_with("Hair_"))
	lk.parts.append_array(["Hat_Top", "Mustache_Walrus", "Hair_Slick"])
	for k: String in ["jacket", "sleeve", "pants", "hat"]:
		lk.colors[k] = Color("17130f")
	lk.colors.vest = GOLD
	lk.colors.accent = GOLD
	lk.colors.hair = Color("e8e4dc")
	lk.colors.beard = lk.colors.hair
	lk.scale = 1.08
	return lk


func start(cinematic: bool) -> void:
	_golden_train()
	baron = CharacterVisual.new()
	baron.apply_look(look())
	world.add_child(baron)
	tag = StoryDirector._label3d(tr("VANDER_NAME"), baron, 2.45)
	tag.modulate = GOLD
	var it := Interactable.make(Vector3(0.8, 1.9, 0.8), Vector3(0, 0.95, 0))
	it.collision_layer = 8 # interact-only
	it.prompt_fn = func(_p: Node) -> String: return "" if _left or Story.vander_met(Game.story) else tr("PROMPT_VANDER")
	it.interacted.connect(func(_p: Node) -> void: world.ui.open_vandermolen(self))
	baron.add_child(it)
	baron.global_position = WAIT_SPOT
	StoryDirector._face(baron, WAIT_SPOT + Vector3(2, 0, -5))
	baron.pose = CharacterVisual.Pose.STAND
	Game.notify(tr("NOTE_VANDER_TRAIN"))
	if Game.phase != Game.Phase.PREP:
		enter(cinematic)


## The private train: the locomotive and one car, painted gold all over, on a siding of its own.
func _golden_train() -> void:
	train = Node3D.new()
	train.name = "GoldenTrain"
	world.add_child(train)
	train.global_position = SIDING
	for c: Array in [["train_loco", 0.0], ["train_car", -10.0]]:
		var m: Node3D = load("res://assets/models/%s.glb" % c[0]).instantiate()
		m.position.x = c[1]
		m.rotation.y = -PI / 2.0
		train.add_child(m)
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, Visuals.material(GOLD if i % 3 != 2 else Color("17130f")))
	var t := StoryDirector._label3d(tr("GOLDEN_TRAIN_TAG"), train, 5.2)
	t.modulate = GOLD
	t.font_size = 34


func _process(_delta: float) -> void:
	if not inside and not _left and Game.phase == Game.Phase.OPEN and not world.ui.is_modal_open() and not Game.build_active \
			and not world.get_children().any(func(n: Node) -> bool: return n is Cutscene):
		enter(true)
	if not _left and Story.vander_met(Game.story):
		leave()


## He walks in, takes the counter and makes his offer.
func enter(cinematic: bool) -> void:
	inside = true
	baron.global_position = BAR_SPOT
	StoryDirector._face(baron, BAR_SPOT + Vector3(-1, 0, 0))
	baron.pose = CharacterVisual.Pose.TALK
	tag.text = "%s\n%s" % [tr("VANDER_NAME"), tr("VANDER_WATER")]
	Game.sfx("shop_bell")
	if not cinematic:
		return
	var cs := Cutscene.new(world)
	world.add_child(cs)
	cs.bars(true, 0.4)
	cs.shot(BAR_SPOT + Vector3(2.6, 1.6, 1.4), BAR_SPOT + Vector3(0, 1.6, 0), 4.0, BAR_SPOT + Vector3(1.8, 1.65, 0.9), BAR_SPOT + Vector3(0, 1.65, 0))
	cs.say(tr("VANDER_LINE_1"))
	await cs.wait(3.0)
	cs.say(tr("VANDER_LINE_2") % Story.VANDER_OFFER)
	await cs.wait(3.6)
	cs.skippable = false
	cs.say("")
	await cs.fade(true, 0.4)
	cs.bars(false, 0.01)
	cs.finish_with_fade()
	await get_tree().create_timer(0.8).timeout
	if is_instance_valid(baron) and not Story.vander_met(Game.story) and not world.ui.is_modal_open():
		world.ui.open_vandermolen(self)


## Answered (or ignored until last call): his parting line, then back to his train.
func leave() -> void:
	_left = true
	var sold := Game.story_flag("vander_sold")
	tag.text = "%s\n%s" % [tr("VANDER_NAME"), tr("VANDER_SOLD_TAG" if sold else "VANDER_REFUSED_TAG")]
	baron.pose = CharacterVisual.Pose.CHEER if sold else CharacterVisual.Pose.ANGRY
	var tw := baron.create_tween()
	tw.tween_interval(4.0)
	tw.tween_callback(func() -> void:
		baron.pose = CharacterVisual.Pose.WALK
		baron.walk_speed = StoryDirector.WALK_SPEED)
	var from := StoryDirector.walk_tween(tw, baron, baron.global_position, world.entry_point()) if inside else baron.global_position
	StoryDirector.walk_tween(tw, baron, from, world.exit_point() if inside else WAIT_SPOT + Vector3(4, 0, 0))
	tw.tween_callback(baron.hide)


func _exit_tree() -> void:
	for n: Node in [baron, train]:
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
