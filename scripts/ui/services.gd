class_name Services
## Counter UIs of the town trades (general store, bank, post office, station, hotel, sheriff, chapel)
## and the bar menu. Every action goes through the `Game` autoload; the UI only lists and calls.

const ARCH_TABS := ["ing", "drinks", "glass", "furniture", "decor"]


static var _last := "" ## kind/tab shown last: refreshing the same screen keeps its scroll and skips the entrance
static var _scroll_v := 0


static func open(ui: GameUI, kind: String, tab := "") -> void:
	var key := kind + "/" + tab
	var refresh := ui._modal_kind == "services" and _last == key
	if refresh:
		var sc := ui._modal.find_children("*", "ScrollContainer", true, false)
		_scroll_v = (sc[0] as ScrollContainer).scroll_vertical if not sc.is_empty() else 0
	_last = key
	var box := ui._open_modal("services", not refresh)
	box.get_parent().custom_minimum_size.x = 760
	if kind != "inventory" and kind != "bar" and not refresh:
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
		"progress":
			Game.tutorial_event("progress")
			_progress(ui, box, again)
		"barber": _trade(ui, box, again, "BARBER", [["SHAVE", Game.SHAVE_PRICE, "groom"], ["TONIC", Game.TONIC_PRICE, "tonic"]])
		"undertaker": _trade(ui, box, again, "UNDERTAKER", [["INSURANCE", Game.INSURANCE_PRICE, "insured"]])
		"stable": _trade(ui, box, again, "STABLE", [["COURIER", Game.COURIER_PRICE, "courier"]])
		"gunsmith":
			box.get_parent().custom_minimum_size.x = GunsmithShop.WIDTH
			GunsmithShop.build(ui, box, again, tab)
	_footer(box, ui)
	if refresh:
		for sc: ScrollContainer in box.find_children("*", "ScrollContainer", true, false):
			sc.set_deferred("scroll_vertical", _scroll_v)


## Footer: key hint on the left, close button on the right (reachable with keyboard / pad focus).
static func _footer(box: VBoxContainer, ui: GameUI) -> void:
	box.add_child(HSeparator.new())
	var row := HBoxContainer.new()
	row.add_child(UITheme.hint(Settings.key_label("pause"), tr_close()))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	var b := UITheme.button(tr_close(), ui.close_modal)
	b.custom_minimum_size = Vector2(180, 42)
	row.add_child(b)
	box.add_child(row)


static func tr_close() -> String:
	return TranslationServer.translate("SHOP_CLOSE")


static func _t(k: String) -> String:
	return TranslationServer.translate(k)


## One line of a list (a quiet card): icon, title, subtitle, action button.
## A button label without an action (`cb` invalid) is shown as a count chip instead ("x3").
static func _row(list: VBoxContainer, icon: String, title: String, sub: String, btn: String, enabled: bool, cb: Callable, extra: Array = []) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Row"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", UITheme.SP_M)
	card.add_child(row)
	if Icons.tex(icon):
		var pic := TextureRect.new()
		pic.texture = Icons.tex(icon)
		pic.custom_minimum_size = Vector2(48, 48)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(pic)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.add_theme_constant_override("separation", 0)
	var t := UITheme.label(title, UITheme.FS_BODY)
	t.add_theme_font_override("font", UITheme.body_font(600))
	text.add_child(t)
	if sub != "":
		text.add_child(UITheme.muted(sub, UITheme.FS_SMALL - 1))
	row.add_child(text)
	if btn != "" and not cb.is_valid():
		var c := UITheme.chip(btn, UITheme.GOLD)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(c)
	elif btn != "":
		var col := VBoxContainer.new()
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var b := UITheme.button(btn, cb)
		b.custom_minimum_size = Vector2(160, 40)
		b.disabled = not enabled
		col.add_child(b)
		if not extra.is_empty(): # [text, enabled, callable]
			var b2 := UITheme.button(extra[0], extra[2], "ghost")
			b2.custom_minimum_size = Vector2(160, 32)
			b2.disabled = not extra[1]
			col.add_child(b2)
		row.add_child(col)
	if not enabled and btn != "" and cb.is_valid():
		text.modulate.a = 0.7
	list.add_child(card)


static func _section(list: Control, text: String) -> void:
	var l := UITheme.overline(text, UITheme.GOLD)
	if list.get_child_count() > 0:
		var gap := Control.new()
		gap.custom_minimum_size.y = UITheme.SP_S
		list.add_child(gap)
	list.add_child(l)


static func _scroll(box: VBoxContainer, height := 380) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, height)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(sc)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	sc.add_child(list)
	return list


## Title on the left, the player's cash as a chip on the right.
static func _header(box: VBoxContainer, title_key: String, show_cash := true) -> void:
	var row := UITheme.header(box, _t(title_key))
	if show_cash:
		var c := UITheme.chip(_t("BANK_CASH") % Game.money, UITheme.GOLD)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(c)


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


# ------------------------------------------------------------------ furniture filters
static var _fur_cat := "all" ## category chip of the furniture tab
static var _fur_query := "" ## search text, kept while the store refreshes


## Category tabs + search field above the furniture list; search filters the rows in place (no rebuild, keeps focus).
static func _furniture_filters(box: VBoxContainer, list: VBoxContainer, again: Callable) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", UITheme.SP_S)
	var cats: Array = ["all"] + Furniture.CATEGORIES
	var tabs := UITheme.tabs(cats, cats.map(func(c: String) -> String: return _t("FUR_CAT_" + c.to_upper())), _fur_cat, func(c: String) -> void:
		_fur_cat = c
		again.call("furniture"))
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(tabs)
	var q := LineEdit.new()
	q.name = "FurnitureSearch"
	q.placeholder_text = _t("FUR_SEARCH")
	q.text = _fur_query
	q.clear_button_enabled = true
	q.custom_minimum_size = Vector2(220, 0)
	q.text_changed.connect(func(t: String) -> void:
		_fur_query = t
		_apply_search(list))
	bar.add_child(q)
	box.add_child(bar)
	box.move_child(bar, box.get_child_count() - 2) # above the list's scroll container


static func _apply_search(list: VBoxContainer) -> void:
	var q := _fur_query.strip_edges().to_lower()
	var shown := 0
	for row: Node in list.get_children():
		if row.has_meta("search"):
			row.visible = q == "" or q in String(row.get_meta("search"))
			shown += int(row.visible)
		elif row.name == "NoMatch":
			row.queue_free()
	if shown == 0:
		var l := UITheme.empty_state(_t("FUR_NONE_FOUND"))
		l.name = "NoMatch"
		list.add_child(l)


# ------------------------------------------------------------------ general store
static func _store(ui: GameUI, box: VBoxContainer, tab: String, again: Callable) -> void:
	_header(box, "SHOP_TITLE")
	var names := ARCH_TABS.map(func(t: String) -> String: return _t("SHOP_TAB_" + t.to_upper()))
	box.add_child(UITheme.tabs(ARCH_TABS, names, tab, func(t: String) -> void: again.call(t)))
	var list := _scroll(box)
	match tab:
		"ing":
			for id: String in Catalog.INGREDIENTS:
				if not Catalog.ingredient_unlocked(id): # honey and sage: the Tseheyo trade alliance
					continue
				var price := Catalog.ing_pack_price(id)
				_row(list, Catalog.ingredient_icon(id), _t("ING_" + id.to_upper()), _t("SHOP_PACK") % [Catalog.PACK, price] + "   " + _t("SHOP_HAVE") % int(Game.pantry.get(id, 0)),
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
			_furniture_filters(box, list, again)
			for id: String in Furniture.ITEMS:
				if _fur_cat != "all" and Furniture.category(id) != _fur_cat:
					continue
				var f: Array = Furniture.ITEMS[id]
				var price := Game.deal(f[2])
				var lvl := Furniture.unlock_level(id)
				var locked := Game.level() < lvl
				_row(list, Furniture.icon(id), _t(f[5]), _t("FUR_CAT_" + Furniture.category(id).to_upper()) + "   " + _t("FUR_KIND_" + String(f[0]).to_upper()) + "   " + _t("FUR_COMFORT") % f[3] + "   " + _t("SHOP_HAVE") % int(Game.furniture.get(id, 0)),
					_t("FUR_LOCKED") % lvl if locked else _t("SHOP_BUY") % price, not locked and Game.money >= price, func() -> void:
						Game.buy_furniture(id)
						Game.sfx("coin")
						again.call())
				list.get_child(list.get_child_count() - 1).set_meta("search", (_t(f[5]) + " " + id).to_lower())
			_apply_search(list)
		"decor":
			# Ezra's next installment, so a big purchase does not eat the money owed in a few days
			var pi := Story.next_payment(Game.story.get("payments", []))
			if pi >= 0 and int(Story.PAYMENTS[pi][0]) - Game.day <= 5:
				list.add_child(UITheme.label(_t("SHOP_PAYMENT_SOON") % [Story.payment_due(pi, Game.story), Story.PAYMENTS[pi][0]], UITheme.FS_BODY, UITheme.GOLD))
			for id: String in Game.UPGRADES:
				var u: Dictionary = Game.UPGRADES[id]
				var cost := Game.next_upgrade_cost(id)
				var lock := Game.upgrade_lock(id)
				var lvl_txt := "" if u.costs.size() < 2 else "   " + _t("UPG_LEVEL") % [Game.upgrade_level(id), u.costs.size()]
				_row(list, "", _t(u.name), _t(u.desc) + lvl_txt, _t(lock) if lock != "" else (_t("LEDGER_MAXED") if cost < 0 else _t("SHOP_BUY") % cost),
					lock == "" and cost >= 0 and cost <= Game.money, func() -> void:
						if Game.buy_upgrade(id):
							Game.sfx("coin")
						again.call())
			# book tomorrow's evening (Game.BOOKINGS): one at a time
			var booked := String(Game.story.get("booked", ""))
			for id: String in Game.BOOKINGS:
				var price: int = Game.BOOKINGS[id]
				_row(list, "", _t("BOOK_" + id.to_upper()), _t("BOOK_" + id.to_upper() + "_DESC"),
					_t("BOOK_DONE") if booked == id else _t("BOOK_BUY") % price, booked == "" and price <= Game.money, func() -> void:
						if Game.book_event(id):
							Game.sfx("coin")
						again.call())


# ------------------------------------------------------------------ bar menu
static func _bar(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "BAR_TITLE", false)
	box.add_child(UITheme.muted(_t("BAR_HINT")))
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
						_player(ui).take_drink(id)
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
		list.add_child(UITheme.empty_state(_t("BAR_EMPTY")))


static func _player(ui: GameUI) -> Player:
	var w := ui.get_tree().get_first_node_in_group("world")
	return w.player if w else null


static func _hands_free(ui: GameUI) -> bool:
	var p := _player(ui)
	return p != null and (p.held == "" or p.held == "tray")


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
	var rank_title := UITheme.title(_t(rank[1]), UITheme.FS_H2)
	rank_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(rank_title)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", UITheme.SP_S)
	chips.add_child(UITheme.chip(_t("PROG_LEVEL") % lvl, UITheme.GOLD))
	chips.add_child(UITheme.chip(_t("PROG_POINTS") % Game.skill_points(), UITheme.SAGE if Game.skill_points() > 0 else UITheme.MUTED))
	col.add_child(chips)
	var pr := Progression.progress_in_level(Game.xp)
	var bar := ProgressBar.new()
	bar.max_value = pr[1]
	bar.value = pr[0]
	bar.custom_minimum_size = Vector2(0, 18)
	bar.show_percentage = false
	col.add_child(bar)
	col.add_child(UITheme.label("%d / %d XP" % pr, UITheme.FS_CAPTION, UITheme.MUTED))
	head.add_child(col)
	box.add_child(head)
	var list := _scroll(box, 330)
	_section(list, _t("PROG_SKILLS"))
	for id: String in Progression.SKILLS:
		var sk: Array = Progression.SKILLS[id]
		var have := Game.skill(id)
		_row(list, Progression.skill_icon(id), _t(sk[0]) + "  " + "*".repeat(have) + ".".repeat(Progression.SKILL_MAX - have), _t(sk[1]),
			"+" if have < Progression.SKILL_MAX else "MAX", have < Progression.SKILL_MAX and Game.skill_points() > 0, func() -> void:
				Game.spend_skill_point(id)
				Game.sfx("coin")
				again.call())
	_section(list, _t("PROG_ACHIEVEMENTS"))
	for id: String in Progression.ACHIEVEMENTS:
		var a: Array = Progression.ACHIEVEMENTS[id]
		var done := Game.achievements.has(id)
		var v := mini(Game.stat_value(a[2]), int(a[3]))
		_row(list, "res://assets/ui/progress/ach_%s.png" % a[4], _t(a[0]), _t(a[1]), "OK" if done else "%d/%d" % [v, a[3]], done, Callable())
		if not done:
			list.get_child(-1).modulate.a = 0.75
	_section(list, _t("PROG_COLLECTION") % [Game.collection.size(), Catalog.all_ids().size()])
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
	_header(box, "INV_TITLE", false)
	var list := _scroll(box, 420)
	_section(list, _t("INV_DRINKS"))
	var any := false
	for id: String in Game.inventory:
		var d := Catalog.get_drink(id)
		_row(list, d.icon, _t(d.name), _drink_sub(id), "x%d" % Game.stock(id), false, Callable())
		any = true
	for p: Dictionary in Game.parcels:
		_row(list, Catalog.get_drink(p.id).icon, _t(Catalog.get_drink(p.id).name), _t("STATION_PARCELS") % p.qty, "", false, Callable())
	if not any:
		list.add_child(UITheme.empty_state(_t("INV_NONE")))
	_section(list, _t("INV_PANTRY"))
	for id: String in Game.pantry:
		_row(list, Catalog.ingredient_icon(id), _t("ING_" + id.to_upper()), "", "x%d" % Game.pantry[id], false, Callable())
	if Game.pantry.is_empty():
		list.add_child(UITheme.empty_state(_t("INV_NONE")))
	_section(list, _t("INV_GLASS"))
	for id: String in Game.containers:
		_row(list, Catalog.CONT_ICON % id, _t("CONT_" + id.to_upper()), "", "", false, Callable())
	_section(list, _t("INV_LICENSES"))
	for id: String in Game.licenses:
		_row(list, "", _t("LICENSE_" + id.to_upper()), "", "", false, Callable())
	if Game.licenses.is_empty():
		list.add_child(UITheme.empty_state(_t("INV_NONE")))


# ------------------------------------------------------------------ bank
static func _bank(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "BANK_TITLE")
	var list := _scroll(box, 300 if Game.story.payments.is_empty() else 460)
	list.add_child(UITheme.label(_t("BANK_SAVED") % Game.bank, 20))
	list.add_child(UITheme.label(_t("BANK_LOAN") % Game.loan, 20, UITheme.BRICK if Game.loan > 0 else UITheme.CREAM))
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
	if not Game.story.payments.is_empty(): # Ezra's plan (end of Act I), next to the free emergency loan
		_section(list, _t("JOURNAL_PAYMENTS"))
		Journal.add_payments(list)
		var i := Story.next_payment(Game.story.payments)
		if i >= 0:
			var amount := Story.payment_due(i, Game.story)
			_row(list, "", _t("BANK_PAY_PLAN") % amount, "", "%d $" % amount, Game.money >= amount, func() -> void:
				if Game.pay_installment():
					Game.sfx("coin")
				again.call())


# ------------------------------------------------------------------ post office
static func _post(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "POST_TITLE")
	box.add_child(UITheme.muted(_t("POST_HINT") % Game.CRATE))
	box.add_child(UITheme.label(_t("POST_INTRANSIT") % Game.orders.size(), 17, UITheme.GOLD))
	if Game.can_postpone_fair(): # GDD final: the Fair is an appointment, never a deadline
		box.add_child(UITheme.button(_t("POST_FAIR_POSTPONE") % [int(Game.story.fair_day), int(Game.story.fair_day) + Story.FAIR_POSTPONE], func() -> void:
			Game.postpone_fair()
			Game.sfx("coin")
			again.call()))
	var list := _scroll(box, 340 if not Game.can_postpone_fair() else 300)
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
	if Game.event == "bank_robbery" and not Game.story_flag("bank_%d" % Game.day) and not Story.bank_preps(Game.story, Game.day).has("sheriff"):
		box.add_child(UITheme.button(_t("SHERIFF_WARN"), func() -> void: # Amos believes nothing without the notebook
			Game.notify(_t("NOTE_AMOS_WARNED") if Game.bank_prepare("sheriff") else _t("NOTE_AMOS_NO_PROOF"))
			ui.close_modal()))


# ------------------------------------------------------------------ chapel
static func _church(ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	_header(box, "CHURCH_TITLE")
	var b := UITheme.button(_t("CHURCH_DONATE"), func() -> void:
		if Game.donate():
			Game.notify(_t("CHURCH_DONE"))
		ui.close_modal())
	b.disabled = Game.money < 10
	box.add_child(b)
	if Game.can_make_amends(): # the tonic money: owning up brings Hattie's signature back
		var a := UITheme.button(_t("CHURCH_AMENDS") % Story.AMENDS, func() -> void:
			if Game.make_amends():
				Game.notify(_t("CHURCH_AMENDS_DONE"))
			ui.close_modal())
		a.disabled = Game.money < Story.AMENDS
		box.add_child(a)
