extends "res://tests/compare_bench.gd"
## Face proposals for the owner (tools/capture_faces.ps1): A = V0.7 game default, B = round eyes + arched brows,
## C = dot eyes, D = Codex V2 cast as delivered. Same six characters, light and camera -> docs/compare/v075/faces_<x>.png.

const ARCH := [["cowboy", "cowboy"], ["sheriff", "sheriff"], ["merchant", "merchant"], ["miner", "miner"], ["farmer", "farmer"], ["commoner", "villager"]]


func _ready() -> void:
	_rig()
	var out := "res://docs/compare/v075/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var cam := Camera3D.new()
	cam.fov = 40
	add_child(cam)
	cam.make_current()
	var rows := {"a": "townsfolk", "b": "townsfolk_face_b", "c": "townsfolk_face_c", "d": ""}
	var z := 0.0
	for k: String in rows:
		for i in ARCH.size():
			var pos := Vector3(z + (ARCH.size() / 2.0 - i - 0.5) * 0.62, 0, 0) # i = 0 at screen left (camera looks along +Z)
			if rows[k] == "":
				_codex("characters/cast_%s/cast_%s.glb" % [ARCH[i][1], ARCH[i][1]], pos)
			else:
				CharacterVisual.model_path = "res://assets/models/%s.glb" % rows[k]
				var v := CharacterVisual.make(ARCH[i][0], 11)
				v.position = pos
				add_child(v)
		z += 25.0
	CharacterVisual.model_path = "res://assets/models/townsfolk.glb"
	await get_tree().create_timer(0.8).timeout
	z = 0.0
	for k: String in rows:
		cam.position = Vector3(z, 1.6, -3.4)
		cam.look_at(Vector3(z, 1.5, 0))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%sfaces_%s.png" % [out, k]))
		print("SHOT faces_", k)
		z += 25.0
	get_tree().quit()
