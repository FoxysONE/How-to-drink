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
	if not Game.story.payments.is_empty():
		box.add_child(UITheme.overline(_t("JOURNAL_PAYMENTS"), UITheme.GOLD))
		add_payments(box)
	Services._footer(box, ui)


static func objective_text() -> String:
	var key := Story.objective(Game.day, Game.story, Game.event)
	if key == "OBJ_SEIZED":
		return _t(key) % Story.PAYMENTS[Story.next_payment(Game.story.payments)][1]
	if key == "OBJ_PAYMENT":
		var p: Array = Story.PAYMENTS[Story.next_payment(Game.story.payments)]
		return _t(key) % [p[1], p[0]]
	return _t(key)


## One line per payment of Ezra's plan (shared with the bank counter).
static func add_payments(list: Control) -> void:
	var status := ["PAY_DUE", "PAY_PAID", "PAY_MISSED"]
	var colors := [UITheme.CREAM, UITheme.SAGE, UITheme.BRICK]
	for i in Story.PAYMENTS.size():
		var s := int(Game.story.payments[i])
		list.add_child(UITheme.label(_t("PAY_LINE") % [Story.PAYMENTS[i][0], Story.PAYMENTS[i][1], _t(status[s])], UITheme.FS_BODY, colors[s]))


static func _t(k: String) -> String:
	return TranslationServer.translate(k)
