class_name Building
extends StaticBody3D
## A town building with exact (trimesh) collision. When its model has a layout file
## (assets/models/<model>.json, written by tools/refs/convert_refs.py) it is enterable:
## hollow shell, animated door, porch steps, and a furnished interior (Interiors).
## Local space: front = -Z, interior floor at info.floor.

var kind := ""                 ## Interiors key, e.g. "bank"; "" = not enterable
var info := {}
var interior: AABB            ## local interior volume
var door_x := 0.0             ## door centre (local x)
var door_z := 0.0             ## front wall outer face (local z)
var spots: Array[Vector3] = [] ## local spots visitors walk to inside
var work_spot := Vector3.ZERO  ## where the owner stands (local), facing work_yaw
var work_yaw := 0.0
var hours := Vector2i(8, 22)  ## opening hours (Game clock)
var interior_root: Node3D
var lights: Array[OmniLight3D] = []
var windows: Array[MeshInstance3D] = []
var rotors: Array[Node3D] = []   ## parts named Rotor* (windmill blades): spun around their local Z, no collider
var clock_hands: Array[Node3D] = [] ## ClockHour / ClockMinute (station clock): set from the game clock, no collider
var day_night: DayNight          ## optional: wind and storm drive the rotor speed


static func create(model: String, building_kind: String) -> Building:
	var b := Building.new()
	b.name = model if building_kind == "" else building_kind.capitalize().replace(" ", "")
	b.kind = building_kind
	var shell: Node3D = load("res://assets/models/%s.glb" % model).instantiate()
	b.add_child(shell)
	Visuals.texture(shell)
	var path := "res://assets/models/%s.json" % model
	if building_kind != "" and FileAccess.file_exists(path):
		b.info = JSON.parse_string(FileAccess.get_file_as_string(path))
	return b


func _ready() -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("Rotor"):
			rotors.append(mi)
			continue
		if mi.name.begins_with("Clock"):
			clock_hands.append(mi)
			continue
		var s := CollisionShape3D.new()
		var shape := mi.mesh.create_trimesh_shape()
		shape.backface_collision = true # thin walls and porch roofs are single sided
		s.shape = shape
		s.transform = global_transform.affine_inverse() * mi.global_transform
		add_child(s)
	set_process(not rotors.is_empty() or not clock_hands.is_empty())
	if info.is_empty():
		return
	var fl: float = info.floor
	var lo: Array = info.interior_min
	var hi: Array = info.interior_max
	interior = AABB(Vector3(lo[0], lo[1], lo[2]), Vector3(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]))
	var d: Dictionary = info.door
	door_x = (d.x0 + d.x1) / 2.0
	door_z = d.z
	var door := SwingDoor.panel(d.x1 - d.x0)
	door.position = Vector3(door_x, fl, door_z + 0.1)
	door.rotation.y = PI # SwingDoor's outside is its +Z
	add_child(door)
	var py: float = info.get("porch_y", fl)
	if info.get("ramp_in", false): # the model has its own steps: one ramp over them up to the door
		# from 1.5 m before the first step to the top step's nosing: the slope clears every nosing
		var top_z: float = info.get("top_step_z", door_z)
		_ramp(Vector3(door_x, 0, info.porch_z - 1.5), Vector3(door_x, py + 0.02, top_z + 0.2), maxf(1.6, d.x1 - d.x0))
	elif py > 0.12:
		_steps(py, info.porch_z)
	if absf(py - fl) > 0.02: # porch higher/lower than the floor: smooth the threshold
		_ramp(Vector3(door_x, py, door_z - 0.05), Vector3(door_x, fl, interior.position.z + 0.7), d.x1 - d.x0)
	interior_root = Node3D.new()
	interior_root.name = "Interior"
	add_child(interior_root)
	for w: Dictionary in info.windows:
		_window(w)
	if info.has("sign"):
		_sign(info.sign)
	Interiors.furnish(self)



## Windmill blades: a lazy turn in a breeze, racing when the wind (and the tornado) picks up.
func _process(delta: float) -> void:
	var w := 0.5 if day_night == null else day_night.wind + 2.5 * day_night.storm
	for r in rotors:
		r.rotate_object_local(Vector3.BACK, delta * (0.4 + 1.6 * w))
	if not clock_hands.is_empty():
		var h := Game.hour()
		for c in clock_hands: # hands point up at rest; +Z rotation reads clockwise from the street (-Z)
			c.rotation.z = TAU * (fposmod(h, 12.0) / 12.0 if c.name.begins_with("ClockHour") else fposmod(h, 1.0))


## Visible steps plus an invisible ramp collider (player and navmesh climb ramps, not steps).
func _steps(fl: float, porch_z: float) -> void:
	var steps: Node3D = load("res://assets/models/porch_steps.glb").instantiate()
	steps.position = Vector3(door_x, 0, porch_z)
	steps.scale.y = fl / 0.4
	add_child(steps)
	Visuals.texture(steps)
	# ends 0.25 m onto the porch, slightly above it, so no lip is left at the porch edge
	_ramp(Vector3(door_x, 0, porch_z - 0.95), Vector3(door_x, fl + 0.02, porch_z + 0.25), 1.6)


## Invisible walkable slope between two points (same x), for the player and the navmesh.
func _ramp(from: Vector3, to: Vector3, width: float) -> void:
	var dz := to.z - from.z
	var dy := to.y - from.y
	var s := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width, 0.06, sqrt(dz * dz + dy * dy) + 0.1)
	s.shape = box
	s.rotation.x = -atan2(dy, dz)
	s.position = (from + to) / 2 - Vector3(0, 0.03 / cos(s.rotation.x), 0)
	add_child(s)


## Painted shop sign on the model's board (the JSON gives centre, size and normal): dark Rye letters
## on cream, a small line ("The") above the main text, both translated.
func _sign(sg: Dictionary) -> void:
	var c: Array = sg.center
	var n: Array = sg.normal
	var size: Array = sg.size
	var root := Node3D.new()
	root.name = "Sign"
	root.position = Vector3(c[0], c[1], c[2]) + Vector3(n[0], 0, n[2]) * 0.02
	root.rotation.y = atan2(n[0], n[2])
	add_child(root)
	var font: Font = load("res://assets/fonts/Rye-Regular.ttf")
	var main := _sign_label(tr(sg.text), font, 84, root)
	main.position.y = sg.get("text_y", -0.08)
	if sg.has("small"):
		var small := _sign_label(tr(sg.small), font, 40, root)
		var sp: Array = sg.get("small_pos", [-size[0] * 0.3, size[1] * 0.36])
		small.position = Vector3(sp[0], sp[1], 0)


func _sign_label(text: String, font: Font, font_size: int, parent: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = font_size
	l.pixel_size = 0.0055
	l.line_spacing = -18.0
	l.modulate = Color("3b2416")
	l.outline_size = 6
	l.outline_modulate = Color("e8d8b4")
	l.double_sided = false
	parent.add_child(l)
	return l


func _window(w: Dictionary) -> void:
	if not w.get("glass", true): # open hole (stable box fronts, gated back opening): no pane
		return
	var c: Array = w.center
	var n: Array = w.normal
	var size: Array = w.size
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(size[0], size[1])
	q.mesh = qm
	q.material_override = Visuals.glass()
	q.position = Vector3(c[0], c[1], c[2]) - Vector3(n[0], 0, n[2]) * 0.06
	q.rotation.y = atan2(n[0], n[2])
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	windows.append(q)


## Interior point from layout coordinates: u = metres right of the interior centre,
## v = metres in front of the back wall. Returns local space at floor height.
func at(u: float, v: float, y := 0.0) -> Vector3:
	return Vector3(interior.get_center().x + u, interior.position.y + y, interior.end.z - v)


func half_width() -> float:
	return interior.size.x / 2.0


func depth() -> float:
	return interior.size.z


## Inside point right behind the door, and the matching outside point on the street side.
func entrance(inside := true) -> Vector3:
	var p := Vector3(door_x, interior.position.y, interior.position.z + 0.9) if inside else \
		Vector3(door_x, 0, minf(door_z, info.get("porch_z", door_z)) - 1.6)
	return to_global(p)


## Interior culling: SaloonWorld hides a furnished interior (props, lamps) while the player is
## far from it; colliders stay so NPCs keep walking inside.
func set_interior_active(on: bool) -> void:
	if interior_root and interior_root.visible != on:
		interior_root.visible = on


## Distance from `p` (global) to this building's interior box, 0 inside.
func interior_distance(p: Vector3) -> float:
	if not interior_root:
		return INF
	var l := to_local(p)
	var c := l.clamp(interior.position, interior.end)
	return Vector2(l.x - c.x, l.z - c.z).length()


func is_open(hour: float) -> bool:
	return hour >= hours.x and hour < hours.y
