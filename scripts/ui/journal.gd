class_name Journal
## Quest journal (action "journal", J): the act in progress, the current objective, the notables'
## signatures and Ezra's payments. Read-only: everything comes from Game.story through Story.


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
	if not Game.story.payments.is_empty():
		box.add_child(UITheme.overline(_t("JOURNAL_PAYMENTS"), UITheme.GOLD))
		add_payments(box)
	Services._footer(box, ui)


static func objective_text() -> String:
	var key := Story.objective(Game.day, Game.story)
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
