class_name Visuals
## Recolors imported models by palette material name (see ART_DIRECTION.md).

static var _cache := {}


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


## Overrides every surface whose material is named like a key of `colors`.
static func tint(root: Node, colors: Dictionary) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m and colors.has(m.resource_name):
				mi.set_surface_override_material(i, material(colors[m.resource_name]))


static func set_shadows(root: Node, on: bool) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
