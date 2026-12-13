class_name GunsmithInterior
## The gunsmith's shop (owner's concept sheet "ARMURERIE", town_gunsmith: 7.7 x 9.7 m room, "lots of
## weapons, so it needs room"). Behind the long glass counter (two units across the room, the register on
## top): the owner, the rifle rack, the ammunition shelf under the bull skull and the shotgun rack on the
## back wall, the stove under the chimney and the workbench on the -u wall. The customers' side: a
## rifle rack, a revolver board over ammunition crates on the -u wall; a shotgun rack and an ammunition
## shelf on the +u wall; the glass case with the six revolvers for sale and their price tags in the
## middle; barrels of long guns in the front corners, a target by the door, a red rug down the aisle.
## Facing the back wall the viewer's right is -u. tools/forge/families/gunsmith.py builds the props.


const OWNER_SPOT := Vector2(-1.4, 2.25)
const COUNTER_V := 3.3
const CASE := Vector2(1.0, 6.0) ## the revolvers' glass case (u, v), long side along v


static func furnish(b: Building) -> void:
	var hw := b.half_width()
	# behind the counter
	Interiors.put(b, "gunsmith_rifle_rack", Interiors.back_wall(b, -2.3), 0.0, Vector3(2.6, 2.15, 0.36))
	Interiors.put(b, "gunsmith_ammo_shelf", b.at(-0.15, 0.27), 0.0, Vector3(1.3, 2.1, 0.4))
	Interiors.put(b, "gunsmith_shotgun_rack", Interiors.back_wall(b, 1.5), 0.0, Vector3(1.9, 2.15, 0.36))
	Interiors.put(b, "bull_skull", Interiors.back_wall(b, -0.15, 2.65))
	Interiors.put(b, "barber_stove", b.at(2.7, 1.65), 0.0, Vector3(0.6, 1.0, 0.6)) # under the model's chimney
	Interiors.put(b, "gunsmith_workbench", b.at(-hw + 0.35, 1.5), Interiors.LEFT_WALL, Vector3(1.8, 0.95, 0.65))
	for u: float in [-2.6, -0.2]:
		Interiors.put(b, "gunsmith_counter", b.at(u, COUNTER_V), 0.0, Vector3(2.4, 1.0, 0.7))
	Interiors.put(b, "gunsmith_register", b.at(0.45, COUNTER_V - 0.08, 1.0), 0.0)
	# customers' side: racks and boards on both walls
	Interiors.put(b, "gunsmith_rifle_rack", Interiors.side_wall(b, false, 5.0), Interiors.LEFT_WALL, Vector3(2.6, 2.15, 0.36))
	Interiors.put(b, "gunsmith_ammo_crates", b.at(-hw + 0.4, 7.2), Interiors.LEFT_WALL, Vector3(1.3, 1.1, 0.7))
	Interiors.put(b, "gunsmith_gun_board", Interiors.side_wall(b, false, 7.2, 1.25), Interiors.LEFT_WALL)
	Interiors.put(b, "gunsmith_shotgun_rack", Interiors.side_wall(b, true, 4.6), Interiors.RIGHT_WALL, Vector3(1.9, 2.15, 0.36))
	Interiors.put(b, "gunsmith_ammo_shelf", b.at(hw - 0.24, 6.4), Interiors.RIGHT_WALL, Vector3(1.3, 2.1, 0.4))
	Interiors.put(b, "gunsmith_gun_barrel", b.at(hw - 0.55, 7.8), 0.4, Vector3(0.6, 1.0, 0.6))
	Interiors.put(b, "gunsmith_gun_barrel", b.at(-hw + 0.55, b.depth() - 0.7), 2.0, Vector3(0.6, 1.0, 0.6))
	Interiors.put(b, "gunsmith_target", Vector3(b.at(-2.95, 0).x, b.interior.position.y + 1.75, b.interior.position.z + Interiors.LINING + 0.02), PI)
	Interiors.put(b, "barber_rug", b.at(-1.2, 6.2, 0.025), PI / 2)
	# the goods: the six revolvers of the catalogue in the glass case, each with its price tag
	Interiors.put(b, "gunsmith_display_case", b.at(CASE.x, CASE.y), PI / 2, Vector3(1.7, 1.0, 0.7))
	var guns := GunStock.of_kind("revolver")
	for i in guns.size():
		var id: String = guns[i]
		var v := CASE.y - 0.68 + i * 0.27
		var g := Interiors.put(b, GunStock.ITEMS[id].model, b.at(CASE.x - 0.05, v, 0.72))
		g.name = "Goods_" + id
		g.rotation = Vector3(0, PI / 2, PI / 2) # lying on its side, barrel to -u
		var tag := Interiors.label(b, Interiors._t("GUN_TAG") % GunStock.price(id), b.at(CASE.x - 0.24, v, 1.015), 0.0, 40, Color("3b2416"))
		tag.name = "Tag_" + id
		tag.pixel_size = 0.0022
		tag.rotation = Vector3(-PI / 2, -PI / 2, 0) # flat on the glass, read from the aisle (-u side)
		tag.outline_size = 8
		tag.outline_modulate = Color("e8d8b4")
	# light over the counter and the case (the room lamps come from Interiors._shell)
	for p: Vector3 in [b.at(-1.4, COUNTER_V, 2.6), b.at(CASE.x, CASE.y, 2.6)]:
		var o := OmniLight3D.new()
		o.position = p
		o.light_color = Interiors.LAMP_COLOR
		o.light_energy = 0.8
		o.omni_range = 4.5
		o.distance_fade_enabled = true
		o.distance_fade_begin = 30.0
		o.distance_fade_length = 10.0
		b.interior_root.add_child(o)
		b.lights.append(o)
	# the owner behind the counter, facing the door
	var owner := CharacterVisual.make("shopkeeper", 5150)
	owner.name = "GunsmithOwner"
	owner.position = b.at(OWNER_SPOT.x, OWNER_SPOT.y)
	b.interior_root.add_child(owner)
	owner.pose = CharacterVisual.Pose.STAND
	Interiors.usable(b, b.at(-1.4, COUNTER_V), Vector3(4.8, 1.3, 1.0), "PROMPT_GUNSMITH", Interiors.service(b, "gunsmith"))
	Interiors.usable(b, b.at(CASE.x, CASE.y), Vector3(0.9, 1.2, 1.9), "PROMPT_GUNSMITH", Interiors.service(b, "gunsmith"))
	Interiors.owner_at(b, OWNER_SPOT.x, OWNER_SPOT.y - 0.5)
	Interiors.visit(b, [Vector2(-1.4, 4.4), Vector2(2.3, 5.2), Vector2(-2.2, 6.2), Vector2(2.2, 7.0)])
