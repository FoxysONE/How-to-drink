class_name Hotbar
extends Node
## The owner's hotbar (owner playtest B8: "no hotbar"): six slots under the HUD, keys 1-6 or the mouse wheel.
## Slot 1 is the hand (the drink or the dirty mugs being carried, or nothing); the next slots are the tools the
## owner always has (the serving tray, the broom) and any tool registered by another system, in order:
##     Hotbar.register_tool("lasso", "ITEM_LASSO", func() -> Node3D: return my_visual, my_use_callable)
## Selecting a slot puts it in hand through Player.set_held; what was there is put away in its slot (a drink
## waits in slot 1, the tray keeps its glasses). The drop key puts a tool away instead of throwing it.
## With a tool in hand, E / left click uses it (Broom.use for the broom; a registered `use` for the others)
## unless the crosshair is on something with its own prompt. Child of the Player (created in Player._ready).

signal changed

const SLOTS := 6
## id -> {"name": tr key, "visual": Callable() -> Node3D (or invalid: Player.set_held builds it), "use": Callable(player) -> void}
static var tools := {
	"tray": {"name": "HOTBAR_TRAY", "visual": Callable(), "use": Callable()},
	"broom": {"name": "HOTBAR_BROOM", "visual": func() -> Node3D: return Broom.make(), "use": func(p: Player) -> void: Broom.use(p)},
	"darts": {"name": "HOTBAR_DARTS", "visual": func() -> Node3D: return DartThrow.make_hand(), "use": func(p: Player) -> void: DartThrow.use(p)},
}
static var order: Array[String] = ["tray", "broom", "darts"]
## Lot 26: each tool has its own select sound (tools/audio/generate_feel_sfx.py); "" is the hand slot.
const SELECT_SOUNDS := {"": "select_hand", "tray": "select_tray", "broom": "select_broom", "lasso": "select_lasso"}

var player: Player
var selected := 0 ## 0 = the hand, k = order[k - 1]
var hand_item := "" ## what slot 1 holds while a tool is out (a drink id or "dirty_mugs")
var tray_drinks: Array[String] = [] ## the tray's glasses while it is put away
var _switching := false
var last_sound := "" ## the select sound played last (tests)


## Another system's tool (the lasso...): `visual` builds the hand model, `use` runs on E / left click.
## Up to SLOTS - 1 tools; registering an id twice updates it.
static func register_tool(id: String, name_key: String, visual := Callable(), use := Callable()) -> void:
	tools[id] = {"name": name_key, "visual": visual, "use": use}
	if not order.has(id) and order.size() < SLOTS - 1:
		order.append(id)


## The select sound of tool `id` ("" = the hand): its own, else a plain whoosh.
static func select_sound(id: String) -> String:
	return String(SELECT_SOUNDS.get(id, "whoosh"))


## Icon of a tool or carried item, rendered from its model (tests/item_icon_bench.gd -> assets/ui/items/);
## "" when there is none (Icons.tex is tolerant anyway).
static func item_icon(id: String) -> String:
	var path := "res://assets/ui/items/%s.png" % id
	return path if ResourceLoader.exists(path) else ""


static func has_tool(id: String) -> bool:
	return id != "" and tools.has(id)


static func tool_name(id: String) -> String:
	return TranslationServer.translate(tools[id].name) if tools.has(id) else ""


## The hand model of tool `id` for Player.set_held (null for the tray: the Player builds it).
static func make_visual(id: String) -> Node3D:
	var f: Callable = tools.get(id, {}).get("visual", Callable())
	return f.call() if f.is_valid() else null


func _ready() -> void:
	player = get_parent() as Player
	player.held_changed.connect(_on_held)


## Slot contents for the HUD: [{"id", "label", "key", "count", "icon"}], SLOTS entries.
func slots() -> Array:
	var out := []
	var hand := player.held if not has_tool(player.held) else hand_item
	var hand_label := tr("HOTBAR_HAND")
	var icon := ""
	if hand in Game.DRINKS:
		hand_label = tr(Game.DRINKS[hand].name)
		icon = String(Game.DRINKS[hand].get("icon", ""))
	elif hand == "dirty_mugs":
		hand_label = tr("ITEM_DIRTY")
		icon = item_icon(hand)
	elif Smoking.is_smoke(hand):
		hand_label = Smoking.item_name(hand)
		icon = item_icon(hand)
	out.append({"id": hand, "label": hand_label, "count": 0, "icon": icon})
	for id: String in order:
		var n := 0
		if id == "tray":
			n = player.tray.count() if player.held == "tray" and player.tray else tray_drinks.size()
		out.append({"id": id, "label": tool_name(id), "count": n, "icon": item_icon(id)})
	while out.size() < SLOTS:
		out.append({"id": "", "label": "", "count": 0, "icon": ""})
	for i in out.size():
		out[i].key = str(i + 1)
	return out


## Puts slot `i` (0 = the hand) in hand. Returns false when there is nothing to select there.
func select(i: int) -> bool:
	if i < 0 or i > order.size() or player.mount:
		return false
	var want := hand_item if i == 0 else order[i - 1]
	if i == 0 and not has_tool(player.held):
		return false # already the hand
	if i > 0 and player.held == want:
		return false
	_switching = true
	if player.held == "tray" and player.tray: # its glasses wait on the put-away tray
		tray_drinks = player.tray.drinks.duplicate()
	elif not has_tool(player.held):
		hand_item = player.held
	player.set_held(want)
	if want == "tray" and player.tray:
		for d: String in tray_drinks:
			player.tray.add(d)
		tray_drinks.clear()
		player.held_changed.emit("tray")
	if i == 0:
		hand_item = ""
	_switching = false
	selected = i
	last_sound = select_sound(want if i > 0 else "")
	Game.sfx(last_sound, player.global_position + Vector3.UP * 1.3, -10.0)
	changed.emit()
	return true


## Next / previous slot (mouse wheel), skipping an empty hand only when a tool is out.
func cycle(dir: int) -> void:
	var n := order.size() + 1
	select(posmod(selected + dir, n))


func _on_held(item: String) -> void:
	if _switching:
		return
	if has_tool(item):
		selected = order.find(item) + 1
	else: # something came into (or left) the hand from the world: the hand slot holds it
		selected = 0
		hand_item = ""
	if item == "tray" and player.tray and not tray_drinks.is_empty(): # a fresh tray from the stand: the put-away glasses join it
		for d: String in tray_drinks:
			player.tray.add(d)
		tray_drinks.clear()
	changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if player == null or Game.ui_blocking or Game.build_active or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k < KEY_1 + SLOTS:
			select(k - KEY_1)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton and event.pressed:
		var b: int = (event as InputEventMouseButton).button_index
		if b == MOUSE_BUTTON_WHEEL_DOWN or b == MOUSE_BUTTON_WHEEL_UP:
			cycle(1 if b == MOUSE_BUTTON_WHEEL_DOWN else -1)
			get_viewport().set_input_as_handled()
			return
	if not has_tool(player.held) or player.held == "tray":
		return
	if event.is_action_pressed("drop"): # a tool is put away, not thrown
		select(0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and use_tool():
		get_viewport().set_input_as_handled()


## E / left click with a tool out: uses it unless the crosshair is on something with its own prompt that the tool
## does not handle (a door, the bar...). Returns true when the tool took the click.
func use_tool() -> bool:
	var id := player.held
	var t: Node = player.target
	if t and is_instance_valid(t) and t.get_prompt(player) != "" and not (id == "broom" and Broom.handles(t)) \
			and not (id == "darts" and DartThrow.handles(t)):
		return false
	var f: Callable = tools.get(id, {}).get("use", Callable())
	if not f.is_valid():
		return false
	f.call(player)
	return true
