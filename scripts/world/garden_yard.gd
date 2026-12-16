class_name GardenYard
extends Node3D
## The weed garden behind the saloon (owner request 2026-12-15: "beuh et weed, des plantations a l'arriere du
## saloon"). A fenced yard against the back wall, open at both front corners and reached from the hall by the back door
## (SaloonWorld.BACK_DOOR_X), built once the "garden" upgrade is
## bought: up to 12 raised beds (Game.GARDEN_PER_LEVEL a level), three seed sacks (one per strain), the trough and
## its bucket, a drying rack and a rolling table. All state lives in Game (garden, weed_wet, weed): this node only
## shows it and turns E presses into Game calls, so co-op clients see the host's garden.
## Loop: seed packet in hand -> E on an empty bed plants it; bucket in hand -> E waters (once a day); overnight a
## watered plant grows (Game.garden_overnight); E on a ripe plant harvests onto the rack; next morning the weed is
## dry; E at the rolling table rolls a joint into the hand (Smoking "joint": smoke it or sell it to a customer).
## World coordinates (the saloon lot never moves): back wall at z -16.1, the yard from z -18 to -30.3, x +-7.4.

const BEDS := [ # row by row from the saloon: the first upgrade level opens the first row
	Vector3(-4.5, 0, -20.6), Vector3(-1.5, 0, -20.6), Vector3(1.5, 0, -20.6), Vector3(4.5, 0, -20.6),
	Vector3(-4.5, 0, -23.2), Vector3(-1.5, 0, -23.2), Vector3(1.5, 0, -23.2), Vector3(4.5, 0, -23.2),
	Vector3(-4.5, 0, -25.8), Vector3(-1.5, 0, -25.8), Vector3(1.5, 0, -25.8), Vector3(4.5, 0, -25.8)]
const SACKS := {"desert": Vector3(-6.6, 0, -20.4), "cactus": Vector3(-6.6, 0, -21.4), "sheriff": Vector3(-6.6, 0, -22.4)}
const LABELS := {"desert": Color("d9b45a"), "cactus": Color("6e8f4e"), "sheriff": Color("b04a3a")}
const TROUGH := Vector3(6.5, 0, -21.6)
const RACK := Vector3(4.2, 0, -28.6)
const TABLE := Vector3(-4.2, 0, -28.6)
const STAGE_MODEL := {"sprout": "weed_sprout", "young": "weed_young", "ready": "weed_mature", "dead": "weed_wilted"}
const STRAIN_SCALE := {"desert": 1.1, "cactus": 1.3, "sheriff": 1.55} ## the Kush grows tallest
const DOC_SPOT := Vector3(-5.2, 0, -17.4)   ## in the open path along the back wall: reached from the yard, the corner and the back door
const DOC_WAGON := Vector3(-11.6, 0, -21.0)
const AMOS_SPOT := Vector3(0.0, 0, -18.9)    ## in the front path of the yard, sniffing
const VANDER_SPOT := Vector3(2.4, 0, -18.7)
const SOIL_DRY := Color("8a6448")
const SOIL_WET := Color("4a3022")

var world: SaloonWorld
var built := false
var _beds: Array[Interactable] = []
var _plants: Array = [] ## the plant model on each bed (or null)
var _bundles: Node3D
var _last := ""
var _poll := 0.0
var _fences: Array[StaticBody3D] = []
var _corn: MultiMeshInstance3D
var doc: Interactable      ## Doc Hempley, his wagon outside the fence (from Game.DOC_DAY)
var amos: Interactable     ## Sheriff Amos, the morning he searched the yard
var vander: Interactable   ## Mayor Vandermolen while his offer waits (Game.weed_deal "offer")
var _doc_line := 0


static func build(w: SaloonWorld) -> GardenYard:
	var y := GardenYard.new()
	y.name = "GardenYard"
	y.world = w
	w.add_child(y)
	y._people()
	y.refresh()
	Game.upgrades_changed.connect(y.refresh)
	return y


## Builds the yard the first time the garden is open, then shows as many beds as the upgrade level allows.
func refresh() -> void:
	var n := Game.garden_beds()
	if n <= 0:
		return
	if not built:
		_build()
	for i in _beds.size():
		var on := i < n
		_beds[i].visible = on
		_beds[i].collision_layer = 1 | 8 if on else 0
	var hide := Game.upgrade_level("garden_hide")
	for f in _fences: # level 1: the low rail fence becomes a tall stake palisade
		f.get_child(0).visible = hide < 1
		f.get_child(1).visible = hide >= 1
		(f.get_child(2).shape as BoxShape3D).size.y = 2.5 if hide >= 1 else 1.2
		f.get_child(2).position.y = 1.25 if hide >= 1 else 0.6
	_corn.visible = hide >= 2
	_sync()


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0: # the garden changes a few times a minute at most: a cheap look twice a second
		_poll = 0.5
		_show(doc, Game.day >= Game.DOC_DAY)
		_show(amos, Game.amos_day == Game.day and Game.amos_day > 0)
		_show(vander, Game.weed_deal == "offer")
		if built:
			_sync()


## Plants, soil and rack follow Game's state (any change, from this machine or the co-op host).
func _sync() -> void:
	var key := "%s|%d" % [str(Game.garden), Game.weed_wet]
	if key == _last:
		return
	_last = key
	for i in _beds.size():
		var plot := Game.garden_plot(i)
		var st := Game.plot_stage(plot)
		var want := String(STAGE_MODEL.get(st, ""))
		var cur: Node3D = _plants[i]
		if cur == null or String(cur.get_meta("model", "")) != want or String(cur.get_meta("strain", "")) != str(plot.get("s", "")):
			if cur:
				cur.queue_free()
			_plants[i] = null
			if want != "":
				var m: Node3D = world._inst(want, Vector3(0, 0.2, 0), randf() * TAU, _beds[i])
				m.scale = Vector3.ONE * float(STRAIN_SCALE.get(plot.s, 1.0))
				m.set_meta("model", want)
				m.set_meta("strain", str(plot.s))
				_plants[i] = m
		var wet := bool(plot.get("w", false))
		Visuals.tint(_beds[i].get_child(1), {"soil": SOIL_WET if wet else SOIL_DRY})
	_bundles.visible = Game.weed_wet > 0


# ---------------------------------------------------------------- building
func _build() -> void:
	built = true
	_fence()
	for i in BEDS.size():
		_bed(i)
	for s: String in SACKS:
		_sack(s)
	_trough()
	_rack()
	_table()
	_corn_rows()


func _fence() -> void:
	for side: float in [-7.4, 7.4]:
		for k in 6:
			_fence_piece(Vector3(side, 0, -19.26 - k * 2.12), PI / 2)
	for k in 7:
		_fence_piece(Vector3(-6.36 + k * 2.12, 0, -30.3), 0.0)


func _fence_piece(p: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = p
	body.rotation.y = yaw
	add_child(body)
	world._inst("fence", Vector3.ZERO, 0.0, body) # child 0: the low fence
	world._inst("palisade", Vector3.ZERO, 0.0, body).visible = false # child 1: the garden_hide palisade
	_fences.append(body)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.12, 1.2, 0.2)
	cs.shape = box
	cs.position.y = 0.6
	body.add_child(cs)


func _bed(i: int) -> void:
	var bed := Interactable.make(Vector3(1.2, 1.2, 1.2), Vector3(0, 0.6, 0))
	bed.name = "Bed%d" % i
	bed.position = BEDS[i]
	add_child(bed)
	world._inst("garden_bed", Vector3.ZERO, 0.0, bed) # child 1 (child 0 is the collider)
	bed.prompt_fn = func(p: Player) -> String: return bed_prompt(i, p.held)
	bed.interacted.connect(func(p: Player) -> void: use_bed(i, p))
	_beds.append(bed)
	_plants.append(null)


func _sack(strain: String) -> void:
	var sack := Interactable.make(Vector3(0.5, 0.6, 0.5), Vector3(0, 0.3, 0))
	sack.name = "Seeds_" + strain
	sack.collision_layer = 1 | 8
	sack.position = SACKS[strain]
	sack.rotation.y = PI / 2 # the label toward the yard (+x)
	add_child(sack)
	var m := world._inst("seed_sack", Vector3.ZERO, 0.0, sack)
	Visuals.tint(m, {"label": LABELS[strain]})
	sack.prompt_fn = func(p: Player) -> String:
		if not _hands_free(p):
			return tr("PROMPT_HANDS_FULL")
		var s: Dictionary = Game.WEED_STRAINS[strain]
		return tr("PROMPT_BUY_SEED") % [tr(s.name), int(s.seed), int(s.days), int(s.yield)]
	sack.interacted.connect(func(p: Player) -> void:
		if _hands_free(p) and Game.money >= int(Game.WEED_STRAINS[strain].seed) and Game.buy_seed(strain):
			p.set_held("seed_" + strain)
			Game.sfx("coin", sack.global_position, -8.0)
		elif _hands_free(p):
			Game.notify_minor(tr("NOTE_NO_MONEY")))


func _trough() -> void:
	var t := Interactable.make(Vector3(1.6, 0.8, 0.8), Vector3(0, 0.4, 0))
	t.name = "GardenTrough"
	t.collision_layer = 1 | 8
	t.position = TROUGH
	t.rotation.y = PI / 2
	add_child(t)
	world._inst("trough", Vector3.ZERO, 0.0, t)
	world._inst("bucket", Vector3(0.95, 0, 0.1), 0.0, t)
	t.prompt_fn = func(p: Player) -> String:
		if p.held == "water_bucket":
			return tr("PROMPT_PUT_BUCKET")
		return tr("PROMPT_TAKE_BUCKET") if _hands_free(p) else tr("PROMPT_HANDS_FULL")
	t.interacted.connect(func(p: Player) -> void:
		if p.held == "water_bucket":
			p.set_held("")
		elif _hands_free(p):
			p.set_held("water_bucket")
			Game.sfx("pour", t.global_position, -6.0))


func _rack() -> void:
	var r := Interactable.make(Vector3(1.8, 1.8, 0.8), Vector3(0, 0.9, 0))
	r.name = "DryingRack"
	r.collision_layer = 1 | 8
	r.position = RACK
	add_child(r)
	var m := world._inst("drying_rack", Vector3.ZERO, 0.0, r)
	_bundles = m.find_child("Bundles", true, false) as Node3D
	if _bundles == null: # glTF may rename the part: fall back to an empty marker
		_bundles = Node3D.new()
		m.add_child(_bundles)
	r.prompt_fn = func(_p: Player) -> String: return tr("PROMPT_RACK") % [Game.weed_wet, Game.weed, int(Game.smell)]


func _table() -> void:
	var t := Interactable.make(Vector3(1.6, 1.0, 0.8), Vector3(0, 0.5, 0))
	t.name = "RollingTable"
	t.collision_layer = 1 | 8
	t.position = TABLE
	add_child(t)
	world._inst("workbench", Vector3.ZERO, 0.0, t)
	t.prompt_fn = func(p: Player) -> String:
		if Game.weed <= 0:
			return tr("PROMPT_ROLL_NONE")
		return tr("PROMPT_ROLL") % Game.weed if _hands_free(p) else tr("PROMPT_HANDS_FULL")
	t.interacted.connect(func(p: Player) -> void: roll(p))


## Captures and demos: the three levels bought and every stage on show (tests/capture.gd CAPTURE_ONLY=garden).
static func debug_fill(w: SaloonWorld) -> void:
	Game.upgrades["garden"] = 3
	Game.garden = []
	var stages := [["desert", 0], ["desert", 1], ["desert", 2], ["cactus", 0], ["cactus", 2], ["cactus", 3],
		["sheriff", 1], ["sheriff", 2], ["sheriff", 4], ["sheriff", 4], ["cactus", 1], ["desert", 0]]
	for k in stages.size():
		Game.garden.append({"s": stages[k][0], "g": stages[k][1], "w": k % 2 == 0, "dry": 2 if k == 11 else 0})
	Game.weed_wet = 3
	Game.weed = 5
	Game.upgrades_changed.emit()
	if w.garden:
		w.garden.refresh()


## garden_hide level 2: rows of corn along the inside of the fence (sides and back), the beds hidden from the street.
func _corn_rows() -> void:
	var xf: Array[Transform3D] = []
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var spots: Array[Vector3] = []
	for k in 16:
		spots.append(Vector3(-6.85, 0, -19.0 - k * 0.68))
		spots.append(Vector3(6.85, 0, -19.0 - k * 0.68))
	for k in 20:
		spots.append(Vector3(-6.5 + k * 0.68, 0, -29.75))
	for s in spots:
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.15))
		xf.append(Transform3D(b, s + Vector3(r.randf_range(-0.12, 0.12), 0, r.randf_range(-0.12, 0.12))))
	_corn = Visuals.multimesh("corn_stalk", xf)
	_corn.visible = false
	add_child(_corn)


# ---------------------------------------------------------------- people
func _people() -> void:
	var doc_v := CharacterVisual.make("traveler", 1872)
	doc = _npc(doc_v, DOC_SPOT, -PI / 4, "DOC_NAME", func(p: Player) -> void: talk_doc(p))
	world._inst("town_wagon", DOC_WAGON, 0.4, self)
	var amos_v := CharacterVisual.make("sheriff", int(Residents.get_data("amos").seed))
	amos = _npc(amos_v, AMOS_SPOT, 0.0, "AMOS_NAME", func(_p: Player) -> void: talk_amos())
	var v := CharacterVisual.new()
	v.apply_look(Vandermolen.look())
	vander = _npc(v, VANDER_SPOT, 0.0, "VANDER_NAME", func(_p: Player) -> void: talk_vander())
	_show(doc, Game.day >= Game.DOC_DAY)
	_show(amos, false)
	_show(vander, false)


func _npc(v: CharacterVisual, at: Vector3, yaw: float, name_key: String, talk: Callable) -> Interactable:
	var it := Interactable.make(Vector3(0.8, 1.9, 0.8), Vector3(0, 0.95, 0))
	it.position = at
	it.rotation.y = yaw
	add_child(it)
	it.add_child(v)
	it.set_meta("visual", v)
	StoryDirector._label3d(tr(name_key), v, 2.45).no_depth_test = false # no names through the back wall from the hall
	it.prompt_fn = func(_p: Node) -> String: return tr("PROMPT_TALK") % tr(name_key)
	it.interacted.connect(talk)
	return it


static func _show(n: Interactable, on: bool) -> void:
	if n == null or n.visible == on:
		return
	n.visible = on
	n.collision_layer = 1 | 8 if on else 0


func talk_doc(p: Player) -> void:
	var t := TalkView.open(world.ui, doc.get_meta("visual"), tr("DOC_NAME"), tr("DOC_ROLE"), "dialogue", UITheme.SAGE)
	if Game.upgrade_level("garden") <= 0:
		t.lines([tr("DOC_HELLO_1"), tr("DOC_HELLO_2")])
	else:
		t.say(tr("DOC_TIP_%d" % (1 + _doc_line % 5)))
		_doc_line += 1
	var opts := []
	if not Game.doc_gift:
		opts.append({"text": tr("OPT_DOC_GIFT"), "call": func() -> void:
			if _hands_free(p) and Game.take_doc_gift():
				p.set_held("seed_desert")
				world.ui.close_modal()
			else:
				t.say(tr("PROMPT_HANDS_FULL"))})
	opts.append({"text": tr("OPT_DOC_BYE"), "call": world.ui.close_modal, "tone": "ghost"})
	t.set_choices(opts)


func talk_amos() -> void:
	var t := TalkView.open(world.ui, amos.get_meta("visual"), tr("AMOS_NAME"), tr("AMOS_ROLE"), "dialogue", UITheme.AMBER)
	var rep := Game.amos_report
	t.lines([tr("AMOS_GARDEN_1"), tr("AMOS_GARDEN_2") % [int(rep.get("seized", 0)), int(rep.get("fine", Game.AMOS_FINE))]])
	t.set_choices([{"text": tr("OPT_DOC_BYE"), "call": world.ui.close_modal, "tone": "ghost"}])


func talk_vander() -> void:
	var t := TalkView.open(world.ui, vander.get_meta("visual"), tr("VANDER_NAME"), tr("VANDER_WEED_ROLE"), "incident", UITheme.BRICK)
	t.lines([tr("VANDER_WEED_1"), tr("VANDER_WEED_2") % int(Game.VANDER_CUT * 100)])
	t.set_choices([
		{"text": tr("OPT_WEED_PAY") % int(Game.VANDER_CUT * 100), "call": func() -> void:
			Game.weed_answer("paid")
			Game.notify(tr("NOTE_WEED_PAID"))
			world.ui.close_modal()},
		{"text": tr("OPT_WEED_REFUSE"), "tone": "danger", "call": func() -> void:
			Game.weed_answer("refused")
			Game.notify(tr("NOTE_WEED_REFUSED"))
			world.ui.close_modal()},
		{"text": tr("OPT_TONIC_LATER"), "call": world.ui.close_modal, "tone": "ghost"},
	])


# ---------------------------------------------------------------- actions (also used by the tests)
static func _hands_free(p: Player) -> bool:
	return p.held == "" or (Hotbar.has_tool(p.held) and p.held != "tray")


func bed_prompt(i: int, held: String) -> String:
	var plot := Game.garden_plot(i)
	var st := Game.plot_stage(plot)
	if st == "":
		if held.begins_with("seed_"):
			return tr("PROMPT_PLANT") % tr(Game.WEED_STRAINS[held.trim_prefix("seed_")].name)
		return tr("PROMPT_BED_EMPTY")
	var name := tr(Game.WEED_STRAINS[plot.s].name)
	match st:
		"dead": return tr("PROMPT_BED_DEAD") % name
		"ready": return tr("PROMPT_HARVEST") % name
	var day := "%d/%d" % [int(plot.g), int(Game.WEED_STRAINS[plot.s].days)]
	if bool(plot.get("w", false)):
		return tr("PROMPT_BED_WATERED") % [name, day]
	if held == "water_bucket":
		return tr("PROMPT_WATER") % name
	return tr("PROMPT_BED_THIRSTY") % [name, day]


func use_bed(i: int, p: Player) -> void:
	var st := Game.plot_stage(Game.garden_plot(i))
	var at := _beds[i].global_position + Vector3(0, 0.6, 0)
	if st == "" and p.held.begins_with("seed_"):
		if Game.garden_plant(i, p.held.trim_prefix("seed_")):
			p.set_held("")
			Game.sfx("tap_dirt_1", at, -4.0)
			FX.burst(get_tree(), "dust", at)
	elif (st == "sprout" or st == "young") and p.held == "water_bucket":
		if Game.garden_water(i):
			Game.sfx("pour", at, -4.0)
			FX.burst(get_tree(), "splash", at)
			Game.notify_minor(tr("NOTE_WATERED"))
	elif st == "ready":
		var got := Game.garden_harvest(i)
		Game.sfx("whoosh", at, -6.0)
		FX.burst(get_tree(), "sparkle", at)
		Game.notify_minor(tr("NOTE_HARVEST") % got)
	elif st == "dead":
		Game.garden_harvest(i)
		Game.sfx("tap_dirt_1", at, -6.0)
	_last = "" # show it at once, not on the next poll
	_sync()


func roll(p: Player) -> void:
	if Game.weed > 0 and _hands_free(p) and Game.roll_joint():
		p.take_smoke("joint")
		Game.sfx("select_hand", global_position + TABLE, -6.0)
		Game.notify_minor(tr("NOTE_ROLLED"))
