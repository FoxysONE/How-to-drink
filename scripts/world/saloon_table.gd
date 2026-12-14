class_name SaloonTable
extends Interactable
## A table with two chairs. Gets dirty when a customer leaves; dirty, seized (Ezra's bailiff), broken (the
## tornado; E repairs it for Story.REPAIR_COST) or chairless (lent to the delegation-day barricade) tables seat no one.

var seats: Array[Dictionary] = [] # {pos: Vector3 (seat), approach: Vector3, facing: float, occupant: Node}
var dirty := false
var seized := false
var broken := false
var lent := false ## its chairs stand in the street barricade (Delegation)
var _mugs: Node3D
var _seized_tag: Label3D
var _broken_tag: Label3D


func _ready() -> void:
	prompt_fn = func(player: Player) -> String:
		if broken:
			return tr("PROMPT_REPAIR") % Story.REPAIR_COST
		if not dirty:
			return ""
		return tr("PROMPT_HANDS_FULL") if player.held != "" else tr("PROMPT_CLEAN")
	interacted.connect(_on_interacted)


func set_dirty(value: bool) -> void:
	dirty = value
	if dirty and _mugs == null:
		_mugs = Node3D.new()
		for i in 2:
			var m: Node3D = load("res://assets/models/mug.glb").instantiate()
			m.position = Vector3(randf_range(-0.3, 0.3), 0.775, randf_range(-0.3, 0.3))
			m.rotation.y = randf() * TAU
			_mugs.add_child(m)
		add_child(_mugs)
	elif not dirty and _mugs:
		_mugs.queue_free()
		_mugs = null


## The bailiff's SEIZED label: the player may still use the table, customers refuse to sit there.
func set_seized(value: bool) -> void:
	seized = value
	if seized and _seized_tag == null:
		_seized_tag = StoryDirector._label3d(tr("SEIZED"), self, 1.25)
		_seized_tag.modulate = UITheme.BRICK
	elif not seized and _seized_tag:
		_seized_tag.queue_free()
		_seized_tag = null


## Knocked over by the tornado: legs in the air, customers keep away until it is repaired.
func set_broken(value: bool) -> void:
	broken = value
	if broken and _broken_tag == null:
		_broken_tag = StoryDirector._label3d(tr("BROKEN"), self, 1.25)
		_broken_tag.modulate = UITheme.BRICK
		rotation.z = 0.35
	elif not broken and _broken_tag:
		_broken_tag.queue_free()
		_broken_tag = null
		rotation.z = 0.0


## The two chairs go to the street barricade (hidden here, no collision) and come back.
func set_lent(value: bool) -> void:
	lent = value
	for c: Node in get_children():
		if c is StaticBody3D:
			c.visible = not lent
			(c as StaticBody3D).collision_layer = 0 if lent else 1


func free_seat() -> int:
	if dirty or seized or broken or lent:
		return -1
	for i in seats.size():
		if seats[i].occupant == null:
			return i
	return -1


func _on_interacted(player: Player) -> void:
	if broken:
		if Game.repair_table():
			set_broken(false)
			Game.sfx("thud", global_position)
			FX.burst(get_tree(), "dust", global_position + Vector3(0, 0.6, 0))
		return
	if dirty and player.held == "":
		set_dirty(false)
		Net.table_cleared(self) # co-op client: the host's table too
		player.set_held("dirty_mugs")
		FX.burst(get_tree(), "dust", global_position + Vector3(0, 0.8, 0))
		Game.sfx("serve", global_position, -6.0)
