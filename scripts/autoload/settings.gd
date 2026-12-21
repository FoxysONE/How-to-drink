extends Node
## Player preferences + input map. Keys are bound by *physical* position, so
## WASD automatically becomes ZQSD on an AZERTY keyboard.

signal changed
signal device_changed(pad: bool) ## the player switched between keyboard/mouse and a gamepad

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
	"drink": [KEY_H],
	"slap": [KEY_F],
	"map": [KEY_M],
	"inventory": [KEY_I],
	"progress": [KEY_P],
	"layout": [KEY_B],
	"journal": [KEY_J],
	"build_rotate": [KEY_R], "build_snap": [KEY_V], "build_variant": [KEY_F], "build_next": [KEY_TAB],
	"build_grab": [KEY_Q], "build_store": [KEY_X], "build_undo": [KEY_Z], "build_redo": [KEY_Y],
	"pause": [KEY_ESCAPE],
}
const REBINDABLE := ["move_forward", "move_back", "move_left", "move_right", "jump", "sprint", "crouch", "interact", "drop", "slap", "map", "inventory", "progress", "layout", "journal",
	"build_rotate", "build_snap", "build_variant", "build_next", "build_grab", "build_store", "build_undo", "build_redo"]
const ACTION_LABELS := {
	"move_forward": "ACT_MOVE_FORWARD", "move_back": "ACT_MOVE_BACK", "move_left": "ACT_MOVE_LEFT",
	"move_right": "ACT_MOVE_RIGHT", "jump": "ACT_JUMP", "sprint": "ACT_SPRINT", "crouch": "ACT_CROUCH",
	"interact": "ACT_INTERACT", "drop": "ACT_DROP", "drink": "ACT_DRINK", "slap": "ACT_SLAP", "map": "ACT_MAP", "inventory": "ACT_INVENTORY", "progress": "ACT_PROGRESS", "layout": "ACT_LAYOUT", "journal": "ACT_JOURNAL",
	"build_rotate": "ACT_BUILD_ROTATE", "build_snap": "ACT_BUILD_SNAP", "build_variant": "ACT_BUILD_VARIANT", "build_next": "ACT_BUILD_NEXT",
	"build_grab": "ACT_BUILD_GRAB", "build_store": "ACT_BUILD_STORE", "build_undo": "ACT_BUILD_UNDO", "build_redo": "ACT_BUILD_REDO",
}

var mouse_sensitivity := 0.25
var invert_y := false
var motion := 1.0 ## 0..1: head bob, sprint FOV kick, hand sway and landing dip
var master_volume := 0.8
var music_volume := 0.8
var sfx_volume := 1.0
var ambience_volume := 0.8
var ui_scale := 1.0   ## 0.8..1.5, scales every control
var look_speed := 1.0 ## gamepad right-stick sensitivity
var deadzone := 0.2   ## gamepad stick dead zone, 0.05..0.5
var quality := 3 # 0 low, 1 medium, 2 high, 3 ultra (owner: Ultra by default)
## Bumped when a default changes for players who already have a settings file (rev 2: quality -> Ultra once).
const DEFAULTS_REV := 2


## Default quality for a first launch from the GPU type: Ultra on a dedicated card (owner's rule),
## Medium on an integrated chip, Low on a software / virtual one. Headless (tests) keeps Ultra.
static func detect_quality() -> int:
	if DisplayServer.get_name() == "headless":
		return 3
	return quality_for_adapter(RenderingServer.get_video_adapter_type())


static func quality_for_adapter(kind: int) -> int:
	match kind:
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: return 1
		RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU, RenderingDevice.DEVICE_TYPE_CPU: return 0
		_: return 3 # discrete, or unknown (Compatibility renderer): trust the card
var pad_active := false ## last input came from a gamepad: key hints show pad buttons
const BUSES := ["Music", "SFX", "Ambience"]
## Gamepad layout: action -> list of JOY_BUTTON_* (axes are handled in setup_inputs and Player).
const PAD_BUTTONS := {"jump": [JOY_BUTTON_A], "drop": [JOY_BUTTON_B], "interact": [JOY_BUTTON_X], "map": [JOY_BUTTON_Y],
	"inventory": [JOY_BUTTON_LEFT_SHOULDER], "progress": [JOY_BUTTON_RIGHT_SHOULDER], "layout": [JOY_BUTTON_DPAD_UP],
	"slap": [JOY_BUTTON_DPAD_RIGHT], "build_rotate": [JOY_BUTTON_DPAD_DOWN], "build_snap": [JOY_BUTTON_RIGHT_STICK], "build_variant": [JOY_BUTTON_DPAD_RIGHT], "build_next": [JOY_BUTTON_RIGHT_SHOULDER],
	"build_grab": [JOY_BUTTON_Y], "build_store": [JOY_BUTTON_B], "build_undo": [JOY_BUTTON_DPAD_LEFT],
	"sprint": [JOY_BUTTON_LEFT_STICK], "crouch": [JOY_BUTTON_RIGHT_STICK], "pause": [JOY_BUTTON_START]}
var fullscreen := false
var telemetry := false ## LOT 7: local playtest telemetry (Telemetry), off by default
var locale := ""
var bindings := {} # action -> physical keycode overriding the primary key


func _ready() -> void:
	_load()
	for b: String in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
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
	for action: String in PAD_BUTTONS:
		for btn: int in PAD_BUTTONS[action]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = btn as JoyButton
			InputMap.action_add_event(action, jb)
	for a: Array in [["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0], ["move_forward", JOY_AXIS_LEFT_Y, -1.0], ["move_back", JOY_AXIS_LEFT_Y, 1.0]]:
		var jm := InputEventJoypadMotion.new()
		jm.axis = a[1] as JoyAxis
		jm.axis_value = a[2]
		InputMap.action_add_event(a[0], jm)
	for a: Array in [["look_left", JOY_AXIS_RIGHT_X, -1.0], ["look_right", JOY_AXIS_RIGHT_X, 1.0], ["look_up", JOY_AXIS_RIGHT_Y, -1.0], ["look_down", JOY_AXIS_RIGHT_Y, 1.0]]:
		if not InputMap.has_action(a[0]):
			InputMap.add_action(a[0], 0.2)
		InputMap.action_erase_events(a[0])
		var jl := InputEventJoypadMotion.new()
		jl.axis = a[1] as JoyAxis
		jl.axis_value = a[2]
		InputMap.action_add_event(a[0], jl)
	for a: String in ["move_left", "move_right", "move_forward", "move_back", "look_left", "look_right", "look_up", "look_down"]:
		InputMap.action_set_deadzone(a, deadzone)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("interact", click)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("drink", right) # right click drinks too


func primary_key(action: String) -> int:
	return int(bindings.get(action, DEFAULT_KEYS[action][0]))


## Pad button names (plain ASCII, Xbox layout) for the key hints when a gamepad is in use.
const PAD_NAMES := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_LEFT_STICK: "LS", JOY_BUTTON_RIGHT_STICK: "RS",
	JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Back", JOY_BUTTON_DPAD_UP: "D-Up", JOY_BUTTON_DPAD_DOWN: "D-Down",
	JOY_BUTTON_DPAD_LEFT: "D-Left", JOY_BUTTON_DPAD_RIGHT: "D-Right"}


## Active device detection: any pad button or stick past the dead zone -> pad; a key or a click -> keyboard.
func _input(event: InputEvent) -> void:
	var pad := pad_active
	if event is InputEventJoypadButton and event.pressed:
		pad = true
	elif event is InputEventJoypadMotion and absf(event.axis_value) > maxf(deadzone, 0.3):
		pad = true
	elif (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		pad = false
	if pad != pad_active:
		pad_active = pad
		device_changed.emit(pad)


## Label of the action's control on the active device: the pad button, or the key as printed on the user's
## own keyboard layout.
func key_label(action: String) -> String:
	if pad_active and PAD_BUTTONS.has(action):
		return PAD_NAMES.get(PAD_BUTTONS[action][0], "?")
	var physical := primary_key(action) as Key
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(physical)
	var logical := DisplayServer.keyboard_get_keycode_from_physical(physical)
	var s := OS.get_keycode_string(logical if logical != KEY_NONE else physical)
	return PUNCT.get(s, s)


## Engine names of punctuation keys -> the glyph printed on the key cap (plain ASCII).
const PUNCT := {"Comma": ",", "Period": ".", "Semicolon": ";", "Colon": ":", "Slash": "/", "Backslash": "\\",
	"Apostrophe": "'", "Minus": "-", "Equal": "=", "BracketLeft": "[", "BracketRight": "]", "Exclam": "!", "QuoteLeft": "`"}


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
	for pair: Array in [["Master", master_volume], ["Music", music_volume], ["SFX", sfx_volume], ["Ambience", ambience_volume]]:
		var i := AudioServer.get_bus_index(pair[0])
		if i >= 0:
			AudioServer.set_bus_mute(i, pair[1] <= 0.0)
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pair[1], 0.0001)))
	get_tree().root.content_scale_factor = ui_scale
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.get_name() != "headless" and DisplayServer.window_get_mode() != want \
			and not (want == DisplayServer.WINDOW_MODE_WINDOWED and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED):
		DisplayServer.window_set_mode(want)
	TranslationServer.set_locale(locale if locale != "" else ("fr" if OS.get_locale_language() == "fr" else "en"))
	var root := get_tree().root
	root.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X, Viewport.MSAA_4X][quality]
	root.scaling_3d_scale = [0.75, 1.0, 1.0, 1.0][quality]
	changed.emit()


func save() -> void:
	var c := ConfigFile.new()
	c.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	c.set_value("controls", "invert_y", invert_y)
	c.set_value("controls", "motion", motion)
	c.set_value("controls", "bindings", bindings)
	c.set_value("audio", "master_volume", master_volume)
	c.set_value("audio", "music_volume", music_volume)
	c.set_value("audio", "sfx_volume", sfx_volume)
	c.set_value("audio", "ambience_volume", ambience_volume)
	c.set_value("video", "ui_scale", ui_scale)
	c.set_value("controls", "look_speed", look_speed)
	c.set_value("controls", "deadzone", deadzone)
	c.set_value("video", "quality", quality)
	c.set_value("video", "fullscreen", fullscreen)
	c.set_value("general", "locale", locale)
	c.set_value("general", "telemetry", telemetry)
	c.set_value("general", "defaults_rev", DEFAULTS_REV)
	c.save(PATH)


func _load() -> void:
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		quality = detect_quality() # first launch: Ultra on a real graphics card, lighter on an integrated chip
		return
	mouse_sensitivity = clampf(float(c.get_value("controls", "mouse_sensitivity", mouse_sensitivity)), 0.05, 1.0)
	invert_y = bool(c.get_value("controls", "invert_y", invert_y))
	motion = clampf(float(c.get_value("controls", "motion", motion)), 0.0, 1.0)
	var b = c.get_value("controls", "bindings", {})
	bindings = b if b is Dictionary else {}
	master_volume = clampf(float(c.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(c.get_value("audio", "music_volume", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(c.get_value("audio", "sfx_volume", sfx_volume)), 0.0, 1.0)
	ambience_volume = clampf(float(c.get_value("audio", "ambience_volume", ambience_volume)), 0.0, 1.0)
	ui_scale = clampf(float(c.get_value("video", "ui_scale", ui_scale)), 0.8, 1.5)
	look_speed = clampf(float(c.get_value("controls", "look_speed", look_speed)), 0.3, 2.0)
	deadzone = clampf(float(c.get_value("controls", "deadzone", deadzone)), 0.05, 0.5)
	quality = clampi(int(c.get_value("video", "quality", quality)), 0, 3)
	if int(c.get_value("general", "defaults_rev", 1)) < 2:
		quality = 3 # files written before Ultra became the default
	fullscreen = bool(c.get_value("video", "fullscreen", fullscreen))
	locale = str(c.get_value("general", "locale", locale))
	telemetry = bool(c.get_value("general", "telemetry", telemetry))
