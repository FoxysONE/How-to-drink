class_name TutorialArrow
extends Label3D
## First-day guide (Game.TUTORIAL): a bouncing gold marker over what the current step is about: a house keg,
## the OPEN sign by the door, the customer waiting for a drink. Hidden for the other steps and once the guide is done.

const KEG := Vector3(-3.85, 2.35, -3.6) ## over the first house tap (SaloonWorld.TAPS)
const SIGN := Vector3(1.75, 2.35, -0.2) ## over the OPEN / CLOSED sign
const LIFT := 2.4 ## over a customer's feet

var world: SaloonWorld
var _t := 0.0


func _init() -> void:
	text = "v"
	font_size = 160
	outline_size = 24
	modulate = Color("e8b64a")
	outline_modulate = Color("2b2724")
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	pixel_size = 0.003
	visible = false


## Where the marker points for `step`, Vector3.INF for none.
func target(step: String) -> Vector3:
	match step:
		"held":
			return world.level.to_global(KEG)
		"open":
			return world.level.to_global(SIGN) if Game.phase == Game.Phase.PREP else Vector3.INF
		"served":
			for c: Node in world.customers.get_children():
				if c is Customer and (c as Customer).state == Customer.State.ORDERING:
					return (c as Node3D).global_position + Vector3(0, LIFT, 0)
	return Vector3.INF


func _process(delta: float) -> void:
	_t += delta
	var step: String = Game.TUTORIAL[Game.tutorial] if Game.tutorial < Game.TUTORIAL.size() else ""
	var at := target(step) if step != "" and Game.event != "tornado" else Vector3.INF
	visible = at != Vector3.INF
	if visible:
		global_position = at + Vector3(0, absf(sin(_t * 3.0)) * 0.25, 0)
