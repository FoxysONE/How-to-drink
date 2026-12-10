extends "res://tests/compare_bench.gd"
## Asset Forge V2 buildings rendered in Godot (tools/capture_buildings.ps1): street-height 3/4 front view and
## an interior view through the entrance -> docs/compare/v075/bld_<kind>.png, bld_<kind>_in.png.

const KINDS := ["saloon", "general_store", "bank", "hotel", "sheriff", "post_office", "undertaker", "stable", "station", "church"]


func _ready() -> void:
	_rig()
	var out := "res://docs/compare/v075/"
	var cam := Camera3D.new()
	cam.fov = 60
	add_child(cam)
	cam.make_current()
	for i in KINDS.size():
		var b := _codex("production/building_%s/building_%s.glb" % [KINDS[i], KINDS[i]], Vector3(i * 40.0, 0, 0))
		var box := AABB()
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			box = box.merge(mi.global_transform * mi.get_aabb()) if box.size != Vector3.ZERO else mi.global_transform * mi.get_aabb()
		print("STAT building_%s size %s" % [KINDS[i], box.size])
	await get_tree().create_timer(0.6).timeout
	for i in KINDS.size():
		var x := i * 40.0
		cam.position = Vector3(x - 7.0, 1.7, -14.0) # player eye height, front = -Z
		cam.look_at(Vector3(x, 3.0, 0))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("%sbld_%s.png" % [out, KINDS[i]]))
	print("SHOT buildings")
	get_tree().quit()
