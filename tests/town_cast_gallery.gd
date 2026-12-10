extends Node
## Captures the live CharacterVisual rigs and the Forge casts in the real saloon.

const PAIRS := {"cowboy": "cowboy", "sheriff": "sheriff", "hotelier": "bartender",
	"merchant": "merchant", "miner": "miner", "traveler": "traveler",
	"postal_clerk": "clerk", "farmer": "farmer", "musician": "musician", "commoner": "villager"}
const OUTPUT := "res://builds/v4-cast"
const CENTER := Vector3(-1.5, 0, -11.0)
var camera: Camera3D
var world: SaloonWorld
var failures := 0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		push_error("Pass the Asset Forge worktree root after --")
		get_tree().quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT))
	seed(4242)
	Game.reset_new_game()
	Game.forced_hour = 17.5
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	world.sim.set_process(false)
	world.ui.hide()
	world.day_night.update_now()
	camera = Camera3D.new()
	camera.fov = 37
	add_child(camera)
	camera.make_current()
	for id: String in Archetypes.TYPES:
		await _capture_type(id, args[0])
	print("CAST_GALLERY live=%d paired=%d failures=%d" % [Archetypes.TYPES.size(), PAIRS.size(), failures])
	Game.request_quit(1 if failures else 0)


func _capture_type(id: String, forge_root: String) -> void:
	var live := CharacterVisual.make(id, 11)
	add_child(live)
	live.position = CENTER - Vector3(0.52, 0, 0)
	live.set_process(false)
	var candidate: Node3D
	var player: AnimationPlayer
	if PAIRS.has(id):
		var cast_id := "cast_%s" % PAIRS[id]
		var source := forge_root.path_join("asset_staging/v2/characters/%s/%s.glb" % [cast_id, cast_id])
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(source, state) == OK:
			candidate = document.generate_scene(state) as Node3D
		if candidate == null:
			push_error("Missing cast %s" % cast_id)
			failures += 1
		else:
			add_child(candidate)
			candidate.position = CENTER + Vector3(0.52, 0, 0)
			Visuals.apply_forge_palette(candidate)
			player = candidate.find_children("*", "AnimationPlayer", true, false).front() as AnimationPlayer
	var live_triangles := _triangles(live)
	var imported_triangles := _triangles(candidate) if candidate else Vector2i.ZERO
	for clip: String in CharacterVisual.ANIM.values():
		for anim_player: AnimationPlayer in [live.anim, player]:
			if anim_player == null:
				continue
			var animation := _clip_name(anim_player, clip)
			if not anim_player.has_animation(animation):
				failures += 1
				continue
			_pose(anim_player, animation)
	print("CAST %s live=%s forge=%s" % [id, live_triangles, imported_triangles])
	await _shot(id + "_idle", live.anim, player, "idle", Vector3(-0.15, 1.45, -3.4))
	if player:
		await _shot(id + "_walk", live.anim, player, "walk", Vector3(-1.8, 1.45, -3.0))
		await _shot(id + "_sit", live.anim, player, "sit_drink", Vector3(1.7, 1.55, -3.0))
		candidate.queue_free()
	live.queue_free()
	await get_tree().process_frame


func _shot(key: String, live: AnimationPlayer, candidate: AnimationPlayer, clip: String, from: Vector3) -> void:
	_pose(live, clip)
	if candidate and candidate.has_animation(_clip_name(candidate, clip)):
		_pose(candidate, _clip_name(candidate, clip))
	camera.position = CENTER + from
	camera.look_at(CENTER + Vector3(0, 0.96, 0))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png(
		ProjectSettings.globalize_path(OUTPUT.path_join(key + ".png")))
	failures += int(result != OK)


func _pose(anim: AnimationPlayer, clip: String) -> void:
	anim.play(clip)
	anim.seek(anim.get_animation(clip).length * 0.33, true)
	anim.pause()


func _clip_name(anim: AnimationPlayer, clip: String) -> String:
	return clip if anim.has_animation(clip) else clip + "_loop"


func _triangles(root: Node3D) -> Vector2i:
	var detail := Vector2i.ZERO
	for instance: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for surface in instance.mesh.get_surface_count():
			detail.x += instance.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX].size() / 3
			detail.y += 1
	return detail
