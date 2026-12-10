extends Node3D
## Renders every build-catalogue item from its real model (tools/render_furniture_icons.ps1) into
## assets/ui/furniture3d/<id>.png: 256 px, transparent, same 3/4 light and framing for all, so the store icon
## always matches the mesh and finish that gets placed.

const OUT := "res://assets/ui/furniture3d/"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("d8cfc0")
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.2
	sun.light_color = Color("fff1dc")
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var n := 0
	for id: String in Furniture.ITEMS:
		var m: Node3D = (load("res://assets/models/%s.glb" % Furniture.ITEMS[id][1]) as PackedScene).instantiate()
		vp.add_child(m)
		Visuals.texture(m)
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			var b := mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		var c := box.get_center()
		var wall := Furniture.is_wall(id)
		# front of every model is -Z: look from the front, from the left and above for floor items
		var dir := Vector3(0, 0.15, -1).normalized() if wall else Vector3(-0.7, 0.62, -1).normalized()
		cam.size = box.size.length() * (1.0 if wall else 1.02)
		cam.position = c + dir * 10.0
		cam.look_at(c)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
		m.queue_free()
		n += 1
	print("ICONS %d" % n)
	get_tree().quit()
