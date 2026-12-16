class_name Visuals
## Recolors imported models by palette material name (see ART_DIRECTION.md).

## Palette keys that get a painted GPT texture (assets/textures, see tools/refs/extract_gpt.py).
const TEXTURES := {
	"wood": "wood_medium", "wood_dark": "wood_dark", "wood_light": "wood_light", "wood_pale": "wood_weathered",
}

static var _cache := {}


static func fade_at_distance(instance: GeometryInstance3D, distance: float, margin: float) -> void:
	instance.visibility_range_end = distance
	instance.visibility_range_end_margin = margin
	instance.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF


static func material(color: Color, emissive := 0.0) -> StandardMaterial3D:
	var key := "%s/%s" % [color.to_html(), emissive]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.9
		if emissive > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = emissive
		_cache[key] = m
	return _cache[key]


## Tileable painted material, mapped per object (triplanar) so procedural meshes need no UVs.
## The texture is a grey detail map (tools/refs/extract_gpt.py); `color` keeps the palette.
static func textured(tex_name: String, color: Color, tiles_per_m := 0.35) -> StandardMaterial3D:
	var key := "tex/%s/%s/%s" % [tex_name, color.to_html(), tiles_per_m]
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/%s.png" % tex_name)
		m.albedo_color = color * 1.15
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * tiles_per_m
		m.roughness = 0.9
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC # crisp floors and streets at a grazing angle
		_cache[key] = m
		_register_detail(m, tex_name, 0.0)
	return _cache[key]


## Painted image (GPT sign, poster, map) for a quad; mipmapped, matte.
static func image(path: String) -> StandardMaterial3D:
	var key := "img/" + path
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/" + path)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.roughness = 0.95
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_cache[key] = m
	return _cache[key]


## Window pane: faint warm tint, visible from both sides.
static func glass() -> StandardMaterial3D:
	if not _cache.has("glass"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.85, 0.9, 0.85, 0.18)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.1
		m.metallic_specular = 0.8
		_cache["glass"] = m
	return _cache["glass"]


## Gives every surface named like a TEXTURES key its painted wood texture.
static func texture(root: Node) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and TEXTURES.has(m.resource_name):
				mi.set_surface_override_material(i, textured(TEXTURES[m.resource_name], (m as BaseMaterial3D).albedo_color))
			elif m is BaseMaterial3D and m.resource_name.begins_with("ForgePalette_"):
				(m as BaseMaterial3D).vertex_color_use_as_albedo = true # Asset Forge V2: colours live in COLOR_0
				if m.resource_name == "ForgePalette_town":
					_register_detail(m, "detail_wood", 0.55)
			elif m is BaseMaterial3D and m.resource_name.begins_with("rock_"):
				_register_detail(m, "detail_rock", 0.07)


# ---------------------------------------------------------------- Ultra surface detail
## Flat palette surfaces get a fine grain (wood fibres on the town buildings, pitted rock on the cliffs) and every
## painted texture its relief, on Ultra only (set_detail, from SaloonWorld._apply_quality). Materials are registered as
## models load: [material, texture name, tiles per m (0 = it already has its own texture: relief only)].
const RELIEF := {"detail_wood": 0.5, "detail_rock": 1.4, "wallpaper": 0.0, "street": 1.8, "sand": 1.2} ## normal strength (others 0.8)

static var _detailed := []
static var _detail_on := false
static var _normals := {}


static func _register_detail(m: BaseMaterial3D, tex_name: String, tiles: float) -> void:
	if m.has_meta("detail"):
		return
	m.set_meta("detail", true)
	var row := [m, tex_name, tiles]
	_detailed.append(row)
	if _detail_on:
		_apply_detail(row, true)


static func set_detail(on: bool) -> void:
	if on == _detail_on:
		return
	_detail_on = on
	for row: Array in _detailed:
		_apply_detail(row, on)


static func _apply_detail(row: Array, on: bool) -> void:
	var m: BaseMaterial3D = row[0]
	var strength: float = RELIEF.get(row[1], 0.8)
	if float(row[2]) > 0.0:
		m.albedo_texture = load("res://assets/textures/%s.png" % row[1]) if on else null
		m.uv1_triplanar = on
		m.uv1_world_triplanar = on # planks and cliffs of one building share the grain
		m.uv1_scale = Vector3.ONE * float(row[2])
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.normal_enabled = on and strength > 0.0
	m.normal_scale = strength
	m.normal_texture = _normal_map(row[1]) if m.normal_enabled else null


## The relief of a painted texture, from its brightness (built once, ~5 ms each).
static func _normal_map(tex_name: String) -> Texture2D:
	if not _normals.has(tex_name):
		var img := (load("res://assets/textures/%s.png" % tex_name) as Texture2D).get_image()
		if img == null or img.is_empty(): # headless: no pixels to read
			return null
		img = img.duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.bump_map_to_normal_map(4.0)
		img.generate_mipmaps()
		_normals[tex_name] = ImageTexture.create_from_image(img)
	return _normals[tex_name]


## Godot may leave the glTF vertex color flag unset on shared palette materials.
static func apply_forge_palette(root: Node3D) -> void:
	for instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface in instance.mesh.get_surface_count():
			var material := instance.mesh.surface_get_material(surface) as BaseMaterial3D
			if material == null or not material.resource_name.begins_with("ForgePalette_"):
				continue
			var colors: Variant = instance.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]
			if colors == null or colors.is_empty():
				push_error("Missing Forge vertex colors on %s surface %d" % [instance.name, surface])
				continue
			material.vertex_color_use_as_albedo = true


## Overrides every surface whose material is named like a key of `colors`.
static func tint(root: Node, colors: Dictionary) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and colors.has(m.resource_name):
				mi.set_surface_override_material(i, material(colors[m.resource_name]))


## One draw per surface for many copies of a single-mesh model (bottles, crates, cacti).
## `colors` (optional, one per transform) tints the surfaces whose material is named `tint_key`.
static func multimesh(model: String, transforms: Array, colors: Array = [], tint_key := "") -> MultiMeshInstance3D:
	var scene: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
	var src: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh: Mesh = src.mesh.duplicate()
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i) as BaseMaterial3D
		if m == null:
			continue
		if TEXTURES.has(m.resource_name):
			mesh.surface_set_material(i, textured(TEXTURES[m.resource_name], m.albedo_color))
		elif m.resource_name == tint_key and not colors.is_empty():
			var t := m.duplicate() as BaseMaterial3D
			t.albedo_color = Color.WHITE
			t.vertex_color_use_as_albedo = true # MultiMesh instance colour
			mesh.surface_set_material(i, t)
	scene.free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi


static func set_shadows(root: Node, on: bool) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
