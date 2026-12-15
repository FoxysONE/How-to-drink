class_name Journal
## Quest journal (action "journal", J): the act in progress, the current objective, the notables'
## signatures, the evidence, the tonic quest steps and Ezra's payments. Read-only: everything comes from Game.story through Story.


const INK := Color("3a2618")   ## text on paper (mockup docs/ui_figma/14_journal.png)
const RED := Color("994e3b")
const DONE := Color("5f6b3e")
const FAINT := Color(0.23, 0.15, 0.09, 0.6)
const PAGE_W := 470.0


## A ledger open on the plank: left page = the act, the objective on a plank card, the signatures as stamps;
## right page = the running quests (evidence, the bank plan, the letter, the tonic, Iduna) and Ezra's payments.
static func open(ui: GameUI) -> void:
	var box := ui._open_modal("journal")
	box.get_parent().custom_minimum_size.x = PAGE_W * 2 + 120
	var act := Story.act_index(Game.day, Game.level())
	UITheme.header(box, _t("JOURNAL_TITLE"))
	var pages := HBoxContainer.new()
	pages.add_theme_constant_override("separation", 16)
	box.add_child(pages)
	var left := _page(pages, -0.6)
	var right := _page(pages, 0.5)
	left.add_child(_ink(_t("JOURNAL_ACT") % (act + 1), UITheme.FS_SMALL, RED, true))
	var name := _ink(_t(Story.ACTS[act].name), UITheme.FS_H2, INK, true)
	name.add_theme_font_override("font", UITheme.title_font())
	left.add_child(name)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme._tex("card", 20, 16.0))
	card.rotation_degrees = -0.4
	var cv := VBoxContainer.new()
	card.add_child(cv)
	cv.add_child(UITheme.overline(_t("JOURNAL_OBJECTIVE"), UITheme.GOLD))
	var obj := UITheme.label(objective_text(), UITheme.FS_BODY)
	obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj.custom_minimum_size.x = PAGE_W - 60
	cv.add_child(obj)
	left.add_child(card)
	left.add_child(_ink(_t("JOURNAL_SIGNATURES") % [Game.story.signatures.size(), Story.SIGNATURES_MAX], UITheme.FS_SMALL, INK, true))
	var stamps := HFlowContainer.new()
	stamps.add_theme_constant_override("h_separation", 10)
	stamps.add_theme_constant_override("v_separation", 10)
	for i in Story.SIGNATURES_MAX:
		var signed: bool = i < Game.story.signatures.size()
		var who := "???"
		if signed:
			var id := String(Game.story.signatures[i])
			who = String(Residents.get_data(id).get("name", id.capitalize()))
		stamps.add_child(_stamp(who, signed, -3.0 + 1.5 * (i % 5)))
	left.add_child(stamps)
	# right page
	right.add_child(_ink(_t("JOURNAL_EVIDENCE") % [Game.story.evidence.size(), Story.EVIDENCE_MAX], UITheme.FS_SMALL, INK, true))
	for id: String in Game.story.evidence:
		right.add_child(_ink("- " + _t("EVIDENCE_" + id.to_upper()), UITheme.FS_BODY, INK))
	if Game.event == "bank_robbery" and not Game.story_flag("bank_%d" % Game.day): # the Gentleman's day: the plan, step by step
		var p := Story.bank_preps(Game.story, Game.day)
		right.add_child(_ink(_t("BANK_ROB_TITLE"), UITheme.FS_SMALL, RED, true))
		var traps := Story.BANK_TRAPS.filter(func(t: String) -> bool: return p.has(t)).size()
		for st: Array in [["BANK_STEP_NOTEBOOK", p.has("notebook")], ["BANK_STEP_TRAPS", traps == Story.BANK_TRAPS.size()],
				["BANK_STEP_FLOUR", p.has("flour")], ["BANK_STEP_SHERIFF", p.has("sheriff")]]:
			var text := _t(st[0]) % [traps, Story.BANK_TRAPS.size()] if st[0] == "BANK_STEP_TRAPS" else _t(st[0])
			right.add_child(_step(text, st[1]))
	if Game.event == "love_letter" and not Game.story_flag("letter_%d" % Game.day):
		right.add_child(_ink(_t("JOURNAL_LETTER") % _t(Story.letter_clue(Game.day)[1]), UITheme.FS_BODY, RED))
	var steps := Story.tonic_steps(Game.story)
	if not steps.is_empty(): # Act II quest: one line per step, ASCII markers
		right.add_child(_ink(_t("TONIC_TITLE"), UITheme.FS_SMALL, RED, true))
		for st: Array in steps:
			var l := _step(_t(st[0]), st[1])
			if st[0] == "TONIC_END_ACCEPT":
				l.add_theme_color_override("font_color", RED)
			right.add_child(l)
	if Game.story_flag("iduna_quest"): # Sister Adaeze's recruitment
		right.add_child(_ink(_t("IDUNA_TITLE"), UITheme.FS_SMALL, RED, true))
		var n := mini(Game.iduna_count(), Game.IDUNA_MEN)
		right.add_child(_step(_t("IDUNA_STEP_MEN") % [n, Game.IDUNA_MEN], n >= Game.IDUNA_MEN))
		right.add_child(_step(_t("IDUNA_STEP_BACK"), Game.story_flag("iduna_done")))
	if not Game.story.payments.is_empty():
		right.add_child(_ink(_t("JOURNAL_PAYMENTS"), UITheme.FS_SMALL, RED, true))
		var status := ["PAY_DUE", "PAY_PAID", "PAY_MISSED"]
		for i in Story.PAYMENTS.size():
			var st := int(Game.story.payments[i])
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 14)
			var amount := _ink("%s  $%d" % [_t("JOURNAL_DAY") % Story.PAYMENTS[i][0], Story.payment_due(i, Game.story)], UITheme.FS_H3, INK, true)
			amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(amount)
			row.add_child(_stamp(_t(status[st]), st == Story.Pay.PAID, -5.0 if st == Story.Pay.PAID else 2.0, st == Story.Pay.MISSED))
			right.add_child(row)
	Services._footer(box, ui)


## One sheet of paper, slightly crooked, holding a column.
static func _page(parent: Control, tilt: float) -> VBoxContainer:
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", UITheme._tex("paper", 20, 30.0))
	paper.custom_minimum_size = Vector2(PAGE_W, 470)
	paper.rotation_degrees = tilt
	paper.resized.connect(func() -> void: paper.pivot_offset = paper.size / 2.0)
	parent.add_child(paper)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	paper.add_child(v)
	return v


static func _ink(text: String, size: int, color: Color, head := false) -> Label:
	var l := UITheme.label(text, size, color)
	if head:
		l.add_theme_font_override("font", UITheme.heading_font())
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = PAGE_W - 60
	return l


static func _step(text: String, done: bool) -> Label:
	return _ink(("[x] " if done else "[ ] ") + text, UITheme.FS_BODY, DONE if done else INK)


## A stamped tag: filled red-brown when done, a pale paper scrap otherwise (the mockup's signatures and payments).
static func _stamp(text: String, filled: bool, tilt := 0.0, danger := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme._tex("btn_danger" if danger else ("btn_primary" if filled else "keycap"), 12, 8.0))
	var l := UITheme.label(text.to_upper(), UITheme.FS_SMALL, UITheme.CREAM if filled or danger else FAINT)
	l.add_theme_font_override("font", UITheme.heading_font())
	p.add_child(l)
	p.rotation_degrees = tilt
	return p


static func objective_text() -> String:
	var key := Story.objective(Game.day, Game.story, Game.event, Game.sabotage_kind() if Game.event == "sabotage" else "")
	if key == "OBJ_SEIZED":
		return _t(key) % Story.payment_due(Story.next_payment(Game.story.payments), Game.story)
	if key == "OBJ_PAYMENT":
		var p: Array = Story.PAYMENTS[Story.next_payment(Game.story.payments)]
		return _t(key) % [Story.payment_due(Story.next_payment(Game.story.payments), Game.story), p[0]]
	return _t(key)


## One line per payment of Ezra's plan (shared with the bank counter).
static func add_payments(list: Control) -> void:
	var status := ["PAY_DUE", "PAY_PAID", "PAY_MISSED"]
	var colors := [UITheme.CREAM, UITheme.SAGE, UITheme.BRICK]
	for i in Story.PAYMENTS.size():
		var s := int(Game.story.payments[i])
		list.add_child(UITheme.label(_t("PAY_LINE") % [Story.PAYMENTS[i][0], Story.payment_due(i, Game.story), _t(status[s])], UITheme.FS_BODY, colors[s]))


static func _t(k: String) -> String:
	return TranslationServer.translate(k)
