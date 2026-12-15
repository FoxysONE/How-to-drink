class_name ThrownItem
extends RigidBody3D
## Something the owner let go of (drop key): it leaves the hand as a real body, flies, bounces, and glass breaks
## on a hard hit (splash, crash, a few shards). Owner playtest 2026-12-13: "no physics when you throw an object".
## World-only collisions (layer 0, mask 1): it never blocks the player or a customer. Frees itself after a while.
## Lot 26: each contact sounds by material (Contact: the surface answers, a glass adds its clink); a wooden item
## (the dirty mugs) bounces and only splinters on its WOOD_LIVES-th hard hit; a metal one (the flask) never breaks;
## a reactive prop it hits (PropReact: bells, barrels, signs, a set-down glass) gets the knock.

const THROW_SPEED := 6.0   ## m/s along the view
const LOFT := 1.2          ## m/s upward added to a throw
const BREAK_SPEED := 3.2   ## impact speed (m/s) that breaks glass
const FRAGILE_SPEED := 0.8 ## a glass falling off the tray breaks on any real knock (owner request 2026-12-14)
const LIFETIME := 25.0     ## an unbroken item lies there this long
const SHARDS := 6
const WOOD_LIVES := 3      ## hard hits a wooden item takes before it splinters
const TAP_GAP := 0.07      ## s between two contact sounds (a rolling item does not buzz)

var breakable := true
var fragile := false       ## off the tray (Tray._drop_top / scatter): breaks at FRAGILE_SPEED
var kind := "glass"        ## "glass", "wood" or "metal" (Contact.item_kind)
var hard_hits := 0
var last_surface := ""     ## the surface of the last contact (tests)
var _tap_at := -1.0
var _prev_v := Vector3.ZERO
var _age := 0.0
var _broken := false
var item := ""             ## what the owner threw (Player.held id): while whole it can be picked up again


## The owner threw `id`: an empty hand picks it up again (the player's ray sees the interact-only layer).
func make_pickable(id: String) -> void:
	item = id
	collision_layer = 8


func get_prompt(player: Node) -> String:
	if item == "" or _broken or not player is Player or (player as Player).held != "":
		return ""
	var n: String = tr(Game.DRINKS[item].name) if item in Game.DRINKS else (tr("ITEM_DIRTY") if item == "dirty_mugs" \
		else (Smoking.item_name(item) if Smoking.is_smoke(item) else item))
	return tr("PROMPT_TAKE") % n


func interact(player: Node) -> void:
	if get_prompt(player) == "":
		return
	(player as Player).set_held(item)
	Game.sfx("glass_clink", global_position, -8.0)
	item = ""
	queue_free()


## Takes over `visual` (already in the scene, e.g. the hand model): it keeps its world pose and scale.
static func launch(visual: Node3D, host: Node, vel: Vector3, glass := true, item_kind := "") -> ThrownItem:
	var t := ThrownItem.new()
	t.kind = item_kind if item_kind != "" else ("glass" if glass else "wood")
	t.breakable = glass and t.kind != "metal"
	var pm := PhysicsMaterial.new()
	pm.bounce = {"wood": 0.45, "metal": 0.3}.get(t.kind, 0.15)
	pm.friction = 0.7
	t.physics_material_override = pm
	host.add_child(t)
	var xf := visual.global_transform
	t.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	visual.get_parent().remove_child(visual)
	t.add_child(visual)
	visual.transform = Transform3D(Basis.from_scale(xf.basis.get_scale()), Vector3.ZERO)
	t.linear_velocity = vel
	t.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))
	return t


func _init() -> void:
	add_to_group("litter") # lying on the saloon floor, the hygiene inspector counts it (Inspection)
	collision_layer = 0
	collision_mask = 1
	mass = 0.4
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.06
	sh.height = 0.18
	cs.shape = sh
	add_child(cs)
	body_entered.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_prev_v = linear_velocity
	_age += delta
	if _age > LIFETIME or global_position.y < -20.0:
		queue_free()


func _on_hit(body: Node) -> void:
	if _broken:
		return
	var speed := _prev_v.length()
	var react: Object = _react_of(body)
	if react and speed > 0.8:
		react.hit(_prev_v * mass * 2.5, global_position)
	if breakable and speed > (FRAGILE_SPEED if fragile else BREAK_SPEED):
		hard_hits += 1
		if kind != "wood" or hard_hits >= WOOD_LIVES:
			shatter()
			return
	var now := _age
	if speed > 0.6 and now - _tap_at > TAP_GAP:
		_tap_at = now
		last_surface = Contact.surface_of(body, global_position)
		Contact.play(kind, last_surface, global_position, speed)


## The reactive component of what was hit (PropReact, a set-down glass): meta "react" on the body or a parent.
static func _react_of(body: Node) -> Object:
	var n := body
	for i in 3:
		if n == null:
			return null
		if n.has_meta("react"):
			var o: Object = n.get_meta("react")
			return o if is_instance_valid(o) and o.has_method("hit") else null
		n = n.get_parent()
	return null


## Glass on the floor: a splash of what was in it, the crash, shards that skid and fade.
func shatter() -> void:
	_broken = true
	var at := global_position
	SaloonLife.noise(get_tree(), at) # heads turn, the nearest jump (scripts/world/saloon_life.gd)
	var wood := kind == "wood"
	var lasting := false
	if wood: # earthenware and staves: a crack and splinters, nothing spilt (the mugs were empty)
		Game.sfx("splinter", at, -6.0, randf_range(0.9, 1.1))
	else:
		Game.sfx("crash", at, -6.0, randf_range(1.2, 1.5))
		FX.burst(get_tree(), "splash", at + Vector3(0, 0.1, 0))
		# what was in it ends on the planks (Stains, the broom cleans it); in the saloon the shards stay there
		# with it until it is swept (Stains._sync clears them), elsewhere they fade
		lasting = Game.add_stain(at, Stains.SPILL, 0.32) >= 0
	var host := get_parent()
	for i in SHARDS:
		var s := RigidBody3D.new()
		s.collision_layer = 0
		s.collision_mask = 1
		s.mass = 0.05
		var cs := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(0.04, 0.01, 0.03)
		cs.shape = box
		s.add_child(cs)
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = box.size
		m.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.55, 0.38, 0.24, 1.0) if wood else Color(0.85, 0.95, 1.0, 0.55)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.metallic_specular = 0.2 if wood else 1.0
		mat.roughness = 0.9 if wood else 0.05
		m.material_override = mat
		s.add_child(m)
		host.add_child(s)
		s.global_position = at + Vector3(randf_range(-0.05, 0.05), 0.08, randf_range(-0.05, 0.05))
		s.linear_velocity = Vector3(randf_range(-1.5, 1.5), randf_range(0.8, 2.0), randf_range(-1.5, 1.5)) + _prev_v * 0.2
		s.angular_velocity = Vector3(randf_range(-10, 10), randf_range(-10, 10), randf_range(-10, 10))
		var tw := s.create_tween()
		tw.tween_interval(2.5)
		if lasting:
			s.add_to_group(Stains.SHARDS_GROUP)
			s.set_meta("stain_at", at) # where it broke: the shards skid, the stain stays put
			tw.tween_callback(func() -> void: s.freeze = true) # settled: lies there, no more physics
		else:
			tw.tween_property(mat, "albedo_color:a", 0.0, 1.0)
			tw.tween_callback(s.queue_free)
	queue_free()
