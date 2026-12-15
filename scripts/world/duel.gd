class_name Duel
extends Cutscene
## Street duel against a troublemaker (incident option "duel"). The challenger taunts the player
## ("come on, get your best shot", heard by this player only), then the standoff on music_duel. At
## "DRAW!" the first to fire wins: interact draws (gun_unholster) and fires; drawing before the
## signal is a foul and loses. The music stops at the first shot. Result goes to Customer.resolve_incident.

static var P_SPOT := Town.at(Vector3(-4.0, 0, 7.5)) ## player, facing east down the street
static var O_SPOT := Town.at(Vector3(4.0, 0, 7.5))
const EYE := 1.62
const DRAW_TIME := 0.2 ## from the click to the shot (gun out of the holster)
const WEAPONS := ["weapon_schofield", "weapon_double_eagle", "weapon_model_29", "weapon_super_redhawk",
	"weapon_raging_judge", "weapon_desert_eagle"] ## the challenger's gun, at random (owner's pack)
const PLAYER_WEAPON := "weapon_schofield"

enum Phase { INTRO, STANDOFF, DRAW, DONE }

var customer: Node3D ## a Customer, or Mad Dog Mortimer (Raid.Raider): both have `visual` and resolve_incident()
var phase := Phase.INTRO
var rng := RandomNumberGenerator.new()
var opponent: CharacterVisual
var reaction := 0.5 ## challenger: seconds from DRAW! to his shot
var _draw_at := 0.0 ## seconds since the standoff began
var _t := 0.0
var _music: AudioStreamPlayer
var _gun: Node3D ## player's view model
var _draw_time := GunStock.draw_time() ## the best revolver owned draws faster
var _player_fires_at := -1.0


static func start(w: SaloonWorld, c: Node3D) -> Duel:
	var d := Duel.new(w)
	d.customer = c
	d.skippable = false
	w.add_child(d)
	d.run()
	return d


## Pure duel rule, kept testable: who fires first, and a draw before the signal is a foul.
## Returns "win", "lose" or "foul".
static func outcome(player_shot: float, draw_at: float, opponent_shot: float, draw := DRAW_TIME) -> String:
	if player_shot >= 0.0 and player_shot - draw < draw_at:
		return "foul"
	if player_shot >= 0.0 and player_shot <= opponent_shot:
		return "win"
	return "lose"


func run() -> void:
	if world.player.mount:
		world.player.dismount("", true)
	rng.randomize()
	reaction = rng.randf_range(0.42, 0.7)
	customer.visible = false
	customer.process_mode = Node.PROCESS_MODE_DISABLED
	opponent = CharacterVisual.new()
	var look: Dictionary = (customer.get("visual") as CharacterVisual).look
	opponent.apply_look(look)
	world.add_child(opponent)
	opponent.global_position = O_SPOT
	opponent.rotation.y = PI / 2.0 # facing west, towards the player
	opponent.pose = CharacterVisual.Pose.TALK
	var g: Node3D = load("res://assets/models/%s.glb" % WEAPONS[rng.randi() % WEAPONS.size()]).instantiate()
	g.visible = false
	g.name = "Gun"
	_orient_in_hand(g)
	opponent.hold(g)
	# taunt: close on the challenger, his line for this player only (not positional)
	_fade.color.a = 1.0
	bars(true, 0.01)
	var face := O_SPOT + Vector3(0, 1.7 * float(look.scale), 0)
	shot(O_SPOT + Vector3(-2.4, 1.55, 0.9), face, 2.8, O_SPOT + Vector3(-1.7, 1.6, 0.55), face)
	fade(false, 0.5)
	await wait(0.4)
	var voice := AudioStreamPlayer.new()
	voice.stream = load("res://assets/audio/voice_best_shot.wav")
	voice.bus = "SFX"
	add_child(voice)
	voice.play()
	say(tr("DUEL_TAUNT"))
	await wait(2.6)
	# standoff, first person
	opponent.pose = CharacterVisual.Pose.DUEL
	bars(false, 0.4)
	say("")
	_aim(P_SPOT + Vector3(0, EYE, 0), O_SPOT + Vector3(0, 1.3, 0))
	cam.fov = 48.0
	_gun = load("res://assets/models/%s.glb" % GunStock.duel_model()).instantiate()
	cam.add_child(_gun)
	_gun.position = Vector3(0.2, -0.7, -0.62) # below the frame until drawn
	_gun.rotation = Vector3(-0.12, 0.08, 0.0) # barrel towards the centre of the frame
	_music = music(self, "music_duel", true, -3.0)
	say(tr("DUEL_HINT"))
	_draw_at = rng.randf_range(3.0, 6.0)
	_t = 0.0
	phase = Phase.STANDOFF


## Gun model: barrel along its -Z; the hand bone points down the forearm (+Y), fingers forward.
func _orient_in_hand(g: Node3D) -> void:
	g.rotation = Vector3(PI / 2.0, 0.0, 0.0)
	g.position = Vector3(0.0, 0.07, 0.02)


func _process(delta: float) -> void:
	if phase != Phase.STANDOFF and phase != Phase.DRAW:
		return
	_t += delta
	if phase == Phase.STANDOFF and _t >= _draw_at:
		phase = Phase.DRAW
		say("")
		shout(tr("DUEL_DRAW"), UITheme.GOLD)
	var opp_shot := _draw_at + reaction
	if _player_fires_at >= 0.0 and _t >= _player_fires_at:
		_resolve(outcome(_player_fires_at, _draw_at, opp_shot, _draw_time))
	elif phase == Phase.DRAW:
		var gun: Node3D = opponent.find_child("Gun", true, false)
		if _t >= opp_shot - 0.25 and not gun.visible:
			gun.visible = true
			opponent.pose = CharacterVisual.Pose.AIM
			Game.sfx("gun_unholster", O_SPOT + Vector3(0, 1, 0), -6.0)
		if _t >= opp_shot and _player_fires_at < 0.0:
			_resolve("lose")


func _unhandled_input(event: InputEvent) -> void:
	if phase in [Phase.STANDOFF, Phase.DRAW] and _player_fires_at < 0.0 and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_player_fires_at = _t + _draw_time
		Game.sfx("gun_unholster", null, -2.0)
		var tw := _gun.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_gun, "position", Vector3(0.18, -0.2, -0.66), _draw_time * 0.9)


func _resolve(result: String) -> void:
	phase = Phase.DONE
	Cutscene.fade_out(_music, 0.05) # the music stops at the first shot
	Game.sfx("gunshot", null, 0.0)
	big.modulate.a = 0.0
	caption.modulate.a = 0.0
	if result == "win":
		_gun.create_tween().tween_property(_gun, "rotation:x", 0.25, 0.08) # recoil
		FX.burst(get_tree(), "dust", O_SPOT + Vector3(0, 1.2, 0))
		FX.blood(get_tree(), O_SPOT + Vector3(0, 1.3, 0), O_SPOT - P_SPOT, 2.0) # out of his back, away from the player
		opponent.pose = CharacterVisual.Pose.STAND
		var fall := opponent.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_interval(0.15)
		fall.tween_property(opponent, "rotation:x", -PI / 2.0, 0.55) # stiff as a plank, backwards
		StoryDirector.undertaker_measures(world, [O_SPOT + Vector3(3.2, 0, -2.4)], O_SPOT) # running gag (GDD 6)
		await wait(0.9)
		shout(tr("DUEL_WIN"), UITheme.GOLD)
		await wait(1.4)
		big.modulate.a = 0.0
		say(tr("GAG_CORNELIUS"))
		await wait(2.4)
	else:
		opponent.find_child("Gun", true, false).visible = true
		opponent.pose = CharacterVisual.Pose.AIM
		var flash := ColorRect.new()
		flash.color = Color(0.6, 0.05, 0.02, 0.55)
		flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		_layer.add_child(flash)
		flash.create_tween().tween_property(flash, "color:a", 0.0, 1.2)
		FX.blood(get_tree(), cam.global_position - cam.global_basis.z * 0.7, cam.global_basis.z, 1.0) # onto the lens
		var down := cam.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		down.tween_property(cam, "position:y", 0.35, 0.7)
		down.parallel().tween_property(cam, "rotation:z", 0.5, 0.7)
		await wait(0.9)
		shout(tr("DUEL_FOUL") if result == "foul" else tr("DUEL_LOSE"), UITheme.BRICK)
		say(tr("GAG_CORNELIUS_YOU"))
	await wait(2.2)
	await fade(true, 0.8)
	big.modulate.a = 0.0
	opponent.queue_free()
	customer.visible = true
	customer.process_mode = Node.PROCESS_MODE_INHERIT
	Game.notify(customer.call("resolve_incident", "duel_won" if result == "win" else "duel_lost"))
	world.player.global_position = P_SPOT + Vector3(0, 0.05, 0)
	world.player.rotation.y = -PI / 2.0
	finish_with_fade()
