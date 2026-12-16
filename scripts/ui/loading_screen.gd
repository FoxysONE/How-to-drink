class_name LoadingScreen
extends CanvasLayer
## The one loading screen (owner 2026-12-16: "I don't like this loading"): a full-screen painting, what is being
## prepared, a tip, and a bar of beer that really follows the build. It lives on the root, so it stays up across the
## scene change, and fades out on the finished scene. The first one opens on the same painting as the engine's boot
## splash (project.godot), so starting the game is one continuous picture.
## The town is built synchronously in SaloonWorld._ready: step() draws a frame by hand between its stages.
##     await LoadingScreen.open(get_tree(), "town_sunset", "LOAD_BOOT") ; change_scene ; step(0.3) ... ; done()

const FADE := 0.45
static var current: LoadingScreen

var value := 0.0
var _bar: ShaderMaterial


## Puts the screen up and waits until it has been drawn.
static func open(tree: SceneTree, art: String, title_key: String) -> void:
	if current and is_instance_valid(current):
		current.free()
	current = LoadingScreen.new()
	current._build(art, title_key)
	tree.root.add_child.call_deferred(current) # deferred: the boot scene asks from its own _ready
	await tree.process_frame
	await tree.process_frame


## Progress 0..1 from inside a long synchronous build: moves the bar and shows it at once.
static func step(v: float) -> void:
	if current == null or not is_instance_valid(current) or not current.is_inside_tree():
		return
	current.value = maxf(current.value, clampf(v, 0.0, 1.0))
	current._bar.set_shader_parameter("progress", current.value)
	if DisplayServer.get_name() != "headless":
		var root := current.get_tree().root
		root.disable_3d = true # only the painting: the half-built town is not worth drawing
		RenderingServer.force_draw(true)
		root.disable_3d = false


## The scene is ready: lets it draw behind the painting (shaders compile there), then fades out.
static func done() -> void:
	var me := current
	if me == null or not is_instance_valid(me) or not me.is_inside_tree():
		return
	current = null
	me._bar.set_shader_parameter("progress", 1.0)
	for i in 4:
		await me.get_tree().process_frame
	var root: Control = me.get_child(0)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := root.create_tween()
	tw.tween_property(root, "modulate:a", 0.0, FADE)
	tw.tween_callback(me.queue_free)


func _build(art: String, title_key: String) -> void:
	name = "LoadingScreen"
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/illustrations/%s.png" % art)
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	root.add_child(pic)
	var grad := Gradient.new()
	grad.set_color(0, Color(UITheme.INK, 0.0))
	grad.set_color(1, Color(UITheme.INK, 0.96))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_to = Vector2(0, 1)
	gt.width = 4
	gt.height = 128
	var shade := TextureRect.new() # the words sit on a dusk that rises from the bottom
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = -360
	root.add_child(shade)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	box.offset_left = 72
	box.offset_right = -72
	box.offset_bottom = -52
	box.add_theme_constant_override("separation", UITheme.SP_S)
	root.add_child(box)
	box.add_child(UITheme.title(TranslationServer.translate(title_key), UITheme.FS_H1))
	(box.get_child(0) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var tip := UITheme.label(TranslationServer.translate("LOAD_TIP_%d" % (1 + randi() % 5)), UITheme.FS_LEAD, UITheme.CREAM)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(tip)
	var gap := Control.new()
	gap.custom_minimum_size.y = UITheme.SP_S
	box.add_child(gap)
	var bar := ColorRect.new()
	bar.name = "Bar"
	bar.custom_minimum_size = Vector2(0, 26)
	_bar = ShaderMaterial.new()
	_bar.shader = load("res://assets/shaders/loading_bar.gdshader")
	bar.material = _bar
	bar.resized.connect(func() -> void: _bar.set_shader_parameter("size", bar.size))
	box.add_child(bar)
