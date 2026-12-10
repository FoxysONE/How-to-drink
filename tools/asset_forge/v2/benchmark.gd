extends SceneTree

const POSITIONS := {
	"bar_counter": Vector3(0, 0, 0.06),
	"bar_counter_end": Vector3(1.86, 0, 0.06),
	"back_bar": Vector3(0, 0, 1.18),
	"stool_bar": Vector3(-1.09, 0, -0.78),
	"table_round": Vector3(-1.55, 0, -2.13),
	"table_square": Vector3(0.60, 0, -2.25),
	"chair_saloon": Vector3(0.55, 0, -3.09),
	"bench": Vector3(2.20, 0, -1.60),
	"bookcase": Vector3(-2.44, 0, 1.18),
	"barrel_v2": Vector3(2.61, 0, 0.5),
	"crate_v2": Vector3(-2.75, 0, -1.64),
	"rug": Vector3(-0.15, -0.009, -2.30),
	"chandelier": Vector3(0, 3.42, -1.25),
	"wall_lamp": Vector3(1.84, 1.84, 1.24),
	"wall_clock": Vector3(2.56, 1.82, 1.24),
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	var env := environment.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#353942")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#ffe4c5")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(environment)
	_box(world, Vector3(9, .18, 8), Vector3(0, -.10, 0), Color("#825b44"))
	_box(world, Vector3(9, 3.75, .12), Vector3(0, 1.72, 1.66), Color("#777d69"))
	_box(world, Vector3(9, .8, .13), Vector3(0, .39, 1.63), Color("#544138"))
	_light(world, Vector3(-2, 4, -2.8), Color("#ffddb0"), 5.2, 12.0)
	_light(world, Vector3(3, 3.8, -0.6), Color("#ffcca0"), 3.0, 10.0)
	var camera := Camera3D.new()
	camera.fov = 46.0
	world.add_child(camera)
	camera.position = Vector3(3.21, 2.45, -6.46)
	camera.look_at(Vector3(-.25, 1.25, -.32))
	camera.make_current()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var result := {"resolution": [root.size.x,root.size.y], "renderer": RenderingServer.get_video_adapter_name(), "variants": {}}
	for variant: String in ["baseline", "candidate", "optimized", "atlas"]:
		var exhibit := Node3D.new()
		world.add_child(exhibit)
		for id: String in POSITIONS:
			var packed := load("res://gallery/%s/%s.glb" % [variant,id]) as PackedScene
			if packed == null:
				printerr("FORGE_GALLERY missing ", id)
				quit(1)
				return
			var asset := packed.instantiate() as Node3D
			exhibit.add_child(asset)
			asset.position = POSITIONS[id]
			if id == "chair_saloon":
				asset.rotation.y = PI
			if id == "bench":
				asset.rotation.y = -PI / 2.0
		var surfaces := 0
		var mesh_instances := 0
		var material_keys := {}
		for mesh: MeshInstance3D in exhibit.find_children("*","MeshInstance3D",true,false):
			mesh_instances += 1
			surfaces += mesh.mesh.get_surface_count()
			for i in mesh.mesh.get_surface_count():
				var material := mesh.mesh.surface_get_material(i)
				if material:
					material_keys[material.get_instance_id()] = true
				if variant == "optimized" and material is BaseMaterial3D and material.resource_name.begins_with("ForgePalette_"):
					assert(mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR] != null)
					material.vertex_color_use_as_albedo = true
		for i in 45:
			await RenderingServer.frame_post_draw
		var times: Array[float] = []
		var previous := Time.get_ticks_usec()
		for i in 150:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			times.append((now-previous)/1000.0)
			previous = now
		times.sort()
		result.variants[variant] = {
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"triangles": int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			"video_bytes_process": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)),
			"static_bytes_process": int(Performance.get_monitor(Performance.MEMORY_STATIC)),
			"frame_p50_ms": times[75], "frame_p95_ms": times[142],
			"mesh_instances": mesh_instances, "surfaces": surfaces,
			"material_resources": material_keys.size()
		}
		var shot := root.get_texture().get_image()
		var output := OS.get_cmdline_user_args()[0].path_join(variant + ".png")
		if shot.save_png(output) != OK:
			quit(1)
			return
		print("FORGE_GALLERY ", variant,
			" draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
			" triangles=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		exhibit.free()
	var report := FileAccess.open(OS.get_cmdline_user_args()[0].path_join("benchmark.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify(result,"  "))
	quit()


func _box(world: Node3D, size: Vector3, position: Vector3, color: Color) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	node.material_override = material
	world.add_child(node)
	node.position = position


func _light(world: Node3D, position: Vector3, color: Color, power: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = power
	light.omni_range = reach
	world.add_child(light)
	light.position = position
