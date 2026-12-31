extends RefCounted
## Hangar Bay 3 as it is built: cladding behind rails, cased columns, galleries, and offices with rooms in them.
## The modules come from art/hall.py. Everything of one kind in one stretch of wall is a single draw.
const CrewKit = preload("res://scripts/crew_kit.gd")
const BAY := 35.                       # clear length of wall between two columns, and the modules' length
const DECK := -175.                    # walking level of the galleries, station frame
const ROOMS := ["office_a", "office_b", "office_c"]
static var _made := {}
static var _room: ShaderMaterial
static var _glass: Array
var hall: Node3D

## Tinted for the offices, clear for the control gallery, where people have to see out.
static func glass(clear := false) -> ShaderMaterial:
	if not _glass: _glass = [Mats.sm("hall_glass", {}), Mats.sm("hall_glass", {"dark": .10, "smoke": Color(.06, .08, .085)})]
	return _glass[int(clear)]

## The module's mesh with its finishes on it, for a multi-mesh.
static func mesh(name: String) -> ArrayMesh:
	if _made.has(name): return _made[name]
	var parts := CrewKit.prop(name)
	var m: ArrayMesh = (parts[0][0] as ArrayMesh).duplicate()
	if name == "clad":
		# Without the levels of detail the importer made: they join ribs crosswise, and a wall of them looks torn.
		# solid.gdshader closes the ribs up with distance instead.
		m = ArrayMesh.new()
		for i in parts[0][0].get_surface_count(): m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts[0][0].surface_get_arrays(i))
	for p in parts:
		var mat: Material
		if p[2] == "room":
			if not _room: _room = Mats.sm("room", {})
			mat = _room
		elif p[2] == "hall_glass": mat = glass()
		elif p[2] == "clear_glass": mat = glass(true)
		else: mat = CrewKit.coat(p[2])
		m.surface_set_material(p[1], mat)
	_made[name] = m
	return m

func rows(name: String, at: Array, reach := 0., use: Array = []) -> void:
	if at.is_empty(): return
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = not use.is_empty()
	mm.mesh = mesh(name); mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		if use: mm.set_instance_custom_data(i, use[i])
	var mi := MultiMeshInstance3D.new(); mi.name = name.to_pascal_case(); mi.multimesh = mm
	# Real apertures live on the frame meshes, separate from the glass
	# and parallax room cards. Keep the blades and gallery guardrails in
	# the light pass even though the continuous wall uses cheap cladding.
	if name not in ["louvre_bank","gallery_deck","office_frame","control_frame","low_shutter"]:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if reach > 0.: mi.visibility_range_end = reach; mi.visibility_range_end_margin = 8.
	mi.lod_bias = 2.
	hall.add_child(mi)

## n modules of office side by side, their glass on the plane z = 0 of 'frame', starting at x = x0.
func offices(frame: Transform3D, x0: float, n: int, size := Vector3.ONE, seed := 0) -> void:
	var g := RandomNumberGenerator.new(); g.seed = 71 + seed
	var fronts := []; var kinds := [[], [], []]; var use := [[], [], []]
	for i in n:
		var xf := frame * Transform3D(Basis.from_scale(size), Vector3(x0 + (i + .5) * 7. * size.x, 0, 0))
		fronts.append(xf)
		var k := g.randi() % 3
		kinds[k].append(xf)
		# most are in use, some are down to their exit sign
		use[k].append(Color(g.randf_range(.55, .95) if g.randf() < .66 else g.randf_range(.02, .07), g.randf_range(.25, .8), 0, 0))
	rows("office_frame", fronts); rows("office_glass", fronts)
	for k in 3: rows(ROOMS[k], kinds[k], 0., use[k])

func build(dk: Node3D, half: float, floor_y: float, roof_y: float, z0: float, z1: float, bays: int) -> void:
	hall = Node3D.new(); hall.name = "Structure"; dk.add_child(hall)
	var pitch := (z1 - z0) / bays
	var face := half - .62
	for s in [-1., 1.]:
		var turn := Basis(Vector3.UP, -s * PI * .5)
		var feet := {"low_plain": [], "low_door": [], "low_shutter": []}
		var skin := []; var decks := []; var roofs := []; var posts := []; var ducts := []; var vents := []
		for i in bays:
			var z := z0 + (i + .5) * pitch
			var at := func(y: float, out := 0., size := Vector3.ONE) -> Transform3D: return Transform3D(turn * Basis.from_scale(size), Vector3(s * (face - out), y, z))
			feet[["low_door", "low_plain", "low_shutter"][(i * 2 + (1 if s > 0. else 0)) % 3]].append(at.call(floor_y))
			for r in 2: skin.append(at.call(floor_y + 5. + r * 12.3, 0., Vector3(1, 1.025, 1)))
			for r in 7: skin.append(at.call(DECK + 10.35 + r * 12.76, 0., Vector3(1, 1.0633, 1)))
			var front: Transform3D = at.call(DECK, 2.88)
			offices(front, -17.5, 5, Vector3.ONE, i * 2 + int(s > 0.))
			decks.append(front); roofs.append(front.translated_local(Vector3(0, 9.05, 0)))
			vents.append(at.call(-123., 0.)); for e in [-1., 1.]: ducts.append(at.call(-132.5, 0.).translated_local(Vector3(e * 15., 0, 0)))
			for e in [-1., 1.]: Kit.box(hall, Vector3(3.3, 10.4, .12), CrewKit.coat("panel"), Vector3(s * (face - 1.55), DECK + 4.7, z + e * 17.52), Vector3.ZERO, .02, false)
		for i in range(1, bays):
			for r in 11: posts.append(Transform3D(turn, Vector3(s * (half - 4.99), floor_y + r * 12., z0 + i * pitch)))
		for k in feet: rows(k, feet[k], 260.)
		# split along the hall so what is behind the camera is not drawn
		for part in [["clad", skin], ["gallery_deck", decks], ["gallery_roof", roofs], ["column", posts], ["riser", ducts], ["louvre_bank", vents]]:
			var near := []; var far := []
			for xf: Transform3D in part[1]: (near if xf.origin.z < (z0 + z1) * .5 else far).append(xf)
			rows(part[0], near); rows(part[0], far)
	# back wall: the same system either side of the concourse, and the traffic offices right across under the roof
	var skin := []; var feet := []; var doors := []; var decks := []; var roofs := []
	for s in [-1., 1.]:
		for k in 4:
			var x: float = s * (17.4 + 33. * (k + .5)); var wide := .944
			(doors if k == 1 else feet).append(Transform3D(Basis.from_scale(Vector3(.97, 1, 1)), Vector3(x, floor_y, z0 + .62)))
			for r in 3: skin.append(Transform3D(Basis.from_scale(Vector3(wide, .93, 1)), Vector3(x, floor_y + 5. + r * 11.16, z0 + .62)))
			var x2: float = s * 35. * (k + .5)
			for r in 3: skin.append(Transform3D(Basis.from_scale(Vector3(1, .85, 1)), Vector3(x2, -144. + r * 10.2, z0 + .62)))
			for r in 2: skin.append(Transform3D(Basis.from_scale(Vector3(1, 1.12, 1)), Vector3(x2, -102.6 + r * 13.5, z0 + .62)))
			decks.append(Transform3D(Basis.IDENTITY, Vector3(x2, -113.6, z0 + 3.5))); roofs.append(Transform3D(Basis.IDENTITY, Vector3(x2, -104.55, z0 + 3.5)))
		offices(Transform3D(Basis.IDENTITY, Vector3(0, -113.6, z0 + 3.5)), -140. if s < 0. else 0., 20, Vector3.ONE, 40 + int(s))
		offices(Transform3D(Basis.IDENTITY, Vector3(0, -166.3, z0 + 2.45)), -101. if s < 0. else 5., 14, Vector3(96. / 98., .778, .66), 60 + int(s))
	rows("low_plain", feet, 260.); rows("low_door", doors, 260.); rows("clad", skin); rows("gallery_deck", decks); rows("gallery_roof", roofs)
	# four columns a side: grey up to the control gallery, orange from there to the roof
	var grey := []; var hot := []
	for s in [-1., 1.]:
		for k in 4:
			var x: float = s * (30. + k * 30.)
			for r in 4: grey.append(Transform3D(Basis.IDENTITY, Vector3(x, floor_y + r * 12., z0 + 1.1)))
			for r in 5: hot.append(Transform3D(Basis.IDENTITY, Vector3(x, -143.5 + r * 12., z0 + 1.1)))
	rows("mast_grey", grey); rows("mast_orange", hot)
	var bays_ := []
	for k in 20: bays_.append(Transform3D(Basis.IDENTITY, Vector3(-95. + k * 10., -155., z0 + .42)))
	rows("control_frame", bays_); rows("control_glass", bays_)
	# front wall, beside the tunnel
	skin = []; feet = []
	for s in [-1., 1.]:
		for k in 3:
			var x: float = s * (62.6 + 27.4 * (k + .5) + 2.); var back := Basis(Vector3.UP, PI)
			feet.append(Transform3D(back * Basis.from_scale(Vector3(.80, 1, 1)), Vector3(x, floor_y, z1 - .62)))
			for r in 10: skin.append(Transform3D(back * Basis.from_scale(Vector3(.782, 1.035, 1)), Vector3(x, floor_y + 5. + r * 12.42, z1 - .62)))
	rows("low_plain", feet, 260.); rows("clad", skin)

## The glass needs to know where the hall is before it can reflect it. Called once the station has its place.
static func settle(station: Node3D) -> void:
	for clear in [false, true]: glass(clear).set_shader_parameter("to_hall", Projection(station.global_transform.affine_inverse()))
