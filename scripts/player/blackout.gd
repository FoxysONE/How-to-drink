class_name Blackout
extends Node
## Dead drunk (owner decision 2026-12-14): past PASS_OUT the owner passes out. The view drops to the floorboards
## and rolls on its side, stars turn in front of the eyes, the screen goes black with a line of text. Alone, they
## come round after WAKE_ALONE seconds, still tipsy (WAKE_DRUNK). In co-op (coop_partners > 0, for the future
## co-op), they lie there until a partner gives mouth-to-mouth (revive: the partner's E on the body, Player.
## get_prompt / interact), or WAKE_COOP seconds. While down the Player neither moves nor acts (Player checks
## `down`). Child of the Player.

const PASS_OUT := 3.0    ## drunk at which the owner passes out (Player.DRUNK_MAX)
const WAKE_ALONE := 9.0
const WAKE_COOP := 45.0
const CPR_TIME := 1.8    ## the partner's mouth-to-mouth, then the owner comes round
const WAKE_DRUNK := 1.5  ## still drunk on waking, not dead drunk
const FLOOR_EYE := 0.28  ## camera height lying on the floor

static var coop_partners := 0 ## other players in the session (co-op, not built yet): 0 = solo, wake alone

var player: Player
var down := false
var t := 0.0 ## seconds lying
var wake_after := WAKE_ALONE
var reviving: Node = null ## the partner giving mouth-to-mouth
var _layer: CanvasLayer
var _black: ColorRect
var _text: Label
var _anchor: Node3D
var _stars: KoStars


func _init(p: Player) -> void:
	player = p
	name = "Blackout"


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 40 # over the HUD: the eyes are shut
	add_child(_layer)
	_black = ColorRect.new()
	_black.color = Color(0.03, 0.02, 0.02, 0.0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_black)
	_text = UITheme.label("", UITheme.FS_H2, UITheme.CREAM)
	_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.modulate.a = 0.0
	_layer.add_child(_text)
	_layer.visible = false


## The owner keels over (Player.drink past PASS_OUT).
func pass_out() -> bool:
	if down:
		return false
	down = true
	t = 0.0
	reviving = null
	wake_after = WAKE_COOP if coop_partners > 0 else WAKE_ALONE
	var cam := player.camera
	Game.sfx("body_fall", player.global_position)
	Game.sfx("ko_tweet", player.global_position, -6.0)
	Game.notify_minor(tr("NOTE_PASSED_OUT"))
	var tw := player.create_tween()
	tw.tween_property(cam, "position:y", FLOOR_EYE, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(cam, "rotation:z", 1.35, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(cam, "rotation:x", 0.1, 0.6)
	player.set("_pitch", 0.1)
	_anchor = Node3D.new() # KoStars turn round its 1.72 m point (+0.22): kept just ahead of the eyes (_process)
	_anchor.top_level = true
	player.add_child(_anchor)
	_hold_stars()
	_stars = KoStars.new(_anchor)
	player.add_child(_stars)
	_layer.visible = true
	_text.text = tr("BLACKOUT_ALONE") if coop_partners == 0 else tr("BLACKOUT_COOP")
	var fade := create_tween()
	fade.tween_interval(1.6)
	fade.tween_property(_black, "color:a", 0.94, 1.6)
	fade.parallel().tween_property(_text, "modulate:a", 1.0, 1.2).set_delay(0.6)
	return true


func _process(delta: float) -> void:
	if not down:
		return
	t += delta
	_hold_stars()
	if t >= wake_after and reviving == null:
		wake_up(false)


func _hold_stars() -> void:
	if is_instance_valid(_anchor):
		var cam := player.camera
		_anchor.global_position = cam.global_position - cam.global_basis.z * 0.7 - Vector3(0, 1.72 + 0.22, 0)


## Co-op: `by` (another player) gives mouth-to-mouth; the owner comes round after CPR_TIME.
func revive(by: Node) -> bool:
	if not down or by == player or reviving != null:
		return false
	reviving = by
	Game.sfx("cpr_breath", player.global_position)
	get_tree().create_timer(CPR_TIME).timeout.connect(func() -> void:
		if down:
			wake_up(true))
	return true


func wake_up(revived: bool) -> void:
	if not down:
		return
	down = false
	reviving = null
	player.drunk = minf(player.drunk, WAKE_DRUNK)
	Game.sfx("wake_gasp", player.global_position, -2.0)
	Game.notify_minor(tr("NOTE_WOKE_CPR") if revived else tr("NOTE_WOKE"))
	if is_instance_valid(_stars):
		_stars.queue_free()
	if is_instance_valid(_anchor):
		_anchor.queue_free()
	var fade := create_tween()
	fade.tween_property(_black, "color:a", 0.0, 1.2)
	fade.parallel().tween_property(_text, "modulate:a", 0.0, 0.5)
	fade.tween_callback(func() -> void: _layer.visible = down)
	# the Player's own frame puts the eyes back up and the head straight (camera.position.y / rotation.z)
