class_name Interiors
## Furnishes enterable buildings (Building) by trade. Layout coordinates come from
## Building.at(u, v): u = metres right of the interior centre, v = metres in front of
## the back wall. Rotation 0 faces the door; wall items use the side helpers.
## Models: tools/blender/generate_assets.py (building kit). Images: tools/refs/extract_gpt.py.

const M := "res://assets/models/"
const LAMP_COLOR := Color("ffb866")
## Fictional outlaws for the sheriff's posters (rewards are score flavour, not money).
const WANTED_FACES := ["outlaw", "cowboy", "miner", "gentleman", "merchant"]
const OUTLAWS := ["Dusty Pete", "Two-Spoon Sally", "Cactus Jack", "Nell 'Nine Lives'", "The Mumbling Kid",
	"Sarsaparilla Sam", "Big Hank Hollow", "Lefty Larue", "Doc Thistlewood", "Ma Barlow"]

## Per trade: wall lining [texture or "", colour], floor texture/colour, wainscot colour, opening hours, lamps.
const STYLE := {
	"bank": {"wall": ["", "efe3c8"], "floor": "parquet", "fc": "9c6b3f", "wain": "4a2c1a", "hours": Vector2i(9, 18)},
	"sheriff": {"wall": ["wood_weathered", "b88a5a"], "floor": "wood_weathered", "fc": "b88a5a", "wain": "6b4226", "hours": Vector2i(0, 24)},
	"offices": {"wall": ["wood_dark", "7a5236"], "floor": "wood_medium", "fc": "9c6b3f", "wain": "4a2c1a", "hours": Vector2i(9, 18)}, # the Gazette
	"post_office": {"wall": ["wood_light", "c8a070"], "floor": "wood_light", "fc": "b88a5a", "wain": "6b4226", "hours": Vector2i(8, 18)},
	"general_store": {"wall": ["wood_medium", "b07a48"], "floor": "wood_medium", "fc": "9c6b3f", "wain": "6b4226", "hours": Vector2i(8, 20)},
	"barber": {"wall": ["wood_medium", "a8683f"], "floor": "wood_medium", "fc": "b07a48", "wain": "7a3022", "hours": Vector2i(9, 20)}, # warm planks, red wainscot (concept sheet)
	"undertaker": {"wall": ["wood_dark", "523428"], "floor": "wood_dark", "fc": "5e3a28", "wain": "3a2630", "hours": Vector2i(10, 19)},
	"hotel": {"wall": ["", "f2dcc0"], "floor": "parquet", "fc": "b88a5a", "wain": "a4452c", "hours": Vector2i(0, 24)},
	"stable": {"wall": ["wood_weathered", "8c5f3c"], "floor": "wood_weathered", "fc": "a07850", "wain": "6b4226", "hours": Vector2i(6, 21)},
	"ranch_stable": {"wall": ["wood_weathered", "936440"], "floor": "wood_weathered", "fc": "a87c50", "wain": "6b4226", "hours": Vector2i(6, 21)},
	"church": {"wall": ["wood_medium", "9a6440"], "floor": "wood_medium", "fc": "a87448", "wain": "5c3a21", "hours": Vector2i(7, 21)},
	"station": {"wall": ["wood_weathered", "9a6a44"], "floor": "wood_weathered", "fc": "a87c52", "wain": "6b3a26", "hours": Vector2i(6, 23)},
	"gunsmith": {"wall": ["wood_medium", "9a5a3a"], "floor": "wood_medium", "fc": "a8703f", "wain": "5c3522", "hours": Vector2i(8, 19)}, # GunsmithInterior
}

static var _font: Font


static func furnish(b: Building) -> void:
	var st: Dictionary = STYLE.get(b.kind, STYLE.general_store)
	b.hours = st.hours
	_shell(b, st)
	var first_detail := b.interior_root.get_child_count()
	match b.kind:
		"bank": _bank(b)
		"sheriff": _sheriff(b)
		"offices": _offices(b)
		"post_office": _post_office(b)
		"general_store": _general_store(b)
		"barber": _barber(b)
		"undertaker": _undertaker(b)
		"hotel": _hotel(b)
		"stable": _stable(b)
		"ranch_stable": _ranch_stable(b)
		"church": _church(b)
		"station": _station(b)
		"gunsmith": GunsmithInterior.furnish(b)
	# The room lining stays behind the windows while furnishings fade individually.
	for gi: GeometryInstance3D in b.interior_root.find_children("*", "GeometryInstance3D", true, false):
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in range(first_detail, b.interior_root.get_child_count()):
		var detail := b.interior_root.get_child(i)
		if detail is GeometryInstance3D:
			Visuals.fade_at_distance(detail, 28.0, 6.0)
		for mesh: GeometryInstance3D in detail.find_children("*", "GeometryInstance3D", true, false):
			Visuals.fade_at_distance(mesh, 28.0, 6.0)


# ---------------------------------------------------------------- shell: floor, wainscot, beams
static func _shell(b: Building, st: Dictionary) -> void:
	var a := b.interior
	var fl := a.position.y
	_box(b, Vector3(a.size.x, 0.04, a.size.z), Vector3(a.get_center().x, fl + 0.01, a.get_center().z),
		Visuals.textured(st.floor, Color(st.fc), 0.4))
	_lining(b, st)
	var wain := Visuals.textured("vertical_wood", Color(st.wain), 0.5)
	var h := 1.05
	var t := 0.04
	var i := LINING + t / 2 # wainscot sits on the lining
	_box(b, Vector3(a.size.x - 2 * LINING, h, t), Vector3(a.get_center().x, fl + h / 2, a.end.z - i), wain) # back
	_box(b, Vector3(t, h, a.size.z - 2 * LINING), Vector3(a.position.x + i, fl + h / 2, a.get_center().z), wain)
	_box(b, Vector3(t, h, a.size.z - 2 * LINING), Vector3(a.end.x - i, fl + h / 2, a.get_center().z), wain)
	var d: Dictionary = b.info.door
	for seg: Vector2 in [Vector2(a.position.x + LINING, d.x0), Vector2(d.x1, a.end.x - LINING)]: # front, split by the door
		if seg.y - seg.x > 0.05:
			_box(b, Vector3(seg.y - seg.x, h, t), Vector3((seg.x + seg.y) / 2, fl + h / 2, a.position.z + i), wain)
	var rail := Visuals.material(Color(st.wain).darkened(0.25))
	_box(b, Vector3(a.size.x - 2 * LINING, 0.06, 0.07), Vector3(a.get_center().x, fl + h, a.end.z - LINING - 0.035), rail)
	if b.info.get("vault", false): # open timber roof modelled in the shell (the chapel): no flat ceiling, own lights
		return
	var top := a.end.y if b.info.get("floors", 1) == 1 else fl + 3.3
	var planks := Visuals.textured("wood_dark", Color("6b4226"), 0.5)
	_box(b, Vector3(a.size.x, 0.06, a.size.z), Vector3(a.get_center().x, a.end.y + 0.03, a.get_center().z), planks) # ceiling
	var beam := Visuals.textured("wood_dark", Color("4a2c1a"), 0.5)
	var z := a.position.z + 0.8
	while z < a.end.z - 0.4: # beams under the roof (the hotel's ground floor has the slab instead)
		_box(b, Vector3(a.size.x, 0.18, 0.18), Vector3(a.get_center().x, a.end.y - 0.09, z), beam)
		z += 1.6
	var lamps := clampi(int(a.size.x * a.size.z / 14.0), 1, 3)
	for k in lamps:
		_lamp(b, b.at(lerpf(-b.half_width() * 0.5, b.half_width() * 0.5, (k + 0.5) / lamps), b.depth() * 0.5), top)


const LINING := 0.06 ## interior wall lining thickness

## Closes the room with our own walls (door and window openings cut out) and collides with
## them, so the interior never depends on how complete the reference shell is.
static func _lining(b: Building, st: Dictionary) -> void:
	var a := b.interior
	var mat: Material = Visuals.textured(st.wall[0], Color(st.wall[1]), 0.45) if st.wall[0] != "" else Visuals.material(Color(st.wall[1]))
	var body := StaticBody3D.new()
	body.name = "Lining"
	b.interior_root.add_child(body)
	var holes := {"front": [], "back": [], "left": [], "right": []}
	var d: Dictionary = b.info.door
	holes.front.append(Rect2(d.x0, a.position.y - 0.1, d.x1 - d.x0, d.top - a.position.y + 0.1))
	for w: Dictionary in b.info.windows:
		var c: Array = w.center
		var n: Array = w.normal
		var sz: Array = w.size
		var along: float = c[0] if absf(n[2]) > 0.5 else c[2]
		var side := "front" if n[2] < -0.5 else "back" if n[2] > 0.5 else "left" if n[0] < 0 else "right"
		holes[side].append(Rect2(along - sz[0] / 2, c[1] - sz[1] / 2, sz[0], sz[1]))
	var y0 := a.position.y
	var y1 := a.end.y + 0.02
	_wall(body, mat, true, a.position.z + LINING / 2, a.position.x, a.end.x, y0, y1, holes.front)
	_wall(body, mat, true, a.end.z - LINING / 2, a.position.x, a.end.x, y0, y1, holes.back)
	_wall(body, mat, false, a.position.x + LINING / 2, a.position.z, a.end.z, y0, y1, holes.left)
	_wall(body, mat, false, a.end.x - LINING / 2, a.position.z, a.end.z, y0, y1, holes.right)


## One wall from s0 to s1 along X (along_x) or Z, at the fixed other coordinate, with rectangular
## openings (Rect2: x = start along the wall, y = bottom; size = width, height).
static func _wall(body: StaticBody3D, mat: Material, along_x: bool, fixed: float, s0: float, s1: float,
		y0: float, y1: float, holes: Array, thick := LINING, collide := true) -> void:
	# columns between every hole edge, each one solid between the holes it crosses: stacked windows (a
	# ground-floor one under an upstairs one, a little offset) both stay open. The old one-hole-per-column
	# walk let the lower window's lintel wall the upper one up, leaving a 5 cm slit (hotel upstairs).
	var cuts := [s0, s1]
	for r: Rect2 in holes:
		cuts.append(clampf(r.position.x, s0, s1))
		cuts.append(clampf(r.end.x, s0, s1))
	cuts.sort()
	var pieces := [] # [s0, s1, y0, y1]
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var e: float = cuts[i + 1]
		if e - a < 0.001:
			continue
		var mid := (a + e) / 2
		var spans := [] # holes crossing this column, clamped to the band (a band above a hole stays one piece)
		for r: Rect2 in holes:
			if r.position.x < mid and r.end.x > mid:
				spans.append(Vector2(clampf(r.position.y, y0, y1), clampf(r.end.y, y0, y1)))
		spans.sort()
		var y := y0
		for sp: Vector2 in spans:
			if sp.x > y:
				pieces.append([a, e, y, sp.x])
			y = maxf(y, sp.y)
		if y < y1:
			if not pieces.is_empty() and spans.is_empty() and pieces[-1][1] == a and pieces[-1][2] == y0 and pieces[-1][3] == y1:
				pieces[-1][1] = e # plain wall after plain wall: one piece
			else:
				pieces.append([a, e, y, y1])
	for pc: Array in pieces:
		var len: float = pc[1] - pc[0]
		var h: float = pc[3] - pc[2]
		if len < 0.01 or h < 0.01:
			continue
		var size := Vector3(len, h, thick) if along_x else Vector3(thick, h, len)
		var mid: float = (pc[0] + pc[1]) / 2
		var pos := Vector3(mid, (pc[2] + pc[3]) / 2, fixed) if along_x else Vector3(fixed, (pc[2] + pc[3]) / 2, mid)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		m.mesh = bm
		m.material_override = mat
		m.position = pos
		body.add_child(m)
		if not collide:
			continue
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		cs.shape = box
		cs.position = pos
		body.add_child(cs)


static func _box(b: Building, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = pos
	b.interior_root.add_child(m)
	return m


static func _lamp(b: Building, p: Vector3, ceiling: float) -> void:
	var y := ceiling - 0.9
	var n: Node3D = load(M + "lantern.glb").instantiate()
	n.position = Vector3(p.x, y, p.z)
	b.interior_root.add_child(n)
	var chain := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.02, ceiling - y - 0.42, 0.02)
	chain.mesh = cm
	chain.material_override = Visuals.material(Color("55504a"))
	chain.position.y = 0.42 + cm.size.y / 2
	n.add_child(chain)
	var o := OmniLight3D.new()
	o.position = Vector3(p.x, y + 0.1, p.z)
	o.light_color = LAMP_COLOR
	o.light_energy = 1.4
	o.omni_range = 6.5
	o.omni_attenuation = 1.3
	o.distance_fade_enabled = true
	o.distance_fade_begin = 30.0
	o.distance_fade_length = 10.0
	b.interior_root.add_child(o)
	b.lights.append(o)


# ---------------------------------------------------------------- placement helpers
## Model + optional box collider (size in model space, resting on the floor).
static func put(b: Building, model: String, p: Vector3, rot := 0.0, col := Vector3.ZERO) -> Node3D:
	var host: Node3D
	if col != Vector3.ZERO:
		var body := StaticBody3D.new()
		var s := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = col
		s.shape = box
		s.position.y = col.y / 2
		body.add_child(s)
		host = body
	else:
		host = Node3D.new()
	host.position = p
	host.rotation.y = rot
	b.interior_root.add_child(host)
	var n: Node3D = load(M + model + ".glb").instantiate()
	host.add_child(n)
	Visuals.texture(n)
	var pipe := n.find_child("Pipe", true, false) as MeshInstance3D
	if pipe: # stove flue (tools/forge/families/stove.py): stretched up to this room's ceiling
		pipe.scale.y = maxf(0.3, (b.interior.end.y + 0.02 - p.y - pipe.position.y) / maxf(0.1, pipe.get_aabb().end.y))
		var to := b.interior.get_center() - p # its fire door turned towards the room (round stove: any yaw fits)
		n.rotation.y = atan2(-to.x, -to.z) - rot
	return host


## Wall points: on the back wall at offset u, or on the left/right wall at distance v from the back.
static func back_wall(b: Building, u: float, y := 0.0) -> Vector3:
	return Vector3(b.interior.get_center().x + u, b.interior.position.y + y, b.interior.end.z - LINING - 0.02)


static func side_wall(b: Building, right: bool, v: float, y := 0.0) -> Vector3:
	var x := b.interior.end.x - LINING - 0.02 if right else b.interior.position.x + LINING + 0.02
	return Vector3(x, b.interior.position.y + y, b.interior.end.z - v)


const LEFT_WALL := -PI / 2 ## rotation for items on the left wall, facing into the room
const RIGHT_WALL := PI / 2


## Framed GPT image on a wall (texture on a thin 3D board).
static func picture(b: Building, tex: String, p: Vector3, rot: float, size: Vector2) -> Node3D:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = rot
	b.interior_root.add_child(root)
	var frame := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(size.x + 0.1, size.y + 0.1, 0.04)
	frame.mesh = fm
	frame.material_override = Visuals.textured("wood_dark", Color("4a2c1a"), 0.6)
	frame.position.z = -0.02
	root.add_child(frame)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	q.material_override = Visuals.image(tex)
	q.position.z = -0.045
	q.rotation.y = PI # quads face +Z; the room is towards -Z of a wall item
	root.add_child(q)
	return root


## Unframed image flat on a wall (poster print). `tint` multiplies the texture (own material, freed with the room).
static func decal(b: Building, tex: String, p: Vector3, rot: float, size: Vector2, tint := Color.WHITE) -> MeshInstance3D:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	q.mesh = qm
	var m: StandardMaterial3D = Visuals.image(tex).duplicate()
	m.albedo_color = tint
	q.material_override = m
	q.position = p
	q.rotation.y = rot + PI
	b.interior_root.add_child(q)
	return q


static func label(b: Building, text: String, p: Vector3, rot: float, size := 64, color := Color("2b2724")) -> Label3D:
	if _font == null:
		_font = load("res://assets/fonts/Rye-Regular.ttf")
	var l := Label3D.new()
	l.text = text
	l.font = _font
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = color
	l.outline_size = 0
	l.position = p
	l.rotation.y = rot + PI
	b.interior_root.add_child(l)
	return l


## Opens a counter UI (scripts/ui/services.gd) if the building is open.
static func service(b: Building, kind: String) -> Callable:
	return func(_p: Node) -> void:
		var ui := b.get_tree().get_first_node_in_group("game_ui")
		if ui:
			Services.open(ui, kind)


## Invisible interactable volume; `on_use` receives the player, `prompt` is a localisation key.
static func usable(b: Building, p: Vector3, size: Vector3, prompt: String, on_use: Callable) -> Interactable:
	var it := Interactable.make(size, Vector3(0, size.y / 2, 0))
	it.collision_layer = 8
	it.position = p
	it.prompt_key = prompt
	it.interacted.connect(on_use)
	b.interior_root.add_child(it)
	return it


static func note(key: String) -> Callable:
	return func(_p: Node) -> void: Game.notify(_t(key))


static func owner_at(b: Building, u: float, v: float, yaw := 0.0) -> void:
	b.work_spot = b.at(u, v)
	b.work_yaw = yaw


static func visit(b: Building, pts: Array) -> void:
	for p: Vector2 in pts:
		b.spots.append(b.at(p.x, p.y))


# ---------------------------------------------------------------- trades
## The bank hall (owner's concept sheet, town_bank2): the teller counter with three brass cages across
## the room, the vault on the +u wall behind it, the stair to the banker's office along the -u wall,
## the banker's desk corner (armchair, bookcase, globe, portrait) behind the counter, rope barriers,
## the red runner, benches and potted palms by the door. Facing the back wall the viewer's right is -u.
## Keep b.at(1.6, 2.0) free: BankRobbery puts the gold bag there, behind the counter's +u end.
static func _bank(b: Building) -> void:
	put(b, "bank_teller_counter", b.at(-0.2, 2.6), 0.0, Vector3(3.6, 1.1, 0.7))
	put(b, "bank_vault", side_wall(b, true, 0.95), RIGHT_WALL, Vector3(1.8, 2.3, 0.55))
	put(b, "bank_stair", b.at(-b.half_width() + 0.5, 1.4), 0.0, Vector3(1.0, 3.0, 2.55))
	put(b, "bank_desk", b.at(-1.1, 1.35), 0.0, Vector3(1.6, 0.8, 0.8))
	put(b, "bank_armchair", b.at(-1.1, 0.72), 0.0, Vector3(0.6, 0.6, 0.6))
	put(b, "bookcase", b.at(-1.0, 0.22), 0.0, Vector3(1.2, 2.0, 0.4))
	put(b, "bank_globe", b.at(0.25, 0.5), 0.3, Vector3(0.45, 1.0, 0.45))
	put(b, "bank_money_sack", b.at(2.2, 0.35), 0.3, Vector3(0.5, 0.7, 0.5))
	put(b, "bank_money_sack", b.at(1.75, 0.3), -0.5)
	picture(b, "ui/portraits/gentleman.png", back_wall(b, 1.0, 1.7), 0.0, Vector2(0.5, 0.6))
	picture(b, "ui/signs/bank.png", back_wall(b, 1.0, 2.55), 0.0, Vector2(0.8, 0.52))
	# queue rope on the -u side only: the +u side stays clear, it is the staff way round the counter
	put(b, "bank_rope_barrier", b.at(-1.3, 3.75), 0.0, Vector3(1.5, 0.95, 0.15))
	put(b, "bank_rug", b.at(0.0, 4.35, 0.025)) # the shell floor is 3 cm thick
	put(b, "bench", side_wall(b, false, 4.25) + Vector3(0.25, 0, 0), LEFT_WALL, Vector3(1.8, 0.5, 0.45))
	for u: float in [-1.75, 1.75]:
		put(b, "bank_plant", b.at(u, 4.8), 0.4 * u, Vector3(0.45, 1.0, 0.45))
	put(b, "wall_lamp", side_wall(b, true, 3.35, 2.1), RIGHT_WALL)
	put(b, "wall_lamp", side_wall(b, false, 3.35, 2.1), LEFT_WALL)
	usable(b, b.at(-0.2, 3.0), Vector3(3.4, 1.2, 0.3), "PROMPT_BANK", service(b, "bank"))
	owner_at(b, 0.2, 1.9) # reached round the +u end of the counter (1.5 m gap, 1 m past the vault)
	visit(b, [Vector2(-0.35, 3.35), Vector2(0.55, 3.35), Vector2(2.5, 4.4)]) # at the cages, inside the rope gap


## The sheriff's office (owner's concept sheet): the cage in the back right corner (bunk, straw, keys
## beside it), the desk with its lantern before the town map and the bookcase, the gun rack under a
## longhorn skull and the wanted board on the left wall, the stove by the front right window, a rug,
## coat hooks by the door. Facing the back wall the viewer's right is -u.
static func _sheriff(b: Building) -> void:
	var hw := b.half_width()
	var dp := b.depth()
	var cage := put(b, "jail_cage", b.at(-hw + 1.2, 2.0), 0.0, Vector3(2.4, 2.45, 0.12))
	var side := StaticBody3D.new() # bars on the room side of the cage
	var cs := CollisionShape3D.new()
	var sb := BoxShape3D.new()
	sb.size = Vector3(0.12, 2.45, 2.0)
	cs.shape = sb
	cs.position = Vector3(1.2, 1.225, 1.0)
	side.add_child(cs)
	cage.add_child(side)
	cage.name = "JailCage"
	put(b, "key_ring", back_wall(b, -0.7, 1.55))
	put(b, "desk", b.at(0.6, 1.9), 0.0, Vector3(1.5, 0.85, 0.75))
	put(b, "chair", b.at(0.6, 1.2), 0.0, Vector3(0.46, 0.5, 0.46))
	put(b, "lantern", b.at(1.1, 1.85, 0.8))
	put(b, "newspaper", b.at(0.4, 1.95, 0.8), 0.2)
	picture(b, "ui/map/world_map.png", back_wall(b, 0.6, 1.6), 0.0, Vector2(1.3, 0.85))
	put(b, "bookcase", b.at(hw - 0.65, 0.2), 0.0, Vector3(1.2, 2.0, 0.4))
	put(b, "gun_rack", side_wall(b, true, 1.35, 0.05), RIGHT_WALL)
	put(b, "longhorn_skull", side_wall(b, true, 1.35, 2.1), RIGHT_WALL)
	put(b, "stove", b.at(-hw + 0.6, dp - 0.9), 0.0, Vector3(0.6, 1.0, 0.6))
	put(b, "rug", b.at(-0.6, 3.3, 0.025)) # the shell floor is 3 cm thick
	put(b, "barrel", b.at(hw - 0.45, dp - 0.55), 0.4, Vector3(0.6, 0.9, 0.6))
	var hooks := put(b, "coat_pegs", Vector3(b.interior.get_center().x - 1.0, b.interior.position.y + 1.85, b.interior.position.z + LINING + 0.02), PI)
	hooks.name = "CoatHooks"
	# customisable wanted board: blank GPT templates + names printed in game (the daily troublemaker first)
	var names := OUTLAWS.duplicate()
	var r := RandomNumberGenerator.new()
	r.seed = Game.day * 7919
	for i in 3:
		var v := 2.45 + i * 0.7
		var p := side_wall(b, true, v, 1.55)
		picture(b, "ui/posters/wanted_%d.png" % (1 + (Game.day + i) % 6), p, RIGHT_WALL, Vector2(0.55, 0.78))
		var who: String = names.pop_at(r.randi() % names.size())
		# GPT bust printed in the template's blank frame, sepia-tinted like an engraving
		var face: String = WANTED_FACES[r.randi() % WANTED_FACES.size()]
		var q := decal(b, "ui/portraits/%s.png" % face, p + Vector3(-0.075, 0.0, 0), RIGHT_WALL, Vector2(0.24, 0.24), Color("b08a62"))
		q.set_meta("wanted_face", true)
		var l := label(b, who, p + Vector3(-0.07, -0.16, 0), RIGHT_WALL, 15)
		l.width = 170.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		var reward := label(b, "$%d" % (50 * (2 + r.randi() % 9)), p + Vector3(-0.07, -0.225, 0), RIGHT_WALL, 19, Color("a4452c"))
		reward.name = "Reward"
	usable(b, side_wall(b, true, 3.15, 0.9) - Vector3(0.3, 0, 0), Vector3(0.6, 1.4, 2.2), "PROMPT_WANTED", service(b, "sheriff"))
	owner_at(b, 0.6, 1.2)
	visit(b, [Vector2(-0.4, 3.4), Vector2(1.7, 3.6)])


## The Dusty Creek Gazette (owner's concept sheet): the press against the back wall, the town map
## beside it, the stove in the corner, two desks facing the door over a rug, books on the left,
## filing cabinets on the right, clippings pinned up. Side windows are at v = 1.65 and 4.35.
static func _offices(b: Building) -> void:
	var hw := b.half_width() # facing the back wall, the viewer's right is -u (left wall helper)
	put(b, "printing_press", b.at(0.9, 0.75), 0.0, Vector3(1.75, 1.75, 0.9))
	put(b, "news_board", back_wall(b, hw - 0.65, 1.2), 0.0)
	put(b, "stove", b.at(-hw + 0.55, 0.6), 0.0, Vector3(0.6, 1.0, 0.6))
	picture(b, "ui/map/world_map.png", back_wall(b, -1.45, 1.75), 0.0, Vector2(1.5, 1.0))
	usable(b, back_wall(b, -1.45, 1.0) - Vector3(0, 0, 0.3), Vector3(1.6, 1.5, 0.4), "PROMPT_MAP", func(_p: Node) -> void:
		var ui := b.get_tree().get_first_node_in_group("game_ui")
		if ui and ui.has_method("open_map"):
			ui.open_map())
	for d: Array in [[1.9, 3.4], [-1.5, 3.3]]: # desks facing the door, chair behind
		put(b, "desk", b.at(d[0], d[1]), 0.0, Vector3(1.5, 0.85, 0.75))
		put(b, "chair", b.at(d[0], d[1] - 0.65), 0.0, Vector3(0.46, 0.5, 0.46))
		put(b, "newspaper", b.at(d[0] - 0.3, d[1] + 0.12, 0.8), -0.2)
	put(b, "rug", b.at(0.2, 4.4), PI / 2)
	put(b, "bookcase", side_wall(b, true, 3.0) - Vector3(0.22, 0, 0), RIGHT_WALL, Vector3(1.2, 2.0, 0.4))
	put(b, "news_board", side_wall(b, true, 5.6, 1.15), RIGHT_WALL)
	for v: float in [2.6, 3.2, 5.55]:
		put(b, "filing_cabinet", side_wall(b, false, v) + Vector3(0.32, 0, 0), LEFT_WALL, Vector3(0.55, 1.3, 0.6))
	owner_at(b, 1.9, 2.75)
	visit(b, [Vector2(0.0, 5.3), Vector2(-0.4, 4.6)])


## The post office (owner's concept sheet, tools/forge/families/post_office.py): a long counter with
## letters and parcels before two pigeon-hole cabinets on the back wall, the telegraph corner (desk,
## key, lamp) under the -x side window, the stove under the chimney, crates and mail sacks in the far
## -x corner, parcels behind the big front window, a red rug, a bench along the +x wall. Facing the
## back wall the viewer's right is -u. The facade's painted words (MAIL, TELEGRAPH) come from the JSON.
static func _post_office(b: Building) -> void:
	var hw := b.half_width()
	var dp := b.depth()
	put(b, "shop_counter", b.at(1.15, 1.9), 0.0, Vector3(2.5, 1.1, 0.75))
	put(b, "shop_counter", b.at(-1.35, 1.9), 0.0, Vector3(2.5, 1.1, 0.75))
	for u: float in [-0.85, 0.85]: # pigeon-hole wall behind the counter
		put(b, "mail_cabinet", b.at(u, 0.25), 0.0, Vector3(1.6, 2.0, 0.4))
	put(b, "parcel", b.at(1.9, 2.05, 1.06), 0.2)
	put(b, "parcel", b.at(-2.1, 2.0, 1.06), -0.3)
	put(b, "newspaper", b.at(-0.9, 1.95, 1.06), 0.3) # letters being sorted
	put(b, "lantern", b.at(0.35, 1.85, 1.06))
	put(b, "stove", b.at(hw - 0.55, 1.95), 0.0, Vector3(0.6, 1.0, 0.6)) # under the chimney
	put(b, "parcel", b.at(hw - 0.4, 0.4), 0.3)
	put(b, "parcel", b.at(hw - 0.45, 0.45, 0.26), -0.2)
	put(b, "parcel", b.at(hw - 0.35, 1.0), 0.1)
	put(b, "crate", b.at(-hw + 0.42, 0.42), 0.15, Vector3(0.6, 0.6, 0.6))
	put(b, "crate", b.at(-hw + 0.42, 0.42, 0.6), -0.25)
	put(b, "parcel", b.at(-hw + 1.1, 0.35), 0.4)
	put(b, "post_mail_sack", b.at(-2.3, 0.4), 0.3, Vector3(0.5, 0.7, 0.4))
	put(b, "post_mail_sack", b.at(-hw + 1.0, 0.95), -0.6)
	# telegraph corner: desk against the -x wall under its window, key, lamp, stool
	var tv := 3.4
	put(b, "desk", side_wall(b, false, tv) + Vector3(0.4, 0, 0), RIGHT_WALL, Vector3(1.5, 0.85, 0.75))
	put(b, "post_telegraph", side_wall(b, false, tv + 0.1, 0.8) + Vector3(0.45, 0, 0), LEFT_WALL)
	var lamp := side_wall(b, false, tv - 0.5, 0.8) + Vector3(0.3, 0, 0)
	put(b, "lantern", lamp)
	_candle_light(b, lamp + Vector3(0, 0.25, 0), 0.9, 3.5)
	put(b, "newspaper", side_wall(b, false, tv + 0.55, 0.8) + Vector3(0.4, 0, 0), 1.2)
	put(b, "stool", side_wall(b, false, tv) + Vector3(1.15, 0, 0), 0.0, Vector3(0.38, 0.75, 0.38))
	# parcels on crates behind the big front window, the bench, the rug
	for u: float in [0.55, 1.45]:
		put(b, "crate", b.at(u, dp - 0.4), 0.05, Vector3(0.6, 0.6, 0.6))
	put(b, "parcel", b.at(0.5, dp - 0.4, 0.62), 0.1)
	put(b, "parcel", b.at(1.5, dp - 0.45, 0.62), -0.25)
	put(b, "parcel", b.at(1.45, dp - 0.4, 0.88), 0.4)
	put(b, "bench", side_wall(b, true, 3.7) - Vector3(0.3, 0, 0), RIGHT_WALL, Vector3(1.8, 0.5, 0.45))
	put(b, "rug", b.at(0.1, 3.5, 0.025))
	for w: Dictionary in b.info.get("labels", []): # painted words on the facade (MAIL box, TELEGRAPH board)
		var c: Array = w.center
		var l := label(b, _t(w.text), Vector3(c[0], c[1], c[2]), 0.0, int(w.size), Color(w.get("color", "2b2724")))
		l.double_sided = false
	usable(b, b.at(1.15, 2.4), Vector3(2.5, 1.2, 0.3), "PROMPT_POST", service(b, "post"))
	owner_at(b, 1.15, 1.2)
	visit(b, [Vector2(0.9, 2.9), Vector2(-1.2, 2.8), Vector2(2.6, 3.6)])


## The general store (owner's concept sheet): jar shelves on the back and side walls, the counter with
## its runner, scale, till and lantern, a red rug before it, the swinging back-room doors under the
## pickaxe banner, the stove under the chimney, barrels, sacks, apples and a coiled rope. Facing the
## back wall the viewer's right is -u. Shell: tools/forge/families/general_store.py.
static func _general_store(b: Building) -> void:
	var hw := b.half_width()
	var dp := b.depth()
	put(b, "gstore_counter", b.at(1.4, 2.0), 0.0, Vector3(3.0, 1.0, 0.7))
	put(b, "gstore_scale", b.at(0.35, 2.0, 1.0), 0.3)
	put(b, "cash_register", b.at(2.3, 1.95, 1.0))
	put(b, "lantern", b.at(0.95, 2.1, 1.0))
	put(b, "gstore_jar_shelf", back_wall(b, 2.75) - Vector3(0, 0, 0.21), 0.0, Vector3(1.6, 2.4, 0.42))
	put(b, "gstore_jar_shelf", side_wall(b, true, 2.3) - Vector3(0.21, 0, 0), RIGHT_WALL, Vector3(1.6, 2.4, 0.42))
	put(b, "gstore_jar_shelf", side_wall(b, false, 2.0) + Vector3(0.21, 0, 0), LEFT_WALL, Vector3(1.6, 2.4, 0.42))
	var doors := put(b, "gstore_back_doors", back_wall(b, -1.6), 0.0)
	doors.scale.y = 0.85 # the room is 2.7 m high: leave space for the banner
	var banner := put(b, "gstore_banner", back_wall(b, -1.6, 2.6), 0.0)
	banner.scale = Vector3(0.85, 0.85, 1.0)
	put(b, "stove", b.at(-hw + 0.5, 0.55), 0.0, Vector3(0.6, 1.0, 0.6))
	put(b, "gstore_rug", b.at(0.0, 3.6, 0.025)) # the shell floor is 3 cm thick
	put(b, "barrel", b.at(-hw + 0.5, dp - 0.5), 0.4, Vector3(0.65, 0.95, 0.65))
	put(b, "barrel", b.at(-0.5, 0.5), 1.2, Vector3(0.65, 0.95, 0.65))
	put(b, "crate", b.at(hw - 0.45, dp - 0.5), 0.2, Vector3(0.6, 0.6, 0.6))
	put(b, "crate", b.at(hw - 0.45, dp - 0.5, 0.6), 0.6)
	put(b, "gstore_apple_crate", b.at(hw - 0.45, 3.75), 0.1, Vector3(0.6, 0.4, 0.45))
	put(b, "sack", b.at(-hw + 0.45, 3.3), 0.3, Vector3(0.5, 0.6, 0.4))
	put(b, "sack", b.at(-hw + 0.5, 3.75), 1.7)
	put(b, "sack", b.at(0.1, 0.45), 2.4)
	put(b, "lasso", side_wall(b, false, dp - 0.6, 1.4), LEFT_WALL)
	usable(b, b.at(1.4, 2.45), Vector3(2.5, 1.2, 0.3), "PROMPT_SHOP", service(b, "general_store"))
	owner_at(b, 1.4, 1.2)
	visit(b, [Vector2(-1.0, 1.0), Vector2(0.4, 2.9), Vector2(-1.6, 2.6)])


## The barber shop (owner's concept sheet "BARBIER", town_barber: 5.7 x 4.6 m room): the vanity with two
## basins against the back wall under two arched mirrors and three wall lamps, two red chairs facing it,
## the red rug before them, the stove on the +u wall under the chimney with the shelf of tonics and towels
## and a cabinet with the shaving bowl, the waiting bench under the shop window, a towel rail and a
## portrait on the -u side, the washroom corner left of the door. Facing the back wall the viewer's right
## is -u. tools/forge/families/barber.py builds the shell and the barber_* props.
static func _barber(b: Building) -> void:
	var hw := b.half_width()
	put(b, "barber_vanity", back_wall(b, -0.3), 0.0, Vector3(2.6, 0.9, 0.55))
	for u: float in [-0.95, 0.35]: # mirrors over the basins, a chair before each
		put(b, "barber_mirror", back_wall(b, u))
		put(b, "barber_chair2", b.at(u, 1.55), PI, Vector3(0.62, 1.2, 0.62))
	for u: float in [-1.75, -0.3, 1.15]:
		put(b, "barber_wall_lamp", back_wall(b, u, 1.75))
	var glow := OmniLight3D.new() # warm light over the mirrors (the wall lamps glow)
	glow.position = b.at(-0.3, 0.6, 2.0)
	glow.light_color = LAMP_COLOR
	glow.light_energy = 0.9
	glow.omni_range = 4.0
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 30.0
	glow.distance_fade_length = 10.0
	b.interior_root.add_child(glow)
	b.lights.append(glow)
	put(b, "barber_rug", b.at(-0.3, 3.0, 0.025)) # the shell floor is 3 cm thick
	put(b, "barber_stove", b.at(hw - 0.55, 1.5), RIGHT_WALL, Vector3(0.6, 1.0, 0.6)) # under the model's chimney
	put(b, "barber_shelf", side_wall(b, true, 2.75) - Vector3(0.2, 0, 0), RIGHT_WALL, Vector3(0.9, 1.9, 0.36))
	put(b, "barber_cabinet", b.at(hw - 0.35, 4.0), RIGHT_WALL, Vector3(0.6, 0.85, 0.45))
	put(b, "bench", b.at(1.2, 4.3), PI, Vector3(1.8, 0.5, 0.45))
	put(b, "hat_rack", b.at(0.45, 4.2), 0.0, Vector3(0.4, 1.8, 0.4))
	put(b, "barber_towel_rail", side_wall(b, false, 1.0, 1.5), LEFT_WALL)
	picture(b, "ui/portraits/gentleman.png", back_wall(b, -2.25, 1.75), 0.0, Vector2(0.42, 0.52))
	# washroom corner (front -u corner, door on its back side): the model plus its partition colliders
	var a := b.interior
	put(b, "barber_washroom", Vector3(a.position.x, a.position.y, a.position.z))
	var parts := StaticBody3D.new()
	parts.name = "Washroom"
	b.interior_root.add_child(parts)
	for box: Array in [[Vector3(0.08, 2.2, 1.5), Vector3(1.3, 1.1, 0.75)], [Vector3(0.5, 2.2, 0.08), Vector3(0.25, 1.1, 1.5)],
			[Vector3(0.1, 2.2, 0.08), Vector3(1.25, 1.1, 1.5)], [Vector3(1.2, 0.8, 0.5), Vector3(0.6, 0.4, 0.3)]]:
		var size: Vector3 = box[0]
		var off: Vector3 = box[1]
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		cs.position = a.position + off
		parts.add_child(cs)
	usable(b, b.at(-0.3, 1.55), Vector3(3.0, 1.3, 0.9), "PROMPT_SHAVE", service(b, "barber"))
	owner_at(b, -0.3, 0.95, PI)
	visit(b, [Vector2(-0.95, 2.4), Vector2(0.35, 2.4), Vector2(1.2, 3.75), Vector2(-2.2, 2.4)])


## The undertaker's parlour (owner's concept sheet): the casket on its stand under a purple cloth in the
## middle, a red rug before it and the wheel chandelier above (open roof in the shell: info.vault);
## shelves of jars with a skull, a chest of drawers and a draped table on the left of the back wall, the
## skeleton before purple drapes at the left window, the cross and a portrait on the back wall, standing
## coffins and one on the floor on the right, candles everywhere. Facing the back wall the viewer's
## right is -u. tools/forge/families/undertaker.py builds the shell and the undertaker_* props.
static func _undertaker(b: Building) -> void:
	var hw := b.half_width()
	var d := b.depth()
	put(b, "undertaker_casket", b.at(-0.3, 2.15), 0.0, Vector3(2.1, 1.2, 0.75))
	put(b, "undertaker_chandelier", b.at(-0.3, 2.15, 2.52)) # hangs from the middle tie beam
	_candle_light(b, b.at(-0.3, 2.15, 1.95), 1.8, 7.0)
	put(b, "rug", b.at(-0.3, 3.55, 0.025)) # on top of the 3 cm shell floor
	put(b, "candle_stand", b.at(-1.6, 1.45), 0.0, Vector3(0.3, 1.6, 0.3))
	_candle_light(b, b.at(-1.6, 1.45, 1.9), 0.6, 3.0)
	put(b, "undertaker_shelves", b.at(1.0, 0.27), 0.0, Vector3(2.0, 2.1, 0.38))
	put(b, "undertaker_chest", b.at(hw - 0.55, 0.33), 0.0, Vector3(0.9, 0.85, 0.45))
	_candle_light(b, b.at(hw - 0.3, 0.33, 1.15), 0.5, 3.0)
	put(b, "undertaker_table", b.at(1.6, 1.15), 0.15, Vector3(0.7, 0.8, 0.7))
	put(b, "undertaker_skeleton", b.at(hw - 0.65, 1.9), 0.45, Vector3(0.5, 1.75, 0.4))
	put(b, "undertaker_drapes", side_wall(b, true, 2.35, 2.42), RIGHT_WALL)
	put(b, "undertaker_cross", back_wall(b, -0.8, 1.5))
	picture(b, "ui/portraits/gentleman.png", back_wall(b, -2.0, 1.6), 0.0, Vector2(0.6, 0.6))
	label(b, _t("UNDERTAKER_SIGN"), back_wall(b, -1.4, 2.3), 0.0, 30, Color("efe3c8")).outline_size = 8
	for v: float in [0.55, 1.3]: # coffin stock on the right wall
		put(b, "undertaker_coffin_upright", side_wall(b, false, v) + Vector3(0.19, 0, 0), LEFT_WALL, Vector3(0.66, 1.95, 0.34))
	put(b, "coffin", b.at(-hw + 0.4, d - 1.05), 0.0, Vector3(0.65, 0.55, 2.0))
	put(b, "undertaker_candles", b.at(-hw + 0.4, d - 0.5, 0.54))
	_candle_light(b, b.at(-hw + 0.4, d - 0.5, 0.9), 0.4, 2.5)
	put(b, "crate", b.at(hw - 0.55, d - 0.55), 0.2, Vector3(0.6, 0.6, 0.6))
	put(b, "undertaker_candles", b.at(hw - 0.55, d - 0.55, 0.62), 0.5)
	_candle_light(b, b.at(hw - 0.55, d - 0.55, 0.95), 0.5, 3.0)
	usable(b, b.at(-0.3, 2.15), Vector3(2.2, 1.2, 0.95), "PROMPT_COFFIN", service(b, "undertaker"))
	owner_at(b, -0.3, 1.2)
	visit(b, [Vector2(-0.3, 3.3), Vector2(1.5, 3.4)])


## Hotel Dusty Spur (owner's concept sheet): the reception desk with its lamps before the pigeonhole key
## board in the middle of the back wall, the luggage in the back corner on the left (+u), the lounge
## (red sofa against the +u wall, coffee table, two wing armchairs, lamp table) at the front left, the red
## rug and the brass chandelier between door and desk, plants, the staircase on the right (-u) climbing
## to the bedrooms. tools/forge/families/hotel.py builds the shell and the hotel_* props.
static func _hotel(b: Building) -> void:
	var hw := b.half_width()
	var d := b.depth()
	var up := 3.3 # upper floor height above the ground floor
	# ground floor: lobby
	put(b, "hotel_reception_desk", b.at(0.6, 1.5), 0.0, Vector3(2.5, 1.1, 0.85))
	put(b, "hotel_key_board", back_wall(b, 0.6), 0.0)
	picture(b, "ui/signs/hotel.png", back_wall(b, 0.6, 2.75), 0.0, Vector2(0.9, 0.61))
	put(b, "hotel_rug", b.at(0.3, 3.45, 0.03)) # on top of the 3 cm shell floor
	put(b, "hotel_chandelier", b.at(0.4, 3.6, up - 0.16)) # hangs from the upper floor slab
	var glow := OmniLight3D.new()
	glow.position = b.at(0.4, 3.6, up - 0.9)
	glow.light_color = LAMP_COLOR
	glow.light_energy = 1.6
	glow.omni_range = 6.5
	glow.omni_attenuation = 1.3
	glow.distance_fade_enabled = true
	glow.distance_fade_begin = 30.0
	glow.distance_fade_length = 10.0
	b.interior_root.add_child(glow)
	b.lights.append(glow)
	put(b, "hotel_sofa", b.at(hw - 0.45, 3.85), RIGHT_WALL, Vector3(1.9, 0.9, 0.85))
	put(b, "hotel_coffee_table", b.at(hw - 1.4, 3.85), PI / 2, Vector3(1.0, 0.5, 0.55))
	put(b, "hotel_armchair", b.at(hw - 1.55, 2.6), 0.0, Vector3(0.82, 1.1, 0.8))
	put(b, "hotel_armchair", b.at(hw - 1.55, d - 0.5), PI, Vector3(0.82, 1.1, 0.8))
	put(b, "hotel_lamp_table", b.at(hw - 0.35, 2.55), 0.0, Vector3(0.5, 0.7, 0.5))
	put(b, "hotel_luggage", b.at(hw - 0.75, 0.45), 0.1, Vector3(1.3, 1.0, 0.6))
	put(b, "hotel_plant", b.at(hw - 0.4, d - 0.4), 0.0, Vector3(0.5, 1.2, 0.5))
	put(b, "hotel_plant", b.at(-1.3, 0.4), 2.1, Vector3(0.5, 1.2, 0.5))
	# stairs along the left wall, climbing towards the back, landing at v = 0.7. 1.4 m wide:
	# the navmesh keeps 0.4 m from each edge, so a 1 m flight would be too narrow for NPCs
	var sw := 1.4
	var sx := -hw + sw / 2 + 0.05
	# run 3.6 m (42 deg, under the 45 deg walk/nav limit) so the foot keeps 1.2 m clear of the facade
	var run := 3.6
	var st := put(b, "stairs", b.at(sx, 0.7 + run), PI)
	st.scale = Vector3(sw, 1.0, run / 4.2)
	var ramp := StaticBody3D.new()
	var rs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var ang := atan2(up, run)
	box.size = Vector3(sw, 0.08, sqrt(run * run + up * up))
	rs.shape = box
	ramp.add_child(rs)
	ramp.position = b.at(sx, 0.7 + run / 2, up / 2 - 0.04)
	ramp.rotation.x = -ang # high end towards the back wall (+Z)
	b.interior_root.add_child(ramp)
	# upper floor slab (with the stairwell left open) + railing along the well
	var y := b.interior.position.y + up
	var wood := Visuals.textured("parquet", Color("b88a5a"), 0.4)
	var well := b.interior.position.x + sw + 0.1
	_slab(b, Vector3(well, y, b.interior.position.z), Vector3(b.interior.end.x, y, b.interior.end.z), wood)
	_slab(b, Vector3(b.interior.position.x, y, b.interior.end.z - 0.7), Vector3(well, y, b.interior.end.z), wood)
	var v := 2.2 # leave 1.7 m between the landing and the first rail: the way into the corridor
	while v < d - 0.2:
		put(b, "railing", b.at(sx + sw / 2 + 0.05, v, up), PI / 2, Vector3(1.0, 1.0, 0.08))
		v += 1.0
	# two rooms on the right, separated by partitions with door gaps (corridor on the left)
	var px := -hw + sw + 1.4 # 1.3 m corridor between the stairwell rail and the rooms
	for i in int(d):
		var vv := i + 0.5
		if absf(vv - d * 0.25) < 0.6 or absf(vv - d * 0.75) < 0.6:
			continue # room doors
		put(b, "partition", b.at(px, vv, up), PI / 2, Vector3(1.0, 3.2, 0.1))
	var room_w := hw - px
	for i in ceili(room_w):
		put(b, "partition", b.at(px + i + 0.5, d * 0.5, up), 0.0, Vector3(1.0, 3.2, 0.1))
	for k in 2:
		var cv := d * (0.25 + 0.5 * k)
		put(b, "hotel_bed", b.at(hw - 1.05, cv, up), RIGHT_WALL, Vector3(1.2, 0.7, 2.0))
		put(b, "nightstand", b.at(hw - 0.3, cv - 0.9 * (1 - 2 * k), up), RIGHT_WALL, Vector3(0.45, 0.6, 0.4))
		put(b, "wardrobe", b.at(px + 0.35, cv + 0.6 * (1 - 2 * k), up), LEFT_WALL, Vector3(1.0, 2.0, 0.55))
		put(b, "trunk", b.at(hw - 2.5, cv, up), RIGHT_WALL, Vector3(0.9, 0.7, 0.5))
		_lamp(b, b.at(px + room_w / 2, cv), b.interior.end.y + 0.35) # lantern 0.55 m under the 2.7 m ceiling
		usable(b, b.at(hw - 1.05, cv, up), Vector3(2.0, 0.8, 1.1), "PROMPT_BED", note("NOTE_BED"))
	usable(b, b.at(0.6, 2.05), Vector3(2.5, 1.2, 0.3), "PROMPT_HOTEL", service(b, "hotel"))
	owner_at(b, 0.6, 0.85)
	visit(b, [Vector2(0.6, 2.5), Vector2(1.1, 3.9), Vector2(-0.8, 3.4)])


static func _slab(b: Building, lo: Vector3, hi: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(hi.x - lo.x, 0.16, hi.z - lo.z)
	s.shape = box
	body.add_child(s)
	body.position = Vector3((lo.x + hi.x) / 2, lo.y - 0.08, (lo.z + hi.z) / 2)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	m.mesh = bm
	m.material_override = mat
	body.add_child(m)
	var under := MeshInstance3D.new() # the lobby sees a plank ceiling, not the parquet of the floor above
	var um := BoxMesh.new()
	um.size = Vector3(box.size.x, 0.02, box.size.z) - Vector3(0.002, 0, 0.002)
	under.mesh = um
	under.position.y = -0.08
	under.material_override = Visuals.textured("wood_dark", Color("6b4226"), 0.5)
	body.add_child(under)
	b.interior_root.add_child(body)


## The stable (owner's concept sheet): a plank aisle from the door to the gated back opening, three
## boxes on each side (stall fronts with half doors, dividers), four horses looking into the aisle,
## hay in the two empty boxes, saddle, bucket, pitchfork, lasso and horseshoes. The viewer facing
## the back wall has -u on the right. Boxes span v 0-2.5, 2.5-5 and 5-7.5.
static func _stable(b: Building) -> void:
	var hw := b.half_width()
	var aisle := 1.3
	var coats := [Color("8a5a35"), Color("6f6a66"), Color("4a2c1a"), Color("d9c3a0")]
	var boxes := [[1, 1.25], [1, 3.75], [-1, 1.25], [-1, 3.75], [1, 6.25], [-1, 6.25]] # side (+u = left), v
	for i in boxes.size():
		var sd: int = boxes[i][0]
		var v: float = boxes[i][1]
		var rot := -PI / 2 if sd > 0 else PI / 2 # front faces the aisle
		put(b, "stall_front", b.at(sd * aisle, v), rot, Vector3(2.5, 1.4, 0.16))
		if i < 4:
			var h := put(b, "horse", b.at(sd * (aisle + 1.25), v), rot, Vector3(0.6, 1.8, 2.0))
			Visuals.tint(h, {"coat": coats[i], "mane": Color("2b2724") if i != 3 else Color("efe3c8")})
			usable(b, b.at(sd * (aisle - 0.35), v), Vector3(0.6, 1.8, 1.2), "PROMPT_HORSE", service(b, "stable"))
		elif i == 4: # front left box: the horse looks out over the street half door
			var h := put(b, "horse", b.at(sd * 2.75, v + 0.05), 0.0, Vector3(0.6, 1.8, 2.0))
			Visuals.tint(h, {"coat": Color("9a5f34"), "mane": Color("2b2724")})
			usable(b, b.at(sd * (aisle - 0.35), v), Vector3(0.6, 1.8, 1.2), "PROMPT_HORSE", service(b, "stable"))
		else:
			put(b, "saddle_stand", b.at(sd * (hw - 0.9), v), rot, Vector3(0.8, 1.1, 0.4))
			put(b, "bucket", b.at(sd * (hw - 0.5), v + 0.9), 0.3)
			put(b, "hay_bale", b.at(sd * (hw - 0.7), v - 0.7), PI / 2 + 0.1, Vector3(0.5, 0.46, 1.0))
			put(b, "hay_bale", b.at(sd * (hw - 0.7), v - 0.7, 0.46), PI / 2 - 0.08)
	for v: float in [2.5, 5.0]: # dividers between boxes, along u
		for sd: int in [-1, 1]:
			put(b, "stall", b.at(sd * (aisle + hw) / 2, v), PI / 2, Vector3(0.16, 1.45, hw - aisle))
	for sd: int in [-1, 1]: # lasso and horseshoe on the posts by the aisle
		put(b, "horseshoe", b.at(sd * aisle, 2.5, 2.0) + Vector3(0, 0, 0.0), -sd * PI / 2)
	put(b, "lasso", b.at(-aisle, 5.0, 1.4) + Vector3(0.08, 0, 0), -PI / 2)
	Lasso.stable_hook(b.interior_root, b.at(-aisle, 5.0, 1.15) + Vector3(0.2, 0, 0)) # buy / take / hang the lasso (owner playtest D2)
	var fork := put(b, "pitchfork", b.at(aisle - 0.25, 0.25), 0.4)
	fork.rotation.x = -0.25
	put(b, "bucket", b.at(-aisle + 0.35, 0.5), 0.0)
	put(b, "trough", b.at(aisle - 0.45, 5.0), PI / 2, Vector3(1.6, 0.6, 0.6))
	put(b, "hay_bale", b.at(-aisle + 0.5, 6.9), 0.2, Vector3(1.0, 0.46, 0.5))
	owner_at(b, -0.4, 4.0, PI / 2)
	visit(b, [Vector2(0.3, 6.0), Vector2(-0.2, 2.8)])


## The ranch stables (owner's concept sheet): a wide plank aisle, two boxes on each side (stall
## fronts with half doors, dividers), four horses - the front left one looks out of the street
## opening - and at the back a tack corner (hay, saddle stand, barrel, sack) on the left and a
## workshop on the right: workbench, tool rack, shelves, pitchfork. +u is the viewer's left when
## facing the back wall. Boxes span v 2.7-5.2 and 5.2-7.7 (front wall at v = depth).
static func _ranch_stable(b: Building) -> void:
	var hw := b.half_width()
	var d := b.depth()
	var aisle := 2.4
	var coats := [Color("9a5f34"), Color("6f6a66"), Color("4a2c1a"), Color("c9a578")]
	var boxes := [[1, d - 1.25], [1, d - 3.75], [-1, d - 1.25], [-1, d - 3.75]] # side, v
	for i in boxes.size():
		var sd: int = boxes[i][0]
		var v: float = boxes[i][1]
		var rot := -PI / 2 if sd > 0 else PI / 2 # front faces the aisle
		put(b, "stall_front", b.at(sd * aisle, v), rot, Vector3(2.5, 1.4, 0.16))
		var h: Node3D
		if i == 0: # front left: looks out over the street half door
			h = put(b, "horse", b.at(sd * 3.75, v + 0.15), 0.0, Vector3(0.6, 1.8, 2.0))
		else:
			h = put(b, "horse", b.at(sd * (aisle + 1.2), v), rot, Vector3(0.6, 1.8, 2.0))
		Visuals.tint(h, {"coat": coats[i], "mane": Color("efe3c8") if i == 3 else Color("2b2724")})
		usable(b, b.at(sd * (aisle - 0.35), v), Vector3(0.6, 1.8, 1.2), "PROMPT_HORSE", service(b, "stable"))
	for v: float in [d - 5.0, d - 2.5]: # dividers between and behind the boxes
		for sd: int in [-1, 1]:
			put(b, "stall", b.at(sd * (aisle + hw) / 2, v), PI / 2, Vector3(0.16, 1.45, hw - aisle))
	# tack corner, back left
	put(b, "hay_bale", b.at(hw - 0.35, 0.8), PI / 2 + 0.05, Vector3(0.5, 0.46, 1.0))
	put(b, "hay_bale", b.at(hw - 0.35, 1.85), PI / 2 - 0.04, Vector3(0.5, 0.46, 1.0))
	put(b, "hay_bale", b.at(hw - 0.35, 1.3, 0.46), PI / 2 + 0.1)
	put(b, "hay_bale", b.at(hw - 1.0, 0.45), 0.0, Vector3(1.0, 0.46, 0.5))
	put(b, "saddle_stand", b.at(aisle - 0.3, 1.2), -PI / 2, Vector3(0.8, 1.1, 0.4))
	put(b, "barrel", b.at(aisle - 0.5, 2.25), 0.4, Vector3(0.65, 0.95, 0.65))
	put(b, "sack", b.at(aisle - 0.9, 2.3), 1.2)
	put(b, "bull_skull", back_wall(b, hw - 1.4, 2.05), 0.0)
	put(b, "horseshoe", back_wall(b, hw - 2.4, 1.7), 0.0)
	# workshop, back right
	put(b, "workbench", side_wall(b, false, 1.3) + Vector3(0.4, 0, 0), LEFT_WALL, Vector3(2.0, 0.95, 0.75))
	put(b, "tool_rack", side_wall(b, false, 1.3, 1.15), LEFT_WALL)
	put(b, "wall_shelf", back_wall(b, -hw + 1.1, 0.0), 0.0)
	put(b, "bucket", b.at(-hw + 0.5, 2.3), 0.2)
	var fork := put(b, "pitchfork", b.at(-aisle + 0.3, 0.25), 0.3)
	fork.rotation.x = -0.25
	put(b, "lasso", back_wall(b, -0.9, 1.3), 0.0)
	# aisle: trough by the first post, a lantern on a post, loose hay
	put(b, "trough", b.at(aisle - 0.5, d - 5.6), PI / 2, Vector3(1.6, 0.6, 0.6))
	put(b, "wall_lantern", b.at(-aisle + 0.1, d - 5.0, 1.8), PI / 2)
	put(b, "hay_bale", b.at(-aisle + 0.6, d - 6.0), 0.3, Vector3(1.0, 0.46, 0.5))
	owner_at(b, -0.6, 1.9, 0.0)
	visit(b, [Vector2(0.4, 3.6), Vector2(-0.6, 5.4)])


## The chapel (owner's concept sheet): red runner down the centre aisle between two blocks of pews, the
## altar on its dais before the tall stained window with the big cross, candelabras either side, the
## pulpit and the confessional on the left, the hooded saint on the right, timber pillars between the
## windows carrying red banners near the altar, two iron ring chandeliers hung from the trusses and the
## organ gallery over the door. The open roof is in the shell (info.vault).
static func _church(b: Building) -> void:
	var hw := b.half_width()
	var d := b.depth()
	put(b, "church_carpet", b.at(0.0, d / 2 + 0.6, 0.03)) # on top of the 3 cm shell floor
	put(b, "church_altar", b.at(0.0, 1.1), 0.0, Vector3(2.5, 1.1, 1.3))
	put(b, "church_cross", back_wall(b, 0.0, 0.55))
	for u: float in [-1.7, 1.7]:
		put(b, "church_candelabra", b.at(u, 1.0), 0.0, Vector3(0.4, 1.5, 0.4))
		_candle_light(b, b.at(u, 1.0, 1.6), 0.6, 3.5)
	_candle_light(b, b.at(0.0, 1.0, 1.4), 0.7, 4.0)
	put(b, "church_pulpit", b.at(-1.9, 2.1), 0.35, Vector3(0.8, 1.2, 0.7))
	put(b, "church_confessional", b.at(-hw + 0.5, 1.2), -PI / 2, Vector3(1.5, 2.5, 0.9))
	put(b, "church_statue", b.at(hw - 0.45, 1.3), PI / 2 + 0.3, Vector3(0.65, 1.9, 0.65))
	for v: float in [3.1, 4.15, 5.2, 6.25]:
		for u: float in [-2.05, 2.05]:
			put(b, "church_pew", b.at(u, v), PI, Vector3(2.7, 1.1, 0.55))
	for v: float in [1.775, 3.725, 5.675]: # posts between the windows (shell: SIDE_Y)
		for right: bool in [true, false]:
			put(b, "church_pillar", side_wall(b, right, v), RIGHT_WALL if right else LEFT_WALL)
	for right: bool in [true, false]: # banners on the posts nearest the altar
		var p := side_wall(b, right, 1.775, 3.9) + Vector3(-0.27 if right else 0.27, 0, 0)
		put(b, "church_banner", p, RIGHT_WALL if right else LEFT_WALL)
	for v: float in [3.725, 5.675]: # chandeliers under the collar beams (shell: trusses, 5.85 m above the floor)
		var c := put(b, "church_chandelier", b.at(0.0, v, 4.7))
		var chain := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.03, 0.75, 0.03)
		chain.mesh = cm
		chain.material_override = Visuals.material(Color("3e3a36"))
		chain.position.y = 0.85
		c.add_child(chain)
		_candle_light(b, b.at(0.0, v, 3.4), 1.5, 8.0)
	var gal := put(b, "church_gallery", Vector3(b.interior.get_center().x, b.interior.position.y, b.interior.position.z + LINING))
	gal.name = "OrganGallery"
	usable(b, b.at(0.0, 4.0), Vector3(3.6, 1.0, 0.6), "PROMPT_PEW", service(b, "church"))
	owner_at(b, 0.0, 2.1)
	visit(b, [Vector2(0.0, 3.6), Vector2(0.0, 5.4), Vector2(-0.6, 2.5)]) # centre aisle, before the altar


## Warm candle glow (no shadows), registered with the building's lights.
static func _candle_light(b: Building, p: Vector3, energy: float, reach: float) -> void:
	var o := OmniLight3D.new()
	o.position = p
	o.light_color = LAMP_COLOR
	o.light_energy = energy
	o.omni_range = reach
	o.omni_attenuation = 1.3
	o.distance_fade_enabled = true
	o.distance_fade_begin = 30.0
	o.distance_fade_length = 10.0
	b.interior_root.add_child(o)
	b.lights.append(o)


## Dusty Spur station (owner's concept sheet): the ticket counter with its BILLETS board along the
## +x wall (left of a visitor facing the back wall), the town map and the timetable on the back wall,
## the stove in the far right corner, back-to-back benches in the middle, trunks and suitcases.
static func _station(b: Building) -> void:
	var hw := b.half_width()
	var cv := 2.3 # counter centre, metres from the back wall
	put(b, "teller_counter", side_wall(b, true, cv) - Vector3(1.0, 0, 0), RIGHT_WALL, Vector3(3.0, 1.1, 0.7))
	var tk := label(b, _t("STATION_TICKETS"), side_wall(b, true, cv, 2.6) - Vector3(1.22, 0, 0), RIGHT_WALL, 56, Color("3b2416"))
	tk.outline_modulate = Color("e8d8b4")
	tk.outline_size = 12
	usable(b, side_wall(b, true, cv, 0.0) - Vector3(1.6, 0, 0), Vector3(0.4, 1.2, 2.6), "PROMPT_TICKET", service(b, "station"))
	put(b, "safe", side_wall(b, true, 0.45) - Vector3(0.4, 0, 0), RIGHT_WALL, Vector3(0.6, 0.9, 0.7))
	put(b, "bookcase", side_wall(b, true, cv + 2.0) - Vector3(0.22, 0, 0), RIGHT_WALL, Vector3(1.0, 2.0, 0.4))
	owner_at(b, hw - 0.45, cv, PI / 2)
	picture(b, "ui/map/world_map.png", back_wall(b, 0.4, 1.75), 0.0, Vector2(1.7, 1.15))
	usable(b, back_wall(b, 0.4, 1.0) - Vector3(0, 0, 0.3), Vector3(1.8, 1.5, 0.4), "PROMPT_MAP", func(_p: Node) -> void:
		var ui := b.get_tree().get_first_node_in_group("game_ui")
		if ui and ui.has_method("open_map"):
			ui.open_map())
	put(b, "timetable_board", back_wall(b, -1.75, 1.15), 0.0)
	var title := label(b, _t("STATION_BOARD"), back_wall(b, -1.75, 2.18) - Vector3(0, 0, 0.1), 0.0, 30, Color("efe3c8"))
	title.name = "Timetable"
	title.outline_size = 8
	var rows := PackedStringArray()
	for a: float in Game.TRAINS:
		rows.append(_t("STATION_ROW") % [Game.hour_text(a), Game.hour_text(a + 1.5)])
	var times := label(b, "\n".join(rows), back_wall(b, -1.75, 1.62) - Vector3(0, 0, 0.1), 0.0, 18, Color("efe3c8"))
	times.name = "TimetableRows"
	times.outline_size = 6
	put(b, "stove", b.at(-hw + 0.6, 0.6), 0.0, Vector3(0.6, 1.0, 0.6))
	for row: Array in [[2.2, PI], [2.75, 0.0]]: # back-to-back benches in the middle
		put(b, "bench", b.at(-0.9, row[0]), row[1], Vector3(1.8, 0.5, 0.45))
	put(b, "bench", side_wall(b, false, 3.0) + Vector3(0.3, 0, 0), LEFT_WALL, Vector3(1.8, 0.5, 0.45))
	put(b, "trunk", b.at(-hw + 0.55, b.depth() - 0.55), 0.2)
	put(b, "suitcase", b.at(-hw + 0.6, b.depth() - 1.25), -0.3)
	put(b, "trunk", b.at(hw - 1.9, b.depth() - 0.5), -0.1)
	put(b, "suitcase", b.at(-0.9, 1.55), 0.4)
	visit(b, [Vector2(-0.9, 2.95), Vector2(-1.4, 1.95), Vector2(hw - 1.9, cv)])


static func _t(key: String) -> String: # tr() is not available in static functions
	return String(TranslationServer.translate(key))
