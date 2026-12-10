class_name Minigames
## Two short, replayable skill activities for the saloon wall: Darts (timing and precision) and
## Memory (card pairs, V8 deck). No stakes and no betting: rewards are XP, best scores and a small
## house prize. Each registers its result through Game.finish_minigame().

const PRIZE_DIV := 10 ## house prize = score / 10 dollars


static func open(ui: GameUI, kind: String) -> void:
	var box := ui._open_modal("minigame")
	box.get_parent().custom_minimum_size.x = 760 if kind == "dominoes" else 520
	var game: Control = DartsGame.new() if kind == "darts" else (DominoGame.new() if kind == "dominoes" else MemoryGame.new())
	game.ui = ui
	UITheme.header(box, TranslationServer.translate("MG_" + kind.to_upper()), TranslationServer.translate("MG_%s_HINT" % kind.to_upper()))
	box.add_child(UITheme.chip(TranslationServer.translate("MG_NO_STAKES"), UITheme.SAGE))
	box.get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	game.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(game)
	game.status = UITheme.heading("", UITheme.FS_LEAD, UITheme.GOLD)
	game.status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(game.status)
	Services._footer(box, ui)
	game.start()


## One domino tile drawn with pips (no art needed): horizontal 64x32, `flip` swaps the halves.
class TileView extends Control:
	var tile := Vector2i.ZERO
	var selected := false
	var dim := false

	func _init(t: Vector2i, w := 64.0) -> void:
		tile = t
		custom_minimum_size = Vector2(w, w / 2.0)
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, UITheme.GOLD if selected else Color("2b2724"), true)
		draw_rect(r.grow(-2), Color("efe3c8").darkened(0.25 if dim else 0.0), true)
		draw_line(Vector2(size.x / 2, 3), Vector2(size.x / 2, size.y - 3), Color("2b2724"), 2.0)
		for half in 2:
			var n := tile.x if half == 0 else tile.y
			var c := Vector2(size.x * (0.25 + 0.5 * half), size.y / 2)
			var d := size.y * 0.24
			for pip: Vector2 in _pips(n):
				draw_circle(c + pip * d, size.y * 0.07, Color("2b2724"))

	static func _pips(n: int) -> Array[Vector2]:
		var all := {0: [], 1: [Vector2(0, 0)], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2(0, 0), Vector2(1, 1)],
			4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)], 5: [Vector2(-1, -1), Vector2(1, -1), Vector2(0, 0), Vector2(-1, 1), Vector2(1, 1)],
			6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]}
		var out: Array[Vector2] = []
		out.assign(all[n])
		return out


## Dominoes against the house: pick a tile from your hand, then the open end (or it goes straight in when only one fits).
class DominoGame extends VBoxContainer:
	var ui: GameUI
	var status: Label
	var _d := Domino.new()
	var _board: HFlowContainer
	var _hand: HFlowContainer
	var _selected := Vector2i(-1, -1)
	var _draw_btn: Button
	var _pass_btn: Button
	var _left: Button
	var _right: Button
	var _busy := false

	func start() -> void:
		add_theme_constant_override("separation", 10)
		_d.setup()
		_board = HFlowContainer.new()
		_board.custom_minimum_size = Vector2(700, 64)
		_board.alignment = FlowContainer.ALIGNMENT_CENTER
		add_child(_board)
		var ends := HBoxContainer.new()
		ends.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(ends)
		_left = UITheme.button("<", func() -> void: _put(0))
		_left.custom_minimum_size = Vector2(120, 40)
		_right = UITheme.button(">", func() -> void: _put(1))
		_right.custom_minimum_size = Vector2(120, 40)
		ends.add_child(_left)
		ends.add_child(_right)
		_hand = HFlowContainer.new()
		_hand.alignment = FlowContainer.ALIGNMENT_CENTER
		add_child(_hand)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		add_child(row)
		_draw_btn = UITheme.button(TranslationServer.translate("MG_DOM_DRAW"), _on_draw)
		_draw_btn.custom_minimum_size = Vector2(160, 40)
		_pass_btn = UITheme.button(TranslationServer.translate("MG_DOM_PASS"), _on_pass)
		_pass_btn.custom_minimum_size = Vector2(160, 40)
		row.add_child(_draw_btn)
		row.add_child(_pass_btn)
		_refresh()

	func _refresh() -> void:
		for c in _board.get_children():
			c.queue_free()
		for t: Vector2i in _d.chain:
			_board.add_child(TileView.new(t, 52.0))
		for c in _hand.get_children():
			c.queue_free()
		for t: Vector2i in _d.hands[0]:
			var v := TileView.new(t)
			v.selected = t == _selected
			v.dim = _d.fits(t).is_empty() and _d.turn == 0
			v.gui_input.connect(_on_tile.bind(t))
			_hand.add_child(v)
		var fit: Array = _d.fits(_selected) if _selected.x >= 0 else []
		_left.disabled = not fit.has(0)
		_right.disabled = not fit.has(1)
		_draw_btn.disabled = _d.turn != 0 or _d.winner >= 0 or _d.can_play(0) or _d.boneyard.is_empty()
		_pass_btn.disabled = _d.turn != 0 or _d.winner >= 0 or _d.can_play(0) or not _d.boneyard.is_empty()
		var tr := TranslationServer.translate
		if _d.winner >= 0:
			var score := _d.score()
			Game.finish_minigame("dominoes", score)
			status.text = tr("MG_DOM_END_%d" % _d.winner) + "  " + tr("MG_RESULT") % [score, Game.minigame_best.get("dominoes", 0)]
			for b: Button in [_left, _right, _draw_btn, _pass_btn]:
				b.disabled = true
		else:
			status.text = tr("MG_DOM_STATUS") % [_d.hands[1].size(), _d.boneyard.size()] + ("  " + tr("MG_DOM_YOURS") if _d.turn == 0 else "")

	func _on_tile(event: InputEvent, t: Vector2i) -> void:
		if _busy or _d.turn != 0 or _d.winner >= 0 or not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
			return
		var fit := _d.fits(t)
		if fit.is_empty():
			Game.sfx("grumble", null, -14.0)
			return
		_selected = t
		if fit.size() == 1:
			_put(fit[0])
		else:
			_refresh()

	func _put(end: int) -> void:
		if _d.play(0, _selected, end):
			Game.sfx("thud", null, -10.0)
			_selected = Vector2i(-1, -1)
			_refresh()
			_house()

	func _on_draw() -> void:
		_d.draw(0)
		Game.sfx("paper", null, -8.0)
		_refresh()

	func _on_pass() -> void:
		_d.pass_turn(0)
		_refresh()
		_house()

	func _house() -> void:
		_busy = true
		while _d.turn == 1 and _d.winner < 0 and is_inside_tree():
			await get_tree().create_timer(0.6).timeout
			if not is_inside_tree():
				return
			_d.house_step()
			Game.sfx("thud", null, -14.0)
			_refresh()
		_busy = false


class DartsGame extends Control:
	const R := 200.0 ## board radius in pixels (inside the wooden rim)
	var ui: GameUI
	var status: Label
	var _t := 0.0
	var _throws: Array[int] = []
	var _marks: Array[Vector2] = []
	var _done := false
	var _board: TextureRect

	func start() -> void:
		custom_minimum_size = Vector2(440, 440)
		_board = TextureRect.new()
		_board.texture = Icons.tex("res://assets/ui/cards/dartboard.png")
		_board.custom_minimum_size = Vector2(440, 440)
		_board.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_board.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_board)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_update_status()

	func _aim() -> Vector2:
		var k := 1.3 + _throws.size() * 0.5 # the crosshair speeds up with every dart
		return size / 2.0 + Vector2(sin(_t * k) * 0.85, sin(_t * k * 1.37 + 1.1) * 0.85) * R

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_throw()

	func _unhandled_key_input(event: InputEvent) -> void:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			_throw()

	static func score_at(d: float) -> int: # d: distance from the centre as a fraction of the radius
		if d < 0.1: return 50
		if d < 0.35: return 25
		if d < 0.65: return 15
		if d < 0.9: return 10
		if d < 1.0: return 5
		return 0

	func _throw() -> void:
		if _done:
			return
		var p := _aim()
		var s := score_at((p - size / 2.0).length() / R)
		_throws.append(s)
		_marks.append(p)
		Game.sfx("thud", null, -6.0)
		if _throws.size() == 3:
			_done = true
			var total := 0
			for v in _throws:
				total += v
			Game.finish_minigame("darts", total)
			status.text = TranslationServer.translate("MG_RESULT") % [total, Game.minigame_best.get("darts", 0)]
		else:
			_update_status()

	func _update_status() -> void:
		status.text = TranslationServer.translate("MG_DARTS_LEFT") % (3 - _throws.size())

	func _draw() -> void:
		for i in _marks.size():
			draw_circle(_marks[i], 7.0, Color("2b1d14"))
			draw_circle(_marks[i], 4.0, Color("e0b54a"))
		if not _done:
			var a := _aim()
			draw_arc(a, 14.0, 0.0, TAU, 20, Color("fff2cc"), 2.5)
			draw_line(a - Vector2(20, 0), a + Vector2(20, 0), Color("fff2cc"), 2.0)
			draw_line(a - Vector2(0, 20), a + Vector2(0, 20), Color("fff2cc"), 2.0)


class MemoryGame extends GridContainer:
	var ui: GameUI
	var status: Label
	var _cards: Array[Dictionary] = [] # {id, button, up, done}
	var _open: Array[int] = []
	var _moves := 0
	var _locked := false

	func start() -> void:
		columns = 4
		add_theme_constant_override("h_separation", 10)
		add_theme_constant_override("v_separation", 10)
		var deck: Array[String] = []
		for su in ["clubs", "spades", "hearts", "diamonds"]:
			for r in ["a", "2", "3", "4", "5", "6", "7", "8", "9", "10", "j", "q", "k"]:
				deck.append("%s_%s" % [su, r])
		deck.shuffle()
		var ids: Array[String] = []
		for i in 6:
			ids.append(deck[i])
			ids.append(deck[i])
		ids.shuffle()
		for i in ids.size():
			var b := TextureButton.new()
			b.custom_minimum_size = Vector2(96, 132)
			b.ignore_texture_size = true
			b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
			b.texture_normal = Icons.tex("res://assets/ui/cards/back.png")
			b.pressed.connect(_flip.bind(i))
			add_child(b)
			_cards.append({"id": ids[i], "button": b, "up": false, "done": false})
		_update()

	func _update() -> void:
		status.text = TranslationServer.translate("MG_MOVES") % _moves

	func _show(i: int, up: bool) -> void:
		var c := _cards[i]
		c.up = up
		var b: TextureButton = c.button
		b.texture_normal = Icons.tex("res://assets/ui/cards/%s.png" % c.id) if up else Icons.tex("res://assets/ui/cards/back.png")
		b.pivot_offset = b.size / 2.0
		b.scale = Vector2(0.1, 1.0) # flip: squash then open
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.14)
		Game.sfx("paper", null, -8.0)

	func _flip(i: int) -> void:
		if _locked or _cards[i].up or _cards[i].done:
			return
		_show(i, true)
		_open.append(i)
		if _open.size() < 2:
			return
		_moves += 1
		_update()
		var a := _open[0]
		var b := _open[1]
		_open.clear()
		_locked = true
		await get_tree().create_timer(0.7).timeout
		if _cards[a].id == _cards[b].id:
			_cards[a].done = true
			_cards[b].done = true
			Game.sfx("coin", null, -8.0)
			for k in [a, b]:
				(_cards[k].button as TextureButton).modulate = Color(0.6, 1.0, 0.6)
		else:
			_show(a, false)
			_show(b, false)
		_locked = false
		if _cards.all(func(c: Dictionary) -> bool: return c.done):
			var score := maxi(10, 100 - (_moves - 6) * 8)
			Game.finish_minigame("memory", score)
			status.text = TranslationServer.translate("MG_RESULT") % [score, Game.minigame_best.get("memory", 0)]
