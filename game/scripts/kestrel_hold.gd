extends RefCounted
## The cargo deck and the ramp, from art/hold.py. The parts are modelled in the ship's frame and stand in the
## outlines the collision already had, so nothing here moves anything a crew member can bump into.
const Bay = preload("res://scripts/bay_dressing.gd")
const CrewKit = preload("res://scripts/crew_kit.gd")
const LAYER := 4                      # inside the hull
const REACH := 70.                    # the ramp stands open to the hangar, so the hold shows from outside

static func build(root: Node3D) -> void:
	var hold := Node3D.new(); hold.name = "CargoDeck"; root.add_child(hold)
	for part in ["hold_stair", "hold_flank", "hold_deck", "hold_rack", "hold_side_s", "hold_side_p", "hold_fore", "hold_aft", "hold_floor"]:
		Bay.stand(hold, part, Transform3D.IDENTITY, {}, REACH).layers = LAYER
	# painted edges of the walkway
	var lines := []
	for s in [-1., 1.]:
		lines.append(Transform3D(Basis.from_scale(Vector3(.10, .003, 5.4)), Vector3(s * 1.60, .0022, 19.2)))
		lines.append(Transform3D(Basis.from_scale(Vector3(.10, .003, 9.4)), Vector3(s * 3.50, .0022, 27.0)))
	Kit.multi(hold, Kit.unit_box(), Mats.sm("floor_paint", {"colour": Color(.80, .56, .10), "worn": .3}), lines, false)

## The engine room (art/engine.py): everything but the sight tube, the console hoods and what the crew left out.
static func engine_room(root: Node3D) -> void:
	var room := Node3D.new(); room.name = "EngineRoom"; root.add_child(room)
	for part in ["reactor_stand", "engine_side_s", "engine_side_p", "engine_boards_s", "engine_boards_p", "engine_overhead", "engine_floor", "engine_ends"]:
		Bay.stand(room, part, Transform3D.IDENTITY, {}, 46.).layers = LAYER
	for s in [-1., 1.]:
		for z in [4., 8.5, 13.]:
			var turn := Basis(Vector3.UP, -s * PI * .5)
			Bay.stand(room, "circulator", Transform3D(turn, Vector3(s * 5.14, 2.39, z)), {}, 40.).layers = LAYER
			Bay.stand(room, "console_desk", Transform3D(turn, Vector3(s * 4.75, 0, z)), {}, 40.).layers = LAYER

## The corridor on the living deck (art/passage.py), in three lengths so the far end can drop detail.
static func passage(root: Node3D) -> void:
	for part in ["passage_fore", "passage_mid", "passage_aft"]:
		Bay.stand(root, part, Transform3D.IDENTITY, {}, 60.).layers = LAYER

## Side consoles of the bridge, on the footprints of the blocks that stood for them.
static func bridge(root: Node3D) -> void:
	var kit := CrewKit.new()
	for s in [-1., 1.]:
		for i in 2:
			var turn := Basis(Vector3.UP, -s * PI * .5); var at := Vector3(s * [6.54, 6.01][i], 4., [-27., -29.6][i])
			Bay.stand(root, "console_desk", Transform3D(turn * Basis.from_scale(Vector3(.98, .862, 1.10)), at), {}, 40.).layers = LAYER
			kit.at = Transform3D(turn, at + Vector3(-s * .40, 1.30, 0)); kit.add("console_hood")
			kit.box("screen%d" % [[6, 2], [7, 4]][int(s > 0.)][i], Vector3(0, 0, .006), Vector3(1.34, .67, .02), Vector3.ZERO, 0.)
	kit.at = Transform3D.IDENTITY
	kit.place(root, "BridgeConsoles", LAYER, 40.)

static func ramp(leaf: Node3D) -> void:
	var skin := {}
	Bay.stand(leaf, "ramp_leaf", Transform3D.IDENTITY, skin, 90.).layers = 1 | LAYER
	var foot := leaf.find_child("RAMP_EXT*", true, false) as Node3D
	if foot: Bay.stand(foot, "ramp_toe", Transform3D.IDENTITY, skin, 90.).layers = 1 | LAYER

## Two soft rectangles of light where the battens are, one under the trusses and one under the landing. The
## model's point lamps stay on, turned down, as what comes back off the walls.
static func light(ship: Node3D, root: Node3D) -> void:
	for lamp in ship.interior_lights:
		if not lamp is OmniLight3D: continue
		var p: Vector3 = lamp.position
		if p.z < -24.: lamp.light_energy *= 1.5; continue
		if absf(p.x) < .5 and p.y > 6.6 and p.z < 16.: lamp.light_color = Color(1., .965, .915); continue
		if p.y < 3.5 and p.z < 16.: lamp.light_energy *= .28; lamp.light_color = Color(.95, .97, 1.); lamp.shadow_enabled = false; lamp.light_specular = 0.; continue
		if p.z < 16.8: continue
		lamp.shadow_enabled = false; lamp.light_specular = 0.
		if p.y > 5.: lamp.light_energy *= .20; lamp.light_color = Color(1., .955, .90)
		elif p.z < 19.: lamp.light_energy *= .30; lamp.light_color = Color(.94, .97, 1.)
		else: lamp.light_energy *= .26; lamp.light_color = Color(1., .91, .80)
	for l in [[Vector3(0, 6.30, 25.3), Vector2(1.5, 11.8), 17., 9.5, Color(1., .97, .925)], [Vector3(-.6, 3.475, 17.75), Vector2(5.4, 1.15), 5.2, 6.2, Color(.965, .98, 1.)],
			[Vector3(-2.25, 3.50, 8.), Vector2(.4, 14.), 12.5, 6., Color(1., .975, .94)], [Vector3(2.25, 3.50, 8.), Vector2(.4, 14.), 12.5, 6., Color(1., .975, .94)]]:
		var a := AreaLight3D.new(); a.name = "Battens"; a.position = l[0]; a.rotation = Vector3(-PI * .5, 0, 0)
		a.area_size = l[1]; a.area_normalize_energy = true; a.area_range = l[3]; a.area_attenuation = 1.
		a.light_energy = l[2]; a.light_color = l[4]; a.light_specular = .8; a.light_volumetric_fog_energy = 0.; a.light_indirect_energy = 1.
		a.light_cull_mask = LAYER | Actor.CHAR_LAYER; a.shadow_caster_mask = LAYER | Actor.CHAR_LAYER
		a.shadow_enabled = true; a.shadow_bias = .04; a.shadow_normal_bias = 1.; a.shadow_blur = 1.6
		a.distance_fade_enabled = true; a.distance_fade_begin = 34.; a.distance_fade_length = 6.
		root.add_child(a); ship.interior_lights.append(a)
	# what comes back up off the deck: without it every ceiling in here is a black lid
	for b in [[Vector3(-2.7, .8, 3.6), 0.55], [Vector3(2.7, .8, 3.6), 0.55], [Vector3(-2.7, .8, 12.4), 0.55], [Vector3(2.7, .8, 12.4), 0.55], [Vector3(-1.2, .9, 18.2), .35], [Vector3(0, 1.1, 22.6), .5], [Vector3(0, 1.1, 28.4), .5]]:
		var o := Kit.omni(root, b[0], Color(1., .975, .94), b[1], 8.5)
		o.light_cull_mask = LAYER; o.light_specular = 0.; o.omni_attenuation = .9; o.light_volumetric_fog_energy = 0.; o.light_indirect_energy = 0.
		o.distance_fade_enabled = true; o.distance_fade_begin = 26.; o.distance_fade_length = 6.
		ship.interior_lights.append(o)
