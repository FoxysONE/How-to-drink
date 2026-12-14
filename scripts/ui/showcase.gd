class_name Showcase
## A small 3D stage for a catalogue's detail panel (GunsmithShop, LedgerPanel): the piece on a cloth, lit warm,
## framed by its size and turning slowly. `piece` is any Node3D (a model, a character); it is centred on its
## meshes' bounds, so pieces of any size fit.

## `frame`: the bounds to use when the piece builds its meshes only once in the tree (a CharacterVisual).
static func stage(piece: Node3D, cloth_color: Color, height := 230.0, turn_secs := 9.0, frame := AABB()) -> SubViewportContainer:
	var box := SubViewportContainer.new()
	box.name = "Preview"
	box.stretch = true
	box.custom_minimum_size = Vector2(0, height)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = cloth_color.darkened(0.55) # the far cloth fades into it
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("e8d2b4")
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-45, -35, 0)
	key.light_color = Color("ffe6c4")
	key.light_energy = 1.2
	key.shadow_enabled = true
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 160, 0)
	rim.light_color = Color("ffc98a")
	rim.light_energy = 0.7
	vp.add_child(rim)
	var turn := Node3D.new()
	turn.name = "Turntable"
	vp.add_child(turn)
	var lay := Node3D.new()
	lay.add_child(piece)
	turn.add_child(lay)
	var box3 := bounds(piece, lay)
	if box3.size.length() < 0.01:
		box3 = frame if frame.size.length() > 0.0 else AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	lay.position = -box3.get_center()
	var cloth := MeshInstance3D.new() # what the piece stands on, so it casts a shadow and reads in depth
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE * box3.size.length() * 6.0
	cloth.mesh = pm
	cloth.material_override = Visuals.material(cloth_color.darkened(0.4))
	cloth.position.y = -box3.size.y * 0.5 - 0.004
	vp.add_child(cloth)
	var cam := Camera3D.new()
	cam.fov = 30.0
	var reach := box3.size.length()
	cam.position = Vector3(0, reach * 0.8, reach * 1.7)
	vp.add_child(cam)
	cam.look_at_from_position(cam.position, Vector3.ZERO)
	turn.rotation.y = -0.6
	turn.tree_entered.connect(func() -> void:
		turn.create_tween().set_loops().tween_property(turn, "rotation:y", TAU - 0.6, turn_secs).from(-0.6), CONNECT_ONE_SHOT)
	return box


## The bounds of `piece`'s meshes in `root`'s space (works before the nodes are in the tree).
static func bounds(piece: Node3D, root: Node3D) -> AABB:
	var box3 := AABB()
	var first := true
	for mi: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var b := _rel(mi, root) * mi.get_aabb()
		box3 = b if first else box3.merge(b)
		first = false
	return box3


## `mi`'s transform relative to `root` (works before the nodes are in the tree).
static func _rel(mi: Node3D, root: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = mi
	while n != root and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t
