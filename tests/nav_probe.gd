extends Node
## LOT 5 probe (manual): prints nav paths from the saloon door to every entrance. Run: godot --headless res://tests/nav_probe.tscn
func _ready() -> void:
	Game.reset_new_game()
	var world: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	world.story.enabled = false
	var map := world.get_world_3d().navigation_map
	for i in 600:
		await get_tree().physics_frame
		if NavigationServer3D.map_get_iteration_id(map) > 0 and NavigationServer3D.map_get_path(map, Vector3(0,0,6), Vector3(0,0,8), true).size() > 1:
			break
	var start := Town.at(Vector3(0, 0, 5.5))
	for t: Vector3 in [Vector3(-3.7, 4.25, -14.0), Vector3(0.3, 4.25, -13.5), Vector3(4.0, 4.25, -13.5), Vector3(4.0, 4.25, -1.6), Vector3(0, 4.2, 1.6), Vector3(-5.3, 4.25, -6.0)]:
		var up := NavigationServer3D.map_get_path(map, Vector3(0, 0, -5), t, true)
		var ul := 0.0
		for j in range(1, up.size()):
			ul += up[j - 1].distance_to(up[j])
		print("UP %s len=%.1f end_gap=%.2f" % [t, ul, up[up.size() - 1].distance_to(t) if up.size() > 0 else -1.0])
	print("PLAY ", SaloonWorld.PLAY_MIN, SaloonWorld.PLAY_MAX)
	for kind: String in world.buildings:
		var b: Building = world.buildings[kind]
		var e := b.entrance(false)
		var snapped := NavigationServer3D.map_get_closest_point(map, e)
		var path := NavigationServer3D.map_get_path(map, start, e, true)
		var length := 0.0
		for j in range(1, path.size()):
			length += path[j - 1].distance_to(path[j])
		var end_gap := path[path.size() - 1].distance_to(e) if path.size() > 0 else -1.0
		var inside := b.entrance(true)
		var p2 := NavigationServer3D.map_get_path(map, e, inside, true)
		var in_gap := p2[p2.size() - 1].distance_to(inside) if p2.size() > 0 else -1.0
		var w := _min_width(map, path)
		if kind == "stable" or kind == "ranch_stable":
			print("PATH ", kind, " ", path)
		print("WIDTH %-14s min=%.2f at %s" % [kind, w[0], w[1]])
		print("NAV %-14s door=%s snap=%.2f len=%.1f straight=%.1f end_gap=%.2f in_gap=%.2f" % [kind, e, snapped.distance_to(e), length, start.distance_to(e), end_gap, in_gap])
	var out := OS.get_environment("NAV_PNG")
	if out != "":
		var lo := SaloonWorld.PLAY_MIN
		var hi := SaloonWorld.PLAY_MAX
		var res := 0.25
		var img := Image.create(int((hi.x - lo.x) / res), int((hi.y - lo.y) / res), false, Image.FORMAT_RGB8)
		for y in img.get_height():
			for x in img.get_width():
				var p := Vector3(lo.x + x * res, 0.2, lo.y + y * res)
				img.set_pixel(x, y, Color.WHITE if _walkable(map, p) else Color(0.25, 0.15, 0.1))
		for kind: String in world.buildings:
			var e: Vector3 = world.buildings[kind].entrance(false)
			for dx in range(-3, 4):
				for dy in range(-3, 4):
					img.set_pixel(clampi(int((e.x - lo.x) / res) + dx, 0, img.get_width() - 1), clampi(int((e.z - lo.y) / res) + dy, 0, img.get_height() - 1), Color.RED)
		img.save_png(out)
	get_tree().quit()


func _walkable(map: RID, p: Vector3) -> bool:
	return NavigationServer3D.map_get_closest_point(map, p).distance_to(Vector3(p.x, NavigationServer3D.map_get_closest_point(map, p).y, p.z)) < 0.08


## Narrowest walkable cross-section along a path (skips the last 3 m: the door itself is narrow by design).
func _min_width(map: RID, path: PackedVector3Array) -> Array:
	var best := [INF, Vector3.ZERO]
	var total := 0.0
	for j in range(1, path.size()):
		total += path[j - 1].distance_to(path[j])
	var run := 0.0
	for j in range(1, path.size()):
		var a := path[j - 1]
		var b := path[j]
		var seg := a.distance_to(b)
		var dir := (b - a).normalized()
		var side := Vector3(-dir.z, 0, dir.x)
		var t := 0.0
		while t < seg:
			var p := a + dir * t
			if run + t > 3.0 and run + t < total - 4.0:
				var wsum := 0.0
				for sgn: float in [-1.0, 1.0]:
					var d := 0.0
					while d < 6.0 and _walkable(map, p + side * sgn * (d + 0.2)):
						d += 0.2
					wsum += d
				if wsum < best[0]:
					best = [wsum, p]
			t += 0.5
		run += seg
	return best
