class_name Furniture
## Decoration the player buys (general store, "Furniture" tab) and places on fixed saloon spots
## (key B inside the saloon). Spots are slots chosen away from the walking paths of the customers,
## so a layout never blocks the navigation mesh. Every placed item adds comfort, which raises
## patience and tips a little (cap +15 %).

const COMFORT_STEP := 0.01
const COMFORT_CAP := 15

# id: [slot kind, model, price, comfort, icon, name key]
const ITEMS := {
	"cactus": ["floor", "cactus", 40, 2, "cactus", "FUR_CACTUS"],
	"barrel": ["floor", "barrel_small", 30, 1, "barrel", "FUR_BARREL"],
	"candles": ["floor", "candle_stand", 45, 2, "lantern", "FUR_CANDLES"],
	"hat_rack": ["floor", "hat_rack", 55, 3, "cowboy_hat", "FUR_HATRACK"],
	"bookcase": ["floor", "bookcase", 90, 4, "crate", "FUR_BOOKCASE"],
	"rug": ["floor", "rug", 60, 3, "rope", "FUR_RUG"],
	"clock": ["wall", "wall_clock", 50, 2, "wagon_wheel", "FUR_CLOCK"],
	"mirror": ["wall", "mirror", 70, 3, "mirror", "FUR_MIRROR"],
	"longhorn": ["wall", "longhorn_mount", 80, 4, "wagon_wheel", "FUR_LONGHORN"],
	"frame": ["wall", "picture_frame", 35, 1, "mirror", "FUR_FRAME"],
}

# slot id: [kind, position, yaw]
const SLOTS := {
	"f1": ["floor", Vector3(5.2, 0, -2.4), PI], "f2": ["floor", Vector3(5.6, 0, -9.4), -PI / 2], "f3": ["floor", Vector3(-2.4, 0, -12.2), 0.0],
	"f4": ["floor", Vector3(-2.6, 0, -1.0), PI], "f5": ["floor", Vector3(0.4, 0, -15.4), 0.0], "f6": ["floor", Vector3(1.6, 0, -14.6), 0.0],
	"w1": ["wall", Vector3(-2.2, 2.3, -15.8), 0.0], "w2": ["wall", Vector3(5.85, 2.3, -5.5), -PI / 2], "w3": ["wall", Vector3(5.85, 2.3, -7.8), -PI / 2],
}


static func icon(id: String) -> String:
	return "res://assets/ui/furniture/%s.png" % ITEMS[id][4]
