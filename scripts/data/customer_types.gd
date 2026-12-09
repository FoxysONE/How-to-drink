class_name CustomerTypes
## Customer archetypes. patience/tip are multipliers; min_rep gates arrivals.

const TYPES := {
	"traveler": {"name": "CUST_TRAVELER", "weight": 3.0, "patience": 1.0, "speed": 1.5, "tip": 1.0, "hat": "Hat"},
	"cowboy": {"name": "CUST_COWBOY", "weight": 3.0, "patience": 0.9, "speed": 1.7, "tip": 1.1, "hat": "Hat"},
	"merchant": {"name": "CUST_MERCHANT", "weight": 2.0, "patience": 1.1, "speed": 1.3, "tip": 1.4, "hat": "HatBowler",
		"look": {"vest": Color("4f6178"), "hat": Color("2b2724")}},
	"regular": {"name": "CUST_REGULAR", "weight": 2.0, "patience": 1.5, "speed": 1.4, "tip": 1.2, "hat": "Hat", "min_rep": 1.5},
	"vip": {"name": "CUST_VIP", "weight": 0.7, "patience": 0.8, "speed": 1.3, "tip": 3.0, "hat": "HatBowler", "min_rep": 2.5,
		"drink": "golden_dust", "look": {"vest": Color("e0b54a"), "shirt": Color("f4f1ea"), "hat": Color("2b2724")}},
	"impatient": {"name": "CUST_IMPATIENT", "weight": 1.5, "patience": 0.5, "speed": 2.1, "tip": 1.3, "hat": "Hat"},
	"troublemaker": {"name": "CUST_TROUBLE", "weight": 0.8, "patience": 0.8, "speed": 1.8, "tip": 1.0, "hat": "Hat",
		"trouble": true, "look": {"shirt": Color("2b2724"), "vest": Color("a4452c"), "hat": Color("2b2724")}},
	"mysterious": {"name": "CUST_MYSTERY", "weight": 0.4, "patience": 2.0, "speed": 1.1, "tip": 2.0, "hat": "Hat", "min_rep": 2.0,
		"look": {"shirt": Color("2b2724"), "vest": Color("2b2724"), "pants": Color("2b2724"), "hat": Color("2b2724")}},
}


static func pick(rng: RandomNumberGenerator, reputation: float) -> String:
	var pool := []
	var total := 0.0
	for id: String in TYPES:
		var t: Dictionary = TYPES[id]
		if reputation >= t.get("min_rep", 0.0) and id != "troublemaker":
			pool.append(id)
			total += t.weight
	var r := rng.randf() * total
	for id: String in pool:
		r -= TYPES[id].weight
		if r <= 0.0:
			return id
	return "traveler"
