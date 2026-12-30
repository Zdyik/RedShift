extends RefCounted
## The cargo deck and the ramp, from art/hold.py. The parts are modelled in the ship's frame and stand in the
## outlines the collision already had, so nothing here moves anything a crew member can bump into.
const Bay = preload("res://scripts/bay_dressing.gd")
const CrewKit = preload("res://scripts/crew_kit.gd")
const LAYER := 4                      # inside the hull
const REACH := 70.                    # the ramp stands open to the hangar, so the hold shows from outside

static func build(root: Node3D) -> void:
	var hold := Node3D.new(); hold.name = "CargoDeck"; root.add_child(hold)
	var linings := _linings(true)
	for part in ["hold_stair", "hold_flank", "hold_deck", "hold_rack", "hold_side_s", "hold_side_p", "hold_fore", "hold_aft", "hold_floor"]:
		Bay.stand(hold, part, Transform3D.IDENTITY, linings, REACH).layers = LAYER
	_switchgear(hold)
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

# Only the habitable deck and the cargo installation use these finishes.
# The shipyard, props and other chapters still share their original coats.
const BRUSHED := 8
const BLASTED := 9
const PEEL := 10

static func _linings(workshop: bool) -> Dictionary:
	var paints := {}
	var white := Color("a8b2b5") if workshop else Color("b8bbb8")
	var finishes := [
		["white",white,.39 if workshop else .335,.035,PEEL],
		["graphite",Color("303942"),.47,.31,BLASTED],
		["alu",Color("9daab2"),.37,.82,BRUSHED],
		["steel",Color("9d9f9c"),.29,.86,BRUSHED],
		["galv",Color("7d8b94"),.43,.65,BLASTED],
		["orange",Color("cd601e"),.33,.08,PEEL]]
	if not workshop:
		finishes.append(["ceramic",Color("b5bbb9"),.345,.045,PEEL])
		finishes.append(["ink",Color.WHITE,.45,.18,BLASTED])
	for spec in finishes:
		paints[spec[0]] = Mats.sm("kestrel_lining", {"paint":spec[1], "gloss_roughness":spec[2],
			"metal_fraction":spec[3], "stock":spec[4], "workshop":workshop, "printed":spec[0]=="ink",
			"cabin_rgb":preload("res://assets/models/kestrel_bounce.res"),"cabin_gain":.86 if workshop else .64})
		if not workshop:
			paints[spec[0]].set_shader_parameter("plates",preload("res://assets/aboard/passage_marks.webp"))
	return paints

# Break the lower switchboard doors away from the chassis. Leave the
# displays, switches, existing louvres and access to the engineering bay clear.
static func _switchgear(root: Node3D):
	var kit := CrewKit.new()
	for side in [-1.,1.]:
		kit.at=Transform3D(Basis.IDENTITY,Vector3(2.27*side,0,16.085))
		for s in [-1.,1.]:
			kit.box("graphite",Vector3(s*.587,1.31,.26),Vector3(.044,2.37,.094))
			kit.box("steel",Vector3(s*.587,1.31,.311),Vector3(.018,2.29,.016))
			kit.box("dark",Vector3(s*.287,.197,.291),Vector3(.531,.12,.013))
			kit.box("alu",Vector3(s*.287,.204,.302),Vector3(.494,.077,.010))
			kit.box("steel",Vector3(s*.287,1.081,.295),Vector3(.501,.017,.012))
			kit.box("graphite",Vector3(s*.422,1.02,.294),Vector3(.171,.066,.014))
			kit.paper("earth" if s>0 else "48 v",Vector3(s*.422,1.02,.302),.047,Vector3.ZERO,true)
		kit.box("graphite",Vector3(0,1.142,.288),Vector3(1.13,.052,.044))
		kit.box("orange",Vector3(.417,1.144,.313),Vector3(.20,.017,.009))
		kit.box("dark",Vector3(0,.60,.289),Vector3(.012,.96,.013))
		kit.box("graphite",Vector3(0,2.464,.194),Vector3(1.26,.055,.266))
		for h in [2.625,3.29]:
			kit.box("galv",Vector3(0,h,.099),Vector3(1.09,.074,.04))
			for i in 5:
				kit.box("steel",Vector3(-.40+.19*i,h,.167),Vector3(.083,.038,.025))
		kit.paper("danger",Vector3(-.38,1.362,.291),.192,Vector3.ZERO,true)
	# Fit the inspection cover between the two T stiffeners at -4.10 and -3.50.
	kit.at=Transform3D(Basis.IDENTITY,Vector3(-3.80,0,16.095))
	kit.box("graphite",Vector3(0,1.52,.009),Vector3(.494,1.192,.022),Vector3.ZERO,.01)
	kit.box("galv",Vector3(0,1.52,.026),Vector3(.466,1.161,.021),Vector3.ZERO,.010)
	kit.box("graphite",Vector3(0,1.634,.044),Vector3(.422,.853,.016))
	kit.box("enamel",Vector3(0,1.634,.056),Vector3(.392,.825,.017))
	kit.paper("service",Vector3(-.03,1.834,.065),.321,Vector3.ZERO,true)
	kit.box("dark",Vector3(.14,1.445,.074),Vector3(.053,.15,.02))
	kit.box("steel",Vector3(.14,1.445,.092),Vector3(.021,.119,.026))
	for j in 6:
		kit.box("dark",Vector3(0,1.006+j*.029,.038),Vector3(.353,.015,.008))
	kit.place(root,"Switchgear",LAYER,24.,false)

## The corridor on the living deck (art/passage.py), in three lengths so the far end can drop detail.
static func passage(root: Node3D) -> void:
	var linings := _linings(false)
	for part in ["passage_fore", "passage_mid", "passage_aft"]:
		Bay.stand(root, part, Transform3D.IDENTITY, linings, 60.).layers = LAYER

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

# The passage kit is exported in vessel space. Store these short throws on
# the section carrying their lens so a cabin swap also hides its lighting.
static func _strip(ship: Node3D, segment: Node3D, at: Vector3, aim: Vector3, size: Vector2,
		tint: Color, energy: float, reach: float, fade: float) -> void:
	var lamp := AreaLight3D.new()
	lamp.transform = Transform3D(Basis.looking_at(aim.normalized(), Vector3.BACK if aim == Vector3.DOWN else Vector3.UP), at)
	lamp.area_size = size
	lamp.area_normalize_energy = true
	lamp.area_range = reach
	lamp.area_attenuation = 1.
	lamp.light_energy = energy
	lamp.light_color = tint
	lamp.light_specular = .96
	lamp.light_cull_mask = LAYER | Actor.CHAR_LAYER
	lamp.light_volumetric_fog_energy = 0.
	lamp.light_indirect_energy = 0.
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = fade
	lamp.distance_fade_length = 4.
	segment.add_child(lamp)
	ship.interior_lights.append(lamp)

static func _passage_lights(ship: Node3D) -> void:
	var systems: Node3D = ship.model.get_node("KestrelSystems")
	for entry in [["fore",-18.92],["mid",-5.],["aft",9.5]]:
		var wall := systems.get_node("passage_"+entry[0])
		_strip(ship,wall,Vector3(0.,6.945,entry[1]),Vector3.DOWN,
			Vector2(.58,1.52),Color(1.,.826,.647),3.05,3.62,19.)
	# Same runs as art/passage.py. Each span ends at a door or bulkhead.
	for run in [Vector3(-24.68,-19.98,2.),Vector3(-17.86,-6.06,5.),Vector3(-3.94,8.44,5.),Vector3(10.56,15.75,2.)]:
		for j in int(run.z):
			var z := lerpf(run.x,run.y,(j+.5)/run.z)
			var section := "fore" if z< -12.5 else ("mid" if z<2.2 else "aft")
			var wall := systems.get_node("passage_"+section)
			for side in [-1.,1.]:
				_strip(ship,wall,Vector3(side*1.144,4.065,z),Vector3(-side,-.25,0.),
					Vector2(.285,.021),Color(1.,.849,.649),.196,.95,5.6)

## Two soft rectangles of light where the battens are, one under the trusses and one under the landing. The
## model's point lamps stay on, turned down, as what comes back off the walls.
static func light(ship: Node3D, root: Node3D) -> void:
	for lamp in ship.interior_lights:
		if not lamp is OmniLight3D: continue
		var p: Vector3 = lamp.position
		if p.z < -24.: lamp.light_energy *= 1.5; continue
		if p.z < 16. and p.y > 6.6 and absf(p.x) < .5:
			lamp.light_color = Color(1., .962, .903)
			lamp.light_energy *= .63
			lamp.light_specular = .20
			continue
		# Recessed cove lamps wash the display, not the opposite bank of lockers.
		if p.z < 16. and p.y > 4. and absf(p.x) < 1.28:
			lamp.light_energy *= .53
			lamp.light_color = Color(.84, .931, 1.)
			lamp.light_specular = .13
			continue
		if p.y < 3.5 and p.z < 16.: lamp.light_energy *= .28; lamp.light_color = Color(.95, .97, 1.); lamp.shadow_enabled = false; lamp.light_specular = 0.; continue
		if p.z < 16.8: continue
		lamp.shadow_enabled = false; lamp.light_specular = 0.
		if p.y > 5.: lamp.light_energy *= .20; lamp.light_color = Color(1., .955, .90)
		elif p.z < 19.: lamp.light_energy *= .17; lamp.light_color = Color(.94, .97, 1.)
		else: lamp.light_energy *= .26; lamp.light_color = Color(1., .91, .80)
	_passage_lights(ship)
	for l in [[Vector3(0, 6.30, 25.3), Vector2(1.5, 11.8), 14.8, 9.5, Color(1., .97, .925)], [Vector3(-.95, 3.475, 17.92), Vector2(4.2, 1.05), 4.05, 6.2, Color(.856, .933, 1.)],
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
