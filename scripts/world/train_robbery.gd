class_name TrainRobbery
extends Node
## The train robbery (GDD 4.4), started by StoryDirector while the robbery-day train stands at the platform (the 15:30,
## any train with --force-event=train_robbery). 4-6 "ladies" wait on the platform; 2-3 are Mortimer's men under a veil.
## Each has one tell (Story.passenger_caption / passenger_answer): talk to them (GameUI.open_passenger), then
## "You're no lady!". Every fake unmasked before Story.TRAIN_TIME runs out = the safe opens (Game.train_robbery_won).
## Otherwise they board and steal the locomotive (Game.train_robbery_lost). The town clock holds meanwhile.

static var PLATFORM := Town.at(Vector3(-13.0, 0, 34.6)) ## west end of the platform (behind the station); passengers spread east
const SPACING := 2.1
const PASTEL := ["d9a3b5", "a8c3d9", "e8d3a2", "b9d4a8", "c9a8dc", "f0c0a0"] ## travelling dresses

var world: SaloonWorld
var passengers: Array[Passenger] = []
var time_left := Story.TRAIN_TIME
var done := false


## One traveller: a lady's look (bonnet, dress), or one of Mortimer's men badly disguised as one.
class Passenger extends Node3D:
	var rob: TrainRobbery
	var data: Dictionary ## Story.train_passengers entry
	var visual: CharacterVisual
	var tag: Label3D
	var out := "" ## "" waiting, "unmasked" (a fake caught), "outraged" (a real lady accused)
	var talked := false

	func display_name() -> String:
		return tr("LADY_NAME_%d" % data.name)

	func prompt(_p: Node) -> String:
		return "" if rob.done or out == "unmasked" else tr("PROMPT_PASSENGER") % display_name()

	func use(_p: Node) -> void:
		if not rob.done and out != "unmasked":
			rob.world.ui.open_passenger(self)


## True when today's robbery train stands at the platform at hour `h`.
static func due(h: float) -> bool:
	var st := Train.state_at(h)
	return st.state == "stopped" and (st.slot == Story.TRAIN_SLOT or Game.forced_event() == "train_robbery")


static func lady_look(i: int, fake: bool, tell: String) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1910 + i * 17 + (500 if fake else 0)
	var look := Archetypes.roll("hotelier", r)
	look.parts = look.parts.filter(func(p: String) -> bool: return not p.begins_with("Apron_") and not p.begins_with("Hat_"))
	look.parts.append("Hat_Bonnet")
	if not look.parts.has("Skirt"):
		look.parts.append("Skirt")
	var dress := Color(PASTEL[i % PASTEL.size()])
	look.colors.pants = dress
	look.colors.shirt = dress.lightened(0.35)
	look.colors.sleeve = look.colors.shirt
	look.colors.hat = dress.darkened(0.15)
	if fake:
		look.scale = 1.1 # a big girl
		if tell == "moustache":
			look.parts.append("Mustache_Handlebar")
	return look


func start() -> void:
	var list := Story.train_passengers(Game.day)
	for i in list.size():
		var p := Passenger.new()
		p.rob = self
		p.data = list[i]
		p.visual = CharacterVisual.new()
		p.visual.apply_look(lady_look(i, p.data.fake, p.data.tell))
		p.add_child(p.visual)
		var it := Interactable.make(Vector3(0.8, 1.8, 0.8), Vector3(0, 0.9, 0))
		it.collision_layer = 8 # interact-only
		it.prompt_fn = p.prompt
		it.interacted.connect(p.use)
		p.add_child(it)
		world.add_child(p)
		p.global_position = PLATFORM + Vector3(SPACING * i, 0, 0.5 * (i % 2))
		p.visual.pose = CharacterVisual.Pose.STAND
		p.tag = StoryDirector._label3d("", p, 2.25 + 0.35 * (i % 2)) # staggered: tags do not overlap
		p.tag.font_size = 30
		_retag(p)
		passengers.append(p)
	Game.clock_hold = true
	Game.sfx("train_whistle", PLATFORM + Vector3(0, 3, 2))
	Game.notify(tr("NOTE_TRAIN_ROB_START") % [list.size(), int(Story.TRAIN_TIME)])


func _retag(p: Passenger) -> void:
	match p.out:
		"unmasked":
			p.tag.text = tr("TRAIN_TAG_UNMASKED")
			p.tag.modulate = Color("ff6a4a")
		"outraged":
			p.tag.text = "%s\n%s" % [p.display_name(), tr("TRAIN_TAG_OUTRAGED")]
			p.tag.modulate = UITheme.MUTED
		_:
			p.tag.text = "%s\n%s" % [p.display_name(), tr(Story.passenger_caption(p.data))]
			p.tag.modulate = UITheme.CREAM


func fakes_left() -> int:
	return passengers.filter(func(p: Passenger) -> bool: return p.data.fake and p.out != "unmasked").size()


## "You're no lady!": a fake drops the veil (Mortimer's red hat underneath); a real lady is outraged.
func accuse(p: Passenger) -> bool:
	if done or p.out != "":
		return false
	var fake := Game.accuse_passenger(p.data.fake)
	if fake:
		p.out = "unmasked"
		var r := RandomNumberGenerator.new()
		r.seed = 1866 + passengers.find(p) * 31
		var look := Archetypes.roll("outlaw", r)
		look.colors.hat = Color("a4452c") # the gang's red hats
		look.parts.append("Skirt") # he keeps the dress
		look.colors.pants = p.visual.look.colors.pants
		p.visual.apply_look(look)
		p.visual.pose = CharacterVisual.Pose.ANGRY
		Game.sfx("whoosh", p.global_position)
		FX.burst(get_tree(), "dust", p.global_position + Vector3(0, 1.2, 0))
		Game.notify(tr("NOTE_TRAIN_UNMASKED") % fakes_left())
	else:
		p.out = "outraged"
		p.visual.pose = CharacterVisual.Pose.ANGRY
		Game.sfx("grumble", p.global_position)
		Game.notify(tr("NOTE_TRAIN_WRONG"))
	_retag(p)
	if fakes_left() == 0:
		_finish(true)
	return fake


func hud_text() -> String:
	if done:
		return ""
	var caught := passengers.filter(func(p: Passenger) -> bool: return p.out == "unmasked").size()
	return tr("TRAIN_HUD") % [caught, caught + fakes_left(), ceili(maxf(time_left, 0.0))]


func _process(delta: float) -> void:
	if done:
		return
	if not Game.ui_blocking: # reading a passenger's answer is free
		time_left -= delta
	if time_left <= 0.0:
		_finish(false)


func _finish(won: bool) -> void:
	done = true
	Game.clock_hold = false
	if won:
		Game.train_robbery_won()
		Game.sfx("success")
		FX.burst(get_tree(), "sparkle", Vector3(Train.STOP_X - 24.8, 1.6, Train.TRACK_Z)) # the goods car's safe
	else:
		Game.train_robbery_lost()
		Game.sfx("train_whistle", PLATFORM + Vector3(0, 3, 2))
	for p: Passenger in passengers:
		if p.out == "" and p.data.fake:
			p.tag.text = tr("TRAIN_TAG_ABOARD")
			p.visual.pose = CharacterVisual.Pose.CHEER
		var tw := p.create_tween()
		tw.tween_interval(3.0)
		if p.out == "unmasked": # caught: they run off west, dress and all
			tw.tween_callback(func() -> void:
				StoryDirector._face(p, p.global_position + Vector3(-10, 0, 0))
				p.visual.pose = CharacterVisual.Pose.RUN)
			tw.tween_property(p, "global_position", p.global_position + Vector3(-22, 0, 0), 5.0)
		else: # everyone else boards
			tw.tween_callback(func() -> void:
				StoryDirector._face(p, p.global_position + Vector3(0, 0, 5))
				p.visual.pose = CharacterVisual.Pose.WALK)
			tw.tween_property(p, "global_position", p.global_position + Vector3(0, 0, 1.6), 1.6)
		tw.tween_callback(p.queue_free)
	get_tree().create_timer(12.0).timeout.connect(queue_free)


func _exit_tree() -> void:
	if not done:
		Game.clock_hold = false
	for p: Passenger in passengers:
		if is_instance_valid(p) and not p.is_queued_for_deletion():
			p.queue_free()
