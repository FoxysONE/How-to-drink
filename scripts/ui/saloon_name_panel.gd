class_name SaloonNamePanel
extends Control
## "Name your saloon" (owner playtest 2026-12-13): a line edit over a shade, shared by New game (main menu)
## and Rename (pause menu). `confirmed` gives the cleaned name ("" keeps the default sign); `cancelled` on Back.

signal confirmed(saloon_name: String)
signal cancelled

var edit: LineEdit
var _ok_text := ""


## `ok_key`: the confirm button's string key (New game starts the game, Rename just saves).
static func make(ok_key: String) -> SaloonNamePanel:
	var p := SaloonNamePanel.new()
	p._ok_text = ok_key
	return p


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	var shade := ColorRect.new()
	shade.color = Color(UITheme.INK, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := UITheme.centered_panel(self, 560)
	box.add_child(UITheme.title(tr("SALOON_NAME_TITLE"), UITheme.FS_H2))
	box.add_child(UITheme.muted(tr("SALOON_NAME_HINT")))
	edit = LineEdit.new()
	edit.max_length = Game.SALOON_NAME_MAX
	edit.placeholder_text = tr("SIGN_SALOON_SMALL")
	edit.text = Game.saloon_name
	edit.custom_minimum_size = Vector2(0, 48)
	edit.add_theme_font_override("font", UITheme.title_font())
	edit.add_theme_font_size_override("font_size", UITheme.FS_H3)
	edit.text_submitted.connect(func(_t: String) -> void: _confirm())
	box.add_child(edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITheme.SP_M)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(UITheme.button(tr("MENU_BACK"), func() -> void:
		cancelled.emit()
		queue_free(), "ghost"))
	row.add_child(UITheme.button(tr(_ok_text), _confirm, "primary"))
	box.add_child(row)
	edit.grab_focus.call_deferred()


func _confirm() -> void:
	confirmed.emit(Game.clean_saloon_name(edit.text))
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		cancelled.emit()
		queue_free()
