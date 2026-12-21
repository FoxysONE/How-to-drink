class_name CardDuel
extends RefCounted
## Twenty-One against one of the card room regulars (owner lot 3: card games WITHOUT betting). No chips, no
## stakes: first to win WINS_NEEDED hands takes the match, and the house remembers who beat whom (Game story
## flags cards_beat_<id> / cards_lost_<id>) for the regulars' lines and the challenge slate.
## The owner draws (hit) or holds (stand); the regular then draws to his own nerve (REGULARS.stand): Penny is
## timid, Jack plays it by the book, Old Abe pushes his luck. Pure logic, no scene (tests/test_lot34.gd).
## Cards are the V8 deck ids "<suit>_<rank>" (assets/ui/cards/<id>.png).

const SUITS := ["clubs", "spades", "hearts", "diamonds"]
const RANKS := ["a", "2", "3", "4", "5", "6", "7", "8", "9", "10", "j", "q", "k"]
const TARGET := 21
const WINS_NEEDED := 2
## The regulars around the green felt (SaloonCellar seats 1, 2, 4): look, seat, nerve, name key.
const REGULARS := {
	"jack": {"name": "CARDS_JACK", "arch": "outlaw", "seed": 731, "seat": 1, "stand": 17, "pose": CharacterVisual.Pose.SIT},
	"penny": {"name": "CARDS_PENNY", "arch": "banker", "seed": 1871, "seat": 2, "stand": 15, "pose": CharacterVisual.Pose.SIT_DRINK},
	"abe": {"name": "CARDS_ABE", "arch": "cowboy", "seed": 77, "seat": 4, "stand": 19, "pose": CharacterVisual.Pose.SIT},
	## Mr. Brimstone plays for his pact at the bar (StoryDirector.pact_cards), never in the card room (not in ORDER).
	"brimstone": {"name": "BRIMSTONE_NAME", "arch": "", "seed": 666, "seat": -1, "stand": 18, "pose": CharacterVisual.Pose.STAND},
}
const ORDER := ["jack", "penny", "abe"]
const STREAK_GOAL := 3

var rival := ""
var deck: Array[String] = []
var you: Array[String] = []
var them: Array[String] = []
var wins_you := 0
var wins_them := 0
var phase := "idle" ## you | hand_over | match_over
var last := ""      ## result of the last hand: win | lose | push | bust | their_bust
var rng := RandomNumberGenerator.new()


static func rank_of(card: String) -> String:
	return card.get_slice("_", 1)


static func card_value(card: String) -> int:
	var r := rank_of(card)
	if r == "a":
		return 11
	if r in ["j", "q", "k"]:
		return 10
	return int(r)


## Best total of a hand: aces count 11 unless that busts, then 1.
static func hand_value(hand: Array) -> int:
	var total := 0
	var aces := 0
	for c: String in hand:
		total += card_value(c)
		if rank_of(c) == "a":
			aces += 1
	while total > TARGET and aces > 0:
		total -= 10
		aces -= 1
	return total


func start(rival_id: String, seed_value := -1) -> void:
	rival = rival_id
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	wins_you = 0
	wins_them = 0
	deal()


func _shuffle() -> void:
	deck.clear()
	for s: String in SUITS:
		for r: String in RANKS:
			deck.append("%s_%s" % [s, r])
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var t := deck[i]
		deck[i] = deck[j]
		deck[j] = t


func draw() -> String:
	if deck.size() < 8:
		_shuffle()
	return deck.pop_back()


## A new hand: two cards each (the regular's second one face down until he plays).
func deal() -> void:
	if phase == "match_over":
		return
	if deck.size() < 15:
		_shuffle()
	you = [draw(), draw()]
	them = [draw(), draw()]
	phase = "you"
	last = ""


func hit() -> String:
	if phase != "you":
		return ""
	var c := draw()
	you.append(c)
	if hand_value(you) > TARGET:
		_end_hand("bust")
	return c


## The owner holds: the regular draws to his nerve, then the hand is settled.
func stand() -> void:
	if phase != "you":
		return
	var nerve := int(REGULARS.get(rival, {}).get("stand", 17))
	while hand_value(them) < nerve:
		them.append(draw())
	var a := hand_value(you)
	var b := hand_value(them)
	if b > TARGET:
		_end_hand("their_bust")
	elif a > b:
		_end_hand("win")
	elif a < b:
		_end_hand("lose")
	else:
		_end_hand("push")


func _end_hand(result: String) -> void:
	last = result
	if result in ["win", "their_bust"]:
		wins_you += 1
	elif result in ["lose", "bust"]:
		wins_them += 1
	phase = "match_over" if wins_you >= WINS_NEEDED or wins_them >= WINS_NEEDED else "hand_over"


func you_won_match() -> bool:
	return phase == "match_over" and wins_you >= WINS_NEEDED


## The house challenges (shown on the card room slate): beat each regular, then a streak, then all three.
static func challenges() -> Array:
	var out := []
	for id: String in ORDER:
		out.append({"key": "CARDS_CH_BEAT", "arg": REGULARS[id].name, "done": Game.story_flag("cards_beat_" + id)})
	out.append({"key": "CARDS_CH_STREAK", "arg": str(STREAK_GOAL), "done": Game.story_flag("cards_streak")})
	return out


## What a regular remembers of the owner at the table: "new", "beaten" (the owner beat him), "won" (he beat the owner).
static func memory_of(id: String) -> String:
	if Game.story_flag("cards_beat_" + id):
		return "beaten"
	return "won" if Game.story_flag("cards_lost_" + id) else "new"
