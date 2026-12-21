class_name CreditsPanel
extends Control
## The credits (main menu). The third-party list follows ASSET_LICENSES.md and assets/ref-models/REF_MODELS.md:
## change both together. Names are proper nouns, so only the headings and notes go through tr().

signal closed

const SECTIONS := [
	["CREDITS_GAME", ["FoxysONE"]],
	["CREDITS_MODELS", ["arielalves - Wild West Town Low Poly", "gallacs - Low Poly Western", "jsabbott - Old West Fort Asset Pack",
		"marishka1611 - Low Poly Water Tower, Broken Wooden Fence", "Edwin3D - Low Poly Farm V2", "pangolinbc - Low Poly Chicken, Duckling"]],
	["CREDITS_SOUNDS", ["pearcewilsonking - Lonely Cowboy (Freesound 237789)", "rodeoclash - Cowboy Spy Loop (Freesound 401192)",
		"code_box - Desert Snake (Freesound 651670)", "paulorrdotcom - Best Shot (Freesound 690307)",
		"nioczkus - Police 357 Pistol Unholster (Freesound 415304)", "soundandmelodies - Boots on wood stairs (Freesound 852321)",
		"ZapSplat - Lasso (zapsplat.com)"]],
	["CREDITS_FONTS", ["Rye - Sorkin Type Co (SIL OFL 1.1)", "Bitter - The Bitter Project Authors (SIL OFL 1.1)", "Source Sans 3 - Adobe (SIL OFL 1.1)"]],
	["CREDITS_ENGINE", ["Godot Engine - Juan Linietsky, Ariel Manzur and contributors (MIT)", "Blender Foundation - Blender"]],
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()
	var shade := ColorRect.new()
	shade.color = Color(UITheme.INK, 0.6)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := UITheme.centered_panel(self, 820)
	box.add_child(UITheme.title(tr("CREDITS_TITLE"), UITheme.FS_H2))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(760, 520)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.focus_mode = Control.FOCUS_ALL # keyboard and pad scroll it
	box.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", UITheme.SP_S)
	sc.add_child(list)
	for s: Array in SECTIONS:
		list.add_child(UITheme.overline(tr(s[0]), UITheme.GOLD))
		for line: String in s[1]:
			list.add_child(_line(line, UITheme.CREAM))
		list.add_child(HSeparator.new())
	for note: String in ["CREDITS_CC", "CREDITS_AI"]:
		list.add_child(_line(tr(note), UITheme.MUTED))
	list.add_child(UITheme.overline(tr("CREDITS_GODOT_LICENSE"), UITheme.GOLD))
	list.add_child(_line(Engine.get_license_text(), UITheme.MUTED))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	var back := UITheme.button(tr("MENU_BACK"), _back, "ghost")
	row.add_child(back)
	box.add_child(row)
	back.grab_focus.call_deferred()


func _line(text: String, color: Color) -> Label:
	var l := UITheme.label(text, UITheme.FS_SMALL, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 720
	return l


func _back() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
