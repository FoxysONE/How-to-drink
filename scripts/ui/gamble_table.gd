class_name GambleTable
extends Control
## The cellar casino, in the world (owner 2026-12-14: "un vrai gambling", short rounds, a real 3D table with the
## others around it). The camera sits down at the game: Sam's dice roll on his barrel, the ball spins in the
## roulette wheel, the blackjack cards are dealt on the green felt to the owner, the three regulars and the
## dealer. A small panel at the bottom holds the stake (chips, ALL IN at any time), the bet and the play buttons.
## Rules and payouts: Gamble. Money moves through Game.gamble the moment an outcome is decided (the animation only
## shows it), so leaving mid-roll changes nothing; leaving a blackjack hand before it is played loses the stake
## already on the felt, as at any table. GameUI modal (adopt_modal): Escape or "Leave" closes it.
## Usage: `GambleTable.open(ui, cellar, "dice" | "roulette" | "blackjack")`.

const CHIPS := [5, 25, 100]
const SPIN_TIME := 4.0
const DIE := 0.032
const CARD_W := 0.09
const POCKET_IN := 0.17   ## roulette pocket ring (m from the wheel centre)
const POCKET_OUT := 0.25
## Roulette betting pads on the felt: bet -> offset from SaloonCellar.ROULETTE (x, z), on the right of the wheel.
const PADS := {"red": Vector2(0.1, 0.13), "black": Vector2(0.24, 0.13), "green": Vector2(0.38, 0.13), "number": Vector2(0.52, 0.13),
	"even": Vector2(0.1, -0.13), "odd": Vector2(0.24, -0.13), "low": Vector2(0.38, -0.13), "high": Vector2(0.52, -0.13)}
const PAD_COLOR := {"red": Color("9b2a22"), "black": Color("1d1a18"), "green": Color("2f6b3a")}

var ui: GameUI
var cellar: SaloonCellar
var kind := ""            ## dice | roulette | blackjack | poker (five-card draw against the dealer)
var cam: Camera3D
var stake := 25           ## what the next round puts on the table (kept between rounds, clamped to the cash)
var busy := false         ## an animation is running: no button
var bet := "red"          ## roulette: Gamble.ROULETTE_BETS or "n<number>"
var number := 17          ## roulette straight-up number
var last_net := 0         ## money won (+) or lost (-) by the last round, stake included
var rng := RandomNumberGenerator.new()
var _props: Node3D        ## what this table put in the cellar (dice, ball, chips, cards): freed on leave
var _status: Label
var _money: Label
var _stake_label: Label
var _chip_row: HBoxContainer
var _bets: HFlowContainer
var _actions: HBoxContainer
# blackjack
var shoe := CardDuel.new()
var hands := {}           ## seat ("you", "dealer", regular ids) -> Array of card ids
var phase := "bet"        ## blackjack: bet | play
var _on_felt := 0         ## blackjack stake of the hand being played
var _cards := {}          ## seat -> Array of Sprite3D shown
var _tags := {}           ## seat -> Label3D over the hand
var _swap := []           ## poker: indices of the owner's cards to throw away at the draw


static func open(u: GameUI, c: SaloonCellar, table_kind: String) -> GambleTable:
	var t := GambleTable.new()
	t.ui = u
	t.cellar = c
	t.kind = table_kind
	u.adopt_modal(t, "minigame")
	t._build()
	return t


func _build() -> void:
	rng.randomize()
	shoe.rng.randomize()
	_props = Node3D.new()
	_props.name = "GambleProps"
	cellar.add_child(_props)
	cam = Camera3D.new()
	cam.fov = 70.0 if kind in ["blackjack", "poker"] else 55.0 # wide at the felt: the own cards and the faces around
	cam.near = 0.03
	cellar.add_child(cam)
	cam.transform = _view()
	cam.make_current()
	_panel()
	_status.text = tr("GB_PLACE")
	if kind == "roulette":
		_place_ball()
	_refresh()


func _process(_delta: float) -> void:
	if cam and not cam.current: # the talk that opened us hands its camera back after we took over
		cam.make_current()


func _exit_tree() -> void:
	if kind in ["blackjack", "poker"] and cellar:
		cellar.show_felt_cards(true)
	if is_instance_valid(_props):
		_props.queue_free()
	if is_instance_valid(cam):
		cam.queue_free()
	var p := cellar.world.player if cellar and cellar.world else null
	if p and is_instance_valid(p.camera):
		p.camera.make_current()


## Where the camera sits for each game (cellar coordinates).
func _view() -> Transform3D:
	var at: Vector3
	var look: Vector3
	match kind:
		"dice":
			at = SaloonCellar.DICE_BARREL + Vector3(-0.85, 0.75, -0.7)
			look = SaloonCellar.DICE_BARREL + Vector3(0.05, -0.3, 0.3)
		"roulette":
			at = SaloonCellar.ROULETTE + Vector3(0.12, 1.85, 1.05)
			look = SaloonCellar.ROULETTE + Vector3(0.1, 0.45, -0.25)
		_:
			at = SaloonCellar.CARD_TABLE + Vector3(-1.0, 1.35, 0.0) # high enough that the own hand clears the panel
			look = SaloonCellar.CARD_TABLE + Vector3(0.2, 0.5, 0.0)
	return Transform3D(Basis.IDENTITY, at).looking_at(look, Vector3.UP)


# ------------------------------------------------------------------ the panel at the bottom
func _panel() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel := PanelContainer.new()
	add_child(panel)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_bottom = -18
	panel.custom_minimum_size.x = 760
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", UITheme.SP_S)
	panel.add_child(box)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UITheme.SP_L)
	box.add_child(top)
	var title := UITheme.heading(_title(), UITheme.FS_H3, UITheme.GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	_money = UITheme.heading("", UITheme.FS_LEAD, UITheme.BRASS)
	top.add_child(_money)
	var hint := UITheme.label(tr("GB_%s_HINT" % kind.to_upper()), UITheme.FS_SMALL, UITheme.MUTED)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 740
	box.add_child(hint)
	_status = UITheme.heading("", UITheme.FS_LEAD, UITheme.CREAM)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	_chip_row = HBoxContainer.new()
	_chip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_chip_row.add_theme_constant_override("separation", UITheme.SP_S)
	box.add_child(_chip_row)
	_bets = HFlowContainer.new()
	_bets.alignment = FlowContainer.ALIGNMENT_CENTER
	_bets.add_theme_constant_override("h_separation", UITheme.SP_XS)
	box.add_child(_bets)
	_actions = HBoxContainer.new()
	_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions.add_theme_constant_override("separation", UITheme.SP_M)
	box.add_child(_actions)


func _title() -> String:
	if kind == "dice":
		return tr("GB_DICE") % tr("DICE_NAME")
	return tr("GB_" + kind.to_upper())


func _refresh() -> void:
	var can_bet := not busy and (kind not in ["blackjack", "poker"] or phase == "bet")
	if can_bet: # not while the stake is on the table: the cash is down by it, the next round keeps it
		stake = clampi(stake, 0, maxi(Game.money, 0))
	if not busy: # mid-round the cash shows the stake gone, not yet the outcome
		_money.text = tr("LEDGER_MONEY") % Game.money
	_clear(_chip_row)
	_stake_label = UITheme.heading(tr("GB_STAKE") % (_on_felt if phase == "play" else stake), UITheme.FS_LEAD, UITheme.GOLD_HI)
	_stake_label.custom_minimum_size.x = 150
	_chip_row.add_child(_stake_label)
	for c: int in CHIPS:
		_chip_row.add_child(_btn("+%d" % c, add_chip.bind(c), "secondary", not can_bet))
	_chip_row.add_child(_btn(tr("GB_ALL_IN"), all_in, "danger", not can_bet))
	_chip_row.add_child(_btn(tr("GB_CLEAR"), func() -> void: stake = 0; _refresh(), "ghost", not can_bet))
	_clear(_bets)
	if kind == "roulette":
		for b: String in Gamble.ROULETTE_BETS:
			_bets.add_child(_btn(tr("GB_" + b.to_upper()), pick_bet.bind(b), "primary" if bet == b else "secondary", busy))
		_bets.add_child(_btn("-", func() -> void: number = posmod(number - 1, 37); pick_bet("n%d" % number), "ghost", busy))
		_bets.add_child(_btn(tr("GB_NUMBER") % number, pick_bet.bind("n%d" % number), "primary" if bet.begins_with("n") else "secondary", busy))
		_bets.add_child(_btn("+", func() -> void: number = posmod(number + 1, 37); pick_bet("n%d" % number), "ghost", busy))
	_clear(_actions)
	match kind:
		"dice":
			_actions.add_child(_btn(tr("GB_ROLL"), roll, "primary", busy, 220.0))
		"roulette":
			_actions.add_child(_btn(tr("GB_SPIN"), spin, "primary", busy, 220.0))
		"poker":
			if phase == "play":
				for i in 5: # one toggle per card, left to right as dealt
					var swap: bool = i in _swap
					_bets.add_child(_btn(tr("POKER_SWAP" if swap else "POKER_KEEP") % (i + 1), toggle_swap.bind(i), "danger" if swap else "secondary", busy, 120.0))
				_actions.add_child(_btn(tr("POKER_DRAW") % _swap.size(), poker_draw, "primary", busy, 220.0))
			else:
				_actions.add_child(_btn(tr("GB_DEAL"), poker_deal, "primary", busy, 220.0))
		_:
			if phase == "play":
				_actions.add_child(_btn(tr("CARDS_HIT"), hit, "primary", busy, 220.0))
				_actions.add_child(_btn(tr("CARDS_STAND"), stand, "secondary", busy, 220.0))
			else:
				_actions.add_child(_btn(tr("GB_DEAL"), deal, "primary", busy, 220.0))
	_actions.add_child(_btn(tr("GB_LEAVE"), ui.close_modal, "ghost", false, 220.0))
	if not busy:
		ui._focus_first.call_deferred(_actions)


func add_chip(c: int) -> void:
	stake += c
	Game.sfx("coin", null, -12.0)
	_refresh()


func all_in() -> void:
	stake = maxi(Game.money, 0)
	Game.sfx("coin", null, -8.0, 0.9)
	_refresh()


func pick_bet(b: String) -> void:
	bet = b
	_refresh()


## Puts the stake on the table (taken from the cash at once). False when there is nothing to play.
func _take_stake() -> bool:
	if stake <= 0 or stake > Game.money:
		_status.text = tr("GB_NO_STAKE")
		return false
	Game.gamble(-stake)
	_money.text = tr("LEDGER_MONEY") % Game.money
	return true


## Pays what the round gives back and says so.
func _settle(staked: int, ret: float) -> void:
	var back := Gamble.payout(staked, ret)
	if back > 0:
		Game.gamble(back)
	last_net = back - staked


func _say_result() -> void:
	if last_net > 0:
		_status.text = tr("GB_WON") % last_net
		Game.sfx("success", null, -8.0)
	elif last_net == 0:
		_status.text = tr("GB_PUSH")
	else:
		_status.text = tr("GB_LOST") % -last_net
		Game.sfx("grumble", null, -8.0)


func _wait(t: float) -> bool:
	await get_tree().create_timer(t).timeout
	return is_inside_tree()


# ------------------------------------------------------------------ dice (against Sam, on his barrel)
func roll() -> void:
	if busy or not _take_stake():
		return
	var staked := stake
	var you := [rng.randi_range(1, 6), rng.randi_range(1, 6)]
	var them := [rng.randi_range(1, 6), rng.randi_range(1, 6)]
	var a: int = you[0] + you[1]
	var b: int = them[0] + them[1]
	_settle(staked, Gamble.dice_return(a, b))
	busy = true
	_status.text = ""
	_refresh()
	_clear(_props)
	var B := SaloonCellar.DICE_BARREL
	await _throw_pair(you, B + Vector3(-0.55, 0.35, -0.45), [B + Vector3(-0.07, 0, -0.1), B + Vector3(0.03, 0, -0.13)])
	if not await _wait(0.35):
		return
	_status.text = tr("GB_DICE_YOU") % a
	await _throw_pair(them, B + Vector3(0.0, 0.45, 0.7), [B + Vector3(-0.04, 0, 0.1), B + Vector3(0.08, 0, 0.05)])
	if not await _wait(0.3):
		return
	_status.text = tr("GB_DICE_RESULT") % [a, tr("DICE_NAME"), b]
	busy = false
	var quip := tr("DICE_SAM_" + ("PUSH" if a == b else ("WIN" if a > b else "LOSE")))
	_say_result()
	_status.text = "%s   \"%s\"\n%s" % [tr("GB_DICE_RESULT") % [a, tr("DICE_NAME"), b], quip, _status.text]
	_refresh()


func _throw_pair(values: Array, from: Vector3, spots: Array) -> void:
	var tw: Tween
	for i in 2:
		var d := make_die(DIE)
		_props.add_child(d)
		d.position = from
		var to: Vector3 = spots[i] + Vector3(0, DIE / 2.0, 0)
		var end_q := (Basis(Vector3.UP, rng.randf() * TAU) * face_up(int(values[i]))).get_rotation_quaternion()
		var spin := Vector3(rng.randf_range(9, 15), rng.randf_range(-6, 6), rng.randf_range(9, 15))
		tw = _props.create_tween()
		tw.tween_method(func(t: float) -> void:
			d.position = from.lerp(to, t) + Vector3.UP * sin(PI * t) * 0.1
			d.quaternion = Quaternion.from_euler(spin * t).slerp(end_q, smoothstep(0.55, 1.0, t)),
			0.0, 1.0, 0.65 + i * 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	Game.sfx("thud", null, -12.0, 1.7)
	await tw.finished
	Game.sfx("thud", null, -14.0, 2.0)


## A bone die `s` metres wide, its pips modelled; 1 up, 6 down, 2 towards +Z, 5 -Z, 3 +X, 4 -X.
static func make_die(s: float) -> Node3D:
	var root := Node3D.new()
	var cube := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * s
	cube.mesh = bm
	cube.material_override = Visuals.material(Color("efe6d2"))
	root.add_child(cube)
	var pip := SphereMesh.new()
	pip.radius = s * 0.1
	pip.height = s * 0.2
	pip.radial_segments = 8
	pip.rings = 4
	var ink := Visuals.material(Color("1c1512"))
	var faces := {1: Vector3.UP, 6: Vector3.DOWN, 2: Vector3.BACK, 5: Vector3.FORWARD, 3: Vector3.RIGHT, 4: Vector3.LEFT}
	var dots := {1: [Vector2(0, 0)], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
		4: [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)],
		5: [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1), Vector2(0, 0)],
		6: [Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)]}
	for v: int in faces:
		var n: Vector3 = faces[v]
		var t1 := n.cross(Vector3.UP if absf(n.y) < 0.5 else Vector3.RIGHT).normalized()
		var t2 := n.cross(t1)
		for uv: Vector2 in dots[v]:
			var m := MeshInstance3D.new()
			m.mesh = pip
			m.material_override = ink
			m.position = n * (s * 0.47) + (t1 * uv.x + t2 * uv.y) * s * 0.26
			root.add_child(m)
	return root


## The rotation that puts face `v` of make_die on top.
static func face_up(v: int) -> Basis:
	match v:
		6: return Basis(Vector3.RIGHT, PI)
		2: return Basis(Vector3.RIGHT, -PI / 2)
		5: return Basis(Vector3.RIGHT, PI / 2)
		3: return Basis(Vector3.BACK, PI / 2)
		4: return Basis(Vector3.BACK, -PI / 2)
	return Basis.IDENTITY


# ------------------------------------------------------------------ roulette (the croupier's wheel)
## The wheel as the cellar builds it: a wooden bowl, the turning head ("Wheel": 37 coloured pockets with their
## numbers, brass cone) and a "BallPivot" left free for the ball. Origin = the table top under the wheel.
static func make_wheel() -> Node3D:
	var root := Node3D.new()
	var bowl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 0.27
	cm.height = 0.07
	bowl.mesh = cm
	bowl.position.y = 0.035
	bowl.material_override = Visuals.material(Color("4a2c1a"))
	root.add_child(bowl)
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position.y = 0.072
	root.add_child(wheel)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := TAU / Gamble.WHEEL.size()
	for i in Gamble.WHEEL.size():
		var n: int = Gamble.WHEEL[i]
		st.set_color({"red": Color("a3271f"), "black": Color("1b1716"), "green": Color("2e7a3c")}[Gamble.color_of(n)])
		var a0 := (i - 0.5) * step
		var a1 := (i + 0.5) * step
		var q := [Vector3(POCKET_IN, 0, 0).rotated(Vector3.UP, a0), Vector3(POCKET_OUT, 0, 0).rotated(Vector3.UP, a0),
			Vector3(POCKET_OUT, 0, 0).rotated(Vector3.UP, a1), Vector3(POCKET_IN, 0, 0).rotated(Vector3.UP, a1)]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.add_vertex(q[k])
		var l := Label3D.new()
		l.text = str(n)
		l.font_size = 28
		l.pixel_size = 0.0007
		l.outline_size = 0
		l.modulate = Color("f2e6cf")
		l.transform = Transform3D(Basis(Vector3.UP, i * step - PI / 2) * Basis(Vector3.RIGHT, -PI / 2),
			Vector3(0.232, 0.002, 0).rotated(Vector3.UP, i * step))
		wheel.add_child(l)
	var ring := MeshInstance3D.new()
	ring.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.45
	ring.material_override = mat
	wheel.add_child(ring)
	var cone := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 0.035
	cc.bottom_radius = POCKET_IN
	cc.height = 0.05
	cone.mesh = cc
	cone.position.y = 0.025
	cone.material_override = Visuals.material(Color("c29a4b"))
	wheel.add_child(cone)
	var pivot := Node3D.new()
	pivot.name = "BallPivot"
	pivot.position.y = 0.083
	root.add_child(pivot)
	return root


func _place_ball() -> void:
	var pivot := cellar.roulette.get_node("BallPivot") as Node3D
	for c: Node in pivot.get_children():
		c.queue_free()
	var ball := MeshInstance3D.new()
	ball.name = "Ball"
	var sm := SphereMesh.new()
	sm.radius = 0.011
	sm.height = 0.022
	ball.mesh = sm
	ball.material_override = Visuals.material(Color("f4f1ea"))
	ball.position = Vector3(0.21, 0, 0)
	pivot.add_child(ball)


func spin() -> void:
	if busy or not _take_stake():
		return
	var staked := stake
	var idx := rng.randi() % Gamble.WHEEL.size()
	var n: int = Gamble.WHEEL[idx]
	_settle(staked, Gamble.roulette_return(bet, n))
	busy = true
	_status.text = tr("GB_RIEN")
	_refresh()
	_clear(_props)
	_chips_on(PADS["number" if bet.begins_with("n") else bet], staked)
	var wheel := cellar.roulette.get_node("Wheel") as Node3D
	var pivot := cellar.roulette.get_node("BallPivot") as Node3D
	var ball := pivot.get_node("Ball") as Node3D
	var w0 := fmod(wheel.rotation.y, TAU)
	var w1 := w0 + TAU * 2.0 + rng.randf() * TAU
	var b1 := w1 + idx * TAU / Gamble.WHEEL.size()
	Game.sfx("thud", null, -18.0, 0.6)
	var tw := _props.create_tween()
	tw.tween_method(func(t: float) -> void:
		var e := 1.0 - pow(1.0 - t, 3.0)
		wheel.rotation.y = lerpf(w0, w1, e)
		pivot.rotation.y = b1 + TAU * 5.0 * (1.0 - e)
		var drop := smoothstep(0.6, 0.93, t)
		ball.position = Vector3(lerpf(0.275, (POCKET_IN + POCKET_OUT) / 2.0, drop), absf(sin(t * 60.0)) * 0.012 * drop * (1.0 - drop) * 4.0, 0),
		0.0, 1.0, SPIN_TIME)
	await tw.finished
	Game.sfx("thud", null, -16.0, 2.2)
	if not is_inside_tree():
		return
	busy = false
	_say_result()
	_status.text = "%s\n%s" % [tr("GB_BALL") % [n, tr("GB_COL_" + Gamble.color_of(n).to_upper())], _status.text]
	_refresh()


## A stack of chips worth `amount` on the pad at `at` (offset from SaloonCellar.ROULETTE).
func _chips_on(at: Vector2, amount: int) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = 0.018
	cm.bottom_radius = 0.018
	cm.height = 0.005
	var n := clampi(ceili(amount / 25.0), 1, 14)
	for i in n:
		var c := MeshInstance3D.new()
		c.mesh = cm
		c.material_override = Visuals.material([Color("c29a4b"), Color("a3271f"), Color("e8e0cc")][i % 3])
		c.position = SaloonCellar.ROULETTE + Vector3(at.x, 0.866 + i * 0.0052, at.y)
		_props.add_child(c)
	Game.sfx("coin", null, -10.0)


# ------------------------------------------------------------------ blackjack (the dealer, the three regulars and you)
func _seats() -> Array:
	return ["you", "dealer"] if kind == "poker" else ["you"] + CardDuel.ORDER + ["dealer"]


func _seat_dir(seat: String) -> Vector3:
	var i := 0
	if seat == "dealer":
		i = SaloonCellar.DEALER_SEAT
	elif seat != "you":
		i = int(CardDuel.REGULARS[seat].seat)
	return SaloonCellar.seat_dir(i)


func deal() -> void:
	if busy or phase != "bet" or not _take_stake():
		return
	_on_felt = stake
	cellar.show_felt_cards(false)
	busy = true
	_status.text = ""
	_clear(_props)
	_cards.clear()
	_tags.clear()
	hands.clear()
	if shoe.deck.size() < 20:
		shoe._shuffle()
	for s: String in _seats():
		hands[s] = []
	phase = "play"
	_refresh()
	for r in 2:
		for s: String in _seats():
			hands[s].append(shoe.draw())
			await _show_hand(s)
			if not is_inside_tree():
				return
	_tag("you", str(CardDuel.hand_value(hands.you)))
	if Gamble.is_blackjack(hands.you) or Gamble.is_blackjack(hands.dealer):
		await _finish()
		return
	busy = false
	_status.text = tr("CARDS_YOUR_MOVE")
	_refresh()


func hit() -> void:
	if busy or phase != "play":
		return
	busy = true
	_refresh()
	hands.you.append(shoe.draw())
	await _show_hand("you")
	if not is_inside_tree():
		return
	var v := CardDuel.hand_value(hands.you)
	_tag("you", str(v))
	if v >= CardDuel.TARGET:
		await _finish()
		return
	busy = false
	_refresh()


func stand() -> void:
	if busy or phase != "play":
		return
	busy = true
	_refresh()
	await _finish()


## Plays the hand out: the regulars draw to their nerve, the dealer to 17; the owner is paid at once, then the
## table shows it card by card.
func _finish() -> void:
	for id: String in CardDuel.ORDER:
		while CardDuel.hand_value(hands[id]) < int(CardDuel.REGULARS[id].stand):
			hands[id].append(shoe.draw())
	while CardDuel.hand_value(hands.dealer) < 17:
		hands.dealer.append(shoe.draw())
	var staked := _on_felt
	_settle(staked, Gamble.blackjack_return(hands.you, hands.dealer))
	phase = "bet"
	_on_felt = 0
	for id: String in CardDuel.ORDER:
		await _show_hand(id)
		if not is_inside_tree():
			return
	await _flip(_cards.dealer[1], String(hands.dealer[1]))
	await _show_hand("dealer")
	if not is_inside_tree():
		return
	for s: String in _seats():
		var v := CardDuel.hand_value(hands[s])
		var word := ""
		if v > CardDuel.TARGET:
			word = tr("GB_TAG_BUST")
		elif Gamble.is_blackjack(hands[s]):
			word = tr("GB_TAG_BJ")
		if s != "dealer":
			var ret := Gamble.blackjack_return(hands[s], hands.dealer)
			word += (" " if word != "" else "") + tr("GB_TAG_WIN" if ret > 1.0 else ("GB_TAG_PUSH" if ret == 1.0 else "GB_TAG_LOSE"))
		_tag(s, "%d  %s" % [v, word])
	busy = false
	_say_result()
	_refresh()


# ------------------------------------------------------------------ poker (Gamble.poker_*)
func poker_deal() -> void:
	if busy or phase != "bet" or not _take_stake():
		return
	_on_felt = stake
	cellar.show_felt_cards(false)
	busy = true
	_status.text = ""
	_clear(_props)
	_cards.clear()
	_tags.clear()
	hands = {"you": [], "dealer": []}
	_swap = []
	if shoe.deck.size() < 20:
		shoe._shuffle()
	phase = "play"
	_refresh()
	for r in 5:
		for s: String in _seats():
			hands[s].append(shoe.draw())
			await _show_hand(s)
			if not is_inside_tree():
				return
	_tag("you", _poker_name(hands.you))
	busy = false
	_status.text = tr("POKER_PICK")
	_refresh()


func toggle_swap(i: int) -> void:
	if busy or phase != "play":
		return
	if i in _swap:
		_swap.erase(i)
	else:
		_swap.append(i)
	_refresh()


## The draw: the owner's marked cards are replaced, the dealer draws (Gamble.dealer_discards), then both show.
func poker_draw() -> void:
	if busy or phase != "play":
		return
	busy = true
	_refresh()
	for i: int in _swap:
		hands.you[i] = shoe.draw()
	for i: int in Gamble.dealer_discards(hands.dealer):
		hands.dealer[i] = shoe.draw()
	_swap = []
	_settle(_on_felt, Gamble.poker_return(hands.you, hands.dealer))
	phase = "bet"
	_on_felt = 0
	for s: String in _seats(): # the table again, face up
		for n: Node in _cards.get(s, []):
			n.queue_free()
		_cards.erase(s)
		await _show_hand(s)
		if not is_inside_tree():
			return
	var cmp := Gamble.poker_compare(hands.you, hands.dealer)
	_tag("you", "%s  %s" % [_poker_name(hands.you), tr(["GB_TAG_LOSE", "GB_TAG_PUSH", "GB_TAG_WIN"][cmp + 1])])
	_tag("dealer", _poker_name(hands.dealer))
	busy = false
	_say_result()
	_refresh()


func _poker_name(hand: Array) -> String:
	return tr("POKER_" + String(Gamble.POKER_HANDS[int(Gamble.poker_score(hand)[0])]).to_upper())


## Deals the cards of `seat` not yet on the felt (the dealer's second one face down until _finish).
func _show_hand(seat: String) -> void:
	var shown: Array = _cards.get_or_add(seat, [])
	var hand: Array = hands[seat]
	var d := _seat_dir(seat)
	var side := d.cross(Vector3.UP)
	var deck := SaloonCellar.CARD_TABLE + SaloonCellar.seat_dir(SaloonCellar.DEALER_SEAT) * 0.3 + Vector3(0, 0.86, 0)
	while shown.size() < hand.size():
		var k := shown.size()
		var hidden := seat == "dealer" and phase == "play" and (k == 1 or kind == "poker")
		var s := Sprite3D.new()
		s.texture = load("res://assets/ui/cards/%s.png" % ("back" if hidden else String(hand[k])))
		s.pixel_size = CARD_W / maxf(1.0, float(s.texture.get_width()))
		s.axis = Vector3.AXIS_Y
		s.shaded = true
		s.rotation.y = atan2(d.x, d.z)
		_props.add_child(s)
		s.position = deck
		shown.append(s)
		var to := SaloonCellar.CARD_TABLE + d * _reach(seat) + side * (k * 0.05 - 0.04) + Vector3(0, 0.807 + k * 0.0006, 0)
		var tw := s.create_tween()
		tw.tween_property(s, "position", to, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		Game.sfx("paper", null, -10.0, rng.randf_range(0.95, 1.15))
		await tw.finished
		if not is_inside_tree():
			return


func _flip(s: Sprite3D, card: String) -> void:
	var tw := s.create_tween()
	tw.tween_property(s, "scale:x", 0.0, 0.12)
	tw.tween_callback(func() -> void: s.texture = load("res://assets/ui/cards/%s.png" % card))
	tw.tween_property(s, "scale:x", 1.0, 0.12)
	Game.sfx("paper", null, -10.0, 0.9)
	await tw.finished


## How far from the centre a seat's cards lie (the owner's closer in, above the panel).
func _reach(seat: String) -> float:
	return 0.3 if seat == "you" else 0.4


## The total (and the outcome) floating over a hand.
func _tag(seat: String, text: String) -> void:
	var l: Label3D = _tags.get(seat)
	if l == null:
		l = Label3D.new()
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.font_size = 36
		l.pixel_size = 0.0007
		l.outline_size = 8
		l.modulate = UITheme.GOLD_HI if seat == "you" else UITheme.CREAM
		l.position = SaloonCellar.CARD_TABLE + _seat_dir(seat) * _reach(seat) + Vector3(0, 0.9, 0)
		_props.add_child(l)
		_tags[seat] = l
	l.text = text


# ------------------------------------------------------------------ helpers
func _btn(text: String, cb: Callable, variant: String, disabled: bool, width := 104.0) -> Button:
	var b := UITheme.button(text, cb, variant)
	b.custom_minimum_size = Vector2(width, 40)
	b.disabled = disabled
	return b


static func _clear(n: Node) -> void:
	for c: Node in n.get_children():
		n.remove_child(c)
		c.queue_free()
