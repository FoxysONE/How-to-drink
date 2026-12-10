extends Node
## Player preferences + input map. Keys are bound by *physical* position, so
## WASD automatically becomes ZQSD on an AZERTY keyboard.

signal changed

const PATH := "user://settings.cfg"
const DEFAULT_KEYS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"jump": [KEY_SPACE],
	"sprint": [KEY_SHIFT],
	"crouch": [KEY_CTRL, KEY_C],
	"interact": [KEY_E],
	"drop": [KEY_G],
	"map": [KEY_M],
	"inventory": [KEY_I],
	"progress": [KEY_P],
	"layout": [KEY_B],
	"pause": [KEY_ESCAPE],
}
const REBINDABLE := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "crouch", "interact", "drop", "map", "inventory", "progress", "layout"]
const ACTION_LABELS := {
	"move_forward": "ACT_MOVE_FORWARD", "move_back": "ACT_MOVE_BACK", "move_left": "ACT_MOVE_LEFT",
	"move_right": "ACT_MOVE_RIGHT", "jump": "ACT_JUMP", "sprint": "ACT_SPRINT", "crouch": "ACT_CROUCH",
	"interact": "ACT_INTERACT", "drop": "ACT_DROP", "map": "ACT_MAP", "inventory": "ACT_INVENTORY", "progress": "ACT_PROGRESS", "layout": "ACT_LAYOUT",
}

var mouse_sensitivity := 0.25
var invert_y := false
var motion := 1.0 ## 0..1: head bob, sprint FOV kick, hand sway and landing dip
var master_volume := 0.8
var quality := 1 # 0 low, 1 medium, 2 high
var fullscreen := false
var locale := ""
var bindings := {} # action -> physical keycode overriding the primary key


func _ready() -> void:
	_load()
	setup_inputs()
	apply()


func setup_inputs() -> void:
	for action: String in DEFAULT_KEYS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		var keys: Array = DEFAULT_KEYS[action].duplicate()
		if bindings.has(action):
			keys[0] = int(bindings[action])
		for k: int in keys:
			var ev := InputEventKey.new()
			ev.physical_keycode = k as Key
			InputMap.action_add_event(action, ev)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("interact", click)


func primary_key(action: String) -> int:
	return int(bindings.get(action, DEFAULT_KEYS[action][0]))


## Label of the key as printed on the user's own keyboard layout.
func key_label(action: String) -> String:
	var physical := primary_key(action) as Key
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(physical)
	var logical := DisplayServer.keyboard_get_keycode_from_physical(physical)
	return OS.get_keycode_string(logical if logical != KEY_NONE else physical)


func rebind(action: String, physical_keycode: int) -> void:
	bindings[action] = physical_keycode
	setup_inputs()
	save()
	changed.emit()


func reset_bindings() -> void:
	bindings.clear()
	setup_inputs()
	save()
	changed.emit()


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() != want \
			and not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
		DisplayServer.window_set_mode(want)
	TranslationServer.set_locale(locale if locale != "" else ("fr" if OS.get_locale_language() == "fr" else "en"))
	var root := get_tree().root
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][quality]
	root.scaling_3d_scale = [0.75, 1.0, 1.0][quality]
	changed.emit()


func save() -> void:
	var c := ConfigFile.new()
	c.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	c.set_value("controls", "invert_y", invert_y)
	c.set_value("controls", "motion", motion)
	c.set_value("controls", "bindings", bindings)
	c.set_value("audio", "master_volume", master_volume)
	c.set_value("video", "quality", quality)
	c.set_value("video", "fullscreen", fullscreen)
	c.set_value("general", "locale", locale)
	c.save(PATH)


func _load() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	mouse_sensitivity = clampf(float(c.get_value("controls", "mouse_sensitivity", mouse_sensitivity)), 0.05, 1.0)
	invert_y = bool(c.get_value("controls", "invert_y", invert_y))
	motion = clampf(float(c.get_value("controls", "motion", motion)), 0.0, 1.0)
	var b = c.get_value("controls", "bindings", {})
	bindings = b if b is Dictionary else {}
	master_volume = clampf(float(c.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	quality = clampi(int(c.get_value("video", "quality", quality)), 0, 2)
	fullscreen = bool(c.get_value("video", "fullscreen", fullscreen))
	locale = str(c.get_value("general", "locale", locale))
