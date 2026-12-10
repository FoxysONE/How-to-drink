extends Node
func _ready() -> void:
	var n: Node3D = load("res://assets/models/townsfolk.glb").instantiate()
	add_child(n)
	var skel: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
	print("BONES ", skel.get_bone_count(), " ", skel.get_bone_name(0), " ", skel.get_bone_name(5))
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	print("ANIMS ", ap.get_animation_list())
	var names := []
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		names.append(mi.name)
	print("MESHES ", names.size(), " ", names)
	var a := ap.get_animation("walk_loop")
	print("WALK len ", a.length, " loop ", a.loop_mode, " tracks ", a.get_track_count())
	get_tree().quit()
