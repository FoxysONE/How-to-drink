class_name Stains
extends Node3D
## Floor stains in the saloon (owner playtest B11: "stains on the floor, I want to clean them"). Spilled drinks
## (a glass breaking, a customer sloshing, CustomerGlass) and boots (mud tracked in while the saloon is open) leave
## blotches on the planks; each one lowers Game.cleanliness(), which customers feel in their satisfaction. The
## broom (Broom) scrubs the one under the crosshair: it fades over a few strokes. A hired cleaner sweeps too.
## State: Game.stains (saved, mutated through Game.add_stain / Game.scrub_stain); this node only draws it.

const MAX := 24               ## stains kept at once (a new one past that soaks into the closest)
const DIRT_COST := 0.06       ## cleanliness lost per full stain
const MIN_CLEAN := 0.4
const SATISFACTION := 0.6     ## customers' satisfaction loss at cleanliness 0 (Customer.deliver)
const SCRUB := 0.34           ## dirt taken by one broom stroke (3 strokes clean a stain)
const MUD_EVERY := 70.0       ## seconds of open saloon between two muddy boot prints (with guests inside)
const CLEANER_EVERY := 18.0   ## a hired cleaner scrubs a stain this often
const SPILL := Color("8a5a35")
const MUD := Color("5a3d26")
const ROOM := Rect2(-9.2, -15.0, 18.4, 17.6) ## the saloon's ground floor (x, z)
const HATCH := Rect2(-5.7, -4.9, 1.7, 3.6)   ## the cellar hatch: never stained (it opens)
const DIRTY_NOTE := 0.8       ## below this cleanliness the owner is told once
const OVERNIGHT := 0.2        ## dirt a stain loses every night (it dries and wears off: MAX and this keep it no endless chore)
const HIGHLIGHT := Color(1.0, 0.82, 0.45) ## a faint warm glint on the stains while the broom is in hand
const HIGHLIGHT_ENERGY := 0.2
const SHARDS_GROUP := "glass_shards" ## broken glass lying on a stain (ThrownItem.shatter): swept away with it

var _marks: Array[MeshInstance3D] = []
var _mud_t := MUD_EVERY * 0.5
var _cleaner_t := CLEANER_EVERY
var _noted := false
var _lit := false ## the broom is in hand: stains glint (where to sweep)
static var _textures: Array[Texture2D] = []


## True where a stain may lie: inside the saloon hall, on the ground floor, off the cellar hatch.
static func inside(p: Vector3) -> bool:
	var q := Vector2(p.x, p.z)
	return ROOM.has_point(q) and not HATCH.has_point(q) and p.y < 0.6 and p.y > -0.4


## 1 = spotless .. MIN_CLEAN: every stain costs DIRT_COST times how dirty it still is.
static func cleanliness_of(list: Array) -> float:
	var dirt := 0.0
	for s: Dictionary in list:
		dirt += float(s.get("dirt", 0.0))
	return clampf(1.0 - DIRT_COST * dirt, MIN_CLEAN, 1.0)


## The stains after a night: every one a little fainter, the faintest gone.
static func overnight(list: Array) -> Array:
	var out := []
	for s: Dictionary in list:
		var e := s.duplicate()
		e.dirt = float(e.get("dirt", 0.0)) - OVERNIGHT
		if float(e.dirt) > 0.05:
			out.append(e)
	return out


## How much dirt is on the floor (a full stain = 1): the hygiene inspection reads it.
static func total_dirt(list: Array) -> float:
	var dirt := 0.0
	for s: Dictionary in list:
		dirt += float(s.get("dirt", 0.0))
	return dirt


## A save's stains, checked (bad entries dropped).
static func sanitize(v: Variant) -> Array:
	var out := []
	if not (v is Array):
		return out
	for s: Variant in v:
		if s is Dictionary and s.has("x") and s.has("z"):
			var e := {"x": float(s.x), "z": float(s.z), "r": clampf(float(s.get("r", 0.3)), 0.1, 0.8),
				"c": str(s.get("c", SPILL.to_html(false))), "dirt": clampf(float(s.get("dirt", 1.0)), 0.0, 1.0)}
			if e.dirt > 0.05 and inside(Vector3(e.x, 0.0, e.z)):
				out.append(e)
	return out.slice(0, MAX)


## Index of the stain under `p` (within its radius + `slack`), closest first; -1 when none.
static func find(list: Array, p: Vector3, slack := 0.25) -> int:
	var best := -1
	var best_d := INF
	for i in list.size():
		var s: Dictionary = list[i]
		var d := Vector2(p.x - float(s.x), p.z - float(s.z)).length()
		if d <= float(s.r) + slack and d < best_d:
			best = i
			best_d = d
	return best


func _ready() -> void:
	name = "Stains"
	Game.stains_changed.connect(_sync)
	_sync()


func _process(delta: float) -> void:
	var w := get_parent() as SaloonWorld
	var lit := w != null and is_instance_valid(w.player) and w.player.held == "broom"
	if lit != _lit:
		_lit = lit
		_sync()
	if Game.phase != Game.Phase.OPEN:
		return
	if w and w.customers and w.customers.get_child_count() > 0:
		_mud_t -= delta
		if _mud_t <= 0.0:
			_mud_t = MUD_EVERY * randf_range(0.7, 1.3)
			# boots from the swing doors toward the bar and the tables
			var at := Vector3(randf_range(-3.5, 3.5), 0.0, randf_range(-9.0, 1.2))
			Game.add_stain(at, MUD, randf_range(0.2, 0.32))
	if Game.staff.has("cleaner") and not Game.stains.is_empty():
		_cleaner_t -= delta
		if _cleaner_t <= 0.0:
			_cleaner_t = CLEANER_EVERY
			Game.scrub_stain(0, SCRUB)


## Matches the drawn marks to Game.stains (one flat blotch per stain, its opacity = how dirty it still is).
func _sync() -> void:
	var list: Array = Game.stains
	if is_inside_tree():
		for s: Node3D in get_tree().get_nodes_in_group(SHARDS_GROUP):
			if Stains.find(list, s.get_meta("stain_at", s.global_position), 0.1) < 0:
				s.queue_free() # its stain was swept (or dried overnight): the shards go with it
	while _marks.size() > list.size():
		_marks.pop_back().queue_free()
	while _marks.size() < list.size():
		var m := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE
		m.mesh = pm
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.roughness = 0.25 # still wet: it catches the lamps
		mat.metallic_specular = 0.6
		m.material_override = mat
		add_child(m)
		_marks.append(m)
	for i in list.size():
		var s: Dictionary = list[i]
		var m := _marks[i]
		var key := int(absf(float(s.x) * 37.0 + float(s.z) * 91.0))
		var mat := m.material_override as StandardMaterial3D
		mat.albedo_texture = _texture(key % 3)
		var c := Color(str(s.c)).darkened(0.25)
		c.a = 0.85 * pow(float(s.dirt), 0.7)
		mat.albedo_color = c
		mat.emission_enabled = _lit
		mat.emission = HIGHLIGHT
		mat.emission_energy_multiplier = HIGHLIGHT_ENERGY
		var r := float(s.r)
		m.position = Vector3(float(s.x), _floor_y(Vector3(float(s.x), 0.0, float(s.z))) + 0.006 + (i % 4) * 0.0008, float(s.z))
		m.rotation.y = float(key % 628) / 100.0
		m.scale = Vector3(r * 2.0, 1.0, r * 2.0 * (0.75 + 0.1 * (key % 4)))
	var clean := Game.cleanliness()
	if clean < DIRTY_NOTE and not _noted:
		_noted = true
		Game.notify_minor(tr("NOTE_FLOOR_DIRTY"))
	elif clean >= 0.95:
		_noted = false


func _floor_y(p: Vector3) -> float:
	if not is_inside_tree():
		return 0.0
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), p + Vector3(0, -0.5, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return float((hit.position as Vector3).y) if not hit.is_empty() and float((hit.position as Vector3).y) < 0.4 else 0.0


## A blotchy splash (white, alpha = shape), three variants, built once from noise.
static func _texture(variant: int) -> Texture2D:
	if _textures.is_empty():
		for v in 3:
			var n := FastNoiseLite.new()
			n.seed = 17 + v * 101
			n.frequency = 0.09
			n.fractal_octaves = 3
			var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
			for y in 64:
				for x in 64:
					var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
					var edge := d + n.get_noise_2d(x, y) * 0.45
					var a := clampf((0.82 - edge) * 6.0, 0.0, 1.0)
					a *= 0.75 + 0.25 * clampf(edge * 1.4, 0.0, 1.0) # a darker dried rim
					img.set_pixel(x, y, Color(1, 1, 1, a))
			_textures.append(ImageTexture.create_from_image(img))
	return _textures[variant % _textures.size()]
