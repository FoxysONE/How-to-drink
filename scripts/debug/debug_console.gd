class_name DebugConsole
extends CanvasLayer
## LOT 7: F10 in debug builds opens a one-line console for DebugCommands (never in exported release builds).

var world: SaloonWorld
var _edit: LineEdit
var _out: Label


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	var back := PanelContainer.new() # a dark plate: the console stays readable over the HUD cards
	back.theme = UITheme.get_theme()
	back.theme_type_variation = "HudPanel"
	back.position = Vector2(16, 16)
	add_child(back)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 660
	back.add_child(box)
	_edit = LineEdit.new()
	_edit.placeholder_text = DebugCommands.HELP
	box.add_child(_edit)
	_out = Label.new()
	_out.autowrap_mode = TextServer.AUTOWRAP_WORD
	_out.add_theme_color_override("font_outline_color", Color.BLACK)
	_out.add_theme_constant_override("outline_size", 6)
	box.add_child(_out)
	_edit.text_submitted.connect(func(t: String) -> void:
		_out.text = DebugCommands.run(world, t)
		_edit.clear())
	visible = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		visible = not visible
		Game.ui_blocking = visible
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if visible else Input.MOUSE_MODE_CAPTURED
		if visible:
			_edit.grab_focus()
		get_viewport().set_input_as_handled()
