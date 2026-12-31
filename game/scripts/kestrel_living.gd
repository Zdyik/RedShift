extends Node3D
## The Kestrel's living deck and working spaces, furnished for one captain on a ship certified for four.
## Ship's frame: decks at nought and four metres, bow toward -z. The model's placeholder blocks are cut out of
## the mesh here (see clear) and what stands in their place keeps to their footprint and collision.
## Nothing in a closed room is drawn: view() is told where the camera is and which doors are open.
const Set = preload("res://scripts/crew_kit.gd")
const CabinDetail = preload("res://scripts/relay_cabin_detail.gd")
const Records = preload("res://scripts/kestrel_records.gd")
const F = preload("res://scripts/relay_forge.gd")
const Arms = preload("res://scripts/arsenal_models.gd")
const C = preload("res://scripts/cargo_list.gd")
const BAY := 4                       # render layer of everything inside the hull
const DECK := 4.
const HULL := 5.176                  # inner face of the hull lining
const HALL := 1.420                 # corridor wall, seen from the rooms
# Door z, side, and the stretch of deck each room takes up.
const ROOMS := {"mess": [-5., -1., -12.92, 2.92], "quarters": [-5., 1., -12.92, 2.92], "medbay": [9.5, -1., 3.08, 15.92],
	"armory": [9.5, 1., 3.08, 15.92], "nav": [-18.92, -1., -24.855, -13.08], "captain": [-18.92, 1., -24.855, -13.08]}
# What the model had there: slabs, frames and blank panels.
const CrewKit = preload("res://scripts/crew_kit.gd")
const ROW := 9.0                       # strength of a row of ceiling panels
const HOLES := [
	[-4.12, -2.68, 4.7, 4.82, -8.02, -3.98], [-3.57, -3.23, 3.99, 4.73, -7.72, -4.28], [-4.82, -4.28, 3.99, 4.47, -8.02, -3.98], [-2.52, -1.98, 3.99, 4.47, -8.02, -3.98],
	[-5.24, -4.36, 3.99, 5.02, -2.77, 1.77], [-5.24, -4.76, 5.78, 6.62, -2.77, 1.77], [-5.22, -4.38, 3.99, 6.12, -12.12, -11.08],
	[3.09, 5.22, 3.99, 6.32, -1.50, -.50], [3.09, 5.22, 3.99, 6.32, -6.10, -5.10], [3.18, 3.62, 5.3, 6.6, -.66, -.54], [3.18, 3.62, 5.3, 6.6, -5.26, -5.14], [4.58, 5.22, 3.99, 6.12, -10.57, -8.09],
	[3.18, 4.82, 3.99, 4.52, -22.57, -20.43], [4.38, 5.12, 3.99, 4.82, -16.82, -15.18], [-4.12, -2.48, 3.99, 5.0, -19.32, -17.68],
	[-4.07, -3.13, 3.99, 4.87, 7.93, 10.07], [-5.22, -4.58, 3.99, 6.22, 3.68, 6.32], [-4.22, -2.98, 6.48, 6.72, 8.73, 9.27],
	[4.50, 5.17, 3.99, 6.22, 6.08, 14.32], [2.28, 3.52, 3.99, 4.92, 5.28, 7.72],
	[-5.17, -5.09, 5.18, 6.42, -8.12, -5.88], [-1.48, -1.40, 5.28, 5.92, 10.98, 12.02], [5.09, 5.17, 5.13, 5.87, -16.62, -15.38],
	[-4.37, -4.29, 1.13, 1.77, 12.33, 13.67], [-4.37, -4.29, 1.13, 1.77, 7.83, 9.17], [-4.37, -4.29, 1.13, 1.77, 3.33, 4.67], [4.29, 4.37, 1.13, 1.77, 12.33, 13.67], [4.29, 4.37, 1.13, 1.77, 7.83, 9.17], [4.29, 4.37, 1.13, 1.77, 3.33, 4.67],
	[-4.55, -3.25, -.02, 1.22, 23.78, 25.42], [-4.55, -3.25, -.02, 1.22, 25.78, 27.42], [-4.55, -3.25, -.02, 1.22, 27.78, 29.42], [-4.55, -3.25, -.02, 1.22, 29.78, 31.42], [-4.55, -3.25, 1.19, 2.16, 25.98, 27.22], [-4.55, -3.25, 1.19, 2.16, 29.98, 31.22],
	[-.72, .72, .03, 3.21, 7.28, 8.72],
	# cargo deck: stair with its rails, landing rail, shelves, walkway rails and the raised strips (art/hold.py has the real ones)
	[3.20, 4.50, -.005, 4.03, 16.38, 21.96], [3.20, 3.34, -.01, 5.10, 16.30, 21.96], [-4.51, 3.31, 3.99, 5.10, 19.04, 19.19], [-4.46, -3.84, -.01, 3.85, 17.30, 21.75],
	[-3.58, -3.18, -.01, 1.10, 22.05, 31.95], [3.18, 3.58, -.01, 1.10, 22.05, 31.95],
	# corridor: the pilasters and the glowing strips along the deck (art/passage.py)
	[-1.225, -1.11, 3.99, 7.21, -24.0, 15.2], [1.11, 1.225, 3.99, 7.21, -24.0, 15.2], [-1.21, -1.14, 3.99, 4.03, -24.9, 15.9], [1.14, 1.21, 3.99, 4.03, -24.9, 15.9],
	# bridge: side console blocks with their flat screens, the glowing outlines on the deck
	[-7.11, -5.54, 3.99, 4.96, -30.42, -26.18], [5.54, 7.11, 3.99, 4.96, -30.42, -26.18], [-6.11, -5.50, 4.90, 5.49, -30.27, -26.33], [5.50, 6.11, 4.90, 5.49, -30.27, -26.33], [-7.55, -3.92, 4.004, 4.02, -39.9, -25.3], [3.92, 7.55, 4.004, 4.02, -39.9, -25.3],
	# engine room: drums and coils of the reactor, the console blocks, the glowing slabs in the ceiling (art/engine.py)
	[-5.43, 5.43, 3.397, 3.61, .07, 15.93],                                       # a false ceiling; the beams and pipes show now
	[-1.82, 1.82, -.01, .61, 6.18, 9.82], [-1.82, 1.82, 2.74, 3.21, 6.18, 9.82], [-1.27, 1.27, .33, 3.15, 6.73, 9.27], [-.72, .72, 3.33, 3.40, 1.7, 14.3],
	[-5.17, -4.33, -.01, 1.11, 3.18, 4.82], [-5.17, -4.33, -.01, 1.11, 7.68, 9.32], [-5.17, -4.33, -.01, 1.11, 12.18, 13.82], [4.33, 5.17, -.01, 1.11, 3.18, 4.82], [4.33, 5.17, -.01, 1.11, 7.68, 9.32], [4.33, 5.17, -.01, 1.11, 12.18, 13.82]]
const LEAF := [[-2.84, 2.84, -.001, .05, .10, 9.90]]                       # what is raised on the ramp, in its own frame
const TOE := [[-2.20, 2.20, .125, .17, -5.40, .20], [-2.46, 2.46, -.16, .16, .04, .36]]
const LAMP_Z := [14.3, 11.7, 9.1, 6.5, 3.9, 1.3, -1.3, -3.9, -6.5, -9.1, -11.7, -14.7, -17.3, -19.9, -22.5]
var rooms := {}
var gallery := false
var open_lockers := false

## The model without the pieces above.
static func clear(mesh: Mesh, list := HOLES) -> ArrayMesh:
	var holes: Array[AABB] = []
	for h in list: holes.append(AABB(Vector3(h[0], h[2], h[4]), Vector3(h[1] - h[0], h[3] - h[2], h[5] - h[4])))
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var gone := PackedByteArray(); gone.resize(v.size())
		for i in v.size():
			for k in holes.size():
				if holes[k].has_point(v[i]): gone[i] = k + 1; break
		var keep := func(index: PackedInt32Array) -> PackedInt32Array:
			var left := PackedInt32Array()
			for t in range(0, index.size(), 3):
				var g := gone[index[t]]
				if g and gone[index[t + 1]] == g and gone[index[t + 2]] == g: continue
				left.append_array([index[t], index[t + 1], index[t + 2]])
			return left
		a[Mesh.ARRAY_INDEX] = keep.call(a[Mesh.ARRAY_INDEX])
		if a[Mesh.ARRAY_INDEX].is_empty(): a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 0, 0])     # surfaces keep their numbers
		var extra := 0                                                                           # the types of the custom channels go along
		for c in 4: extra |= mesh.surface_get_format(s) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << (Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT + c * Mesh.ARRAY_FORMAT_CUSTOM_BITS))
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, extra)
		out.surface_set_material(s, mesh.surface_get_material(s))
	return out

func build(ship: Node3D, loading = null) -> void:
	name = "LivingDeck"
	# Follow the sprung hull in the same frame as its doors and deck.
	ship.model.add_child(self)
	for id in ROOMS:
		if loading: await loading.step(0.88 + 0.045 * rooms.size() / ROOMS.size())
		var room := Node3D.new(); room.name = String(id).to_pascal_case(); add_child(room)
		rooms[id] = room
		var r: Array = ROOMS[id]
		# The decorative lining can be exchanged without replacing the
		# fittings, task lights, interactive props or collision bodies.
		var lining := Set.new(loading, "kestrel_lining_v2_" + id)
		_lining(lining, id)
		var shelf: Records
		if id == "mess": shelf = _standard_table(lining)
		if id in ["mess","quarters"]:
			lining.at = hall(r[1],1.55 if id == "mess" else -8.4,DECK + 1.18)
			lining.add("towel_rail")
		if loading: await lining.flush_parts(loading)
		var trim := lining.place(room, "StandardTrim", BAY)
		# Hide the books together with their shelf on regional cabin swaps.
		if shelf: shelf.place(trim)
		var k := Set.new(loading, "kestrel_furniture_" + id)
		if id in ["mess","quarters"]:
			var service := Set.new(loading, "kestrel_safety_" + id)
			_safety(service, r)
			if loading: await service.flush_parts(loading)
			service.place(room, "Safety", BAY)
		else:
			_safety(k, r)
		if loading: await loading.step()
		call("_" + id, k, room)
		if loading: await k.flush_parts(loading)
		k.at = Transform3D.IDENTITY
		k.place(room, "Fittings", BAY)
		if loading: await loading.step()
		_ceiling(ship, room, id)
		_probe(room, Vector3(r[1] * 3.3, DECK + 1.6, (r[2] + r[3]) * .5), Vector3(3.76, 3.2, r[3] - r[2]))
		room.visible = false
	var below := Node3D.new(); below.name = "LowerDeck"; add_child(below)
	if loading: await loading.step(0.925)
	var k := Set.new(loading, "kestrel_lower")
	_engine_room(k, below)
	if loading: await loading.step()
	_hold(k)
	if loading: await k.flush_parts(loading)
	k.at = Transform3D.IDENTITY
	k.place(below, "Fittings", BAY, 46.)
	if loading: await loading.step(0.93)
	rooms.below = below
	preload("res://scripts/kestrel_hold.gd").light(ship, self)
	for lamp: Light3D in ship.interior_lights:
		if lamp is OmniLight3D and lamp.shadow_enabled and lamp.position.y > 6.6 and absf(lamp.position.x) < .5 and lamp.position.z < 16.:
			hall_lamps.append(lamp)
		if lamp is AreaLight3D and lamp.get_parent() == self and lamp.position.z < 16.:
			engine_lamps.append(lamp)
	for box in [[Vector3(0, 3.55, 24.), Vector3(9.1, 7.3, 15.9)], [Vector3(0, 1.85, 8.4), Vector3(10.6, 3.7, 15.2)], [Vector3(0, 5.6, -4.6), Vector3(2.76, 3.2, 40.4)], [Vector3(0, 5.7, -31.), Vector3(9.4, 3.6, 11.6)]]:
		_probe(self, box[0], box[1])

## What the paint and the steel in here have to reflect. Without one of its own a room mirrors the sky outside, and
## a nebula on a white ceiling looks like damp. A probe draws itself again whenever it is moved, so they are only on
## while the ship stands still.
var probes: Array[ReflectionProbe] = []
func _probe(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var p := ReflectionProbe.new(); p.position = at; p.size = size
	p.box_projection = true; p.interior = true; p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	p.cull_mask = BAY; p.reflection_mask = BAY | Actor.CHAR_LAYER; p.max_distance = 60.
	p.size += Vector3.ONE * .9; p.blend_distance = .30                    # past the walls, or the walls themselves are in the blend
	p.update_mode = ReflectionProbe.UPDATE_ONCE; p.visible = false
	parent.add_child(p); probes.append(p)
var _was := Transform3D()
var _calm := 0
func _process(_dt: float) -> void:
	_calm = mini(_calm + 1, 99) if global_transform.is_equal_approx(_was) else 0
	_was = global_transform
	for p in probes: p.visible = _calm > 12

var hall_lamps: Array[Light3D] = []
var engine_lamps: Array[Light3D] = []

## Called every frame a crew member is up and about. 'eye' is the camera in the ship's frame.
func view(eye: Vector3, doors: Array) -> void:
	# These shadowed sources cannot shine through the solid deck. Keep
	# both sets in the open stairwell and hold, including the landing.
	var below := eye.y < 3.9 or eye.z > 15.
	var above := eye.y > 3.6 or eye.z > 15.
	for lamp in hall_lamps: lamp.visible = above
	for lamp in engine_lamps: lamp.visible = below
	for id in ROOMS:
		var r: Array = ROOMS[id]
		var in_: bool = eye.y > 3.6 and eye.y < 8. and absf(eye.x) < HULL + .6 and eye.x * r[1] > 1.2 and eye.z > r[2] - .6 and eye.z < r[3] + .6
		# The common room also contains the new through route. It remains
		# visible through the fore and aft thresholds without a door trigger.
		if gallery and (id == "mess" or (open_lockers and id == "quarters")):
			in_ = above and eye.y < 8.5 and absf(eye.x)<8. and eye.z > -38. and eye.z < 24.
		if not in_:
			for d in doors:
				if d.k > 0. and absf(d.get("home",d.at).z - r[0]) < .1 and d.get("home",d.at).x * r[1] > 0.: in_ = true
		rooms[id].visible = in_
	rooms.below.visible = below

# ------------------------------------------------------------------ frames on the walls
static func port(z: float, y := DECK, out := 0.) -> Transform3D: return Transform3D(Basis(Vector3.UP, PI * .5), Vector3(-HULL + out, y, z))
static func starboard(z: float, y := DECK, out := 0.) -> Transform3D: return Transform3D(Basis(Vector3.UP, -PI * .5), Vector3(HULL - out, y, z))
## The corridor wall as seen from inside a room.
static func hall(side: float, z: float, y := DECK) -> Transform3D: return Transform3D(Basis(Vector3.UP, side * PI * .5), Vector3(side * HALL, y, z))
func _block(at: Vector3, size: Vector3) -> void: Kit.col_box(self, size, at)
## The row of ceiling panels, as the soft rectangle of light it is: one lamp the size of the row, so what stands
## under it has soft shadows and what is polished shows the row and not a bright dot. The model's own point
## lamp in the room stays on as the light that comes back off the walls. It is only lit while the door is open.
func _ceiling(ship: Node3D, room: Node3D, id: String) -> void:
	var r: Array = ROOMS[id]; var z0: float = r[2]; var z1: float = r[3]
	for lamp: Light3D in ship.interior_lights:
		if absf(lamp.position.x) < 2. or lamp.position.x * r[1] < 0. or lamp.position.y < 5. or lamp.position.z < z0 or lamp.position.z > z1: continue
		lamp.light_energy *= .42; lamp.shadow_enabled = false; lamp.light_specular = 0.
	var l := AreaLight3D.new(); l.name = "Ceiling"
	l.area_size = Vector2(1.3, z1 - z0 - 1.6); l.area_normalize_energy = true
	l.transform = Transform3D(Basis(Vector3.RIGHT, -PI * .5), Vector3(r[1] * 3.3, DECK + 3.10, (z0 + z1) * .5))
	l.area_range = 5.4; l.area_attenuation = 1.; l.light_color = Color(1., .93, .85); l.light_energy = ROW
	l.light_specular = .8; l.light_volumetric_fog_energy = 0.; l.light_indirect_energy = 1.
	l.light_cull_mask = BAY | Actor.CHAR_LAYER; l.shadow_caster_mask = BAY | Actor.CHAR_LAYER
	l.shadow_enabled = true; l.shadow_bias = .04; l.shadow_normal_bias = 1.; l.shadow_blur = 1.6
	room.add_child(l); ship.interior_lights.append(l)
	# what the floor and the furniture send back up, in the lamps' own colour: without it the ceiling is blue
	for q in [.27, .73]:
		var up := Kit.omni(room, Vector3(r[1] * 3.3, DECK + .7, lerpf(z0, z1, q)), Color(1., .95, .88), .42, 6.)
		up.light_cull_mask = BAY; up.light_specular = 0.; up.omni_attenuation = .9; up.light_volumetric_fog_energy = 0.; up.light_indirect_energy = 0.

func _light(room: Node3D, at: Vector3, colour: Color, energy: float, reach: float) -> void:
	var l := Kit.omni(room, at, colour, energy, reach)
	l.light_cull_mask = BAY | Actor.CHAR_LAYER; l.light_size = .06; l.light_volumetric_fog_energy = 0.; l.light_specular = .06; l.omni_attenuation = 1.3

## Sheets on the walls and planks overhead, each a size somebody could carry down the corridor, hung with a gap
## between them. The gap is what a wall in a ship looks like: a line of shadow, not a line of paint.
func _panels(k, id: String, s: float, z0: float, z1: float, door: float) -> void:
	var low: String = {"mess": "panel", "quarters": "panel", "captain": "wood", "nav": "panel", "medbay": "alu", "armory": "graphite"}[id]
	var sheet := func(x: float, a: float, b: float, thick: float):
		var n := maxi(1, roundi((b - a) / 1.22)); var w := (b - a) / n
		for i in n:
			var z := a + w * (i + .5)
			k.box(low, Vector3(x, DECK + .655, z), Vector3(thick, 1.07, w - .012), Vector3.ZERO, .004)
			k.box("enamel", Vector3(x, DECK + 1.845, z), Vector3(thick, 1.27, w - .012), Vector3.ZERO, .004)
			for y in [.18, 1.13, 1.27, 2.42]:
				for e in [-1., 1.]: k.box("steel", Vector3(x - signf(x) * signf(absf(x) - 3.) * (thick * .5 + .0008), DECK + y, z + e * (w * .5 - .055)), Vector3(.003, .013, .013), Vector3.ZERO, .001)
		k.box("graphite", Vector3(x, DECK + 1.200, (a + b) * .5), Vector3(thick, .012, b - a), Vector3.ZERO, 0.)
	sheet.call(s * 5.1835, z0 + .02, z1 - .02, .014)
	for span in [[z0 + .02, door - .80], [door + .80, z1 - .02]]: sheet.call(s * 1.4120, span[0], span[1], .014)
	for e in [[z0, 1.], [z1, -1.]]:
		for i in 3:
			var x := s * (1.43 + 1.247 * (i + .5))
			k.box(low, Vector3(x, DECK + .655, e[0] + e[1] * .002), Vector3(1.235, 1.07, .008), Vector3.ZERO, .002)
			k.box("enamel", Vector3(x, DECK + 1.845, e[0] + e[1] * .002), Vector3(1.235, 1.27, .008), Vector3.ZERO, .002)
	# planks between the lamps, laid across the room
	var stops := [z0]
	for i in range(LAMP_Z.size() - 1, -1, -1):
		var z: float = LAMP_Z[i]
		if z > z0 and z < z1: stops.append_array([z - .27, z + .27])
	stops.append(z1)
	for i in range(0, stops.size(), 2):
		var a: float = stops[i] + .008; var b: float = stops[i + 1] - .008
		if b - a < .1: continue
		var n := maxi(1, roundi((b - a) / 1.05)); var w := (b - a) / n
		for j in n:
			for c in 3: k.box("enamel", Vector3(s * (1.43 + 1.247 * (c + .5)), DECK + 3.194, a + w * (j + .5)), Vector3(1.235, .010, w - .012), Vector3.ZERO, .003)
	for z: float in LAMP_Z:                                              # and one either side of each lamp, cut to meet it
		if z < z0 or z > z1: continue
		for e in [[1.436, 2.552], [4.048, 5.165]]:
			k.box("enamel", Vector3(s * (e[0] + e[1]) * .5, DECK + 3.194, z), Vector3(e[1] - e[0], .010, .528), Vector3.ZERO, .003)

## What every room has: a cove where deck meets wall, a cable tray at the head of it, a rail to hold on to, trim
## round the ceiling panels, air, a way out on paper and somebody to talk to.
func _lining(k, id: String) -> void:
	var r: Array = ROOMS[id]
	var s: float = r[1]; var z0: float = r[2]; var z1: float = r[3]; var mid := (z0 + z1) * .5; var long_ := z1 - z0
	var wide := HULL - HALL
	_panels(k, id, s, z0, z1, r[0])
	k.box("rubber", Vector3(s * (HULL - .008), DECK + .055, mid), Vector3(.018, .11, long_), Vector3.ZERO, .006)
	k.box("rubber", Vector3(s * (HULL - .026), DECK + .010, mid), Vector3(.040, .020, long_), Vector3.ZERO, .008)
	for span in [[z0, r[0] - .78], [r[0] + .78, z1]]:
		k.box("rubber", Vector3(s * (HALL + .008), DECK + .055, (span[0] + span[1]) * .5), Vector3(.018, .11, span[1] - span[0]), Vector3.ZERO, .006)
		k.box("alu", Vector3(s * (HALL + .012), DECK + 2.48, (span[0] + span[1]) * .5), Vector3(.020, .05, span[1] - span[0]), Vector3.ZERO, .005)
	for e in [[z0, 1.], [z1, -1.]]: k.box("rubber", Vector3(s * (HALL + wide * .5), DECK + .055, e[0] + e[1] * .012), Vector3(wide, .11, .018), Vector3.ZERO, .006)
	# tray: a channel on brackets with three looms in it
	k.box("graphite", Vector3(s * (HULL - .13), DECK + 2.93, mid), Vector3(.24, .008, long_), Vector3.ZERO, .001)
	for q in [.012, .248]: k.box("graphite", Vector3(s * (HULL - q), DECK + 2.96, mid), Vector3(.006, .065, long_), Vector3.ZERO, .001)
	for j in 3: k.box(["dark", "orange", "blue"][j], Vector3(s * (HULL - .07 - j * .06), DECK + 2.955, mid), Vector3(.040, .036, long_), Vector3.ZERO, .017)
	for j in int(long_ / 1.3): k.box("alu", Vector3(s * (HULL - .13), DECK + 2.92, z0 + .5 + j * 1.3), Vector3(.27, .014, .045), Vector3.ZERO, .003)
	for z in LAMP_Z:
		if z < z0 or z > z1: continue
		for q in [-1., 1.]:
			k.box("white", Vector3(s * 3.3, DECK + 3.158, z + q * .243), Vector3(1.47, .075, .036), Vector3.ZERO, .007)
			k.box("white", Vector3(s * 3.3 + q * .717, DECK + 3.158, z), Vector3(.036, .075, .45), Vector3.ZERO, .007)
	var j := 0
	for z in LAMP_Z:                                                     # air between the lights
		j += 1
		if z < z0 + 1.6 or z > z1 - 1.6 or j % 2: continue
		k.box("white", Vector3(s * 2.0, DECK + 3.185, z + 1.3), Vector3(.46, .03, .46), Vector3.ZERO, .008)
		for q in 6: k.box("graphite", Vector3(s * 2.0, DECK + 3.166, z + 1.3 - .16 + q * .064), Vector3(.38, .004, .040), Vector3(28, 0, 0), .001)

func _safety(k, r: Array) -> void:
	var s: float = r[1]
	k.at = hall(s, r[0] + 1.30, DECK + 1.42); k.add("intercom")
	k.paper("evac", Vector3(0, .42, 0), .235, Vector3.ZERO, true)
	k.at = hall(s, r[0] - 1.42, DECK + .62); k.add("extinguisher"); k.paper("fire", Vector3(0, .76, 0), .085, Vector3.ZERO, true)
	k.at = Transform3D.IDENTITY

# ------------------------------------------------------------------ rooms
# The end-wall locker keeps supplies off the mess table. A raised rail
# retains the jars and crockery. All pieces join the room's existing batches.
func _mess_locker(k, room: Node3D, records:Records) -> void:
	var origin := Vector3(-2.985, DECK + 1.07, ROOMS.mess[2] + .01)
	k.at = Transform3D(Basis.IDENTITY, origin)
	k.box("graphite", Vector3(0, .582, .028), Vector3(2.12, 1.22, .054))
	k.box("wood", Vector3(0, .366, .064), Vector3(2.034, .734, .018))
	for x in [-1.037, 1.037]:
		k.box("alu", Vector3(x, .58, .175), Vector3(.046, 1.21, .34), Vector3.ZERO, .009)
	# The sliding doors and their recessed catches sit above the task strip.
	for sign_x in [-1., 1.]:
		k.box("enamel", Vector3(sign_x * .51, .973, .202), Vector3(1.009, .402, .29), Vector3.ZERO, .015)
		k.box("dark", Vector3(sign_x * .116, .924, .349), Vector3(.153, .048, .012))
		k.box("alu", Vector3(sign_x * .116, .940, .361), Vector3(.145, .015, .024))
	k.paper("stowage", Vector3(-.79, .904, .351), .048, Vector3.ZERO, true)
	k.box("graphite", Vector3(0, .747, .201), Vector3(2.05, .048, .295))
	k.box("lamp_read", Vector3(0, .713, .299), Vector3(1.935, .019, .064))
	_light(room, origin + Vector3(0, .57, .41), Color(1., .75, .48), .46, 1.38)
	for h in [0., .36]:
		k.box("wood", Vector3(0, h - .015, .198), Vector3(2.08, .03, .34))
		k.box("steel", Vector3(0, h + .075, .348), Vector3(2.084, .015, .012))
		for x in [-.96, 0., .96]:
			k.box("alu", Vector3(x, h + .031, .348), Vector3(.019, .10, .02))
	records.mess(k.at.translated_local(Vector3(-.94,.36,.203)),true)
	k.add("box", Vector3(-.36, .36, .215))
	k.add("box", Vector3(-.35, .48, .205), -4.)
	for i in 3:
		k.add("flask", Vector3(.145 + .105 * i, .36, .176), 32. * i)
		k.add("jar", Vector3(.66 + .112 * i, .36, .22), -18. * i)
		k.add("mug", Vector3(-.83 + .181 * i, 0, .204), -21. + 19. * i)
		k.add("bowl", Vector3(.787, .028 * i, .19))
	k.add("pot", Vector3(.328, 0, .208), 8.)
	k.add("box", Vector3(-.139, 0, .205))
	k.at = Transform3D.IDENTITY
	_block(origin + Vector3(0, .58, .183), Vector3(2.12, 1.22, .36))

func _standard_table(k) -> Records:
	k.at = port(-4.10, DECK + 1.62); k.add("board")
	k.paper("roster", Vector3(-.37, .02, .019), .46, Vector3(0, 0, 1.5)); k.paper("stow", Vector3(0, .04, .019), .40, Vector3(0, 0, -1)); k.paper("inspect", Vector3(.33, .15, .020), .22, Vector3(0, 0, 5))
	k.at = Transform3D.IDENTITY
	k.add("mess_table", Vector3(-3.4, DECK, -6.), 90.)
	for x in [-4.55, -2.25]: k.add("bench", Vector3(x, DECK, -6.), 90.)
	# one place in use, at the end nearest the coffee
	var top := DECK + .7975
	k.add("mug_full", Vector3(-3.02, top, -4.78), 140.); k.add("tablet", Vector3(-3.00, top, -5.16), 82.)
	CabinDetail.new().plates(k,Vector3(-3.05,top,-4.46))
	k.add("cards", Vector3(-3.46, top + .002, -5.55), 205.); k.add("flask", Vector3(-3.62, top + .002, -4.90), 30.)
	# A second place has been laid opposite the pilot. Keep the centre
	# strip free for the flask, with both sets of dishes on the timber.
	k.box("blanket_navy", Vector3(-3.799, top + .002, -6.91), Vector3(.405, .004, .71), Vector3.ZERO, .001)
	for end in [-1., 1.]:
		k.box("orange_web", Vector3(-3.799, top + .0046, -6.91 + end * .322), Vector3(.403, .001, .012), Vector3.ZERO, 0.)
	k.add("bowl", Vector3(-3.778, top + .004, -6.94))
	k.add("mug", Vector3(-3.677, top + .004, -6.69), -22.)
	k.add("jar", Vector3(-3.895, top + .004, -7.105))
	# A shallow book ledge uses the spare panel between roster and display.
	k.at = port(-5.305, DECK + 1.465)
	k.box("wood", Vector3(0, -.018, .109), Vector3(.939, .036, .216))
	for x in [-.4, .4]:
		k.box("graphite", Vector3(x, -.089, .018), Vector3(.044, .17, .036))
		k.box("alu", Vector3(x, -.098, .083), Vector3(.028, .026, .185), Vector3(-42, 0, 0))
		k.box("alu", Vector3(x, .04, .204), Vector3(.013, .096, .014))
	k.box("alu", Vector3(0, .084, .204), Vector3(.852, .014, .014))
	var books:=Records.new()
	books.mess(k.at.translated_local(Vector3(-.369,0,.096)),false)
	k.add("flask", Vector3(.235, 0, .102), 55.)
	k.add("mug", Vector3(.074, 0, .116), 12.)
	k.at = Transform3D.IDENTITY
	k.box("dark", Vector3(-HULL + .025, DECK + 1.8, -7.), Vector3(.05, .9, 1.4))
	k.box("screen3", Vector3(-HULL + .07, DECK + 1.8, -7.), Vector3(.045, 1.12, 2.24), Vector3.ZERO, 0.)
	return books

func _mess(k, room: Node3D) -> void:
	k.at = port(-.5)
	k.add("galley"); k.add("overhead", Vector3(0, 1.80, 0))
	k.add("coffee", Vector3(.16, .9475, .17))
	k.add("pot", Vector3(.843, .955, .32), 24.)
	for i in 5: k.add("jar", Vector3(1.60 + .088 * i, .9475, .12 + .008 * (i % 2)), i * 37.)
	for i in 3: k.add_xf("mug", Transform3D(Basis(Vector3.BACK, PI * .5) * Basis(Vector3.UP, .12 * i - .1), Vector3(-1.93 + .27 * i, 1.500, .086)))
	CabinDetail.new().plates(k,Vector3(1.72,.9475,.47),4)
	for i in 2: k.add("bowl", Vector3(2.00, .9475 + .028 * i, .44), i * 60.)
	k.add("box", Vector3(-1.86, .9475, .28), 14.); k.add("box", Vector3(-1.90, 1.0675, .26), -7., Vector3.ZERO, .86)
	k.paper("hot", Vector3(1.05, 1.14, .012), .062, Vector3.ZERO, true); k.paper("potable", Vector3(-.60, 1.36, .012), .058, Vector3.ZERO, true)
	k.paper("waste", Vector3(1.78, .84, .760), .034, Vector3.ZERO, true); k.paper("galley", Vector3(-1.87, 2.50, .421), .040, Vector3.ZERO, true); k.paper("stowage", Vector3(1.87, 2.50, .421), .040, Vector3.ZERO, true)
	k.at = port(-11.6); k.add("fridge"); k.paper("list", Vector3(.10, 1.36, .787), .17, Vector3(0, 0, -5))
	k.at = port(-9.9, DECK + 1.02); k.add("herb_tray"); k.paper("compost", Vector3(0, .07, .351), .036, Vector3.ZERO, true)
	var books := Records.new()
	_mess_locker(k, room, books)
	books.place(room)
	k.at = Transform3D.IDENTITY
	_light(room, Vector3(-4.72, DECK + 1.70, -.5), Color(1., .94, .86), .85, 2.3)
	_light(room, Vector3(-4.98, DECK + 1.50, -9.9), Color(1., .80, .90), .45, 1.2)

func _quarters(k, room: Node3D) -> void:
	var linen := CabinDetail.new()
	k.at = starboard(-1.)
	k.add("bunk")
	linen.cloth(k,"pillow", Vector3(-.03, .58, .33), 5.,3)
	linen.cloth(k,"blanket_slept", Vector3(0, .452, .05))
	var books:=Records.new()
	books.bedside(k.at.translated_local(Vector3(-.37,.948,.10)),false)
	books.place(room)
	k.add("headphones", Vector3(.05, .948, .11), 24.); k.add("flask", Vector3(.25, .948, .10), 60.)
	linen.cloth(k,"pillow", Vector3(0, 1.78, .33),0.,4)
	linen.cloth(k,"blanket_made", Vector3(0, 1.652, .05))
	k.add("curtain_open", Vector3(.455, 1.31, 1.58)); k.add("boots", Vector3(.68, 0, 1.36), 196.)
	k.paper("berth 1", Vector3(.02, .485, 2.0065), .032, Vector3.ZERO, true); k.paper("berth 2", Vector3(.02, 1.685, 2.0065), .032, Vector3.ZERO, true)
	k.at = starboard(-5.6)
	k.add("bunk")
	linen.cloth(k,"blanket_folded",Vector3(0,.576,1.52),90.)
	linen.cloth(k,"pillow",Vector3(0,.681,1.52),88.,2)
	k.add("curtain_drawn", Vector3(.455, 1.31, .14))
	k.add("duffel", Vector3(0, 1.783, 1.35), 84.)
	linen.cloth(k,"blanket_folded",Vector3(0,1.776,.40),90.)
	k.paper("berth 3", Vector3(.02, .485, 2.0065), .032, Vector3.ZERO, true); k.paper("berth 4", Vector3(.02, 1.685, 2.0065), .032, Vector3.ZERO, true)
	for i in 4:
		k.at = starboard(-8.40 - .62 * i)
		if i != 2:
			k.add("locker"); k.paper(["berth 2", "berth 3", "", "berth 4"][i], Vector3(0, 1.62, .606), .034, Vector3.ZERO, true)
			continue
		# the captain's own, not quite shut
		k.add("locker_ajar"); k.add("overalls", Vector3(-.12, 1.61, .29), 90., Vector3.ZERO, .84); k.add("jacket", Vector3(.09, 1.61, .29), 84., Vector3.ZERO, .84)
		k.add("box", Vector3(-.08, 1.747, .26), 8.); k.add("case_small", Vector3(0, .112, .29), 90., Vector3.ZERO, .9)
		k.at = k.at * Transform3D(Basis(Vector3.UP, deg_to_rad(-38.)), Vector3(-.2835, 0, .58))
		k.paper("berth 1", Vector3(.2835, 1.62, .026), .034, Vector3.ZERO, true); k.paper("photo", Vector3(.26, 1.36, -.001), .155, Vector3(0, 180, 3))
	k.at = Transform3D.IDENTITY
	k.add("stool", Vector3(2.35, DECK, -9.7)); _block(Vector3(2.35, DECK + .24, -9.7), Vector3(.34, .48, .34))
	# the head: a bulkhead across the after end
	var z := 1.16
	k.box("enamel", Vector3(2.06, DECK + 1.6, z), Vector3(1.32, 3.2, .09), Vector3.ZERO, .004); k.box("enamel", Vector3(4.40, DECK + 1.6, z), Vector3(1.60, 3.2, .09), Vector3.ZERO, .004); k.box("enamel", Vector3(3.16, DECK + 2.68, z), Vector3(.90, 1.04, .09), Vector3.ZERO, .004)
	for q in [-1., 1.]: k.box("graphite", Vector3(3.16 + q * .455, DECK + 1.08, z - .02), Vector3(.075, 2.16, .16), Vector3.ZERO, .010)
	k.box("graphite", Vector3(3.16, DECK + 2.18, z - .02), Vector3(.985, .075, .16), Vector3.ZERO, .010); k.box("steel", Vector3(3.16, DECK + .025, z - .02), Vector3(.90, .05, .17), Vector3.ZERO, .012)
	k.box("navy", Vector3(3.16, DECK + 1.09, z - .005), Vector3(.83, 2.09, .05), Vector3.ZERO, .010); k.box("steel", Vector3(3.16, DECK + .17, z - .032), Vector3(.79, .22, .004), Vector3.ZERO, .001)
	for j in 6: k.box("dark", Vector3(3.16, DECK + .42 + j * .032, z - .031), Vector3(.40, .014, .006), Vector3.ZERO, .002)
	k.box("steel", Vector3(3.46, DECK + 1.05, z - .065), Vector3(.022, .22, .026), Vector3.ZERO, .008); k.box("dark", Vector3(3.46, DECK + 1.27, z - .036), Vector3(.075, .050, .014), Vector3.ZERO, .004); k.box("lamp_mint", Vector3(3.46, DECK + 1.27, z - .044), Vector3(.050, .018, .004), Vector3.ZERO, 0.)
	k.at = Transform3D(Basis(Vector3.UP, PI), Vector3(3.16, DECK, z)); k.paper("head", Vector3(0, 1.56, .031), .075, Vector3.ZERO, true)
	_block(Vector3(3.3, DECK + 1.6, z), Vector3(3.9, 3.2, .16))
	k.at = Transform3D.IDENTITY
	for c in [["case_long", 2.15, 0., 0.], ["case_long", 2.19, .335, 3.], ["case_square", 3.10, 0., -4.], ["case_small", 3.08, .475, 12.]]: k.add(c[0], Vector3(c[1], DECK + c[2], -12.58), c[3])
	k.paper("stowage", Vector3(2.55, DECK + 1.5, -12.915), .075, Vector3.ZERO, true); _block(Vector3(2.55, DECK + .35, -12.6), Vector3(1.9, .7, .5))
	k.at = Transform3D.IDENTITY
	_light(room, Vector3(4.85, DECK + .86, -.70), Color(1., .78, .52), .50, 1.7)

func _captain(k, room: Node3D) -> void:
	k.at = starboard(-21.5)
	k.add("captain_bed")
	var linen := CabinDetail.new()
	linen.cloth(k,"captain_blanket",Vector3(0,.352,.035))
	linen.cloth(k,"pillow",Vector3(-.37,.509,.37),-5.,1)
	linen.cloth(k,"pillow",Vector3(.38,.509,.35),8.,2)
	k.add("mug", Vector3(.92, .998, .11), 40.)
	var books:=Records.new()
	books.bedside(k.at.translated_local(Vector3(-1.02,.998,.11)),true)
	k.at = starboard(-16.)
	k.add("desk"); k.add("mug_full", Vector3(-.27, .8015, .45), -50.); k.add("clipboard", Vector3(.62, .8015, .42), -14.); k.add("headphones", Vector3(-.60, .8015, .50), 30.)
	# The reading lamp and the table belong to the same moving room.
	# Mount just outside the shade (aboard_rooms.py), aim at the writing
	# surface and return the colour of the wood onto the ceramic.
	var desk:Transform3D=k.at
	preload("res://scripts/task_lighting.gd").mount(room,Set.coat("ceramic") as ShaderMaterial,
		desk*Vector3(-.474,1.159,.345),desk*Vector3(-.39,.801,.515),
		Color("ffcf94"),.78,1.24,59.,.037,Color("c69267"),.59,Vector3.UP,true)
	# Soft wall return remains when the shadow budget drops to zero.
	_light(room,desk*Vector3(-.48,1.08,.22),Color("ffbe82"),.115,1.28)
	k.at = Transform3D.IDENTITY
	k.add("chair", Vector3(3.78, DECK, -16.0), 90.); _block(Vector3(3.78, DECK + .35, -16.05), Vector3(.5, .7, .5))
	k.add("rug", Vector3(3.05, DECK, -18.8), 90.)
	k.at = Transform3D(Basis(Vector3.UP, PI), Vector3(2.75, DECK, -13.10)); k.add("bookcase"); _block(Vector3(2.75, DECK + 1.02, -13.26), Vector3(1.25, 2.05, .32))
	books.captain(k.at)
	books.place(room)
	k.add("box", Vector3(-.36, .062 + .392 * 3, .15), 10.); k.add("case_small", Vector3(-.28, .062, .15), 0., Vector3.ZERO, .92); k.add("flask", Vector3(.42, .062 + .392 * 2, .15), 80.)
	CabinDetail.new().ammo(k,Vector3(.30,.062,.15),90.)
	for i in 2: k.at = starboard(-23.66 - .62 * i); k.add("locker")
	_block(Vector3(4.89, DECK + 1.05, -23.97), Vector3(.62, 2.1, 1.22))
	k.at = hall(1., -17.3, DECK + 1.72); k.add("jacket", Vector3(0, 0, .145)); k.box("steel", Vector3(0, .055, .012), Vector3(.05, .05, .024)); k.box("steel", Vector3(0, .055, .07), Vector3(.012, .012, .12))
	k.at = Transform3D.IDENTITY; k.add("boots", Vector3(1.66, DECK, -16.95), 84.)

func _nav(k, room: Node3D) -> void:
	k.add("nav_table", Vector3(-3.3, DECK, -18.5))
	for p in [Vector3(-2.02, DECK, -17.7), Vector3(-2.12, DECK, -19.75)]: k.add("stool", p); _block(p + Vector3(0, .24, 0), Vector3(.34, .48, .34))
	k.add("clipboard", Vector3(-2.74, DECK + .9785, -18.02), 96.); k.add("mug", Vector3(-2.70, DECK + .9785, -19.08), 200.); k.add("tablet", Vector3(-3.86, DECK + .9785, -17.95), -70.)
	for i in 2: k.at = port(-23.1 - .64 * i); k.add("rack")
	_block(Vector3(-4.86, DECK + 1.05, -23.42), Vector3(.66, 2.1, 1.28))
	k.at = Transform3D(Basis(Vector3.UP, PI), Vector3(-4.72, DECK, -13.11)); k.add("rack"); _block(Vector3(-4.72, DECK + 1.05, -13.44), Vector3(.62, 2.1, .66))
	k.at = Transform3D(Basis(Vector3.UP, PI), Vector3(-2.95, DECK + 1.72, -13.10)); k.box("dark", Vector3(0, 0, .02), Vector3(1.2, .6, .04)); k.box("screen6", Vector3(0, 0, .058), Vector3(1.60, .80, .04), Vector3.ZERO, 0.)
	k.at = port(-14.4, DECK + 1.62); k.add("board"); k.paper("service", Vector3(-.36, .02, .019), .44, Vector3(0, 0, -1.5)); k.paper("freight", Vector3(.10, .10, .019), .24, Vector3(0, 0, 2))
	k.at = Transform3D.IDENTITY

func _pharmacy_labels(k:CrewKit):
	if not k._cached.is_empty():return
	const Print=preload("res://scripts/prop_print.gd")
	var ink:=F.new()
	# Use the cabinet's actual front corners and bottle bases. The props
	# are joined by finish in aboard_rooms.med, not one node per package.
	for part in CrewKit.prop("med_cabinet"):
		if part[2] not in ["linen","ceramic","spice","green","blue","carton"]:continue
		var vertices:PackedVector3Array=part[0].surface_get_arrays(part[1])[Mesh.ARRAY_VERTEX]
		for row in 3:
			var y:=1.42+row*.26
			var corners:={}
			var feet:={}
			for v in vertices:
				var h:float=v.y-y
				if h<-.0005 or h>.215:continue
				if absf(v.z-.235)<.0005:
					corners[v.x]=maxf(h,corners.get(v.x,0.))
				elif absf(v.z-.17)<.0005 and h<.0005:
					feet[v.x]=true
			var edge:=corners.keys()
			edge.sort()
			for i in range(1,edge.size(),2):
				var w:float=edge[i]-edge[i-1]
				var h:float=corners[edge[i]]
				if w<.049 or w>.15:continue
				var p:=Vector3(edge[i]-.5*w,y+h*.57,.2358)
				var size:=minf(.82*w,.72*h)
				Print.face(ink,[46,55,35][(i+row)%3],p,size,size*.87)
			# At the base diameter there are two rim vertices and a centre.
			edge=feet.keys()
			edge.sort()
			for i in range(1,edge.size()-1,3):
				var radius:float=(edge[i+1]-edge[i-1])*.5
				if radius<.017 or radius>.035:continue
				var p:=Vector3(edge[i],y+.019,.17)
				Print.wrap(ink,[35,46,55][(row+i/3)%3],p,radius+.00085,.046,PI,-1.,8)
	if ink.empty():return
	# The cabin welder reads float UVs. Strip Forge's packed effect bytes
	# before SurfaceTool imports the labels into the cached room.
	var arrays:=ink._arrays()
	arrays[Mesh.ARRAY_CUSTOM0]=null
	var labels:=ArrayMesh.new()
	labels.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	k._append(k._tool("med_stock"),labels,0,k.at)

func _medbay(k, room: Node3D) -> void:
	k.add("med_bed", Vector3(-3.6, DECK, 7.96)); k.add("scanner", Vector3(-3.6, DECK + 2.80, 9.))
	k.box("graphite", Vector3(-3.6, DECK + 2.98, 9.), Vector3(.10, .44, .10), Vector3.ZERO, .045)
	k.at = port(5.)
	k.repaint["glass"]="med_glazing"
	k.add("med_cabinet")
	k.repaint.erase("glass")
	_pharmacy_labels(k)
	# Low-profile catches and shadow gaps separate the bottles from
	# the lacquered shelves. All parts use the existing room batches.
	for height:float in [1.42,1.68,1.94]:
		for side:float in [-1.,1.]:
			k.box("case_slate",Vector3(side*.645,height+.12,.023),Vector3(1.27,.241,.013),Vector3.ZERO,.002)
		k.box("steel",Vector3(0,height-.012,.294),Vector3(2.526,.018,.027),Vector3.ZERO,.003)
		k.box("graphite",Vector3(0,height-.023,.291),Vector3(2.52,.006,.026),Vector3.ZERO,.001)
	for side:float in [-1.,1.]:
		# Four existing pulls are paired either side of the sliding joints.
		k.box("steel",Vector3(side*.643,1.8,.348),Vector3(.009,.756,.009),Vector3.ZERO,.002)
		for x:float in [-.7,-.587,.586,.699]:
			k.box("steel",Vector3(x,1.8+side*.035,.362),Vector3(.011,.084,.011),Vector3.ZERO,.003)
	k.paper("first aid", Vector3(-1.0, 2.10, .3475), .06, Vector3.ZERO, true)
	k.paper("water", Vector3(.45, 1.36, .017), .036, Vector3.ZERO, true)
	k.at = Transform3D.IDENTITY
	k.add("drip_stand", Vector3(-2.82, DECK, 8.2), 200.); k.add("stool", Vector3(-2.55, DECK, 9.55)); _block(Vector3(-2.55, DECK + .24, 9.55), Vector3(.34, .48, .34))
	for i in 2:
		k.at = port(12.3 + .62 * i); k.add("locker"); k.paper(["oxygen", "first aid"][i], Vector3(0, 1.62, .606), .05, Vector3.ZERO, true)
	_block(Vector3(-4.89, DECK + 1.05, 12.61), Vector3(.62, 2.1, 1.22))
	k.at = Transform3D.IDENTITY
	k.add("case_square", Vector3(-4.86, DECK, 11.1), 86.); k.add("case_small", Vector3(-4.88, DECK + .475, 11.08), 97.); _block(Vector3(-4.86, DECK + .38, 11.1), Vector3(.5, .76, .64))
	k.box("dark", Vector3(-HALL - .02, DECK + 1.62, 11.7), Vector3(.04, .42, .8)); k.box("screen4", Vector3(-HALL - .058, DECK + 1.62, 11.7), Vector3(.04, .58, 1.16), Vector3.ZERO, 0.)
	_light(room, Vector3(-3.6, DECK + 2.36, 9.), Color(.80, .92, 1.), .9, 2.8)

func _armory(k, room: Node3D) -> void:
	for z in [6.9, 9.1, 11.3, 13.5]: k.at = starboard(z); k.add("arms_rack")
	k.at = starboard(9.1); k.paper("stowage", Vector3(0, 2.17, .5515), .035, Vector3.ZERO, true)
	k.at = starboard(11.3)
	var cans := CabinDetail.new()
	for i in 3: cans.ammo(k,Vector3(-.52+i*.21,.12,.30),4.*i,i==1)
	k.at = Transform3D.IDENTITY
	k.add("arms_table", Vector3(2.9, DECK, 6.5))
	cans.ammo(k,Vector3(2.523,DECK+.905,7.30),10.)
	cans.ammo(k,Vector3(2.748,DECK+.905,7.326),-7.,true)
	k.add("rag", Vector3(3.2, DECK + .905, 6.95), 30.); k.add("clipboard", Vector3(3.22, DECK + .899, 5.62), 70.)
	for c in [["case_long", 2.2, 0., 2.], ["case_long", 2.22, .335, -3.], ["case_square", 3.25, 0., 5.]]: k.add(c[0], Vector3(c[1], DECK + c[2], 15.55), c[3] + 180.)
	_block(Vector3(2.6, DECK + .35, 15.55), Vector3(2.1, .7, .5))
	# Four long guns in racks built for sixteen.
	var f := F.new()
	for g in [[6.9, 1.36, C.SHOTGUN], [6.9, 1.76, C.SMG], [9.1, 1.36, C.RIFLE], [9.1, .96, C.MARKSMAN]]:
		f.at = starboard(g[0]) * Transform3D(Basis.IDENTITY, Vector3(-.10, g[1] + .055, .15))
		Arms.new().build(f, g[2])
	var mi := f.place(room, "LongGuns", preload("res://scripts/relay_works.gd").lit([], {"wear": .4}), 30.)
	mi.layers = BAY

func _engine_room(k, below: Node3D) -> void:
	for s in [-1., 1.]:
		for i in 3:
			k.at = Transform3D(Basis(Vector3.UP, -s * PI * .5), Vector3(s * 4.33, 1.45, [4., 8.5, 13.][i]))
			k.add("console_hood"); k.box("screen%d" % [[0, 1, 2], [7, 1, 0]][int(s > 0.)][i], Vector3(0, 0, .006), Vector3(1.34, .67, .02), Vector3.ZERO, 0.)
	# Loop B, the usual job: the valve is tagged, the kit is out, and somebody means to come back to it.
	k.at = Transform3D.IDENTITY
	k.add("toolbox", Vector3(3.62, 0, 9.35), 66.); k.add("worklight", Vector3(3.30, 0, 8.15), 72.); k.add("rag", Vector3(4.02, 0, 8.86), 40.); k.add("wrench", Vector3(3.86, 0, 8.46), 18.); k.add("seal_kit", Vector3(4.06, 0, 9.22), -70.)
	k.at = Transform3D(Basis(Vector3.UP, -PI * .5), Vector3(4.33, 1.45, 8.5)); k.paper("danger", Vector3(.20, -.80, -.026), .17, Vector3(-4, 0, 7), false, .02)
	k.at = Transform3D(Basis(Vector3.UP, -PI * .5), Vector3(4.984, 1.62, 10.74)); k.paper("service", Vector3(-.30, -.72, .02), .30, Vector3(0, 0, -2))
	k.at = Transform3D(Basis.IDENTITY, Vector3(-2.75, 0, .09))
	CabinDetail.new().workbench(k,below)
	_block(Vector3(-2.75, .46, .44), Vector3(2.0, .92, .70))
	k.paper("torque", Vector3(.86, 1.86, .0215), .045, Vector3.ZERO, true)
	_light(below,Vector3(-2.93,1.77,.63),Color("e7ebed"),.17,1.84)
	k.at = Transform3D.IDENTITY
	k.add("jerrycan", Vector3(-4.35, 0, .42), 84.); k.add("jerrycan", Vector3(-4.32, 0, .68), 95.); k.add("bin", Vector3(-2.35, .165, .42), 3.); k.add("bin", Vector3(-3.05, .165, .43), -4.)
	_light(below, Vector3(3.55, .42, 8.35), Color(1., .92, .78), .8, 2.6)

	_core(below)

## The reactor's sight tube. The magnets, bus bars and coolant risers round it are part of the ship's model.
func _core(below: Node3D) -> void:
	var tube := MeshInstance3D.new(); tube.name = "Core"; tube.mesh = Geo.cyl(.64, 3.10, 48); tube.position = Vector3(0, 1.62, 8); tube.layers = BAY
	tube.material_override = Mats.sm("reactor", {"tube": .64}); tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	below.add_child(tube)
	var steel := CrewKit.coat("steel"); var bolt := []
	for end in [[.07, 1.], [3.17, -1.]]:
		var ring := MeshInstance3D.new(); ring.layers = BAY; ring.material_override = steel
		ring.mesh = Geo.lathe(PackedVector2Array([Vector2(.60, 0), Vector2(.76, 0), Vector2(.765, .006), Vector2(.765, .040), Vector2(.755, .050), Vector2(.685, .052), Vector2(.675, .10), Vector2(.645, .104)]), 56)
		ring.transform = Transform3D(Basis.from_scale(Vector3(1, end[1], 1)) if end[1] > 0. else Basis(Vector3.RIGHT, PI), Vector3(0, end[0], 8)); below.add_child(ring)
		for i in 24:
			var a := TAU * (i + .5) / 24.
			bolt.append(Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * .725, end[0] + end[1] * .058, 8 + sin(a) * .725)))
	var bolts := Kit.multi(below, Geo.cyl(.013, .016, 6), steel, bolt, false); bolts.layers = BAY

func _lashed(k:CrewKit,x:float,y:float,height:float,depth:float,web:String):
	# Strap turns over the load, with both tails captive on the tray.
	var z:=.301+depth*.5
	k.box(web,Vector3(x,y+height+.004,.30),Vector3(.047,.009,depth+.016),Vector3.ZERO,.002)
	for side:float in [-1.,1.]:
		var end:=.30+side*(depth*.5+.005)
		k.box(web,Vector3(x,y+height*.5,end),Vector3(.047,height+.009,.009),Vector3.ZERO,.002)
		k.box("steel",Vector3(x,y+.016,end),Vector3(.083,.032,.034),Vector3.ZERO,.003)
	k.box("graphite",Vector3(x,y+height*.57,z+.012),Vector3(.067,.091,.02),Vector3.ZERO,.004)
	k.box("alu",Vector3(x,y+height*.57,z+.026),Vector3(.039,.065,.012),Vector3(-8,0,0),.002)

func _hold(k) -> void:
	# The freight that is already lashed down, port side aft.
	k.at = Transform3D.IDENTITY
	for c in [[24.6, "freight_sand", 1.], [26.6, "olive", -1.5], [28.6, "freight_sand", .6], [30.6, "freight_blue", -.8]]:
		k.repaint = {"paint": c[1]}; k.add("freight_crate", Vector3(-3.9, 0, c[0]), c[2])
		k.paper("freight", Vector3(-3.268, .68, c[0] + .20), .15, Vector3(0, 90, 0), true)
	k.repaint = {"paint": "freight_rust"}; k.add("freight_crate", Vector3(-3.92, 1.255, 26.55), 4., Vector3.ZERO, .75); k.add("freight_crate", Vector3(-3.86, 1.255, 30.5), -7., Vector3.ZERO, .75)
	k.repaint = {}
	# The two 2.1 m bays are split by an upright at local X=0.
	# Left for handling gear, right for fluids and consumables.
	k.at = Transform3D(Basis(Vector3.UP, PI * .5), Vector3(-4.46, 0, 19.5))
	k.add("case_long",Vector3(-1.413,0,.30))
	k.add("case_long",Vector3(-1.413,.33,.30))
	for x:float in [-1.825,-1.001]:_lashed(k,x,0.,.659,.436,"orange_web")
	k.paper("freight",Vector3(-1.405,.467,.517),.128,Vector3.ZERO,true)
	k.add("case_square",Vector3(-.461,0,.30))
	_lashed(k,-.461,0.,.468,.48,"navy")
	# A drained catch tray with a marked empty recess and three retained cans.
	k.box("galv",Vector3(1.06,.027,.30),Vector3(1.81,.054,.467))
	for j in 4:
		var center:=Vector3(.39+j*.442,.055,.30)
		k.box("rubber",center,Vector3(.397,.012,.404))
		if j==1:
			k.paper("keep clear",center+Vector3(0,.008,.02),.065,Vector3(-90,0,0),true)
		else:
			k.repaint={"red":"freight_rust" if j!=3 else "freight_sand"}
			k.add("jerrycan",center+Vector3(0,.006,.028),180.)
			k.paper("hydraulic",center+Vector3(0,.231,.115),.046,Vector3.ZERO,true)
	for j in 5:
		k.box("graphite",Vector3(.169+j*.442,.241,.365),Vector3(.027,.389,.293))
	k.box("orange_web",Vector3(1.054,.19,.426),Vector3(1.819,.049,.018))
	k.box("steel",Vector3(.819,.19,.444),Vector3(.088,.061,.021))
	# Working shelf. A labelled pick bin remains accessible between cases.
	k.repaint={}
	k.add("duffel",Vector3(-1.708,1.24,.30))
	_lashed(k,-1.883,1.24,.284,.32,"orange_web")
	k.add("bin",Vector3(-1.056,1.24,.33))
	k.add("case_small",Vector3(-.406,1.24,.30))
	_lashed(k,-.406,1.24,.308,.335,"graphite")
	k.paper("inspect",Vector3(-.536,1.361,.467),.111,Vector3.ZERO,true)
	k.repaint={"blue":"freight_grey"}
	k.add("bin",Vector3(.452,1.24,.319))
	k.repaint={}
	k.add("box",Vector3(.935,1.24,.30))
	k.add("box",Vector3(.935,1.361,.30))
	_lashed(k,.935,1.24,.242,.164,"navy")
	k.add("strap",Vector3(1.298,1.24,.307),5.)
	for x:float in [-1.056,.452]:
		k.box("steel",Vector3(x,1.272,.539),Vector3(.61,.063,.017))
		for side:float in [-1.,1.]:
			k.box("graphite",Vector3(x+side*.303,1.278,.305),Vector3(.017,.076,.47))
		k.paper("stowage" if x<0 else "sample",Vector3(x,1.274,.548),.045,Vector3.ZERO,true)
	# Light freight overhead, two bays clear for transfer.
	for j in 3:
		var x:float=-1.752+j*.274
		k.add("box",Vector3(x,2.44,.30))
		k.add("box",Vector3(x,2.561,.30))
		_lashed(k,x,2.44,.242,.164,"navy")
	k.add("duffel",Vector3(1.495,2.44,.30))
	_lashed(k,1.31,2.44,.284,.32,"orange_web")
	_lashed(k,1.68,2.44,.284,.32,"orange_web")
	for l in [["stowage",-1.05,1.18],["hydraulic",1.05,1.18],["lift here",-1.05,2.38],["stowage",1.05,2.38]]:
		k.paper(l[0],Vector3(l[1],l[2],.582),.052,Vector3.ZERO,true)
	k.at = Transform3D.IDENTITY
