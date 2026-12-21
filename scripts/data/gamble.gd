class_name Gamble
extends RefCounted
## The cellar casino's rules (owner 2026-12-14: "je veux pouvoir TOUT parier"): real money on the dice, the
## roulette and blackjack. Every function returns what a bet gives back per dollar staked, stake included
## (0 = lost, 1 = push, 2 = even money). Pure logic, no scene (tests/test_lot34.gd). UI: GambleTable.

## European single-zero wheel, pockets in wheel order.
const WHEEL := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14,
	31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const RED := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
## Roulette bets: red, black, green (the zero), even, odd, low (1-18), high (19-36), or "n<number>" (straight up).
const ROULETTE_BETS := ["red", "black", "green", "even", "odd", "low", "high"]


static func color_of(n: int) -> String:
	if n == 0:
		return "green"
	return "red" if n in RED else "black"


static func roulette_return(bet: String, n: int) -> float:
	match bet:
		"red", "black":
			return 2.0 if color_of(n) == bet else 0.0
		"green":
			return 36.0 if n == 0 else 0.0
		"even":
			return 2.0 if n != 0 and n % 2 == 0 else 0.0
		"odd":
			return 2.0 if n % 2 == 1 else 0.0
		"low":
			return 2.0 if n >= 1 and n <= 18 else 0.0
		"high":
			return 2.0 if n >= 19 else 0.0
	if bet.begins_with("n"):
		return 36.0 if int(bet.substr(1)) == n else 0.0
	return 0.0


## Two dice each, highest total takes the pot; a tie gives the stakes back.
static func dice_return(you: int, them: int) -> float:
	if you == them:
		return 1.0
	return 2.0 if you > them else 0.0


static func is_blackjack(hand: Array) -> bool:
	return hand.size() == 2 and CardDuel.hand_value(hand) == CardDuel.TARGET


## The owner's hand against the dealer's: a natural pays 3 to 2, a win even money, a bust always loses.
static func blackjack_return(you: Array, dealer: Array) -> float:
	var a := CardDuel.hand_value(you)
	var b := CardDuel.hand_value(dealer)
	if a > CardDuel.TARGET:
		return 0.0
	if is_blackjack(you):
		return 1.0 if is_blackjack(dealer) else 2.5
	if is_blackjack(dealer):
		return 0.0
	if b > CardDuel.TARGET or a > b:
		return 2.0
	return 1.0 if a == b else 0.0


## What comes back for `stake` (rounded down: the house keeps the odd cent).
static func payout(stake: int, ret: float) -> int:
	return floori(stake * ret)


# ------------------------------------------------------------------ five-card draw against the dealer
## Hand categories, weakest first (POKER_<NAME> strings).
const POKER_HANDS := ["high", "pair", "two_pair", "three", "straight", "flush", "full_house", "four", "straight_flush"]


static func poker_rank_value(card: String) -> int:
	var r := CardDuel.rank_of(card)
	return {"a": 14, "k": 13, "q": 12, "j": 11}.get(r, int(r))


## [category index, tie-breaker ranks...]: compare two of them with poker_compare. A wheel (A-2-3-4-5) counts 5 high.
static func poker_score(hand: Array) -> Array:
	var counts := {}
	var suits := {}
	for c: String in hand:
		var v := poker_rank_value(c)
		counts[v] = int(counts.get(v, 0)) + 1
		suits[c.get_slice("_", 0)] = true
	var ranks: Array = counts.keys()
	ranks.sort_custom(func(a: int, b: int) -> bool: return counts[a] > counts[b] or (counts[a] == counts[b] and a > b))
	var flush := suits.size() == 1 and hand.size() == 5
	var high: int = ranks[0]
	var straight := counts.size() == 5 and (int(ranks.max()) - int(ranks.min()) == 4)
	if counts.size() == 5 and ranks.has(14) and ranks.has(2) and ranks.has(3) and ranks.has(4) and ranks.has(5):
		straight = true
		high = 5
	var cat := 0
	if straight and flush:
		cat = 8
	elif counts[ranks[0]] == 4:
		cat = 7
	elif counts[ranks[0]] == 3 and counts.size() == 2:
		cat = 6
	elif flush:
		cat = 5
	elif straight:
		cat = 4
	elif counts[ranks[0]] == 3:
		cat = 3
	elif counts[ranks[0]] == 2 and counts.size() == 3:
		cat = 2
	elif counts[ranks[0]] == 2:
		cat = 1
	return [cat, high] if straight else [cat] + ranks


## 1 when a beats b, -1 when b wins, 0 for a split pot.
static func poker_compare(a: Array, b: Array) -> int:
	var sa := poker_score(a)
	var sb := poker_score(b)
	for i in mini(sa.size(), sb.size()):
		if int(sa[i]) != int(sb[i]):
			return 1 if int(sa[i]) > int(sb[i]) else -1
	return 0


static func poker_return(you: Array, dealer: Array) -> float:
	return [0.0, 1.0, 2.0][poker_compare(you, dealer) + 1]


## The dealer's draw: he keeps anything made (a straight or better stands pat), otherwise every card that
## pairs, otherwise his two highest. Returns the indices he throws away.
static func dealer_discards(hand: Array) -> Array:
	if int(poker_score(hand)[0]) >= 4:
		return []
	var counts := {}
	for c: String in hand:
		counts[poker_rank_value(c)] = int(counts.get(poker_rank_value(c), 0)) + 1
	var out := []
	if counts.values().max() >= 2:
		for i in hand.size():
			if counts[poker_rank_value(hand[i])] < 2:
				out.append(i)
		return out
	var order := range(hand.size())
	order.sort_custom(func(a: int, b: int) -> bool: return poker_rank_value(hand[a]) > poker_rank_value(hand[b]))
	return order.slice(2)
