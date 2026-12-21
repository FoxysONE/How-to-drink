extends Node
## The weed garden's numbers over 60 days, with the real Game functions (no world, no player):
##   tools/godot/Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/garden_balance.tscn
## The gardener waters every day, harvests and replants at once; `served` customers a day, Customer.weed_chance of them ask
## for a joint. One line per case, averages over RUNS starts. The extra drinks of the munchies are not counted.

const DAYS := 60
const RUNS := 20
const JOINT_PAID := 21 ## 16 $ and a usual tip


func _ready() -> void:
	print("BALANCE garden hide deal    strain  served | smell peak searches seized | made sold | net $/day")
	for served: int in [10, 20, 30]:
		for lv: int in [1, 2, 3]:
			for hide: int in [0, 1, 2]:
				for deal: String in ["", "refused", "paid"]:
					_case(lv, hide, deal, "cactus", served)
	for strain: String in Game.WEED_STRAINS:
		_case(1, 0, "", strain, 20)
	get_tree().quit()


func _case(lv: int, hide: int, deal: String, strain: String, served: int) -> void:
	var sum := {"smell": 0.0, "peak": 0.0, "searches": 0, "seized": 0, "made": 0, "sold": 0, "net": 0.0}
	for run in RUNS:
		Game.reset_new_game()
		Game.day = 4 + run * 100
		Game.money = 100000
		Game.upgrades = {"garden": lv, "garden_hide": hide}
		Game.weed_deal = deal if deal != "" else "none" # "none": no offer yet, and it never comes
		var r := RandomNumberGenerator.new()
		r.seed = run
		for d in DAYS:
			for i in Game.garden_beds():
				sum.made += Game.garden_harvest(i)
				if Game.plot_stage(Game.garden_plot(i)) == "" and Game.buy_seed(strain):
					Game.garden_plant(i, strain)
				Game.garden_water(i)
			for c in served:
				if r.randf() < Customer.weed_chance() and Game.roll_joint():
					Game.earn(JOINT_PAID, 0)
					Game.joint_sold(JOINT_PAID)
					sum.sold += 1
			Game.day += 1
			Game.garden_overnight()
			if Game.amos_day == Game.day:
				sum.searches += 1
				sum.seized += int(Game.amos_report.seized)
			sum.smell += Game.smell
			sum.peak = maxf(sum.peak, Game.smell)
		sum.net += Game.money - 100000
	var n := float(RUNS * DAYS)
	print("BALANCE   %d     %d   %-7s %-8s  %2d    | %5.1f %4.0f  1 per %4.1f d  %4.1f | %4.1f %4.1f | %6.1f" % [lv, hide, deal, strain, served,
		sum.smell / n, sum.peak, n / maxf(1.0, sum.searches), sum.seized / maxf(1.0, sum.searches), sum.made / n, sum.sold / n, sum.net / n])
