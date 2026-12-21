class_name BankRobbery
extends Node
## The bank robbery (GDD 4.3), started by StoryDirector on a "bank_robbery" day. SCOUT (morning): the Gentleman drinks
## at the saloon bar over a notebook labelled ROBBERY PLAN; Story.BANK_SLEEP drinks and he dozes off, E reads the plan
## (GameUI.open_notebook), which shows the marked trap spots in front of the bank and the gold bag at the bank counter
## (swap it for flour); Amos is warned at the sheriff's counter (Services). When the saloon opens he leaves; at
## Story.BANK_HOUR he walks out of the bank with the bag and waits on the porch (duel window), then runs: traps = he
## slips, bounces and lands in the trough; flour = he opens the sack mid-street and turns white; nothing = gone with the
## gold. The result goes through Game.bank_robbery_end (Story.bank_outcome).

enum Step { SCOUT, GONE, EXIT, DUEL, RUN, DONE }
const BAR_SPOT := Vector3(-3.25, 0, -6.0) ## at the counter, customer side
static var TRAP_SPOTS := {"banana": Town.at(Vector3(-17.4, 0, 10.4)), "molasses": Town.at(Vector3(-14.4, 0, 9.4))}
static var TROUGH := Town.at(Vector3(-6.5, 0.45, 4.4)) ## the west trough by the saloon
static var FLOUR_STOP := Town.at(Vector3(-23.0, 0, 9.0))
static var FLEE := Town.at(Vector3(-36.0, 0, 8.5))
const EXIT_WAIT := 8.0 ## seconds on the porch: the duel window
const RUN_SPEED := 4.0

var world: SaloonWorld
var gent: Gentleman
var step := Step.SCOUT
var duel_won := false
var outcome := ""
var method := "" ## how he was stopped: "duel", "lasso", "broom" ("" = the preparations alone, or not at all)
var _wait := 0.0
var _say := 0
var _spots := {} ## trap id -> marker node
var _sack: Node3D ## the gold bag at the bank counter (FLOUR once swapped)
var _props: Array[Node] = []


## The Gentleman: Vandermolen's man, the banker's archetype in a black suit, top hat and waxed moustache.
class Gentleman extends Node3D:
	var rob: BankRobbery
	var visual: CharacterVisual
	var tag: Label3D
	var book: Label3D

	func prompt(player: Node) -> String:
		return rob.prompt(player)

	func use(player: Node) -> void:
		rob.use(player)

	## Duel's report (same contract as Customer.resolve_incident).
	func resolve_incident(option: String) -> String:
		rob.duel_over(option == "duel_won")
		if option == "duel_won":
			return tr("BANK_DUEL_WON")
		Game.pay(Customer.DUEL_DOCTOR)
		return tr("INC_DUEL_LOST") % Customer.DUEL_DOCTOR


static func gentleman_look() -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 1890
	var look := Archetypes.roll("banker", r)
	look.parts = look.parts.filter(func(p: String) -> bool:
		return not p.begins_with("Hat_") and not p.begins_with("Mustache_") and not p.begins_with("Beard_"))
	look.parts.append_array(["Hat_Top", "Mustache_Handlebar"])
	for k: String in ["jacket", "sleeve", "pants", "hat"]:
		look.colors[k] = Color("1e1a1c")
	look.colors.vest = Color("6b1f24")
	look.colors.hair = Color("2b2724")
	look.colors.beard = look.colors.hair
	look.colors.accent = Color("c8a24a") # gold watch chain and bowtie
	return look


func start() -> void:
	gent = Gentleman.new()
	gent.rob = self
	gent.visual = CharacterVisual.new()
	gent.visual.apply_look(gentleman_look())
	gent.add_child(gent.visual)
	var it := Interactable.make(Vector3(0.8, 1.8, 0.8), Vector3(0, 0.9, 0))
	it.collision_layer = 8 # interact-only
	it.prompt_fn = gent.prompt
	it.interacted.connect(gent.use)
	gent.add_child(it)
	world.add_child(gent)
	gent.global_position = BAR_SPOT
	StoryDirector._face(gent, BAR_SPOT + Vector3(-1, 0, 0))
	gent.visual.pose = CharacterVisual.Pose.WORK # writing
	gent.tag = StoryDirector._label3d(tr("GENT_NAME"), gent, 2.35)
	gent.tag.modulate = UITheme.GOLD
	gent.book = StoryDirector._label3d(tr("GENT_BOOK"), gent, 1.55)
	gent.book.font_size = 26
	gent.book.modulate = Color("ff6a4a")
	sync_preps()
	if Game.phase != Game.Phase.PREP: # loaded or forced late: he has already left for the bank
		_leave_bar()


func asleep() -> bool:
	return int(Game.story.bank_day) == Game.day and int(Game.story.bank_drinks) >= Story.BANK_SLEEP


func prompt(player: Node) -> String:
	match step:
		Step.SCOUT:
			if asleep():
				return "" if Story.bank_preps(Game.story, Game.day).has("notebook") else tr("PROMPT_GENT_READ")
			if player.held in Game.DRINKS:
				return tr("PROMPT_GENT_SERVE") % [player.held_name(), int(Game.story.bank_drinks) + 1, Story.BANK_SLEEP]
			return tr("PROMPT_GENT_TALK")
		Step.EXIT:
			return tr("PROMPT_GENT_DUEL")
	return ""


func use(player: Node) -> void:
	match step:
		Step.SCOUT:
			if asleep():
				read_notebook()
			elif player.held in Game.DRINKS:
				player.set_held("")
				serve()
			else:
				_say = _say % 3 + 1
				gent.tag.text = "%s\n%s" % [tr("GENT_NAME"), tr("GENT_SAY_%d" % _say)]
		Step.EXIT:
			step = Step.DUEL
			Duel.start(world, gent)


## One more drink: the third one and he sleeps on the counter, notebook open.
func serve() -> int:
	var n := Game.bank_serve()
	Game.sfx("glass_clink", gent.global_position)
	if n >= Story.BANK_SLEEP:
		gent.visual.pose = CharacterVisual.Pose.DRUNK
		gent.visual.rotation.x = 0.35 # slumped over the bar
		gent.tag.text = "%s\n%s" % [tr("GENT_NAME"), tr("GENT_ASLEEP")]
		Game.notify(tr("NOTE_GENT_ASLEEP"))
	else:
		gent.tag.text = "%s\n%s" % [tr("GENT_NAME"), tr("GENT_THANKS_%d" % n)]
	return n


func read_notebook() -> void:
	if Game.bank_prepare("notebook"):
		Game.sfx("paper", gent.global_position)
		gent.book.text = tr("GENT_BOOK_READ")
		sync_preps()
		Game.notify(tr("NOTE_GENT_PLAN"))
	world.ui.open_notebook()


## Plan read: the two marked trap spots in front of the bank and the gold bag at the counter appear.
func sync_preps() -> void:
	var p := Story.bank_preps(Game.story, Game.day)
	if not p.has("notebook") or _sack != null:
		return
	for id: String in TRAP_SPOTS:
		var spot := Node3D.new()
		spot.name = "Trap_" + id
		world.add_child(spot)
		spot.global_position = TRAP_SPOTS[id]
		_props.append(spot)
		var mark := StoryDirector._label3d("X", spot, 0.15)
		mark.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		mark.rotation.x = -PI / 2.0 # painted on the ground
		mark.font_size = 90
		mark.modulate = Color("ff6a4a")
		StoryDirector._label3d(tr("TRAP_TAG_" + id.to_upper()), spot, 1.3).font_size = 30
		var it := Interactable.make(Vector3(1.2, 1.2, 1.2), Vector3(0, 0.6, 0))
		it.collision_layer = 8
		it.prompt_fn = func(_p: Node) -> String:
			return tr("PROMPT_TRAP_" + id.to_upper()) if (step == Step.SCOUT or step == Step.GONE) and not Story.bank_preps(Game.story, Game.day).has(id) else ""
		it.interacted.connect(func(_p: Node) -> void: place_trap(id))
		spot.add_child(it)
		_spots[id] = spot
		if p.has(id):
			_trap_prop(id)
	var bank: Building = world.buildings["bank"]
	_sack = Node3D.new()
	_sack.name = "GoldBag"
	world.add_child(_sack)
	_sack.global_position = bank.to_global(bank.at(1.6, 2.0))
	_props.append(_sack)
	var m: Node3D = load("res://assets/models/sack.glb").instantiate()
	Visuals.texture(m)
	_sack.add_child(m)
	var tag := StoryDirector._label3d("", _sack, 1.1)
	tag.name = "Tag"
	tag.font_size = 30
	var it := Interactable.make(Vector3(1.0, 1.2, 1.0), Vector3(0, 0.6, 0))
	it.collision_layer = 8
	it.prompt_fn = func(_p: Node) -> String:
		return tr("PROMPT_SWAP_FLOUR") if (step == Step.SCOUT or step == Step.GONE) and not Story.bank_preps(Game.story, Game.day).has("flour") else ""
	it.interacted.connect(func(_p: Node) -> void: swap_gold())
	_sack.add_child(it)
	_sack_tag()


func _sack_tag() -> void:
	var flour := Story.bank_preps(Game.story, Game.day).has("flour")
	var tag: Label3D = _sack.get_node("Tag")
	tag.text = tr("SACK_FLOUR" if flour else "SACK_GOLD")
	tag.modulate = UITheme.CREAM if flour else UITheme.GOLD


func place_trap(id: String) -> bool:
	if not Game.bank_prepare(id):
		return false
	_trap_prop(id)
	Game.sfx("thud", TRAP_SPOTS[id])
	Game.notify(tr("NOTE_TRAP_" + id.to_upper()))
	return true


func _trap_prop(id: String) -> void:
	var spot: Node3D = _spots[id]
	if id == "molasses":
		var b: Node3D = load("res://assets/models/barrel.glb").instantiate()
		Visuals.texture(b)
		b.rotation = Vector3(PI / 2.0, 0.4, 0) # on its side, leaking
		b.position.y = 0.35
		spot.add_child(b)
		var puddle := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.9
		c.bottom_radius = 0.9
		c.height = 0.02
		puddle.mesh = c
		puddle.material_override = Visuals.material(Color("3a2414"))
		puddle.position = Vector3(0.6, 0.01, 0)
		spot.add_child(puddle)
	else:
		var peel := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.32, 0.04, 0.12)
		peel.mesh = box
		peel.material_override = Visuals.material(Color("f2d24a"))
		peel.position.y = 0.03
		spot.add_child(peel)


func swap_gold() -> bool:
	if not Game.bank_prepare("flour"):
		return false
	_sack_tag()
	Game.sfx("paper", _sack.global_position)
	Game.notify(tr("NOTE_FLOUR_SWAPPED"))
	return true


func _leave_bar() -> void:
	step = Step.GONE
	gent.visual.rotation.x = 0.0
	gent.visible = false # off to "count the bank's windows"
	gent.book.text = ""


func _process(delta: float) -> void:
	match step:
		Step.SCOUT:
			if Game.phase != Game.Phase.PREP:
				_leave_bar()
		Step.GONE:
			if Game.phase == Game.Phase.OPEN and Game.hour() >= Story.BANK_HOUR:
				walk_out()
		Step.EXIT:
			if not Game.ui_blocking:
				_wait -= delta
				if _wait <= 0.0:
					run()


## 17:00: he walks out of the bank with the bag and lingers on the porch (the duel window).
func walk_out() -> void:
	var bank: Building = world.buildings["bank"]
	step = Step.EXIT
	_wait = EXIT_WAIT
	gent.visible = true
	gent.visual.pose = CharacterVisual.Pose.WALK
	gent.global_position = bank.entrance(true)
	gent.tag.text = "%s\n%s" % [tr("GENT_NAME"), tr("GENT_EXIT")]
	gent.book.text = ""
	var bag: Node3D = load("res://assets/models/sack.glb").instantiate()
	Visuals.texture(bag)
	bag.name = "Bag"
	bag.scale = Vector3.ONE * 0.55
	bag.position = Vector3(0.35, 0.6, 0)
	gent.add_child(bag)
	var tw := gent.create_tween()
	StoryDirector.walk_tween(tw, gent, gent.global_position, bank.entrance(false))
	tw.tween_callback(func() -> void:
		gent.visual.pose = CharacterVisual.Pose.STAND
		StoryDirector._face(gent, gent.global_position + Vector3(0, 0, -3)))
	Game.sfx("door_creak", gent.global_position)
	Game.notify(tr("NOTE_BANK_ROBBING") % int(EXIT_WAIT))


## The duel at the bank exit: he faints (Cornelius comes), or he runs on with the bag. `by`: what floored him
## ("duel", or "broom" for a swing on the porch: no duel, its own result).
func duel_over(won: bool, by := "duel") -> void:
	duel_won = won and by == "duel"
	if not won:
		run()
		return
	gent.visual.pose = CharacterVisual.Pose.STAND
	gent.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).tween_property(gent.visual, "rotation:x", -PI / 2.0, 0.55)
	gent.tag.text = tr("GENT_FAINTED")
	StoryDirector.undertaker_measures(world, [Town.at(Vector3(-27, 0, 12.5))], gent.global_position)
	finish(Story.bank_outcome(Story.bank_preps(Game.story, Game.day), duel_won, "" if by == "duel" else by), by)


## He runs with the bag: the traps and/or the flour decide where it ends.
func run() -> void:
	step = Step.RUN
	var p := Story.bank_preps(Game.story, Game.day)
	var result := Story.bank_outcome(p, duel_won)
	gent.visual.pose = CharacterVisual.Pose.RUN
	gent.visual.walk_speed = RUN_SPEED
	gent.tag.text = tr("GENT_NAME")
	var tw := gent.create_tween()
	var from := gent.global_position
	if result == "traps" or (result == "flour" and Story.bank_outcome(p.filter(func(x: String) -> bool: return x != "flour"), false) == "traps"):
		from = _run_leg(tw, from, TRAP_SPOTS.banana)
		tw.tween_callback(func() -> void:
			gent.tag.text = tr("GENT_SLIP")
			Game.sfx("whoosh", gent.global_position))
		tw.tween_method(StoryDirector._hop.bind(gent, from, TRAP_SPOTS.molasses), 0.0, 1.0, 0.7)
		tw.tween_callback(func() -> void: Game.sfx("thud", gent.global_position))
		tw.tween_method(_arc.bind(TRAP_SPOTS.molasses, TROUGH), 0.0, 1.0, 1.1)
		tw.tween_callback(func() -> void:
			gent.visual.pose = CharacterVisual.Pose.SIT
			gent.tag.text = tr("GENT_SPLASH")
			Game.sfx("thud", TROUGH)
			FX.burst(get_tree(), "splash", TROUGH + Vector3(0, 0.6, 0)))
		if result == "flour":
			tw.tween_callback(_floured)
	elif result == "flour":
		_run_leg(tw, from, FLOUR_STOP)
		tw.tween_callback(func() -> void:
			gent.visual.pose = CharacterVisual.Pose.STAND
			gent.tag.text = tr("GENT_OPENS"))
		tw.tween_interval(1.2)
		tw.tween_callback(_floured)
	else:
		_run_leg(tw, from, FLEE)
		tw.tween_callback(func() -> void: gent.visible = false)
	tw.tween_callback(finish.bind(result))


func _run_leg(tw: Tween, from: Vector3, to: Vector3) -> Vector3:
	tw.tween_callback(StoryDirector._face.bind(gent, to))
	tw.tween_property(gent, "global_position", to, maxf(from.distance_to(to), 0.1) / RUN_SPEED)
	return to


func _arc(t: float, a: Vector3, b: Vector3) -> void:
	gent.global_position = a.lerp(b, t) + Vector3(0, sin(t * PI) * 2.6, 0)
	gent.visual.rotation.x = -TAU * t # head over heels


## The sack was flour: a white cloud, and the Gentleman comes out of it white from hat to boots.
func _floured() -> void:
	var look: Dictionary = gent.visual.look.duplicate(true)
	for k: String in look.colors:
		look.colors[k] = Color("f4f1ea")
	gent.visual.apply_look(look)
	gent.visual.rotation.x = 0.0
	gent.tag.text = tr("GENT_GHOST")
	FX.burst(get_tree(), "dust", gent.global_position + Vector3(0, 1.0, 0))
	Game.sfx("whoosh", gent.global_position)


func finish(result: String, by := "") -> void:
	if step == Step.DONE:
		return
	step = Step.DONE
	outcome = result
	method = by
	Game.bank_robbery_end(result, by)
	Game.sfx("success" if result != "nothing" else "grumble")
	var warned: bool = Story.bank_preps(Game.story, Game.day).has("sheriff")
	if by == "lasso": # Amos turns up anyway, for once on time to take the credit
		var amos := CharacterVisual.make("sheriff", int(Residents.get_data("amos").seed))
		world.add_child(amos)
		_props.append(amos)
		amos.global_position = gent.global_position + Vector3(1.6, 0, 1.2) if is_instance_valid(gent) else world.buildings["bank"].entrance(false)
		amos.pose = CharacterVisual.Pose.TALK
		StoryDirector._face(amos, gent.global_position if is_instance_valid(gent) else amos.global_position + Vector3.FORWARD)
		StoryDirector._label3d(tr("AMOS_BANK_LASSO_%d" % (1 + Game.day % 2)), amos, 2.4)
	elif warned: # warned: Amos comes... late, with his food excuse
		var amos := CharacterVisual.make("sheriff", int(Residents.get_data("amos").seed))
		world.add_child(amos)
		_props.append(amos)
		amos.global_position = world.buildings["bank"].entrance(false) + Vector3(2.5, 0, -1.5)
		amos.pose = CharacterVisual.Pose.TALK
		StoryDirector._label3d("%s\n%s" % [Game.amos_excuse(), tr("AMOS_BANK_GONE" if result == "nothing" else "AMOS_BANK_ARREST")], amos, 2.4)
	get_tree().create_timer(14.0).timeout.connect(queue_free)


func _exit_tree() -> void:
	if is_instance_valid(gent):
		gent.queue_free()
	for n in _props:
		if is_instance_valid(n):
			n.queue_free()
