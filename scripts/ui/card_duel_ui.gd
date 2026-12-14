class_name CardDuelUI
extends VBoxContainer
## The green felt, close up: Twenty-One against one card room regular (CardDuel), no stakes. The regular's
## cards on top (his second one face down until he plays), the owner's below, Hit / Stand, and the regular
## talking all along in his own voice (CARDS_<ID>_<EVENT>_n). A won match is remembered (Game story flags),
## counts for the house challenges and the session streak, and gives XP; nothing is ever wagered.

const CARD := Vector2(74, 104)
## Lines per regular and event in strings.csv (CARDS_<ID>_<EVENT>_1..n).
const LINES := {"DEAL": 2, "HAND_WON": 2, "HAND_LOST": 2, "BUST": 1, "MATCH_WON": 1, "MATCH_LOST": 1}

static var streak := 0 ## matches won in a row in the card room (this session)
static var talk := SituationGate.new() ## line memory, so a regular does not repeat himself

var ui: GameUI
var duel := CardDuel.new()
var on_result: Callable
var _quip: Label
var _them_row: HBoxContainer
var _you_row: HBoxContainer
var _them_val: Label
var _you_val: Label
var _score: Label
var _status: Label
var _buttons: HBoxContainer
var _rng := RandomNumberGenerator.new()


static func open(u: GameUI, rival_id: String, result_cb := Callable()) -> CardDuelUI:
	var box := u._open_modal("minigame")
	box.get_parent().custom_minimum_size.x = 640
	var name_text := TranslationServer.translate(String(CardDuel.REGULARS[rival_id].name))
	UITheme.header(box, TranslationServer.translate("CARDS_GAME"), TranslationServer.translate("CARDS_GAME_HINT") % name_text)
	if rival_id == "brimstone": # the one game that is played for something: his pact
		box.add_child(UITheme.chip(TranslationServer.translate("CARDS_STAKES_PACT"), UITheme.BRICK))
	else:
		box.add_child(UITheme.chip(TranslationServer.translate("MG_NO_STAKES"), UITheme.SAGE))
	box.get_child(-1).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var v := CardDuelUI.new()
	v.ui = u
	v.on_result = result_cb
	box.add_child(v)
	Services._footer(box, u)
	v.begin(rival_id)
	return v


func begin(rival_id: String, seed_value := -1) -> void:
	_rng.randomize()
	add_theme_constant_override("separation", UITheme.SP_S)
	var name_text := tr(String(CardDuel.REGULARS[rival_id].name))
	_quip = UITheme.label("", UITheme.FS_BODY, UITheme.GOLD_HI)
	_quip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quip.custom_minimum_size.x = 580
	_quip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_quip)
	_them_val = UITheme.label("", UITheme.FS_BODY, UITheme.MUTED)
	add_child(_row_head(name_text, _them_val))
	_them_row = _cards_row()
	add_child(_them_row)
	_score = UITheme.heading("", UITheme.FS_LEAD, UITheme.CREAM)
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_score)
	_you_row = _cards_row()
	add_child(_you_row)
	_you_val = UITheme.label("", UITheme.FS_BODY, UITheme.MUTED)
	add_child(_row_head(tr("CARDS_YOU"), _you_val))
	_status = UITheme.heading("", UITheme.FS_LEAD, UITheme.GOLD)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_status)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", UITheme.SP_M)
	add_child(_buttons)
	duel.start(rival_id, seed_value)
	_say("DEAL")
	_refresh()


func _row_head(text: String, val: Label) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", UITheme.SP_S)
	h.add_child(UITheme.label(text, UITheme.FS_BODY, UITheme.CREAM))
	h.add_child(val)
	return h


func _cards_row() -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 6)
	h.custom_minimum_size.y = CARD.y
	return h


func _show_cards(row: HBoxContainer, hand: Array, hide_second: bool) -> void:
	for c: Node in row.get_children():
		row.remove_child(c)
		c.queue_free()
	for i in hand.size():
		var t := TextureRect.new()
		t.custom_minimum_size = CARD
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var hidden := hide_second and i == 1
		t.texture = Icons.tex("res://assets/ui/cards/%s.png" % ("back" if hidden else String(hand[i])))
		row.add_child(t)


## The regular's line for `event`, in his voice.
func _say(event: String) -> void:
	var key := talk.line("CARDS_%s_%s" % [duel.rival.to_upper(), event], int(LINES.get(event, 1)), _rng)
	_quip.text = "\"%s\"" % tr(key)


func _refresh() -> void:
	var playing := duel.phase == "you"
	_show_cards(_them_row, duel.them, playing)
	_show_cards(_you_row, duel.you, false)
	_you_val.text = "(%d)" % CardDuel.hand_value(duel.you)
	_them_val.text = "(?)" if playing else "(%d)" % CardDuel.hand_value(duel.them)
	_score.text = tr("CARDS_SCORE") % [duel.wins_you, duel.wins_them]
	for b: Node in _buttons.get_children():
		_buttons.remove_child(b)
		b.queue_free()
	match duel.phase:
		"you":
			_status.text = tr("CARDS_YOUR_MOVE")
			_buttons.add_child(_btn(tr("CARDS_HIT"), on_hit, "primary"))
			_buttons.add_child(_btn(tr("CARDS_STAND"), on_stand))
		"hand_over":
			_status.text = tr("CARDS_RESULT_" + duel.last.to_upper())
			_buttons.add_child(_btn(tr("CARDS_NEXT"), on_next, "primary"))
		"match_over":
			_status.text = tr("CARDS_MATCH_WIN" if duel.you_won_match() else "CARDS_MATCH_LOSE")
			_buttons.add_child(_btn(tr("CARDS_REMATCH"), on_rematch, "primary"))


func on_hit() -> void:
	duel.hit()
	Game.sfx("paper", null, -8.0, 1.1)
	if duel.phase != "you":
		_hand_over()
	_refresh()


func on_stand() -> void:
	duel.stand()
	Game.sfx("paper", null, -8.0, 0.9)
	_hand_over()
	_refresh()


func on_next() -> void:
	duel.deal()
	Game.sfx("paper", null, -8.0)
	_say("DEAL")
	_refresh()


func on_rematch() -> void:
	duel.start(duel.rival)
	_say("DEAL")
	_refresh()


func _hand_over() -> void:
	if duel.phase == "match_over":
		var won := duel.you_won_match()
		_say("MATCH_LOST" if won else "MATCH_WON")
		record(duel.rival, won)
		Game.sfx("success" if won else "grumble", null, -8.0)
		if on_result.is_valid():
			on_result.call(duel.rival, won)
		return
	match duel.last:
		"win":
			_say("HAND_LOST")
		"their_bust":
			_say("BUST")
		"lose", "bust":
			_say("HAND_WON")
		_:
			_quip.text = "\"%s\"" % tr("CARDS_PUSH_LINE")


## Books a finished match: who beat whom (story flags), the streak, the challenges, a bit of XP. No money moves.
static func record(rival_id: String, won: bool) -> void:
	if not won:
		streak = 0
		Game.set_story_flag("cards_lost_" + rival_id)
		return
	streak += 1
	Game.add_xp("minigame")
	var first := not Game.story_flag("cards_beat_" + rival_id)
	Game.set_story_flag("cards_beat_" + rival_id)
	if first:
		Game.notify_minor(TranslationServer.translate("CARDS_CH_DONE") % TranslationServer.translate(String(CardDuel.REGULARS[rival_id].name)))
	if streak >= CardDuel.STREAK_GOAL and not Game.story_flag("cards_streak"):
		Game.set_story_flag("cards_streak")
		Game.notify_minor(TranslationServer.translate("CARDS_CH_STREAK_DONE") % CardDuel.STREAK_GOAL)
	if not Game.story_flag("cards_all") and CardDuel.ORDER.all(func(id: String) -> bool: return Game.story_flag("cards_beat_" + id)):
		Game.set_story_flag("cards_all")
		Game.add_xp("minigame")
		Game.notify(TranslationServer.translate("CARDS_CH_ALL_DONE"))


func _btn(text: String, cb: Callable, variant := "secondary") -> Button:
	var b := UITheme.button(text, cb, variant)
	b.custom_minimum_size.x = 200
	return b
