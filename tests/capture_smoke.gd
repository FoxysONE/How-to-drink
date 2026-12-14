extends RefCounted
## CAPTURE_ONLY=smoke (tests/capture.gd) -> docs/look/smoke/: the cigar box and tin on the bar, a lit cigar in
## hand, the puff at the mouth, the smoke blown out, a cigarette; then the drunk view (DrunkView) at two levels.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/smoke/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 17.0
	world._spawn_timer = 99999.0
	await cap._wait(0.5)
	var p := world.player
	await cap._shot("tobacco_on_bar", Vector3(-2.9, 0, -8.2), Vector3(-4.2, 1.15, -8.2))
	p.take_smoke("cigar")
	await cap._shot("cigar_in_hand", Vector3(0.6, 0, -2.6), Vector3(0.6, 1.3, -8.0))
	p.drink()
	await cap._wait(0.45)
	await _grab("cigar_puff")
	await cap._wait(0.55)
	await _grab("cigar_exhale")
	await cap._wait(1.0)
	await _grab("cigar_lit")
	p.set_held("")
	p.take_smoke("cigarette")
	p.drink()
	await cap._wait(2.0)
	await _grab("cigarette_lit")
	p.set_held("")
	p.drunk = 1.0
	await cap._shot("drunk_tipsy", Vector3(0.6, 0, -2.6), Vector3(0.6, 1.3, -8.0))
	p.drunk = 2.8
	await cap._shot("drunk_wasted", Vector3(0.6, 0, -2.6), Vector3(0.6, 1.3, -8.0))
	p.drunk = 0.0


func _grab(name: String) -> void:
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + name + ".png"))
	print("SHOT ", name)
