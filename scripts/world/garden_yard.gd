class_name GardenYard
extends Node3D
## The weed garden behind the saloon (owner request 2026-12-15: "beuh et weed, des plantations a l'arriere du
## saloon"). A fenced yard against the back wall, open at both front corners, built once the "garden" upgrade is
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
const SOIL_DRY := Color("8a6448")
const SOIL_WET := Color("4a3022")

var world: SaloonWorld
var built := false
var _beds: Array[Interactable] = []
var _plants: Array = [] ## the plant model on each bed (or null)
var _bundles: Node3D
var _last := ""
var _poll := 0.0


static func build(w: SaloonWorld) -> GardenYard:
	var y := GardenYard.new()
	y.name = "GardenYard"
	y.world = w
	w.add_child(y)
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
	_sync()


func _process(delta: float) -> void:
	if not built:
		return
	_poll -= delta
	if _poll <= 0.0: # the garden changes a few times a minute at most: a cheap look twice a second
		_poll = 0.5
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
	world._inst("fence", Vector3.ZERO, 0.0, body)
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
	r.prompt_fn = func(_p: Player) -> String: return tr("PROMPT_RACK") % [Game.weed_wet, Game.weed]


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
