class_name Sabotage
extends Node
## Vandermolen's sabotage of the day (GDD 4.8), started by StoryDirector on a "sabotage" day; the kind is Game.sabotage_kind().
## Each has one simple counter, which ends it through Game.counter_sabotage():
##  - rats: wind-up rats on the saloon floor, customers stand on their chairs and lose patience; E on the town cat.
##  - inspector: a fake inspector demands Story.FAKE_FINE $; ask for his card (GameUI.open_fake_inspector).
##  - brass: an off-key brass band in front of the doors, patience drops; pay Rosalie for a piano duel (the memory game).
##  - leak: a keg leaks in the back room (shelf stock drains, Game.leak_tick); hold Interact on it to plug it.
##  - price_war: the hotel sells beer at 1 $ (fewer customers, Game.event_mult); a special evening (GameUI.open_special_evening).

const RAT_FLOOR := Rect2(-3.0, -12.0, 7.0, 7.0) ## the saloon floor (x, z)
const RATS := 5
static var BAND_SPOT := Town.at(Vector3(0.0, 0, 6.0)) ## in the street, facing the doors
const KEG_SPOT := Vector3(-2.3, 0, -14.9) ## the back room, by the keg rack
const BOARD_SPOT := Vector3(2.6, 0, 3.9) ## the special-evening board by the doors
const STAND_UP := 0.55 ## customers climb on their chairs (rats)

var world: SaloonWorld
var kind := ""
var over := false
var hold := 0.0 ## seconds held on the leaking keg
var holding := false
var _leak_t := 0.0
var _caption_t := 0.0
var _props: Array[Node] = []
var _rats: Array[Node3D] = []
var _band: Array[CharacterVisual] = []
var _fake: CharacterVisual
var _keg_tag: Label3D
var cat: Animal


func start() -> void:
	kind = Game.sabotage_kind()
	match kind:
		"rats":
			for i in RATS:
				var r := _rat(i)
				_rats.append(r)
			_arm_cat()
		"inspector":
			_fake = CharacterVisual.make("merchant", 606)
			world.add_child(_fake)
			_fake.global_position = StoryDirector.INSPECTOR_SPOT
			_fake.pose = CharacterVisual.Pose.TALK
			_props.append(_fake)
			StoryDirector._label3d(tr("FAKE_INSPECTOR_TAG") % Story.FAKE_FINE, _fake, 2.3).modulate = UITheme.CREAM
			_use_on(_fake, func(_p: Node) -> String: return tr("PROMPT_FAKE_INSPECTOR") if not over else "",
				func(_p: Node) -> void: world.ui.open_fake_inspector(self))
		"brass":
			for i in 3:
				var v := CharacterVisual.new()
				v.apply_look(band_look(i))
				world.add_child(v)
				v.global_position = BAND_SPOT + Vector3(-1.2 + 1.2 * i, 0, 0.3 * (i % 2))
				StoryDirector._face(v, Vector3(0, 0, 0))
				v.pose = CharacterVisual.Pose.CHEER
				_band.append(v)
				_props.append(v)
			StoryDirector._label3d(tr("BRASS_TAG"), _band[1], 2.4).name = "Tag"
			_use_on(_band[1], func(_p: Node) -> String: return tr("PROMPT_PIANO_DUEL") % Story.PIANO_DUEL if not over else "",
				func(_p: Node) -> void: world.ui.open_piano_duel())
		"leak":
			var keg: Node3D = load("res://assets/models/barrel_small.glb").instantiate()
			world.add_child(keg)
			keg.global_position = KEG_SPOT
			_props.append(keg)
			var puddle := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(1.2, 0.9)
			puddle.mesh = q
			puddle.material_override = Visuals.material(Color("5a3a1e"))
			puddle.rotation.x = -PI / 2.0
			puddle.position = Vector3(0.4, 0.012, 0.3)
			keg.add_child(puddle)
			_keg_tag = StoryDirector._label3d(tr("LEAK_TAG"), keg, 1.4)
			_keg_tag.modulate = Color("ff6a4a")
			_use_on(keg, func(_p: Node) -> String: return tr("PROMPT_LEAK") % roundi(100.0 * hold / Story.LEAK_HOLD) if not over else "",
				func(_p: Node) -> void: holding = true)
		"price_war":
			var hotel: Building = world.buildings.get("hotel")
			if hotel:
				var banner := Node3D.new()
				world.add_child(banner)
				banner.global_position = hotel.entrance(false) + Vector3(0, 0, 0)
				_props.append(banner)
				var t := StoryDirector._label3d(tr("PRICE_WAR_TAG"), banner, 3.2)
				t.name = "Tag"
				t.modulate = Color("ff6a4a")
			var board: Node3D = load("res://assets/models/menu_board.glb").instantiate()
			world.add_child(board)
			board.global_position = BOARD_SPOT
			_props.append(board)
			StoryDirector._label3d(tr("SPECIAL_BOARD_TAG"), board, 1.9).modulate = UITheme.GOLD
			_use_on(board, func(_p: Node) -> String: return tr("PROMPT_SPECIAL_EVENING") % Story.SPECIAL_EVENING if not over else "",
				func(_p: Node) -> void: world.ui.open_special_evening())


## Vandermolen's brass band: station-clerk caps and jackets, all in his red and gold.
static func band_look(i: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = 640 + i
	var lk := Archetypes.roll("station_clerk", r)
	for k: String in ["jacket", "sleeve", "shirt", "hat"]:
		lk.colors[k] = Color("8e2a2a")
	lk.colors.pants = Color("1e1a1c")
	lk.colors.accent = Color("d4a73a")
	return lk


func _use_on(n: Node3D, prompt: Callable, use: Callable) -> void:
	var it := Interactable.make(Vector3(1.0, 1.8, 1.0), Vector3(0, 0.9, 0))
	it.collision_layer = 8 # interact-only
	it.prompt_fn = prompt
	it.interacted.connect(use)
	n.add_child(it)


## A wind-up rat: the cat model, shrunk and painted tin grey, a key on its back (a sparkle of brass).
func _rat(i: int) -> Node3D:
	var r := Node3D.new()
	r.name = "Rat%d" % i
	world.add_child(r)
	var m: Node3D = load("res://assets/models/cat.glb").instantiate()
	m.scale = Vector3.ONE * 0.4
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			mi.set_surface_override_material(k, Visuals.material(Color("7d8288")))
	r.add_child(m)
	var key := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.02, 0.1, 0.08)
	key.mesh = b
	key.material_override = Visuals.material(Color("c8a24a"))
	key.position = Vector3(0, 0.22, 0.05)
	r.add_child(key)
	r.global_position = _floor_spot()
	_props.append(r)
	return r


func _floor_spot() -> Vector3:
	return Vector3(randf_range(RAT_FLOOR.position.x, RAT_FLOOR.end.x), 0.0, randf_range(RAT_FLOOR.position.y, RAT_FLOOR.end.y))


## The town cat (the one by the saloon) answers E today.
func _arm_cat() -> void:
	var best := INF
	for a: Node in world.find_children("*", "Animal", true, false):
		if a is Animal and a.kind == "cat" and a.global_position.length() < best:
			best = a.global_position.length()
			cat = a
	if cat:
		var tag := StoryDirector._label3d(tr("CAT_TAG"), cat, 1.0)
		tag.font_size = 30
		tag.modulate = UITheme.GOLD
		_props.append(tag)
		_use_on(cat, func(_p: Node) -> String: return tr("PROMPT_CAT") if not over else "", func(_p: Node) -> void: bring_cat())
		_props.append(cat.get_child(-1))


## E on the cat: it trots into the saloon and the rats flee.
func bring_cat() -> bool:
	if over or kind != "rats":
		return false
	if cat:
		cat.area = RAT_FLOOR # it stays to patrol the saloon today
		var tw := cat.create_tween()
		tw.tween_property(cat, "global_position", Vector3(0.5, 0, -6.5), 1.2)
		Game.sfx("cat_meow", cat.global_position)
	return Game.counter_sabotage()


## The fake inspector: pay, or ask for his card (a train ticket, "INSPECTOR" in pencil).
func ask_card() -> bool:
	if over or kind != "inspector":
		return false
	return Game.counter_sabotage()


func pay_fine() -> bool:
	return kind == "inspector" and Game.pay_fake_fine()


## Hold Interact on the keg (test hook: `seconds` of holding).
func plug(seconds: float) -> bool:
	if over or kind != "leak":
		return false
	hold += seconds
	if hold >= Story.LEAK_HOLD:
		Game.sfx("thud", KEG_SPOT)
		return Game.counter_sabotage()
	return false


func _process(delta: float) -> void:
	if over:
		return
	if not Game.sabotage_active():
		_end()
		return
	_caption_t -= delta
	match kind:
		"rats":
			for r: Node3D in _rats:
				var to := r.get_meta("to", r.global_position) as Vector3
				if r.global_position.distance_to(to) < 0.1:
					r.set_meta("to", _floor_spot())
				else:
					r.look_at(to, Vector3.UP, true)
					r.global_position = r.global_position.move_toward(to, delta * 2.2)
			_customers(delta, true)
		"brass":
			_customers(delta, false)
			if _caption_t <= 0.0:
				_caption_t = 1.6
				var t: Label3D = _band[1].get_node("Tag")
				t.text = tr("BRASS_TAG") + "\n" + tr("BRASS_NOTE_%d" % (randi() % 3 + 1))
		"leak":
			if holding:
				var p := world.player
				if Input.is_action_pressed("interact") and p.global_position.distance_to(KEG_SPOT) < 3.0:
					plug(delta)
				else:
					holding = false
			_leak_t += delta
			if _leak_t >= Story.LEAK_EVERY:
				_leak_t = 0.0
				var id := Game.leak_tick()
				if id != "":
					FX.float_text(get_tree(), "-1 " + tr(Game.DRINKS[id].name), KEG_SPOT + Vector3(0, 1.2, 0), Color("ff6a4a"))


## Rats and the brass band: waiting customers lose patience faster; with the rats they stand on their chairs.
func _customers(delta: float, stand: bool) -> void:
	for c: Node in world.customers.get_children():
		if not c is Customer:
			continue
		if c.state == Customer.State.ORDERING or c.state == Customer.State.WAITING_SEAT:
			c.patience -= delta * Story.SABOTAGE_DRAIN
		var up: bool = stand and c.state == Customer.State.ORDERING
		if up and c.visual.position.y == 0.0:
			c.visual.pose = CharacterVisual.Pose.ANGRY
		elif not up and c.visual.position.y > 0.0 and c.state == Customer.State.ORDERING:
			c.visual.pose = CharacterVisual.Pose.SIT
		c.visual.position.y = STAND_UP if up else 0.0


## Countered (or the fine was paid): everything packs up.
func _end() -> void:
	over = true
	holding = false
	_customers(0.0, false)
	match kind:
		"rats":
			for r: Node3D in _rats:
				var tw := r.create_tween()
				tw.tween_property(r, "global_position", Vector3(r.global_position.x, 0, Town.wz(8.0)), 1.0)
		"inspector":
			if _fake:
				_fake.pose = CharacterVisual.Pose.RUN
				var tw := _fake.create_tween()
				tw.tween_property(_fake, "global_position", Town.at(Vector3(0.6, 0, 9.0)), 2.0)
		"brass":
			for v: CharacterVisual in _band:
				v.pose = CharacterVisual.Pose.WALK
				v.create_tween().tween_property(v, "global_position", v.global_position + Vector3(18, 0, 0), 9.0)
		"leak":
			if _keg_tag:
				_keg_tag.text = tr("LEAK_FIXED_TAG")
				_keg_tag.modulate = UITheme.SAGE
	for n: Node in _props:
		if is_instance_valid(n) and n != cat and not (n is Interactable and n.get_parent() == cat):
			n.create_tween().tween_callback(n.queue_free).set_delay(9.0)
		elif is_instance_valid(n) and n is Interactable:
			n.queue_free() # the cat's E


func _exit_tree() -> void:
	for n: Node in _props:
		if is_instance_valid(n) and not n.is_queued_for_deletion() and n != cat:
			n.queue_free()
