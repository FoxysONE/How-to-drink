extends Node
func _ready() -> void:
	for m in ["dog", "cat", "chicken", "cow", "horse", "bench"]:
		var n: Node3D = load("res://assets/models/%s.glb" % m).instantiate()
		var names := []
		for c in n.find_children("*", "Node3D", true, false):
			names.append("%s@%s" % [c.name, c.position])
		print("MODEL ", m, " ", names)
	get_tree().quit()
