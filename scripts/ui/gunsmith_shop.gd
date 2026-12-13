class_name GunsmithShop
## The gunsmith's counter panel (Services "gunsmith"): revolvers, long guns and ammunition from GunStock.
## Every purchase goes through Game.buy_gun; the panel only lists and calls.


static func build(_ui: GameUI, box: VBoxContainer, again: Callable) -> void:
	Services._header(box, "GUNSMITH_TITLE")
	box.add_child(UITheme.muted(Services._t("GUNSMITH_BLURB"), UITheme.FS_SMALL))
	var list := Services._scroll(box, 420)
	for kind: String in GunStock.KINDS:
		Services._section(list, Services._t("GUNSMITH_" + kind.to_upper()))
		for id: String in GunStock.of_kind(kind):
			var price := GunStock.price(id)
			var ammo := GunStock.is_ammo(id)
			var have := int(Game.arsenal.get(id, 0))
			var owned := not ammo and have > 0
			var sub := Services._t("GUN_%s_DESC" % id.to_upper())
			if ammo and have > 0:
				sub += "  -  " + Services._t("SHOP_HAVE") % have
			Services._row(list, "", Services._t("GUN_" + id.to_upper()), sub,
				Services._t("SHOP_OWNED") if owned else Services._t("SHOP_BUY") % price,
				not owned and Game.money >= price, func() -> void:
					if Game.buy_gun(id):
						Game.sfx("coin")
					again.call())
