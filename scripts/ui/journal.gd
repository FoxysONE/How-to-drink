class_name Journal
## Quest journal (action "journal", J): the act in progress, the current objective, the notables'
## signatures, the evidence, the tonic quest steps and Ezra's payments. Read-only: everything comes from Game.story through Story.


static func open(ui: GameUI) -> void:
	var box := ui._open_modal("journal")
	var act := Story.act_index(Game.day, Game.level())
	UITheme.header(box, _t("JOURNAL_TITLE"), _t("JOURNAL_ACT") % (act + 1))
	box.add_child(UITheme.heading(_t(Story.ACTS[act].name), UITheme.FS_H3, UITheme.GOLD))
	box.add_child(UITheme.overline(_t("JOURNAL_OBJECTIVE"), UITheme.GOLD))
	var obj := UITheme.label(objective_text(), UITheme.FS_BODY)
	obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obj.custom_minimum_size.x = 480
	box.add_child(obj)
	box.add_child(UITheme.label(_t("JOURNAL_SIGNATURES") % [Game.story.signatures.size(), Story.SIGNATURES_MAX], UITheme.FS_BODY, UITheme.SAGE))
	box.add_child(UITheme.label(_t("JOURNAL_EVIDENCE") % [Game.story.evidence.size(), Story.EVIDENCE_MAX], UITheme.FS_BODY, UITheme.SAGE))
	for id: String in Game.story.evidence:
		_line(box, "- " + _t("EVIDENCE_" + id.to_upper()), UITheme.CREAM)
	if Game.event == "bank_robbery" and not Game.story_flag("bank_%d" % Game.day): # the Gentleman's day: the plan, step by step
		var p := Story.bank_preps(Game.story, Game.day)
		box.add_child(UITheme.overline(_t("BANK_ROB_TITLE"), UITheme.GOLD))
		var traps := Story.BANK_TRAPS.filter(func(t: String) -> bool: return p.has(t)).size()
		for st: Array in [["BANK_STEP_NOTEBOOK", p.has("notebook")], ["BANK_STEP_TRAPS", traps == Story.BANK_TRAPS.size()],
				["BANK_STEP_FLOUR", p.has("flour")], ["BANK_STEP_SHERIFF", p.has("sheriff")]]:
			var text := _t(st[0]) % [traps, Story.BANK_TRAPS.size()] if st[0] == "BANK_STEP_TRAPS" else _t(st[0])
			_line(box, ("[x] " if st[1] else "[ ] ") + text, UITheme.SAGE if st[1] else UITheme.CREAM)
	if Game.event == "love_letter" and not Game.story_flag("letter_%d" % Game.day):
		var clue := UITheme.label(_t("JOURNAL_LETTER") % _t(Story.letter_clue(Game.day)[1]), UITheme.FS_BODY, UITheme.GOLD)
		clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		clue.custom_minimum_size.x = 480
		box.add_child(clue)
	var steps := Story.tonic_steps(Game.story)
	if not steps.is_empty(): # Act II quest: one line per step, ASCII markers
		box.add_child(UITheme.overline(_t("TONIC_TITLE"), UITheme.GOLD))
		for st: Array in steps:
			var worst: bool = st[0] == "TONIC_END_ACCEPT"
			var l := UITheme.label(("[x] " if st[1] else "[ ] ") + _t(st[0]), UITheme.FS_BODY, UITheme.BRICK if worst else (UITheme.SAGE if st[1] else UITheme.CREAM))
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 480
			box.add_child(l)
	if Game.story_flag("iduna_quest"): # Sister Adaeze's recruitment
		box.add_child(UITheme.overline(_t("IDUNA_TITLE"), UITheme.GOLD))
		var n := mini(Game.iduna_count(), Game.IDUNA_MEN)
		var done := Game.story_flag("iduna_done")
		_line(box, ("[x] " if n >= Game.IDUNA_MEN else "[ ] ") + _t("IDUNA_STEP_MEN") % [n, Game.IDUNA_MEN], UITheme.SAGE if n >= Game.IDUNA_MEN else UITheme.CREAM)
		_line(box, ("[x] " if done else "[ ] ") + _t("IDUNA_STEP_BACK"), UITheme.SAGE if done else UITheme.CREAM)
	if not Game.story.payments.is_empty():
		box.add_child(UITheme.overline(_t("JOURNAL_PAYMENTS"), UITheme.GOLD))
		add_payments(box)
	Services._footer(box, ui)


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


static func _line(box: Control, text: String, color: Color) -> void:
	var l := UITheme.label(text, UITheme.FS_BODY, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 480
	box.add_child(l)


static func _t(k: String) -> String:
	return TranslationServer.translate(k)
