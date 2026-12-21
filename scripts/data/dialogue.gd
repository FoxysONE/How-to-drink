class_name Dialogue
## Context-aware lines for the residents (local, data-driven, no API). A resident greets the player with
## a reaction to what is going on (level, money, night, comfort, a visitor train, a long friendship)
## and keeps its personal lines: DLG_<ID>_1..3 plus DLG_<ID>_F once the friendship is warm.

const FRIEND_AT := 0.5

## Localisation key of the opening line.
static func greeting(d: Dictionary) -> String:
	var id := String(d.id).to_upper()
	if id == "NORA" and int(Game.story.tonic) in [Story.Tonic.SYMPTOMS, Story.Tonic.DILEMMA]:
		return "DLG_NORA_TONIC" # the town gossip points at the doctor (GDD 4.5 step 1)
	var pool: Array[String] = []
	if Game.level() >= 5:
		pool.append("CTX_LEVEL_%d" % (1 + (hash(id) + Game.day) % 2))
	if Game.money >= 400:
		pool.append("CTX_RICH_%d" % (1 + (hash(id) + Game.day) % 2))
	if Game.period_of(Game.hour()) in ["night", "dusk"]:
		pool.append("CTX_NIGHT_%d" % (1 + (hash(id) + Game.day) % 2))
	if Game.comfort() >= 8:
		pool.append("CTX_COZY_1")
	if friendship_of(d) >= FRIEND_AT:
		pool.append("DLG_%s_F" % id)
	if pool.is_empty() or (hash(id) + Game.day) % 3 == 0: # not every visit is a comment on the player
		return "DLG_%s_1" % id
	return pool[(hash(id) + Game.day) % pool.size()]


static func friendship_of(d: Dictionary) -> float:
	return float(Game.friendship.get(d.id, 0.0))


## Chat button cycle: the 3 personal lines, then the friend line when it is unlocked.
static func chat_keys(d: Dictionary) -> Array[String]:
	var id := String(d.id).to_upper()
	var keys: Array[String] = ["DLG_%s_1" % id, "DLG_%s_2" % id, "DLG_%s_3" % id]
	if friendship_of(d) >= FRIEND_AT:
		keys.append("DLG_%s_F" % id)
	return keys
