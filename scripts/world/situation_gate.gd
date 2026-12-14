class_name SituationGate
extends RefCounted
## Keeps spontaneous situations rare and varied (owner lot 4: "no constantly firing scripted situations"):
## each kind has a weight, its own cooldown and a per-day cap, plus a global gap between any two situations.
## `pick` draws a weighted kind among those allowed right now; `fire` books it. Line keys go through `line`,
## which avoids the last few lines said from the same pool. Pure logic (no scene): tests/test_lot34.gd.

var rules := {}       ## kind -> {weight, cooldown, cap}
var last := {}        ## kind -> time (s) it last fired
var today := {}       ## kind -> times fired today
var global_gap := 20.0 ## seconds between any two situations
var _last_any := -1.0e9
var _recent := {}     ## line prefix -> [last indices]


func add(kind: String, weight: float, cooldown: float, cap: int) -> void:
	rules[kind] = {"weight": weight, "cooldown": cooldown, "cap": cap}


## True when `kind` may fire at `now` (seconds): off cooldown, under today's cap, past the global gap.
func allowed(kind: String, now: float, ignore_gap := false) -> bool:
	if not rules.has(kind):
		return false
	var r: Dictionary = rules[kind]
	if int(today.get(kind, 0)) >= int(r.cap):
		return false
	if now - float(last.get(kind, -1.0e9)) < float(r.cooldown):
		return false
	return ignore_gap or now - _last_any >= global_gap


## A weighted draw among `candidates` (kinds whose situation is possible right now) that are allowed; "" if none.
func pick(now: float, candidates: Array, rng: RandomNumberGenerator) -> String:
	var pool: Array[String] = []
	var total := 0.0
	for k: String in candidates:
		if allowed(k, now):
			pool.append(k)
			total += float(rules[k].weight)
	if pool.is_empty() or total <= 0.0:
		return ""
	var roll := rng.randf() * total
	for k in pool:
		roll -= float(rules[k].weight)
		if roll <= 0.0:
			return k
	return pool[-1]


func fire(kind: String, now: float, counts_for_gap := true) -> void:
	last[kind] = now
	today[kind] = int(today.get(kind, 0)) + 1
	if counts_for_gap:
		_last_any = now


func new_day() -> void:
	today.clear()


## A line key "<prefix>_<n>" (n in 1..count) that is not one of the last few said from this pool.
func line(prefix: String, count: int, rng: RandomNumberGenerator) -> String:
	var recent: Array = _recent.get(prefix, [])
	var options: Array[int] = []
	for n in range(1, count + 1):
		if not recent.has(n):
			options.append(n)
	if options.is_empty():
		options.append(1 + rng.randi() % count)
	var n := options[rng.randi() % options.size()]
	recent.append(n)
	while recent.size() > mini(count - 1, 3):
		recent.pop_front()
	_recent[prefix] = recent
	return "%s_%d" % [prefix, n]
