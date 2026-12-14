class_name RemotePlayer
extends Node3D
## Another co-op player as seen on this machine (Net._pose): the hero's look with a poncho in their own colour,
## their name over the head and what they hold under it, walking / standing / crouching from their speed, on a
## horse when they ride, lying on the boards when they passed out dead drunk. Then E on them gives mouth-to-mouth
## (Net.revive: Blackout.revive on their machine). Positions are eased toward the last pose received.

const PONCHOS := [Color("a9493a"), Color("3f6f8f"), Color("5f7f3a"), Color("8f6a2a")]

var peer := 0
var player_name := ""
var visual: CharacterVisual
var down := false
var mounted := false
var _target := Vector3.ZERO
var _yaw := 0.0
var _label: Label3D
var _horse: Node3D
var _prompt: Interactable
var _speed := 0.0
var _hurtbox: StaticBody3D ## DartThrow.TARGET_LAYER: free darts hit the partner (nothing else looks at this layer)


static func make(id: int, nick: String) -> RemotePlayer:
	var r := RemotePlayer.new()
	r.peer = id
	r.player_name = nick
	r.name = "Remote_%d" % id
	return r


func _ready() -> void:
	visual = CharacterVisual.make("cowboy", 1881 + peer)
	if not visual.look.parts.has("Poncho"):
		visual.look.parts.append("Poncho")
	visual.look.colors.poncho = PONCHOS[peer % PONCHOS.size()]
	visual.look.colors.poncho_band = Color("e2c9a0")
	visual.apply_look(visual.look)
	add_child(visual)
	_label = Label3D.new()
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.pixel_size = 0.0022
	_label.font_size = 48
	_label.fixed_size = false
	_label.outline_size = 12
	_label.modulate = Color("f2c94c")
	_label.outline_modulate = Color("2b1d16")
	_label.no_depth_test = true
	_label.position.y = 2.25
	add_child(_label)
	_prompt = Interactable.make(Vector3(1.2, 0.8, 2.0), Vector3(0, 0.3, 0))
	_prompt.collision_layer = 0 # only while they lie there
	_prompt.prompt_fn = func(_p: Node) -> String:
		return TranslationServer.translate("PROMPT_CPR") if down else ""
	_prompt.interacted.connect(func(_p: Node) -> void:
		if down:
			Game.sfx("cpr_breath", global_position)
			Net.revive(peer))
	add_child(_prompt)
	_hurtbox = StaticBody3D.new()
	_hurtbox.name = "DartHurtbox"
	_hurtbox.collision_layer = DartThrow.TARGET_LAYER
	_hurtbox.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.8
	cs.shape = cap
	cs.position.y = 0.9
	_hurtbox.add_child(cs)
	add_child(_hurtbox)
	_refresh_label("")


func hurtbox_rid() -> RID:
	return _hurtbox.get_rid() if _hurtbox else RID()


func apply(pos: Vector3, yaw: float, held: String, is_mounted: bool, crouch: bool, is_down: bool, speed: float) -> void:
	_target = pos
	_yaw = yaw
	_speed = speed
	_refresh_label(held)
	if is_mounted != mounted:
		mounted = is_mounted
		_show_horse(mounted)
	if is_down != down:
		down = is_down
		_prompt.collision_layer = 8 if down else 0
		var tw := create_tween()
		tw.tween_property(visual, "rotation:x", PI / 2.0 if down else 0.0, 0.4).set_trans(Tween.TRANS_BOUNCE if down else Tween.TRANS_SINE)
		tw.parallel().tween_property(visual, "position:y", 0.16 if down else 0.0, 0.4)
		_label.position.y = 0.9 if down else (3.1 if mounted else 2.25) # over the body on the floor
		if down:
			Game.sfx("body_fall", global_position)
	if mounted:
		visual.pose = CharacterVisual.Pose.SIT
	elif down:
		visual.pose = CharacterVisual.Pose.STAND
	else:
		visual.pose = CharacterVisual.Pose.WALK if speed > 0.6 else CharacterVisual.Pose.STAND
	visual.scale = Vector3(1, 0.8 if crouch and not mounted else 1.0, 1)


func _refresh_label(held: String) -> void:
	var what := ""
	if held in Game.DRINKS:
		what = tr(Game.DRINKS[held].name)
	elif Smoking.is_smoke(held):
		what = Smoking.item_name(held)
	elif held != "":
		what = Hotbar.tool_name(held) if Hotbar.has_tool(held) else (tr("ITEM_DIRTY") if held == "dirty_mugs" else "")
	_label.text = player_name + ("\n" + what if what != "" else "")


func _show_horse(on: bool) -> void:
	if on and _horse == null:
		_horse = (load("res://assets/models/riding_horse.glb") as PackedScene).instantiate()
		Visuals.texture(_horse)
		add_child(_horse)
	if _horse:
		_horse.visible = on
	visual.position = Cutscene.RIDER_SEAT if on else Vector3.ZERO
	_label.position.y = 3.1 if on else 2.25


func _process(delta: float) -> void:
	global_position = global_position.lerp(_target, 1.0 - exp(-12.0 * delta))
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-12.0 * delta))
	if _horse and mounted: # the legs follow the ride a little
		_horse.position.y = absf(sin(Time.get_ticks_msec() * 0.008 * clampf(_speed / 3.0, 0.0, 2.0))) * 0.05 * clampf(_speed / 3.0, 0.0, 1.0)
