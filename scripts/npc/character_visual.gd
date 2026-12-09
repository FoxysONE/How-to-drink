class_name CharacterVisual
extends Node3D
## Modular low-poly character (assets/models/character.glb) animated by rotating
## its pivot nodes: no skeleton needed. Used by customers now, staff and co-op
## avatars later.

enum Pose { STAND, WALK, SIT, ANGRY, CHEER }

const SKIN := [Color("f1c9a5"), Color("d9a27a"), Color("a86b4c"), Color("6e4630")]
const CLOTH := [Color("efe3c8"), Color("a4452c"), Color("8fa37e"), Color("c8892e"), Color("4f6178"), Color("b88a5a")]
const HATS := [Color("c8892e"), Color("6b4226"), Color("2b2724"), Color("e8d5b0"), Color("4a2c1a")]
const HAIR := [Color("4a3426"), Color("2b2724"), Color("b88a5a"), Color("9c9c9c")]

var pose := Pose.STAND
var walk_speed := 0.0
var _t := 0.0
var _model: Node3D
var _parts := {}


func _ready() -> void:
	_model = load("res://assets/models/character.glb").instantiate()
	add_child(_model)
	for n: String in ["LegL", "LegR", "ArmL", "ArmR", "Head", "Hat", "HatBowler"]:
		_parts[n] = _model.find_child(n, true, false)


## colors: {skin, shirt, pants, vest, hat, hair, boots}; hat: "Hat" | "HatBowler" | "".
func dress(colors: Dictionary, hat := "Hat") -> void:
	Visuals.tint(_model, colors)
	for h: String in ["Hat", "HatBowler"]:
		if _parts[h]:
			_parts[h].visible = h == hat


static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var pick := func(a: Array) -> Color: return a[rng.randi() % a.size()]
	return {"skin": pick.call(SKIN), "shirt": pick.call(CLOTH), "pants": pick.call(CLOTH.slice(3)),
		"vest": pick.call(CLOTH), "hat": pick.call(HATS), "hair": pick.call(HAIR), "boots": Color("4a2c1a")}


func _process(delta: float) -> void:
	_t += delta
	var legs := 0.0
	var arm_x := 0.0
	var arm_z := 0.0
	var bob := 0.0
	match pose:
		Pose.WALK:
			var ph := _t * 7.0 * clampf(walk_speed / 1.5, 0.6, 1.6)
			legs = sin(ph) * 0.55
			arm_x = -sin(ph) * 0.45
			bob = absf(sin(ph)) * 0.05
		Pose.SIT:
			arm_x = 0.35 + sin(_t * 1.3) * 0.05
		Pose.ANGRY:
			arm_z = 2.3 + sin(_t * 14.0) * 0.35
			bob = absf(sin(_t * 9.0)) * 0.12
		Pose.CHEER:
			arm_z = 2.6
			bob = absf(sin(_t * 6.0)) * 0.06
		_:
			arm_x = sin(_t * 1.5) * 0.04
	var sit := pose == Pose.SIT
	_rot("LegL", Vector3(PI / 2 if sit else legs, 0, 0))
	_rot("LegR", Vector3(PI / 2 if sit else -legs, 0, 0))
	_rot("ArmL", Vector3(arm_x, 0, -arm_z))
	_rot("ArmR", Vector3(-arm_x if pose == Pose.WALK else arm_x, 0, arm_z))
	if _parts.Head:
		_parts.Head.rotation.z = sin(_t * 2.1) * 0.05 + (sin(_t * 18.0) * 0.08 if pose == Pose.ANGRY else 0.0)
	_model.position.y = (-0.36 if sit else 0.0) + bob


func _rot(part: String, r: Vector3) -> void:
	var n: Node3D = _parts.get(part)
	if n:
		n.rotation = n.rotation.lerp(r, 0.25)
