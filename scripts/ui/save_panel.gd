class_name SavePanel
extends Control
## The saloons on file (Game.SLOTS): continue one, delete one, or choose where a new saloon is written.
## Mode "load" lists them to play; mode "new" offers every slot, a taken one asks twice before it is replaced.

signal chosen(slot: String)
signal cancelled

var mode := "load"
var _box: VBoxContainer


static func make(m: String) -> SavePanel:
	var p := SavePanel.new()
	p.mode = m
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	var shade := ColorRect.new()
	shade.color = Color(UITheme.INK, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = UITheme.centered_panel(self, 760)
	_fill()


func _fill() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_box.add_child(UITheme.title(tr("SAVES_TITLE"), UITheme.FS_H2))
	_box.add_child(UITheme.muted(tr("SAVES_HINT_NEW" if mode == "new" else "SAVES_HINT_LOAD")))
	for slot: String in Game.SLOTS:
		_box.add_child(_row(slot, Game.save_info(slot)))
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_child(UITheme.button(tr("MENU_BACK"), _back, "ghost"))
	_box.add_child(foot)


func _row(slot: String, info: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"Row"
	panel.name = slot
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITheme.SP_M)
	panel.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var taken := Game.has_save(slot)
	var name := tr("SAVES_EMPTY")
	if taken:
		name = String(info.get("name", "")) if not info.is_empty() else tr("SAVES_BROKEN")
	col.add_child(UITheme.heading(name, UITheme.FS_H3, UITheme.CREAM if taken else UITheme.FAINT))
	if not info.is_empty():
		col.add_child(UITheme.muted(tr("SAVES_LINE") % [info.day, info.money, info.when]))
	if mode == "new":
		var take := func() -> void: _choose(slot)
		var b := UITheme.confirm_button(tr("SAVES_REPLACE"), take) if taken else UITheme.button(tr("SAVES_USE"), take, "primary")
		b.name = "Use"
		b.custom_minimum_size.x = 200
		row.add_child(b)
	elif taken:
		if not info.is_empty():
			var play := UITheme.button(tr("SAVES_PLAY"), func() -> void: _choose(slot), "primary")
			play.name = "Play"
			play.custom_minimum_size.x = 150
			row.add_child(play)
		var del := UITheme.confirm_button(tr("SAVES_DELETE"), func() -> void:
			Game.delete_save(slot)
			_fill.call_deferred())
		del.name = "Delete"
		del.custom_minimum_size.x = 170
		row.add_child(del)
	return panel


func _choose(slot: String) -> void:
	chosen.emit(slot)
	queue_free()


func _back() -> void:
	cancelled.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
