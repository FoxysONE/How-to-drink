extends RefCounted
## CAPTURE_ONLY=train (tests/capture.gd): the new train (owner 2026-12-15) -> docs/look/train/. Standing in the
## station with thirsty passengers in the coach windows, the owner on a coach platform, the train pulling out.

var cap: Node


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/train/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	var t := world.get_node("Train") as Train
	var t0: float = Game.TRAINS[1]
	Game.forced_hour = t0 + 0.4
	await cap._wait(1.0)
	var z := Train.TRACK_Z
	var x := Train.STOP_X
	await cap._cam_shot("station_front", Vector3(x + 12.0, 3.2, z - 9.0), Vector3(x - 2.0, 2.0, z))
	await cap._cam_shot("station_side", Vector3(x - 14.0, 2.4, z - 7.5), Vector3(x - 14.0, 2.2, z))
	await cap._cam_shot("windows", Vector3(x - 8.5, 1.7, z - 3.2), Vector3(x - 11.5, 2.3, z - 1.1))
	await cap._cam_shot("loco", Vector3(x + 10.0, 2.4, z + 7.0), Vector3(x + 1.0, 2.0, z))
	var p := world.player
	var coach: Node3D = t._coaches[0]
	p.global_position = coach.to_global(Vector3(0, 1.1, 3.4))
	cap._aim_player(p.global_position, p.global_position + Vector3(6.0, 0.3, -3.0))
	await cap._wait(0.5)
	Game.forced_hour = t0 + Train.DWELL + 0.25 * Train.LEAVE
	await cap._wait(0.3)
	await cap._cam_shot("riding", p.global_position + Vector3(-2.0, 1.8, 7.0), p.global_position + Vector3(1.5, 0.6, 0.0))
	Game.forced_hour = -1.0
