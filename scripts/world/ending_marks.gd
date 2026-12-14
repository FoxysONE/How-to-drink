class_name EndingMarks
extends Node3D
## Slice 8: what the ending changed in Dusty Spur, for good (StoryDirector keeps one once story.ending is set).
## Every ending leaves a commemorative plinth by the saloon porch; each adds its own mark: a bronze barkeep
## (legend, treasure), gold crates (treasure), Vandermolen in a cartoon cage by the sheriff's (unmasked, legend,
## treasure), the mayor's board on the offices (mayor), the Tseheyo trading post (nation), the golden train and
## a partner board (tycoon), the Vandermolen Express board over the saloon sign and the golden train (sold).
## VIEWS: the illustration framing per ending (tests/capture.gd CAPTURE_ONLY=endings -> assets/ui/endings/).

const BRONZE := Color("8a5a2b")
const GOLD := Color("c8892e")
const PLINTH := Vector3(-6.4, 0, 6.8) ## design: left of the saloon steps
const CAGE := Vector3(15.6, 0, 11.4) ## design: on the street by the sheriff's porch
const MAYOR_BOARD := Vector3(-13.0, 3.7, 3.1)
const TRADING_POST := Vector3(21.5, 0, 5.8)
const VIEWS := { ## [design point looked at (y = height), camera offset from it in metres]
	"sold": [Vector3(0.0, 6.4, 0.6), Vector3(2.0, -4.7, 8.5)],
	"treasure": [Vector3(-5.6, 1.4, 6.8), Vector3(2.4, 0.3, 4.6)],
	"legend": [Vector3(-6.4, 1.7, 6.8), Vector3(2.2, 0.0, 4.2)],
	"unmasked": [Vector3(15.6, 1.3, 11.4), Vector3(-2.6, 0.4, -4.6)],
	"mayor": [Vector3(-13.0, 3.2, 3.1), Vector3(2.5, -1.5, 6.5)],
	"nation": [Vector3(21.5, 1.2, 5.8), Vector3(-4.0, 0.5, 6.0)],
	"tycoon": [Vector3(0.0, 6.2, 0.6), Vector3(-2.0, -4.5, 8.5)],
	"holds": [Vector3(-6.4, 0.9, 6.8), Vector3(1.2, 0.7, 2.4)],
}

var world: SaloonWorld
var ending := ""


## [camera, look] for the ending's illustration.
static func view(id: String) -> Array:
	var v: Array = VIEWS[id]
	var look := Town.at(Vector3(v[0].x, 0, v[0].z)) + Vector3(0, v[0].y, 0)
	return [look + v[1], look]


func _init(w: SaloonWorld, id: String) -> void:
	world = w
	ending = id
	name = "EndingMarks"


func _ready() -> void:
	_plinth(ending in ["legend", "treasure"])
	match ending:
		"treasure":
			for i: int in 3:
				var c := _model("crate_v2", Town.at(PLINTH) + Vector3(1.6 + 0.9 * i, 0, 0.6 - 0.2 * i), 0.3 * i)
				_paint(c, GOLD)
			_caged_baron()
		"legend", "unmasked":
			_caged_baron()
		"mayor":
			_board(Town.at(MAYOR_BOARD), tr("MARK_MAYOR"), Vector2(3.0, 0.7))
		"nation":
			_model("town_tent", Town.at(TRADING_POST), PI)
			_model("crate_v2", Town.at(TRADING_POST) + Vector3(-2.4, 0, 1.2), 0.2)
			_model("sack", Town.at(TRADING_POST) + Vector3(-1.8, 0, 1.6), 0.0)
			var l := StoryDirector._label3d(tr("MARK_NATION"), self, 3.6)
			l.global_position = Town.at(TRADING_POST) + Vector3(0, 3.4, 0)
			l.modulate = UITheme.CREAM
		"tycoon":
			_board(Vector3(0, 6.95, 0.64), tr("MARK_TYCOON"), Vector2(3.0, 0.42))
			_golden_train()
		"sold":
			_board(Vector3(0, 7.53, 0.64), tr("MARK_SOLD"), Vector2(3.9, 0.7))
			_golden_train()


func _model(id: String, at: Vector3, yaw: float) -> Node3D:
	var n: Node3D = load("res://assets/models/%s.glb" % id).instantiate()
	Visuals.texture(n)
	add_child(n)
	n.global_position = at
	n.rotation.y = yaw
	return n


static func _paint(n: Node3D, c: Color) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = Visuals.material(c, 0.15)


## Stone plinth with a brass plate: the ending's title and the day; a bronze barkeep on top for the legends.
func _plinth(statue: bool) -> void:
	var at := Town.at(PLINTH)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.1, 1.1, 1.1)
	cs.shape = box
	cs.position.y = 0.55
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box.size
	mi.mesh = bm
	mi.position.y = 0.55
	mi.material_override = Visuals.textured("stone_bricks", Color("b8a990"), 0.9)
	body.add_child(mi)
	for k: Array in [[0.06, 1.3], [1.13, 1.24]]: # base and cap slabs: a monument, not a crate
		var slab := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(k[1], 0.12, k[1])
		slab.mesh = sb
		slab.position.y = k[0]
		slab.material_override = Visuals.material(Color("8f8574"))
		body.add_child(slab)
	var brass := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.9, 0.42, 0.03)
	brass.mesh = pm
	brass.position = Vector3(0, 0.62, 0.555)
	brass.material_override = Visuals.material(Color("6b4a22"))
	body.add_child(brass)
	add_child(body)
	body.global_position = at
	var plate := StoryDirector._label3d("%s\n%s" % [tr("ENDING_%s_TITLE" % ending.to_upper()), tr("MARK_PLATE") % int(Game.story.get("ending_day", 0))], body, 0.62)
	plate.font_size = 22
	plate.pixel_size = 0.004
	plate.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plate.position.z = 0.59
	plate.modulate = Color("f0d9a0")
	plate.outline_size = 6
	if statue:
		var r := RandomNumberGenerator.new()
		r.seed = 777
		var v := CharacterVisual.new()
		var lk := Archetypes.roll("shopkeeper", r)
		for k: String in lk.colors:
			lk.colors[k] = BRONZE
		v.apply_look(lk)
		add_child(v)
		v.global_position = at + Vector3(0, 1.19, 0)
		v.pose = CharacterVisual.Pose.CHEER
		v.process_mode = Node.PROCESS_MODE_DISABLED # a statue: frozen mid-cheer


## Vandermolen in a cartoon cage on the street, waiting for the judge's train.
func _caged_baron() -> void:
	var at := Town.at(CAGE)
	var baron := CharacterVisual.new()
	baron.apply_look(Vandermolen.look())
	add_child(baron)
	baron.global_position = at
	baron.pose = CharacterVisual.Pose.ANGRY
	var iron := Visuals.material(Color("3a3632"))
	for i: int in 8:
		var a := TAU * i / 8.0
		var bar := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.06, 2.5, 0.06)
		bar.mesh = bm
		bar.material_override = iron
		add_child(bar)
		bar.global_position = at + Vector3(cos(a) * 0.75, 1.25, sin(a) * 0.75)
	for y: float in [0.05, 2.5]:
		var ring := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.82
		cm.bottom_radius = 0.82
		cm.height = 0.1
		cm.radial_segments = 8
		ring.mesh = cm
		ring.material_override = iron
		add_child(ring)
		ring.global_position = at + Vector3(0, y, 0)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.82
	cyl.height = 2.5
	cs.shape = cyl
	cs.position.y = 1.25
	body.add_child(cs)
	add_child(body)
	body.global_position = at
	var tag := StoryDirector._label3d(tr("MARK_CAGE"), baron, 2.9)
	tag.modulate = GOLD


func _board(at: Vector3, text: String, size: Vector2) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x, size.y, 0.06)
	mi.mesh = bm
	mi.material_override = Visuals.textured("wood_dark", Color("4a2c1a"), 0.6)
	add_child(mi)
	mi.global_position = at
	var l := StoryDirector._label3d(text, mi, 0.0)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.position = Vector3(0, -0.04, 0.05)
	l.font_size = int(size.y * 140.0)
	l.pixel_size = 0.005
	l.outline_size = 14
	l.modulate = Color("f3e3bd") if text != tr("MARK_SOLD") else Color("f0c060")


## Vandermolen's golden train, parked for good on his siding.
func _golden_train() -> void:
	var t := Node3D.new()
	add_child(t)
	t.global_position = Vandermolen.SIDING
	for c: Array in [["train_loco", 0.0], ["train_car", -10.0]]:
		var m: Node3D = load("res://assets/models/%s.glb" % c[0]).instantiate()
		m.position.x = c[1]
		m.rotation.y = -PI / 2.0
		t.add_child(m)
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, Visuals.material(GOLD if i % 3 != 2 else Color("17130f")))
