extends SceneTree
## godot --headless --path game --fixed-fps 60 -s res://tests/brumere_routes.gd
## Survey the continuous footway between the two running lines, including
## switches, trestles and station tracks. No destination transitions.
const Atlas = preload("res://worlds/brumere/atlas.gd")
const Batch = preload("res://worlds/brumere/batch.gd")
const Districts = preload("res://worlds/brumere/districts.gd")
const Ground = preload("res://worlds/brumere/terrain.gd")
const GRID := float(Ground.EDGE) / Ground.N
const WIDTH := 1.2

# Skip visual instances only. Railway.build still creates every near-field
# collision shape using the production Batch.solid and Batch.solid_basis.
class PhysicsBatch extends Batch:
	func part(_kind: String, _center: Vector3, _size: Vector3, _color: Color,
			_mat: String = "base", _basis: Basis = Basis.IDENTITY, _wear := Wear.GENERAL, _line:=-1) -> void:
		pass

var a := Atlas.new()
var district := Districts.new()
var space: PhysicsDirectSpaceState3D
var ray := PhysicsRayQueryParameters3D.new()
var probe := PhysicsShapeQueryParameters3D.new()
var box := BoxShape3D.new()
var ground := {}
var neighbours := {}
var failures := 0
var samples := 0
var panels := 0
var steepest := 0.
var max_step := 0.
var distance := 0.

func _initialize() -> void:
	run.call_deferred()

func fail(issue: String) -> void:
	if failures < 14: printerr("FAIL ", issue)
	failures += 1

func run() -> void:
	var start := Time.get_ticks_msec()
	district.atlas = a
	root.add_child(district)
	for k: Vector2i in a.blocks:
		var b := PhysicsBatch.new(district.palette)
		district.line.build(b, k, 0)
		var pos: Vector2 = a.blocks[k]
		b.root.position = Vector3(pos.x, 0., pos.y)
		b.root.name = "Track_%d_%d" % [k.x, k.y]
		root.add_child(b.root)
	# Add the same nearby streets, stations and signal box as the playable scene.
	for city in Atlas.CITIES.size():
		var centre: Vector2 = Atlas.CITIES[city]
		district._schedule(Vector4i(Districts.STATION, city, 0, 0), 0, centre, 0.)
		for i in range(-23, 24):
			if i == 0 or not a.occupied(Vector2i(i, 0), city): continue
			district._schedule(Vector4i(Districts.CITY, city, i, 0), 0, centre + Vector2(i * Districts.BLOCK, 0), 0.)
	district._schedule(Vector4i(Districts.SWITCH, 0, 0, 0), 0, Atlas.SWITCH, 0.)
	while not district.pending.is_empty(): district.advance()
	await physics_frame
	await physics_frame
	space = root.world_3d.direct_space_state
	probe.shape = box
	for line in a.routes.size():
		var route := a.routes[line]
		for j in range(route.size() - 1): inspect(route[j], route[j + 1])
	var connected := {Atlas.CITIES[0]: true}
	var queue: Array[Vector2] = [Atlas.CITIES[0]]
	while not queue.is_empty():
		var p: Vector2 = queue.pop_back()
		for other: Vector2 in neighbours.get(p, []):
			if connected.has(other): continue
			connected[other] = true
			queue.append(other)
	for city in Atlas.CITIES.size():
		if not connected.has(Atlas.CITIES[city]): fail("Unreachable " + Atlas.NAMES[city])
	if connected.size() != neighbours.size(): fail("Disconnected branch")
	print("Connected vertices ", connected.size(), "/", neighbours.size(), ", panels ", panels,
		", playable km ", distance/1000., ", ground vertices ", ground.size(), ", rays ", samples)
	print("Peak grade ", steepest * 100., "%, maximum change over <= 2 m ", max_step, " m")
	print("BRUMERE ROUTES ", failures, " failures in ", Time.get_ticks_msec()-start, " ms")
	quit(1 if failures else 0)

func inspect(p: Vector2, q: Vector2) -> void:
	# Exclude only the invisible overrun beyond the player boundary.
	if p.abs().x > Atlas.LIMIT or q.abs().x > Atlas.LIMIT: return
	var before := failures
	var u := Vector3(p.x, a.grade(p.y), p.y)
	var v := Vector3(q.x, a.grade(q.y), q.y)
	var tangent := (v - u).normalized()
	var side := tangent.cross(Vector3.UP).normalized()
	var axes := Basis(tangent, side.cross(tangent), side)
	var span := p.distance_to(q)
	panels += 1
	distance += span
	steepest = maxf(steepest, absf(u.y - v.y) / span)
	if absf(u.y - v.y) > .02 * span: fail("Excessive grade near " + str(p))
	# A whole-panel prism tests player clearance continuously, not just where
	# the rays land. Its lower face is 6 cm above the collision deck.
	box.size = Vector3(u.distance_to(v) + .02, 1.92, WIDTH)
	probe.transform = Transform3D(axes, (u+v)*.5 + Vector3.UP*1.095)
	var hits := space.intersect_shape(probe, 1)
	if not hits.is_empty():
		fail("Obstruction %s to %s from %s" % [p, q, hits[0].collider.get_parent().name])
	var count := ceili(span / 2.)
	var last := INF
	for i in count + 1:
		var here := u.lerp(v, float(i) / count)
		ray.from = here + Vector3.UP * .38
		ray.to = here - Vector3.UP * .45
		var floor_hit := space.intersect_ray(ray)
		samples += 1
		if floor_hit.is_empty() or absf(floor_hit.position.y - here.y - .075) > .03:
			fail("Missing or displaced rail deck at " + str(here))
			continue
		var y: float = floor_hit.position.y
		if is_finite(last):
			max_step = maxf(max_step, absf(y-last))
			if absf(y-last) > .052: fail("Step at " + str(here))
		last = y
	check_terrain(p, q)
	if before != failures: return
	if not neighbours.has(p): neighbours[p] = []
	if not neighbours.has(q): neighbours[q] = []
	neighbours[p].append(q)
	neighbours[q].append(p)

func check_terrain(p: Vector2, q: Vector2) -> void:
	# Each near terrain triangle spans at most one grid diagonal. If all
	# vertices within that distance stay below grade, so does its interior.
	var radius := GRID * sqrt(2.) + WIDTH * .5
	var lo := Vector2i(((p.min(q) - Vector2.ONE * radius) / GRID).ceil())
	var hi := Vector2i(((p.max(q) + Vector2.ONE * radius) / GRID).floor())
	for z in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var key := Vector2i(x, z)
			if ground.has(key): continue
			var at := Vector2(key) * GRID
			if at.distance_to(Geometry2D.get_closest_point_to_segment(at,p,q)) > radius: continue
			ground[key] = true
			if a.sample(at).x > a.grade(at.y) + .02: fail("Terrain through track at " + str(at))
