class_name TalkView
extends Control
## In-world conversation (owner playtest C5: "no GUI in front of me, I want the real person").
## No panel, no portrait card: the world keeps rendering, a camera of its own eases from the player's eye
## to frame the speaker's head (slight zoom), the speaker turns to the player and plays the talk gesture,
## the lines run as subtitles at the bottom and the answers are a small numbered list under them
## (keys 1-n, mouse, pad focus). E / left click finishes the line or advances the queued lines (and leaves
## when nothing is left to answer); Escape leaves (GameUI pause -> close_modal). It is GameUI's modal
## (adopt_modal), so movement stays locked and every caller's close hook runs as before.
## Usage: `var t := TalkView.open(ui, speaker, name, role)`, then `t.say()` / `t.lines()` / `t.set_choices()`.
## Lot 5 polish: the camera is re-aimed every few frames and eased (no snap in or out); its spot is shape-cast
## from the speaker's head and must also be in plain view of the player's eye, so it never sits in or behind a
## wall, a post or a counter (small rooms: it pulls in and widens instead). Each line is babbled in the
## speaker's own voice (voice_<kind>_N, tools/audio/sfx_world.py, pitched per person) while the jaw flaps; the
## speaker's face reacts to the answer picked. The talk ends cleanly by itself when the world interrupts it:
## the speaker walks off or is gone, a fight or a run starts (RUN / DUEL / AIM), the player is shoved or hit
## away, a cutscene takes the screen, closing time (LAST_CALL / SUMMARY); anyone may call
## `TalkView.interrupt_open(tree, reason)` (e.g. a thrown object hitting the player).

const FOV := 46.0            ## framing zoom (player camera: 75)
const EASE_IN := 0.5
const EASE_OUT := 0.35
const CAM_RADIUS := 0.16     ## the camera is a ball this big for the wall test (near plane 0.05 never clips)
const MIN_SHOT := 0.42       ## closest the camera comes to the head (tight corners)
const REAIM := 0.15          ## seconds between two camera spot searches
const LEAVE_DIST := 4.5      ## the speaker walked this far off (beyond where they started): the talk is over
const SHOVE_DIST := 1.1      ## the player was moved this far (shoved, hit, lassoed): the talk is over
const FIGHT_POSES := [CharacterVisual.Pose.RUN, CharacterVisual.Pose.DUEL, CharacterVisual.Pose.AIM]
const SUB_W := 860.0         ## subtitle column width (px): about 70 characters a line at the subtitle size
const FS_LINE := 26
## Babble voice per character archetype (Archetypes ids); default drawl. Seconds between syllables per voice.
const VOICE_BY_ARCH := {
	"sheriff": "gruff", "cowboy": "gruff", "miner": "gruff", "outlaw": "gruff", "farmer": "gruff", "stranger": "gruff",
	"banker": "posh", "merchant": "posh", "hotelier": "posh",
	"barber": "chirpy", "shopkeeper": "chirpy", "postal_clerk": "chirpy", "station_clerk": "chirpy", "musician": "chirpy",
	"undertaker": "wheeze", "preacher": "wheeze",
}
const VOICE_GAP := {"gruff": 0.13, "posh": 0.11, "chirpy": 0.085, "drawl": 0.17, "wheeze": 0.16}
const REACTION := {"danger": "annoyed", "primary": "satisfied", "ghost": "confused"} ## answer tone -> face
const CAM_DIST := 1.7        ## camera to the speaker's head (never behind the player's eye: the hands hang there)
const HEAD_FALLBACK := 1.62  ## head height when the speaker has no "head" bone
const INPUT_GRACE_MS := 200  ## the E press that opened the talk must not also advance it
const SIT_POSES := [CharacterVisual.Pose.SIT, CharacterVisual.Pose.SIT_DRINK]

var ui: GameUI
var speaker: Node3D
var cam: Camera3D            ## the conversation camera (current while talking)
var name_label: Label
var role_label: Label
var note_label: Label        ## stage direction above the line (what you see / read)
var line: Label              ## the subtitle
var choices_box: VBoxContainer
var hint: HBoxContainer
var _queue: Array = []       ## lines still to say: [text, color]
var _typing: Tween
var _opts: Array = []        ## current answers: {text, call, disabled, tone}
var _born := 0
var _visual: CharacterVisual
var _set_talk := false       ## we put the speaker in the TALK pose (given back on exit)
var _blend := 0.0            ## 0 = the player's eye, 1 = the talk shot (tweened, eased)
var _spot := Vector3.ZERO    ## smoothed camera spot
var _look := Vector3.ZERO    ## smoothed point looked at
var _want := Vector3.ZERO    ## last spot found by the search
var _fov := FOV
var _reaim := 0.0
var _player: Player
var _start := Vector3.ZERO   ## player position when the talk began
var _leave := LEAVE_DIST
var _ending := false
var _watch := false          ## a speaker in the world: watch for interruptions
var _voice := "drawl"
var _voice_pitch := 1.0
var _voice_player: AudioStreamPlayer3D
var _babble := 0.0
var _expr_base := ""         ## the face before a reaction ("" = no reaction showing)
var _expr_t := 0.0
var _pose0 := -1             ## the speaker's pose when the talk began (an incident may start in a fight pose)
var _sk: Skeleton3D          ## cached head bone (head_of searches the tree)
var _bone := -1

signal interrupted(reason: String)


## Opens the conversation with `who` (Resident, Customer, CharacterVisual or any Node3D; null = no camera move).
static func open(u: GameUI, who: Node3D, display_name: String, role := "", kind := "dialogue", role_color := UITheme.GOLD) -> TalkView:
	var v := TalkView.new()
	v.name = "TalkView"
	v.ui = u
	v.speaker = who
	u.adopt_modal(v, kind)
	v._build(display_name, role, role_color)
	v._frame()
	return v


## The open conversation with `who` when there is one (a refreshed step keeps its camera), else a new one.
static func reuse(u: GameUI, who: Node3D, display_name: String, role := "", kind := "dialogue", role_color := UITheme.GOLD) -> TalkView:
	var cur := u._modal as TalkView
	if cur and is_instance_valid(cur) and not cur.is_queued_for_deletion() and cur.speaker == who:
		cur.set_role(role, role_color)
		return cur
	return open(u, who, display_name, role, kind, role_color)


func _ready() -> void:
	_born = Time.get_ticks_msec()
	add_to_group("talk_view")
	Game.phase_changed.connect(_on_phase)
	mouse_filter = Control.MOUSE_FILTER_STOP # a click anywhere advances the line


# ---------------------------------------------------------------- layout
func _build(display_name: String, role: String, role_color: Color) -> void:
	var shade := TextureRect.new() # soft dusk at the bottom of the picture so the subtitles read on any background
	shade.name = "SubtitleShade"
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(UITheme.INK, 0.72))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 64
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -300
	add_child(shade)

	var col := VBoxContainer.new()
	col.name = "Subtitles"
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", UITheme.SP_S)
	col.anchor_left = 0.5 # a fixed reading width, not a share of the screen: short lines read at a glance
	col.anchor_right = 0.5
	col.offset_left = -SUB_W / 2.0
	col.offset_right = SUB_W / 2.0
	col.anchor_top = 1.0
	col.anchor_bottom = 1.0
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.offset_bottom = -44
	col.alignment = BoxContainer.ALIGNMENT_END
	add_child(col)

	var who := HBoxContainer.new()
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	who.add_theme_constant_override("separation", UITheme.SP_M)
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(who)
	name_label = _outlined(UITheme.heading(display_name.to_upper(), UITheme.FS_BODY, UITheme.GOLD), 6)
	name_label.add_theme_font_override("font", UITheme.body_font(700))
	who.add_child(name_label)
	role_label = _outlined(UITheme.label("", UITheme.FS_CAPTION, role_color), 5)
	role_label.add_theme_font_override("font", UITheme.body_font(600))
	who.add_child(role_label)
	set_role(role, role_color)

	note_label = _outlined(UITheme.label("", UITheme.FS_BODY, UITheme.MUTED), 6)
	note_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note_label.visible = false
	col.add_child(note_label)

	line = _outlined(UITheme.label("", FS_LINE, UITheme.CREAM), 9)
	line.name = "Line"
	line.add_theme_font_override("font", UITheme.body_font(600))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(line)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(center)
	choices_box = VBoxContainer.new()
	choices_box.name = "Choices"
	choices_box.add_theme_constant_override("separation", 2)
	center.add_child(choices_box)

	hint = HBoxContainer.new()
	hint.add_theme_constant_override("separation", UITheme.SP_L)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_right = -UITheme.SP_XL
	hint.offset_bottom = -UITheme.SP_M
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.modulate.a = 0.75
	hint.add_child(UITheme.hint(Settings.key_label("interact"), tr("TALK_NEXT")))
	hint.add_child(UITheme.hint(Settings.key_label("pause"), tr("TALK_LEAVE")))
	add_child(hint)

	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, UITheme.T_SLOW)


static func _outlined(l: Label, px: int) -> Label:
	l.add_theme_constant_override("outline_size", px)
	l.add_theme_color_override("font_outline_color", Color(UITheme.INK, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func set_role(role: String, color := UITheme.GOLD) -> void:
	role_label.text = role.to_upper()
	role_label.add_theme_color_override("font_color", color)
	role_label.visible = role != ""


# ---------------------------------------------------------------- lines
## Says one line now (drops any queued ones). `note` is a stage direction shown above it ("" hides it).
func say(text: String, color := UITheme.CREAM, note := "") -> void:
	_queue.clear()
	set_note(note)
	_show(text, color)


## Says several lines in turn: E / click goes to the next one; the answers show after the last.
func lines(texts: Array, color := UITheme.CREAM) -> void:
	_queue.clear()
	for t: Variant in texts:
		if t is Array:
			_queue.append(t)
		else:
			_queue.append([String(t), color])
	if not _queue.is_empty():
		var first: Array = _queue.pop_front()
		_show(first[0], first[1])


func set_note(text: String) -> void:
	note_label.text = text
	note_label.visible = text != ""


func _show(text: String, color: Color) -> void:
	line.text = text
	line.add_theme_color_override("font_color", color)
	if _typing:
		_typing.kill()
	line.visible_ratio = 0.0 # typewriter, short enough not to slow reading
	_typing = line.create_tween()
	_typing.tween_property(line, "visible_ratio", 1.0, clampf(text.length() * 0.018, 0.15, 1.1))
	_babble = 0.0 if color != UITheme.MUTED else INF # narration (muted) is not spoken
	_refresh_choices()


## E / click: finish the line being typed, else the next queued line, else leave when there is nothing to answer.
func advance() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		line.visible_ratio = 1.0
		return
	if not _queue.is_empty():
		var next: Array = _queue.pop_front()
		_show(next[0], next[1])
		return
	if _opts.is_empty():
		ui.close_modal()


func pending() -> int:
	return _queue.size()


# ---------------------------------------------------------------- answers
## Answers: Array of {text, call: Callable, disabled := false, tone := "" | "primary" | "danger" | "ghost"}.
func set_choices(opts: Array) -> void:
	_opts = opts
	for c: Node in choices_box.get_children():
		choices_box.remove_child(c)
		c.queue_free()
	for i in opts.size():
		var o: Dictionary = opts[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", UITheme.SP_S)
		var num := _outlined(UITheme.label("%d." % (i + 1), UITheme.FS_BODY, UITheme.GOLD), 6)
		num.add_theme_font_override("font", UITheme.body_font(700))
		num.custom_minimum_size.x = 22
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(num)
		var b := Button.new()
		b.text = String(o.text)
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = bool(o.get("disabled", false))
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_override("font", UITheme.body_font(600))
		b.add_theme_font_size_override("font_size", UITheme.FS_BODY)
		var base: Color = {"danger": UITheme.BRICK, "ghost": UITheme.MUTED, "primary": UITheme.GOLD_HI}.get(String(o.get("tone", "")), UITheme.CREAM)
		b.add_theme_color_override("font_color", base)
		b.add_theme_color_override("font_hover_color", UITheme.GOLD)
		b.add_theme_color_override("font_focus_color", UITheme.GOLD)
		b.add_theme_color_override("font_pressed_color", UITheme.GOLD_LO)
		b.add_theme_color_override("font_hover_pressed_color", UITheme.GOLD_LO)
		b.add_theme_color_override("font_disabled_color", UITheme.FAINT)
		b.add_theme_constant_override("outline_size", 6)
		b.add_theme_color_override("font_outline_color", Color(UITheme.INK, 0.9))
		var empty := StyleBoxEmpty.new()
		empty.content_margin_left = 4
		empty.content_margin_right = 4
		for s: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			b.add_theme_stylebox_override(s, empty)
		var idx := i
		b.pressed.connect(func() -> void: pick(idx))
		row.add_child(b)
		if b.disabled:
			row.modulate.a = 0.55
		choices_box.add_child(row)
	_refresh_choices()


## Removes the answer with this text (e.g. the love letter once delivered).
func drop_choice(text: String) -> void:
	set_choices(_opts.filter(func(o: Dictionary) -> bool: return String(o.text) != text))


func choice_texts() -> Array:
	return _opts.map(func(o: Dictionary) -> String: return String(o.text))


## Answer number `i` (0-based), as if clicked.
func pick(i: int) -> void:
	if i < 0 or i >= _opts.size() or bool(_opts[i].get("disabled", false)):
		return
	Game.sfx("ui_click")
	react(String(_opts[i].get("tone", "")))
	var cb: Callable = _opts[i].call
	if cb.is_valid():
		cb.call()


func _refresh_choices() -> void:
	choices_box.get_parent().visible = _queue.is_empty() and not _opts.is_empty()


# ---------------------------------------------------------------- input
func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if Time.get_ticks_msec() - _born > INPUT_GRACE_MS:
			advance()


func _unhandled_input(event: InputEvent) -> void:
	if Time.get_ticks_msec() - _born < INPUT_GRACE_MS or not is_visible_in_tree():
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		advance()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if k >= KEY_1 and k <= KEY_9 and choices_box.is_visible_in_tree():
			get_viewport().set_input_as_handled()
			pick(k - KEY_1)
		elif k >= KEY_KP_1 and k <= KEY_KP_9 and choices_box.is_visible_in_tree():
			get_viewport().set_input_as_handled()
			pick(k - KEY_KP_1)


# ---------------------------------------------------------------- camera and speaker
## World position of the speaker's head (the "head" bone of its CharacterVisual, else a standing height).
static func head_of(n: Node3D) -> Vector3:
	var vis := _visual_of(n)
	if vis:
		for sk: Skeleton3D in vis.find_children("*", "Skeleton3D", true, false):
			var b := sk.find_bone("head")
			if b >= 0:
				return sk.global_transform * sk.get_bone_global_pose(b).origin + Vector3.UP * 0.1
	return n.global_position + Vector3.UP * HEAD_FALLBACK


static func _visual_of(n: Node) -> CharacterVisual:
	if n is CharacterVisual:
		return n
	var v: Variant = n.get("visual")
	return v as CharacterVisual if v is CharacterVisual else null


## Where the talk camera stands to frame `head` for a viewer at `eye`: a head-and-shoulders shot from the
## player's side, a little off-axis. Each candidate (off-axis right, left, wider, straight) is a ball swept
## from the head outwards (it stops short of any wall, post or shelf); it must also see the player's eye
## (so the eased move from the eye never crosses anything). The longest free shot wins; nothing free at
## all (a counter between them, a broom cupboard) -> the player's own eye, a free spot by definition.
static func camera_spot(space: PhysicsDirectSpaceState3D, head: Vector3, eye: Vector3, exclude: Array[RID] = []) -> Vector3:
	var flat := Vector3(eye.x - head.x, 0, eye.z - head.z)
	var dist := flat.length()
	if dist < 0.05:
		return eye
	var dir := flat / dist
	var right := (-dir).cross(Vector3.UP).normalized()
	var reach := clampf(dist - 0.05, MIN_SHOT, CAM_DIST)
	var ball := SphereShape3D.new()
	ball.radius = CAM_RADIUS
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	q.collision_mask = 1
	q.exclude = exclude
	q.transform = Transform3D(Basis(), head)
	var best := eye
	var best_len := 0.0
	for side: float in [0.14, -0.14, 0.4, -0.4, 0.0]:
		var aim := (dir + right * side / reach + Vector3.UP * 0.03).normalized()
		q.motion = aim * reach
		var frac := space.cast_motion(q)
		var free := reach * frac[0]
		if free < MIN_SHOT or free <= best_len + 0.05:
			continue
		var spot := head + aim * free
		var r := PhysicsRayQueryParameters3D.create(eye, spot, 1, exclude)
		if not space.intersect_ray(r).is_empty():
			continue
		best = spot
		best_len = free
		if free > reach * 0.92: # (almost) the full shot: good enough
			break
	if best_len == 0.0:
		return eye + (head - eye).normalized() * 0.05
	return best


## Same head-and-shoulders framing when the camera has to sit closer (a seated guest, a tight corner): widen to match.
static func fov_for(spot: Vector3, head: Vector3) -> float:
	return clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) / 2.0) * CAM_DIST / maxf(spot.distance_to(head), 0.3))), FOV, 72.0)


## head_of with the bone cached (the camera follows it every frame).
func _head() -> Vector3:
	if _sk == null and _visual and is_instance_valid(_visual):
		for sk: Skeleton3D in _visual.find_children("*", "Skeleton3D", true, false):
			if sk.find_bone("head") >= 0:
				_sk = sk
				_bone = sk.find_bone("head")
				break
	if _sk and is_instance_valid(_sk):
		return _sk.global_transform * _sk.get_bone_global_pose(_bone).origin + Vector3.UP * 0.1
	return speaker.global_position + Vector3.UP * HEAD_FALLBACK


func _exclude() -> Array[RID]:
	var ex: Array[RID] = []
	if speaker is CollisionObject3D:
		ex.append((speaker as CollisionObject3D).get_rid())
	if _player:
		ex.append(_player.get_rid())
	return ex


## The camera the conversation looks through, eased from the player's eye to a close shot of the head.
func _frame() -> void:
	var p: Player = ui.world.player if ui.world else null
	if speaker == null or not is_instance_valid(speaker) or not speaker.is_inside_tree() or p == null or not p.camera.current:
		return
	_player = p
	_watch = true
	_start = p.global_position
	var head := head_of(speaker)
	var eye := p.camera.global_position
	_leave = maxf(LEAVE_DIST, Vector2(head.x - eye.x, head.z - eye.z).length() + 2.0)
	cam = Camera3D.new()
	cam.name = "TalkCamera"
	cam.fov = p.camera.fov
	cam.near = 0.05
	ui.world.add_child(cam)
	cam.global_transform = p.camera.global_transform
	cam.make_current()
	# the player turns to the speaker (hidden behind our camera), so handing the view back lands on them
	var to := head - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	var flat := Vector3(eye.x - head.x, 0, eye.z - head.z)
	var pitch := clampf(atan2(head.y - 0.1 - eye.y, maxf(flat.length(), 0.3)), -0.7, 0.7)
	p.set("_pitch", pitch)
	p.camera.rotation.x = pitch
	_turn_speaker(p)
	_want = camera_spot(speaker.get_world_3d().direct_space_state, head, eye, _exclude())
	_spot = _want
	_look = head - Vector3.UP * 0.14
	_fov = fov_for(_spot, head)
	_reaim = REAIM
	_apply()
	create_tween().tween_property(self, "_blend", 1.0, EASE_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Faces the player and plays the talk gesture (a seated person keeps their seat and just talks).
func _turn_speaker(p: Player) -> void:
	_visual = _visual_of(speaker)
	if speaker.has_method("face_toward"):
		speaker.call("face_toward", p.global_position)
	elif speaker is CharacterVisual and _visual and not (_visual.pose in SIT_POSES):
		var d := p.global_position - speaker.global_position
		if Vector2(d.x, d.z).length() > 0.2:
			var yaw := atan2(-d.x, -d.z) # model front = -Z
			speaker.create_tween().tween_property(speaker, "rotation:y", speaker.rotation.y + wrapf(yaw - speaker.rotation.y, -PI, PI), 0.35) \
				.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if _visual and _visual.pose == CharacterVisual.Pose.STAND:
		_visual.pose = CharacterVisual.Pose.TALK
		_set_talk = true
	var arch := String(_visual.look.get("arch", "")) if _visual else ""
	_voice = voice_for(arch)
	_voice_pitch = 0.9 + float(absi(hash(name_label.text if name_label else arch)) % 21) / 100.0 # one fixed pitch per person
	_pose0 = _visual.pose if _visual else -1


## The babble voice of a character archetype.
static func voice_for(arch: String) -> String:
	return VOICE_BY_ARCH.get(arch, "drawl")


## The camera this frame: the player's eye blended (eased) into the talk shot.
func _apply() -> void:
	if cam == null or _player == null or not is_instance_valid(_player):
		return
	var shot := Transform3D(Basis.looking_at(_look - _spot, Vector3.UP), _spot)
	cam.global_transform = _player.camera.global_transform.interpolate_with(shot, _blend)
	cam.fov = lerpf(_player.camera.fov, _fov, _blend)


func _process(delta: float) -> void:
	if _ending:
		return
	if _watch:
		if _interrupted():
			return
		_babble_step(delta)
	if cam == null or not is_instance_valid(cam) or not cam.is_inside_tree():
		return
	var head := _head()
	_reaim -= delta
	if _reaim <= 0.0: # the speaker turns, sways, sits: follow, softly
		_reaim = REAIM
		_want = camera_spot(speaker.get_world_3d().direct_space_state, head, _player.camera.global_position, _exclude())
	var k := 1.0 - exp(-5.0 * delta)
	_spot = _spot.lerp(_want, k)
	_look = _look.lerp(head - Vector3.UP * 0.14, 1.0 - exp(-7.0 * delta))
	_fov = lerpf(_fov, fov_for(_want, head), k)
	_apply()


# ---------------------------------------------------------------- interruptions
## Ends the talk now (the callers' close hooks run as for Escape). `reason` (translated) is told to the player.
func interrupt(reason := "") -> void:
	if _ending or is_queued_for_deletion():
		return
	_ending = true
	interrupted.emit(reason)
	if reason != "":
		Game.notify(reason)
	if ui and ui._modal == self:
		ui.close_modal()


## Ends whatever conversation is open (true if there was one): for events that cut a talk short.
static func interrupt_open(tree: SceneTree, reason := "") -> bool:
	for n: Node in tree.get_nodes_in_group("talk_view"):
		var t := n as TalkView
		if t and not t._ending and not t.is_queued_for_deletion():
			t.interrupt(reason)
			return true
	return false


## The world cut in: returns true when the talk was ended.
func _interrupted() -> bool:
	if not is_instance_valid(speaker) or not speaker.is_inside_tree():
		interrupt()
		return true
	if not is_instance_valid(_player) or not _player.is_inside_tree():
		interrupt()
		return true
	if cam and is_instance_valid(cam) and not cam.current and _blend > 0.0:
		interrupt() # a cutscene or a duel took the screen
		return true
	var d := speaker.global_position - _player.global_position
	if Vector2(d.x, d.z).length() > _leave:
		interrupt(tr("TALK_INT_LEFT"))
		return true
	if _player.global_position.distance_to(_start) > SHOVE_DIST:
		interrupt(tr("TALK_INT_HIT"))
		return true
	if _visual and is_instance_valid(_visual) and _visual.pose in FIGHT_POSES and _visual.pose != _pose0:
		interrupt(tr("TALK_INT_FIGHT"))
		return true
	return false


func _on_phase(phase: int) -> void:
	if phase == Game.Phase.LAST_CALL or phase == Game.Phase.SUMMARY:
		interrupt(tr("TALK_INT_CLOSING"))


# ---------------------------------------------------------------- voice and face
## While a line types out: a babbled syllable every few letters (spaces and punctuation are pauses), jaw open.
func _babble_step(delta: float) -> void:
	var face: FaceRig = _visual.face if _visual and is_instance_valid(_visual) else null
	if face:
		face.mouth = move_toward(face.mouth, 0.0, delta * 3.5)
	if _expr_base != "":
		_expr_t -= delta
		if _expr_t <= 0.0 and face:
			face.expression = _expr_base
			_expr_base = ""
	if _babble == INF or _typing == null or not _typing.is_running():
		return
	_babble -= delta
	if _babble > 0.0:
		return
	_babble = VOICE_GAP.get(_voice, 0.15) * randf_range(0.9, 1.15)
	var i := clampi(int(line.visible_ratio * line.text.length()), 0, maxi(line.text.length() - 1, 0))
	var ch := line.text.substr(i, 1)
	if ch == "" or " .,!?;:-'\"".contains(ch):
		return # a beat of silence
	if _voice_player == null:
		_voice_player = AudioStreamPlayer3D.new()
		_voice_player.name = "TalkVoice"
		_voice_player.bus = "SFX"
		_voice_player.unit_size = 3.0
		_voice_player.max_distance = 14.0
		_voice_player.volume_db = -9.0
		_voice_player.max_polyphony = 2
		speaker.add_child(_voice_player)
	var path := "res://assets/audio/voice_%s_%d.wav" % [_voice, randi_range(1, 4)]
	if not ResourceLoader.exists(path):
		return
	_voice_player.stream = load(path)
	_voice_player.pitch_scale = _voice_pitch * randf_range(0.95, 1.06)
	_voice_player.global_position = _head()
	_voice_player.play()
	if face:
		face.mouth = randf_range(0.35, 0.6)


## The speaker's face answers the player's pick: annoyed at a rude one, pleased at a good one, puzzled at a dodge.
func react(tone: String) -> void:
	var face: FaceRig = _visual.face if _visual and is_instance_valid(_visual) else null
	if face == null or not REACTION.has(tone):
		return
	if _expr_base == "":
		_expr_base = face.expression
	face.expression = REACTION[tone]
	_expr_t = 1.6


## Hands the view back to the player's eye (eased, following the eye live) unless something else took the screen.
func _exit_tree() -> void:
	if _voice_player and is_instance_valid(_voice_player):
		_voice_player.queue_free()
	if is_instance_valid(_visual) and _visual.face:
		_visual.face.mouth = 0.0
		if _expr_base != "":
			_visual.face.expression = _expr_base
	if _set_talk and is_instance_valid(_visual) and _visual.pose == CharacterVisual.Pose.TALK:
		_visual.pose = CharacterVisual.Pose.STAND
	if cam == null or not is_instance_valid(cam):
		return
	var c := cam
	cam = null
	var p: Player = ui.world.player if ui and is_instance_valid(ui.world) else null
	if not c.is_inside_tree() or c.is_queued_for_deletion() or p == null or not p.is_inside_tree() or not c.current:
		c.queue_free()
		return
	var from := c.global_transform
	var fov0 := c.fov
	var glide := func(k: float) -> void:
		if not is_instance_valid(p) or not p.is_inside_tree():
			return
		var e := ease(k, -1.8) # in-out, aimed at the live eye: the player may already be turning
		c.global_transform = from.interpolate_with(p.camera.global_transform, e)
		c.fov = lerpf(fov0, p.camera.fov, e)
	var tw := c.create_tween()
	tw.tween_method(glide, 0.0, 1.0, EASE_OUT)
	tw.tween_callback(func() -> void:
		if c.current and is_instance_valid(p):
			p.camera.make_current()
		c.queue_free())
