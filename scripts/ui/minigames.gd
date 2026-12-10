class_name Minigames
## Two short, replayable skill activities for the saloon wall: Darts (timing and precision) and
## Memory (card pairs, V8 deck). No stakes and no betting: rewards are XP, best scores and a small
## house prize. Each registers its result through Game.finish_minigame().

const PRIZE_DIV := 10 ## house prize = score / 10 dollars


static func open(ui: GameUI, kind: String) -> void:
	var box := ui._open_modal("minigame")
	box.get_parent().custom_minimum_size.x = 520
	var game: Control = DartsGame.new() if kind == "darts" else MemoryGame.new()
	game.ui = ui
	box.add_child(UITheme.title(TranslationServer.translate("MG_" + kind.to_upper()), 32))
	var hint := UITheme.label(TranslationServer.translate("MG_%s_HINT" % kind.to_upper()), 15, Color(UITheme.CREAM, 0.75))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(hint)
	game.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(game)
	game.status = UITheme.label("", 20, UITheme.GOLD)
	box.add_child(game.status)
	box.add_child(UITheme.button(TranslationServer.translate("SHOP_CLOSE"), ui.close_modal))
	game.start()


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
