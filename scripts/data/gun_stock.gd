class_name GunStock
## The gunsmith's goods (Dusty Spur's armurerie, GunsmithInterior / GunsmithShop). Bought through
## Game.buy_gun into Game.arsenal (saved): a gun is owned once, ammunition comes by the box. The best revolver
## owned draws faster in duels (`draw`), any long gun buys time against the Monday raiders (raid_bonus).
## Strings: GUN_<ID> (name) and GUN_<ID>_DESC. `model`: the item's own GLB (owner's revolver pack for the
## revolvers, tools/forge/families/gunsmith.py for the rest): the revolvers lie in the shop's glass case, every one
## is the 3D preview of the shop panel; its icon is assets/ui/items/<id>.png (tools/render_item_icons.ps1).

const KINDS := ["revolver", "long", "ammo"]
const ITEMS := {
	"schofield": {"kind": "revolver", "price": 45, "model": "weapon_schofield", "draw": 0.18},
	"double_eagle": {"kind": "revolver", "price": 55, "model": "weapon_double_eagle", "draw": 0.16},
	"model_29": {"kind": "revolver", "price": 65, "model": "weapon_model_29", "draw": 0.15},
	"redhawk": {"kind": "revolver", "price": 75, "model": "weapon_super_redhawk", "draw": 0.13},
	"judge": {"kind": "revolver", "price": 85, "model": "weapon_raging_judge", "draw": 0.12},
	"desert_eagle": {"kind": "revolver", "price": 95, "model": "weapon_desert_eagle", "draw": 0.1},
	"lever_rifle": {"kind": "long", "price": 90, "model": "gun_lever_rifle"},
	"carbine": {"kind": "long", "price": 110, "model": "gun_carbine"},
	"coach_gun": {"kind": "long", "price": 75, "model": "gun_coach_gun"},
	"ammo_pistol": {"kind": "ammo", "price": 4, "model": "ammo_pistol"},
	"ammo_rifle": {"kind": "ammo", "price": 5, "model": "ammo_rifle"},
	"ammo_shells": {"kind": "ammo", "price": 4, "model": "ammo_shells"},
}


## The duel: the fastest revolver owned draws in "draw" s (no gun of your own: the borrowed Schofield, DRAW_TIME).
static func best_revolver() -> String:
	var best := ""
	for id: String in of_kind("revolver"):
		if Game.arsenal.has(id) and (best == "" or float(ITEMS[id].draw) < float(ITEMS[best].draw)):
			best = id
	return best


static func draw_time() -> float:
	var id := best_revolver()
	return float(ITEMS[id].draw) if id != "" else Duel.DRAW_TIME


static func duel_model() -> String:
	var id := best_revolver()
	return String(ITEMS[id].model) if id != "" else Duel.PLAYER_WEAPON


## Monday raiders: a long gun on the bar makes the gang dither, extra seconds on the clock.
const RAID_LONG_GUN_BONUS := 15.0


static func raid_bonus() -> float:
	return RAID_LONG_GUN_BONUS if of_kind("long").any(func(id: String) -> bool: return Game.arsenal.has(id)) else 0.0


static func is_ammo(id: String) -> bool:
	return ITEMS.has(id) and ITEMS[id].kind == "ammo"


static func price(id: String) -> int:
	return int(ITEMS[id].price) if ITEMS.has(id) else 0


## Ids of one kind, in catalogue order.
static func of_kind(kind: String) -> Array:
	return ITEMS.keys().filter(func(id: String) -> bool: return ITEMS[id].kind == kind)


static func icon(id: String) -> String:
	return "res://assets/ui/items/%s.png" % id
