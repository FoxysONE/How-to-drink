class_name Services
## Counter UIs of the town trades (general store, bank, post office, station, hotel, sheriff, chapel)
## and the bar menu. Every action goes through the `Game` autoload; the UI only lists and calls.

const ARCH_TABS := ["ing", "drinks", "glass", "furniture", "decor"]


static func open(ui: GameUI, kind: String, tab := "") -> void:
	var box := ui._open_modal("services")
	box.get_parent().custom_minimum_size.x = 700
	if kind != "inventory" and kind != "bar":
		Game.sfx("shop_bell")
	var again := func(t := tab) -> void: open(ui, kind, t)
	match kind:
		"general_store": _store(ui, box, tab if tab != "" else "ing", again)
		"bank": _bank(ui, box, again)
		"post": _post(ui, box, again)
		"station": _station(ui, box, again)
		"hotel": _hotel(ui, box, again)
		"sheriff": _sheriff(ui, box, again)
		"church": _church(ui, box, again)
		"bar": _bar(ui, box, again)
		"inventory": _inventory(ui, box)
		"layout": _layout(ui, box, again)
		"progress":
			Game.tutorial_event("progress")
			_progress(ui, box, again)
		"barber": _trade(ui, box, again, "BARBER", [["SHAVE", Game.SHAVE_PRICE, "groom"], ["TONIC", Game.TONIC_PRICE, "tonic"]])
		"undertaker": _trade(ui, box, again, "UNDERTAKER", [["INSURANCE", Game.INSURANCE_PRICE, "insured"]])
		"stable": _trade(ui, box, again, "STABLE", [["COURIER", Game.COURIER_PRICE, "courier"]])
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button(tr_close(), ui.close_modal))


static func tr_close() -> String:
	return TranslationServer.translate("SHOP_CLOSE")


static func _t(k: String) -> String:
	return TranslationServer.translate(k)


## One line of a list: icon, title, subtitle, action button.
static func _row(list: VBoxContainer, icon: String, title: String, sub: String, btn: String, enabled: bool, cb: Callable, extra: Array = []) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	if Icons.tex(icon):
		var pic := TextureRect.new()
		pic.texture = Icons.tex(icon)
		pic.custom_minimum_size = Vector2(52, 52)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(pic)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_child(UITheme.label(title, 19))
	if sub != "":
		var s := UITheme.label(sub, 14, Color(UITheme.CREAM, 0.7))
		s.autowrap_mode = TextServer.AUTOWRAP_WORD
		text.add_child(s)
	row.add_child(text)
	if btn != "":
		var col := VBoxContainer.new()
		var b := UITheme.button(btn, cb)
		b.custom_minimum_size = Vector2(190, 44)
		b.disabled = not enabled
		col.add_child(b)
		if not extra.is_empty(): # [text, enabled, callable]
			var b2 := UITheme.button(extra[0], extra[2])
			b2.custom_minimum_size = Vector2(190, 36)
			b2.disabled = not extra[1]
			col.add_child(b2)
		row.add_child(col)
	list.add_child(row)


static func _scroll(box: VBoxContainer, height := 380) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, height)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	sc.add_child(list)
	return list


static func _header(box: VBoxContainer, title_key: String) -> void:
	box.add_child(UITheme.title(_t(title_key), 32))
	box.add_child(UITheme.label(_t("BANK_CASH") % Game.money, 20, UITheme.GOLD))


static func _recipe_text(d: Dictionary) -> String:
	var parts: Array[String] = []
	for ing: String in d.recipe:
		parts.append("%d %s" % [d.recipe[ing], _t("ING_" + ing.to_upper())])
	return ", ".join(parts)


static func _drink_sub(id: String) -> String:
	var d := Catalog.get_drink(id)
	var lock := Catalog.lock_reason(id)
	var s := "%s - $%d" % [_t("RARITY_" + String(d.rarity).to_upper()), d.sell]
	return s + ("  [%s]" % _t(lock) if lock != "" else "")


# ------------------------------------------------------------------ general store
static func _store(ui: GameUI, box: VBoxContainer, tab: String, again: Callable) -> void:
	_header(box, "SHOP_TITLE")
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	for t: String in ARCH_TABS:
		var b := UITheme.button(_t("SHOP_TAB_" + t.to_upper()), func() -> void: again.call(t))
		b.custom_minimum_size = Vector2(150, 40)
		b.disabled = t == tab
		tabs.add_child(b)
	box.add_child(tabs)
	var list := _scroll(box)
	match tab:
		"ing":
			for id: String in Catalog.INGREDIENTS:
				var price := Catalog.ing_pack_price(id)
				_row(list, Catalog.ING_ICON % id, _t("ING_" + id.to_upper()), _t("SHOP_PACK") % [Catalog.PACK, price] + "   " + _t("SHOP_HAVE") % int(Game.pantry.get(id, 0)),
					_t("SHOP_BUY") % price, Game.money >= price, func() -> void:
						Game.buy_ingredient(id)
						Game.sfx("coin")
						again.call())
		"drinks":
			for id: String in Catalog.all_ids():
				var d := Catalog.get_drink(id)
				if d.infinite:
					continue
				var price := Catalog.pack_price(id)
				var ok := Catalog.lock_reason(id) == ""
				_row(list, d.icon, _t(d.name), _drink_sub(id) + "   " + _t("SHOP_HAVE") % Game.stock(id) + "\n" + _t("SHOP_RECIPE") % _recipe_text(d),
					_t("SHOP_BUY") % price, ok and Game.money >= price, func() -> void:
						Game.buy_servings(id)
						Game.sfx("coin")
						again.call())
		"glass":
			for id: String in Catalog.CONTAINERS:
				var price: int = Catalog.CONTAINERS[id][1]
				var owned := Game.containers.has(id)
				_row(list, Catalog.CONT_ICON % id, _t("CONT_" + id.to_upper()), "", _t("SHOP_OWNED") if owned else _t("SHOP_BUY") % price,
					not owned and Game.money >= price, func() -> void:
						Game.buy_container(id)
						Game.sfx("coin")
						again.call())
		"furniture":
			for id: String in Furniture.ITEMS:
				var f: Array = Furniture.ITEMS[id]
				var price := Game.deal(f[2])
				_row(list, Furniture.icon(id), _t(f[5]), _t("FUR_KIND_" + String(f[0]).to_upper()) + "   " + _t("FUR_COMFORT") % f[3] + "   " + _t("SHOP_HAVE") % int(Game.furniture.get(id, 0)),
					_t("SHOP_BUY") % price, Game.money >= price, func() -> void:
						Game.buy_furniture(id)
						Game.sfx("coin")
						again.call())
		"decor":
			for id: String in Game.UPGRADES:
				var u: Dictionary = Game.UPGRADES[id]
				var cost := Game.next_upgrade_cost(id)
				_row(list, "", _t(u.name), _t(u.desc), _t("LEDGER_MAXED") if cost < 0 else _t("SHOP_BUY") % cost,
					cost >= 0 and cost <= Game.money, func() -> void:
						if Game.buy_upgrade(id):
							Game.sfx("coin")
						again.call())


# ------------------------------------------------------------------ bar menu
static func _bar(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	box.add_child(UITheme.title(_t("BAR_TITLE"), 32))
	var hint := UITheme.label(_t("BAR_HINT"), 15, Color(UITheme.CREAM, 0.7))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(hint)
	var list := _scroll(box, 400)
	var shown := 0
	for id: String in Catalog.all_ids():
		var d := Catalog.get_drink(id)
		if d.infinite or Catalog.lock_reason(id) != "":
			continue
		var have := Game.stock(id)
		var can_mix := Game.pantry.size() > 0 and not Game.brewing.has(id)
		if have == 0 and not Game.brewing.has(id) and not _has_ingredients(d):
			continue
		shown += 1
		var sub := _t("BAR_STOCK") % have + "   " + _t("SHOP_RECIPE") % _recipe_text(d)
		if Game.brewing.has(id):
			sub = _t("BAR_MIXING") % ceili(Game.brewing[id])
		var mixable := not Game.brewing.has(id) and _has_ingredients(d) and Catalog.container_owned(id)
		_row(list, d.icon, _t(d.name), sub, _t("BAR_TAKE") if have > 0 else _t("BAR_MIX"),
			(have > 0 and _hands_free(ui)) or (have == 0 and mixable), func() -> void:
				if have > 0:
					if Game.take_serving(id):
						_player(ui).set_held(id)
						ui.close_modal()
					return
				var err := Game.start_mix(id)
				if err != "":
					Game.notify(_t(err))
				again.call(),
			[_t("BAR_MIX"), mixable, func() -> void:
				Game.start_mix(id)
				again.call()] if have > 0 else [])
	if shown == 0:
		list.add_child(UITheme.label(_t("BAR_EMPTY"), 18))


static func _player(ui: GameUI) -> Player:
	var w := ui.get_tree().get_first_node_in_group("world")
	return w.player if w else null


static func _hands_free(ui: GameUI) -> bool:
	var p := _player(ui)
	return p != null and p.held == ""


static func _has_ingredients(d: Dictionary) -> bool:
	for ing: String in d.recipe:
		if int(Game.pantry.get(ing, 0)) < int(d.recipe[ing]):
			return false
	return true


# ------------------------------------------------------------------ small trades
## Each offer: [string stem, price, buff or action]. Strings: <TRADE>_TITLE, SVC_<STEM> and SVC_<STEM>_DESC.
static func _trade(ui: GameUI, box: VBoxContainer, again: Callable, trade: String, offers: Array) -> void:
	_header(box, trade + "_TITLE")
	var list := _scroll(box, 180)
	for o: Array in offers:
		var key: String = o[2]
		var done: bool = (Game.stats.get("groomed", false) if key == "groom" else Game.has_buff(key)) if key != "courier" else Game.orders.is_empty()
		_row(list, "", _t("SVC_" + o[0]), _t("SVC_" + o[0] + "_DESC"), _t("SHOP_OWNED") if done else _t("SHOP_BUY") % o[1],
			not done and Game.money >= o[1], func() -> void:
				match key:
					"groom": Game.groom()
					"courier": Game.courier()
					_: Game.buy_buff(key, o[1])
				Game.sfx("coin")
				again.call())


# ------------------------------------------------------------------ saloon layout
static func _layout(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	box.add_child(UITheme.title(_t("LAYOUT_TITLE"), 32))
	box.add_child(UITheme.label(_t("LAYOUT_COMFORT") % [Game.comfort(), Furniture.COMFORT_CAP], 18, UITheme.GOLD))
	var hint := UITheme.label(_t("LAYOUT_HINT"), 15, Color(UITheme.CREAM, 0.75))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(hint)
	var list := _scroll(box, 340)
	for slot: String in Furniture.SLOTS:
		var cur: String = Game.layout[slot].item if Game.layout.has(slot) else ""
		var kind: String = Furniture.SLOTS[slot][0]
		var title := _t("LAYOUT_" + kind.to_upper()) + " " + slot.substr(1) + ": " + (_t(Furniture.ITEMS[cur][5]) if cur != "" else _t("LAYOUT_EMPTY"))
		_row(list, Furniture.icon(cur) if cur != "" else "", title, "", _t("LAYOUT_CHANGE"), Game.available_for(slot).size() > 1, func() -> void:
			Game.cycle_slot(slot)
			Game.sfx("thud", null, -6.0)
			again.call(),
			[_t("LAYOUT_TURN"), cur != "", func() -> void:
				Game.turn_slot(slot)
				again.call()])


# ------------------------------------------------------------------ progression
static func _progress(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	var lvl := Game.level()
	var rank := Progression.rank_of(lvl)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	var pic := TextureRect.new()
	pic.texture = Icons.tex("res://assets/ui/progress/rank_%s.png" % rank[2])
	pic.custom_minimum_size = Vector2(84, 84)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	head.add_child(pic)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UITheme.title(_t(rank[1]), 30))
	col.add_child(UITheme.label(_t("PROG_LEVEL") % lvl + "   " + _t("PROG_POINTS") % Game.skill_points(), 19, UITheme.GOLD))
	var pr := Progression.progress_in_level(Game.xp)
	var bar := ProgressBar.new()
	bar.max_value = pr[1]
	bar.value = pr[0]
	bar.custom_minimum_size = Vector2(0, 18)
	bar.show_percentage = false
	col.add_child(bar)
	col.add_child(UITheme.label("%d / %d XP" % pr, 14, Color(UITheme.CREAM, 0.7)))
	head.add_child(col)
	box.add_child(head)
	var list := _scroll(box, 330)
	list.add_child(UITheme.label(_t("PROG_SKILLS"), 20, UITheme.GOLD))
	for id: String in Progression.SKILLS:
		var sk: Array = Progression.SKILLS[id]
		var have := Game.skill(id)
		_row(list, Progression.skill_icon(id), _t(sk[0]) + "  " + "*".repeat(have) + ".".repeat(Progression.SKILL_MAX - have), _t(sk[1]),
			"+" if have < Progression.SKILL_MAX else "MAX", have < Progression.SKILL_MAX and Game.skill_points() > 0, func() -> void:
				Game.spend_skill_point(id)
				Game.sfx("coin")
				again.call())
	list.add_child(UITheme.label(_t("PROG_ACHIEVEMENTS"), 20, UITheme.GOLD))
	for id: String in Progression.ACHIEVEMENTS:
		var a: Array = Progression.ACHIEVEMENTS[id]
		var done := Game.achievements.has(id)
		var v := mini(Game.stat_value(a[2]), int(a[3]))
		_row(list, "res://assets/ui/progress/ach_%s.png" % a[4], _t(a[0]) + ("  [OK]" if done else ""), _t(a[1]) + "  (%d/%d)" % [v, a[3]], "", false, Callable())
	list.add_child(UITheme.label(_t("PROG_COLLECTION") % [Game.collection.size(), Catalog.all_ids().size()], 20, UITheme.GOLD))
	var grid := GridContainer.new()
	grid.columns = 12
	for id: String in Catalog.all_ids():
		var t := TextureRect.new()
		t.texture = Icons.tex(Catalog.get_drink(id).icon)
		t.custom_minimum_size = Vector2(44, 44)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.modulate = Color.WHITE if Game.collection.has(id) else Color(0, 0, 0, 0.45)
		t.tooltip_text = _t(Catalog.get_drink(id).name) if Game.collection.has(id) else "?"
		grid.add_child(t)
	list.add_child(grid)


# ------------------------------------------------------------------ inventory
static func _inventory(ui: GameUI, box: VBoxContainer) -> void:
	_header(box, "INV_TITLE")
	var list := _scroll(box, 420)
	list.add_child(UITheme.label(_t("INV_DRINKS"), 20, UITheme.GOLD))
	var any := false
	for id: String in Game.inventory:
		var d := Catalog.get_drink(id)
		_row(list, d.icon, _t(d.name), _drink_sub(id), "x%d" % Game.stock(id), false, Callable())
		any = true
	for p: Dictionary in Game.parcels:
		_row(list, Catalog.get_drink(p.id).icon, _t(Catalog.get_drink(p.id).name), _t("STATION_PARCELS") % p.qty, "", false, Callable())
	if not any:
		list.add_child(UITheme.label(_t("INV_NONE"), 16, Color(UITheme.CREAM, 0.6)))
	list.add_child(UITheme.label(_t("INV_PANTRY"), 20, UITheme.GOLD))
	for id: String in Game.pantry:
		_row(list, Catalog.ING_ICON % id, _t("ING_" + id.to_upper()), "", "x%d" % Game.pantry[id], false, Callable())
	list.add_child(UITheme.label(_t("INV_GLASS"), 20, UITheme.GOLD))
	for id: String in Game.containers:
		_row(list, Catalog.CONT_ICON % id, _t("CONT_" + id.to_upper()), "", "", false, Callable())
	list.add_child(UITheme.label(_t("INV_LICENSES"), 20, UITheme.GOLD))
	for id: String in Game.licenses:
		list.add_child(UITheme.label(_t("LICENSE_" + id.to_upper()), 17))
	if Game.licenses.is_empty():
		list.add_child(UITheme.label(_t("INV_NONE"), 16, Color(UITheme.CREAM, 0.6)))


# ------------------------------------------------------------------ bank
static func _bank(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "BANK_TITLE")
	var list := _scroll(box, 300)
	list.add_child(UITheme.label(_t("BANK_SAVED") % Game.bank, 20))
	list.add_child(UITheme.label(_t("BANK_LOAN") % Game.loan, 20, Color("e07a5a") if Game.loan > 0 else UITheme.CREAM))
	_row(list, "res://assets/ui/icons/money.png", _t("BANK_DEPOSIT"), "", "50 $", Game.money >= 50, func() -> void:
		Game.deposit(50)
		Game.sfx("coin")
		again.call())
	_row(list, "", _t("BANK_WITHDRAW"), "", "50 $", Game.bank >= 50, func() -> void:
		Game.withdraw(50)
		again.call())
	_row(list, "", _t("BANK_BORROW"), "", "100 $", Game.loan + Game.LOAN_STEP <= Game.LOAN_MAX, func() -> void:
		Game.borrow()
		Game.sfx("coin")
		again.call())
	_row(list, "", _t("BANK_REPAY"), "", "100 $", Game.loan > 0 and Game.money >= mini(100, Game.loan), func() -> void:
		Game.repay(100)
		again.call())


# ------------------------------------------------------------------ post office
static func _post(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "POST_TITLE")
	var hint := UITheme.label(_t("POST_HINT") % Game.CRATE, 15, Color(UITheme.CREAM, 0.7))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD
	box.add_child(hint)
	box.add_child(UITheme.label(_t("POST_INTRANSIT") % Game.orders.size(), 17, UITheme.GOLD))
	var list := _scroll(box, 340)
	for id: String in Catalog.all_ids():
		var d := Catalog.get_drink(id)
		if d.infinite or Catalog.lock_reason(id) != "":
			continue
		var price := Game.crate_price(id)
		_row(list, d.icon, _t(d.name), _drink_sub(id), _t("POST_ORDER") % price, Game.money >= price, func() -> void:
			Game.order_crate(id)
			Game.sfx("coin")
			again.call())


# ------------------------------------------------------------------ station
static func _station(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "STATION_TITLE")
	var times: Array[String] = []
	for h: float in Game.TRAINS:
		times.append(Game.hour_text(h))
	box.add_child(UITheme.label(_t("STATION_TIMES") % ", ".join(times), 17))
	box.add_child(UITheme.label(_t("STATION_NEXT") % Game.hour_text(Game.next_train(Game.hour())), 20, UITheme.GOLD))
	var n := 0
	for p: Dictionary in Game.parcels:
		n += int(p.qty)
	box.add_child(UITheme.label(_t("STATION_PARCELS") % n, 18))
	var b := UITheme.button(_t("STATION_COLLECT"), func() -> void:
		Game.notify(_t("STATION_COLLECTED") % Game.collect_parcels())
		Game.sfx("coin")
		again.call())
	b.disabled = n == 0
	box.add_child(b)


# ------------------------------------------------------------------ hotel
static func _hotel(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "HOTEL_TITLE")
	var w := ui.get_tree().get_first_node_in_group("world")
	var count: int = w.sim.visitor_count() if w and w.get("sim") else 0
	box.add_child(UITheme.label(_t("HOTEL_TRAVELERS") % count, 20))
	var rest_ok := Game.phase == Game.Phase.PREP
	var b := UITheme.button(_t("HOTEL_REST") % Game.REST_PRICE if rest_ok else _t("HOTEL_NOREST"), func() -> void:
		Game.rest()
		ui.close_modal())
	b.disabled = not rest_ok or Game.money < Game.REST_PRICE
	box.add_child(b)


# ------------------------------------------------------------------ sheriff
static func _sheriff(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "SHERIFF_TITLE")
	box.add_child(UITheme.label(_t("SHERIFF_REP") % Game.reputation, 20))
	var list := _scroll(box, 200)
	for id: String in Game.LICENSES:
		var l: Dictionary = Game.LICENSES[id]
		var owned := Game.licenses.has(id)
		_row(list, "", _t("LICENSE_" + id.to_upper()), _t("LICENSE_DESC") % l.rep, _t("SHOP_OWNED") if owned else _t("SHOP_BUY") % l.price,
			not owned and Game.reputation >= l.rep and Game.money >= l.price, func() -> void:
				Game.buy_license(id)
				Game.sfx("coin")
				again.call())


# ------------------------------------------------------------------ chapel
static func _church(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "CHURCH_TITLE")
	var b := UITheme.button(_t("CHURCH_DONATE"), func() -> void:
		if Game.donate():
			Game.notify(_t("CHURCH_DONE"))
		ui.close_modal())
	b.disabled = Game.money < 10
	box.add_child(b)
