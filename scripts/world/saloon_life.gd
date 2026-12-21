class_name SaloonLife
extends Node
## Small unscripted moments in and around the saloon (owner lot 4): neighbours at a table chatting, a clumsy
## elbow and a glass on the planks, a customer changing seats, two named rivals needling each other, regulars
## remembering what happened (darts records, broken glass, the Fair, a sticky floor), heads turning at a crash,
## at a good dart or a fight, comments on new furniture, a curious townsman coming to peek, residents jumping
## away from a snake. Everything goes through a SituationGate (weights, cooldowns, per-day caps, a global gap)
## so nothing fires constantly; lines come from strings.csv pools without repeats. Reuses the existing pieces:
## Customer.say / Resident.say bubbles, CharacterVisual.glance, TownSim.conversation, Game.add_stain, story flags.
## Built by SaloonWorld._ready (one hook); tests switch it off globally (`enabled`) and drive it by hand.

static var enabled := true

const TICK := 3.0
const WARMUP := 45.0 ## seconds after opening before the first situation
const NEAR := 8.0    ## onlookers' range (m)
## Line pools in strings.csv: LIFE_<POOL>_1..n.
const POOLS := {"CLUMSY": 3, "LAUGH": 3, "SEAT": 3, "CRASH": 4, "NOTICE": 3, "CURIOUS": 3, "FIGHT": 3, "CROWD_GREAT": 3,
	"CROWD_MISS": 3, "SNAKE": 3, "ANIMAL": 3, "STRETCH": 2}
## Two humorous rivalries (Residents.RELATIONS "rival" pairs): their saloon exchanges run as a little serial,
## one round a day, remembered in story flags (rivalry_<pair>_<round>), then they repeat at random.
const RIVALS := {"amos_billy": 3, "ezra_lucas": 3}

var world: SaloonWorld
var gate := SituationGate.new()
var rng := RandomNumberGenerator.new()
var history: Array[String] = [] ## situations fired, newest last (debug, tests)
var crashes_today := 0
var layout_news := false ## furniture changed since the last comment
var curious_news := false
var _t := 0.0
var _now := 0.0 ## own clock (scaled game time)
var _last_mem := ""


static func make(w: SaloonWorld) -> SaloonLife:
	var l := SaloonLife.new()
	l.name = "SaloonLife"
	l.world = w
	w.add_child(l)
	return l


func _ready() -> void:
	add_to_group("saloon_life")
	rng.randomize()
	gate.global_gap = 25.0
	for r: Array in [["chat", 4.0, 45.0, 12], ["rivalry", 2.5, 150.0, 3], ["memory", 2.0, 70.0, 6], ["clumsy", 1.0, 180.0, 2],
			["seat_change", 1.2, 120.0, 3], ["fidget", 2.5, 25.0, 20], ["onlookers", 4.0, 30.0, 8], ["notice", 6.0, 30.0, 4],
			["curious", 3.0, 120.0, 3], ["crash", 1.0, 5.0, 40], ["crowd", 1.0, 6.0, 30], ["snake", 1.0, 15.0, 10], ["animal", 1.0, 90.0, 4]]:
		gate.add(r[0], r[1], r[2], r[3])
	Game.day_ended.connect(func(_r: Dictionary) -> void: new_day())
	Game.layout_changed.connect(func() -> void:
		layout_news = true
		curious_news = true)


func new_day() -> void:
	gate.new_day()
	crashes_today = 0


func _process(delta: float) -> void:
	if not enabled:
		return
	_now += delta
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK
	if _now >= WARMUP:
		step()
	_scan_town()


# ---------------------------------------------------------------- the draw
## Which situations are possible right now (their actors exist), weighted pick through the gate, run it.
func step() -> String:
	var seated := seated_customers()
	var cand: Array = []
	if not chat_pair(seated).is_empty():
		cand.append("chat")
	if not _rivals_present().is_empty():
		cand.append("rivalry")
	if not seated.is_empty():
		cand.append("fidget")
		if not memory_lines().is_empty():
			cand.append("memory")
		if layout_news:
			cand.append("notice")
	if seated.any(func(c: Customer) -> bool: return c.state == Customer.State.CONSUMING):
		cand.append("clumsy")
	if _seat_mover(seated) != null:
		cand.append("seat_change")
	if _rowdy() != null and seated.size() >= 1:
		cand.append("onlookers")
	if curious_news and _stroller(40.0) != null:
		cand.append("curious")
	var kind := gate.pick(_now, cand, rng)
	if kind != "":
		run(kind)
	return kind


func run(kind: String) -> bool:
	var seated := seated_customers()
	var ok := false
	match kind:
		"chat":
			ok = _chat(chat_pair(seated))
		"rivalry":
			ok = _rivalry()
		"memory":
			ok = _memory(seated)
		"clumsy":
			ok = _clumsy(seated)
		"seat_change":
			ok = _seat_change(_seat_mover(seated))
		"fidget":
			ok = _fidget(seated)
		"onlookers":
			ok = _onlookers(_rowdy(), seated)
		"notice":
			ok = _notice(seated)
		"curious":
			ok = _curious()
	if ok:
		gate.fire(kind, _now)
		history.append(kind)
	return ok


func _line(pool: String) -> String:
	return tr(gate.line("LIFE_" + pool, int(POOLS.get(pool, 1)), rng))


# ---------------------------------------------------------------- who is around
func seated_customers() -> Array[Customer]:
	var out: Array[Customer] = []
	if world == null or world.customers == null:
		return out
	for c: Node in world.customers.get_children():
		var cu := c as Customer
		if cu and not cu._moving and not cu.green and cu.table != null and cu.state in [Customer.State.ORDERING, Customer.State.CONSUMING]:
			out.append(cu)
	return out


## Two customers sitting at the same table: [a, b] or [].
func chat_pair(seated: Array[Customer]) -> Array:
	var pairs := []
	for i in seated.size():
		for j in range(i + 1, seated.size()):
			if seated[i].table == seated[j].table:
				pairs.append([seated[i], seated[j]])
	return pairs[rng.randi() % pairs.size()] if not pairs.is_empty() else []


static func name_of(c: Customer) -> String:
	if c.display_name != "":
		return c.display_name.get_slice(" ", 0)
	return TranslationServer.translate(String(c.data.get("name", "CUST_TRAVELER")))


func _rowdy() -> Customer:
	if world == null or world.customers == null:
		return null
	for c: Node in world.customers.get_children():
		if c is Customer and (c as Customer).state == Customer.State.ROWDY:
			return c
	return null


## A point to look at (heads turn toward a Node3D): a short-lived marker.
func _spot(at: Vector3, seconds := 4.0) -> Node3D:
	var m := Marker3D.new()
	world.add_child(m)
	m.global_position = at
	get_tree().create_timer(seconds).timeout.connect(m.queue_free)
	return m


## The head height marker of a customer (for neighbours to look at).
static func head_of(n: Node3D) -> Node3D:
	var h := n.get_node_or_null("LifeHead") as Node3D
	if h == null:
		h = Marker3D.new()
		h.name = "LifeHead"
		h.position.y = 1.2
		n.add_child(h)
	return h


# ---------------------------------------------------------------- situations
## Neighbours at a table turn to each other and trade lines (TownSim.conversation: topic of the day, events,
## the Fair's ending, friends and rivals), bubble after bubble.
func _chat(pair: Array) -> bool:
	if pair.is_empty():
		return false
	var a: Customer = pair[0]
	var b: Customer = pair[1]
	var lines: Array
	if world.sim:
		var aid := String(a.resident.data.id) if a.resident else ""
		var bid := String(b.resident.data.id) if b.resident else ""
		lines = world.sim.conversation(name_of(a), name_of(b), aid, bid).lines
	else:
		lines = [[0, tr("CONVO_GREET_1") % name_of(b)], [1, tr("CONVO_HELLO_1") % name_of(a)]]
	a.visual.glance(head_of(b), lines.size() * 2.6)
	b.visual.glance(head_of(a), lines.size() * 2.6)
	for i in lines.size():
		var who: Customer = a if int(lines[i][0]) == 0 else b
		var text: String = lines[i][1]
		if i == 0:
			who.say(text, 2.5)
			continue
		var ref: WeakRef = weakref(who)
		get_tree().create_timer(i * 2.6).timeout.connect(func() -> void:
			var c := ref.get_ref() as Customer
			if c and not c._moving:
				c.say(text, 2.5))
	return true


## Pairs of rivals (RIVALS) both in the saloon: the next round of their serial; one alone grumbles about the other.
func _rivals_present() -> Array:
	var here := {}
	if world == null or world.customers == null:
		return []
	for c: Node in world.customers.get_children():
		var cu := c as Customer
		if cu and cu.resident and not cu._moving and cu.state in [Customer.State.ORDERING, Customer.State.CONSUMING]:
			here[String(cu.resident.data.id)] = cu
	var out := []
	for pair: String in RIVALS:
		var ids := pair.split("_")
		if here.has(ids[0]) or here.has(ids[1]):
			out.append([pair, here.get(ids[0]), here.get(ids[1])])
	return out


## The next round of a rivalry serial: the first one not yet played (story flag), else a random one.
static func rivalry_round(pair: String, rng_in: RandomNumberGenerator) -> int:
	var n := int(RIVALS.get(pair, 1))
	for i in range(1, n + 1):
		if not Game.story_flag("rivalry_%s_%d" % [pair, i]):
			return i
	return 1 + rng_in.randi() % n


func _rivalry() -> bool:
	var present := _rivals_present()
	if present.is_empty():
		return false
	var p: Array = present[rng.randi() % present.size()]
	var pair: String = p[0]
	var a: Customer = p[1]
	var b: Customer = p[2]
	if a and b:
		var n := rivalry_round(pair, rng)
		Game.set_story_flag("rivalry_%s_%d" % [pair, n])
		var key := "RIVAL_%s_%d" % [pair.to_upper(), n]
		a.visual.glance(head_of(b), 6.0)
		b.visual.glance(head_of(a), 6.0)
		a.say(tr(key + "_A"), 2.8)
		var ra: WeakRef = weakref(a)
		var rb: WeakRef = weakref(b)
		get_tree().create_timer(2.8).timeout.connect(func() -> void:
			var cb := rb.get_ref() as Customer
			if cb:
				cb.say(tr(key + "_B"), 2.8)
				cb.react("emote_anger"))
		get_tree().create_timer(5.6).timeout.connect(func() -> void:
			var ca := ra.get_ref() as Customer
			if ca:
				ca.react("emote_anger"))
		return true
	var alone: Customer = a if a else b
	var ids := pair.split("_")
	var other := ids[1] if a else ids[0]
	alone.say(tr("RIVAL_ABSENT_%s" % ("A" if a else "B") + "_" + pair.to_upper()) % String(Residents.get_data(other).get("name", "")).get_slice(" ", 0), 3.2)
	return true


## What the regulars remember: records, broken glass today, the Fair's end, a fight, the floor, the card room.
func memory_lines() -> Array[String]:
	var out: Array[String] = []
	var best := int(Game.minigame_best.get("darts", 0))
	if best > 0:
		out.append(tr("LIFE_MEM_DARTS") % best)
	if Game.story_flag("darts_beat_lefty"):
		out.append(tr("LIFE_MEM_LEFTY"))
	if crashes_today > 0:
		out.append(tr("LIFE_MEM_CRASH"))
	if Game.cleanliness() < 0.6:
		out.append(tr("LIFE_MEM_DIRTY"))
	if int(Game.stats.get("incidents", 0)) > 0:
		out.append(tr("LIFE_MEM_FIGHT"))
	if Game.story_flag("cards_all"):
		out.append(tr("LIFE_MEM_CARDS"))
	for k: String in ["CONVO_EVENT_%s_A" % Game.event.to_upper() if Game.event != "" else "",
			"CONVO_ENDING_%s_A" % String(Game.story.ending).to_upper() if String(Game.story.ending) != "" else ""]:
		if k != "" and tr(k) != k:
			out.append(tr(k))
	return out


func _memory(seated: Array[Customer]) -> bool:
	var pool := memory_lines()
	if pool.size() > 1:
		pool.erase(_last_mem)
	if pool.is_empty() or seated.is_empty():
		return false
	_last_mem = pool[rng.randi() % pool.size()]
	seated[rng.randi() % seated.size()].say(_last_mem, 3.5)
	return true


## An elbow, a glass on the planks: a stain (Game.add_stain, the broom's job), the crash, laughter around.
func _clumsy(seated: Array[Customer]) -> bool:
	var drinking := seated.filter(func(c: Customer) -> bool: return c.state == Customer.State.CONSUMING)
	if drinking.is_empty():
		return false
	var c: Customer = drinking[rng.randi() % drinking.size()]
	var at := c.global_transform * Vector3(0.35, 0.0, -0.25)
	Game.add_stain(at, Stains.SPILL, 0.24)
	Game.sfx("crash", at, -10.0, 1.6)
	FX.burst(get_tree(), "splash", at + Vector3(0, 0.1, 0))
	crashes_today += 1
	c.say(_line("CLUMSY"), 2.8)
	c.visual.glance(_spot(at), 2.0)
	var laugh := _neighbour(c, 4.0)
	if laugh:
		laugh.visual.glance(head_of(c), 3.0)
		var ref: WeakRef = weakref(laugh)
		get_tree().create_timer(1.3).timeout.connect(func() -> void:
			var l := ref.get_ref() as Customer
			if l:
				l.say(_line("LAUGH"), 2.4))
	return true


func _neighbour(c: Customer, within: float) -> Customer:
	var best: Customer = null
	var bd := within
	for o: Customer in seated_customers():
		var d := o.global_position.distance_to(c.global_position)
		if o != c and d < bd:
			bd = d
			best = o
	return best


## A waiting customer (no drink yet, patient, no trouble) who would rather sit at another free table.
func _seat_mover(seated: Array[Customer]) -> Customer:
	for c in seated:
		if c.state == Customer.State.ORDERING and c.patience > 0.6 * c.patience_max and c.trouble_at < 0.0 and not _free_seat(c.table).is_empty():
			return c
	return null


func _free_seat(not_table: SaloonTable) -> Dictionary:
	for t: SaloonTable in world.tables:
		if t == not_table or t.dirty or t.seized or t.broken:
			continue
		for i in t.seats.size():
			if t.seats[i].occupant == null:
				return {"table": t, "index": i}
	return {}


func _seat_change(c: Customer) -> bool:
	if c == null:
		return false
	var s := _free_seat(c.table)
	if s.is_empty():
		return false
	world.release_seat(c)
	var t: SaloonTable = s.table
	t.seats[s.index].occupant = c
	c.table = t
	c.seat = s.index
	c.say(_line("SEAT"), 2.6)
	c.go_to(t.seats[s.index].approach, c._sit, 0.5) # still ORDERING: _sit only sits him down (same order)
	return true


## Small idle business: a seated customer looks around the room, a resident in the street stretches.
func _fidget(seated: Array[Customer]) -> bool:
	if seated.is_empty():
		return false
	var c: Customer = seated[rng.randi() % seated.size()]
	var look := c.global_position + Vector3(rng.randf_range(-4, 4), rng.randf_range(0.8, 2.2), rng.randf_range(-4, 4))
	c.visual.glance(_spot(look, 3.0), 2.5)
	if world.sim and rng.randf() < 0.5:
		for r: Resident in world.sim.residents:
			if not r.at_home and not r._moving and r.activity in ["stroll", "visit"] and r.visual.pose == CharacterVisual.Pose.STAND:
				r.visual.pose = CharacterVisual.Pose.CHEER if rng.randf() < 0.5 else CharacterVisual.Pose.LAUGH
				if rng.randf() < 0.3:
					r.say(_line("STRETCH"), 2.0)
				get_tree().create_timer(1.8).timeout.connect(func() -> void:
					if is_instance_valid(r) and not r._moving and r.activity != "chat":
						r.visual.pose = CharacterVisual.Pose.STAND)
				break
	return true


## A fight: every head in range turns to the rowdy one, someone eggs him on or tuts.
func _onlookers(rowdy: Customer, seated: Array[Customer]) -> bool:
	if rowdy == null:
		return false
	var n := 0
	for c in seated:
		if c != rowdy and c.global_position.distance_to(rowdy.global_position) < NEAR:
			c.visual.glance(head_of(rowdy), 5.0)
			if n == 0:
				c.say(_line("FIGHT"), 2.8)
			n += 1
	return n > 0


## New furniture: the nearest customers turn to look and one says so.
func _notice(seated: Array[Customer]) -> bool:
	layout_news = false
	if seated.is_empty():
		return false
	var p := world.player
	var target: Node3D = p.camera if p else null
	for c in seated.slice(0, 2):
		if target:
			c.visual.glance(target, 3.0)
	seated[rng.randi() % seated.size()].say(_line("NOTICE"), 3.0)
	return true


## A strolling resident comes over to the porch to see what changed in the saloon, says so, then moves on.
func _stroller(within: float) -> Resident:
	if world.sim == null:
		return null
	for r: Resident in world.sim.residents:
		if not r.at_home and not r.get_meta("in_saloon", false) and r.activity == "stroll" and r.global_position.length() < within:
			return r
	return null


func _curious() -> bool:
	curious_news = false
	var r := _stroller(40.0)
	if r == null:
		return false
	var spot := Vector3(rng.randf_range(-2.0, 2.0), 0.0, rng.randf_range(5.0, 5.8))
	return r.go_to(spot, func() -> void:
		r.face_toward(Vector3(0, 0, 0))
		r.visual.pose = CharacterVisual.Pose.STAND
		r.say(_line("CURIOUS"), 3.0)
		r.dwell = rng.randf_range(4.0, 7.0))


# ---------------------------------------------------------------- reactions (called from elsewhere)
## Something broke (ThrownItem.shatter): heads turn, the nearest jump, one says so.
static func noise(tree: SceneTree, at: Vector3) -> void:
	var l := tree.get_first_node_in_group("saloon_life") as SaloonLife
	if l and enabled:
		l.on_noise(at)


func on_noise(at: Vector3) -> int:
	if not gate.allowed("crash", _now, true):
		return 0
	gate.fire("crash", _now, false)
	crashes_today += 1
	var spot := _spot(at, 3.0)
	var who: Array[Node3D] = []
	for c in seated_customers():
		if c.global_position.distance_to(at) < NEAR:
			who.append(c)
	if world.sim:
		for r: Resident in world.sim.residents:
			if not r.at_home and r.visible and r.activity != "chat" and r.global_position.distance_to(at) < NEAR + 2.0:
				who.append(r)
	who.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.global_position.distance_to(at) < y.global_position.distance_to(at))
	for i in who.size():
		var n := who[i]
		var v: CharacterVisual = n.get("visual")
		if v == null:
			continue
		v.glance(spot, 2.5)
		if i < 3: # the closest ones jump
			var tw := v.create_tween()
			tw.tween_property(v, "position:y", 0.14, 0.1).set_ease(Tween.EASE_OUT)
			tw.tween_property(v, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN)
	if not who.is_empty():
		var ref: WeakRef = weakref(who[0])
		var line := _line("CRASH")
		get_tree().create_timer(0.4).timeout.connect(func() -> void:
			var first := ref.get_ref() as Node
			if first:
				first.call("say", line, 2.5))
	history.append("crash")
	return who.size()


## A dart worth watching (Darts): customers in range look at the board, cheer a great one, chuckle at a miss.
static func crowd(tree: SceneTree, at: Vector3, mood: String) -> void:
	var l := tree.get_first_node_in_group("saloon_life") as SaloonLife
	if l and enabled:
		l.on_crowd(at, mood)


func on_crowd(at: Vector3, mood: String) -> int:
	if not gate.allowed("crowd", _now, true):
		return 0
	var watchers: Array[Customer] = []
	for c in seated_customers():
		if c.global_position.distance_to(at) < NEAR + 3.0:
			watchers.append(c)
	if watchers.is_empty():
		return 0
	gate.fire("crowd", _now, false)
	var spot := _spot(at, 3.0)
	for c in watchers:
		c.visual.glance(spot, 2.5)
	var speaker: Customer = watchers[rng.randi() % watchers.size()]
	speaker.say(_line("CROWD_GREAT" if mood == "great" else "CROWD_MISS"), 2.4)
	if mood == "great" and watchers.size() >= 2:
		Game.sfx("cheer", at, -16.0)
	history.append("crowd")
	return watchers.size()


## Residents and the wildlife: a rattler close by sends them off with a yelp; a cow or a dog gets a word.
func _scan_town() -> void:
	if world == null or world.sim == null:
		return
	var snakes := world.get_node_or_null("Snakes")
	var fauna := world.get_node_or_null("Animals")
	for r: Resident in world.sim.residents:
		if r.at_home or not r.visible or r.activity == "chat" or r.running:
			continue
		if float(r.get_meta("life_cd", -1.0e9)) > _now:
			continue
		if snakes:
			for s: Node in snakes.get_children():
				var sn := s as Node3D
				if sn and sn.global_position.distance_to(r.global_position) < 4.0 and gate.allowed("snake", _now, true):
					react_to_snake(r, sn.global_position)
					return
		if fauna and r.activity == "stroll" and gate.allowed("animal", _now, true) and rng.randf() < 0.25:
			for a: Node in fauna.get_children():
				var an := a as Node3D
				if an and an.global_position.distance_to(r.global_position) < 3.5:
					gate.fire("animal", _now, false)
					r.set_meta("life_cd", _now + 90.0)
					r.face_toward(an.global_position)
					r.say(_line("ANIMAL"), 2.5)
					history.append("animal")
					return


func react_to_snake(r: Resident, at: Vector3) -> void:
	gate.fire("snake", _now, false)
	r.set_meta("life_cd", _now + 60.0)
	r.say(_line("SNAKE"), 2.5)
	var away := r.global_position - at
	away.y = 0.0
	away = away.normalized() if away.length() > 0.01 else Vector3.BACK
	r.go_to(r.global_position + away * 4.5, func() -> void:
		r.face_toward(at)
		r.visual.pose = CharacterVisual.Pose.STAND
		r.dwell = 3.0)
	history.append("snake")
