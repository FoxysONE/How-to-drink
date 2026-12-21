class_name Residents
## The persistent townsfolk. Every resident has a fixed identity (name, archetype, look seed), a job
## in one enterable building (kind) with working hours, a home gate, a personality and a routine
## driven by TownSim. `friendship` (0..1) is kept in the save through Game.
##
## shift: [start, end) in town hours; "" job = no job. arrives: first day in town (Story.ROSALIE_DAY).
## post: building kind she stands outside of
## while working (no building of her own). home: "west" | "east" | "hotel".
## sociable: 0..1 chance to stop and chat; drinker: spends the evening in the saloon; prefs: favourite
## drink ids (Catalog) used when they order.

const ROSTER := [
	{"id": "amos", "name": "Amos Calloway", "arch": "sheriff", "job": "sheriff", "shift": [7.0, 20.0], "home": "east", "sociable": 0.6, "drinker": false, "prefs": ["sarsaparilla"], "seed": 11},
	{"id": "ezra", "name": "Ezra Pennington", "arch": "banker", "job": "bank", "shift": [9.0, 18.0], "home": "west", "sociable": 0.3, "drinker": true, "prefs": ["golden_dust"], "seed": 12},
	{"id": "silas", "name": "Silas Whitcombe", "arch": "barber", "job": "barber", "shift": [9.0, 20.0], "home": "east", "sociable": 0.9, "drinker": true, "prefs": ["sarsaparilla"], "seed": 13},
	{"id": "hattie", "name": "Hattie Moss", "arch": "shopkeeper", "job": "general_store", "shift": [8.0, 20.0], "home": "west", "sociable": 0.7, "drinker": false, "prefs": ["cactus_fizz"], "seed": 14},
	{"id": "wendell", "name": "Wendell Fox", "arch": "postal_clerk", "job": "post_office", "shift": [8.0, 18.0], "home": "east", "sociable": 0.5, "drinker": false, "prefs": ["cactus_fizz"], "seed": 15},
	{"id": "cornelius", "name": "Cornelius Graves", "arch": "undertaker", "job": "undertaker", "shift": [10.0, 19.0], "home": "west", "sociable": 0.2, "drinker": true, "prefs": ["golden_dust"], "seed": 16},
	{"id": "mabel", "name": "Mabel Hargrove", "arch": "hotelier", "job": "hotel", "shift": [6.0, 22.0], "home": "hotel", "sociable": 0.8, "drinker": false, "prefs": ["cactus_fizz"], "seed": 17},
	{"id": "jasper", "name": "Jasper Doyle", "arch": "station_clerk", "job": "station", "shift": [6.0, 23.0], "home": "west", "sociable": 0.4, "drinker": false, "prefs": ["sarsaparilla"], "seed": 18},
	{"id": "tobias", "name": "Tobias Reed", "arch": "farmer", "job": "stable", "shift": [6.0, 21.0], "home": "east", "sociable": 0.5, "drinker": true, "prefs": ["sarsaparilla"], "seed": 19},
	{"id": "hank", "name": "Hank Rourke", "arch": "cowboy", "job": "ranch_stable", "shift": [6.0, 20.0], "home": "west", "sociable": 0.5, "drinker": true, "prefs": ["sarsaparilla"], "seed": 28},
	{"id": "ambrose", "name": "Reverend Ambrose Hale", "arch": "preacher", "job": "church", "shift": [7.0, 19.0], "home": "west", "sociable": 0.7, "drinker": false, "prefs": ["cactus_fizz"], "seed": 20},
	{"id": "adaeze", "name": "Sister Adaeze", "arch": "iduna_sister", "job": "iduna", "post": "church", "shift": [8.0, 18.0], "home": "east", "sociable": 0.4, "drinker": false, "prefs": ["cactus_fizz"], "seed": 29},
	{"id": "lucas", "name": "Lucas Brandt", "arch": "merchant", "job": "offices", "shift": [9.0, 18.0], "home": "east", "sociable": 0.5, "drinker": true, "prefs": ["golden_dust"], "seed": 21},
	{"id": "rosalie", "name": "Rosalie Vance", "arch": "musician", "job": "", "shift": [0.0, 0.0], "arrives": 4, "home": "hotel", "sociable": 0.9, "drinker": true, "prefs": ["cactus_fizz"], "seed": 22},
	{"id": "gus", "name": "Old Gus", "arch": "miner", "job": "", "shift": [0.0, 0.0], "home": "west", "sociable": 0.6, "drinker": true, "prefs": ["sarsaparilla"], "seed": 23},
	{"id": "clem", "name": "Clem Dawson", "arch": "farmer", "job": "", "shift": [0.0, 0.0], "home": "east", "sociable": 0.5, "drinker": true, "prefs": ["sarsaparilla"], "seed": 24},
	{"id": "billy", "name": "Billy Ray Tate", "arch": "cowboy", "job": "", "shift": [0.0, 0.0], "home": "west", "sociable": 0.8, "drinker": true, "prefs": ["cactus_fizz"], "seed": 25},
	{"id": "nora", "name": "Nora Quill", "arch": "commoner", "job": "", "shift": [0.0, 0.0], "home": "east", "sociable": 0.9, "drinker": false, "prefs": ["cactus_fizz"], "seed": 26},
	{"id": "pip", "name": "Pip Marlowe", "arch": "commoner", "job": "", "shift": [0.0, 0.0], "home": "west", "sociable": 0.7, "drinker": false, "prefs": ["sarsaparilla"], "seed": 27},
]


## Not men, for Iduna's recruitment (Game.iduna_recruit).
const WOMEN := ["hattie", "mabel", "rosalie", "nora", "adaeze"]


## Who knows whom (V0.8): friends seek each other out in the street and have their own exchanges
## (strings REL_<a>_<b>_<n>_A / _B, 2 per pair); rivals bicker.
const RELATIONS := [
	["amos", "billy", "rival"], ["silas", "gus", "friend"], ["hattie", "wendell", "friend"],
	["ezra", "lucas", "rival"], ["cornelius", "ambrose", "friend"], ["mabel", "rosalie", "friend"],
	["tobias", "clem", "friend"], ["hank", "tobias", "friend"], ["nora", "pip", "friend"],
]


## [kind, ordered pair key] or [] when the two do not know each other.
static func relation(a: String, b: String) -> Array:
	for r: Array in RELATIONS:
		if (r[0] == a and r[1] == b) or (r[0] == b and r[1] == a):
			return [r[2], "%s_%s" % [r[0], r[1]], r[0] == a]
	return []


static func get_data(id: String) -> Dictionary:
	for r: Dictionary in ROSTER:
		if r.id == id:
			return r
	return {}


## The resident who works in a building kind ({} if nobody).
static func keeper_of(kind: String) -> Dictionary:
	for r: Dictionary in ROSTER:
		if r.job == kind:
			return r
	return {}
