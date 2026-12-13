class_name Darts
extends Node3D
## The saloon dart lane (owner playtest B13: "a real 3D game where you throw darts"), replacing the 2D minigame.
## A regulation board on the wall (dartboard_20, tools/forge/families/throwing.py) with an oche mark 2.37 m out.
## E on the oche (or the board) puts the owner on the line, first person: a dart in the hand, hold the left
## button to draw back (the power swings up and down), release to throw a real dart that flies under gravity
## (Dart) and sticks where it lands. The aim sways with Player.drunk. Score by segment from the hit point
## (Darts.score: 20 segments, trebles, doubles, 25, bull). A leg: 3 darts each against Lefty, a regular who
## throws real darts too; the owner's score goes through Game.finish_minigame("darts") like the old minigame
## (XP, best score, the house prize). E or Escape steps off the line.
## This node sits at the bull, facing the room along its local -Z (the model's front).

const ORDER := [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5] ## clockwise from the top
const R_BULL := 0.00635
const R_OUTER_BULL := 0.0159
const R_T0 := 0.099
const R_T1 := 0.107
const R_D0 := 0.162
const R_D1 := 0.170
const R_BOARD := 0.2255
const FACE := 0.075       ## the sisal face, in front of the back plate
const OCHE := 2.37        ## regulation distance face -> throw line
const BULL_HEIGHT := 1.73 ## regulation height of the bull
const DARTS_PER_TURN := 3
const SPEED_MIN := 8.0    ## m/s at no power (drops a lot over 2.4 m)
const SPEED_MAX := 15.0
const POWER_PERIOD := 0.9 ## seconds from 0 to full power (it then falls back: release on time)
const ZOOM_FOV := 52.0
const RIVAL_SPEED := 11.0
const RED := Color("a4452c")
const GREEN := Color("4f7a46")

var player: Player
var active := false
var turn := "" ## "you", "rival", "done" ("" off the line)
var you: Array = []   ## [[points, label], ...] this leg
var rival: Array = [] ## same for Lefty
var charging := false
var power := 0.0
var _charge_t := 0.0
var _t := 0.0
var _sway := Vector2.ZERO
var _old_fov := 75.0
var _board_body: StaticBody3D
var _hand_dart: Dart
var _rival: CharacterVisual
var _flying := 0
var _darts: Array[Dart] = []
var _score_label: Label3D
var _hud: CanvasLayer
var _hint: Label
var _bar_fill: ColorRect
var _bar: Control
var _rng := RandomNumberGenerator.new()


## Board + oche + prompts, at `pos` (the bull) facing the room along -Z rotated by `yaw`.
static func make(pos: Vector3, yaw: float) -> Darts:
	var d := Darts.new()
	d.name = "Darts"
	d.position = pos
	d.rotation.y = yaw
	return d


func _ready() -> void:
	_rng.seed = 1873
	var board: Node3D = load("res://assets/models/dartboard_20.glb").instantiate()
	add_child(board)
	Visuals.texture(board)
	_board_body = StaticBody3D.new() # layer 1: the darts stick in it (the wall behind takes the misses)
	_board_body.name = "BoardFace"
	_board_body.collision_layer = 1
	_board_body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(R_BOARD * 2.0, R_BOARD * 2.0, FACE)
	cs.shape = box
	cs.position = Vector3(0, 0, -FACE / 2.0)
	_board_body.add_child(cs)
	add_child(_board_body)
	for k in 20: # the number ring
		var l := Label3D.new()
		l.text = str(ORDER[k])
		l.font_size = 40
		l.pixel_size = 0.0006
		l.outline_size = 0
		l.modulate = Color("efe3c8")
		l.double_sided = false
		var a := k * TAU / 20.0
		l.position = Vector3(-0.198 * sin(a), 0.198 * cos(a), -FACE - 0.002)
		l.rotation.y = PI # Label3D reads from +Z: turn it to the room
		add_child(l)
	var oche: Node3D = load("res://assets/models/oche.glb").instantiate()
	oche.position = Vector3(0, -BULL_HEIGHT, -FACE - OCHE)
	oche.rotation.y = PI # the brass edge toward the board
	add_child(oche)
	Visuals.texture(oche)
	# the chalk scoreboard to the right of the board (the window is on its left)
	var slate := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.58, 0.42, 0.02)
	slate.mesh = sm
	slate.material_override = Visuals.material(Color("2b2724"))
	slate.position = Vector3(-0.66, 0.05, -0.01)
	add_child(slate)
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.62, 0.46, 0.012)
	frame.mesh = fm
	frame.material_override = Visuals.material(Color("6b4226"))
	frame.position = Vector3(-0.66, 0.05, -0.002)
	add_child(frame)
	_score_label = Label3D.new()
	_score_label.font_size = 40
	_score_label.pixel_size = 0.0006
	_score_label.modulate = Color("efe3c8")
	_score_label.outline_size = 0
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_score_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_score_label.position = Vector3(-0.66 + 0.26, 0.05 + 0.19, -0.022)
	_score_label.rotation.y = PI
	_score_label.double_sided = false
	add_child(_score_label)
	for spot: Array in [[Vector3(0, -BULL_HEIGHT + 0.15, -FACE - OCHE - 0.2), Vector3(1.0, 0.3, 0.8)], [Vector3(0, 0, -0.06), Vector3(0.5, 0.5, 0.12)]]:
		var it := Interactable.make(spot[1])
		it.position = spot[0]
		it.collision_layer = 8
		it.prompt_fn = func(p: Node) -> String:
			if active:
				return ""
			return tr("PROMPT_DARTS") if p is Player and (p as Player).held == "" else tr("DARTS_HANDS")
		it.interacted.connect(func(p: Node) -> void:
			if p is Player and not active and (p as Player).held == "":
				start(p))
		add_child(it)
	_update_board()


## Where the owner stands: just behind the line, in world space.
func stand_point() -> Vector3:
	return to_global(Vector3(0, -BULL_HEIGHT, -FACE - OCHE - 0.32))


## Score of a point on the board face, `p` = (the thrower's right, up) from the bull in metres -> [points, label].
static func score(p: Vector2) -> Array:
	var r := p.length()
	if r <= R_BULL:
		return [50, "BULL"]
	if r <= R_OUTER_BULL:
		return [25, "25"]
	if r > R_D1:
		return [0, "-"]
	var a := fposmod(atan2(p.x, p.y), TAU)
	var n: int = ORDER[int(floor(a / (TAU / 20.0) + 0.5)) % 20]
	if r >= R_T0 and r <= R_T1:
		return [n * 3, "T%d" % n]
	if r >= R_D0:
		return [n * 2, "D%d" % n]
	return [n, str(n)]


## A world point -> board face coordinates (thrower's right, up) for Darts.score.
func board_point(world: Vector3) -> Vector2:
	var l := to_local(world)
	return Vector2(-l.x, l.y)


## The world point of board coordinates (right, up), on the face.
func face_point(p: Vector2) -> Vector3:
	return to_global(Vector3(-p.x, p.y, -FACE - 0.001))


static func total(throws: Array) -> int:
	var s := 0
	for t: Array in throws:
		s += int(t[0])
	return s


# ------------------------------------------------------------------ the owner on the line
func start(p: Player) -> void:
	player = p
	active = true
	p.activity = self
	p.velocity = Vector3.ZERO
	p.global_position = stand_point() + Vector3.UP * 0.02
	var to := global_position - (p.global_position + Vector3.UP * Player.EYE)
	p.rotation.y = atan2(-to.x, -to.z)
	p._pitch = atan2(to.y, Vector2(to.x, to.z).length())
	p.camera.rotation.x = p._pitch
	_old_fov = p._base_fov
	p._base_fov = ZOOM_FOV
	_sway = Vector2.ZERO
	if _rival == null:
		_rival = CharacterVisual.make("cowboy", 7341)
		_rival.name = "Lefty"
		add_child(_rival)
		_rival.position = Vector3(0.95, -BULL_HEIGHT, -FACE - OCHE - 0.45)
		_rival.rotation.y = atan2(0.95, -(FACE + OCHE + 0.45)) # facing the board (model front -Z)
	_hud_build()
	new_leg()
	Game.notify_minor(tr("DARTS_HINT"))


func leave() -> void:
	if not active:
		return
	active = false
	charging = false
	turn = ""
	if is_instance_valid(player):
		player.activity = null
		player._base_fov = _old_fov
	if _hand_dart:
		_hand_dart.queue_free()
		_hand_dart = null
	if _hud:
		_hud.queue_free()
		_hud = null
	if _rival:
		_rival.queue_free()
		_rival = null
	_update_board()


## Pulls the darts out of the board and starts a fresh leg (the owner throws first).
func new_leg() -> void:
	_clear_darts()
	you = []
	rival = []
	turn = "you"
	_show_hand(true)
	_update_board()


func _clear_darts() -> void:
	for d in _darts:
		if is_instance_valid(d):
			d.queue_free()
	_darts.clear()


func _show_hand(on: bool) -> void:
	if not is_instance_valid(player):
		return
	if on and _hand_dart == null:
		_hand_dart = Dart.make(RED)
		player.camera.add_child(_hand_dart)
		_hand_dart.position = Vector3(0.1, -0.075, -0.28)
		_hand_dart.rotation = Vector3(0.05, 0.08, 0.0)
	if _hand_dart:
		_hand_dart.visible = on


func _input(event: InputEvent) -> void:
	if not active or Game.ui_blocking:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		if event.pressed:
			if turn == "you" and you.size() + _flying < DARTS_PER_TURN and not charging:
				charging = true
				_charge_t = 0.0
			elif turn == "done":
				new_leg()
		elif charging:
			throw_dart(power)
	elif event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled() # right click: nothing to drink on the line
	elif event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		leave()


func _process(delta: float) -> void:
	if not active:
		return
	if not is_instance_valid(player) or player.global_position.distance_to(stand_point()) > 1.5:
		leave() # a cutscene took the owner away
		return
	_t += delta
	if charging:
		_charge_t += delta
		power = pingpong(_charge_t / POWER_PERIOD, 1.0)
	# the aim drifts: a steady hand barely moves, a drunk one wanders (Player.drunk 0..3)
	var a := 0.003 + 0.018 * player.drunk
	var s := Vector2(sin(_t * 1.1) + 0.5 * sin(_t * 2.7 + 1.0), sin(_t * 0.85 + 2.0) + 0.5 * sin(_t * 2.1)) * a
	var d := s - _sway
	_sway = s
	player.rotate_y(d.x)
	player._pitch = clampf(player._pitch + d.y, -1.2, 1.2)
	player.camera.rotation.x = player._pitch
	if _hand_dart:
		_hand_dart.position = Vector3(0.1, -0.075 + power * 0.02 * float(charging), -0.28 + power * 0.09 * float(charging))
	_hud_update()


## Throws the dart in hand with `pw` (0..1) along the view.
func throw_dart(pw: float) -> Dart:
	charging = false
	if turn != "you" or you.size() + _flying >= DARTS_PER_TURN or not is_instance_valid(player):
		return null
	var cam := player.camera
	var from := cam.global_transform * Vector3(0.1, -0.06, -0.3)
	var dir := (aim_point() - from).normalized() # from the hand toward what the crosshair is on
	var dart := _spawn_dart(RED)
	dart.exclude = [player.get_rid()]
	dart.launch(from, dir * lerpf(SPEED_MIN, SPEED_MAX, pw))
	dart.landed.connect(_landed.bind("you"), CONNECT_ONE_SHOT)
	_flying += 1
	power = 0.0
	Game.sfx("whoosh", from, -16.0, 1.6)
	if _hand_dart:
		_hand_dart.visible = false
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			if active and turn == "you" and you.size() + _flying < DARTS_PER_TURN:
				_show_hand(true))
	return dart


## Where the crosshair meets the board's plane (or 2.6 m out when looking away from it).
func aim_point() -> Vector3:
	var cam := player.camera
	var eye := cam.global_position
	var fwd := -cam.global_basis.z
	var n := -global_basis.z # the face's normal, toward the room
	var face := to_global(Vector3(0, 0, -FACE))
	var den := fwd.dot(n)
	if den < -0.05:
		var t := (face - eye).dot(n) / den
		if t > 0.3 and t < 12.0:
			return eye + fwd * t
	return eye + fwd * 2.6


func _spawn_dart(col: Color) -> Dart:
	var dart := Dart.make(col)
	add_child(dart)
	_darts.append(dart)
	return dart


func _landed(dart: Dart, at: Vector3, collider: Object, who: String) -> void:
	_flying = maxi(0, _flying - 1)
	var s: Array = score(board_point(at)) if collider == _board_body else [0, "-"]
	(you if who == "you" else rival).append(s)
	_pop_label(at, s)
	_update_board()
	if dart.stuck_in == null:
		dart.queue_free()
	if who == "you" and you.size() >= DARTS_PER_TURN:
		turn = "rival"
		_show_hand(false)
		get_tree().create_timer(1.4).timeout.connect(_rival_turn)
	elif who == "rival" and rival.size() >= DARTS_PER_TURN:
		_finish_leg()


func _pop_label(at: Vector3, s: Array) -> void:
	var l := Label3D.new()
	l.text = s[1] if int(s[0]) > 0 else tr("DARTS_MISS")
	l.font_size = 64
	l.pixel_size = 0.0012
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color("e0b54a") if int(s[0]) >= 25 else Color("efe3c8")
	l.outline_size = 10
	l.outline_modulate = Color("2b1d16")
	l.no_depth_test = true
	add_child(l)
	l.global_position = at + Vector3.UP * 0.08 - global_basis.z * 0.05
	var tw := l.create_tween()
	tw.tween_property(l, "global_position:y", l.global_position.y + 0.18, 1.1)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.1).set_delay(0.4)
	tw.tween_callback(l.queue_free)


# ------------------------------------------------------------------ Lefty
func _rival_turn() -> void:
	if not active or turn != "rival":
		return
	for d in _darts: # the owner's darts come out before Lefty steps up
		if is_instance_valid(d):
			d.queue_free()
	_darts.clear()
	for i in DARTS_PER_TURN:
		get_tree().create_timer(0.6 + i * 1.1).timeout.connect(rival_throw)


## Lefty aims at the treble 20 mostly, sometimes the bull or the 19, with a steady but human hand.
func rival_throw() -> Dart:
	if not active or turn != "rival" or rival.size() + _flying >= DARTS_PER_TURN:
		return null
	var aim := Vector2(0.0, 0.103)
	var r := _rng.randf()
	if r > 0.85:
		aim = Vector2(sin(TAU * 11.0 / 20.0), cos(TAU * 11.0 / 20.0)) * 0.103 # T19 (ORDER[11])
	elif r > 0.65:
		aim = Vector2.ZERO
	aim += Vector2(_rng.randfn(0.0, 0.035), _rng.randfn(0.0, 0.035))
	var from := _rival.global_transform * Vector3(0.18, 1.62, -0.3) if _rival else stand_point() + Vector3.UP * 1.6
	var target := face_point(aim)
	var flight := from.distance_to(target) / RIVAL_SPEED
	var vel := (target - from) / flight + Vector3.UP * 0.5 * Dart.GRAVITY * flight
	var dart := _spawn_dart(GREEN)
	dart.launch(from, vel)
	dart.landed.connect(_landed.bind("rival"), CONNECT_ONE_SHOT)
	_flying += 1
	if _rival:
		_rival.pose = CharacterVisual.Pose.SERVE
	Game.sfx("whoosh", from, -18.0, 1.6)
	return dart


func _finish_leg() -> void:
	turn = "done"
	var a := total(you)
	var b := total(rival)
	Game.finish_minigame("darts", a)
	if a > b:
		Game.notify_minor(tr("DARTS_WIN") % [a, b])
	elif a < b:
		Game.notify_minor(tr("DARTS_LOSE") % [b, a])
	else:
		Game.notify_minor(tr("DARTS_DRAW") % a)
	Game.sfx("success" if a > b else "grumble", global_position, -8.0)
	if _rival:
		_rival.pose = CharacterVisual.Pose.LAUGH if a < b else CharacterVisual.Pose.CHEER
	_update_board()


# ------------------------------------------------------------------ chalk and HUD
func _line(throws: Array) -> String:
	var parts := PackedStringArray()
	for t: Array in throws:
		parts.append(t[1])
	return "%s  = %d" % [" ".join(parts), total(throws)] if not throws.is_empty() else "..."


func _update_board() -> void:
	if _score_label == null:
		return
	_score_label.text = "%s\n%s %s\n%s %s\n%s %d" % [tr("MG_DARTS").to_upper(), tr("DARTS_YOU"), _line(you), tr("DARTS_RIVAL"), _line(rival),
		tr("DARTS_BEST"), int(Game.minigame_best.get("darts", 0))]


func _hud_build() -> void:
	if _hud:
		return
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	box.offset_top = -230
	box.offset_bottom = -120 # above the hotbar
	box.offset_left = -260
	box.offset_right = 260
	box.alignment = BoxContainer.ALIGNMENT_END
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(box)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(260, 14)
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bg := ColorRect.new()
	bg.color = Color(0.17, 0.11, 0.09, 0.8)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bar.add_child(bg)
	_bar_fill = ColorRect.new()
	_bar_fill.position = Vector2(2, 2)
	_bar_fill.size = Vector2(0, 10)
	_bar.add_child(_bar_fill)
	box.add_child(_bar)
	_hint = UITheme.label("", UITheme.FS_BODY)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_color_override("font_outline_color", UITheme.INK)
	_hint.add_theme_constant_override("outline_size", 6)
	box.add_child(_hint)


func _hud_update() -> void:
	if _hud == null:
		return
	_bar.visible = turn == "you"
	_bar_fill.size.x = 256.0 * (power if charging else 0.0)
	_bar_fill.color = UITheme.SAGE.lerp(UITheme.BRICK, power)
	match turn:
		"you":
			_hint.text = tr("DARTS_TURN") % (DARTS_PER_TURN - you.size() - _flying)
		"rival":
			_hint.text = tr("DARTS_RIVAL_TURN")
		"done":
			_hint.text = tr("DARTS_AGAIN")
