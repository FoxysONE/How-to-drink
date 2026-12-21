class_name Domino
## Double-six dominoes against the house, no stakes. Pure rules (UI is Minigames.DominoGame).
## Tiles are Vector2i(a, b). Board is a chain; `ends` are the open pip values [left, right].

var hands := [[], []]            ## 0 = player, 1 = house
var boneyard: Array[Vector2i] = []
var chain: Array[Vector2i] = []  ## tiles as oriented on the board (left pip, right pip)
var turn := 0
var passes := 0                  ## consecutive passes
var winner := -1                 ## 0 player, 1 house, 2 draw
var rng := RandomNumberGenerator.new()


func setup(seed_value := 0) -> void:
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	boneyard.clear()
	for a in 7:
		for b in range(a, 7):
			boneyard.append(Vector2i(a, b))
	for i in range(boneyard.size() - 1, 0, -1): # Fisher-Yates with our own rng (reproducible in tests)
		var j := rng.randi_range(0, i)
		var t := boneyard[i]
		boneyard[i] = boneyard[j]
		boneyard[j] = t
	hands = [[], []]
	for p in 2:
		for i in 6:
			hands[p].append(boneyard.pop_back())
	chain = [boneyard.pop_back()]
	turn = 0
	passes = 0
	winner = -1


func ends() -> Vector2i:
	return Vector2i(chain[0].x, chain[chain.size() - 1].y)


## Which ends (0 = left, 1 = right) accept `tile`.
func fits(tile: Vector2i) -> Array[int]:
	var e := ends()
	var out: Array[int] = []
	if tile.x == e.x or tile.y == e.x:
		out.append(0)
	if tile.x == e.y or tile.y == e.y:
		out.append(1)
	return out


func can_play(p: int) -> bool:
	return hands[p].any(func(t: Vector2i) -> bool: return not fits(t).is_empty())


func play(p: int, tile: Vector2i, end: int) -> bool:
	if winner >= 0 or p != turn or not hands[p].has(tile) or not fits(tile).has(end):
		return false
	hands[p].erase(tile)
	var e := ends()
	if end == 0:
		chain.push_front(tile if tile.y == e.x else Vector2i(tile.y, tile.x))
	else:
		chain.push_back(tile if tile.x == e.y else Vector2i(tile.y, tile.x))
	passes = 0
	_after(p)
	return true


func draw(p: int) -> bool:
	if winner >= 0 or p != turn or boneyard.is_empty() or can_play(p):
		return false
	hands[p].append(boneyard.pop_back())
	return true


func pass_turn(p: int) -> bool:
	if winner >= 0 or p != turn or can_play(p) or not boneyard.is_empty():
		return false
	passes += 1
	if passes >= 2: # blocked game: fewer pips wins
		var a := pips(0)
		var b := pips(1)
		winner = 0 if a < b else (1 if b < a else 2)
	else:
		turn = 1 - p
	return true


func pips(p: int) -> int:
	var n := 0
	for t: Vector2i in hands[p]:
		n += t.x + t.y
	return n


func _after(p: int) -> void:
	if hands[p].is_empty():
		winner = p
	else:
		turn = 1 - p


## House move: plays the heaviest legal tile, draws when stuck, passes when it cannot.
func house_step() -> void:
	if winner >= 0 or turn != 1:
		return
	var best := Vector2i(-1, -1)
	var best_end := 0
	for t: Vector2i in hands[1]:
		var f := fits(t)
		if not f.is_empty() and (best.x < 0 or t.x + t.y > best.x + best.y):
			best = t
			best_end = f[0]
	if best.x >= 0:
		play(1, best, best_end)
	elif not boneyard.is_empty():
		draw(1)
	else:
		pass_turn(1)


## 0..100: a win scores 60 plus the pips left in the house hand (max 100); a draw 40; a loss 20.
func score() -> int:
	match winner:
		0:
			return mini(100, 60 + pips(1) * 2)
		2:
			return 40
	return 20
