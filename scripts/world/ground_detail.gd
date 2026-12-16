class_name GroundDetail
extends Node3D
## The desert floor up close (owner 2026-12-16: "Ultra isn't that detailed"): wheel ruts down Main Street, pebbles
## everywhere, dry grass and scrub along the walls and out on the plain. Scenery only: MultiMeshes by 24 m tile (so far
## tiles are culled), no collision, nothing inside a building. Medium shows the ruts, High a third, Ultra everything.

const TILE := 24.0
const PEBBLES := 5200
const TUFTS := 1500
const FAR := 75.0 ## tiles fade out beyond this (m)

var _blocked: Array[Rect2] = []
var _tiles: Array[MultiMeshInstance3D] = []


static func make(world: SaloonWorld) -> GroundDetail:
	var g := GroundDetail.new()
	g.name = "GroundDetail"
	world.add_child(g)
	for b: Node in world.level.get_children():
		if b is Building:
			g._blocked.append(_footprint(b as Building).grow(0.15))
	g._blocked.append(Rect2(-7.5, -17.5, 15.0, 20.5)) # the saloon and its porch
	g._scatter(world)
	g._ruts()
	g._street_edges()
	g.apply_quality()
	return g


static func _footprint(b: Building) -> Rect2:
	var r := Rect2(b.global_position.x, b.global_position.z, 0, 0)
	for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		var a := mi.global_transform * mi.get_aabb()
		if a.position.y < 1.0: # not a roof or a sign hanging over the ground
			r = r.merge(Rect2(a.position.x, a.position.z, a.size.x, a.size.z))
	return r


func free_at(p: Vector2) -> bool:
	for r in _blocked:
		if r.has_point(p):
			return false
	return true


## How many pieces are shown (tests).
func shown() -> int:
	var n := 0
	for t in _tiles:
		if t.visible:
			n += t.multimesh.visible_instance_count if t.multimesh.visible_instance_count >= 0 else t.multimesh.instance_count
	return n


func _scatter(world: SaloonWorld) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var lo := world.PLAY_MIN - Vector2(25, 25)
	var hi := world.PLAY_MAX + Vector2(25, 25)
	var street := Vector2(Town.wz(3.5), Town.wz(12.5))
	var stones := {} # tile -> [Transform3D], colours alongside
	var tints := {}
	for i in PEBBLES:
		var p := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
		var on_street := p.y > street.x and p.y < street.y
		if i % 3 == 0: # gathered along the street's edges, where feet and wheels push them
			p.y = (street.x if rng.randf() < 0.5 else street.y) + rng.randfn(0.0, 0.7)
		elif on_street and rng.randf() < 0.6:
			continue
		if not free_at(p):
			continue
		var s := 0.03 + 0.11 * pow(rng.randf(), 3.0)
		var t := Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, 0)).scaled(Vector3(s, s * rng.randf_range(0.45, 0.8), s * rng.randf_range(0.7, 1.1))), Vector3(p.x, s * 0.12, p.y))
		_put(stones, p, t)
		_put(tints, p, Color("b98a62").lerp(Color("8d6a55"), rng.randf()).lightened(rng.randf() * 0.15))
	var stone := SphereMesh.new() # a faceted pebble
	stone.radial_segments = 5
	stone.rings = 2
	stone.radius = 1.0
	stone.height = 2.0
	var sm := StandardMaterial3D.new()
	sm.vertex_color_use_as_albedo = true
	sm.vertex_color_is_srgb = true
	sm.roughness = 0.95
	stone.material = sm
	for k: Vector2i in stones:
		_tile(k, stone, stones[k], tints[k], false)
	var walls: Array[Rect2] = _blocked
	for row: Array in [["forge4/terrain_grass_1", 0.72], ["forge4/terrain_scrub_2", 0.28]]:
		var tufts := {}
		for i in int(TUFTS * float(row[1])):
			var p := Vector2(rng.randf_range(lo.x, hi.x), rng.randf_range(lo.y, hi.y))
			if i % 2 == 0: # against a wall, where the rain runs off
				var r := walls[rng.randi() % walls.size()].grow(rng.randf_range(0.05, 0.7))
				var u := rng.randf()
				match rng.randi() % 4:
					0: p = Vector2(lerpf(r.position.x, r.end.x, u), r.position.y)
					1: p = Vector2(lerpf(r.position.x, r.end.x, u), r.end.y)
					2: p = Vector2(r.position.x, lerpf(r.position.y, r.end.y, u))
					_: p = Vector2(r.end.x, lerpf(r.position.y, r.end.y, u))
			if not free_at(p) or (p.y > street.x - 0.3 and p.y < street.y + 0.3) or (absf(p.x) < 3.0 and p.y < street.x and p.y > 0.0):
				continue
			var s := rng.randf_range(0.45, 1.15)
			_put(tufts, p, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.6, 1.1), s)), Vector3(p.x, -0.02, p.y)))
		var scene: Node3D = load("res://assets/models/%s.glb" % row[0]).instantiate()
		Visuals.texture(scene)
		var mesh: Mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		scene.free()
		for k: Vector2i in tufts:
			_tile(k, mesh, tufts[k], [], true)


func _put(into: Dictionary, p: Vector2, v: Variant) -> void:
	var k := Vector2i((p / TILE).floor())
	if not into.has(k):
		into[k] = []
	into[k].append(v)


func _tile(k: Vector2i, mesh: Mesh, at: Array, colors: Array, shadow: bool) -> void:
	var origin := Vector3((k.x + 0.5) * TILE, 0, (k.y + 0.5) * TILE)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colors.is_empty()
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, (at[i] as Transform3D).translated(-origin))
		if mm.use_colors:
			mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.position = origin
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Visuals.fade_at_distance(mmi, FAR if shadow else FAR * 0.6, 10.0)
	add_child(mmi)
	_tiles.append(mmi)


## Two pairs of wagon tracks wandering down Main Street, a shade darker than the dirt and worn away in places.
func _ruts() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 9
	noise.frequency = 0.05
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Town.wx(34.0)
	var mid := (Town.wz(3.5) + Town.wz(12.5)) / 2.0
	for track: Array in [[-1.9, 0.0], [2.3, 400.0]]:
		for wheel: float in [-0.72, 0.72]:
			var prev := []
			var x := -half
			while x <= half:
				var z: float = mid + track[0] + wheel + noise.get_noise_1d(x * 0.4 + track[1]) * 2.2
				var a := clampf(0.5 + noise.get_noise_2d(x * 2.2, z * 5.0 + track[1]) * 1.6, 0.05, 0.85) * clampf((half - absf(x)) / 8.0, 0.0, 1.0)
				var cur := [Vector3(x, 0, z - 0.11), Vector3(x, 0, z), Vector3(x, 0, z + 0.11), a]
				if not prev.is_empty():
					for e: Array in [[0, 1, 0.0, 1.0], [1, 2, 1.0, 0.0]]: # soft edges: opaque in the middle of the rut
						for v: Array in [[prev, 0], [cur, 0], [cur, 1], [prev, 0], [cur, 1], [prev, 1]]:
							st.set_color(Color(1, 1, 1, float(v[0][3]) * float(e[2 + v[1]])))
							st.set_normal(Vector3.UP)
							st.add_vertex(v[0][e[v[1]]])
				prev = cur
				x += 0.7
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("7d5638")
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.name = "Ruts"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position.y = 0.004
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Sand blown over both edges of the street, in ragged tongues, so the dirt does not end on a ruler line.
func _street_edges() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = 0.11
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := Town.wx(SaloonWorld.HALF_W) + 20.0
	for side: Array in [[Town.wz(3.5), 1.0], [Town.wz(12.5), -1.0]]:
		var x := -half
		while x < half:
			var w0 := 0.5 + absf(noise.get_noise_2d(x, side[0])) * 3.2
			var w1 := 0.5 + absf(noise.get_noise_2d(x + 0.8, side[0])) * 3.2
			var z: float = side[0] - float(side[1]) * 0.05
			var q := [[Vector3(x, 0, z), 1.0], [Vector3(x + 0.8, 0, z), 1.0], [Vector3(x + 0.8, 0, z + float(side[1]) * w1), 0.0], [Vector3(x, 0, z + float(side[1]) * w0), 0.0]]
			for i: int in ([0, 1, 2, 0, 2, 3] if side[1] > 0.0 else [0, 2, 1, 0, 3, 2]): # clockwise from above: lit by the sun
				st.set_color(Color(1, 1, 1, q[i][1]))
				st.set_normal(Vector3.UP)
				st.add_vertex(q[i][0])
			x += 0.8
	var m := Visuals.textured("sand", Color("dcb48e") if DayNight.WARM else Color("e2c79a"), 0.12).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = "StreetEdges"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position.y = -0.006 # over the street, under the ruts
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func apply_quality() -> void:
	var q := Settings.quality
	visible = q >= 1
	for t in _tiles:
		t.visible = q >= 2
		t.multimesh.visible_instance_count = -1 if q >= 3 else ceili(t.multimesh.instance_count / 3.0)
