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

const FOV := 46.0            ## framing zoom (player camera: 75)
const EASE_IN := 0.5
const EASE_OUT := 0.3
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
	mouse_filter = Control.MOUSE_FILTER_STOP # a click anywhere advances the line


# ---------------------------------------------------------------- layout
func _build(display_name: String, role: String, role_color: Color) -> void:
	var shade := TextureRect.new() # soft dusk at the bottom of the picture so the subtitles read on any background
	shade.name = "SubtitleShade"
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(UITheme.INK, 0.62))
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
	col.anchor_left = 0.18
	col.anchor_right = 0.82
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

	line = _outlined(UITheme.label("", UITheme.FS_H3, UITheme.CREAM), 9)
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


## The camera the conversation looks through, eased from the player's eye to a close shot of the head.
func _frame() -> void:
	var p: Player = ui.world.player if ui.world else null
	if speaker == null or not is_instance_valid(speaker) or not speaker.is_inside_tree() or p == null or not p.camera.current:
		return
	var head := head_of(speaker)
	var eye := p.camera.global_position
	cam = Camera3D.new()
	cam.name = "TalkCamera"
	cam.fov = p.camera.fov
	cam.near = 0.05
	ui.world.add_child(cam)
	cam.global_transform = p.camera.global_transform
	cam.make_current()
	# the player turns to the speaker, so handing the view back lands on them
	var to := head - p.global_position
	p.rotation.y = atan2(-to.x, -to.z)
	var flat := Vector3(eye.x - head.x, 0, eye.z - head.z)
	var dist := flat.length()
	var dir := flat / dist if dist > 0.05 else -speaker.global_basis.z
	var pitch := clampf(atan2(head.y - 0.1 - eye.y, maxf(dist, 0.3)), -0.7, 0.7)
	p.set("_pitch", pitch)
	p.camera.rotation.x = pitch
	_turn_speaker(p)
	var fwd := -dir
	var right := fwd.cross(Vector3.UP).normalized()
	var pos := head + dir * clampf(dist - 0.05, 0.45, CAM_DIST) + right * 0.14 + Vector3.UP * 0.04
	var q := PhysicsRayQueryParameters3D.create(head, pos, 1) # never through a wall or a counter post
	if speaker is CollisionObject3D:
		q.exclude = [(speaker as CollisionObject3D).get_rid()]
	var hit := speaker.get_world_3d().direct_space_state.intersect_ray(q)
	if hit: # something in the way (a table, a post): shoot from the player's own eye, always a free spot
		pos = eye + (head - eye).normalized() * 0.05
	var look := head - Vector3.UP * 0.14 # head a little above the middle: the subtitles sit under the chin
	var target := Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)
	var tw := cam.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(cam, "global_transform", target, EASE_IN)
	# same head-and-shoulders framing when the camera has to sit closer (a seated guest, a tight corner): widen to match
	var fov := clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(FOV) / 2.0) * CAM_DIST / maxf(pos.distance_to(head), 0.3))), FOV, 72.0)
	tw.tween_property(cam, "fov", fov, EASE_IN)


## Faces the player and plays the talk gesture (a seated person keeps their seat and just talks).
func _turn_speaker(p: Player) -> void:
	_visual = _visual_of(speaker)
	if speaker.has_method("face_toward"):
		speaker.call("face_toward", p.global_position)
	elif speaker is CharacterVisual and _visual and not (_visual.pose in SIT_POSES):
		var d := p.global_position - speaker.global_position
		if Vector2(d.x, d.z).length() > 0.2:
			var yaw := atan2(-d.x, -d.z) # model front = -Z
			speaker.create_tween().tween_property(speaker, "rotation:y", speaker.rotation.y + wrapf(yaw - speaker.rotation.y, -PI, PI), 0.35)
	if _visual and _visual.pose == CharacterVisual.Pose.STAND:
		_visual.pose = CharacterVisual.Pose.TALK
		_set_talk = true


## Hands the view back to the player's eye (eased) unless something else took the screen meanwhile.
func _exit_tree() -> void:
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
	var tw := c.create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(c, "global_transform", p.camera.global_transform, EASE_OUT)
	tw.tween_property(c, "fov", p.camera.fov, EASE_OUT)
	tw.chain().tween_callback(func() -> void:
		if c.current and is_instance_valid(p):
			p.camera.make_current()
		c.queue_free())
