class_name Portrait
## Portraits: a live bust rendered from the person's own 3D look (small offscreen viewport, one frame, cached).
## The painted V6 portraits no longer match the deadpan townsfolk: they only hang on walls now (Interiors).

static var _cache := {}


static func texture_for(host: Node, data: Dictionary) -> Texture2D:
	var key: String = String(data.get("key", data.get("arch", ""))) + str(data.get("seed", 0)) # "look": a ready-made look (Vandermolen)
	if _cache.has(key):
		return _cache[key]
	var vp := SubViewport.new()
	vp.size = Vector2i(256, 256)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8c8b0")
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, 160, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var rng := RandomNumberGenerator.new()
	rng.seed = data.seed
	var v := CharacterVisual.new()
	v.apply_look(data.look if data.has("look") else Archetypes.roll(data.arch, rng))
	vp.add_child(v)
	var cam := Camera3D.new()
	cam.fov = 24.0
	var head_y: float = 1.62 * float(v.look.scale)
	cam.position = Vector3(0.0, head_y + 0.06, -1.55)
	cam.rotation = Vector3(0, PI, 0) # character front is -Z: look back at it
	vp.add_child(cam)
	host.add_child(vp)
	var t := vp.get_texture()
	_cache[key] = t
	return t
