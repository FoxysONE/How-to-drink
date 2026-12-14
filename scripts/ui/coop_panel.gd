class_name CoopPanel
extends Control
## "Play together" from the main menu (owner request 2026-12-14): your name, then either host (your saved
## saloon or a new one; your LAN address is shown for the others) or join a host by its address. Hosting starts
## the game at once (others can join any time); joining waits for the host's game (Net._welcome changes scene).

signal closed
signal host_saved   ## host and continue the saved saloon
signal host_new     ## host and start a new saloon

var _name: LineEdit
var _ip: LineEdit
var _status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	var shade := ColorRect.new()
	shade.color = Color(UITheme.INK, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := UITheme.centered_panel(self, 620)
	box.add_child(UITheme.title(tr("NET_TITLE"), UITheme.FS_H2))
	box.add_child(UITheme.muted(tr("NET_BLURB")))
	box.add_child(UITheme.overline(tr("NET_YOUR_NAME"), UITheme.GOLD))
	_name = LineEdit.new()
	_name.name = "Name"
	_name.max_length = 20
	_name.text = Net.my_name
	_name.custom_minimum_size = Vector2(0, 44)
	_name.text_changed.connect(func(t: String) -> void: Net.my_name = t.strip_edges() if t.strip_edges() != "" else "Cowboy")
	box.add_child(_name)
	box.add_child(HSeparator.new())
	box.add_child(UITheme.overline(tr("NET_HOST"), UITheme.GOLD))
	var addrs := Net.local_addresses()
	box.add_child(UITheme.muted(tr("NET_HOST_HINT") % [", ".join(addrs) if not addrs.is_empty() else "127.0.0.1", Net.PORT]))
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", UITheme.SP_M)
	if Game.has_save():
		var hs := UITheme.button(tr("NET_HOST_SAVED"), func() -> void:
			if Net.host() == OK:
				host_saved.emit(), "primary")
		hs.name = "HostSaved"
		hrow.add_child(hs)
	var hn := UITheme.button(tr("NET_HOST_NEW"), func() -> void:
		if Net.host() == OK:
			host_new.emit(), "secondary" if Game.has_save() else "primary")
	hn.name = "HostNew"
	hrow.add_child(hn)
	box.add_child(hrow)
	box.add_child(HSeparator.new())
	box.add_child(UITheme.overline(tr("NET_JOIN"), UITheme.GOLD))
	var jrow := HBoxContainer.new()
	jrow.add_theme_constant_override("separation", UITheme.SP_M)
	_ip = LineEdit.new()
	_ip.name = "Address"
	_ip.placeholder_text = "192.168.1.20"
	_ip.custom_minimum_size = Vector2(0, 44)
	_ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ip.text_submitted.connect(func(_t: String) -> void: _join())
	jrow.add_child(_ip)
	var jb := UITheme.button(tr("NET_JOIN_BTN"), _join)
	jb.name = "Join"
	jrow.add_child(jb)
	box.add_child(jrow)
	_status = UITheme.label("", UITheme.FS_SMALL, UITheme.GOLD)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_status)
	Net.status_changed.connect(_on_status)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(UITheme.button(tr("MENU_BACK"), _back, "ghost"))
	box.add_child(row)


func _join() -> void:
	Net.join(_ip.text)


func _on_status(text: String) -> void:
	if is_instance_valid(_status):
		_status.text = text


func _back() -> void:
	if Net.is_client():
		Net.leave()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
