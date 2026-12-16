class_name BuildMode
extends Node
## Free-placement build mode (key B inside the saloon). A translucent ghost follows the crosshair on the
## floor (or the wall for wall items); green = valid, red = blocked. Placing is checked twice: a physics
## query for overlaps while previewing, then a navmesh rebake that must keep every seat reachable.

const MODEL_DIR := "res://assets/models/"
const REACH := 7.0

var world: SaloonWorld
var active := false
var item := ""          ## item being placed ("" = none in hand)
var rot := 0.0
var variant := 0
var snap := true
var valid := false
var reason := "" ## string key explaining why the spot is refused ("" when valid)
var _pos := Vector3.ZERO
var _ghost: Node3D
var _hud: CanvasLayer
var _label: Label
var _status: PanelContainer
var _keys: HFlowContainer
var _icon: TextureRect
var _undo: Array[Dictionary] = []  ## {op: "add"|"remove", entry}
var _redo: Array[Dictionary] = []
var _busy := false
var _good: StandardMaterial3D
var _bad: StandardMaterial3D


func _ready() -> void:
	_good = _ghost_material(Color(0.4, 0.9, 0.45, 0.5))
	_bad = _ghost_material(Color(0.95, 0.3, 0.25, 0.5))


func _ghost_material(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func toggle() -> void:
	if active:
		exit()
	else:
		enter()


func enter() -> void:
	var p := world.player.global_position
	if not Furniture.ROOM.grow(1.0).has_point(Vector2(p.x, p.z)):
		Game.notify_minor(tr("LAYOUT_OUTSIDE"))
		return
	active = true
	Game.build_active = true
	_undo.clear()
	_redo.clear()
	item = _first_free("")
	_hud = CanvasLayer.new()
	_hud.layer = 5
	add_child(_hud)
	_build_hud()
	_make_ghost()


## Bottom card: mode + comfort + validity, the item in hand, then the key hints for the active device.
func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"HudPanel"
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -UITheme.SP_XL
	panel.offset_bottom = -UITheme.SP_XL
	panel.custom_minimum_size.x = 760
	panel.theme = UITheme.get_theme()
	_hud.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", UITheme.SP_S)
	panel.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", UITheme.SP_S)
	v.add_child(top)
	top.add_child(UITheme.overline(tr("BUILD_TITLE"), UITheme.GOLD))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(UITheme.chip(tr("LAYOUT_COMFORT") % [Game.comfort(), Furniture.COMFORT_CAP], UITheme.SKY))
	_status = UITheme.chip("", UITheme.SAGE)
	top.add_child(_status)
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", UITheme.SP_M)
	v.add_child(mid)
	_icon = UITheme.icon("", 44)
	mid.add_child(_icon)
	_label = UITheme.heading("", UITheme.FS_LEAD)
	_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid.add_child(_label)
	v.add_child(HSeparator.new())
	_keys = HFlowContainer.new()
	_keys.add_theme_constant_override("h_separation", UITheme.SP_L)
	_keys.add_theme_constant_override("v_separation", UITheme.SP_XS)
	v.add_child(_keys)
	_fill_keys()
	if not Settings.device_changed.is_connected(_on_device):
		Settings.device_changed.connect(_on_device)


func _on_device(_pad: bool) -> void:
	if _keys and is_instance_valid(_keys):
		_fill_keys()


## Key hints from the active bindings of the device in use (actions without a pad button are hidden on pad).
func _fill_keys() -> void:
	for c: Node in _keys.get_children():
		c.queue_free()
	for pair: Array in [["interact", "BUILD_K_PLACE"], ["build_rotate", "ACT_BUILD_ROTATE"], ["build_snap", "ACT_BUILD_SNAP"],
			["build_variant", "ACT_BUILD_VARIANT"], ["build_next", "ACT_BUILD_NEXT"], ["build_grab", "ACT_BUILD_GRAB"],
			["build_store", "ACT_BUILD_STORE"], ["build_undo", "ACT_BUILD_UNDO"], ["build_redo", "ACT_BUILD_REDO"], ["layout", "BUILD_K_EXIT"]]:
		if Settings.pad_active and not Settings.PAD_BUTTONS.has(pair[0]):
			continue
		var action := tr(pair[1])
		if action.contains(":"):
			action = action.get_slice(":", 1).strip_edges() # "Construction : pivoter" -> "pivoter"
		_keys.add_child(UITheme.hint(Settings.key_label(pair[0]), action))


func exit() -> void:
	active = false
	Game.build_active = false
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if _hud:
		_hud.queue_free()
		_hud = null


## Next owned-and-unplaced item after `after` (cycling); "" when nothing is left.
func _first_free(after: String, step := 1) -> String:
	var ids: Array = Furniture.ITEMS.keys()
	var start := ids.find(after)
	for i in ids.size():
		var id: String = ids[(start + step * (i + 1)) % ids.size()]
		if Game.free_count(id) > 0:
			return id
	return ""


func _make_ghost() -> void:
	if _ghost:
		_ghost.queue_free()
		_ghost = null
	if item == "":
		return
	_ghost = (load(MODEL_DIR + Furniture.ITEMS[item][1] + ".glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in _ghost.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = _bad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(_ghost)


func _process(_delta: float) -> void:
	if not active:
		return
	_update_target()
	if _ghost:
		_ghost.visible = true
		_ghost.global_position = _pos
		_ghost.rotation.y = rot
		var mat := _good if valid else _bad
		for mi: MeshInstance3D in _ghost.find_children("*", "MeshInstance3D", true, false):
			mi.material_override = mat
	_label.text = _hud_text()
	var ok := valid and item != ""
	var st: Label = _status.get_child(0)
	st.text = tr("BUILD_OK") if ok else tr(reason if reason != "" else "BUILD_EMPTY_SHORT")
	var col := UITheme.SAGE if ok else UITheme.BRICK
	st.add_theme_color_override("font_color", col)
	(_status.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(col, 0.16)
	var ic := "" if item == "" else Furniture.icon(item)
	_icon.texture = Icons.tex(ic) if ic != "" else null
	_icon.visible = _icon.texture != null


func _hud_text() -> String:
	if item == "":
		return tr("BUILD_EMPTY")
	return "%s  x%d   -   %s   -   %s   -   %d deg" % [tr(Furniture.ITEMS[item][5]), Game.free_count(item), tr("BUILD_VARIANT") % (variant + 1),
		tr("BUILD_GRID_ON") if snap else tr("BUILD_GRID_OFF"), roundi(rad_to_deg(rot)) % 360]


# ------------------------------------------------------------------ targeting
func _ray() -> Dictionary:
	var cam := world.player.camera
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_transform.basis.z * REACH, 1)
	return world.get_world_3d().direct_space_state.intersect_ray(q)


## Piece under the crosshair: id of the placed entry, 0 if none.
func _targeted_id() -> int:
	var hit := _ray()
	var ceiling: Variant = _ceiling_target(hit)
	if ceiling != null:
		for entry: Dictionary in Game.placed:
			if Furniture.is_ceiling(entry.item) and _ceiling_footprint(
					Vector3(entry.x, entry.y, entry.z), entry.rot, Furniture.ITEMS[entry.item][6]).has_point(
					Vector2(ceiling.x, ceiling.z)):
				return entry.id
		return 0
	if hit.is_empty():
		return 0
	var best := 0
	var best_d := 0.9
	var p: Vector3 = hit.position
	for e: Dictionary in Game.placed:
		if Furniture.is_ceiling(e.item):
			continue
		var d := Vector2(e.x - p.x, e.z - p.z).length() if not Furniture.is_wall(e.item) else Vector3(e.x, e.y, e.z).distance_to(p)
		if d < best_d:
			best_d = d
			best = e.id
	return best


func _update_target() -> void:
	reason = ""
	if item == "":
		valid = false
		return
	var hit := _ray()
	var def: Array = Furniture.ITEMS[item]
	var size: Vector3 = def[6]
	if Furniture.is_ceiling(item):
		var anchor: Variant = _ceiling_target(hit)
		if anchor == null:
			valid = false
			reason = "BUILD_WHY_CEILING"
			return
		_pos = anchor
		if snap:
			_pos.x = snappedf(_pos.x, Furniture.GRID)
			_pos.z = snappedf(_pos.z, Furniture.GRID)
		valid = _ceiling_free(_pos, rot, size)
		reason = "" if valid else "BUILD_WHY_BLOCKED"
		return
	if hit.is_empty():
		valid = false
		reason = "BUILD_WHY_AIM"
		return
	var p: Vector3 = hit.position
	var n: Vector3 = hit.normal
	if Furniture.is_wall(item):
		if absf(n.y) > 0.3:
			valid = false
			reason = "BUILD_WHY_WALL"
			_pos = Vector3(p.x, 1.8, p.z)
			return
		var y := clampf(snappedf(p.y, 0.1) if snap else p.y, Furniture.WALL_Y.x, Furniture.WALL_Y.y)
		_pos = Vector3(p.x, y, p.z) + n * 0.02
		rot = atan2(-n.x, -n.z)
		valid = _wall_free(_pos, size)
		if not valid:
			reason = "BUILD_WHY_TAKEN"
		elif hits_opening(_pos, size):
			valid = false
			reason = "BUILD_WHY_WINDOW"
		return
	if n.y < 0.7 or p.y > 0.15:
		valid = false
		reason = "BUILD_WHY_FLOOR"
		_pos = Vector3(p.x, 0, p.z)
		return
	_pos = Vector3(p.x, 0, p.z)
	if snap:
		_pos.x = snappedf(_pos.x, Furniture.GRID)
		_pos.z = snappedf(_pos.z, Furniture.GRID)
		_align_to_wall(size)
	valid = _floor_free(_pos, rot, size, def[7])
	if not valid:
		reason = "BUILD_WHY_ROOM" if not _floor_free(_pos, rot, size, false) else "BUILD_WHY_BLOCKED"


## Magnetic wall alignment: near a wall the piece sticks to it and turns its front into the room.
func _align_to_wall(size: Vector3) -> void:
	var r := Furniture.ROOM
	var half := size.z / 2.0 + 0.02
	var near := 0.55
	if _pos.x > r.end.x - half - near:
		_pos.x = r.end.x - half
		rot = PI / 2
	elif _pos.x < r.position.x + half + near:
		_pos.x = r.position.x + half
		rot = -PI / 2
	elif _pos.z < r.position.y + half + near:
		_pos.z = r.position.y + half
		rot = PI
	elif _pos.z > r.end.y - half - near:
		_pos.z = r.end.y - half
		rot = 0.0


static func _ceiling_footprint(pos: Vector3, yaw: float, size: Vector3) -> Rect2:
	var half := Vector2(absf(cos(yaw)) * size.x + absf(sin(yaw)) * size.z, absf(sin(yaw)) * size.x + absf(cos(yaw)) * size.z) / 2.0
	return Rect2(Vector2(pos.x, pos.z) - half, half * 2.0)


func _ceiling_target(hit: Dictionary) -> Variant:
	var cam := world.player.camera
	var origin := cam.global_position
	var direction := -cam.global_transform.basis.z
	if direction.y <= 0.01 or origin.y >= SaloonWorld.CEILING_HEIGHT:
		return null
	var reach := (SaloonWorld.CEILING_HEIGHT - origin.y) / direction.y
	if reach > REACH or (not hit.is_empty() and origin.distance_to(hit.position) < reach):
		return null
	var target := origin + direction * reach
	var p2 := Vector2(target.x, target.z)
	return target if Furniture.ROOM.has_point(p2) and not SaloonUpstairs.in_void(p2) else null


func _ceiling_free(pos: Vector3, yaw: float, size: Vector3) -> bool:
	var footprint := _ceiling_footprint(pos, yaw, size)
	if not Furniture.ROOM.encloses(footprint) or pos.y - size.y < 2.6 or footprint.intersects(SaloonUpstairs.VOID):
		return false
	for z: float in SaloonWorld.CEILING_BEAM_ROWS:
		if footprint.position.y < z + 0.15 and footprint.end.y > z - 0.15:
			return false
	for x: float in SaloonWorld.CEILING_BEAM_COLUMNS:
		if footprint.position.x < x + 0.12 and footprint.end.x > x - 0.12:
			return false
	for fixture: Vector3 in SaloonWorld.FIXED_CHANDELIERS:
		if footprint.intersects(_ceiling_footprint(fixture, 0, Furniture.ITEMS.chandelier[6])):
			return false
	for entry: Dictionary in Game.placed:
		if Furniture.is_ceiling(entry.item) and footprint.intersects(_ceiling_footprint(
				Vector3(entry.x, entry.y, entry.z), entry.rot, Furniture.ITEMS[entry.item][6])):
			return false
	return true


func _floor_free(pos: Vector3, yaw: float, size: Vector3, solid: bool) -> bool:
	var fp := _ceiling_footprint(pos, yaw, size)
	if not Furniture.ROOM.encloses(fp) or fp.intersects(SaloonUpstairs.STAIR_BLOCK) or fp.intersects(SaloonCellar.HATCH.grow(0.1)):
		return false
	if not solid:
		return true
	if fp.intersects(SaloonWorld.BACK_DOOR_CLEAR):
		return false # the way out to the yard
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, maxf(size.y - 0.2, 0.1), size.z)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(Vector3.UP, yaw), pos + Vector3(0, 0.12 + shape.size.y / 2.0, 0))
	params.collision_mask = 1
	return world.get_world_3d().direct_space_state.intersect_shape(params, 1).is_empty()


## True when a wall piece centred at `pos` would cover a window or the door of the saloon.
static func hits_opening(pos: Vector3, size: Vector3) -> bool:
	var r := Furniture.ROOM
	var along := pos.x
	var centres: Array = []
	if pos.z > r.end.y - 0.45:
		centres = SaloonWorld.SALOON_WINDOWS.front
		if absf(pos.x) < size.x / 2.0 + 1.05 and pos.y - size.y / 2.0 < 2.9:
			return true # the door
	elif pos.z < r.position.y + 0.45:
		centres = SaloonWorld.SALOON_WINDOWS.back
		if absf(pos.x - SaloonWorld.BACK_DOOR_X) < (size.x + SaloonWorld.BACK_DOOR_SIZE.x) / 2.0 + 0.1 and pos.y - size.y / 2.0 < SaloonWorld.BACK_DOOR_SIZE.y + 0.1:
			return true # the back door
	elif pos.x < r.position.x + 0.45:
		centres = SaloonWorld.SALOON_WINDOWS.left
		along = pos.z
	elif pos.x > r.end.x - 0.45:
		centres = SaloonWorld.SALOON_WINDOWS.right
		along = pos.z
	var w := SaloonWorld.WIN_SIZE
	for c: float in centres:
		if absf(along - c) < (size.x + w.x) / 2.0 + 0.1 and absf(pos.y - SaloonWorld.WIN_Y) < (size.y + w.y) / 2.0 + 0.05:
			return true
	return false


func _wall_free(pos: Vector3, size: Vector3) -> bool:
	for e: Dictionary in Game.placed:
		if Furniture.is_wall(e.item) and Vector3(e.x, e.y, e.z).distance_to(pos) < (Furniture.ITEMS[e.item][6].x + size.x) * 0.5:
			return false
	return Furniture.ROOM.grow(0.2).has_point(Vector2(pos.x, pos.z)) and pos.y < Furniture.CEILING_Y \
		and not SaloonUpstairs.STAIR_BLOCK.grow(0.3).has_point(Vector2(pos.x, pos.z))


# ------------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if not active or _busy:
		return
	var handled := true
	if event.is_action_pressed("interact"):
		_place()
	elif event.is_action_pressed("build_rotate"):
		rot = fposmod(rot + (PI / 2 if snap else Furniture.TURN_STEP), TAU)
	elif event.is_action_pressed("build_snap"):
		snap = not snap
	elif event.is_action_pressed("build_variant"):
		variant = (variant + 1) % Furniture.VARIANTS.size()
	elif event.is_action_pressed("build_next") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		_cycle(1)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		_cycle(-1)
	elif event.is_action_pressed("build_grab"):
		_grab()
	elif event.is_action_pressed("build_store"):
		_store()
	elif event.is_action_pressed("build_undo"):
		_step(_undo, _redo)
	elif event.is_action_pressed("build_redo"):
		_step(_redo, _undo)
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _cycle(step: int) -> void:
	item = _first_free(item, step)
	_make_ghost()


func _place() -> void:
	if item == "" or not valid:
		Game.sfx("grumble", null, -12.0)
		return
	_busy = true
	var base := world.reachable_seats()
	var id := Game.place_item(item, _pos, rot, variant)
	if id == 0:
		_busy = false
		return
	if not Furniture.ITEMS[item][7] or Furniture.is_wall(item):
		_committed(id)
		return
	await world.rebake()
	if world.reachable_seats() < base: # the piece cuts a seat off: refuse and restore the navmesh
		Game.remove_placed(id)
		await world.rebake()
		Game.notify_minor(tr("BUILD_BLOCKS"))
		Game.sfx("grumble", null, -8.0)
		_busy = false
		return
	_committed(id)


func _committed(id: int) -> void:
	_undo.append({"op": "add", "entry": Game.placed[Game.placed_index(id)].duplicate()})
	_redo.clear()
	Game.sfx("thud", world.player.global_position, -6.0)
	FX.burst(get_tree(), "dust", _pos + Vector3(0, 0.1, 0))
	if Game.free_count(item) <= 0:
		item = _first_free(item)
		_make_ghost()
	_busy = false


func _grab() -> void:
	var id := _targeted_id()
	if id == 0:
		return
	var e := Game.remove_placed(id)
	_undo.append({"op": "remove", "entry": e})
	_redo.clear()
	item = e.item
	rot = e.rot
	variant = e.mat
	_make_ghost()
	world.rebake()


func _store() -> void:
	var id := _targeted_id()
	if id == 0:
		return
	_undo.append({"op": "remove", "entry": Game.remove_placed(id)})
	_redo.clear()
	Game.sfx("thud", world.player.global_position, -10.0)
	world.rebake()


## Pops one operation off `from` and applies its inverse; the result goes on `to`.
func _step(from: Array[Dictionary], to: Array[Dictionary]) -> void:
	if from.is_empty():
		return
	var op: Dictionary = from.pop_back()
	var e: Dictionary = op.entry
	if op.op == "add":
		Game.remove_placed(e.id)
		to.append({"op": "remove", "entry": e})
	else:
		if Game.free_count(e.item) > 0:
			Game.place_item(e.item, Vector3(e.x, e.y, e.z), e.rot, e.mat, e.id)
			to.append({"op": "add", "entry": e})
	if item == "" or Game.free_count(item) <= 0:
		item = _first_free(item)
		_make_ghost()
	world.rebake()
