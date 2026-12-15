class_name TownSim
extends Node
## Centralised simulation of the townsfolk. One object plans for everybody: residents follow a
## routine by the hour of the town clock (commute, work in their building, lunch on a bench, chat,
## errands, evening in the saloon, home). Only one resident "thinks" per frame (round robin), idle
## residents run no per-frame code, residents are created when they first appear and are hidden
## (no processing) while at home. Travelers arrive with the train and are not persistent.

static var GATES := {"west": Town.at(Vector3(-26, 0, 7)), "east": Town.at(Vector3(26, 0, 7))}
static var STROLL_AREA := Town.rect(Rect2(-24, 4.6, 48, 6.6)) ## street rectangle (x, z)
const LUNCH := Vector2(12.0, 13.0)
const FAR_ANIM := 45.0 ## beyond this distance (m) from the player animations are paused

var world: SaloonWorld
var residents: Array[Resident] = []
var seats: Array[Dictionary] = [] ## {pos, approach, yaw, occupant}
var rng := RandomNumberGenerator.new()
var hiding := false ## a Monday raid is on: residents stay home (hide_all)

func _init() -> void:
	rng.seed = 4242


func _exit_tree() -> void:
	# Resident nodes become world children only when they first appear.
	# Until then the scheduler is their sole owner.
	for resident: Resident in residents:
		if is_instance_valid(resident) and resident.get_parent() == null:
			resident.free()
	residents.clear()


var _i := 0
var _door_t := 0.0
var _signs := {}     ## kind -> Label3D
var _blockers := {}  ## kind -> CollisionShape3D
var _visitors := 0
var _chat_lines := 14
var _train_hour := -10.0 ## clock hour of the last train arrival (conversation topic for an hour)
const CONVO_PAIRS := 3 ## question/answer pairs per topic in strings.csv (CONVO_<TOPIC>_<n>_A/_B)
var lock_doors := true ## closed shops block their doorway (tests switch this off)


func setup(w: SaloonWorld) -> void:
	world = w
	for d: Dictionary in Residents.ROSTER:
		var r := Resident.new()
		r.setup(d, self)
		r.name = "R_" + d.id
		residents.append(r)
	for kind: String in world.buildings:
		_add_door_fixtures(kind, world.buildings[kind])
	Game.phase_changed.connect(_on_phase)
	Game.train_arrived.connect(_on_train)
	_refresh_doors()


# ---------------------------------------------------------------- doors and hours
func _add_door_fixtures(kind: String, b: Building) -> void:
	var l := Label3D.new()
	l.font = load("res://assets/fonts/Rye-Regular.ttf")
	l.font_size = 40
	l.pixel_size = 0.004
	l.outline_size = 10
	l.outline_modulate = Color("2b2724")
	l.position = Vector3(b.door_x + 1.35, 1.55, b.door_z - 0.12)
	l.rotation.y = PI
	b.add_child(l)
	_signs[kind] = l
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var w: float = b.info.door.x1 - b.info.door.x0
	box.size = Vector3(w, 2.4, 0.3)
	cs.shape = box
	cs.position = Vector3(b.door_x, b.interior.position.y + 1.2, b.door_z + 0.4)
	body.add_child(cs)
	b.add_child(body)
	_blockers[kind] = cs
	var knock := Interactable.make(Vector3(w, 2.2, 0.5), Vector3(0, 1.1, 0)) # explains a locked door instead of a silent wall
	knock.position = Vector3(b.door_x, b.interior.position.y, b.door_z + 0.75)
	knock.collision_layer = 8
	b.add_child(knock)
	knock.prompt_fn = func(_p: Player) -> String:
		return "" if is_open(kind) or not lock_doors else tr("PROMPT_DOOR_CLOSED") % hours_text(kind)
	knock.interacted.connect(func(_p: Player) -> void:
		if not is_open(kind):
			Game.sfx("thud", knock.global_position, -4.0))


func _refresh_doors() -> void:
	var h := Game.hour()
	for kind: String in _signs:
		var b: Building = world.buildings[kind]
		var open := b.is_open(h)
		var l: Label3D = _signs[kind]
		l.text = tr("SIGN_OPEN") if open else tr("SIGN_CLOSED")
		l.modulate = Color("8fa37e") if open else Color("e8735a")
		(_blockers[kind] as CollisionShape3D).set_deferred("disabled", open or not lock_doors)


func set_doors_locked(on: bool) -> void:
	lock_doors = on
	_refresh_doors()


func is_open(kind: String) -> bool:
	return world.buildings.has(kind) and world.buildings[kind].is_open(Game.hour())


func hours_text(kind: String) -> String:
	var b: Building = world.buildings[kind]
	return "%02d:00 - %02d:00" % [b.hours.x, b.hours.y % 24]


func _on_phase(phase: int) -> void:
	if phase == Game.Phase.PREP: # new morning: everybody starts at home
		Game.rosalie_playing = false
		for r in residents:
			_send_home_now(r)
		_refresh_doors()


## Monday raid (Raid): everybody in the street runs home and stays there until `on` is false.
func hide_all(on: bool) -> void:
	hiding = on
	for r in residents:
		r.running = on
		r.block = -1 # replan once it is over
		if on and not r.at_home and not r.get_meta("in_saloon", false):
			_release_seat(r)
			r.activity = "home"
			_go_home(r)


## Keeps resident `id` at home (off the street, no routine) while `on`: Ezra sits in his tub after the tornado.
func keep_home(id: String, on: bool) -> void:
	for r in residents:
		if String(r.data.id) == id:
			if on and not r.get_meta("kept", false):
				_send_home_now(r)
			r.set_meta("kept", on)
			r.set_meta("start", INF if on else 0.0) # _think waits for "start"


func _send_home_now(r: Resident) -> void:
	_release_seat(r)
	r.stop()
	r.block = -1
	r.set_hidden_at_home(true)
	r.set_meta("in_saloon", false)


# ---------------------------------------------------------------- main loop
func _process(delta: float) -> void:
	_door_t -= delta
	if _door_t <= 0.0:
		_door_t = 0.5
		_refresh_doors()
	if residents.is_empty():
		return
	_i = (_i + 1) % residents.size()
	_think(residents[_i], residents.size())
	_lod()


var _lod_i := 0

func _lod() -> void: # one resident per frame: pause far animations
	_lod_i = (_lod_i + 1) % residents.size()
	var r := residents[_lod_i]
	if r.at_home or r.visual == null or r.visual.anim == null or world.player == null:
		return
	r.visual.anim.active = r.global_position.distance_to(world.player.global_position) < FAR_ANIM


func _think(r: Resident, n: int) -> void:
	if hiding or r.get_meta("in_saloon", false) or r.activity == "chat":
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now < float(r.get_meta("start", 0.0)):
		return
	var dt := now - float(r.get_meta("t", now))
	r.set_meta("t", now)
	r.dwell -= dt
	var h := Game.hour()
	var blk := int(h)
	if blk != r.block:
		r.block = blk
		_plan(r, h)
	elif r.dwell <= 0.0 and not r.at_home and not r._moving:
		_next_local(r, h)
	elif r.activity == "stroll" and not r.at_home and r.data.sociable > 0.4 and r.get_meta("chat_cd", 0.0) < now:
		_try_chat(r, now)


# ---------------------------------------------------------------- planning
func _plan(r: Resident, h: float) -> void:
	var d := r.data
	var act := "stroll"
	var job: String = d.job
	var sociable: float = d.sociable
	if job != "":
		var s: float = d.shift[0]
		var e: float = d.shift[1]
		if h >= s - 2.0 and h < e:
			act = "lunch" if (h >= LUNCH.x and h < LUNCH.y and sociable > 0.55 and job != "hotel") else "work"
		elif h >= e and h < 22.5:
			act = "saloon" if d.drinker and h >= 17.5 else "stroll"
		else:
			act = "home"
	else:
		var pick := int(d.seed + int(h) * 7) % 3
		if h < 6.5 or h >= 22.5: act = "home"
		elif h < 9.0: act = "stroll"
		elif h < 12.0: act = "visit" if pick != 0 else "stroll"
		elif h < 14.0: act = "lunch" if pick != 2 else "stroll"
		elif h < 17.0: act = "visit" if pick == 1 else "stroll"
		else: act = "saloon" if d.drinker else ("stroll" if pick else "visit")
	if Game.day < int(d.get("arrives", 0)): # not in town yet
		act = "home"
	if d.get("visitor", false):
		act = _visitor_plan(r, h)
	if act == "saloon" and r.activity == "piano" and plays_piano():
		return # still playing: the hour changes, the tune goes on
	if act == r.activity and (act == "home" or (act == "work" and not r.at_home)):
		return # same long activity: stay put (a worker hidden at home still has to come back)
	_release_seat(r)
	r.stop()
	if r.activity == "piano":
		Game.rosalie_playing = false
	r.activity = act
	r.dwell = 0.0
	if r.at_home:
		if act == "home":
			return
		_appear(r)
	_next_local(r, h)


func _visitor_plan(r: Resident, h: float) -> String:
	if h >= float(r.data.leave_at) or h >= 22.5:
		return "leave"
	if h >= 17.0 and r.data.drinker:
		return "saloon"
	return ["visit", "stroll", "lunch", "visit"][int(h * 3 + r.data.seed) % 4]


func _appear(r: Resident) -> void:
	if r.get_parent() == null:
		world.add_child(r)
	var home: String = r.data.home
	if r.visitor:
		var st: Building = world.buildings["station"]
		r.appear_at(st.entrance(true))
	elif home == "hotel":
		r.appear_at(world.buildings["hotel"].entrance(true))
	elif GATES.has(home):
		r.appear_at(GATES[home] + Vector3(rng.randf_range(-1, 1), 0.05, rng.randf_range(-1, 1)))
	r.visual.pose = CharacterVisual.Pose.STAND
	r.set_meta("t", Time.get_ticks_msec() / 1000.0)


## One step of the current activity (called again whenever the previous local action ends).
func _next_local(r: Resident, h: float) -> void:
	_release_seat(r)
	match r.activity:
		"home": _go_home(r)
		"work": _go_work(r)
		"lunch": _go_sit(r)
		"stroll": _go_stroll(r)
		"visit": _go_visit(r, h)
		"saloon": _go_saloon(r)
		"leave": _go_leave(r)


func _fail(r: Resident) -> void: # unreachable destination: wait and try something else soon
	r.dwell = 3.0
	if r.activity != "stroll" and r.activity != "home":
		r.activity = "stroll"


func _go_home(r: Resident) -> void:
	var home: String = r.data.home
	if home == "hotel" or r.visitor:
		var b: Building = world.buildings["station" if r.visitor else "hotel"]
		if not r.go_to(b.entrance(false), func() -> void: r.go_to(b.entrance(true), func() -> void: _vanish(r))):
			_vanish(r)
		return
	if not r.go_to(GATES[home], func() -> void: _vanish(r), 1.0):
		_vanish(r)


func _vanish(r: Resident) -> void:
	_release_seat(r)
	r.stop()
	if r.visitor:
		residents.erase(r)
		r.queue_free()
		return
	r.activity = "home"
	r.set_hidden_at_home(true)


func _go_leave(r: Resident) -> void:
	r.activity = "home"
	_go_home(r)


func _go_work(r: Resident) -> void:
	var post: String = r.data.get("post", "")
	var b: Building = world.buildings.get(post if post != "" else r.data.job)
	if b == null:
		_go_stroll(r)
		return
	var door_out := b.entrance(false)
	var spot := b.to_global(b.work_spot)
	if post != "": # works in the street: beside the door, facing the passers-by
		spot = b.to_global(b.to_local(door_out) + Vector3(2.2, 0, -0.4))
	var ok := r.go_to(door_out, func() -> void:
		r.go_to(spot, func() -> void:
			r.rotation.y = b.rotation.y + (0.0 if post != "" else b.work_yaw) # street posts face away from the door
			r.visual.pose = CharacterVisual.Pose.WORK if post == "" and rng.randf() < 0.5 else CharacterVisual.Pose.STAND
			r.dwell = rng.randf_range(6.0, 14.0), 0.3))
	if not ok:
		_fail(r)


func _go_stroll(r: Resident) -> void:
	for i in 6:
		var p := Vector3(rng.randf_range(STROLL_AREA.position.x, STROLL_AREA.end.x), 0, rng.randf_range(STROLL_AREA.position.y, STROLL_AREA.end.y))
		if r.go_to(p, func() -> void:
			r.visual.pose = CharacterVisual.Pose.STAND
			r.dwell = rng.randf_range(3.0, 9.0)):
			return
	_fail(r)


func _go_visit(r: Resident, h: float) -> void:
	var kinds: Array = ["general_store", "post_office", "church", "barber", "bank", "hotel", "gunsmith"]
	var kind: String = kinds[rng.randi() % kinds.size()]
	var b: Building = world.buildings.get(kind)
	if b == null or not b.is_open(h) or b.spots.is_empty():
		_go_stroll(r)
		return
	var spot := b.to_global(b.spots[rng.randi() % b.spots.size()])
	var ok := r.go_to(b.entrance(false), func() -> void:
		r.go_to(spot, func() -> void:
			r.visual.pose = CharacterVisual.Pose.STAND
			r.dwell = rng.randf_range(8.0, 16.0)
			r.set_meta("inside", kind), 0.3))
	if not ok:
		_fail(r)


func _go_sit(r: Resident) -> void:
	var free := seats.filter(func(s: Dictionary) -> bool: return s.occupant == null)
	if free.is_empty():
		_go_stroll(r)
		return
	var s: Dictionary = free[rng.randi() % free.size()]
	s.occupant = r
	r.seat = s
	if not r.go_to(s.approach, func() -> void: _sit_down(r), 0.4):
		s.occupant = null
		r.seat = {}
		_go_stroll(r)


func _sit_down(r: Resident) -> void:
	r.global_position = r.seat.pos
	r.rotation.y = r.seat.yaw
	r.visual.pose = CharacterVisual.Pose.SIT
	r.dwell = rng.randf_range(10.0, 22.0)


func _release_seat(r: Resident) -> void:
	if not r.seat.is_empty():
		r.seat.occupant = null
		r.seat = {}
		r.global_position = r.global_position + r.global_transform.basis * Vector3(0, 0, -0.8)


func _go_saloon(r: Resident) -> void:
	if r.data.id == "rosalie" and plays_piano(): # she plays instead of drinking
		var spot: Vector3 = Staff.REST.musician
		if r.go_to(Vector3(0, 0, 3.0), func() -> void:
			r.go_to(spot, func() -> void:
				r.activity = "piano"
				r.rotation.y = 0.0 # faces the piano (front = -Z)
				r.visual.pose = CharacterVisual.Pose.WORK
				r.dwell = 9999.0
				Game.rosalie_playing = true, 0.5)):
			return
	if Game.phase == Game.Phase.OPEN and world.can_admit_resident():
		var door := world.entry_point()
		if r.go_to(Vector3(0, 0, 3.0), func() -> void: world.admit_resident(r)):
			return
	# saloon closed or full: wait on the street near the porch
	if not r.go_to(Vector3(rng.randf_range(-4, 4), 0, rng.randf_range(4.8, 6.0)), func() -> void:
			r.visual.pose = CharacterVisual.Pose.STAND
			r.dwell = rng.randf_range(4.0, 8.0)):
		_fail(r)


# ---------------------------------------------------------------- chatting
func _try_chat(r: Resident, now: float) -> void:
	for o in residents:
		if o == r or o.at_home or o.get_meta("in_saloon", false) or o.activity != "stroll" or o.get_meta("chat_cd", 0.0) > now:
			continue
		var d := o.global_position.distance_to(r.global_position)
		if d < 3.2:
			_chat(r, o, now)
			return
		if d < 9.0 and not Residents.relation(String(r.data.id), String(o.data.id)).is_empty():
			# friends and rivals notice each other from further away: one waits, the other walks over
			o.stop()
			o.face_toward(r.global_position)
			o.set_meta("chat_cd", now + 12.0)
			r.set_meta("chat_cd", now + 12.0)
			var meet := o.global_position + (r.global_position - o.global_position).normalized() * 1.3
			r.go_to(meet, func() -> void:
				if is_instance_valid(o) and not o.at_home and o.activity == "stroll":
					_chat(r, o, Time.get_ticks_msec() / 1000.0))
			return


## Topic of a street conversation from what is going on in town (train, saloon, trouble) or the time of day.
func topic() -> String:
	var h := Game.hour()
	if h - _train_hour < 1.0 and h >= _train_hour:
		return "train"
	var roll := rng.randf()
	if int(Game.stats.get("incidents", 0)) > 0 and roll < 0.35:
		return "trouble"
	if roll < 0.6:
		return "saloon_good" if Game.reputation >= 3.0 else ("saloon_new" if Game.reputation < 2.0 else "saloon_mid")
	return "morning" if h < 11.0 else ("noon" if h < 15.0 else ("evening" if h < 20.0 else "night"))


## Lines of one exchange: a greeting by name, then a question/answer pair on `topic()`.
## Returns [[speaker index 0|1, text], ...] and the listener's reaction pose at the end.
func conversation(a_name: String, b_name: String, a_id := "", b_id := "") -> Dictionary:
	var rel := Residents.relation(a_id, b_id)
	if not rel.is_empty() and rng.randf() < 0.6: # people who know each other talk about their own business
		var k := "REL_%s_%d" % [String(rel[1]).to_upper(), 1 + rng.randi() % 2]
		var first := 0 if rel[2] else 1 # the pair's lines are written from the first-named person's side
		return {"topic": rel[0], "lines": [[0, tr("CONVO_GREET_%d" % (1 + rng.randi() % 3)) % b_name], [1, tr("CONVO_HELLO_%d" % (1 + rng.randi() % 3)) % a_name],
			[first, tr(k + "_A")], [1 - first, tr(k + "_B")]],
			"reaction": CharacterVisual.Pose.ANGRY if rel[0] == "rival" else CharacterVisual.Pose.LAUGH}
	var t := topic()
	var n := 1 + rng.randi() % CONVO_PAIRS
	var key := "CONVO_%s_%d" % [t.to_upper(), n]
	if Game.event != "" and rng.randf() < 0.35: # the town talks about today's event
		t = "event"
		key = "CONVO_EVENT_%s" % Game.event.to_upper()
	elif String(Game.story.ending) != "" and rng.randf() < 0.25: # ... and remembers how the Fair ended
		t = "event"
		key = "CONVO_ENDING_%s" % String(Game.story.ending).to_upper()
	return {"topic": t, "lines": [[0, tr("CONVO_GREET_%d" % (1 + rng.randi() % 3)) % b_name], [1, tr("CONVO_HELLO_%d" % (1 + rng.randi() % 3)) % a_name],
		[0, tr(key + "_A")], [1, tr(key + "_B")]],
		"reaction": CharacterVisual.Pose.LAUGH if t in ["saloon_new", "night", "noon"] else (CharacterVisual.Pose.ANGRY if t == "trouble" else CharacterVisual.Pose.CHEER)}


func _chat(a: Resident, b: Resident, now: float) -> void:
	for r: Resident in [a, b]:
		r.stop()
		r.activity = "chat"
		r.set_meta("chat_cd", now + 40.0)
	a.face_toward(b.global_position)
	b.face_toward(a.global_position)
	var c := conversation(a.display_name().get_slice(" ", 0), b.display_name().get_slice(" ", 0), String(a.data.id), String(b.data.id))
	var lines: Array = c.lines
	for i in lines.size():
		var speaker: Resident = a if lines[i][0] == 0 else b
		var listener: Resident = b if lines[i][0] == 0 else a
		var text: String = lines[i][1]
		get_tree().create_timer(i * 2.8).timeout.connect(func() -> void:
			if not is_instance_valid(speaker) or speaker.activity != "chat" or not is_instance_valid(listener):
				return
			speaker.visual.pose = CharacterVisual.Pose.TALK
			listener.visual.pose = CharacterVisual.Pose.STAND
			speaker.say(text, 2.7))
	get_tree().create_timer(lines.size() * 2.8).timeout.connect(func() -> void: # the one who asked reacts to the answer
		if is_instance_valid(a) and a.activity == "chat":
			a.visual.pose = c.reaction)
	get_tree().create_timer(lines.size() * 2.8 + 1.6).timeout.connect(func() -> void:
		for r: Resident in [a, b]:
			if is_instance_valid(r) and r.activity == "chat":
				r.activity = "stroll"
				r.visual.pose = CharacterVisual.Pose.STAND
				r.dwell = 0.0)


## Train arrival: strollers within 35 m stop, turn to the platform, one of them calls it out.
func _on_train(_slot: int) -> void:
	_train_hour = Game.hour()
	var st: Building = world.buildings.get("station")
	if st == null:
		return
	var stop := st.global_position
	var callers := 0
	for r: Resident in residents:
		if r.at_home or r.activity != "stroll" or r.global_position.distance_to(stop) > 35.0:
			continue
		r.stop()
		r.face_toward(stop)
		r.dwell = 3.0
		if callers == 0:
			r.say(tr("CONVO_TRAIN_CALL_%d" % (1 + rng.randi() % 2)), 2.5)
			r.visual.pose = CharacterVisual.Pose.CHEER
		callers += 1


# ---------------------------------------------------------------- seats and benches
func add_bench(pos: Vector3, yaw: float) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation.y = yaw
	var m: Node3D = load("res://assets/models/bench.glb").instantiate()
	body.add_child(m)
	Visuals.texture(m)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 0.5, 0.5)
	cs.shape = box
	cs.position.y = 0.25
	body.add_child(cs)
	world.level.add_child(body)
	var basis := Basis(Vector3.UP, yaw)
	var fwd := basis * Vector3(0, 0, -1) # sitters face the bench front (-Z)
	for dx: float in [-0.45, 0.45]:
		var seat_pos := pos + basis * Vector3(dx, 0, 0.0)
		seats.append({"pos": seat_pos, "approach": seat_pos + fwd * 1.0, "yaw": yaw, "occupant": null})


# ---------------------------------------------------------------- travelers (called by the train)
func visitor_count() -> int:
	return residents.filter(func(r: Resident) -> bool: return r.visitor and r.visible).size()


## Free play: a newcomer settles in a growth cabin (TownGrowth.SETTLERS); they live there like the residents.
func add_settler(s: Dictionary) -> void:
	if residents.any(func(r: Resident) -> bool: return r.data.id == s.id):
		return
	var d := {"id": s.id, "name": s.name, "arch": s.arch, "job": "", "shift": [0.0, 0.0], "home": s.home,
		"sociable": 0.7, "drinker": true, "prefs": s.prefs, "seed": s.seed}
	var r := Resident.new()
	r.setup(d, self)
	r.name = "R_" + s.id
	residents.append(r)


func spawn_visitors(count: int, depart_hour: float) -> void:
	var arches := ["traveler", "cowboy", "merchant", "miner", "commoner", "traveler"]
	for i in count:
		_visitors += 1
		var d := {"id": "visitor_%d" % _visitors, "name": tr("VISITOR_NAME"), "arch": arches[rng.randi() % arches.size()], "job": "",
			"shift": [0.0, 0.0], "home": "train", "sociable": rng.randf(), "drinker": rng.randf() < 0.6,
			"prefs": ["cactus_fizz"], "seed": 900 + _visitors, "visitor": true, "leave_at": depart_hour}
		var r := Resident.new()
		r.setup(d, self)
		r.name = "V_%d" % _visitors
		residents.append(r)
		r.set_meta("start", Time.get_ticks_msec() / 1000.0 + i * 2.5)


# ---------------------------------------------------------------- dialogue
func talk_to(r: Resident) -> void:
	if world.ui:
		var prev := r.activity
		r.stop()
		r.activity = "chat"
		r.face_toward(world.player.global_position)
		r.visual.pose = CharacterVisual.Pose.TALK
		world.ui.open_dialogue(r, func() -> void:
			if is_instance_valid(r):
				r.activity = "stroll" if prev == "chat" else prev
				r.visual.pose = CharacterVisual.Pose.STAND
				r.dwell = 0.0)


## Rosalie plays the saloon piano in the evening once it is bought, unless a musician is already hired.
func plays_piano() -> bool:
	return Game.phase == Game.Phase.OPEN and Game.upgrade_level("piano") > 0 and not Game.staff.has("musician") \
		and Game.day >= Story.ROSALIE_DAY
