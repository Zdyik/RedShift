class_name RingCity
extends Node3D
## The inside of the ring around Dock 3, built in station space (this node sits at the station origin):
##   * the TRADE CANYON (middle layer): a 428 m wide street running round the ring, cliffs of shops and decks on
##     both sides, sky bridges, a monorail, hover traffic, crowds; the floor visibly curves up into the distance
##   * the RESIDENTIAL TERRACE (inner layer): homes stepped up both sides of a long park, under a glass roof,
##     with the far side of the ring hanging 7 km overhead and shuttles crossing the hollow
## Both street decks are continuous over their full built arcs.

const AY := Station.AY
# trade canyon
const Finish=preload("res://scripts/relay_finish.gd")
const TF := 3810.0            # floor radius  (y -50 at the bottom)
const TC := 3612.0            # ceiling radius (y 148)
const TZ0 := 330.0            # street edges (cliff faces)
const TZ1 := 1468.0
const TRADE_MID := (TZ0+TZ1)*.5
const T_SPAN := 39.0          # degrees built each way
const WALK_T := T_SPAN          # degrees walkable each way
const LEVELS := [0.0, 30.0, 62.0, 96.0, 130.0, 198.0]   # deck heights above the canyon floor
# residential terrace
const LF := 3570.0            # floor radius (y 190)
const LG := 3397.0            # glass roof
const LZ0 := 300.0
const LZ1 := 1468.0
const HOME_MID := (LZ0+LZ1)*.5
const PZ0 := 362.0            # park strip between the housing
const PZ1 := 498.0
const L_SPAN := 34.5            # a whole number of slabs either side, so the floor you see is the one you stand on
const WALK_L := L_SPAN
const STEP := 1.5             # degrees per segment
const CHUNK := 6.0            # degrees per merged mesh

var st: Station
## Each street deck has its own node, so the one you are not on can be hidden (see tick).
var canyon: Node3D
var terrace: Node3D
var host: Node3D
var street                    # relay_street.gd: everything swept, strung or projected over the canyon
var transit                   # relay_transit.gd: Line 3, its trains and stations
var waves := preload("res://scripts/water_field.gd").new()
const Crowd = preload("res://scripts/relay_crowd.gd")
const District = preload("res://scripts/relay_district.gd")
var M := {}
var batches := {}
var pt := {}
var rng := RandomNumberGenerator.new()
var zone := ""
var t := 0.0
# moving things
var cars: MultiMeshInstance3D
var car_lanes: Array = []     # {"h", "z", "dir", "spd", "n", "phase"}
var people_t: Node3D
var people_l: Node3D
var shuttles: Array = []      # {"n", "a", "b", "dur", "t0"}
var portal_ships: Array = []
const StreetLights = preload("res://scripts/relay_street_lights.gd")
var lamps := StreetLights.new()
var canyon_fill: DirectionalLight3D
var terrace_fill: DirectionalLight3D
var terrace_sun: DirectionalLight3D
var terrace_bounce: DirectionalLight3D
const MASK := 0xFFFFF & ~4

# ================================================================== helpers
static func A(phi_deg: float, r: float, z: float) -> Vector3:
	return Station.ring_at(deg_to_rad(phi_deg), r, z)

static func Tf(phi_deg: float, r: float, z: float) -> Transform3D:
	return Transform3D(Station.ring_basis(deg_to_rad(phi_deg)), A(phi_deg, r, z))

## The decks are flat slabs, one per STEP, not a true circle. Radius of the slab under a given angle.
const PAVING := 0.2           # street paving above the canyon floor
static func deck_r(phi_deg: float, floor_r: float) -> float:
	return floor_r / cos(deg_to_rad(phi_deg - STEP * roundf(phi_deg / STEP)))

func _key(mat: String, phi: float) -> String:
	return "%s|%d" % [mat, int(floor((phi + 90.0) / CHUNK))]

func _st(key: String) -> SurfaceTool:
	if not batches.has(key):
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches[key] = s
	return batches[key]

## UV carries metres from the middle of each face and UV2 the face size (x negative on the two ends),
## so fittings and cloth can be drawn to scale on merged meshes.
static func box_into(s: SurfaceTool, T: Transform3D, size: Vector3) -> void:
	var h := size * 0.5
	var faces := [[Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)],
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)]]
	for f in faces:
		var n: Vector3 = f[0]; var u: Vector3 = f[1]; var v: Vector3 = f[2]
		var c := n * h
		var uu := u * h; var vv := v * h
		var p0 := T * (c - uu - vv); var p1 := T * (c + uu - vv); var p2 := T * (c + uu + vv); var p3 := T * (c - uu + vv)
		var nn := (T.basis * n).normalized()
		var su := absf(u.dot(size)); var sv := absf(v.dot(size))
		s.set_normal(nn)
		s.set_uv2(Vector2(-su if absf(n.dot(size)) > maxf(su, sv) else su, sv))
		for c4 in [[p0, -1, -1], [p2, 1, 1], [p1, 1, -1], [p0, -1, -1], [p3, -1, 1], [p2, 1, 1]]:
			s.set_uv(Vector2(su * 0.5 * c4[1], sv * 0.5 * c4[2])); s.add_vertex(c4[0])

## A box in the ring frame at angle phi: 'h' metres above the floor radius rf, centred at axial z,
## size = (along the ring, up, axial). off moves it in the local frame.
var _slabs := preload("res://scripts/relay_occlusion.gd").new()

func put(mat: String, phi: float, rf: float, h: float, z: float, size: Vector3, off := Vector3.ZERO) -> void:
	var T := Tf(phi, rf - h, z)
	T.origin += T.basis * off
	box_into(_st(_key(mat, phi)), T, size)
	if size.y >= 10. and mat in ["deckway", "floor"]:
		_slabs.panel(T.origin, size, T.basis)

## A shop sign in the air: one cell of the 4 x 6 sheet assets/ui/signs/holo_shops.png (same order as SHOP_NAMES).
func shop_sign(phi: float, h: float, z: float, side: float, dx: float, cell: int) -> void:
	var T := Tf(phi, TF - h, z - side * 0.145)
	T.origin += T.basis * Vector3(dx, 0, 0)
	var right := T.basis.x * (1.0 if side < 0.0 else -1.0)
	var s := _st(_key("signs", phi))
	var c := Vector2(cell % 4, (cell / 4) % 6)
	s.set_normal(right.cross(T.basis.y))
	for c4 in [[-1, -1], [1, 1], [1, -1], [-1, -1], [-1, 1], [1, 1]]:
		s.set_uv((c + Vector2(c4[0] * 0.5 + 0.5, 0.5 - c4[1] * 0.5)) / Vector2(4, 6))
		s.add_vertex(T.origin + right * 4.4 * c4[0] + T.basis.y * 1.1 * c4[1])

func _flush() -> void:
	for key in batches:
		var mat: String = str(key).split("|")[0]
		var s: SurfaceTool = batches[key]
		var mesh := s.commit()
		var mi := MeshInstance3D.new(); mi.mesh = mesh; mi.material_override = M[mat]
		mi.extra_cull_margin = 4.0
		if mat in ["sky", "glow_c", "glow_w", "shop0", "shop1", "shop2", "shop3", "shop4", "signs", "glass", "lamp", "water"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(mi)
	batches.clear()
	_slabs.install(host)

func _mats() -> void:
	M["floor"] = Finish.material("relay_plaza",3)
	M["deckway"] = Finish.material("relay_floor",2)

	M["paving"] = Finish.material("relay_paving",3)
	M["home"] = Mats.sm("relay_home",{"storey":3.8,"bay":5.1,"lit":.24})
	M["truss"] = Mats.solid(Color(0.10, 0.12, 0.15), 0.4, 0.5)
	M["dark"] = Mats.solid(Color(0.12, 0.12, 0.13), 0.45, 0.6)
	M["lamp"] = Mats.sm("relay_lamp", {"tint": Color(1.0, 0.86, 0.66), "power": 2.2, "baked": true})
	var shop_cols := [Color(1.,.55,.22),Color(.18,.68,1.),Color(1.,.24,.42),Color(.16,.92,.66),Color(.62,.50,1.)]
	for i in 5:
		M["shop%d" % i] = Finish.material("relay_city",2, {"floor_r":TF,"housing":false,"shop":true,"display_tint":shop_cols[i]})
	M["signs"] = Mats.sm("relay_holo", {"art": load("res://assets/ui/signs/holo_shops.png"), "energy": 1.15, "lines": 420.0, "depth": 0.0})
	M["pier"] = Mats.sm("relay_matte")
	var gm := StandardMaterial3D.new(); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.albedo_color = Color(0.7, 0.85, 0.95, 0.12); gm.roughness = 0.05; gm.metallic = 0.3; gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	M["glass"] = gm
	M["grass"] = Mats.sm("relay_meadow", {"floor_r": LF})

# ================================================================== build
func build(station: Station, loading = null) -> void:
	st = station
	rng.seed = 404
	_mats()
	canyon = Node3D.new(); canyon.name = "TradeCanyon"; add_child(canyon)
	terrace = Node3D.new(); terrace.name = "Terrace"; add_child(terrace)
	lamps.name = "StreetLights"
	add_child(lamps)
	host = canyon
	if loading: await loading.step(0.22)
	await _canyon(loading)
	_flush()
	if loading: await loading.step(0.25)
	host = terrace
	_terrace()
	_flush()
	if loading: await loading.step(0.27)
	host = self
	_collision()
	if loading: await loading.step(0.28)
	districts=load("res://scripts/relay_biomes.gd").new()
	add_child(districts)
	await districts.build(self, loading)
	if loading: await loading.step(0.37)
	routes=load("res://scripts/relay_atrium.gd").new()
	add_child(routes)
	await routes.build(self, loading)
	if loading: await loading.step(0.40)
	blocks=load("res://scripts/relay_blocks.gd").new()
	add_child(blocks)
	await blocks.build(self, loading)
	if loading: await loading.step(0.55)
	await routes.add_galleries(loading)
	if loading: await loading.step(0.56)
	_traffic()
	if loading: await loading.step(0.57)
	_crowds()
	if loading: await loading.step(0.58)
	_hollow_shuttles()
	_portal_traffic()
	# area fills: a soft 'sky' from the canyon ceiling, and daylight scatter under the terrace glass
	canyon_fill = DirectionalLight3D.new(); canyon_fill.light_color = Color(0.66, 0.74, 1.0); canyon_fill.light_energy = 0.0
	# A broad bank in the sky vault rakes across the road. Canopies and
	# bridges occlude it, including when the ring curves away from Dock 3.
	canyon_fill.light_cull_mask = MASK
	canyon_fill.shadow_caster_mask = MASK
	canyon_fill.light_specular = .14
	canyon_fill.light_angular_distance = 1.15
	canyon_fill.shadow_enabled = st.detail > .9
	canyon_fill.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	canyon_fill.directional_shadow_max_distance = 57.
	canyon_fill.directional_shadow_split_1 = .26
	canyon_fill.directional_shadow_blend_splits = true
	canyon_fill.shadow_bias = .025
	canyon_fill.shadow_normal_bias = .52
	canyon_fill.shadow_opacity = .59
	canyon_fill.light_volumetric_fog_energy=.27
	add_child(canyon_fill)
	terrace_fill = DirectionalLight3D.new(); terrace_fill.light_color = Color(0.62, 0.78, 1.0); terrace_fill.light_energy = 0.0
	# skylight scattered by the glass, from the side the sun doesn't reach, so the shaded homes aren't black
	terrace_fill.basis = Basis.looking_at(Vector3(0.15, -0.55, 0.82).normalized(), Vector3.UP); terrace_fill.light_cull_mask = MASK; terrace_fill.shadow_enabled = false; terrace_fill.light_specular = 0.1
	terrace_fill.light_volumetric_fog_energy=.12
	add_child(terrace_fill)
	# The terrace's daylight. Mirrors on the hub bring it in low and late, the way people asked for it: long
	# shadows from the trees and the roof ribs. It has a shadow range of its own, so the park is not cut in two.
	terrace_sun = DirectionalLight3D.new(); terrace_sun.light_color = Color(1.0, 0.80, 0.56); terrace_sun.light_energy = 0.0
	terrace_sun.basis = Basis.looking_at(Vector3(0.72, -0.66, -0.27).normalized(), Vector3.FORWARD)
	terrace_sun.light_cull_mask = MASK; terrace_sun.light_specular = 0.3; terrace_sun.light_angular_distance = 0.8
	terrace_sun.shadow_enabled = st.detail > 0.5
	terrace_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	terrace_sun.directional_shadow_max_distance = 170.0; terrace_sun.directional_shadow_split_1 = 0.22
	terrace_sun.directional_shadow_blend_splits = true
	terrace_sun.shadow_bias = .034
	terrace_sun.shadow_normal_bias = .68
	terrace_sun.shadow_opacity = .97
	terrace_sun.light_volumetric_fog_energy=1.54 if st.detail>.8 else 1.
	add_child(terrace_sun)
	# What the lawns and warm walls throw back up: without it the undersides of leaves and eaves go black.
	terrace_bounce = DirectionalLight3D.new(); terrace_bounce.light_color = Color(0.92, 0.84, 0.55); terrace_bounce.light_energy = 0.0
	terrace_bounce.basis = Basis.looking_at(Vector3(-0.25, 0.92, 0.2).normalized(), Vector3.FORWARD)
	terrace_bounce.light_cull_mask = MASK; terrace_bounce.shadow_enabled = false; terrace_bounce.light_specular = 0.0
	terrace_bounce.light_volumetric_fog_energy=.0
	add_child(terrace_bounce)

# ------------------------------------------------------------------ trade canyon
const SHOP_NAMES := ["NOODLE MOON", "ORBITAL OPTICS", "KESSARI TEA", "SPIN CLINIC", "CHART & COMPASS", "RELAY RAMEN", "ZERO-G TAILOR",
	"BLUE HOUR", "PARTS & SPARES", "HOLO ARCADE", "GRAVITY GYM", "SALT & STAR", "PAWN · CREDIT", "SEED BANK", "CAPSULE HOTEL", "TRAM LINE 3",
	"COLONY POST", "FRESH FISH (VAT)", "DUMPLINGS", "LUCKY CAT", "REPAIRS", "MED · 24H", "BOOKS (PAPER!)", "LONG-HAUL INSURANCE"]
const ADS := ["TIME-LAG INSURANCE · PROTECT THE ONES YOU LEAVE BEHIND", "HIGH COUNCIL · TOGETHER ACROSS TIME", "VISIT THE OUTER COLONIES*   *service suspended",
	"RELAY TRANSIT · LINE 3 EVERY 2 MIN", "KESSARI LEAF · TASTE OF HOME", "LETTERS FORWARD · WRITE TO THE FUTURE"]

func _canyon(loading = null) -> void:
	var spots := {"bridges": [], "planters": [], "stands": [], "lamps": [], "seats": []}
	var w := TF * deg_to_rad(STEP) + 1.2
	var n := int(T_SPAN * 2.0 / STEP)
	for k in n + 1:
		if loading: await loading.step()
		var phi := -T_SPAN + k * STEP
		var near := absf(phi) < 14.0
		var vnear := absf(phi) < 7.0
		# floor and ceiling
		put("deckway", phi, TF, -6.0, TRADE_MID, Vector3(w, 12.0, TZ1-TZ0+60.))
		put("deckway", phi, TF, 0.1, TRADE_MID, Vector3(w, 0.2, TZ1 - TZ0 - 20.0))
		# lane lights, joints and the glow of the shops are in the floor's own finish: relay_floor.gdshader
		# the two cliffs: terraced decks stepping back as they rise
		for side: float in [-1.0, 1.0]:
			var face := TZ0 if side < 0 else TZ1        # street face of level 0
			for li in LEVELS.size() - 1:
				var h0: float = LEVELS[li]; var h1: float = LEVELS[li + 1]
				# 'side' points into the cliff, '-side' toward the street; each level sets back 9 m
				var fz: float = face + side * (li * 9.0)
				# walls, deck edges, sky, tram rail and bridges are swept in one piece each: relay_street.gd
				if li > 0 and near:
					put("glass", phi, TF, h0 + 0.6, fz - side * 11.2, Vector3(w, 1.2, 0.06))
				# shopfronts along the bottom of every level
				if near or li == 0:
					var mods := 8
					for m in mods:
						var dx := -w * 0.5 + (m + 0.5) * w / mods
						var si := rng.randi() % 5
						var hh := 7.5 if li == 0 else 5.0
						if li > 0:
							put("shop%d" % si, phi, TF, h0 + hh * 0.5 + 0.2, fz - side * 0.3, Vector3(w / mods - 2.2, hh, 0.3), Vector3(dx, 0, 0))
							put("pier", phi, TF, h0 + hh * 0.5, fz - side * 0.35, Vector3(1.5, hh + 1.4, 0.8), Vector3(dx - w / mods * 0.5, 0, 0))
						if rng.randf() < 0.75:
							# three draws kept so the seeded street stays as it was
							rng.randi(); rng.randf()
							if vnear and li == 0: rng.randf()
							# clear of the lift tower
							if li > 0 or absf(phi) > WALK_T: shop_sign(phi, h0 + hh + (2.6 if li == 0 else 0.4), fz - side * (7.0 if li == 0 else 4.6), side, dx, (k * 7 + m * 5 + li * 11 + (13 if side > 0 else 0)) % 24)
						if li == 0 and near and rng.randf() < 0.45: rng.randi()
				else:
					put("shop%d" % (k % 5), phi, TF, h0 + 2.6, fz - side * 0.3, Vector3(w, 4.8, 0.3))
			# occasional tower rising out of the decks, and lit vertical seams
			if rng.randf() < 0.35:
				for draw in 5: rng.randf()          # five draws kept: the walls cover what stood here
		# sky bridges across the street
		if k % 3 == 1:
			var bh: float = [30.0, 62.0, 96.0, 46.0][k % 4]
			spots.bridges.append(Tf(phi, TF - bh, 430.0))
		# street furniture near the walkable stretch: planters with trees, stalls, benches, lamps
		if absf(phi) < 14.5:
			for j in 4:
				var pz: float = [372.0, 405.0, 455.0, 488.0][j]
				var dx2 := rng.randf_range(-w * 0.4, w * 0.4)
				if j == 1 or j == 2:
					rng.randf(); for draw in 2: rng.randf()
					spots.planters.append(Tf(phi, TF - PAVING, pz).translated_local(Vector3(dx2, 0, 0)))
				else:
					# market stall: counter, posts, coloured canopy and a lit sign strip
					var ai := rng.randi() % 3
					rng.randi()
					# the bay beside the lift is a full storefront: relay_market.gd. The draws above keep the seeded street intact.
					if absf(phi) > 0.01 or j > 0:
						spots.stands.append(Tf(phi, TF - PAVING, pz).translated_local(Vector3(dx2, 0, 0)))
				spots.lamps.append(Tf(phi, TF - PAVING, TZ0 + 18.0 + 164.0 * float(j % 2)).translated_local(Vector3(-w * 0.25 + j * w * 0.17, 0, 0)))
				spots.seats.append(Tf(phi, TF - PAVING, pz + 6.0).translated_local(Vector3(dx2 * 0.5, 0, 0)))
		# billboards on the upper cliffs: one image per ADS line
		if k % 5 == 2 and absf(phi) < 24.0:
			var side2 := -1.0 if (k / 5) % 2 == 0 else 1.0
			var fz2: float = (TZ0 if side2 < 0 else TZ1) + side2 * 27.0 - side2 * 1.2
			var board := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(56.0, 14.0); board.mesh = qm
			board.material_override = Mats.sm("relay_holo", {"art": load("res://assets/ui/signs/holo_ad%d.png" % ((k / 5) % ADS.size())), "energy": 1.1, "lines": 110.0, "depth": 0.012})
			board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			board.transform = Tf(phi, TF - 112.0, fz2 - side2 * 9.0)
			if side2 > 0: board.rotate_object_local(Vector3.UP, PI)
			host.add_child(board)
	street = preload("res://scripts/relay_street.gd").new()
	await street.build(self, canyon, spots, loading)
	# anchors (station local)
	pt["canyon_lift"] = A(0.0, TF, TZ0 + 6.0)
	pt["canyon_arrive"] = A(0.0, TF - 0.1, TZ0 + 10.0)
	# the lift against the south cliff at phi = 0: relay_market.gd _lift()
	pt["seed_stall"] = A(4.0, TF, 455.0)
	pt["food_stall"] = A(-3.0, TF, 405.0)
	pt["canyon_view"] = A(0.0, TF - 1.7, 430.0)

# ------------------------------------------------------------------ residential terrace
func _terrace() -> void:
	# The shell of the park: floors, glass, and the massing of the homes. What grows, runs and lives in it is
	# relay_garden.gd.
	var w := LF * deg_to_rad(STEP) + 1.2
	var wg := LG * deg_to_rad(STEP) + 0.6
	var n := int(L_SPAN * 2.0 / STEP)
	var H := LF - LG    # floor to glass
	for k in n + 1:
		var phi := -L_SPAN + k * STEP
		put("floor", phi, LF, -5.0, HOME_MID, Vector3(w, 10.0, LZ1 - LZ0 + 40.0))
		# lawns either side of the middle walk, and a walk along each row of homes. All but flush with the floor.
		put("grass", phi, LF, -0.02, (PZ0 + 430.0) * 0.5, Vector3(w, 0.12, 430.0 - PZ0))
		put("grass", phi, LF, -0.02, (430.0 + PZ1) * 0.5, Vector3(w, 0.12, PZ1 - 430.0))
		put("paving", phi, LF, 0.05, 430.0, Vector3(w, 0.1, 10.0))
		put("paving", phi, LF, 0.05, PZ0 + 1.0, Vector3(w, 0.1, 10.0))
		put("paving", phi, LF, 0.05, PZ1 - 1.0, Vector3(w, 0.1, 10.0))
		# glass roof with ribs and mullions
		put("glass", phi, LF, H, HOME_MID, Vector3(wg, 0.2, LZ1 - LZ0))
		put("truss", phi, LF, H - 1.5, HOME_MID, Vector3(1.4, 3.0, LZ1 - LZ0), Vector3(-wg * 0.5, 0, 0))
		for mz in [352.0,404.0,456.0,508.0,560.,612.,664.,716.,768.,820.,872.,924.,976.,1028.,1080.,1132.,1184.,1236.,1288.,1340.,1392.,1444.]:
			put("truss", phi, LF, H - 0.8, mz, Vector3(wg, 1.6, 0.7))
		for side: float in [-1.0, 1.0]:
			var wz := LZ0 if side < 0 else LZ1
			if phi==STEP and side<0.:
				# Split the bulkhead at the atrium passage.
				for part in gate_parts(w,LF):
					put("home",phi,LF,H*.5,wz-6.,Vector3(part.y,H,12.),Vector3(part.x,0,0))
			else:put("home", phi, LF, H * 0.5, wz + side * 6.0, Vector3(w, H, 12.0))
			# Housing and lifts occupy the former solid bands out to the hull.
	var cp := 1.2
	var tp := -2.0
	# lift head on the park's south edge
	var T0 := Tf(0.0, LF, PZ0 - 3.0)
	for b in [[Vector3(8.0, 12.0, 4.0), Vector3(0, 6.0, -2.0), "dark"]]:   # doors and sign: relay_market.gd terrace_doors()
		var Tb := T0; Tb.origin += T0.basis * b[1]
		box_into(_st(_key(b[2], 0.0)), Tb, b[0])
	pt["terrace_lift"] = A(0.0, LF, PZ0 + 2.0)
	pt["terrace_arrive"] = A(0.0, LF - 0.1, PZ0 + 5.0)
	pt["cafe"] = A(cp, LF, PZ0 + 18.0)
	pt["telescope"] = A(tp, LF, 471.5)
	pt["bench_view"] = A(tp, LF, 474.0)
	pt["far_side"] = Station.ring_at(PI, Station.R_IN, 430.0)
	pt["garden"] = A(3.5, LF, 440.0)

# ------------------------------------------------------------------ collision (walkable stretches only)
var blocks
var districts
var routes
const Levels=preload("res://scripts/relay_levels.gd")

static func gate_parts(width:float,radius:float)->Array:
	var x:=Levels.GATE_X-radius*deg_to_rad(STEP)
	return [Vector2((x-4.-width*.5)*.5,width*.5+x-4.),Vector2((x+4.+width*.5)*.5,width*.5-x-4.)]

func _collision() -> void:
	var body := StaticBody3D.new(); add_child(body)
	var add := func(T: Transform3D, size: Vector3, surface: String = "stone"):
		var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = size; cs.shape = bs; cs.transform = T; body.add_child(cs)
		if surface != "stone": cs.set_meta(&"impact_surface",surface)
	# canyon floor, the shopfront line on both sides, and end barriers
	var n := int(WALK_T * 2.0 / STEP)
	var w := TF * deg_to_rad(STEP) + 1.0
	for k in n + 1:
		var phi := -WALK_T + k * STEP
		add.call(Tf(phi, TF + 1.0, TRADE_MID), Vector3(w, 2.0, TZ1 - TZ0 + 20.0))
		# the paving stands 0.2 m proud of the deck: without its own slab, feet sink into it
		add.call(Tf(phi, TF - PAVING * 0.5, TRADE_MID), Vector3(w, PAVING, TZ1 - TZ0 - 20.0))
		for side: float in [-1.0, 1.0]:
			if side<0. and phi==STEP:
				for part in gate_parts(w,TF):add.call(Tf(phi,TF-6.,TZ0-2.).translated_local(Vector3(part.x,0,0)),Vector3(part.y,12.,4.))
			else:add.call(Tf(phi, TF - 6.0, (TZ0 - 2.0) if side < 0 else (TZ1 + 2.0)), Vector3(w, 12.0, 4.0))
	for e: float in [-1.0, 1.0]:
		add.call(Tf(e * (WALK_T + STEP * 0.5), TF - 10.0, TRADE_MID), Vector3(2.0, 20.0, TZ1 - TZ0))
	# lift tower
	add.call(Tf(0.0, TF - 15.0, TZ0 + 2.0), Vector3(12.0, 30.0, 6.0), "metal")
	# terrace floor and the house fronts either side of the park
	n = int(WALK_L * 2.0 / STEP)
	w = LF * deg_to_rad(STEP) + 1.0
	for k in n + 1:
		var phi := -WALK_L + k * STEP
		add.call(Tf(phi, LF + 1.0, HOME_MID), Vector3(w, 2.0, LZ1 - LZ0 + 2.0))
		# The first residential band is open. The path behind it reaches the next shell.
		add.call(Tf(phi, LF + .03, 430.), Vector3(w, .14, PZ1 - PZ0), "green")
		for path_z in [PZ0 + 1., 430., PZ1 - 1.]:
			add.call(Tf(phi, LF, path_z), Vector3(w, .2, 10.))
		if phi==STEP:
			for part in gate_parts(w,LF):add.call(Tf(phi,LF-6.,LZ0-3.).translated_local(Vector3(part.x,0,0)),Vector3(part.y,12.,6.))
		else:add.call(Tf(phi, LF - 6.0, LZ0 - 3.0), Vector3(w, 12.0, 6.0))
		add.call(Tf(phi, LF - 6.0, LZ1 + 3.0), Vector3(w, 12.0, 6.0))
	for e: float in [-1.0, 1.0]:
		add.call(Tf(e * (WALK_L + STEP * 0.5), LF - 10.0, HOME_MID), Vector3(2.0, 20.0, LZ1 - LZ0 + 3.))

# ================================================================== things that move
static func _fairing(stations:Array,z:float,segments:int)->ArrayMesh:
	# Sweep at changes of section only. Each station gives x, lift, half beam and depth.
	const X := preload("res://scripts/relay_exterior.gd")
	var path := PackedVector3Array(); var face := PackedVector3Array()
	var wide := PackedFloat32Array(); var thick := PackedFloat32Array()
	for p:Vector4 in stations:
		path.append(Vector3(p.x,p.y,z)); face.append(Vector3.DOWN)
		wide.append(p.z); thick.append(p.w)
	return X.blade(path,face,wide,thick,segments)

func _car_mesh() -> ArrayMesh:
	# Keep +X forward, the five shared surfaces and the existing trail datum.
	# Two recessed side motors frame the dark canopy and break up the underside.
	var body:=SurfaceTool.new(); body.begin(Mesh.PRIMITIVE_TRIANGLES)
	body.append_from(_fairing([Vector4(-2.88,.05,.01,.01),Vector4(-2.77,.05,.91,.31),
		Vector4(-2.03,.05,1.14,.43),Vector4(-.68,.02,1.18,.47),Vector4(1.36,-.04,1.12,.41),
		Vector4(2.52,-.09,.86,.277),Vector4(3.14,-.11,.46,.16),Vector4(3.29,-.11,.01,.01)],0.,10),0,Transform3D.IDENTITY)
	var spine := SurfaceTool.new(); spine.begin(Mesh.PRIMITIVE_TRIANGLES)
	spine.append_from(_fairing([Vector4(-2.24,.29,.48,.14),Vector4(-1.41,.35,.855,.46),
		Vector4(-.29,.34,.891,.577),Vector4(.81,.293,.81,.445),Vector4(2.13,.13,.49,.073)],0.,10),0,Transform3D.IDENTITY)
	var lights := SurfaceTool.new(); lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tail := SurfaceTool.new(); tail.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side:float in [-1.,1.]:
		body.append_from(_fairing([Vector4(-2.59,-.169,.193,.15),Vector4(-2.02,-.179,.304,.257),
			Vector4(-.28,-.18,.249,.206),Vector4(1.71,-.15,.017,.012)],side*1.064,6),0,Transform3D.IDENTITY)
	# box_into emits non-indexed triangles. Weld once after all trim is present.
	body.deindex()
	spine.deindex()
	for side:float in [-1.,1.]:
		box_into(body,Transform3D(Basis(Vector3.FORWARD,.41),Vector3(-2.22,.243,side*.932)),Vector3(.841,.107,.169))
		box_into(spine,Transform3D(Basis.IDENTITY,Vector3(-2.58,-.17,side*1.064)),Vector3(.082,.275,.341))
		box_into(lights,Transform3D(Basis(Vector3.UP,side*.476),Vector3(2.673,-.081,side*.776)),Vector3(.756,.085,.161))
		box_into(tail,Transform3D(Basis.IDENTITY,Vector3(-2.635,-.17,side*1.064)),Vector3(.055,.104,.244))
	box_into(lights, Transform3D(Basis(), Vector3(-.559, -.435, 0)), Vector3(2.37, .051, .26))
	box_into(tail, Transform3D(Basis(), Vector3(-2.875, 0.05, 0)), Vector3(.086, .103, 1.327))
	body.index()
	spine.index()
	var m:=body.commit()
	m = spine.commit(m)
	m = lights.commit(m)
	m = tail.commit(m)
	var trail := SurfaceTool.new(); trail.begin(Mesh.PRIMITIVE_TRIANGLES)
	for up: Vector3 in [Vector3.UP * 0.09, Vector3.BACK * 0.6]:
		for c in [[-2.9, -1.0, 0.0, 1.0], [-15.0, 1.0, 1.0, 0.0], [-2.9, 1.0, 1.0, 1.0], [-2.9, -1.0, 0.0, 1.0], [-15.0, -1.0, 0.0, 0.0], [-15.0, 1.0, 1.0, 0.0]]:
			trail.set_uv(Vector2(c[2], c[3])); trail.set_normal(Vector3.UP); trail.add_vertex(Vector3(c[0], 0.05, 0) + up * c[1])
	m = trail.commit(m)
	var bm := StandardMaterial3D.new(); bm.vertex_color_use_as_albedo = true; bm.albedo_color = Color.WHITE; bm.metallic = 0.45; bm.roughness = 0.26
	bm.clearcoat_enabled = true
	m.surface_set_material(0, bm)
	m.surface_set_material(1, Mats.solid(Color(0.01, 0.015, 0.025), 0.08, 0.3))
	m.surface_set_material(2, Mats.fixture(Color(0.9, 0.95, 1.0), 0.3, 0.0, Color(0.85, 0.95, 1.0), 5.0))
	m.surface_set_material(3, Mats.fixture(Color(0.6, 0.05, 0.05), 0.3, 0.0, Color(1.0, 0.12, 0.08), 5.0))
	m.surface_set_material(4, Mats.sm("relay_beam", {"form": 1, "tint": Color(1.0, 0.16, 0.08), "power": 1.5}))
	return m

func _traffic() -> void:
	# hover lanes: pairs of opposite lanes stacked up the street
	var lanes := [[38.0, 368.0, 1.0, 26.0], [38.0, 398.0, -1.0, 24.0], [58.0, 464.0, 1.0, 34.0], [58.0, 492.0, -1.0, 30.0],
		[82.0, 410.0, 1.0, 40.0], [82.0, 450.0, -1.0, 38.0], [118.0, 400.0, -1.0, 46.0], [118.0, 460.0, 1.0, 44.0],
		[150.0, 430.0, 1.0, 52.0], [24.0, 345.0, -1.0, 14.0], [24.0, 515.0, 1.0, 14.0]]
	var total := 0
	for l in lanes:
		var cnt := 16
		car_lanes.append({"h": l[0], "z": l[1], "dir": l[2], "spd": l[3], "n": cnt, "base": total})
		total += cnt
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
	mm.mesh = _car_mesh(); mm.instance_count = total
	var paints := [Color(0.85, 0.85, 0.88), Color(0.15, 0.17, 0.2), Color(0.75, 0.2, 0.15), Color(0.2, 0.45, 0.75), Color(0.9, 0.7, 0.2), Color(0.3, 0.6, 0.45)]
	for i in total: mm.set_instance_color(i, paints[i % paints.size()])
	cars = MultiMeshInstance3D.new(); cars.multimesh = mm; cars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cars.extra_cull_margin = 6000.0
	add_child(cars)
	for l in car_lanes:
		l["phase"] = []
		for j in int(l.n): l.phase.append(rng.randf())

func _crowds() -> void:
	# Who is out tonight. They walk in the shader (relay_crowd.gd), so this list is only read once.
	var q := RandomNumberGenerator.new(); q.seed = 1717
	var street_people := []
	# the walks along the street: [z from, z to, share]
	var walks := [[346.5, 356.5, 0.22], [362.4, 366.5, 0.16], [415.6, 419.4, 0.12], [441.0, 443.8, 0.18], [483., 487., 0.12], [494.0, 511.0, 0.20]]
	var total := int(330 * st.detail)
	for w in walks:
		for i in int(total * float(w[2])):
			var pace := q.randf_range(0.85, 1.6) * (1.0 if q.randf() < 0.5 else -1.0)
			var phi := q.randf_range(-7.0, 7.0) if i % 3 > 0 else q.randf_range(-16.0, 16.0)
			street_people.append([phi, q.randf_range(w[0], w[1]), pace, q.randf()])
	# knots of people talking, facing each other
	for i in int(34 * st.detail):
		var x := q.randf_range(-330.0, 330.0) if i > 12 else q.randf_range(-90.0, 110.0)
		var z: float = [349.0, 358.0, 366.5, 417.0, 442.0, 484.0, 500.0][q.randi() % 7]
		if District.taken(x, z, 1.0): continue
		var many := q.randi_range(2, 4)
		for k in many:
			var a := TAU * k / many + q.randf_range(-0.3, 0.3)
			var face := fposmod(atan2(-sin(a), -cos(a)) / TAU, 1.0)
			street_people.append([(x + cos(a) * 0.62) / 66.49, z + sin(a) * 0.62, 0.0, face])
	var here := {"floor_r": TF - PAVING, "span": 16.0, "air": 1.0}
	people_t = Crowd.fill(self, "StreetPeople", street_people, here, 0.30, true)
	# and the ones going across, at the gaps between the shops
	var crossing := []
	for x: float in [4.4, 49.4, -50.6, -95.0, 95.0, -12.5, 157.0, -186.0]:
		for i in maxi(2, int(7 * st.detail)): crossing.append([(x + q.randf_range(-1.1, 1.1)) / 66.49, 0.0, q.randf_range(1.0, 1.5), q.randf()])
	Crowd.fill(people_t, "Crossing", crossing, here.merged({"across": Vector2(345.0, 514.0)}), 0.30, true)
	# the decks above: a floor each, seen from below
	for li in 3:
		var up := []
		for i in int(46 * st.detail):
			var side := -1.0 if q.randf() < 0.5 else 1.0
			var fz: float = (TZ0 if side < 0 else TZ1) + side * ((li + 1) * 9.0)
			up.append([q.randf_range(-12.0, 12.0), fz - side * q.randf_range(1.5, 7.5), q.randf_range(0.8, 1.4) * (1.0 if q.randf() < 0.5 else -1.0) * (1.0 if q.randf() < 0.75 else 0.0), q.randf()])
		Crowd.fill(people_t, "Deck%d" % (li + 1), up, here.merged({"floor_r": TF - LEVELS[li + 1]}))
	# carts and a sweeper or two
	var carts := []
	for i in int(26 * st.detail): carts.append([q.randf_range(-14.0, 14.0), [355.5, 365.6, 420.0, 440.2, 484.2][i % 5] + q.randf_range(-0.3, 0.3), q.randf_range(1.8, 2.8) * (1.0 if i % 2 == 0 else -1.0), q.randf()])
	var rolling := here.merged({"bob": 0.0, "hide": 1.4})
	Crowd.place(people_t, "Carts", Crowd.cart(), carts, rolling)
	Crowd.place(people_t, "Sweepers", Crowd.sweeper(), [[-1.1, 391.2, 0.8, 0.2], [2.4, 484.6, -0.8, 0.6], [-6.0, 344.8, 0.7, 0.4], [7.0, 440.4, -0.8, 0.9]], rolling)
	_park_people(q)

func _park_people(q: RandomNumberGenerator) -> void:
	var park := []
	for i in int(120 * st.detail):
		var z2 := q.randf_range(PZ0 + 2.0, PZ1 - 2.0)
		if q.randf() < 0.5: z2 = [PZ0 + 4., 430.0, PZ1 - 4.][q.randi() % 3] + q.randf_range(-1.6, 1.6)
		if z2>387.0 and z2<427.0:z2=428.0+fmod(z2,4.0)
		park.append([q.randf_range(-14.0, 14.0), z2, q.randf_range(0.6, 1.2) * (1.0 if q.randf() < 0.5 else -1.0) * (0.0 if q.randf() < 0.3 else 1.0), q.randf()])
	people_l = Crowd.fill(self, "ParkPeople", park, {"floor_r": LF, "span": 14.0}, 0.0, true)

func _hollow_shuttles() -> void:
	# shuttles crossing the hollow between sky docks on the inner face, some low over the terrace glass
	for i in 14:
		var sh := Station.Exterior.skiff(60 + i); sh.scale = Vector3.ONE * (3.0 if i < 10 else 2.2)
		add_child(sh)
		shuttles.append({"n": sh, "t0": rng.randf() * 40.0, "dur": rng.randf_range(26.0, 44.0), "i": i})
		_new_route(shuttles[-1])

func _new_route(s: Dictionary) -> void:
	var i: int = s.i
	if i >= 10:
		# low passes over the terrace: from one sky dock beside the glass to another along the ring
		var a := rng.randf_range(-30.0, -8.0); var b := rng.randf_range(8.0, 30.0)
		if rng.randf() < 0.5:
			var tmp := a; a = b; b = tmp
		s["a"] = A(a, Station.R_IN - 90.0, rng.randf_range(240.0, 280.0)); s["b"] = A(b, Station.R_IN - 90.0, rng.randf_range(580.0, 620.0))
		s["arc"] = true; s["pa"] = a; s["pb"] = b; s["za"] = s.a.z; s["zb"] = s.b.z
		s["dur"] = rng.randf_range(40.0, 70.0)
	else:
		var a2 := rng.randf_range(-180.0, 180.0); var b2 := a2 + rng.randf_range(100.0, 260.0) * (1.0 if rng.randf() < 0.5 else -1.0)
		s["a"] = A(a2, Station.R_IN - 60.0, rng.randf_range(200.0, 620.0)); s["b"] = A(b2, Station.R_IN - 60.0, rng.randf_range(200.0, 620.0))
		s["arc"] = false
		s["dur"] = s.a.distance_to(s.b) / rng.randf_range(260.0, 420.0)

func _portal_traffic() -> void:
	# ships in and out of the neighbouring portals on the front face
	for i in 8:
		var sh := Station.Exterior.skiff(90 + i); sh.scale = Vector3.ONE * 3.2
		add_child(sh)
		var k: int = [1, -1, 2, -2, 4, -4, 1, -1][i]   # the freight locks in relay_architecture.gd _rim(); the third pair is a radiator pylon
		portal_ships.append({"n": sh, "phi": k * 7.5, "inbound": i % 2 == 0, "t0": rng.randf() * 50.0, "dur": rng.randf_range(38.0, 56.0)})

# ================================================================== per frame
func _notification(what: int) -> void:
	# Planet excursions temporarily detach the whole chapter. Keep the
	# existing water materials bound until this city is actually destroyed.
	if what == NOTIFICATION_PREDELETE:
		waves.release()

func residential_deck(lp:Vector3)->int:
	if lp.z<LZ0-2. or lp.z>LZ1+2.:return -1
	for i in range(3,7):
		var r:=Vector2(lp.x,lp.y-AY-(i-3)*Levels.PITCH).length()
		if r<LF+2. and r>LG-5.:return i
	return -1

func zone_of(lp: Vector3) -> String:
	var r := Vector2(lp.x, lp.y - AY).length()
	if Levels.atrium(lp):return "transfer"
	if Levels.west(lp)>=0:return "west"
	if lp.z > TZ0 - 80.0 and lp.z < TZ1 + 5. and r < TF + 2.0 and r > TC: return "canyon"
	if residential_deck(lp)>=3:return "terrace"
	return ""

static func fade_source(lamp: DirectionalLight3D, target: float, delta: float):
	# All components of a daylight rig arrive together, regardless of power.
	if lamp.light_energy != target:
		var next := lerpf(lamp.light_energy, target, 1.0 - exp(-delta * 7.8))
		lamp.light_energy = target if absf(next - target) < .002 else next
	lamp.visible = lamp.light_energy > 0.0

func tick(delta: float, cam_local: Vector3, sealed := false) -> void:
	t += delta
	zone = zone_of(cam_local)
	# The decks are sealed from each other. The terrace is also seen from outside, through its glass.
	var tier:=residential_deck(cam_local)
	var hub:=zone=="transfer"
	var annex:=zone=="west"
	var passage:=hub and cam_local.z>212.
	if passage:tier=Levels.nearest(cam_local.y)
	canyon.visible=zone=="canyon" or (passage and tier==2)
	# In the docking lane the solid trade deck is between the pilot and
	# the garden. Avoid activating the whole terrace at the axial boundary.
	var under_dock:=absf(cam_local.x)<Station.HALL_X and cam_local.y<AY-TF-2. and cam_local.z>=Station.HALL_Z1
	terrace.visible=tier==3 or (not under_dock and not sealed and tier<0 and not hub and not annex and zone!="canyon")
	districts.view(tier)
	lamps.view(cam_local, 2 if zone == "canyon" else (tier if zone == "terrace" else -1),
		2 if st.detail > .9 else (1 if st.detail > .5 else 0))
	if zone == "canyon":
		var phi := atan2(cam_local.x, AY - cam_local.y)
		canyon_fill.basis = Station.ring_basis(phi) * Basis.looking_at(Vector3(.44, -.87, .28).normalized(), Vector3.FORWARD)
	blocks.neighbourhoods.view(cam_local,zone,tier)
	routes.view(cam_local,zone)
	var open:=zone=="terrace" or hub or annex
	var light_tint:Color=districts.sun(tier)
	var intensity:float=districts.energy(tier)
	if hub and not passage:
		# Daylight seen through the observation glass belongs to both
		# adjacent gardens. Blend by height, including during a descent.
		var level:=clampf((cam_local.y-Levels.LANDINGS[3])/Levels.PITCH,0.,3.)
		var index:=mini(floori(level),2)
		var mix_t:=smoothstep(.18,.84,level-index)
		light_tint=districts.sun(3+index).lerp(districts.sun(4+index),mix_t)
		intensity=lerpf(1.18,districts.energy(3+index),.32)
		intensity=lerpf(intensity,lerpf(1.18,districts.energy(4+index),.32),mix_t)
		if level<=0.:intensity=lerpf(1.18,intensity,smoothstep(40.,190.,cam_local.y))
	terrace_sun.light_color=light_tint
	# Keep the wet street below the shopfronts. The glass roof supplies
	# directional light and the gardens return a warmer colour from below.
	fade_source(canyon_fill, .391 if zone == "canyon" else 0., delta)
	fade_source(terrace_sun, intensity if open else 0., delta)
	fade_source(terrace_fill, (.27 if tier==3 else .228) if open else 0., delta)
	fade_source(terrace_bounce, (.135 if tier==3 else .148) if open else 0., delta)
	# hover traffic (always: it is visible from the canyon and, through the far end, nowhere else)
	var local_traffic=blocks.shore.traffic if blocks.shore else null
	if local_traffic:local_traffic.clear_express()
	cars.visible = zone == "canyon"
	if cars.visible:
		street.tick(cam_local)
		street.rain.visible=true
		# The rain volume follows the camera. Suppress it under an occupied
		# roof, including the rear rooms beyond the old central service bay.
		for room in blocks.live.values():
			var point:Vector3=room.d.inv*cam_local
			if absf(point.x)<room.d.size.x*.5 and point.z<0. and point.z> -room.d.size.y and point.y>=0. and point.y<room.d.n*blocks.H:
				street.rain.visible=false
				break
	if cars.visible:
		var mm := cars.multimesh
		for l in car_lanes:
			var span := 80.0
			for j in int(l.n):
				var f := fmod(float(l.phase[j]) + t * float(l.spd) / (TF - float(l.h)) / deg_to_rad(span) * float(l.dir) + 10.0, 1.0)
				var phi := -span * 0.5 + f * span
				var T := Tf(phi, TF - float(l.h) + sin(t * 0.7 + j) * 0.6, float(l.z))
				if float(l.dir) < 0.0: T.basis = T.basis * Basis(Vector3.UP, PI)
				mm.set_instance_transform(int(l.base) + j, T)
				if local_traffic and local_traffic.pilot and T.origin.distance_squared_to(local_traffic.pilot.position)<47.*47.:
					local_traffic.express_contact(T,l.spd)
	if transit and zone == "canyon": transit.tick(t)
	people_t.visible = zone == "canyon"
	people_l.visible = tier==3
	# The invisible city still advances the timetable (and its seeded
	# routes). Reconstruct exact poses from t on the first visible tick.
	if not is_visible_in_tree():
		for s in shuttles:
			if (t - float(s.t0)) / float(s.dur) > 1.0:
				s.t0 = t
				_new_route(s)
		return
	# shuttles across the hollow
	for s in shuttles:
		var u := (t - float(s.t0)) / float(s.dur)
		if u > 1.0:
			s.t0 = t; _new_route(s); u = 0.0
		var n := s.n as Node3D
		if u < 0.0: n.visible = false; continue
		n.visible = true
		var p: Vector3; var p2: Vector3
		if s.arc:
			var e := u
			p = A(lerpf(s.pa, s.pb, e), Station.R_IN - 90.0 - sin(e * PI) * 40.0, lerpf(s.za, s.zb, e))
			p2 = A(lerpf(s.pa, s.pb, e + 0.01), Station.R_IN - 90.0 - sin((e + 0.01) * PI) * 40.0, lerpf(s.za, s.zb, e + 0.01))
		else:
			var e2 := u * u * (3.0 - 2.0 * u)
			p = (s.a as Vector3).lerp(s.b, e2); p2 = (s.a as Vector3).lerp(s.b, minf(e2 + 0.01, 1.0) + 0.0001)
		n.position = p
		if p2.distance_to(p) > 0.01: n.look_at(p + (p2 - p).normalized(), (Vector3(0, AY, p.z) - p).normalized())
	# ships at the neighbouring portals
	for s in portal_ships:
		var u2 := fmod((t + float(s.t0)) / float(s.dur), 1.0)
		var n2 := s.n as Node3D
		var ph: float = s.phi
		var far := 2600.0
		var zz: float = (Station.PORTAL_Z + far * (1.0 - u2)) if s.inbound else (Station.PORTAL_Z + far * u2)
		var pos := A(ph, 3910.0 + 14.0 * (1.0 if s.inbound else -1.0), zz)
		n2.visible = zz > Station.PORTAL_Z + 20.0
		n2.position = pos
		n2.look_at(pos + Vector3(0, 0, -1.0 if s.inbound else 1.0), (Vector3(0, AY, pos.z) - pos).normalized())
