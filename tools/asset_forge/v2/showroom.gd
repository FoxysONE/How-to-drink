extends SceneTree

const Palette = preload("res://palette_adapter.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var all: Array = JSON.parse_string(FileAccess.get_file_as_string("res://qa.json"))
	var output := OS.get_cmdline_user_args()[0]
	var world := Node3D.new()
	root.add_child(world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	var env := environment.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#404a48")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#fff1d2")
	env.ambient_light_energy = .66
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35,-29,-12)
	light.light_energy = 1.18
	light.light_color = Color("#ffdec3")
	light.shadow_enabled = true
	world.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.6
	world.add_child(camera)
	camera.make_current()
	var cast := Node3D.new()
	world.add_child(cast)
	_ground(cast,Vector3(10,.12,7),Vector3(0,-.08,.75))
	var animations: Array[AnimationPlayer] = []
	var index := 0
	var clips := ["idle","walk","talk","work","run","sit","laugh","cheer","serve","angry"]
	for row: Dictionary in all:
		if row.category != "characters":
			continue
		var asset := _instance(cast,row)
		asset.position = Vector3((index%5-2)*1.46,0,floorf(index/5.0)*2.12)
		asset.rotation.y = ((index%3)-1)*.19
		var player: AnimationPlayer = asset.find_children("*","AnimationPlayer",true,false).front()
		player.play(clips[index])
		player.advance(float(index)*.077)
		animations.append(player)
		index += 1
	_focus(camera,Vector3(2.4,6.45,-13),Vector3(0,1.08,1.03),8.65)
	await create_timer(.48).timeout
	if not await _shot(output.path_join("cast.png")):
		quit(1)
		return
	var frames := output.path_join("cast-frames")
	DirAccess.make_dir_recursive_absolute(frames)
	for player in animations:
		player.pause()
	for i in 16:
		for player in animations:
			player.seek(fmod(player.current_animation_position + .104, player.current_animation_length),true)
		if not await _shot(frames.path_join("frame-%02d.png" % i)):
			quit(1)
			return
	cast.free()
	for id in ["building_saloon","building_bank","building_hotel","building_church"]:
		var exhibit := Node3D.new()
		world.add_child(exhibit)
		var selected: Dictionary = all.filter(func(r: Dictionary) -> bool: return r.id==id).front()
		var asset := _instance(exhibit,selected)
		var size := selected.statistics.dimensions_m as Array
		var width: float = size[0]
		var depth: float = size[2]
		_ground(exhibit,Vector3(width+6,.16,depth+6),Vector3.ZERO)
		_focus(camera,Vector3(width*.79,size[1]*.83,-depth*.88),Vector3(0,size[1]*.43,-.5),maxf(maxf(width,depth)*1.26,size[1]*1.24))
		await create_timer(.22).timeout
		if not await _shot(output.path_join(id+"-street.png")):
			quit(1)
			return
		var roof := asset.find_child("Roof",true,false) as Node3D
		roof.hide()
		var door := asset.find_child("EntranceHinge",true,false) as Node3D
		door.rotation.y -= PI/2
		_focus(camera,Vector3(width*.27,size[1]*1.12,-depth*.35),Vector3(0,0,.4),maxf(width,depth)*1.16)
		await create_timer(.22).timeout
		if not await _shot(output.path_join(id+"-inside.png")):
			quit(1)
			return
		exhibit.free()
	print("V2_SHOWROOM cast=",animations.size()," buildings=4")
	quit()


func _instance(parent: Node3D,row: Dictionary) -> Node3D:
	var asset := (load(row.resource) as PackedScene).instantiate() as Node3D
	parent.add_child(asset)
	assert(Palette.apply(asset)>0)
	return asset


func _focus(camera: Camera3D,eye: Vector3,target: Vector3,span: float) -> void:
	camera.position=eye
	camera.look_at(target)
	camera.size=span


func _ground(parent: Node3D,size: Vector3,position: Vector3) -> void:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size=size
	node.mesh=mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color=Color("#916d51")
	node.material_override=mat
	parent.add_child(node)
	node.position=position


func _shot(path: String) -> bool:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().save_png(path)==OK
