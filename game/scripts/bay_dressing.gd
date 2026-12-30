extends RefCounted
## What a working hangar needs and Bay 3 only hinted at: something for the wall to stand on, fittings the light
## comes out of, and the ground equipment for the ship that is parked there. Models from art/bay.py.
## Everything here stands where its job is: power at the nose of the ship, tools under the open cowl, chocks at the
## skids, extinguishers within reach of fuel, containers on their marks.
const CrewKit = preload("res://scripts/crew_kit.gd")
const LIVERY := ["freight_rust", "freight_blue", "freight_grey", "olive", "freight_sand"]
const TARE := ["tare", "freight"]
const NEAR := 95.                      # beyond this the wall furniture is a line a pixel or two high

## One prop as its own mesh, so the levels of detail the importer made are kept. Copies share mesh and
## materials and are drawn together.
static func stand(parent: Node, name: String, xf := Transform3D.IDENTITY, repaint := {}, range_end := 0.) -> MeshInstance3D:
	var parts := CrewKit.prop(name)
	var mi := MeshInstance3D.new(); mi.name = name; mi.mesh = parts[0][0]; mi.transform = xf
	for part in parts: mi.set_surface_override_material(part[1], repaint[part[2]] if repaint.has(part[2]) and repaint[part[2]] is Material else CrewKit.coat(repaint.get(part[2], part[2])))
	if range_end > 0.: mi.visibility_range_end = range_end; mi.visibility_range_end_margin = 6.
	parent.add_child(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	CrewKit.shade(mi, CrewKit.prop(name + "_shade")[0][0], range_end)
	return mi

## The tow tractor's lamps are off until somebody switches them on (bay_ops.gd).
static func tractor(parent: Node3D, unit: int) -> void:
	var lamp: ShaderMaterial = Mats.lamp(Color(1., .95, .86), 5.).duplicate()
	lamp.set_shader_parameter("energy", .03)
	parent.set_meta("lamps", lamp)
	stand(parent, "tug", Transform3D.IDENTITY, {"lamp_flood": lamp})
	var kit := CrewKit.new()
	for side in [-1., 1.]:
		kit.paper("tow limit", Vector3(side * 1.1915, 1.16, .62), .20, Vector3(0, 90. * side, 0), true)
	kit.paper("freight", Vector3(0, 1.38, 2.0745), .10, Vector3(0, 0, 0), true)
	kit.place(parent, "Labels", 1, 30., false)

static func container(parent: Node3D, k: int) -> void:
	stand(parent, "container", Transform3D.IDENTITY, {"paint": LIVERY[(k * 7 + k / 3) % LIVERY.size()]})
	var kit := CrewKit.new()
	kit.paper(TARE[0], Vector3(.95, 2.04, 1.2062), .27, Vector3.ZERO, true)
	kit.paper(TARE[1], Vector3(-.95, 2.04, -1.2062), .27, Vector3(0, 180, 0), true)
	kit.place(parent, "Plates", 1, 45., false)

## A row of light fittings from a to b instead of one endless glowing bar.
static func fittings(parent: Node3D, a: Vector3, b: Vector3, size: Vector3, gap: float, mat: Material) -> void:
	var run := a.distance_to(b); var along := (b - a) / run
	var long_ := maxf(size.x, maxf(size.y, size.z)); var n := int((run + gap) / (long_ + gap))
	var step := (run - long_) / maxf(n - 1, 1)
	var at := []
	for k in n: at.append(Transform3D(Basis.IDENTITY, a + along * (long_ * .5 + k * step)))
	Kit.multi(parent, Geo.rbox(size, .02), mat, at, false)

## Kerb, drain, rub rails, services and column bases round the hall.
static func walls(dk: Node3D, x: float, floor_y: float, z0: float, bays: int, pitch: float, loading = null) -> void:
	# a bay is 34 m of wall between two 6 m columns
	var kinds := []
	for kind in 3:
		if loading: await loading.step()
		var kit := CrewKit.new(loading, "bay_wall_%d" % kind)
		for k in 11:
			var z := (k - 5) * 3.06
			if kind == 0 and k == 6 or kind == 2 and absi(k - 5) < 2: continue          # a door, a shutter (art/hall.py)
			kit.add("kerb", Vector3(z, 0, 0)); kit.add("rub_rail", Vector3(z, 0, 0))
		if kind == 0:
			kit.add("service_point", Vector3(-13.6, .22, .16)); kit.add("hose_reel", Vector3(12.2, 1.72, .15))
			kit.paper("hydraulic", Vector3(-13.9, 2.36, .42), .13, Vector3.ZERO, true)
		if kind == 1:
			kit.add("fire_cart", Vector3(-15.1, 0, .98), 8.); kit.add("fire_cart", Vector3(15.2, 0, .98), -6.)
			kit.paper("keep clear", Vector3(-15.1, 2.02, .008), .34, Vector3.ZERO, true)
		if kind == 2:
			for s in [-1., 1.]: kit.add("bollard", Vector3(s * 3.0, 0, 1.5))
			kit.add("service_point", Vector3(-14.4, .22, .16)); kit.add("service_point", Vector3(-12.7, .22, .16)); kit.add("hose_reel", Vector3(13.4, 1.62, .15))
			kit.paper("48 v", Vector3(-14.7, 2.36, .42), .13, Vector3.ZERO, true); kit.paper("earth", Vector3(-13.0, 2.36, .42), .13, Vector3.ZERO, true)
		kinds.append(kit)
	var foot := CrewKit.new(loading, "bay_column")
	for s in [-1., 1.]:
		foot.add("column_foot", Vector3(s * 1.5, 0, 0))
		foot.at = Transform3D(Basis(Vector3.UP, s * PI * .5), Vector3(s * 3., 0, -2.2)); foot.add("column_foot"); foot.at = Transform3D.IDENTITY
	kinds.append(foot)
	for i in kinds.size():
		if loading: await kinds[i].flush_parts(loading)
		kinds[i] = kinds[i].place(dk, "Wall", 1, NEAR)
	var body := Kit.collision_body(dk)
	for s in [-1., 1.]:
		var face := Basis(Vector3.UP, -s * PI * .5)
		for i in bays + 1:
			var z := z0 + i * pitch
			if i > 0 and i < bays:
				_put(dk, kinds[3], Transform3D(face, Vector3(s * (x - 5.), floor_y, z)))
				Kit.box_part(body, Vector3(s * (x - 5.6), floor_y + .22, z), Vector3(1.6, .44, 6.2))
			if i < bays:
				_put(dk, kinds[(i * 2 + (1 if s > 0. else 0)) % 3], Transform3D(face, Vector3(s * (x - .80), floor_y, z + pitch * .5)))
				Kit.box_part(body, Vector3(s * (x - .85), floor_y + .6, z + pitch * .5), Vector3(.5, 1.2, pitch - 6.))
	for one: MeshInstance3D in kinds: dk.remove_child(one); one.free()

static func _put(dk: Node3D, one: MeshInstance3D, xf: Transform3D) -> void:
	var mi := one.duplicate() as MeshInstance3D; mi.transform = xf
	dk.add_child(mi)

## The Kestrel's stand. Loads wait beside the ramp, power and tools are on the side away from the walk to the
## concourse, and the way out in front of the ramp stays clear.
static func berth(dk: Node3D, pad: Vector3) -> void:
	# The extended plate now carries the entire service area, including
	# the cargo grid, wheels, loose cable, paperwork and collision shapes.
	var root := Node3D.new(); root.name = "Berth3"; root.position = pad; dk.add_child(root)
	var solid := Kit.collision_body(root)
	var put := func(name: String, p: Vector3, yaw: float, paint := {}, box := Vector3.ZERO, mid := Vector3.ZERO):
		var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), p)
		stand(root, name, xf, paint, 120.)
		if box != Vector3.ZERO: Kit.box_part(solid, xf * (Vector3(0, box.y * .5, 0) + mid), box, xf.basis)
		return xf
	# consignment for the hold: two rows on the mark, one still to be checked off
	var load_ := [[Vector3(11.2, 0, 42.6), 1.5, "freight_sand"], [Vector3(12.62, 0, 42.64), -1., "freight_sand"], [Vector3(11.25, 0, 44.6), .5, "olive"], [Vector3(11.94, 1.26, 43.5), 91.5, "freight_rust"], [Vector3(14.5, 0, 45.2), 24., "freight_blue"]]
	for c in load_: put.call("freight_crate", c[0], c[1], {"paint": c[2]}, Vector3(1.2, 1.25, 1.6))
	var power: Transform3D = put.call("ground_power", Vector3(10.4, 0, 35.2), 168., {}, Vector3(1.3, 1.3, 2.2))
	preload("res://scripts/berth_works.gd").power_cart(root, power)
	var steps: Transform3D = put.call("steps", Vector3(13.4, 0, 17.4), 196., {}, Vector3(1.1, 2.0, 1.35))
	preload("res://scripts/berth_works.gd").inspection_light(root, steps)
	put.call("tool_cabinet", Vector3(11.3, 0, 20.4), 62., {}, Vector3(.95, 1., .5))
	put.call("trestle", Vector3(9.6, 0, 18.4), 20.)
	put.call("drip_tray", Vector3(8.2, 0, 15.6), 8.)
	put.call("fire_cart", Vector3(7.4, 0, 38.4), -160., {}, Vector3(.5, 1.3, .5))
	put.call("cone", Vector3(9.3, 0, 40.9), 0.); put.call("cone", Vector3(16.2, 0, 41.2), 30.); put.call("cone", Vector3(16.4, 0, 47.1), 12.); put.call("cone", Vector3(9.4, 0, 46.9), 50.)
	for g in [Vector3(-4., 0, 11.8), Vector3(4., 0, 11.8)]:
		for s in [-1., 1.]: put.call("chock", g + Vector3(.1 * s, 0, 1.45 * s), 90. + s * 90.)
	# Approximate bounce from the illuminated deck rings. Broad panels
	# face up so only the underside receives a soft, grazing reflection.
	_return_light(root, "Fore", Vector3(-2.85,.12,-15.75), Color("afcfee"))
	_return_light(root, "Mid", Vector3(3.2,.12,7.33), Color("ffc896"))
	_return_light(root, "Aft", Vector3(-2.7,.12,23.84), Color("b4d7ec"))
	var kit := CrewKit.new()
	kit.paper("freight", Vector3(11.2, .66, 43.4175), .16, Vector3.ZERO, true)
	kit.at = Transform3D(Basis(Vector3.UP, deg_to_rad(24.)), Vector3(14.5, 0, 45.2)); kit.paper("inspect", Vector3(-.36, .70, .8165), .15, Vector3.ZERO, true); kit.paper("list", Vector3(.12, 1.2035, .1), .30, Vector3(-90, 0, 12), false, .02)
	kit.at = power
	kit.paper("gpu 3", Vector3(-.635, .953, -.461), .16, Vector3(0, -90, 0), true)
	kit.paper("48 v", Vector3(.635, .953, -.461), .14, Vector3(0, 90, 0), true)
	for i in [2,3,4]:
		var c: Array = load_[i]
		kit.at = Transform3D(Basis(Vector3.UP,deg_to_rad(c[1])),c[0])
		for s: float in [-1.,1.]:
			kit.paper("tare", Vector3(s*.603,.376,.148), .062, Vector3(0,90*s,0), true)
			kit.paper("freight", Vector3(.134,.339,s*.804), .219, Vector3(0,0 if s>0 else 180,0), true)
	kit.at = Transform3D.IDENTITY
	kit.place(root, "Labels", 1, 40., false)
	# the marked rectangle the load stands in
	var lines := []
	for l in [[Vector3(12.8, .006, 40.8), Vector3(7.0, .004, .10)], [Vector3(12.8, .006, 47.2), Vector3(7.0, .004, .10)], [Vector3(9.3, .006, 44.), Vector3(.10, .004, 6.5)], [Vector3(16.3, .006, 44.), Vector3(.10, .004, 6.5)]]:
		lines.append(Transform3D(Basis().scaled(l[1]), l[0]))
	Kit.multi(root, Kit.unit_box(), Mats.sm("floor_paint", {"colour": Color(.80, .78, .72), "worn": .3}), lines, false)

static func _return_light(parent: Node3D, section: String, pos: Vector3, tint: Color) -> void:
	var lamp := AreaLight3D.new()
	lamp.name = "PlateReturn" + section
	lamp.transform = Transform3D(Basis(Vector3.RIGHT, PI * .5), pos)
	lamp.area_size = Vector2(8.6, 3.5)
	lamp.area_normalize_energy = true
	lamp.area_range = 15.
	lamp.area_attenuation = .74
	lamp.light_color = tint
	lamp.light_energy = 5.
	lamp.light_specular = .18
	lamp.light_indirect_energy = 0.
	lamp.light_volumetric_fog_energy = 0.
	lamp.light_cull_mask = Vessel.OUTSIDE_MASK
	parent.add_child(lamp)
