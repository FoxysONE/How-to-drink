class_name Customer
extends CharacterBody3D
## Saloon customer: small state machine driven by NavigationAgent3D.
## ENTERING -> (WAITING_SEAT) -> TO_SEAT -> ORDERING -> CONSUMING -> LEAVING
## Troublemakers may switch to ROWDY until the player resolves the incident.

enum State { ENTERING, WAITING_SEAT, TO_SEAT, ORDERING, CONSUMING, ROWDY, LEAVING }

const BASE_PATIENCE := 55.0
const ROWDY_LIMIT := 35.0
const HouseDrink := preload("res://scripts/world/house_drink.gd")

var type_id := "traveler"
var data: Dictionary = {}
var state := State.ENTERING
var world: Node # SaloonWorld
var rng := RandomNumberGenerator.new()
var order := ""
var patience := 0.0
var patience_max := 1.0
var satisfaction := 0.0
var table: SaloonTable
var seat := -1
var timer := 0.0
var seated_time := 0.0
var _served_glass: CustomerGlass ## the drink on the table / in the hand while CONSUMING (scripts/npc/customer_glass.gd)
var _first_sip_left := 0.0
var _sip_pause_left := 0.0
const DUEL_REP := 0.25
const DUEL_BOUNTY := 20
const DUEL_DOCTOR := 25
var trouble_at := -1.0
var rowdy_time := 0.0
var calm_attempts := 0
var speed := 1.5

var visual: CharacterVisual
var agent: NavigationAgent3D
var bubble: Label3D
var _emote: Sprite3D # painted icon above the bubble: ordered drink or anger
var _react_t := 0.0 # seconds left on a reaction emote (heart / question) that overrides the order icon
var _bar: MeshInstance3D
var _bar_mat: StandardMaterial3D
var _target := Vector3.ZERO
var _moving := false
var _on_arrive: Callable
var _repath := 0.0
var _stuck_t := 0.0
var _stuck_n := 0
var _last_pos := Vector3.ZERO
var _resume_state := State.ORDERING
var _reserved := false
var arch_override := ""        # residents keep their own look
var resident: Resident
var display_name := ""
var _tipsy := false # happy customers sometimes stagger out
var puppet := false ## co-op client: a copy of the host's customer, moved by its snapshots (Net), no own mind
var _net_pos := Vector3.ZERO
var _net_yaw := 0.0
var _net_gone := 0.0
var smoke_want := "" ## "cigar" / "cigarette" asked for over the drink ("tobacco" upgrade, sell_smoke), "" = none
var smoking: NpcSmoke ## the one they bought, at the mouth
const SMOKE_CHANCE := 0.4 ## share of served customers who then ask for a smoke (tobacco upgrade bought)
const SMOKE_STAY := 10.0  ## seconds a smoke keeps them at the table
const WEED_CHANCE := [0.0, 0.18, 0.26, 0.34] ## share of served customers who ask for a joint, per "garden" level (word gets around)
var stoned := false       ## smoked a joint here: red eyes, calm (no trouble), and the munchies (one more order)
var _munched := false
var _closing := false ## last call seen: the evening is cut short (closing_time)
## Last call: whoever still waits for a seat goes home, an unserved order waits at most this long, a drink in hand is finished this fast.
const CLOSING_ORDER_WAIT := 25.0
const CLOSING_FINISH := 12.0
var green := false ## on Dr Quackenbush's tonic (Story.green_chance): green face, odd captions, patience x2 drain
var _caption: Label3D
var _caption_t := 0.0
var _skin := Color.WHITE # skin before the tonic, restored by cure()
const GREEN_SKIN := Color("8fcf4a")


func setup(w: Node, id: String, seed_value: int) -> void:
	world = w
	type_id = id
	data = CustomerTypes.TYPES[id].duplicate()
	rng.seed = seed_value
	set_meta("seed", seed_value)


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	col.shape = cap
	col.position.y = 0.875
	add_child(col)
	agent = NavigationAgent3D.new()
	agent.radius = 0.4
	agent.height = 1.8
	agent.path_desired_distance = 0.5
	agent.target_desired_distance = 0.4
	add_child(agent)
	visual = CharacterVisual.new()
	add_child(visual)
	var gc := Story.green_chance(Game.story, Game.day)
	green = gc > 0.0 and rng.randf() < gc # no extra roll before the quest: same customers as before
	var look := Archetypes.roll(arch_override if arch_override != "" else data.arch, rng)
	_skin = look.colors.skin
	if green:
		look.colors.skin = _skin.lerp(GREEN_SKIN, 0.7)
	visual.apply_look(look)
	bubble = Label3D.new()
	bubble.position.y = 2.45
	bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble.font_size = 40
	bubble.outline_size = 12
	bubble.pixel_size = 0.0022
	Visuals.fade_at_distance(bubble, 11.0, 1.5)
	bubble.outline_modulate = Color("2b2724")
	add_child(bubble)
	_emote = Sprite3D.new()
	_emote.position.y = 2.85
	_emote.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_emote.pixel_size = 0.0016
	_emote.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	Visuals.fade_at_distance(_emote, 11.0, 1.5)
	add_child(_emote)
	_bar = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.05)
	_bar.mesh = q
	_bar_mat = StandardMaterial3D.new()
	_bar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bar_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_bar_mat.billboard_keep_scale = true
	_bar.material_override = _bar_mat
	_bar.position.y = 2.25
	_bar.visible = false
	Visuals.fade_at_distance(_bar, 11.0, 1.5)
	add_child(_bar)
	_caption = Label3D.new()
	_caption.position.y = 3.25
	_caption.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_caption.font_size = 34
	_caption.outline_size = 10
	_caption.pixel_size = 0.0022
	Visuals.fade_at_distance(_caption, 8.0, 1.0)
	_caption.modulate = Color("b5e86a")
	_caption.outline_modulate = Color("2b2724")
	_caption_t = rng.randf() * 10.0
	add_child(_caption)
	speed = data.speed
	patience_max = BASE_PATIENCE * data.patience * (1.25 if Game.upgrade_level("piano") > 0 else 1.0) * Game.skill_mult("serving") * (1.0 + Game.comfort() * Furniture.COMFORT_STEP) * (1.15 if Game.staff.has("musician") or Game.rosalie_playing else 1.0) * Game.event_mult("patience")
	patience = patience_max
	if data.get("trouble", false):
		trouble_at = rng.randf_range(5.0, 12.0)
	_net_pos = position
	if puppet:
		agent.avoidance_enabled = false
		return
	go_to(world.entry_point(), _on_entered)


# ---------------------------------------------------------------- movement
func go_to(pos: Vector3, on_arrive: Callable, arrive_dist := 0.6) -> void:
	_target = pos
	_on_arrive = on_arrive
	_moving = true
	_stuck_n = 0
	agent.target_desired_distance = arrive_dist * 0.7
	agent.target_position = pos


func _move(delta: float) -> void:
	var to := _target - global_position
	to.y = 0.0
	if to.length() < 0.6:
		_moving = false
		velocity = Vector3.ZERO
		visual.pose = CharacterVisual.Pose.STAND
		_on_arrive.call()
		return
	_repath -= delta
	if _repath <= 0.0:
		_repath = 1.0
		agent.target_position = _target
	var dir := agent.get_next_path_position() - global_position
	dir.y = 0.0
	if dir.length() < 0.05 or agent.is_navigation_finished():
		dir = to
	dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * delta
	move_and_slide()
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 10.0, 0, 1))
	visual.walk_speed = speed
	visual.pose = CharacterVisual.Pose.DRUNK if _tipsy else CharacterVisual.Pose.WALK
	# shortcut: unstick by teleporting after ~4.5 s without progress; fine for a cosy
	# indoor scene, revisit if crowds get denser.
	_stuck_t += delta
	if _stuck_t > 1.5:
		_stuck_n = _stuck_n + 1 if global_position.distance_to(_last_pos) < 0.3 else 0
		_last_pos = global_position
		_stuck_t = 0.0
		if _stuck_n >= 3:
			global_position = Vector3(_target.x, global_position.y, _target.z)


func _face(yaw: float) -> void:
	rotation.y = yaw


# ---------------------------------------------------------------- states
func _physics_process(delta: float) -> void:
	if puppet:
		_puppet_step(delta)
		return
	if _moving:
		_move(delta)
	if not _closing and Game.phase == Game.Phase.LAST_CALL:
		_closing = true
		closing_time()
	match state:
		State.WAITING_SEAT:
			patience -= delta * 0.6 * drain()
			timer -= delta
			if timer <= 0.0:
				timer = 1.0
				_try_seat()
			if patience <= 0.0 and state == State.WAITING_SEAT:
				leave(false)
		State.ORDERING:
			seated_time += delta
			patience -= delta * (1.6 if world.has_rowdy() else 1.0) * drain()
			if trouble_at > 0.0 and seated_time > trouble_at:
				_go_rowdy()
			elif patience <= 0.0:
				leave(false)
		State.CONSUMING:
			seated_time += delta
			timer -= delta
			_update_sip(delta)
			if trouble_at > 0.0 and seated_time > trouble_at:
				_go_rowdy()
			elif timer <= 0.0:
				if stoned and not _munched:
					_munchies()
				else:
					leave(true)
		State.ROWDY:
			rowdy_time += delta
			if rowdy_time > ROWDY_LIMIT:
				Game.pay(10)
				Game.change_reputation(-0.3)
				Game.notify(tr("NOTE_DAMAGE") % 10)
				Game.sfx("grumble", global_position)
				leave(false, false)
	_update_bubble()


## Last call: the saloon empties in about half a minute instead of whenever patience runs out (owner playtest:
## "I closed and people were still there"). Nobody is penalized for it.
func closing_time() -> void:
	match state:
		State.ENTERING, State.WAITING_SEAT, State.TO_SEAT:
			leave(false, false)
		State.ORDERING:
			patience = minf(patience, CLOSING_ORDER_WAIT)
		State.CONSUMING:
			timer = minf(timer, CLOSING_FINISH)


## Patience drain factor: tonic drinkers want more tonic, now.
func drain() -> float:
	return Story.GREEN_DRAIN if green else 1.0


## Painted sarsaparilla instead of tonic: back to normal colour, at once.
func cure() -> void:
	if not green:
		return
	green = false
	visual.look.colors.skin = _skin
	visual.apply_look(visual.look)
	_caption.text = tr("GREEN_CURED")
	_caption.modulate = UITheme.CREAM
	_caption_t = -3.0


func _on_entered() -> void:
	state = State.WAITING_SEAT
	timer = 0.0
	_try_seat()
	if state == State.WAITING_SEAT:
		go_to(world.waiting_spot(rng), func() -> void: _face(PI))


func _try_seat() -> void:
	var s: Dictionary = world.claim_seat(self)
	if s.is_empty():
		return
	table = s.table
	seat = s.index
	state = State.TO_SEAT
	go_to(table.seats[seat].approach, _sit, 0.5)


func _sit() -> void:
	var s: Dictionary = table.seats[seat]
	global_position = s.pos
	_face(s.facing)
	visual.pose = CharacterVisual.Pose.SIT
	if state == State.TO_SEAT:
		state = State.ORDERING
		order = data.get("drink", Catalog.pick(String(data.get("arch", "")), rng))
		if not Game.DRINKS[order].infinite and not _reserved:
			_reserved = true
			Game.reserve(order, 1)
		Game.sfx("whoosh", global_position, -14.0)


## The munchies: a stoned customer orders again instead of leaving (once), with fresh patience.
func _munchies() -> void:
	_munched = true
	_clear_sip()
	state = State.ORDERING
	order = Catalog.pick(String(data.get("arch", "")), rng)
	patience = patience_max
	if not Game.DRINKS[order].infinite and not _reserved:
		_reserved = true
		Game.reserve(order, 1)
	say(tr("SAY_MUNCHIES"), 3.0)


func _release() -> void:
	if _reserved:
		_reserved = false
		Game.reserve(order, -1)


func _exit_tree() -> void:
	_release()


func _go_rowdy() -> void:
	_clear_sip()
	trouble_at = -1.0
	_resume_state = state
	state = State.ROWDY
	rowdy_time = 0.0
	global_position = table.seats[seat].approach
	visual.pose = CharacterVisual.Pose.ANGRY
	Game.notify_minor(tr("NOTE_INCIDENT"))
	Game.sfx("grumble", global_position)


## option: "calm" | "escort" | "sheriff" | "duel_won" | "duel_lost" (Duel). Returns the localized outcome text.
func resolve_incident(option: String) -> String:
	if puppet: # co-op guest (dialogue, broom, lasso): the host settles it and its note says how it went
		Net.customer_action(self, "incident", option)
		return ""
	if state != State.ROWDY:
		return ""
	match option:
		"calm":
			calm_attempts += 1
			if calm_attempts >= 3 or rng.randf() < 0.7:
				Game.record_incident(true)
				Game.change_reputation(0.15)
				state = _resume_state
				patience = maxf(patience, patience_max * 0.6)
				_sit_back()
				return tr("INC_CALMED")
			Game.sfx("grumble", global_position)
			return tr("INC_FAILED")
		"escort":
			Game.record_incident(false)
			Game.change_reputation(0.03)
			leave(false, false)
			return tr("INC_ESCORTED")
		"sheriff":
			Game.record_incident(false)
			Game.pay(15)
			leave(false, false)
			return Game.amos_excuse() + " " + tr("INC_SHERIFF")
		"duel_won": # the town saw it: reputation and a bounty
			Game.record_incident(false)
			Game.change_reputation(DUEL_REP)
			Game.earn(0, DUEL_BOUNTY)
			leave(false, false)
			return tr("INC_DUEL_WON") % DUEL_BOUNTY
		"duel_lost": # the doctor's bill and the town's laughter
			Game.record_incident(false)
			Game.change_reputation(-DUEL_REP)
			Game.pay(DUEL_DOCTOR)
			leave(false, false)
			return tr("INC_DUEL_LOST") % DUEL_DOCTOR
	return ""


func _sit_back() -> void:
	var s: Dictionary = table.seats[seat]
	global_position = s.pos
	_face(s.facing)
	visual.pose = CharacterVisual.Pose.SIT


func leave(happy: bool, penalize := true) -> void:
	if state == State.LEAVING:
		return
	_clear_sip()
	smoke_want = ""
	var was_seated := table != null
	if not happy and penalize:
		Game.record_unhappy()
		Game.notify_minor(tr("NOTE_UNHAPPY"))
		Game.sfx("grumble", global_position, -4.0)
	if was_seated:
		global_position = table.seats[seat].approach
		if happy:
			table.set_dirty(true)
		world.release_seat(self)
	state = State.LEAVING
	_tipsy = happy and rng.randf() < 0.3
	speed *= 0.8 if _tipsy else 1.0
	order = ""
	go_to(world.exit_point(), func() -> void: go_to(world.spawn_point(rng), queue_free))


# ---------------------------------------------------------------- interaction
func get_prompt(player: Player) -> String:
	var who := display_name if display_name != "" else tr(data.name)
	match state:
		State.ORDERING:
			if player.carries(order):
				return "%s — %s" % [who, tr("PROMPT_SERVE") % tr(Game.DRINKS[order].name)]
			if player.held in Game.DRINKS:
				return "%s — %s" % [who, tr("PROMPT_SERVE") % player.held_name()]
			return "%s — %s" % [who, tr("PROMPT_WANTS") % tr(Game.DRINKS[order].name)]
		State.WAITING_SEAT:
			return "%s — %s" % [who, tr("PROMPT_WAITING_SEAT")]
		State.CONSUMING:
			if smoke_want != "":
				if player.held == smoke_want:
					return "%s — %s" % [who, tr("PROMPT_SELL_SMOKE") % [Smoking.item_name(smoke_want), int(Smoking.ITEMS[smoke_want].price)]]
				return "%s — %s" % [who, tr("PROMPT_WANTS") % Smoking.item_name(smoke_want)]
			return "%s — %s" % [who, tr("PROMPT_ENJOYING")]
		State.ROWDY:
			if player.held == "broom": # the broom settles it the hard way (Broom.use)
				return "%s — %s" % [who, tr("PROMPT_BROOM_HIT")]
			return "%s — %s" % [who, tr("PROMPT_CALM")]
	return ""


func interact(player: Player) -> void:
	if puppet:
		_puppet_interact(player)
		return
	if state == State.ORDERING and player.has_drink():
		serve(player)
	elif state == State.CONSUMING and smoke_want != "" and player.held == smoke_want:
		sell_smoke(player)
	elif state == State.ROWDY:
		world.open_incident(self)


func serve(player: Player) -> void:
	if not player.carries(order):
		patience -= 8.0
		Game.record_wrong_drink()
		Game.notify_minor(tr("NOTE_WRONG_DRINK"))
		Game.sfx("grumble", global_position, -6.0)
		react("emote_wrong", 1.4)
		return
	player.give(order)
	deliver(order, 1.0)


# ---------------------------------------------------------------- co-op (Net)
## The host's view of this customer for the clients' puppets.
func net_snap() -> Array:
	return [String(name), global_position, rotation.y, state, order, clampf(patience / patience_max, 0.0, 1.0),
		visual.pose if visual else 0, smoke_want, smoking.id if is_instance_valid(smoking) else "", display_name, stoned]


## Client: the host's latest view of this customer.
func net_apply(s: Array) -> void:
	_net_gone = 0.0
	_net_pos = s[1]
	_net_yaw = s[2]
	var was := state
	state = s[3] as State
	order = s[4]
	patience = float(s[5]) * patience_max
	if visual and visual.pose != int(s[6]):
		visual.pose = s[6] as CharacterVisual.Pose
	smoke_want = s[7]
	if s.size() > 10 and bool(s[10]) != stoned:
		stoned = bool(s[10])
		if visual:
			visual.set_red_eyes(1.0 if stoned else 0.0)
	if state == State.CONSUMING and was != State.CONSUMING and order != "":
		_served_glass = CustomerGlass.serve(self, order)
		react("emote_heart", 1.2)
	elif state != State.CONSUMING and was == State.CONSUMING:
		_clear_sip()
	if String(s[8]) != "" and not is_instance_valid(smoking):
		smoking = NpcSmoke.give(self, s[8])


## Client: gone from the host's snapshots (left the saloon): faded out after a moment.
func net_missing() -> void:
	_net_gone += 0.1
	if _net_gone > 1.0 and not is_queued_for_deletion():
		queue_free()


func _puppet_step(delta: float) -> void:
	var w := 1.0 - exp(-10.0 * delta)
	if global_position.distance_to(_net_pos) > 4.0:
		global_position = _net_pos
	else:
		global_position = global_position.lerp(_net_pos, w)
	rotation.y = lerp_angle(rotation.y, _net_yaw, w)
	_update_sip(delta)
	_update_bubble()


## Client: serving a puppet sends the intent to the host (Net.customer_action); the hand is emptied here.
func _puppet_interact(player: Player) -> void:
	if state == State.ORDERING and player.has_drink():
		if not player.carries(order):
			Game.record_wrong_drink()
			Game.notify_minor(tr("NOTE_WRONG_DRINK"))
			Game.sfx("grumble", global_position, -6.0)
			react("emote_wrong", 1.4)
			return
		player.give(order)
		Game.sfx("coin", global_position)
		Game.sfx("glass_clink", global_position, -6.0)
		Net.customer_action(self, "deliver", order)
		state = State.CONSUMING # until the host's next snapshot confirms it
		_served_glass = CustomerGlass.serve(self, order)
	elif state == State.CONSUMING and smoke_want != "" and player.held == smoke_want:
		var item := smoke_want
		player.puffs_left = 0
		player.set_held("")
		smoke_want = ""
		Game.sfx("coin", global_position)
		Net.customer_action(self, "smoke", item)
	elif state == State.ROWDY:
		world.open_incident(self)


static func weed_chance() -> float:
	return WEED_CHANCE[clampi(Game.upgrade_level("garden"), 0, 3)]


## Over their drink, a customer may ask for a cigar or a cigarette once the saloon sells tobacco (the "tobacco"
## upgrade): "" when not, or by chance (SMOKE_CHANCE), a cigar a little less often than a cigarette.
static func roll_smoke(r: RandomNumberGenerator) -> String:
	if r.randf() < weed_chance():
		return "joint"
	if Game.upgrade_level("tobacco") <= 0 or r.randf() >= SMOKE_CHANCE:
		return ""
	return "cigar" if r.randf() < 0.45 else "cigarette"


## The owner hands over the smoke asked for: paid (Smoking.ITEMS price, a small tip on top), lit at once and
## smoked at the table, which keeps them seated a little longer.
func sell_smoke(player: Player) -> void:
	var item := smoke_want
	player.puffs_left = 0
	player.set_held("")
	smoke_sold(item)


## The sale itself (a co-op partner's sale arrives here on the host: Net._c_act).
func smoke_sold(item: String) -> void:
	smoke_want = ""
	var price: int = int(Smoking.ITEMS[item].price)
	var tip := roundi(price * 0.4 * satisfaction * float(data.get("tip", 1.0)) * Game.tip_mult())
	Game.earn(price, tip)
	Game.notify_minor(tr("NOTE_SERVED") % [price + tip, Smoking.item_name(item)])
	Game.sfx("coin", global_position)
	Game.sfx("match_strike", global_position, -8.0)
	FX.float_text(get_tree(), "+$%d" % (price + tip), global_position + Vector3(0, 1.55, 0), Color("efe3c8"))
	react("emote_heart", 1.4)
	timer += SMOKE_STAY
	if is_instance_valid(smoking):
		smoking.queue_free()
	smoking = NpcSmoke.give(self, item)
	if item == "joint":
		Game.joint_sold(price + tip)
		get_stoned()


## A joint at the table: bloodshot eyes, peace and love (no trouble tonight), a longer sit, then the munchies.
func get_stoned() -> void:
	stoned = true
	trouble_at = 0.0
	timer += SMOKE_STAY
	if visual:
		visual.set_red_eyes(1.0)
	say(tr("SAY_STONED_%d" % (1 + rng.randi() % 3)), 3.5)


func has_moustache() -> bool:
	return visual != null and visual.look.get("parts", []).any(func(p: String) -> bool: return p.begins_with("Mustache_"))


## The ordered drink arrives (from the player, or a waiter with `tip_share` < 1: the owner's own touch tips best).
func deliver(drink: String, tip_share := 1.0) -> void:
	if state != State.ORDERING or drink != order:
		return
	_release()
	satisfaction = clampf(0.35 + 0.65 * patience / patience_max + (0.1 if Game.upgrade_level("lanterns") > 0 else 0.0) + (0.08 if Game.upgrade_level("icebox") > 0 else 0.0) - (1.0 - Game.cleanliness()) * Stains.SATISFACTION, 0.0, 1.0)
	var price: int = roundi(Game.DRINKS[order].price * Game.skill_mult("earnings"))
	if Game.event == "moustache" and has_moustache(): # the contest: moustaches order a double
		price *= 2
	var tip := roundi(price * 0.5 * satisfaction * data.tip * rng.randf_range(0.6, 1.2) * Game.tip_mult() * tip_share)
	Game.earn(price, tip)
	Game.record_customer_served(satisfaction)
	Game.record_drink(order, satisfaction > 0.8)
	Game.notify_minor(tr("NOTE_SERVED") % [price + tip, tr(Game.DRINKS[order].name)])
	var streak := Game.serve_streak() if tip_share >= 1.0 else 1 # the owner's own serves ring up a streak
	Game.sfx("coin", global_position, 0.0, Game.streak_pitch(streak))
	Game.sfx("glass_clink", global_position, -6.0)
	if streak == 5 or streak == 10:
		Game.sfx("success", null, -10.0)
	FX.burst(get_tree(), "sparkle", global_position + Vector3(0, 2.0, 0))
	FX.float_text(get_tree(), "+$%d" % (price + tip) + ("  x%d" % streak if streak >= 3 else ""), global_position + Vector3(0, 1.55, 0), Color("f2c94c") if satisfaction > 0.75 else Color("efe3c8"))
	if satisfaction > 0.75:
		react("emote_heart", 1.6)
	if type_id == "mysterious":
		Game.notify(tr("NOTE_MYSTERY"))
	state = State.CONSUMING
	timer = rng.randf_range(9.0, 14.0)
	smoke_want = roll_smoke(rng)
	_served_glass = CustomerGlass.serve(self, drink) # on the table, lifted to the mouth on each sip


func _update_sip(delta: float) -> void:
	if is_instance_valid(_served_glass): # sip, set it down, look around, sip again (CustomerGlass.step)
		_served_glass.step(delta)


func _clear_sip() -> void:
	_first_sip_left = 0.0
	_sip_pause_left = 0.0
	visual.suspend_gaze = false
	if is_instance_valid(_served_glass):
		_served_glass.queue_free()
		_served_glass = null


## Short reaction above the head (game feel): the emote pops in, holds `seconds`, then the normal bubble returns.
## A spoken line over the head for `seconds` (SaloonLife: chats, rivals, reactions); the tonic's captions win.
func say(text: String, seconds := 3.0) -> void:
	if green or _caption == null:
		return
	_caption.text = text
	_caption.modulate = Color("efe3c8")
	_caption.pixel_size = 0.003
	_caption.position.y = 2.95
	_caption_t = -seconds


func react(icon: String, seconds := 1.6) -> void:
	_react_t = seconds
	_emote.position.y = 1.75 # just above a seated hat: visible from serving distance
	_emote.texture = load("res://assets/ui/icons/%s.png" % icon)
	bubble.text = ""
	_bar.visible = false
	_emote.scale = Vector3.ONE * 0.4
	create_tween().tween_property(_emote, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _update_bubble() -> void:
	_caption_t += get_physics_process_delta_time()
	if green: # rhymes, opera, giant rabbits: a new one every few seconds
		_caption.text = "~ %s ~" % tr("GREEN_SAY_%d" % (int(_caption_t / 4.0) % Story.GREEN_CAPTIONS + 1))
	elif _caption_t >= 0.0 and _caption.text != "":
		_caption.text = ""
		_caption.modulate = Color("b5e86a") # a spoken line (say) was cream, bigger and lower
		_caption.pixel_size = 0.0022
		_caption.position.y = 3.25
	if _react_t > 0.0:
		_react_t -= get_physics_process_delta_time()
		if _react_t <= 0.0:
			_emote.position.y = 2.85
		return
	_emote.texture = null
	_emote.scale = Vector3.ONE
	match state:
		State.ORDERING:
			var r := clampf(patience / patience_max, 0.0, 1.0)
			bubble.text = tr(Game.DRINKS[order].name)
			_emote.texture = Icons.tex(Game.DRINKS[order].icon)
			if r < 0.3: # running out of patience: the order icon throbs
				_emote.scale = Vector3.ONE * (1.0 + 0.14 * absf(sin(seated_time * 6.0)))
			bubble.modulate = Game.DRINKS[order].color.lightened(0.35)
			_bar.visible = true
			_bar.scale.x = maxf(r, 0.02)
			_bar_mat.albedo_color = Color("a4452c").lerp(Color("8fa37e"), r)
		State.CONSUMING when smoke_want != "": # asking for a smoke over the drink
			bubble.text = Smoking.item_name(smoke_want)
			_emote.texture = Icons.tex(Hotbar.item_icon(smoke_want))
			bubble.modulate = Color("efe3c8")
			_bar.visible = false
		State.ROWDY:
			bubble.text = "!! %s !!" % tr("CUST_TROUBLE")
			_emote.texture = load("res://assets/ui/icons/emote_anger.png")
			bubble.modulate = Color("ff6a4a")
			_bar.visible = false
		State.WAITING_SEAT:
			bubble.text = "..."
			bubble.modulate = Color("efe3c8")
			_bar.visible = false
		_:
			bubble.text = ""
			_bar.visible = false
