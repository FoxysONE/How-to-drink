class_name Placing
extends RefCounted
## Lot 26 (owner: "put a held drink down on a table or counter where you look, with a sound").
## With a drink in hand and the crosshair on a flat top above knee height (a table, the bar, a crate, a shelf)
## and nothing there with its own prompt, E puts it down: the glass slides from the hand onto the spot and
## lands with the surface's tap (Contact). E on it takes it back (into the hand, or onto the tray).
## A set-down glass is also reactive: a thrown glass or a shoved barrel knocks it flying (ThrownItem).

const MIN_HEIGHT := 0.45 ## above the feet: never the floor
const MIN_GAP := 0.13    ## m between two set-down items
const MAX_PLACED := 16   ## the oldest goes when more are set down

static var placed: Array = [] ## set-down items (may hold freed ones: always is_instance_valid)


## Where the held drink would go: {"pos", "body"}, or {} when it cannot be put down here.
static func spot(p: Player) -> Dictionary:
	if p == null or p.mount or not (p.held in Game.DRINKS) or not p.ray.is_colliding():
		return {}
	var body := p.ray.get_collider() as CollisionObject3D
	if body == null or body is Placed or (body.collision_layer & 1) == 0: # interact-only boxes are not tables
		return {}
	if p.ray.get_collision_normal().y < 0.8:
		return {}
	var at := p.ray.get_collision_point()
	if at.y - p.global_position.y < MIN_HEIGHT:
		return {}
	for o in placed:
		if is_instance_valid(o) and o.global_position.distance_to(at) < MIN_GAP:
			return {}
	return {"pos": at, "body": body}


## E with nothing else to do: puts the held drink down where the player looks. Returns the set-down item or null.
static func try_place(p: Player) -> Placed:
	var s := spot(p)
	if s.is_empty():
		return null
	var id := p.held
	var vis: Node3D = p._held_visual
	var host: Node = p.get_parent()
	var item := Placed.new()
	item.drink = id
	host.add_child(item)
	item.global_position = s.pos
	item.rotation.y = p.rotation.y
	if vis and is_instance_valid(vis):
		p._held_visual = null # set_held must not tween it away: it is on the table now
		var xf := vis.global_transform
		var sc := xf.basis.get_scale()
		vis.get_parent().remove_child(vis)
		item.add_child(vis)
		vis.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
		var world_scale := Vector3.ONE if sc.x > 1.2 else sc # the hand shows glasses 1.6x: on a table, life size
		vis.scale = sc
		var tw := vis.create_tween().set_parallel()
		tw.tween_property(vis, "position", Vector3.ZERO, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(vis, "rotation", Vector3.ZERO, 0.16)
		tw.tween_property(vis, "scale", world_scale, 0.16)
		item.visual = vis
	var surface := Contact.surface_of(s.body, s.pos)
	item.landed_sound = surface
	item.get_tree().create_timer(0.16).timeout.connect(func() -> void:
		if is_instance_valid(item):
			Contact.play(Contact.item_kind(id), surface, item.global_position, 1.5))
	p.set_held("")
	placed.append(item)
	placed = placed.filter(func(o: Variant) -> bool: return is_instance_valid(o) and not (o as Node).is_queued_for_deletion())
	while placed.size() > MAX_PLACED:
		placed.pop_front().queue_free()
	return item


## A drink standing on a surface: E takes it back; a knock sends it flying (and maybe breaking).
class Placed extends Interactable:
	var drink := ""
	var visual: Node3D
	var landed_sound := ""

	func _init() -> void:
		collision_layer = 1 | 8 # world (a thrown glass can knock it over) and interact
		collision_mask = 0
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(0.16, 0.24, 0.16)
		cs.shape = b
		cs.position.y = 0.12
		add_child(cs)
		set_meta("react", self)
		prompt_fn = func(p: Player) -> String:
			if p.held == "" or p.held == "tray":
				return tr("PROMPT_TAKE") % tr(Game.DRINKS[drink].name) if drink in Game.DRINKS else ""
			return tr("PROMPT_HANDS_FULL")
		interacted.connect(_take)

	func _take(p: Node) -> void:
		var pl := p as Player
		if pl == null or not (pl.held == "" or pl.held == "tray"):
			return
		Game.sfx(Contact.pick("glass"), global_position, -14.0)
		pl.take_drink(drink)
		queue_free()

	## Knocked by something (a thrown glass, a pushed barrel): off it goes as a ThrownItem.
	func hit(impulse: Vector3, _at := Vector3.INF) -> void:
		if visual == null or not is_instance_valid(visual) or is_queued_for_deletion():
			return
		var v := impulse.limit_length(5.0) + Vector3.UP * 1.2
		ThrownItem.launch(visual, get_parent(), v, true, Contact.item_kind(drink))
		visual = null
		queue_free()
