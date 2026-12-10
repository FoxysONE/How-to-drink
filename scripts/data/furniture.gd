class_name Furniture
## Decoration the player buys (general store, "Furniture" tab) and places freely in the saloon
## (build mode, key B). Every placed item adds comfort, which raises patience and tips a little (cap +15 %).

const COMFORT_STEP := 0.01
const COMFORT_CAP := 15
const ROOM := Rect2(-5.8, -15.75, 11.6, 15.5) ## inner floor of the saloon (x, z)
const VARIANTS := [Color(1, 1, 1), Color(0.66, 0.55, 0.5), Color(0.72, 0.95, 0.82), Color(1.0, 0.72, 0.66)] ## material variants (multiply)
const GRID := 0.25
const TURN_STEP := PI / 12.0 ## 15 degrees
const WALL_Y := Vector2(1.2, 2.7)

# id: [kind, model, price, comfort, icon, name key, size (w, h, d), solid]
# "flat" floor items (rug) never collide; "solid" ones get a collider and are baked into the navmesh.
const ITEMS := {
	"cactus": ["floor", "cactus", 40, 2, "cactus", "FUR_CACTUS", Vector3(0.5, 1.2, 0.5), true],
	"barrel": ["floor", "barrel_small", 30, 1, "barrel", "FUR_BARREL", Vector3(0.55, 0.6, 0.55), true],
	"candles": ["floor", "candle_stand", 45, 2, "lantern", "FUR_CANDLES", Vector3(0.4, 1.3, 0.4), true],
	"hat_rack": ["floor", "hat_rack", 55, 3, "cowboy_hat", "FUR_HATRACK", Vector3(0.5, 1.7, 0.5), true],
	"bookcase": ["floor", "bookcase", 90, 4, "crate", "FUR_BOOKCASE", Vector3(1.0, 1.8, 0.45), true],
	"rug": ["floor", "rug", 60, 3, "rope", "FUR_RUG", Vector3(1.6, 0.02, 1.0), false],
	"bench": ["floor", "bench", 50, 3, "crate", "FUR_BENCH", Vector3(1.5, 0.8, 0.5), true],
	"trunk": ["floor", "trunk", 40, 2, "crate", "FUR_TRUNK", Vector3(0.9, 0.55, 0.55), true],
	"hay": ["floor", "hay_bale", 25, 1, "rope", "FUR_HAY", Vector3(0.9, 0.5, 0.5), true],
	"spittoon": ["floor", "spittoon", 15, 1, "barrel", "FUR_SPITTOON", Vector3(0.35, 0.3, 0.35), true],
	"clock": ["wall", "wall_clock", 50, 2, "wagon_wheel", "FUR_CLOCK", Vector3(0.4, 0.8, 0.1), false],
	"mirror": ["wall", "mirror", 70, 3, "mirror", "FUR_MIRROR", Vector3(0.9, 1.2, 0.1), false],
	"longhorn": ["wall", "longhorn_mount", 80, 4, "wagon_wheel", "FUR_LONGHORN", Vector3(1.4, 0.6, 0.2), false],
	"frame": ["wall", "picture_frame", 35, 1, "mirror", "FUR_FRAME", Vector3(0.8, 0.6, 0.08), false],
	"poster": ["wall", "wanted_poster", 20, 1, "mirror", "FUR_POSTER", Vector3(0.5, 0.7, 0.05), false],
}

# Legacy fixed slots (V0.5 saves): converted to free placements on load. slot id: [kind, position, yaw]
const LEGACY_SLOTS := {
	"f1": ["floor", Vector3(5.2, 0, -2.4), PI], "f2": ["floor", Vector3(5.6, 0, -9.4), -PI / 2], "f3": ["floor", Vector3(-2.4, 0, -12.2), 0.0],
	"f4": ["floor", Vector3(-2.6, 0, -1.0), PI], "f5": ["floor", Vector3(0.4, 0, -15.4), 0.0], "f6": ["floor", Vector3(1.6, 0, -14.6), 0.0],
	"w1": ["wall", Vector3(-2.2, 2.3, -15.8), 0.0], "w2": ["wall", Vector3(5.85, 2.3, -5.5), -PI / 2], "w3": ["wall", Vector3(5.85, 2.3, -7.8), -PI / 2],
}


static func icon(id: String) -> String:
	return "res://assets/ui/furniture/%s.png" % ITEMS[id][4]


static func is_wall(id: String) -> bool:
	return ITEMS[id][0] == "wall"


## Multiplies every surface colour of `root` by the variant tint (variant 0 = untouched).
static func apply_variant(root: Node, variant: int) -> void:
	if variant <= 0 or variant >= VARIANTS.size():
		return
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m is BaseMaterial3D and m.resource_name != "glass":
				var c := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				c.albedo_color *= VARIANTS[variant]
				mi.set_surface_override_material(i, c)
