extends Node3D
## Renders the item icons from the real models (tools/render_item_icons.ps1) into assets/ui/items/<id>.png:
## 256 px square (hotbar tools) or 352 x 200 (gunsmith goods), transparent, one warm 3/4 light. The gunsmith's goods (GunStock.ITEMS[id].model, lying along +x, seen
## from the side and tilted like a catalogue plate) and the hotbar tools (tray, broom, lasso, dirty mugs, cigar, cigarette).
## Prints "AABB <id> <size>" for each so a new model with another orientation shows up.

const OUT := "res://assets/ui/items/"
const SIZE := 256
const WIDE := Vector2i(352, 200) ## the gunsmith goods: the shop cards are wide plates


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE, SIZE)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("e4d6c2")
	env.environment.ambient_light_energy = 0.55
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_energy = 1.15
	sun.light_color = Color("fff1dc")
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_energy = 0.5
	rim.light_color = Color("ffd9a0")
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var n := 0
	for id: String in GunStock.ITEMS:
		# forge long guns lie along +x, profile to +z; the owner's revolvers point along z, grip down: turned a
		# quarter to show their profile. Muzzle tilted up like a catalogue plate; ammunition in 3/4.
		var kind: String = GunStock.ITEMS[id].kind
		var gun: Node3D
		match kind:
			"ammo": gun = _posed(vp, _glb(GunStock.ITEMS[id].model), -0.55, 0.0)
			"revolver": gun = _posed(vp, _glb(GunStock.ITEMS[id].model), -PI / 2, 0.12)
			_: gun = _posed(vp, _glb(GunStock.ITEMS[id].model), 0.0, 0.1)
		await _shot(vp, cam, gun, id, Vector3(0, 0.55, 1) if kind == "ammo" else Vector3(0, 0.1, 1), true, WIDE)
		n += 1
	var tray := Tray.new()
	vp.add_child(tray)
	for d: String in ["cactus_fizz", "sarsaparilla", "golden_dust"]:
		tray.add(d)
	tray.set_physics_process(false)
	tray.set_process(false)
	await _shot(vp, cam, tray, "tray", Vector3(-0.5, 0.75, 1), false)
	var broom := Broom.make()
	broom.set_process(false)
	var stand := Node3D.new() # handle up, the fan of bristles facing the camera
	stand.add_child(broom)
	broom.rotation.x = -PI / 2
	await _shot(vp, cam, _posed(vp, stand, 0.0, -0.6), "broom", Vector3(0, 0.25, 1), false, Vector2i(SIZE, SIZE), 0.55)
	var fan := Node3D.new() # three darts fanned out, points up
	for i in 3:
		var dart := Dart.make(DartThrow.FLIGHTS)
		dart.set_physics_process(false)
		fan.add_child(dart)
		dart.rotation.y = (i - 1) * 0.32
	await _shot(vp, cam, _posed(vp, fan, 0.0, 0.0), "darts", Vector3(0.25, 1, 0.35))
	var lasso := _glb("lasso")
	await _shot(vp, cam, lasso, "lasso", Vector3(-0.4, 0.7, 1))
	var mugs := Node3D.new()
	vp.add_child(mugs)
	for i in 2:
		var m := _glb("mug", mugs)
		m.position = Vector3(i * 0.13 - 0.065, 0, i * 0.05)
		m.rotation.y = i * 0.6
		Visuals.tint(m, {"liquid": Color("6b5a3a")})
	await _shot(vp, cam, mugs, "dirty_mugs", Vector3(-0.5, 0.6, 1), false)
	for smoke: String in Smoking.ITEMS: # the cigar and the cigarette lie along +x, lit end +x
		await _shot(vp, cam, _posed(vp, _glb(smoke), 0.0, 0.55), smoke, Vector3(0, 0.35, 1))
	for cur: String in Curios.ITEMS: # the curiosities of the inventory: curio_<id>
		await _shot(vp, cam, _posed(vp, _glb(Curios.ITEMS[cur][0]), PI - 0.5, 0.0), "curio_" + cur, Vector3(0.25, 0.55, 1))
	for upg: String in LedgerPanel.MODELS: # the saloon ledger's upgrade cards: upg_<id>, seen from the front 3/4
		await _shot(vp, cam, _posed(vp, _glb(LedgerPanel.MODELS[upg]), PI - 0.5, 0.0), "upg_" + upg, Vector3(0.25, 0.45, 1))
	print("ICONS %d" % (n + 4 + Smoking.ITEMS.size() + Curios.ITEMS.size() + LedgerPanel.MODELS.size()))
	get_tree().quit()


func _glb(model: String, parent: Node = null) -> Node3D:
	var m: Node3D = (load("res://assets/models/%s.glb" % model) as PackedScene).instantiate()
	if parent:
		parent.add_child(m)
	m.set_meta("pending_parent", parent == null)
	return m


## `m` inside a pivot: turned by `yaw` about its own up, then the whole tilted by `tilt` in the view plane.
func _posed(vp: SubViewport, m: Node3D, yaw: float, tilt: float) -> Node3D:
	var pivot := Node3D.new()
	vp.add_child(pivot)
	pivot.add_child(m)
	m.rotation.y = yaw
	pivot.rotation.z = tilt
	return pivot


## `zoom` < 1 frames only the lower-left part of the piece (the broom's head, its handle running out of the icon).
func _shot(vp: SubViewport, cam: Camera3D, m: Node3D, id: String, dir: Vector3, add := true, px := Vector2i(SIZE, SIZE), zoom := 1.0) -> void:
	var only := OS.get_environment("ICON_ONLY") # one icon, the others untouched
	if only != "" and only != id and not (only.ends_with("*") and id.begins_with(only.trim_suffix("*"))):
		m.queue_free()
		return
	vp.size = px
	if add and not m.is_inside_tree():
		vp.add_child(m)
	Visuals.texture(m)
	await get_tree().process_frame
	var pts: Array[Vector3] = []
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if not mi.visible or mi.mesh == null:
			continue
		var b := mi.get_aabb()
		for k in 8:
			pts.append(mi.global_transform * b.get_endpoint(k))
	if m is MeshInstance3D:
		var b0 := (m as MeshInstance3D).get_aabb()
		for k in 8:
			pts.append(m.global_transform * b0.get_endpoint(k))
	var box := AABB(pts[0], Vector3.ZERO)
	for q in pts:
		box = box.expand(q)
	print("AABB %s %s" % [id, box.size])
	var c := box.get_center()
	cam.position = c + dir.normalized() * 10.0
	cam.look_at(c)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		var l := cam.global_transform.affine_inverse() * q
		lo = Vector2(minf(lo.x, l.x), minf(lo.y, l.y))
		hi = Vector2(maxf(hi.x, l.x), maxf(hi.y, l.y))
	var mid := (lo + hi) * 0.5
	cam.position += cam.global_transform.basis.x * mid.x + cam.global_transform.basis.y * mid.y
	var aspect := float(px.x) / float(px.y) # Camera3D keeps the height: size is the vertical extent
	cam.size = maxf(hi.y - lo.y, (hi.x - lo.x) / aspect) * 1.08
	if zoom < 1.0:
		var full := cam.size
		cam.size = full * zoom
		var shift := Vector2(-(full - cam.size) * aspect, -(full - cam.size)) * 0.5
		cam.position += cam.global_transform.basis.x * shift.x + cam.global_transform.basis.y * shift.y
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	_outlined(vp.get_texture().get_image()).save_png(ProjectSettings.globalize_path(OUT + id + ".png"))
	m.queue_free()


## A dark ink rim around the silhouette (sticker style), so a pale piece still reads on the parchment slots and
## the light shop plates.
func _outlined(img: Image, r := 3, ink := Color("2b1d16")) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var w := img.get_width()
	var h := img.get_height()
	var a := PackedFloat32Array()
	a.resize(w * h)
	for y in h:
		for x in w:
			a[y * w + x] = img.get_pixel(x, y).a
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var m := 0.0
			for dy in range(-r, r + 1):
				var yy := y + dy
				if yy < 0 or yy >= h:
					continue
				for dx in range(-r, r + 1):
					var xx := x + dx
					if xx >= 0 and xx < w and dx * dx + dy * dy <= r * r:
						m = maxf(m, a[yy * w + xx])
			var c := img.get_pixel(x, y)
			var under := Color(ink, m * 0.9)
			out.set_pixel(x, y, under.blend(c))
	return out
