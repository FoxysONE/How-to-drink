class_name Inspection
extends RefCounted
## The day-5 hygiene inspection reads the real saloon (owner LOT 1): dirty tables, dirty mugs still carried,
## broken tables, the floor stains (Game.stains) and whatever lies on the floor (ThrownItem, group "litter").
## Story.inspection_report scores it; StoryDirector runs the visit. The player gets hints: the inspector's tag
## names the worst item, talking to him reads his checklist (TalkView), and the broom makes stains glint (Stains).

const ISSUE_KEYS := ["tables", "mugs", "broken", "floor", "litter"]


## The saloon as the inspector sees it now (Story.INSPECT_COST keys).
static func state(world: SaloonWorld) -> Dictionary:
	var tables: Array = world.tables
	var carrying: bool = (is_instance_valid(world.player) and world.player.held == "dirty_mugs") \
		or (world.staff_root != null and world.staff_root.get_children().any(func(n: Node) -> bool: return n is Staff and n.carry == "dirty_mugs"))
	var litter := 0
	var glasses := {} # unswept shards count once per broken glass (where it broke)
	for n: Node in world.get_tree().get_nodes_in_group(Stains.SHARDS_GROUP):
		if n is Node3D and not n.is_queued_for_deletion() and Stains.inside((n as Node3D).global_position):
			glasses[n.get_meta("stain_at", Vector3.ZERO)] = true
	litter += glasses.size()
	for n: Node in world.get_tree().get_nodes_in_group("litter"):
		if n is Node3D and n.is_inside_tree() and not n.is_queued_for_deletion() and Stains.inside((n as Node3D).global_position):
			litter += 1
	return {"tables": tables.filter(func(t: SaloonTable) -> bool: return t.dirty).size(),
		"mugs": 1 if carrying else 0,
		"broken": tables.filter(func(t: SaloonTable) -> bool: return t.broken).size(),
		"floor": snappedf(Stains.total_dirt(Game.stains), 0.01),
		"litter": litter}


static func report(world: SaloonWorld) -> Dictionary:
	return Story.inspection_report(state(world))


## One line for an issue [key, amount, lost]: "Dirty tables: 2".
static func issue_text(issue: Array) -> String:
	var k := String(issue[0])
	var n := ceili(float(issue[1]))
	return TranslationServer.translate("INSPECT_ISSUE_" + k.to_upper()) % n if k in ["tables", "broken", "litter"] \
		else TranslationServer.translate("INSPECT_ISSUE_" + k.to_upper())


## His checklist, plain ASCII: "[ ] Dirty tables: 2  (-50)" for what is wrong, "[x] Floor swept" for the rest.
static func checklist(rep: Dictionary) -> String:
	var bad := {}
	for i: Array in rep.issues:
		bad[String(i[0])] = i
	var out := PackedStringArray()
	for k: String in ISSUE_KEYS:
		if bad.has(k):
			out.append("[ ] %s  (-%d)" % [issue_text(bad[k]), int(bad[k][2])])
		else:
			out.append("[x] " + TranslationServer.translate("INSPECT_OK_" + k.to_upper()))
	return "\n".join(out)


## The tag over his head: the countdown, and the worst thing he is staring at.
static func tag_text(seconds: int, rep: Dictionary) -> String:
	var t := TranslationServer.translate("INSPECT_TAG") % seconds
	if not rep.issues.is_empty():
		t += "\n" + TranslationServer.translate("INSPECT_WORST") % issue_text(rep.issues[0])
	return t


## The inspector's interact zone: talking to him reads his checklist and the score he needs.
static func attach_talk(director: StoryDirector, inspector: Node3D) -> void:
	var it := Interactable.make(Vector3(1.0, 1.8, 1.0), Vector3(0, 0.9, 0))
	it.name = "InspectorTalk"
	it.collision_layer = 8 # interact-only
	it.prompt_fn = func(_p: Node) -> String:
		return TranslationServer.translate("PROMPT_INSPECTOR") if director.inspect_left >= 0.0 else ""
	it.interacted.connect(func(_p: Node) -> void: open_talk(director))
	inspector.add_child(it)


static func open_talk(director: StoryDirector) -> TalkView:
	var w := director.world
	if w == null or w.ui == null or not is_instance_valid(director.inspector):
		return null
	var rep := report(w)
	var t := TalkView.reuse(w.ui, director.inspector, TranslationServer.translate("INSPECTOR_NAME"),
		TranslationServer.translate("INSPECTOR_ROLE"), "dialogue", UITheme.BRICK)
	var line := "INSPECT_TALK_OK" if rep.passed else "INSPECT_TALK_BAD"
	t.say(TranslationServer.translate(line) % [int(rep.score), Story.INSPECT_PASS], UITheme.CREAM, checklist(rep))
	t.set_choices([{"text": TranslationServer.translate("DLG_BYE"), "call": w.ui.close_modal, "tone": "ghost"}])
	var tag := director._tag
	if is_instance_valid(tag) and not t.tree_exited.is_connected(_show_tag.bind(tag)): # his countdown tag would fill the close-up
		tag.visible = false
		t.tree_exited.connect(_show_tag.bind(tag))
	return t


static func _show_tag(tag: Label3D) -> void:
	if is_instance_valid(tag):
		tag.visible = true
