class_name TumbleRoll
extends RefCounted
## Motion of a tumbleweed blown down the street (DayNight._tumbleweed): it rolls without slipping
## (spin = speed / radius, about the axis across its path), hops on the bumps with gravity and
## a little bounce, speeds up and slows down with the gusts and drifts a little across the wind.

const RADIUS := 0.34 ## tools/forge/families/nature.py tumbleweed
const GRAVITY := 7.5

var rng := RandomNumberGenerator.new()
var vy := 0.0       ## vertical speed of the hop
var heading := 0.0  ## drift angle off the wind (+x), radians
var speed := 0.0
var _phase := 0.0


func _init(seed_value := 0) -> void:
	rng.seed = seed_value
	_phase = rng.randf() * TAU


## Advances `node` (a tumbleweed whose origin is its centre) by `delta` seconds in a wind of 0..1.
func step(node: Node3D, delta: float, wind: float, t: float) -> void:
	var gust := 0.7 + 0.45 * sin(t * 0.9 + _phase) + 0.15 * sin(t * 2.3 + _phase * 2.0)
	speed = lerpf(speed, (2.0 + 4.5 * wind) * gust, minf(1.0, delta * 2.0))
	heading = clampf(heading + rng.randf_range(-0.6, 0.6) * delta, -0.35, 0.35)
	var dir := Vector3(cos(heading), 0.0, sin(heading))
	node.position += dir * speed * delta
	vy -= GRAVITY * delta
	node.position.y += vy * delta
	if node.position.y <= RADIUS:
		node.position.y = RADIUS
		# a bump: hop again (bigger hops in strong wind), otherwise settle with a small bounce
		vy = rng.randf_range(0.8, 2.2) * (0.6 + wind) if rng.randf() < 0.55 else maxf(0.0, -vy * 0.3)
	var axis := Vector3.UP.cross(dir).normalized()
	node.rotate(axis, speed / RADIUS * delta)
