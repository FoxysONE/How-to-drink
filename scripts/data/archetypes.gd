class_name Archetypes
## Visual archetypes of the townsfolk and customers. `roll()` turns an archetype and a seed into a
## concrete `look` (morphology, height, parts and colours) that CharacterVisual.apply_look() builds
## from assets/models/townsfolk.glb. The same seed always gives the same person.
##
## Entries: name (tr key), portrait (assets/ui/portraits, V6 GPT pack, only where the model matches),
## morph / hair / beard / mustache / hat / acc: weighted option lists [[value, weight], ...] ("" = none),
## colours as hex lists (optional skin overrides SKIN), vest / jacket / apron / overalls / skirt / poncho: probability.

const SKIN := ["f1c9a5", "e0b08a", "c98f66", "a86b4c", "7a4a30"]
const HAIR := ["4a3426", "2b2724", "6b4226", "b88a5a", "8a8a86", "d8d4cc", "8a3a22"]
const WARM_DARK := ["4a2c1a", "6b4226", "3a2a20", "2b2724"]
const TONES := ["a4452c", "5f7a4e", "4f6178", "c8892e", "8a5a35", "6b3a52"]
const PONCHO := ["a9493a", "8a5a35", "5f7a4e", "6b3a52", "a4452c"]

const TYPES := {
	"sheriff": {"name": "ARCH_SHERIFF", "portrait": "sheriff", "height": [1.02, 1.07], "morph": [["Medium", 2], ["Large", 1]],
		"hat": [["Sheriff", 1]], "hat_col": ["6b4226", "4a2c1a"], "hair": [["Short", 1], ["Slick", 1]], "hair_col": ["8a8a86", "d8d4cc", "4a3426"],
		"mustache": [["Walrus", 3], ["Handlebar", 1]], "beard": [["", 1]],
		"shirt": ["efe3c8"], "pants": ["4a2c1a", "3a2a20"], "jacket": 0.8, "jacket_col": ["6b4226", "5a4636"], "vest": 0.3,
		"acc": ["Star", "Holster"], "acc_all": true},
	"banker": {"name": "ARCH_BANKER", "portrait": "gentleman", "height": [1.0, 1.06], "morph": [["Medium", 1], ["Slim", 1]],
		"hat": [["Top", 3], ["Bowler", 1]], "hat_col": ["2b2724", "3a2a20"], "hair": [["Slick", 1], ["Short", 1]], "hair_col": ["d8d4cc", "8a8a86"],
		"mustache": [["Thin", 1], ["", 1]], "beard": [["Full", 2], ["Goatee", 1], ["", 1]],
		"shirt": ["f4f1ea"], "pants": ["2b2724", "4f6178"], "jacket": 1.0, "jacket_col": ["3a2a30", "2b2724"], "vest": 0.7, "vest_col": ["6b3a52", "a4452c"],
		"acc": ["Bowtie", "Watch"], "acc_all": true},
	"barber": {"name": "ARCH_BARBER", "height": [0.97, 1.03], "morph": [["Slim", 1], ["Medium", 1]],
		"hat": [["", 1]], "hair": [["Slick", 2], ["Short", 1]], "hair_col": ["2b2724", "4a3426"],
		"mustache": [["Handlebar", 3], ["Thin", 1]], "beard": [["", 1]],
		"shirt": ["f4f1ea", "efe3c8"], "pants": ["2b2724", "4a2c1a"], "vest": 0.9, "vest_col": ["a4452c", "5f7a4e"], "apron": 0.8,
		"acc": ["Bowtie"], "acc_all": true},
	"shopkeeper": {"name": "ARCH_SHOPKEEPER", "portrait": "bartender", "height": [0.95, 1.02], "morph": [["Large", 2], ["Medium", 1]],
		"hat": [["Bowler", 1]], "hat_col": ["2b2724", "4a2c1a"], "hair": [["Short", 1]], "hair_col": ["2b2724", "6b4226"],
		"mustache": [["Walrus", 1], ["Handlebar", 1]], "beard": [["", 1]],
		"shirt": ["efe3c8", "f4f1ea"], "pants": ["4a2c1a", "4f6178"], "vest": 0.6, "vest_col": ["5f7a4e", "6b3a52"], "apron": 1.0,
		"acc": ["Bowtie"], "acc_all": true},
	"merchant": {"name": "ARCH_MERCHANT", "portrait": "merchant", "height": [0.95, 1.02], "morph": [["Large", 2], ["Medium", 1]],
		"hat": [["Bowler", 1]], "hat_col": ["2b2724", "4a2c1a"], "hair": [["Short", 1]], "hair_col": ["2b2724", "6b4226"],
		"mustache": [["Walrus", 1], ["Handlebar", 1]], "beard": [["", 1]],
		"shirt": ["efe3c8", "f4f1ea"], "pants": ["4f6178", "4a2c1a"], "jacket": 0.9, "jacket_col": ["4a2c1a", "3a2a30"], "vest": 0.8, "vest_col": ["5f7a4e", "6b3a52"],
		"acc": ["Bowtie"], "acc_all": true},
	"postal_clerk": {"name": "ARCH_POST_CLERK", "height": [0.96, 1.02], "morph": [["Slim", 2], ["Medium", 1]],
		"hat": [["Cap", 2], ["", 1]], "hat_col": ["4f6178", "5f7a4e"], "hair": [["Short", 1], ["Slick", 1]], "hair_col": ["4a3426", "b88a5a"],
		"mustache": [["Thin", 1], ["", 2]], "beard": [["", 1]],
		"shirt": ["efe3c8", "f4f1ea"], "pants": ["4f6178", "2b2724"], "vest": 0.5, "vest_col": ["4f6178"],
		"acc": ["Glasses", "Satchel"], "acc_all": true},
	"farmer": {"name": "ARCH_FARMER", "height": [0.98, 1.06], "morph": [["Large", 1], ["Medium", 2]],
		"hat": [["Straw", 3], ["Cap", 1]], "hat_col": ["c8892e"], "hair": [["Short", 1]], "hair_col": ["6b4226", "b88a5a", "8a8a86"],
		"mustache": [["", 2], ["Walrus", 1]], "beard": [["Chops", 1], ["", 2]],
		"shirt": ["a4452c", "efe3c8", "8fa37e"], "pants": ["4f6178"], "overalls": 0.9, "poncho": 0.1,
		"acc": []},
	"traveler": {"name": "ARCH_TRAVELER", "height": [0.94, 1.06], "morph": [["Slim", 1], ["Medium", 2], ["Large", 1]],
		"hat": [["Cowboy", 2], ["Bowler", 1], ["Cap", 1]], "hat_col": ["6b4226", "8a5a35", "5a4636"],
		"hair": [["Short", 1], ["Long", 1], ["Slick", 1]], "hair_col": HAIR,
		"mustache": [["", 3], ["Thin", 1]], "beard": [["", 3], ["Chops", 1]],
		"shirt": ["efe3c8", "8fa37e", "c8892e"], "pants": ["4f6178", "4a2c1a"], "jacket": 0.5, "jacket_col": ["5a4636", "4f6178"], "vest": 0.3,
		"acc": ["Satchel", "Scarf"], "acc_chance": 0.7, "skirt": 0.15, "poncho": 0.25},
	"cowboy": {"name": "ARCH_COWBOY", "portrait": "cowboy", "height": [1.0, 1.08], "morph": [["Slim", 1], ["Medium", 2]],
		"hat": [["Cowboy", 1]], "hat_col": ["c8892e", "b88a5a", "8a5a35"], "hair": [["Short", 2], ["Long", 1]], "hair_col": ["4a3426", "6b4226", "b88a5a"],
		"mustache": [["Thin", 1], ["Handlebar", 1], ["", 1]], "beard": [["", 2], ["Chops", 1]],
		"shirt": ["efe3c8", "c8892e"], "pants": ["4f6178", "4a2c1a"], "vest": 0.6, "vest_col": ["a4452c", "5f7a4e"],
		"acc": ["Scarf", "Holster"], "acc_all": true, "acc_col": ["a4452c"], "poncho": 0.5},
	"undertaker": {"name": "ARCH_UNDERTAKER", "height": [1.06, 1.12], "morph": [["Slim", 1]],
		"hat": [["Top", 1]], "hat_col": ["2b2724"], "hair": [["Slick", 1]], "hair_col": ["2b2724", "8a8a86"],
		"mustache": [["Thin", 1]], "beard": [["Goatee", 1], ["", 1]],
		"shirt": ["f4f1ea"], "pants": ["2b2724"], "jacket": 1.0, "jacket_col": ["2b2724"], "vest": 1.0, "vest_col": ["3a2a30"],
		"acc": ["Bowtie"], "acc_all": true, "acc_col": ["2b2724"]},
	"hotelier": {"name": "ARCH_HOTELIER", "portrait": "server", "height": [0.94, 1.0], "morph": [["Slim", 1], ["Medium", 1]],
		"hat": [["Bonnet", 2], ["", 1]], "hair": [["Bun", 1], ["Long", 1]], "hair_col": ["4a3426", "6b4226", "8a3a22"],
		"mustache": [["", 1]], "beard": [["", 1]],
		"shirt": ["efe3c8", "f4f1ea"], "pants": ["4f6178", "6b3a52", "2b2724"], "skirt": 1.0, "apron": 1.0,
		"acc": []},
	"station_clerk": {"name": "ARCH_STATION_CLERK", "height": [0.98, 1.04], "morph": [["Medium", 1], ["Slim", 1]],
		"hat": [["Cap", 1]], "hat_col": ["2b2724", "4f6178"], "hair": [["Short", 1]], "hair_col": ["4a3426", "2b2724"],
		"mustache": [["Walrus", 1], ["Thin", 1]], "beard": [["", 1]],
		"shirt": ["efe3c8"], "pants": ["2b2724", "4f6178"], "jacket": 0.9, "jacket_col": ["4f6178", "3a4a5e"], "vest": 0.0,
		"acc": ["Watch"], "acc_all": true},
	"musician": {"name": "ARCH_MUSICIAN", "portrait": "saloon_hostess", "height": [0.94, 1.0], "morph": [["Slim", 1]],
		"hat": [["", 1]], "hair": [["Long", 1]], "hair_col": ["8a3a22", "4a2c1a"],
		"mustache": [["", 1]], "beard": [["", 1]],
		"shirt": ["efe3c8", "f4f1ea"], "pants": ["a4452c", "6b3a52"], "skirt": 1.0, "vest": 0.8, "vest_col": ["a4452c", "2b2724"],
		"acc": []},
	"commoner": {"name": "ARCH_COMMONER", "height": [0.92, 1.06], "morph": [["Slim", 1], ["Medium", 2], ["Large", 1]],
		"hat": [["Cap", 1], ["Straw", 1], ["Bowler", 1], ["", 2]], "hat_col": ["6b4226", "5a4636", "c8892e"],
		"hair": [["Short", 2], ["Long", 1], ["Bun", 1], ["Slick", 1]], "hair_col": HAIR,
		"mustache": [["", 3], ["Walrus", 1], ["Thin", 1]], "beard": [["", 4], ["Goatee", 1], ["Chops", 1]],
		"shirt": ["efe3c8", "8fa37e", "c8892e", "a4452c", "4f6178"], "pants": ["4f6178", "4a2c1a", "5a4636"], "vest": 0.3, "vest_col": TONES,
		"jacket": 0.2, "jacket_col": ["5a4636", "4f6178"], "skirt": 0.3, "acc": []},
	"miner": {"name": "ARCH_MINER", "portrait": "miner", "height": [0.95, 1.02], "morph": [["Large", 2], ["Medium", 1]],
		"hat": [["Miner", 1]], "hat_col": ["8a5a35", "6b4226"], "hair": [["Short", 1]], "hair_col": ["4a3426", "6b4226", "8a8a86"],
		"mustache": [["Walrus", 1]], "beard": [["Full", 3], ["Chops", 1]],
		"shirt": ["8a5a35", "b88a5a"], "pants": ["5a4636", "4a2c1a"], "overalls": 0.8, "acc": ["Satchel"], "acc_chance": 0.5},
	"outlaw": {"name": "ARCH_OUTLAW", "portrait": "outlaw", "height": [1.0, 1.08], "morph": [["Slim", 1], ["Medium", 1]],
		"hat": [["Cowboy", 1]], "hat_col": ["3a2a30", "2b2724", "4a2c1a"], "hair": [["Short", 1], ["Long", 1]], "hair_col": ["2b2724", "4a3426"],
		"mustache": [["Thin", 1], ["", 1]], "beard": [["Chops", 1], ["", 1]],
		"shirt": ["2b2724", "5a4636"], "pants": ["2b2724", "3a2a20"], "jacket": 0.7, "jacket_col": ["3a2a30", "2b2724"], "vest": 0.5, "vest_col": ["a4452c"],
		"acc": ["Scarf", "Holster"], "acc_all": true, "acc_col": ["a4452c"], "poncho": 0.4},
	"preacher": {"name": "ARCH_PREACHER", "height": [1.0, 1.06], "morph": [["Slim", 1], ["Medium", 1]],
		"hat": [["Bowler", 1], ["", 1]], "hat_col": ["2b2724"], "hair": [["Short", 1]], "hair_col": ["d8d4cc", "8a8a86"],
		"mustache": [["", 1]], "beard": [["Chops", 1], ["Goatee", 1]],
		"shirt": ["f4f1ea"], "pants": ["2b2724"], "jacket": 1.0, "jacket_col": ["2b2724"], "vest": 0.0, "acc": ["Bowtie"], "acc_all": true, "acc_col": ["2b2724"]},
	"iduna_sister": {"name": "ARCH_IDUNA_SISTER", "height": [0.96, 1.0], "morph": [["Slim", 1]], "skin": ["4a2c1e", "5a3524"],
		"hat": [["Headband", 1]], "hat_col": ["2b2724"], "hair": [["Bun", 1]], "hair_col": ["1e1a18"],
		"mustache": [["", 1]], "beard": [["", 1]],
		"shirt": ["2b2724"], "pants": ["2b2724"], "skirt": 1.0, "acc": ["Collar"], "acc_all": true},
	"stranger": {"name": "ARCH_STRANGER", "height": [1.04, 1.1], "morph": [["Slim", 1]],
		"hat": [["Top", 1]], "hat_col": ["2b2724"], "hair": [["Long", 1]], "hair_col": ["d8d4cc", "2b2724"],
		"mustache": [["", 1]], "beard": [["Full", 1]],
		"shirt": ["2b2724"], "pants": ["2b2724"], "jacket": 1.0, "jacket_col": ["2b2724"], "vest": 0.0, "acc": ["Scarf"], "acc_all": true, "acc_col": ["6b3a52"]},
}


static func portrait_path(id: String) -> String:
	var p: String = TYPES[id].get("portrait", "")
	return "res://assets/ui/portraits/%s.png" % p if p != "" else ""


## A concrete look: {arch, morph, scale, parts: Array[String] (mesh names), colors: {material: Color}}.
static func roll(id: String, rng: RandomNumberGenerator) -> Dictionary:
	var a: Dictionary = TYPES[id]
	var morph: String = _pick(a.morph, rng)
	var skirt: bool = rng.randf() < float(a.get("skirt", 0.0))
	var parts: Array[String] = ["Head", "Jaw", "Eye_L", "Eye_R", "Lid_L", "Lid_R", "Torso_" + morph, "Nose_" + ["Round", "Long", "Big"][rng.randi() % 3]]
	for l: String in ["Arm", "Hand", "Leg", "Boot", "Foot"]:
		parts.append(l + "_L")
		parts.append(l + "_R")
	var cols := {"skin": Color(_color(a.get("skin", SKIN), rng)), "boots": Color(WARM_DARK[rng.randi() % WARM_DARK.size()]),
		"shirt": Color(_color(a.shirt, rng)), "pants": Color(_color(a.pants, rng))}
	cols.sleeve = cols.shirt
	var hair_col := Color(_color(a.hair_col, rng))
	cols.hair = hair_col
	cols.beard = hair_col
	if rng.randf() < float(a.get("jacket", 0.0)):
		parts.append("Jacket_" + morph)
		cols.jacket = Color(_color(a.get("jacket_col", ["5a4636"]), rng))
		cols.sleeve = cols.jacket
	if rng.randf() < float(a.get("vest", 0.0)):
		parts.append("Vest_" + morph)
		cols.vest = Color(_color(a.get("vest_col", TONES), rng))
	if rng.randf() < float(a.get("apron", 0.0)):
		parts.append("Apron_" + morph)
	elif rng.randf() < float(a.get("overalls", 0.0)):
		parts.append("Overalls_" + morph)
	if skirt:
		parts.append("Skirt")
	if rng.randf() < float(a.get("poncho", 0.0)):
		parts.append("Poncho")
		cols.poncho = Color(_color(PONCHO, rng))
		cols.poncho_band = Color(_color(["e2c9a0", "d8c49a", "c8892e"], rng))
	for key: String in ["hair", "beard", "mustache", "hat"]:
		var v: String = _pick(a[key], rng)
		if v != "":
			parts.append(key.capitalize() + "_" + v)
	if a.has("hat_col"):
		cols.hat = Color(_color(a.hat_col, rng))
	var acc: Array = a.get("acc", [])
	if a.get("acc_all", false):
		for n: String in acc:
			parts.append("Acc_" + n)
	elif not acc.is_empty() and rng.randf() < float(a.get("acc_chance", 0.0)):
		parts.append("Acc_" + acc[rng.randi() % acc.size()])
	if a.has("acc_col"):
		cols.accent = Color(_color(a.acc_col, rng))
	else:
		cols.accent = Color(TONES[rng.randi() % TONES.size()])
	var h: Array = a.height
	return {"arch": id, "morph": morph, "scale": rng.randf_range(h[0], h[1]), "parts": parts, "colors": cols}


static func _pick(weighted: Array, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for w: Array in weighted:
		total += w[1]
	var r := rng.randf() * total
	for w: Array in weighted:
		r -= w[1]
		if r <= 0.0:
			return w[0]
	return weighted[0][0]


static func _color(list: Array, rng: RandomNumberGenerator) -> String:
	return list[rng.randi() % list.size()]
