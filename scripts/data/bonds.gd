class_name Bonds
## The regulars' own stories: three chapters each, told when the friendship is warm enough (a talk a day warms it),
## one a day at most. The last chapter asks the owner something: answer A pays, answer B is good for the name of the
## house. State: Game.bonds. Strings: BOND_<ID>_<chapter>_1 / _2, BOND_<ID>_A / _B (answers), _A_END / _B_END.

const CHAPTERS := 3
const WARMTH := [0.2, 0.5, 0.8]
const REWARD := 60
const REPUTATION := 0.15
const STORIES := ["gus", "clem", "billy", "nora", "pip", "cornelius"]


static func key(id: String, what: String) -> String:
	return "BOND_%s_%s" % [id.to_upper(), what]


## The chapter about to be told (1..CHAPTERS).
static func chapter(id: String) -> int:
	return int(Game.bonds.get(id, {}).get("step", 0)) + 1


## Adds the story to a resident's talk choices when the next chapter is ready (GameUI.open_dialogue).
static func add_option(t: TalkView, id: String, opts: Array) -> void:
	if not Game.bond_ready(id):
		return
	var label := TranslationServer.translate("DLG_BOND_%d" % chapter(id))
	opts.push_front({"text": label, "call": func() -> void: tell(t, id, label)})


static func tell(t: TalkView, id: String, label: String) -> void:
	var n := chapter(id)
	var texts := [_t(key(id, "%d_1" % n)), _t(key(id, "%d_2" % n))]
	t.lines(texts)
	if n < CHAPTERS:
		Game.bond_advance(id)
		t.drop_choice(label)
		return
	var opts := []
	for a: String in ["A", "B"]:
		opts.append({"text": _t(key(id, a)), "call": func() -> void:
			Game.bond_advance(id, a)
			Game.notify(_t("NOTE_BOND_A") % REWARD if a == "A" else _t("NOTE_BOND_B"))
			t.say(_t(key(id, a + "_END")))
			t.set_choices([{"text": _t("DLG_BYE"), "call": t.ui.close_modal, "tone": "ghost"}])})
	t.set_choices(opts)


static func _t(k: String) -> String:
	return TranslationServer.translate(k)
