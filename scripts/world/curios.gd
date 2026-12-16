class_name Curios
extends Node3D
## Twelve curiosities hidden around Dusty Spur (Game.curios = the ones found). Each is a small prop with a glint when
## the player comes near; E picks it up: pocket money, and a prize for the whole set. The inventory's "Curiosities"
## tab keeps them and gives a clue for the missing ones. Positions are design coordinates (Town.at);
## tests/test_lot10.gd checks that each can be walked to.

const REWARD := 8
const SET_REWARD := 250
const GLINT_RANGE := 11.0
## id -> [model, design position, yaw, scale]
const ITEMS := {
	"horseshoe": ["horseshoe", Vector3(-19.5, 0, -11.5), 0.4, 1.0],
	"key": ["key_ring", Vector3(27.0, 0, 21.5), 0.0, 1.6],
	"flask": ["hip_flask", Vector3(-35.0, 0, 8.5), 0.8, 1.0],
	"cup": ["tin_cup", Vector3(24.2, 0, 12.0), 0.0, 1.2],
	"skull": ["bull_skull", Vector3(-34.0, 0, 26.0), 2.2, 1.0],
	"hat": ["hat_cowboy", Vector3(4.6, 0, 24.0), 0.6, 1.0],
	"portrait": ["picture_frame", Vector3(-22.2, 0, 22.6), 0.3, 1.0],
	"suitcase": ["suitcase", Vector3(-16.5, 0, 33.5), 1.2, 1.0],
	"jug": ["bottle_jug", Vector3(33.0, 0, 24.0), 0.0, 1.3],
	"wheel": ["wagon_wheel", Vector3(-19.0, 0, -18.0), 0.9, 1.0],
	"trunk": ["trunk", Vector3(40.0, 0, 20.5), -0.5, 1.0],
	"lantern": ["mine_lantern", Vector3(29.5, 0, -17.5), 0.0, 1.0],
}

var world: SaloonWorld
var nodes := {} ## id -> Interactable
var _t := 0.0


static func make(w: SaloonWorld) -> Curios:
	var c := Curios.new()
	c.name = "Curios"
	c.world = w
	w.add_child(c)
	return c


func _ready() -> void:
	for id: String in ITEMS:
		var d: Array = ITEMS[id]
		var it := Interactable.make(Vector3(0.9, 0.8, 0.9), Vector3(0, 0.4, 0))
		it.name = "Curio_" + id
		it.position = Town.at(d[1])
		it.collision_layer = 8 # never in the way
		add_child(it)
		var m := world._inst(d[0], Vector3(0, 0.02, 0), d[2], it)
		m.scale = Vector3.ONE * float(d[3])
		it.prompt_fn = func(_p: Player) -> String: return tr("PROMPT_CURIO") % tr("CURIO_" + id.to_upper())
		it.interacted.connect(func(_p: Player) -> void: take(id))
		nodes[id] = it
	_sync()


func take(id: String) -> void:
	if not Game.take_curio(id):
		return
	var at: Vector3 = nodes[id].global_position
	Game.sfx("success", at, -8.0)
	FX.burst(get_tree(), "sparkle", at + Vector3(0, 0.5, 0))
	var n := Game.curios.size() + (1 if Net.is_client() else 0)
	Game.notify(tr("NOTE_CURIO") % [tr("CURIO_" + id.to_upper()), n, ITEMS.size()])
	_hide(id)


func _hide(id: String) -> void:
	if nodes.has(id):
		nodes[id].queue_free()
		nodes.erase(id)


func _sync() -> void:
	for id: String in Game.curios:
		_hide(id)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 2.5
	_sync() # found by a co-op partner
	if world.player == null:
		return
	for id: String in nodes:
		var at: Vector3 = nodes[id].global_position
		if at.distance_to(world.player.global_position) < GLINT_RANGE:
			FX.burst(get_tree(), "sparkle", at + Vector3(0, 0.6, 0))
