extends Node
## Visual check of the new-game intro and a street duel: PNGs into docs/screenshots/42_*..44_*.
## Run: tools/cutscene_bench.ps1 (opens a window). The duel is played to a win, then to a loss.

const OUT := "res://docs/screenshots/"
var world: SaloonWorld


func _ready() -> void:
	Game.reset_new_game()
	Game.intro_pending = true
	world = load("res://scenes/game.tscn").instantiate()
	add_child(world)
	for t: Array in [[3.0, "42_intro_a_dawn"], [9.0, "42_intro_b_street"], [8.0, "42_intro_c_saloon"], [7.5, "42_intro_d_face"]]:
		await _wait(t[0])
		await _png(t[1])
	await _wait(5.0)
	await _png("42_intro_e_saddle") # the game starts in the saddle in front of the saloon
	print("MOUNTED ", world.player.mount != null)
	if OS.get_environment("INTRO_ONLY") != "":
		get_tree().quit()
		return
	Game.open_saloon()
	for result: String in ["win", "lose"]:
		var c := world.spawn_customer("troublemaker")
		await _wait(0.5)
		c.state = Customer.State.ROWDY # as after an incident
		var d := Duel.start(world, c)
		await _wait(1.6)
		await _png("43_duel_taunt")
		while d.phase != Duel.Phase.STANDOFF:
			await _wait(0.1)
		await _wait(1.0)
		await _png("43_duel_standoff")
		while d.phase == Duel.Phase.STANDOFF:
			await _wait(0.05)
		if result == "win":
			d._player_fires_at = d._t + Duel.DRAW_TIME # instant reflexes
			d._gun.position = Vector3(0.18, -0.2, -0.66)
		await _wait(0.35)
		await _png("44_duel_%s_shot" % result)
		if result == "lose": # close look at the challenger's gun in his hand
			var keep := d.cam.global_transform
			d._aim(Duel.O_SPOT + Vector3(-1.4, 1.5, -0.9), Duel.O_SPOT + Vector3(0, 1.35, 0))
			await _png("44_duel_gun_close")
			d.cam.global_transform = keep
		await _wait(1.0)
		await _png("44_duel_%s" % result)
		while is_instance_valid(d):
			await _wait(0.2)
		print("RESULT ", result, " money ", Game.money)
	get_tree().quit()


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func _png(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("SHOT ", name)
