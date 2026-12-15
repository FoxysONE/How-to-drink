extends RefCounted
## Lot 34 (game feel): Lefty's banter at the dart lane (scripts/world/darts_banter.gd), the card room duel
## (scripts/world/card_duel.gd, scripts/ui/card_duel_ui.gd) and the saloon's spontaneous situations
## (scripts/world/situation_gate.gd, scripts/world/saloon_life.gd). TEST_ONLY=test_lot34 runs it alone.

var r: Node


func check(cond: bool, msg: String) -> void:
	r.check(cond, msg)


func run(runner: Node) -> void:
	r = runner
	_gate()
	_banter()
	_cards()
	_gamble()
	Game.reset_new_game()
	var w: SaloonWorld = load("res://scenes/game.tscn").instantiate()
	r.add_child(w)
	w.story.enabled = false
	w._spawn_timer = 99999.0
	w._trouble_sent = true
	await r._frames(3)
	await _life(w)
	await _darts(w)
	await _cellar(w)
	Game.reset_new_game()
	w.queue_free()
	await r._frames(2)


func _gate() -> void:
	var g := SituationGate.new()
	g.global_gap = 10.0
	g.add("a", 1.0, 30.0, 2)
	g.add("b", 1.0, 5.0, 5)
	check(g.allowed("a", 0.0), "a fresh situation is allowed")
	g.fire("a", 0.0)
	check(not g.allowed("a", 20.0, true), "cooldown blocks the same situation")
	check(not g.allowed("b", 5.0), "the global gap blocks any other situation")
	check(g.allowed("b", 5.0, true), "reactions can ignore the global gap")
	check(g.allowed("a", 31.0), "allowed again after its cooldown")
	g.fire("a", 31.0)
	check(not g.allowed("a", 500.0), "the per-day cap stops it for the day")
	g.new_day()
	check(g.allowed("a", 500.0), "a new day lifts the cap")
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	check(g.pick(505.0, ["a"], rng) == "a" and g.pick(505.0, ["zzz"], rng) == "", "pick only draws known, allowed candidates")
	g.fire("a", 505.0)
	check(g.pick(506.0, ["a", "b"], rng) == "", "nothing during the global gap")
	var counts := {"a": 0, "b": 0}
	g.rules.a.weight = 9.0
	g.rules.a.cooldown = 0.0
	g.rules.a.cap = 9999
	for i in 400:
		counts[g.pick(10000.0, ["a", "b"], rng)] += 1
	check(counts.a > counts.b * 3, "weights steer the draw (%d vs %d)" % [counts.a, counts.b])
	var prev := ""
	var repeat := false
	for i in 30:
		var k := g.line("X", 4, rng)
		repeat = repeat or k == prev
		prev = k
	check(not repeat and prev.begins_with("X_"), "lines never repeat back to back")


func _banter() -> void:
	check(DartsBanter.classify("you", 0) == "you_miss" and DartsBanter.classify("you", 60) == "you_great" and DartsBanter.classify("you", 50) == "you_great", "the owner's miss and great darts")
	check(DartsBanter.classify("you", 18) == "you_good" and DartsBanter.classify("you", 5) == "you_meh", "the ordinary darts")
	check(DartsBanter.classify("rival", 60) == "me_great" and DartsBanter.classify("rival", 3) == "me_miss" and DartsBanter.classify("rival", 20) == "", "Lefty only talks about his own darts when they are notable")
	check(DartsBanter.leg_event(100, 60, 1) == "lose" and DartsBanter.leg_event(100, 60, 3) == "streak" and DartsBanter.leg_event(10, 60, 0) == "win" and DartsBanter.leg_event(5, 5, 0) == "draw",
		"the end of a leg from Lefty's side")
	check(DartsBanter.greet_event(false, 0) == "greet" and DartsBanter.greet_event(true, 0) == "greet_revenge" and DartsBanter.greet_event(true, 2) == "greet_champ", "Lefty remembers being beaten")
	check(DartsBanter.pose("you_great") == CharacterVisual.Pose.ANGRY and DartsBanter.pose("you_miss") == CharacterVisual.Pose.LAUGH and DartsBanter.pose("me_great") == CharacterVisual.Pose.CHEER, "a gesture per reaction")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spoke := 0
	for i in 200:
		if DartsBanter.speaks("you_good", rng):
			spoke += 1
	check(spoke > 30 and spoke < 120 and not DartsBanter.speaks("", rng), "Lefty does not comment every ordinary dart (%d/200)" % spoke)
	var g := SituationGate.new()
	for ev: String in DartsBanter.LINES:
		for n in range(1, int(DartsBanter.LINES[ev]) + 1):
			var k := "LEFTY_%s_%d" % [ev.to_upper(), n]
			if tr(k) == k:
				check(false, "missing line " + k)
	check(DartsBanter.line("you_miss", g, rng).begins_with("LEFTY_YOU_MISS_"), "line keys per event")


func _cards() -> void:
	check(CardDuel.hand_value(["hearts_a", "spades_k"]) == 21, "ace + king is 21")
	check(CardDuel.hand_value(["hearts_a", "spades_a", "clubs_9"]) == 21, "two aces and a nine: 11 + 1 + 9")
	check(CardDuel.hand_value(["hearts_k", "spades_q", "clubs_5"]) == 25, "a bust is over 21")
	var d := CardDuel.new()
	d.start("penny", 42)
	check(d.phase == "you" and d.you.size() == 2 and d.them.size() == 2, "two cards each to start")
	d.you = ["hearts_k", "spades_q"]
	d.them = ["clubs_10", "clubs_5"] # Penny holds from 15
	d.deck = ["clubs_9"] as Array[String]
	d.deck.append_array(["diamonds_2", "diamonds_3", "diamonds_4", "diamonds_5", "diamonds_6", "diamonds_7", "diamonds_8", "diamonds_9"])
	d.stand()
	check(d.them.size() == 2 and d.last == "win" and d.wins_you == 1 and d.phase == "hand_over", "timid Penny holds at 15 and loses to 20")
	d.deal()
	d.you = ["hearts_k", "spades_q"]
	d.deck = ["clubs_5", "clubs_6", "clubs_7", "clubs_8", "clubs_9", "spades_5", "spades_6", "spades_7", "spades_8"] as Array[String]
	d.hit()
	check(d.last == "bust" and d.wins_them == 1, "drawing past 21 loses the hand")
	d.deal()
	d.you = ["hearts_k", "spades_9"]
	d.them = ["clubs_10", "clubs_6"]
	d.deck = ["clubs_k", "clubs_2", "clubs_3", "clubs_4", "clubs_5", "clubs_6", "clubs_7", "clubs_8", "clubs_9"] as Array[String]
	d.rival = "abe" # Abe draws to 19
	d.stand()
	check(d.last == "their_bust" and d.you_won_match() and d.phase == "match_over", "reckless Abe draws on 16 and busts: the owner wins 2-1")
	d.deal()
	check(d.phase == "match_over", "no dealing after the match")
	Game.reset_new_game()
	CardDuelUI.streak = 0
	check(CardDuel.memory_of("jack") == "new", "a regular starts with no memory of the owner")
	CardDuelUI.record("jack", false)
	check(CardDuel.memory_of("jack") == "won" and CardDuelUI.streak == 0, "a lost match is remembered")
	var money := Game.money
	for id: String in ["jack", "penny", "abe"]:
		CardDuelUI.record(id, true)
	check(CardDuel.memory_of("jack") == "beaten" and Game.story_flag("cards_streak") and Game.story_flag("cards_all"), "beating all three in a row completes the challenges")
	check(Game.money == money, "no money ever changes hands at the card table")
	check(CardDuel.challenges().all(func(c: Dictionary) -> bool: return c.done), "every challenge shows done")


func _seat(w: SaloonWorld, c: Customer, table: SaloonTable, i: int, consuming := false) -> void:
	w.release_seat(c)
	table.seats[i].occupant = c
	c._moving = false
	c.table = table
	c.seat = i
	c.state = Customer.State.TO_SEAT
	c._sit()
	c.trouble_at = -1.0
	if consuming:
		c.state = Customer.State.CONSUMING
		c.timer = 999.0


func _life(w: SaloonWorld) -> void:
	var life := w.get_node_or_null("SaloonLife") as SaloonLife
	check(life != null, "the world has its SaloonLife")
	if life == null:
		return
	check(not SaloonLife.enabled, "situations are off for the rest of the suite")
	Game.open_saloon()
	var a := w.spawn_customer("traveler")
	var b := w.spawn_customer("traveler")
	await r._frames(2)
	var t0: SaloonTable = w.tables[0]
	_seat(w, a, t0, 0)
	_seat(w, b, t0, 1, true)
	check(life.seated_customers().size() == 2 and life.chat_pair(life.seated_customers()).size() == 2, "two neighbours at a table can chat")
	check(life.run("chat"), "the chat runs")
	await r._frames(2)
	check(a._caption.text != "" or a.green, "the first line shows over a head")
	check(a.visual._glance != null and b.visual._glance != null, "they turn their heads to each other")
	check(life.gate.allowed("chat", life._now) == false, "a chat books its cooldown")
	var stains := Game.stains.size()
	check(life.run("clumsy") and Game.stains.size() == stains + 1 and life.crashes_today == 1, "a clumsy elbow leaves a stain")
	check(life.memory_lines().has(tr("LIFE_MEM_CRASH")), "the broken glass becomes a memory for later lines")
	# reactions to a crash and a dart
	life.gate.last.erase("crash")
	check(life.on_noise(a.global_position + Vector3(1, 0, 0)) >= 2, "a crash turns heads nearby")
	check(life.on_noise(a.global_position) == 0, "crash reactions have a cooldown")
	check(life.on_crowd(a.global_position, "great") >= 1, "a great dart gets the crowd's attention")
	# seat change: a free table elsewhere
	if w.tables.size() > 1:
		var moved := life._seat_mover(life.seated_customers())
		check(moved == a, "a patient waiting customer may change seats")
		var old := a.table
		check(life.run("seat_change") and a.table != old and a.state == Customer.State.ORDERING and a._moving, "he walks to another table with the same order")
	# the per-day cap of the clumsy situation
	life.gate._last_any = -1.0e9
	life.gate.last.erase("clumsy")
	life.run("clumsy")
	life.gate._last_any = -1.0e9
	life.gate.last.erase("clumsy")
	check(not life.gate.allowed("clumsy", life._now + 1000.0), "clumsy customers are capped per day")
	check(Game.day_ended.is_connected(life.new_day) or Game.day_ended.get_connections().size() > 0, "a new day resets the caps")
	life.new_day()
	check(life.gate.allowed("clumsy", life._now + 1000.0) and life.crashes_today == 0, "the next day starts fresh")
	# notice: furniture changes
	Game.layout_changed.emit()
	check(life.layout_news and life.run("notice") and not life.layout_news, "new furniture gets a comment once")
	# rivalry serial
	var rng := RandomNumberGenerator.new()
	check(SaloonLife.rivalry_round("amos_billy", rng) == 1, "a rivalry starts at round 1")
	Game.set_story_flag("rivalry_amos_billy_1")
	check(SaloonLife.rivalry_round("amos_billy", rng) == 2, "and remembers the rounds already played")
	for k: String in SaloonLife.POOLS:
		var key := "LIFE_%s_%d" % [k, int(SaloonLife.POOLS[k])]
		check(tr(key) != key, "line pool " + key)
	a.queue_free()
	b.queue_free()
	await r._frames(2)


func _darts(w: SaloonWorld) -> void:
	var d := w.level.get_node("Darts") as Darts
	var p := w.player
	d.start(p)
	await r._frames(2)
	check(d._rival != null and d._lefty_bubble != null and d._lefty_bubble.text != "", "Lefty greets the owner at the lane")
	check(d._score_hud != null and d._score_hud.text.contains("0"), "the running score shows on the HUD")
	var text := d.lefty_say("you_miss")
	check(text != "" and d._lefty_hud.text.contains(text) and d._rival.pose == CharacterVisual.Pose.LAUGH, "a miss makes Lefty laugh, in a bubble and on the HUD")
	d.you = [[60, "T20"], [60, "T20"], [60, "T20"]]
	d.rival = [[1, "1"], [0, "-"], [5, "5"]]
	Darts.streak = 0
	d._finish_leg()
	check(Darts.streak == 1 and Game.story_flag("darts_beat_lefty"), "a won leg is remembered (streak, story flag)")
	check(d._score_label.text.contains("180"), "the slate shows the leg")
	d.leave()
	check(d._rival == null and d._lefty_hud == null, "stepping off clears Lefty and the HUD")


func _cellar(w: SaloonWorld) -> void:
	var cel := w.get_node_or_null("SaloonCellar") as SaloonCellar
	check(cel != null and cel.regulars.size() == 3, "three named regulars at the card table")
	if cel == null:
		return
	check(cel.slate != null and cel.slate.text.contains(tr("CARDS_CH_TITLE")), "the challenge slate is on the wall")
	check(cel.rules != null and cel.rules.text != "", "the house rules slate")
	if w.ui:
		var tv := cel.talk_regular("abe")
		check(tv != null and tv.choice_texts().size() == 5 and tv.choice_texts().has(tr("CARDS_POKER")), "talking to Abe: blackjack, poker, duel, ask, leave")
		tv.pick(1)
		check(w.ui._modal_kind == "minigame", "playing opens the card table")
		w.ui.close_modal()
		await _casino(w, cel)


## The cellar casino's rules (scripts/data/gamble.gd).
func _gamble() -> void:
	check(Gamble.WHEEL.size() == 37 and Gamble.RED.size() == 18, "a single-zero wheel, 18 reds")
	check(Gamble.color_of(0) == "green" and Gamble.color_of(32) == "red" and Gamble.color_of(15) == "black", "pocket colours")
	check(Gamble.roulette_return("red", 32) == 2.0 and Gamble.roulette_return("red", 0) == 0.0, "red pays even money, never on zero")
	check(Gamble.roulette_return("green", 0) == 36.0 and Gamble.roulette_return("n17", 17) == 36.0 and Gamble.roulette_return("n17", 18) == 0.0, "zero and straight up pay 35 to 1")
	check(Gamble.roulette_return("even", 0) == 0.0 and Gamble.roulette_return("odd", 7) == 2.0 and Gamble.roulette_return("high", 19) == 2.0, "outside bets")
	check(Gamble.dice_return(9, 4) == 2.0 and Gamble.dice_return(4, 4) == 1.0 and Gamble.dice_return(3, 11) == 0.0, "dice: win, push, loss")
	# poker: categories, kickers, the wheel, the dealer's draw
	var royal := ["hearts_a", "hearts_k", "hearts_q", "hearts_j", "hearts_10"]
	var wheel := ["clubs_a", "hearts_2", "spades_3", "clubs_4", "diamonds_5"]
	var six_high := ["clubs_2", "hearts_3", "spades_4", "clubs_5", "diamonds_6"]
	var full := ["clubs_9", "hearts_9", "spades_9", "clubs_4", "diamonds_4"]
	var flush := ["spades_2", "spades_7", "spades_9", "spades_j", "spades_k"]
	var pair_k := ["clubs_k", "hearts_k", "spades_2", "clubs_7", "diamonds_9"]
	var pair_k_better := ["diamonds_k", "spades_k", "spades_3", "clubs_7", "diamonds_10"]
	var nothing := ["clubs_2", "hearts_5", "spades_8", "clubs_j", "diamonds_a"]
	check(Gamble.poker_score(royal)[0] == 8 and Gamble.poker_score(full)[0] == 6 and Gamble.poker_score(flush)[0] == 5 and Gamble.poker_score(wheel)[0] == 4,
		"poker: straight flush, full house, flush, the wheel is a straight")
	check(Gamble.poker_compare(six_high, wheel) == 1 and Gamble.poker_compare(full, flush) == 1 and Gamble.poker_compare(pair_k, pair_k_better) == -1,
		"poker: the wheel is the lowest straight, a full beats a flush, kickers split equal pairs")
	check(Gamble.poker_return(royal, full) == 2.0 and Gamble.poker_return(pair_k, pair_k) == 1.0 and Gamble.poker_return(nothing, pair_k) == 0.0, "poker pays even money, a tie splits")
	check(Gamble.dealer_discards(royal).is_empty() and Gamble.dealer_discards(pair_k) == [2, 3, 4] and Gamble.dealer_discards(nothing).size() == 3
		and not Gamble.dealer_discards(nothing).has(4), "the dealer stands pat on a made hand, keeps his pair, else his two highest")
	check(Gamble.blackjack_return(["hearts_a", "spades_k"], ["clubs_10", "clubs_9"]) == 2.5, "a natural pays 3 to 2")
	check(Gamble.blackjack_return(["hearts_k", "spades_q", "clubs_5"], ["clubs_10", "clubs_6", "hearts_k"]) == 0.0, "the owner's bust loses even if the dealer busts")
	check(Gamble.blackjack_return(["hearts_k", "spades_8"], ["clubs_10", "clubs_6", "hearts_k"]) == 2.0, "dealer bust pays")
	check(Gamble.blackjack_return(["hearts_k", "spades_8"], ["clubs_10", "clubs_8"]) == 1.0, "a tie is a push")
	check(Gamble.payout(25, 2.5) == 62 and Gamble.payout(25, 0.0) == 0, "payouts round down")
	for v in range(1, 7):
		check((GambleTable.face_up(v) * {1: Vector3.UP, 6: Vector3.DOWN, 2: Vector3.BACK, 5: Vector3.FORWARD, 3: Vector3.RIGHT, 4: Vector3.LEFT}[v]).is_equal_approx(Vector3.UP), "die face %d lands on top" % v)


## The three tables in the card room: each takes the camera, takes the stake, gives the cash back on a win.
func _casino(w: SaloonWorld, cel: SaloonCellar) -> void:
	for k: String in ["DiceSpot", "RouletteSpot", "CardSeat"]:
		check(cel.get_node_or_null(k) is Interactable, "%s at the casino" % k)
	check(cel.get_node_or_null("CardTable/CardDealer") != null and cel.get_node_or_null("Croupier") != null and cel.get_node_or_null("DicePlayer") != null, "dealer, croupier and Sam are there")
	for kind: String in ["dice", "roulette", "blackjack", "poker"]:
		Game.money = 200
		var t := GambleTable.open(w.ui, cel, kind)
		check(w.ui._modal_kind == "minigame" and t.cam.current, "%s: the camera sits at the table" % kind)
		t.all_in()
		check(t.stake == 200, "%s: all in stakes the whole cash" % kind)
		match kind:
			"dice": t.roll()
			"roulette":
				t.pick_bet("green")
				t.spin()
			"poker": t.poker_deal()
			_: t.deal()
		check(Game.money == 0 or Game.money == 200 or Game.money >= 400 or (kind == "roulette" and Game.money == 7200), "%s: everything bet, settled at once (cash %d)" % [kind, Game.money])
		w.ui.close_modal()
		await r._frames(2)
		check(w.player.camera.current, "%s: leaving gives the eye back" % kind)
	Game.money = 0
	var t2 := GambleTable.open(w.ui, cel, "dice")
	t2.roll()
	check(Game.money == 0 and t2.stake == 0, "no cash, no bet")
	w.ui.close_modal()
	await r._frames(2)
