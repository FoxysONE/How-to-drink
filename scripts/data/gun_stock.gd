class_name GunStock
## The gunsmith's goods (Dusty Spur's armurerie, GunsmithInterior / GunsmithShop). Bought through
## Game.buy_gun into Game.arsenal (saved): a gun is owned once, ammunition comes by the box.
## Strings: GUN_<ID> (name) and GUN_<ID>_DESC. `model`: the piece shown in the shop's glass case
## (owner's revolver pack) or "" for the long guns standing in the racks.

const KINDS := ["revolver", "long", "ammo"]
const ITEMS := {
	"schofield": {"kind": "revolver", "price": 45, "model": "weapon_schofield"},
	"double_eagle": {"kind": "revolver", "price": 55, "model": "weapon_double_eagle"},
	"model_29": {"kind": "revolver", "price": 65, "model": "weapon_model_29"},
	"redhawk": {"kind": "revolver", "price": 75, "model": "weapon_super_redhawk"},
	"judge": {"kind": "revolver", "price": 85, "model": "weapon_raging_judge"},
	"desert_eagle": {"kind": "revolver", "price": 95, "model": "weapon_desert_eagle"},
	"lever_rifle": {"kind": "long", "price": 90, "model": ""},
	"carbine": {"kind": "long", "price": 110, "model": ""},
	"coach_gun": {"kind": "long", "price": 75, "model": ""},
	"ammo_pistol": {"kind": "ammo", "price": 4, "model": ""},
	"ammo_rifle": {"kind": "ammo", "price": 5, "model": ""},
	"ammo_shells": {"kind": "ammo", "price": 4, "model": ""},
}


static func is_ammo(id: String) -> bool:
	return ITEMS.has(id) and ITEMS[id].kind == "ammo"


static func price(id: String) -> int:
	return int(ITEMS[id].price) if ITEMS.has(id) else 0


## Ids of one kind, in catalogue order.
static func of_kind(kind: String) -> Array:
	return ITEMS.keys().filter(func(id: String) -> bool: return ITEMS[id].kind == kind)
