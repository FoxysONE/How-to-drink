extends RefCounted
## CAPTURE_ONLY=iduna (tests/capture.gd): the woman of Iduna at her post beside the church -> docs/look/iduna/.


func run(cap: Node) -> void:
	cap.OUT = "res://docs/look/iduna/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	Game.forced_hour = 11.0
	await cap._wait(1.0)
	var church: Building = world.buildings.church
	var door := church.to_local(church.entrance(false))
	var her: Resident = world.sim.residents.filter(func(r: Resident) -> bool: return r.data.id == "adaeze")[0]
	await cap._shot("iduna_post", church.to_global(door + Vector3(-1.5, 0, -6.0)), her.global_position + Vector3(0, 1.0, 0))
	var front := her.global_position + her.global_basis * Vector3(0, -0.15, -1.1)
	await cap._shot("iduna_face", front, her.global_position + Vector3(0, 1.6, 0))
