class_name StoryMirror
extends Node3D
## Co-op client: the people only the host runs (hired staff, raiders, robbers, the inspector, the Baron, the Fair's
## guests...) shown as moving figures. Net sends their pose SNAP_EVERY; the look and the name over the head are asked
## for once, when a new one appears. They are pictures: talking to them stays with the host.

const GONE_AFTER := 1.0
const ASK_EVERY := 1.0

var people := {} ## host instance id -> {"v": CharacterVisual, "pos", "yaw", "seen"}
var _asked := {} ## id -> seconds before asking again


## Host: the visuals a client does not have in its own town.
static func collect(world: Node) -> Array:
	var out := []
	for v: CharacterVisual in world.get_tree().get_nodes_in_group("character_visual"):
		if v.is_visible_in_tree() and not v.look.is_empty() and host_only(v, world):
			out.append(v)
	return out


static func host_only(v: Node, world: Node) -> bool:
	if v.get_parent() == world:
		return true
	var n := v.get_parent()
	while n and n != world:
		if n is Customer or n is Resident or n is Cutscene or n is RemotePlayer:
			return false
		if n is Staff or n is StoryDirector or n is Raid or n is Tornado or n is TrainRobbery or n is BankRobbery or n is Vandermolen \
				or n is Delegation or n is Fair or n is Sabotage or n is Brimstone:
			return true
		n = n.get_parent()
	return false


static func snap(v: CharacterVisual) -> Array:
	return [v.get_instance_id(), v.global_position, v.global_rotation.y, v.pose, v.walk_speed]


## The name written over them: a Label3D on the visual or beside it.
static func label_of(v: CharacterVisual, world: Node) -> String:
	for root: Node in [v, v.get_parent()]:
		if root == world or root is StoryDirector:
			continue
		for l: Label3D in root.find_children("*", "Label3D", true, false):
			if l.visible and l.text != "" and l.global_position.distance_to(v.global_position) < 3.0:
				return l.text
	return ""


## Client: the latest snapshots. Returns the ids whose look is not known yet (to ask for).
func apply(snaps: Array) -> Array:
	var ask := []
	for s: Array in snaps:
		var id: int = s[0]
		if not people.has(id):
			if float(_asked.get(id, 0.0)) <= 0.0:
				_asked[id] = ASK_EVERY
				ask.append(id)
			continue
		var p: Dictionary = people[id]
		p.pos = s[1]
		p.yaw = s[2]
		p.seen = 0.0
		if p.v.pose != int(s[3]):
			p.v.pose = s[3] as CharacterVisual.Pose
		p.v.walk_speed = s[4]
	return ask


func add_person(id: int, look: Dictionary, pos: Vector3, yaw: float, text: String) -> void:
	if people.has(id) or not look.has_all(["parts", "colors", "scale"]):
		return
	var v := CharacterVisual.new()
	v.apply_look(look)
	add_child(v)
	v.global_position = pos
	v.rotation.y = yaw
	if text != "":
		var l := Label3D.new()
		l.text = text
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.pixel_size = 0.0022
		l.font_size = 44
		l.outline_size = 12
		l.modulate = UITheme.GOLD
		l.outline_modulate = Color("2b1d16")
		l.position.y = 2.1
		v.add_child(l)
	people[id] = {"v": v, "pos": pos, "yaw": yaw, "seen": 0.0}


func _process(delta: float) -> void:
	var w := 1.0 - exp(-10.0 * delta)
	for id: int in _asked:
		_asked[id] -= delta
	for id: int in people.keys():
		var p: Dictionary = people[id]
		p.seen += delta
		if p.seen > GONE_AFTER:
			p.v.queue_free()
			people.erase(id)
			continue
		p.v.global_position = p.pos if p.v.global_position.distance_to(p.pos) > 4.0 else p.v.global_position.lerp(p.pos, w)
		p.v.rotation.y = lerp_angle(p.v.rotation.y, p.yaw, w)
