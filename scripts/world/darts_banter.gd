class_name DartsBanter
extends RefCounted
## Lefty's mouth at the dart lane (owner lot 3: cheers, groans, taunts, varied lines, gestures). Pure selection:
## `classify` turns a dart into an event, `speaks` decides whether Lefty bothers (not on every dart), `line`
## picks a strings.csv key (LEFTY_<EVENT>_<n>) without repeating itself, `pose` the gesture that goes with it.

## Lines per event in strings.csv (LEFTY_<EVENT>_1..n).
const LINES := {"greet": 3, "greet_revenge": 2, "greet_champ": 2, "you_great": 4, "you_good": 3, "you_meh": 3, "you_miss": 4,
	"me_great": 3, "me_miss": 3, "taunt": 3, "win": 3, "lose": 3, "draw": 2, "streak": 2}
## Chance Lefty says something on each event (greetings and leg results always).
const CHANCE := {"you_great": 0.9, "you_good": 0.35, "you_meh": 0.3, "you_miss": 0.8, "me_great": 0.8, "me_miss": 0.9, "taunt": 1.0}


## "you_*" for the owner's darts, "me_*" for Lefty's own: great = treble 20-ish, bull or 40+; miss = off the board.
static func classify(who: String, points: int) -> String:
	if who == "you":
		if points <= 0:
			return "you_miss"
		if points >= 40:
			return "you_great"
		return "you_good" if points >= 15 else "you_meh"
	if points >= 40:
		return "me_great"
	return "me_miss" if points < 10 else ""


static func speaks(event: String, rng: RandomNumberGenerator) -> bool:
	if event == "":
		return false
	return rng.randf() < float(CHANCE.get(event, 1.0))


## The greeting depends on what Lefty remembers (Game story flags set at the end of a leg).
static func greet_event(beaten_before: bool, streak: int) -> String:
	if streak >= 2:
		return "greet_champ"
	return "greet_revenge" if beaten_before else "greet"


## End of a leg: "win"/"lose" from Lefty's side; "streak" when the owner keeps beating him.
static func leg_event(you_total: int, lefty_total: int, your_streak: int) -> String:
	if you_total == lefty_total:
		return "draw"
	if you_total > lefty_total:
		return "streak" if your_streak >= 2 else "lose"
	return "win"


static func pose(event: String) -> CharacterVisual.Pose:
	match event:
		"you_great", "me_miss", "lose", "streak":
			return CharacterVisual.Pose.ANGRY
		"you_miss", "win", "greet_revenge":
			return CharacterVisual.Pose.LAUGH
		"me_great":
			return CharacterVisual.Pose.CHEER
	return CharacterVisual.Pose.TALK


static func line(event: String, gate: SituationGate, rng: RandomNumberGenerator) -> String:
	return gate.line("LEFTY_" + event.to_upper(), int(LINES.get(event, 1)), rng)
