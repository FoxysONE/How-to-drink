extends RefCounted
## CAPTURE_ONLY=casino (tests/capture.gd) -> docs/look/casino/: the card room casino (GambleTable): the room,
## Sam's dice mid-roll and landed, the roulette spinning and stopped, a blackjack hand dealt and played out.

var cap: Node


func _save(name: String) -> void:
	await RenderingServer.frame_post_draw
	cap.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(cap.OUT + name + ".png"))
	print("SHOT ", name)


func run(c: Node) -> void:
	cap = c
	cap.OUT = "res://docs/look/casino/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(cap.OUT))
	var world: SaloonWorld = cap.world
	var p := world.player
	Game.forced_hour = 21.0
	world._spawn_timer = 99999.0
	SaloonLife.enabled = false
	await cap._wait(1.0)
	var cel := world.get_node("SaloonCellar") as SaloonCellar
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = false
	await cap._shot("room", Vector3(-1.6, SaloonCellar.FLOOR_Y, -7.6), Vector3(3.0, -1.9, -9.0))
	await cap._shot("room_back", Vector3(4.4, SaloonCellar.FLOOR_Y, -5.2), Vector3(1.0, -1.9, -10.0))
	if world.ui is CanvasLayer: (world.ui as CanvasLayer).visible = true
	p.global_position = SaloonCellar.CARD_TABLE + Vector3(-1.6, 0.05, 0.0)
	Game.money = 500
	var t := GambleTable.open(world.ui, cel, "dice")
	t.stake = 100
	t.roll()
	await cap._wait(0.35)
	await _save("dice_rolling")
	await cap._wait(2.0)
	await _save("dice_result")
	world.ui.close_modal()
	await cap._wait(0.2)
	t = GambleTable.open(world.ui, cel, "roulette")
	t.pick_bet("black")
	t.stake = 50
	t.spin()
	await cap._wait(1.0)
	await _save("roulette_spinning")
	await cap._wait(3.6)
	await _save("roulette_result")
	world.ui.close_modal()
	await cap._wait(0.2)
	t = GambleTable.open(world.ui, cel, "blackjack")
	await cap._wait(0.3)
	await _save("blackjack_seat")
	t.all_in()
	t.deal()
	await cap._wait(3.0)
	await _save("blackjack_dealt")
	t.stand()
	await cap._wait(4.0)
	await _save("blackjack_result")
	t.set_process(false)
	await cap._cam_shot("blackjack_top", SaloonCellar.CARD_TABLE + Vector3(0, 1.2, 0.01), SaloonCellar.CARD_TABLE + Vector3(0, 0.8, 0))
	world.ui.close_modal()
	await cap._wait(0.2)
	Game.money = 300
	t = GambleTable.open(world.ui, cel, "poker")
	t.stake = 50
	t.poker_deal()
	await cap._wait(4.0)
	t.toggle_swap(0)
	t.toggle_swap(3)
	await cap._wait(0.3)
	await _save("poker_dealt")
	t.poker_draw()
	await cap._wait(4.0)
	await _save("poker_result")
	world.ui.close_modal()
