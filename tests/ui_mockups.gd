extends Control
## UI mockups for the screens the RAW WESTERN kit did not cover yet: town map, journal, ending, final
## confrontation. Built with the real UITheme skin, fonts and strings, over a darkened game screenshot, so
## they show what the refit will look like in engine. Output: docs/ui_figma/13..16_*.png (+ _en variants).
## Run: tools/godot/...console.exe --path . --resolution 1600x900 res://tests/ui_mockups.tscn
## Static pictures: no game state is touched (sample values are written here).

const OUT := "res://docs/ui_figma/"
const BG := "res://docs/screenshots/05_street.png"
const BG_FAIR := "res://docs/screenshots/07_street_east.png" ## a clean street (the Fair captures carry old UI)
const INK := Color("2b1d16")
const PAPER_INK := Color("3a2618")   ## text on paper
const RED := Color("994e3b")
const OLIVE := Color("686f50")
const PAPER_FAINT := Color(0.23, 0.15, 0.09, 0.55)

var _font_title: Font
var _font_head: Font
var _font_body: Font


func _ready() -> void:
	theme = UITheme.get_theme()
	_font_title = UITheme.title_font()
	_font_head = UITheme.heading_font()
	_font_body = UITheme.body_font(400)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for lang: String in ["fr", "en"]:
		TranslationServer.set_locale(lang)
		for s: Array in [["13_map", _map], ["14_journal", _journal], ["15_ending", _ending], ["16_confrontation", _confrontation]]:
			var root := _backdrop(BG_FAIR, 0.55) if s[0] == "16_confrontation" else _backdrop()
			(s[1] as Callable).call(root)
			await _save(root, "%s%s.png" % [s[0], "" if lang == "fr" else "_en"])
	get_tree().quit()


func _save(root: Control, file: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + file))
	print("MOCKUP ", file)
	root.queue_free()
	await get_tree().process_frame


# ------------------------------------------------------------------ building blocks
func _backdrop(path := BG, shade_a := 0.72) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var img := Image.load_from_file(ProjectSettings.globalize_path(path)) # docs/ is not imported
	if img:
		var bg := TextureRect.new()
		bg.texture = ImageTexture.create_from_image(img)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		root.add_child(bg)
	var shade := ColorRect.new()
	shade.color = Color(INK, shade_a)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)
	return root


func _skin(name: String, slice: int, margin := 18.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://assets/ui/skin/%s.png" % name)
	for side in 4:
		s.set_texture_margin(side, slice)
		s.set_content_margin(side, margin)
	return s


func _panel(parent: Control, skin: String, rect: Rect2, tilt := 0.0, slice := 40, margin := 22.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _skin(skin, slice, margin))
	p.position = rect.position
	p.size = rect.size
	p.custom_minimum_size = rect.size
	p.pivot_offset = rect.size / 2.0
	p.rotation_degrees = tilt
	parent.add_child(p)
	return p


func _text(t: String, font: Font, size: int, color: Color, wrap := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	if wrap > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD
		l.custom_minimum_size.x = wrap
	return l


func _at(parent: Control, c: Control, pos: Vector2, tilt := 0.0) -> Control:
	parent.add_child(c)
	c.position = pos
	c.rotation_degrees = tilt
	return c


## A small paper tag (labels, stamps) with ink text, slightly crooked.
func _tag(t: String, color := PAPER_INK, skin := "keycap", size := UITheme.FS_SMALL) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _skin(skin, 12, 8.0))
	p.add_child(_text(t.to_upper(), _font_head, size, color))
	return p


func _keybar(root: Control, items: Array) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 26)
	for it: Array in items:
		bar.add_child(UITheme.hint(it[0], tr(it[1])))
	var plate := _panel(root, "hud", Rect2(0, 0, 10, 10), 0.0, 22, 12.0)
	plate.add_child(bar)
	await_layout(plate, func() -> void: plate.position = Vector2((1600 - plate.size.x) / 2.0, 900 - plate.size.y - 18))


func await_layout(c: Control, f: Callable) -> void:
	c.resized.connect(f)
	f.call_deferred()


# ------------------------------------------------------------------ 13 map
## Sheriff's plan of Dusty Spur drawn from the real lots (Town.LOTS, design coordinates), growth sites as
## "lots for sale", the horse, the station and the rails; legend and "go to" on a plank at the right.
func _map(root: Control) -> void:
	var sheet := _panel(root, "paper", Rect2(48, 70, 1110, 760), -0.6, 20, 0.0)
	var canvas := Control.new()
	canvas.custom_minimum_size = sheet.size
	sheet.add_child(canvas)
	var area := Rect2(70, 110, 980, 610)
	var lo := Vector2(-40, -24)
	var hi := Vector2(56, 40)
	var k := minf(area.size.x / (hi.x - lo.x), area.size.y / (hi.y - lo.y))
	var to := func(p: Vector2) -> Vector2: return area.position + (p - lo) * k
	canvas.draw.connect(func() -> void:
		# street, rails, river of sand: the town's skeleton
		var st0: Vector2 = to.call(Vector2(-36, 3.5))
		var st1: Vector2 = to.call(Vector2(54, 12.5))
		canvas.draw_rect(Rect2(st0, st1 - st0), Color("c9ad7f"))
		var ry: float = (to.call(Vector2(0, 37)) as Vector2).y
		canvas.draw_dashed_line(Vector2(area.position.x - 20, ry), Vector2(area.end.x + 20, ry), INK, 4.0, 16.0)
		for id: String in Town.LOTS:
			var r: Array = Town.LOTS[id][1]
			var a: Vector2 = to.call(Vector2(r[0], r[1]))
			var b: Vector2 = to.call(Vector2(r[2], r[3]))
			var col := RED if id == "saloon" else Color("8a6240")
			if id in ["pasture", "camp", "wagon"]:
				canvas.draw_rect(Rect2(a, b - a), Color(col, 0.25))
				canvas.draw_rect(Rect2(a, b - a), Color(INK, 0.5), false, 2.0)
				continue
			canvas.draw_rect(Rect2(a + Vector2(4, 4), b - a), Color(INK, 0.35)) # hard shadow
			canvas.draw_rect(Rect2(a, b - a), col)
			canvas.draw_rect(Rect2(a, b - a), INK, false, 2.5)
		for id: String in TownGrowth.SITES:
			var y := TownGrowth.yard_rect(id)
			var c: Vector2 = to.call(Vector2(TownGrowth.SITES[id][1].x, TownGrowth.SITES[id][1].z))
			var h := Vector2(y.size.x, y.size.y) * k / 1.6 / 2.0
			canvas.draw_dashed_line(c - h, c + Vector2(h.x, -h.y), PAPER_FAINT, 2.0, 6.0)
			canvas.draw_dashed_line(c + Vector2(h.x, -h.y), c + h, PAPER_FAINT, 2.0, 6.0)
			canvas.draw_dashed_line(c + h, c + Vector2(-h.x, h.y), PAPER_FAINT, 2.0, 6.0)
			canvas.draw_dashed_line(c + Vector2(-h.x, h.y), c - h, PAPER_FAINT, 2.0, 6.0)
		# compass
		var n := Vector2(area.end.x - 10, area.position.y - 40)
		canvas.draw_colored_polygon(PackedVector2Array([n + Vector2(0, -26), n + Vector2(10, 8), n + Vector2(0, 2), n + Vector2(-10, 8)]), INK)
		canvas.draw_string(_font_title, n + Vector2(-9, 34), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
		# you are here: a red X and a handwritten note
		var me: Vector2 = to.call(Vector2(-2, 8))
		canvas.draw_line(me + Vector2(-11, -11), me + Vector2(11, 11), RED, 6.0)
		canvas.draw_line(me + Vector2(11, -11), me + Vector2(-11, 11), RED, 6.0)
		# the horse at the stable rail
		var hz: Vector2 = to.call(Vector2(5, 22.6))
		canvas.draw_circle(hz, 9.0, OLIVE)
		canvas.draw_arc(hz, 9.0, 0, TAU, 20, INK, 2.0)
		)
	# names on paper tags, icons from the map set
	for id: String in Town.LOTS:
		if id in ["pasture", "camp", "wagon", "tower_north", "tower_south"]:
			continue
		var r: Array = Town.LOTS[id][1]
		var c: Vector2 = to.call(Vector2((r[0] + r[2]) / 2.0, (r[1] + r[3]) / 2.0))
		var mk: String = TownMap.MARKER.get(id, "")
		if mk != "" and ResourceLoader.exists("res://assets/ui/map/%s.png" % mk):
			var ic := TextureRect.new()
			ic.texture = load("res://assets/ui/map/%s.png" % mk)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.size = Vector2(30, 30)
			_at(canvas, ic, c - Vector2(15, 22))
		var name_key := "BLD_" + id.to_upper()
		if tr(name_key) != name_key:
			var t := _tag(tr(name_key), PAPER_INK if id != "saloon" else RED, "keycap", 11)
			var bottom: float = (to.call(Vector2(0, r[3])) as Vector2).y
			var row_shift := 26.0 if r[1] > 11.0 and r[1] < 13.0 and int((r[0] + 40.0) / 9.0) % 2 == 1 else 0.0
			canvas.add_child(t)
			t.position = Vector2(c.x - 40, bottom - 14 + row_shift)
			t.rotation_degrees = randf_range(-2.0, 2.0)
	var note := _text(tr("MOCK_MAP_HERE"), _font_body, 16, RED)
	_at(canvas, note, (to.call(Vector2(-2, 8)) as Vector2) + Vector2(18, 4), -3.0)
	var sale := _text(tr("GROWTH_SIGN_LOTS"), _font_head, 13, PAPER_FAINT)
	_at(canvas, sale, (to.call(Vector2(12, -14)) as Vector2) + Vector2(-48, 34))
	# title plank
	var plank := _panel(canvas, "card", Rect2(34, 26, 360, 98), -2.0, 20, 16.0)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	plank.add_child(tv)
	tv.add_child(_text("DUSTY SPUR", _font_title, 46, UITheme.CREAM))
	tv.add_child(_text(tr("MOCK_MAP_SUB").to_upper(), _font_head, 13, UITheme.MUTED))
	# legend / filters / go-to on a dark plank
	var leg := _panel(root, "panel", Rect2(1182, 96, 372, 640), 1.0)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	leg.add_child(lv)
	lv.add_child(_text(tr("MOCK_LEGEND"), _font_title, 30, UITheme.CREAM))
	for row: Array in [[Color("c9ad7f"), "MOCK_LEG_STREET"], [INK, "MOCK_LEG_RAIL"], [RED, "MOCK_LEG_YOU"], [OLIVE, "MOCK_LEG_HORSE"], [PAPER_FAINT, "MOCK_LEG_SALE"]]:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		var sw := ColorRect.new()
		sw.color = row[0]
		sw.custom_minimum_size = Vector2(34, 12)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(sw)
		h.add_child(UITheme.label(tr(row[1]), UITheme.FS_SMALL))
		lv.add_child(h)
	lv.add_child(HSeparator.new())
	lv.add_child(UITheme.overline(tr("MOCK_SHOW"), UITheme.GOLD))
	var chips := HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 8)
	chips.add_theme_constant_override("v_separation", 8)
	for c: Array in [["MOCK_F_OPEN", true], ["MOCK_F_FRIENDS", true], ["MOCK_F_ORDERS", false], ["MOCK_F_HOMES", false]]:
		chips.add_child(_tag(tr(c[0]), UITheme.CREAM if c[1] else PAPER_INK, "tab_on" if not c[1] else "btn_primary", 12))
	lv.add_child(chips)
	lv.add_child(HSeparator.new())
	lv.add_child(UITheme.overline(tr("MOCK_GOTO"), UITheme.GOLD))
	lv.add_child(UITheme.button("> " + tr("BLD_BANK"), func() -> void: pass, "primary"))
	lv.add_child(UITheme.button(tr("MOCK_GOTO_HORSE"), func() -> void: pass))
	lv.add_child(UITheme.muted(tr("MOCK_MAP_TIP"), UITheme.FS_CAPTION))
	_keybar(root, [["M", "MOCK_K_CLOSE"], ["E", "MOCK_K_MARK"], ["Tab", "MOCK_K_FILTER"]])


# ------------------------------------------------------------------ 14 journal
## A ledger open on a plank desk: left page = the act and its objective, signatures as stamps; right page =
## tabs (objective, evidence, townsfolk, Ezra) and Ezra's installments with paid / due stamps.
func _journal(root: Control) -> void:
	var desk := _panel(root, "panel", Rect2(110, 60, 1380, 760), 0.0)
	var c := Control.new()
	desk.add_child(c)
	var left := _panel(c, "paper", Rect2(10, 20, 640, 660), -0.8, 20, 34.0)
	var right := _panel(c, "paper", Rect2(670, 14, 650, 670), 0.6, 20, 34.0)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 12)
	left.add_child(lv)
	lv.add_child(_text(tr("MOCK_ACT") % "II", _font_head, 15, RED))
	lv.add_child(_text(tr("MOCK_ACT2_NAME"), _font_title, 40, PAPER_INK, 560))
	lv.add_child(_text(tr("MOCK_ACT2_LINE"), _font_body, 18, PAPER_FAINT, 560))
	var obj := _panel(lv, "card", Rect2(0, 0, 560, 0), -0.4, 20, 16.0)
	var ov := VBoxContainer.new()
	obj.add_child(ov)
	ov.add_child(UITheme.overline(tr("MOCK_NOW"), UITheme.GOLD))
	ov.add_child(_text(tr("MOCK_OBJ"), _font_head, 20, UITheme.CREAM, 520))
	var pb := ProgressBar.new()
	pb.value = 60
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(520, 14)
	ov.add_child(pb)
	ov.add_child(UITheme.muted(tr("MOCK_OBJ_SUB")))
	lv.add_child(_text(tr("MOCK_SIGNATURES").to_upper() + "   3 / 5", _font_head, 15, PAPER_INK))
	var sig := HFlowContainer.new()
	sig.add_theme_constant_override("h_separation", 12)
	sig.add_theme_constant_override("v_separation", 12)
	for s: Array in [["Mabel Hargrove", true], ["Amos Calloway", true], ["Doc Ellis", true], ["???", false], ["???", false]]:
		var t := _tag(s[0], UITheme.CREAM if s[1] else PAPER_FAINT, "btn_primary" if s[1] else "keycap", 14)
		t.rotation_degrees = randf_range(-4.0, 4.0)
		sig.add_child(t)
	lv.add_child(sig)
	lv.add_child(_text(tr("MOCK_JOURNAL_QUOTE"), _font_body, 17, PAPER_FAINT, 560))
	# right page
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	right.add_child(rv)
	var tabs := UITheme.tabs(["obj", "proof", "town", "ezra"], [tr("MOCK_TAB_OBJ"), tr("MOCK_TAB_PROOF"), tr("MOCK_TAB_TOWN"), tr("MOCK_TAB_EZRA")], "ezra", func(_id: String) -> void: pass)
	rv.add_child(tabs)
	rv.add_child(_text(tr("MOCK_EZRA_TITLE"), _font_title, 32, PAPER_INK))
	rv.add_child(_text(tr("MOCK_EZRA_LINE"), _font_body, 17, PAPER_FAINT, 560))
	for p: Array in [[10, 80, "paid"], [20, 200, "due"], [30, 350, "later"]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		row.add_child(_text(tr("MOCK_DAY") % p[0], _font_head, 20, PAPER_INK))
		var amt := _text("$ %d" % p[1], _font_title, 26, PAPER_INK)
		amt.custom_minimum_size.x = 130
		row.add_child(amt)
		var sp := Control.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sp)
		var stamp := _tag(tr("MOCK_PAY_" + String(p[2]).to_upper()), UITheme.CREAM if p[2] != "later" else PAPER_FAINT,
			{"paid": "btn_primary", "due": "btn_danger", "later": "keycap"}[p[2]], 15)
		stamp.rotation_degrees = -6.0 if p[2] == "paid" else 2.0
		row.add_child(stamp)
		rv.add_child(row)
		var sep := HSeparator.new()
		sep.modulate = Color(INK, 0.6)
		rv.add_child(sep)
	rv.add_child(_text(tr("MOCK_EZRA_NOTE"), _font_body, 16, RED, 560))
	_keybar(root, [["J", "MOCK_K_CLOSE"], ["Q", "MOCK_K_PREV"], ["E", "MOCK_K_NEXT"]])


# ------------------------------------------------------------------ 15 ending
## Full screen, letterboxed: the ending picture as a framed photo, the title on a plank, the epilogue on
## paper, the run's numbers as stamped tags, the 8 endings as slots (found ones filled), two buttons.
func _ending(root: Control) -> void:
	for y: float in [0.0, 900.0 - 70.0]:
		var bar := ColorRect.new()
		bar.color = INK
		bar.position = Vector2(0, y)
		bar.size = Vector2(1600, 70)
		root.add_child(bar)
	var id := "holds"
	var photo := _panel(root, "paper", Rect2(90, 120, 720, 470), -2.5, 20, 16.0)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/ui/endings/%s.jpg" % id) if ResourceLoader.exists("res://assets/ui/endings/%s.jpg" % id) else null
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.add_child(pic)
	_at(root, _tag(tr("MOCK_ENDING_N") % [8, 8], UITheme.CREAM, "btn_danger", 16), Vector2(110, 560), -4.0)
	var title := _panel(root, "card", Rect2(850, 110, 660, 150), 1.2, 20, 22.0)
	var tv := VBoxContainer.new()
	title.add_child(tv)
	tv.add_child(UITheme.overline(tr("ENDING_OVERLINE"), UITheme.GOLD))
	tv.add_child(_text(tr("ENDING_HOLDS_TITLE"), _font_title, 44, UITheme.CREAM, 600))
	var epi := _panel(root, "paper", Rect2(860, 280, 640, 210), -0.6, 20, 26.0)
	epi.add_child(_text(tr("ENDING_HOLDS_TEXT"), _font_body, 19, PAPER_INK, 580))
	var stats := HFlowContainer.new()
	stats.add_theme_constant_override("h_separation", 10)
	stats.add_theme_constant_override("v_separation", 10)
	stats.position = Vector2(860, 512)
	stats.size = Vector2(640, 80)
	root.add_child(stats)
	for s: Array in [["MOCK_ST_DAYS", "34"], ["MOCK_ST_SERVED", "812"], ["MOCK_ST_EARNED", "$ 9 450"], ["MOCK_ST_FRIENDS", "11"], ["MOCK_ST_PROOF", "3 / 3"]]:
		var t := _tag("%s  %s" % [tr(s[0]), s[1]], PAPER_INK, "keycap", 15)
		t.rotation_degrees = randf_range(-2.5, 2.5)
		stats.add_child(t)
	# the 8 endings: found ones are stamped, the others keep their silhouette
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 10)
	slots.position = Vector2(90, 640)
	root.add_child(slots)
	var seen := ["holds", "legend", "sold"]
	for e: String in Story.ENDINGS:
		var found := e in seen
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _skin("card" if found else "row", 20 if found else 16, 8.0))
		p.custom_minimum_size = Vector2(84, 84)
		p.modulate = Color.WHITE if found else Color(1, 1, 1, 0.55)
		if found and ResourceLoader.exists("res://assets/ui/endings/%s.jpg" % e):
			var th := TextureRect.new()
			th.texture = load("res://assets/ui/endings/%s.jpg" % e)
			th.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			th.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			p.add_child(th)
		else:
			p.add_child(_text("?", _font_title, 34, UITheme.FAINT, 0.0, HORIZONTAL_ALIGNMENT_CENTER))
		slots.add_child(p)
	_at(root, _text(tr("MOCK_ENDINGS_FOUND") % [seen.size(), Story.ENDINGS.size()], _font_head, 18, UITheme.CREAM), Vector2(92, 735))
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 16)
	btns.position = Vector2(950, 650)
	root.add_child(btns)
	btns.add_child(UITheme.button("> " + tr("MOCK_FREE_PLAY"), func() -> void: pass, "primary"))
	btns.add_child(UITheme.button(tr("MOCK_TO_MENU"), func() -> void: pass, "ghost"))
	_at(root, _text(tr("MOCK_FREE_PLAY_SUB"), _font_body, 15, UITheme.MUTED, 540), Vector2(952, 720))


# ------------------------------------------------------------------ 16 confrontation
## The Fair's last word: letterbox, the baron's name tag, the crowd meter, and the RAW WESTERN dialog box
## whose numbered replies are the endings open to the player (locked ones say what they lacked).
func _confrontation(root: Control) -> void:
	for y: float in [0.0, 900.0 - 60.0]:
		var bar := ColorRect.new()
		bar.color = INK
		bar.position = Vector2(0, y)
		bar.size = Vector2(1600, 60)
		root.add_child(bar)
	var who := _panel(root, "card", Rect2(80, 100, 440, 96), -2.0, 20, 16.0)
	var wv := VBoxContainer.new()
	who.add_child(wv)
	wv.add_child(UITheme.overline(tr("ENDING_OVERLINE"), UITheme.GOLD))
	wv.add_child(_text(tr("CONFRONT_TITLE"), _font_title, 32, UITheme.CREAM))
	var crowd := _panel(root, "hud", Rect2(1080, 100, 440, 80), 0.0, 22, 14.0)
	var cv := VBoxContainer.new()
	crowd.add_child(cv)
	cv.add_child(UITheme.overline(tr("MOCK_CROWD"), UITheme.GOLD))
	var pb := ProgressBar.new()
	pb.value = 72
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(400, 14)
	cv.add_child(pb)
	var box := _panel(root, "panel", Rect2(80, 420, 1440, 390), 0.0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 26)
	box.add_child(h)
	var portrait := _panel(h, "paper", Rect2(0, 0, 230, 270), -2.0, 20, 10.0)
	var pv := VBoxContainer.new()
	portrait.add_child(pv)
	var face := TextureRect.new()
	face.texture = load("res://assets/ui/portraits/gentleman.png")
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.custom_minimum_size = Vector2(206, 220)
	pv.add_child(face)
	pv.add_child(_text("VANDERMOLEN", _font_head, 14, PAPER_INK, 0.0, HORIZONTAL_ALIGNMENT_CENTER))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var nm := _tag(tr("MOCK_YOU"), PAPER_INK, "keycap", 14)
	nm.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(nm)
	v.add_child(_text(tr("CONFRONT_LINE"), _font_body, 21, UITheme.CREAM, 1060))
	var opts := [["UNMASKED", true, ""], ["MAYOR", true, ""], ["HOLDS", true, ""], ["TYCOON", false, "MOCK_LOCK_MONEY"], ["NATION", false, "MOCK_LOCK_NATION"]]
	for i in opts.size():
		var o: Array = opts[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.add_child(UITheme.keycap(str(i + 1)))
		var t := _text(tr("ENDING_%s_CHOICE" % o[0]), _font_head, 19, UITheme.CREAM if o[1] else UITheme.FAINT)
		row.add_child(t)
		if not o[1]:
			row.add_child(_tag(tr(o[2]), UITheme.CREAM, "btn_danger", 12))
		v.add_child(row)
	_keybar(root, [["1-5", "MOCK_K_CHOOSE"], ["Tab", "MOCK_K_PROOF"]])
