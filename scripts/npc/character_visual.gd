class_name CharacterVisual
extends Node3D
## Skinned low-poly character built from assets/models/townsfolk.glb (tools/forge/families/townsfolk.py):
## one shared skeleton and one set of animations; each person keeps only the parts of their `look`
## (Archetypes.roll). Customers, townsfolk and later staff and co-op avatars all use it.

enum Pose { STAND, WALK, SIT, ANGRY, CHEER, RUN, TALK, SIT_DRINK, DRUNK, SERVE, PICKUP, DRINK, LAUGH, WORK, DUEL, AIM }

const ANIM := {Pose.STAND: "idle", Pose.WALK: "walk", Pose.SIT: "sit", Pose.ANGRY: "angry", Pose.CHEER: "cheer",
	Pose.RUN: "run", Pose.TALK: "talk", Pose.SIT_DRINK: "sit_drink", Pose.DRUNK: "drunk", Pose.SERVE: "serve",
	Pose.PICKUP: "pickup", Pose.DRINK: "drink", Pose.LAUGH: "laugh", Pose.WORK: "work",
	Pose.DUEL: "duel", Pose.AIM: "aim"}
const ONE_SHOT := [Pose.SERVE, Pose.PICKUP]
const WALK_SPEED := 1.7 ## ground speed (m/s) of the walk cycle at animation speed 1
const RUN_SPEED := 4.2
static var model_path := "res://assets/models/townsfolk.glb" ## benches swap in townsfolk_face_<x>.glb proposals
const BODY_MAT := preload("res://assets/materials/character_body.tres") ## one matte material, colours in the vertices

signal one_shot_finished

var look := {}
var anim: AnimationPlayer
var pose := Pose.STAND: set = _set_pose
var walk_speed := 0.0: set = _set_walk_speed
var _model: Node3D
var _gaze: HeadLook
var _gaze_t := randf() * 0.3
const GAZE_RANGE := 5.5
const NO_GAZE := [Pose.WALK, Pose.RUN, Pose.DRUNK]
const FACE := {Pose.ANGRY: "annoyed", Pose.CHEER: "surprised", Pose.DRUNK: "drunk", Pose.LAUGH: "satisfied",
	Pose.DRINK: "satisfied", Pose.SIT_DRINK: "satisfied", Pose.WORK: "tired", Pose.DUEL: "annoyed", Pose.AIM: "annoyed"} ## expression per pose, else neutral
const FACE_RANGE := 14.0 ## beyond this the face rig sleeps (expressions are not readable anyway)
var face: FaceRig
var suspend_gaze := false
var _glance: Node3D ## a short look at something else than the player (glance)
var _glance_until := 0
var red_eyes := 0.0 ## 0..1 bloodshot eyeballs (a joint: Customer.get_stoned, co-op partners via Player.high)
const RED_EYE := Color("e2685e")
var _idle_anim := "idle" ## one of three idle stances, fixed per person so a crowd does not move in step


## Builds the person: instantiates the model, frees the parts that are not in the look, tints it.
func apply_look(l: Dictionary) -> void:
	add_to_group("character_visual") # StoryMirror (co-op)
	look = l
	if _model:
		_model.queue_free()
	# Pruned and merged before entering the tree: in the tree, the ~90 parts would each create a render
	# instance for nothing (BUGS #26).
	_model = load(model_path).instantiate()
	var keep: Array = l.parts
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if not keep.has(mi.name):
			mi.free() # out of the tree: freed at once
	Visuals.tint(_model, l.colors)
	_merge()
	_model.scale = Vector3.ONE * l.scale
	var skel: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
	_gaze = HeadLook.new() # the head follows the player when they are close
	_gaze.active = false
	skel.add_child(_gaze)
	if skel.find_bone("jaw") >= 0:
		face = FaceRig.new()
		face.name = "FaceRig"
		skel.add_child(face)
	anim = _model.find_children("*", "AnimationPlayer", true, false)[0]
	anim.animation_finished.connect(_on_anim_finished)
	var idle: String = ["idle", "idle_b", "idle_c"][absi(hash(l.parts)) % 3]
	_idle_anim = idle if anim.has_animation(idle) else "idle"
	add_child(_model)
	_play()


## Bloodshot eyes (0 clear .. 1 red). Rebuilds the merged mesh when it changes (a one-off, like cure()).
func set_red_eyes(k: float) -> void:
	k = clampf(snappedf(k, 0.25), 0.0, 1.0)
	if k == red_eyes:
		return
	red_eyes = k
	if not look.is_empty():
		apply_look(look)


## Joins every kept part into one skinned mesh. Plain matte colours are baked into vertex colours and
## share one material, so a person is one surface (~3 draws with shadows instead of ~45, see PERFORMANCE.md);
## only special materials (emissive, transparent) keep their own surface.
func _merge() -> void:
	var skel: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
	var groups := {} # Material -> Array of surface arrays
	var skin: Skin
	var parts := _model.find_children("*", "MeshInstance3D", true, false)
	for mi: MeshInstance3D in parts:
		skin = mi.skin
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			var a := _arrays(mi, i)
			var bm := mat as BaseMaterial3D
			if bm and not bm.emission_enabled and bm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and bm.albedo_texture == null:
				var n: int = a[Mesh.ARRAY_VERTEX].size()
				var cols := PackedColorArray()
				cols.resize(n)
				var src: Variant = a[Mesh.ARRAY_COLOR]
				var albedo := bm.albedo_color
				if red_eyes > 0.0 and mi.name.begins_with("Eye") and bm.resource_name == "white":
					albedo = albedo.lerp(RED_EYE, red_eyes) # baked like every plain colour: no extra draw
				if src == null:
					cols.fill(albedo) # native: the per-vertex loop cost ~2 ms per character (BUGS #26)
				else:
					for j in n:
						cols[j] = albedo * (src[j] as Color).linear_to_srgb() # glTF colours are linear, BODY_MAT reads sRGB
				a[Mesh.ARRAY_COLOR] = cols
				mat = BODY_MAT
			if not groups.has(mat):
				groups[mat] = []
			groups[mat].append(a)
	var mesh := ArrayMesh.new()
	for mat: Material in groups:
		var merged := []
		merged.resize(Mesh.ARRAY_MAX)
		var base := 0
		for a: Array in groups[mat]:
			for k in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
				if a[k] != null:
					merged[k] = a[k] if merged[k] == null else merged[k] + a[k]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
			for j in idx.size():
				idx[j] += base
			merged[Mesh.ARRAY_INDEX] = idx if merged[Mesh.ARRAY_INDEX] == null else merged[Mesh.ARRAY_INDEX] + idx
			base += a[Mesh.ARRAY_VERTEX].size()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, merged)
		mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
	for mi: MeshInstance3D in parts:
		mi.get_parent().remove_child(mi)
		mi.queue_free()
	var out := MeshInstance3D.new()
	out.name = "Body"
	out.mesh = mesh
	skel.add_child(out)
	out.skeleton = NodePath("..")
	out.skin = skin
	out.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 2.2, 2)) # skinned bounds: keep it from culling mid-pose


## Surface arrays of a part, read from the RenderingServer once per model and part (BUGS #26: reading 93
## surfaces back took ~20 ms per character, a hitch at every customer spawn). Plain arrays, no engine resource.
static var _arrays_cache := {}


static func _arrays(mi: MeshInstance3D, i: int) -> Array:
	var key := "%s|%s|%d" % [model_path, mi.name, i]
	if not _arrays_cache.has(key):
		_arrays_cache[key] = mi.mesh.surface_get_arrays(i)
	return (_arrays_cache[key] as Array).duplicate() # the caller replaces the colour array


## Puts `item` in the right hand (follows the hand bone; a weapon model's barrel is its -Z).
func hold(item: Node3D) -> BoneAttachment3D:
	var skel: Skeleton3D = _model.find_children("*", "Skeleton3D", true, false)[0]
	var at := BoneAttachment3D.new()
	at.bone_name = "hand_r"
	skel.add_child(at)
	at.add_child(item)
	return at


## Convenience: a random person of an archetype.
static func make(arch: String, seed_value: int) -> CharacterVisual:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var v := CharacterVisual.new()
	v.apply_look(Archetypes.roll(arch, rng))
	return v


func _process(delta: float) -> void:
	_gaze_t -= delta
	if _gaze_t > 0.0 or _gaze == null:
		return
	_gaze_t = 0.25
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if face and player:
		face.active = global_position.distance_squared_to(player.global_position) < FACE_RANGE * FACE_RANGE
	if _glance and is_instance_valid(_glance) and _glance.is_inside_tree() and Time.get_ticks_msec() < _glance_until and not (pose in NO_GAZE):
		_gaze.target = _glance
		_gaze.active = true
		return
	var want := false
	if player and is_visible_in_tree() and not suspend_gaze and not (pose in NO_GAZE) and global_position.distance_squared_to(player.global_position) < GAZE_RANGE * GAZE_RANGE:
		var cam: Node3D = player.get("camera")
		want = cam != null
		if want:
			_gaze.target = cam
	_gaze.active = true # the modifier fades its own weight; target=null releases the head
	if not want:
		_gaze.target = null


## Turns the head toward `target` for `seconds` instead of the player (SaloonLife: a crash, a dart, a neighbour).
func glance(target: Node3D, seconds := 2.5) -> void:
	_glance = target
	_glance_until = Time.get_ticks_msec() + int(seconds * 1000.0)
	_gaze_t = 0.0


func _set_pose(p: Pose) -> void:
	if p == pose and anim != null and anim.is_playing():
		return
	pose = p
	_play()


func _set_walk_speed(v: float) -> void:
	walk_speed = v
	_scale_anim()


func _scale_anim() -> void:
	if anim == null:
		return
	match pose:
		Pose.WALK, Pose.DRUNK:
			anim.speed_scale = clampf(walk_speed / WALK_SPEED, 0.5, 1.6) if walk_speed > 0.0 else 1.0
		Pose.RUN:
			anim.speed_scale = clampf(walk_speed / RUN_SPEED, 0.6, 1.5) if walk_speed > 0.0 else 1.0
		_:
			anim.speed_scale = 1.0


func _play() -> void:
	if anim == null:
		return
	_scale_anim()
	var a: String = _idle_anim if pose == Pose.STAND else ANIM[pose]
	anim.play(a, 0.2)
	if not (pose in ONE_SHOT):
		anim.seek(randf() * anim.current_animation_length) # loops start out of phase across people
	if face:
		face.expression = FACE.get(pose, "neutral")


func _on_anim_finished(_name: StringName) -> void:
	if pose in ONE_SHOT:
		one_shot_finished.emit()
