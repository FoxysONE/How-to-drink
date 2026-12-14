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
