class_name Interactable
extends StaticBody3D
## Generic interactable object. The player's raycast walks up from the hit collider
## to the first node with `interact()` and `get_prompt()`; any node may implement
## that pair (customers do). This class covers simple props: give it a prompt and
## connect to `interacted`, or set `prompt_fn` for a context-dependent prompt.

signal interacted(player: Node)

var prompt_key := ""
var prompt_fn: Callable


func get_prompt(player: Node) -> String:
	if prompt_fn.is_valid():
		return prompt_fn.call(player)
	return tr(prompt_key)


func interact(player: Node) -> void:
	interacted.emit(player)


## Builds a box-collider interactable in one call.
static func make(size: Vector3, offset := Vector3.ZERO) -> Interactable:
	var it := Interactable.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = offset
	it.add_child(shape)
	return it
