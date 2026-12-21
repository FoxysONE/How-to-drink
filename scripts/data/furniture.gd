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
const CEILING_Y := 4.05

# id: [kind, model, price, comfort, GPT icon (fallback), name key, size (w, h, d), solid, category, unlock level]
# "flat" floor items (rug) never collide; "solid" ones get a collider and are baked into the navmesh.
# Ids are save keys: never rename one. "forge2/*" models come from the Asset Forge V2 (tools/asset_forge/v2,
# docs/V075_REPORT.md); they are decoration (customers only sit at the saloon's own tables).
const ITEMS := {
	"cactus": ["floor", "cactus", 40, 2, "cactus", "FUR_CACTUS", Vector3(1.4, 2.3, 0.75), true, "decor", 1],
	"barrel": ["floor", "barrel_small", 30, 1, "barrel", "FUR_BARREL", Vector3(0.55, 0.6, 0.55), true, "storage", 1],
	"candles": ["floor", "candle_stand", 45, 2, "lantern", "FUR_CANDLES", Vector3(0.4, 1.3, 0.4), true, "decor", 1],
	"hat_rack": ["floor", "hat_rack", 55, 3, "cowboy_hat", "FUR_HATRACK", Vector3(0.5, 1.7, 0.5), true, "decor", 1],
	"bookcase": ["floor", "bookcase", 90, 4, "crate", "FUR_BOOKCASE", Vector3(1.0, 1.8, 0.45), true, "storage", 1],
	"rug": ["floor", "rug", 60, 3, "rope", "FUR_RUG", Vector3(3.0, 0.02, 2.0), false, "decor", 1],
	"bench": ["floor", "bench", 50, 3, "crate", "FUR_BENCH", Vector3(1.5, 0.8, 0.5), true, "seating", 1],
	"trunk": ["floor", "trunk", 40, 2, "crate", "FUR_TRUNK", Vector3(0.9, 0.55, 0.55), true, "storage", 1],
	"hay": ["floor", "hay_bale", 25, 1, "rope", "FUR_HAY", Vector3(0.9, 0.5, 0.5), true, "decor", 1],
	"spittoon": ["floor", "spittoon", 15, 1, "barrel", "FUR_SPITTOON", Vector3(0.35, 0.3, 0.35), true, "decor", 1],
	"clock": ["wall", "wall_clock", 50, 2, "wagon_wheel", "FUR_CLOCK", Vector3(0.4, 0.8, 0.1), false, "wall", 1],
	"mirror": ["wall", "mirror", 70, 3, "mirror", "FUR_MIRROR", Vector3(0.9, 1.2, 0.1), false, "wall", 1],
	"longhorn": ["wall", "longhorn_mount", 80, 4, "wagon_wheel", "FUR_LONGHORN", Vector3(1.4, 0.6, 0.2), false, "wall", 1],
	"frame": ["wall", "picture_frame", 35, 1, "mirror", "FUR_FRAME", Vector3(0.8, 0.6, 0.08), false, "wall", 1],
	"poster": ["wall", "wanted_poster", 20, 1, "mirror", "FUR_POSTER", Vector3(0.5, 0.7, 0.05), false, "wall", 1],
	"trestle_table": ["floor", "forge2/trestle_table", 70, 4, "", "FUR_TRESTLE_TABLE", Vector3(1.68, 0.78, 0.78), true, "tables", 3],
	"drop_leaf_table": ["floor", "forge2/drop_leaf_table", 63, 3, "", "FUR_DROP_LEAF_TABLE", Vector3(1.12, 0.75, 0.95), true, "tables", 2],
	"poker_table_felt": ["floor", "forge2/poker_table_felt", 68, 3, "", "FUR_POKER_TABLE_FELT", Vector3(1.30, 0.77, 1.05), true, "tables", 3],
	"coffee_table": ["floor", "forge2/coffee_table", 50, 2, "", "FUR_COFFEE_TABLE", Vector3(1.02, 0.48, 0.58), true, "tables", 2],
	"console_table": ["floor", "forge2/console_table", 53, 2, "", "FUR_CONSOLE_TABLE", Vector3(0.98, 0.85, 0.38), true, "tables", 2],
	"writing_table": ["floor", "forge2/writing_table", 60, 3, "", "FUR_WRITING_TABLE", Vector3(1.20, 0.79, 0.63), true, "tables", 2],
	"armchair": ["floor", "forge2/armchair", 54, 2, "", "FUR_ARMCHAIR", Vector3(0.69, 1.04, 0.56), true, "seating", 2],
	"ladder_chair": ["floor", "forge2/ladder_chair", 50, 2, "", "FUR_LADDER_CHAIR", Vector3(0.50, 1.08, 0.48), true, "seating", 2],
	"spindle_chair": ["floor", "forge2/spindle_chair", 49, 2, "", "FUR_SPINDLE_CHAIR", Vector3(0.51, 1.04, 0.45), true, "seating", 2],
	"crossback_chair": ["floor", "forge2/crossback_chair", 50, 2, "", "FUR_CROSSBACK_CHAIR", Vector3(0.51, 1.09, 0.46), true, "seating", 2],
	"rocking_chair": ["floor", "forge2/rocking_chair", 60, 3, "", "FUR_ROCKING_CHAIR", Vector3(0.65, 1.10, 0.90), true, "seating", 2],
	"three_leg_stool": ["floor", "forge2/three_leg_stool", 39, 2, "", "FUR_THREE_LEG_STOOL", Vector3(0.43, 0.62, 0.34), true, "seating", 1],
	"milk_stool": ["floor", "forge2/milk_stool", 31, 1, "", "FUR_MILK_STOOL", Vector3(0.38, 0.30, 0.27), true, "seating", 1],
	"step_stool": ["floor", "forge2/step_stool", 40, 2, "", "FUR_STEP_STOOL", Vector3(0.44, 0.51, 0.49), true, "seating", 1],
	"pew_bench": ["floor", "forge2/pew_bench", 66, 3, "", "FUR_PEW_BENCH", Vector3(1.56, 0.91, 0.51), true, "seating", 3],
	"booth_bench": ["floor", "forge2/booth_bench", 66, 3, "", "FUR_BOOTH_BENCH", Vector3(1.29, 1.14, 0.58), true, "seating", 3],
	"backless_bench": ["floor", "forge2/backless_bench", 54, 2, "", "FUR_BACKLESS_BENCH", Vector3(1.48, 0.41, 0.40), true, "seating", 2],
	"corner_booth": ["floor", "forge2/corner_booth", 70, 4, "", "FUR_CORNER_BOOTH", Vector3(1.39, 1.07, 0.77), true, "seating", 3],
	"hanging_shelf": ["wall", "forge2/hanging_shelf", 25, 1, "", "FUR_HANGING_SHELF", Vector3(0.97, 0.26, 0.27), false, "wall", 1],
	"bottle_shelving": ["floor", "forge2/bottle_shelving", 68, 3, "", "FUR_BOTTLE_SHELVING", Vector3(1.12, 1.59, 0.40), true, "storage", 3],
	"step_shelf": ["floor", "forge2/step_shelf", 70, 4, "", "FUR_STEP_SHELF", Vector3(1.32, 1.34, 0.56), true, "storage", 3],
	"locker_cabinet": ["floor", "forge2/locker_cabinet", 68, 3, "", "FUR_LOCKER_CABINET", Vector3(0.87, 1.79, 0.46), true, "storage", 3],
	"china_cabinet": ["floor", "forge2/china_cabinet", 73, 4, "", "FUR_CHINA_CABINET", Vector3(1.08, 1.87, 0.44), true, "storage", 3],
	"apothecary_cabinet": ["floor", "forge2/apothecary_cabinet", 63, 3, "", "FUR_APOTHECARY_CABINET", Vector3(1.15, 1.26, 0.43), true, "storage", 2],
	"service_hutch": ["floor", "forge2/service_hutch", 79, 4, "", "FUR_SERVICE_HUTCH", Vector3(1.22, 2.00, 0.55), true, "storage", 3],
	"corner_bookcase": ["floor", "forge2/corner_bookcase", 69, 3, "", "FUR_CORNER_BOOKCASE", Vector3(0.76, 1.74, 0.70), true, "storage", 3],
	"display_pedestal": ["floor", "forge2/display_pedestal", 53, 2, "", "FUR_DISPLAY_PEDESTAL", Vector3(0.50, 1.25, 0.50), true, "decor", 2],
	"storage_chest": ["floor", "forge2/storage_chest", 54, 2, "", "FUR_STORAGE_CHEST", Vector3(1.04, 0.65, 0.60), true, "storage", 2],
	"wall_mirror_oval": ["wall", "forge2/wall_mirror_oval", 31, 1, "", "FUR_WALL_MIRROR_OVAL", Vector3(0.76, 0.99, 0.09), false, "wall", 1],
	"wall_mirror_arched": ["wall", "forge2/wall_mirror_arched", 29, 1, "", "FUR_WALL_MIRROR_ARCHED", Vector3(0.83, 0.80, 0.07), false, "wall", 1],
	"notice_board": ["wall", "forge2/notice_board", 27, 1, "", "FUR_NOTICE_BOARD", Vector3(0.85, 0.68, 0.06), false, "wall", 1],
	"saloon_sign_shield": ["wall", "forge2/saloon_sign_shield", 29, 1, "", "FUR_SALOON_SIGN_SHIELD", Vector3(0.92, 0.73, 0.08), false, "wall", 1],
	"wall_clock_sunburst": ["wall", "forge2/wall_clock_sunburst", 20, 1, "", "FUR_WALL_CLOCK_SUNBURST", Vector3(0.47, 0.46, 0.12), false, "wall", 1],
	"potted_succulent": ["floor", "forge2/potted_succulent", 34, 1, "", "FUR_POTTED_SUCCULENT", Vector3(0.34, 0.45, 0.32), true, "decor", 1],
	"floor_planter": ["floor", "forge2/floor_planter", 43, 2, "", "FUR_FLOOR_PLANTER", Vector3(0.50, 0.68, 0.44), true, "decor", 1],
	"oval_rug": ["floor", "forge2/oval_rug", 54, 2, "", "FUR_OVAL_RUG", Vector3(1.98, 0.01, 1.17), false, "decor", 2],
	"workshop_crate": ["floor", "forge2/workshop_crate", 40, 2, "", "FUR_WORKSHOP_CRATE", Vector3(0.50, 0.49, 0.46), true, "storage", 1],
	"water_barrel_tap": ["floor", "forge2/water_barrel_tap", 48, 2, "", "FUR_WATER_BARREL_TAP", Vector3(0.53, 0.77, 0.66), true, "storage", 2],
	"reading_lamp": ["floor", "forge2/reading_lamp", 33, 1, "", "FUR_READING_LAMP", Vector3(0.28, 0.50, 0.27), true, "decor", 1],
	# Begin generated Forge catalog
	"back_bar": ["floor", "forge3/back_bar", 135, 2, "", "FUR_FORGE_BACK_BAR", Vector3(3.11000, 3.37000, 0.56000), true, "storage", 1],
	"bar_counter": ["floor", "forge3/bar_counter", 101, 2, "", "FUR_FORGE_BAR_COUNTER", Vector3(3.08000, 1.10000, 0.87200), true, "tables", 1],
	"bar_counter_end": ["floor", "forge3/bar_counter_end", 61, 2, "", "FUR_FORGE_BAR_COUNTER_END", Vector3(0.71000, 1.10000, 0.87200), true, "tables", 1],
	"barrel_v2": ["floor", "forge3/barrel_v2", 55, 2, "", "FUR_FORGE_BARREL_V2", Vector3(0.71010, 0.95120, 0.69000), true, "storage", 1],
	"chair_saloon": ["floor", "forge3/chair_saloon", 48, 2, "", "FUR_FORGE_CHAIR_SALOON", Vector3(0.48000, 1.02000, 0.47050), true, "seating", 1],
	"chandelier": ["ceiling", "forge3/chandelier", 53, 1, "", "FUR_FORGE_CHANDELIER", Vector3(1.10400, 0.91300, 1.08600), false, "decor", 1],
	"crate_v2": ["floor", "forge3/crate_v2", 52, 2, "", "FUR_FORGE_CRATE_V2", Vector3(0.72660, 0.72000, 0.70700), true, "storage", 1],
	"display_case": ["floor", "forge3/display_case", 69, 2, "", "FUR_FORGE_DISPLAY_CASE", Vector3(1.29000, 1.35000, 0.54350), true, "storage", 1],
	"lantern": ["floor", "forge3/lantern", 20, 2, "", "FUR_FORGE_LANTERN", Vector3(0.19200, 0.39400, 0.16630), false, "decor", 1],
	"piano": ["floor", "forge3/piano", 78, 2, "", "FUR_FORGE_PIANO", Vector3(1.56000, 1.44500, 0.69900), true, "decor", 1],
	"stool_bar": ["floor", "forge3/stool_bar", 43, 2, "", "FUR_FORGE_STOOL_BAR", Vector3(0.39800, 0.84700, 0.37850), true, "seating", 1],
	"stove": ["floor", "stove", 88, 2, "", "FUR_FORGE_STOVE", Vector3(0.62000, 3.20000, 0.62000), true, "decor", 1], # cast-iron pot-belly (tools/forge/families/stove.py)
	"table_round": ["floor", "forge3/table_round", 63, 2, "", "FUR_FORGE_TABLE_ROUND", Vector3(1.04000, 0.75000, 1.04000), true, "tables", 1],
	"table_square": ["floor", "forge3/table_square", 66, 2, "", "FUR_FORGE_TABLE_SQUARE", Vector3(1.10000, 0.78400, 1.10000), true, "tables", 1],
	"wall_lamp": ["wall", "forge3/wall_lamp", 20, 2, "", "FUR_FORGE_WALL_LAMP", Vector3(0.14000, 0.30050, 0.28000), false, "wall", 1],
	"wardrobe": ["floor", "forge3/wardrobe", 79, 2, "", "FUR_FORGE_WARDROBE", Vector3(1.08000, 2.06700, 0.62300), true, "storage", 1],
	"bar_counter_short": ["floor", "forge3/bar_counter_short", 74, 2, "", "FUR_FORGE_BAR_COUNTER_SHORT", Vector3(1.58000, 1.10000, 0.81000), true, "tables", 1],
	"bar_counter_curve": ["floor", "forge3/bar_counter_curve", 86, 2, "", "FUR_FORGE_BAR_COUNTER_CURVE", Vector3(2.03000, 1.10000, 1.04000), true, "tables", 1],
	"bar_counter_gate": ["floor", "forge3/bar_counter_gate", 68, 2, "", "FUR_FORGE_BAR_COUNTER_GATE", Vector3(1.25000, 1.09000, 0.78000), true, "tables", 1],
	"cash_counter": ["floor", "forge3/cash_counter", 74, 2, "", "FUR_FORGE_CASH_COUNTER", Vector3(1.28000, 1.52000, 0.70000), true, "tables", 1],
	# End generated Forge catalog
}
const CATEGORIES := ["seating", "tables", "storage", "wall", "decor"]

# Legacy fixed slots (V0.5 saves): converted to free placements on load. slot id: [kind, position, yaw]
const LEGACY_SLOTS := {
	"f1": ["floor", Vector3(5.2, 0, -2.4), PI], "f2": ["floor", Vector3(5.6, 0, -9.4), -PI / 2], "f3": ["floor", Vector3(-2.4, 0, -12.2), 0.0],
	"f4": ["floor", Vector3(-2.6, 0, -1.0), PI], "f5": ["floor", Vector3(0.4, 0, -15.4), 0.0], "f6": ["floor", Vector3(1.6, 0, -14.6), 0.0],
	"w1": ["wall", Vector3(-2.2, 2.3, -15.8), 0.0], "w2": ["wall", Vector3(5.85, 2.3, -5.5), -PI / 2], "w3": ["wall", Vector3(5.85, 2.3, -7.8), -PI / 2],
}


## Icon rendered from the real mesh (tools/render_furniture_icons.ps1); the GPT icon is only a fallback.
static func icon(id: String) -> String:
	var p := "res://assets/ui/furniture3d/%s.png" % id
	return p if ResourceLoader.exists(p) or ITEMS[id][4] == "" else "res://assets/ui/furniture/%s.png" % ITEMS[id][4]


static func category(id: String) -> String:
	return ITEMS[id][8]


static func unlock_level(id: String) -> int:
	return ITEMS[id][9]


static func is_wall(id: String) -> bool:
	return ITEMS[id][0] == "wall"


static func is_ceiling(id: String) -> bool:
	return ITEMS[id][0] == "ceiling"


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
