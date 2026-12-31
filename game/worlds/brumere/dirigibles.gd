extends Node3D
## Two scheduled mail runs above the active city. Hull local +X is the bow.
const Atlas = preload("atlas.gd")
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const SIDES := [-1., 1.]
const IRON := Color("192a32")
const RUSSET := Color("743527")
const BRASS := Color("ce8543")
const GOLD := Color("ffc376")
const LIGHT := Color("ffbb60")
const ENSIGNS := [Color("802837"), Color("a24023"), Color("176451"), Color("3c4573"), Color("753854")]
const AXIAL := Basis(Z, -PI * .5)

var atlas: Atlas
var _ships: Array[Node3D] = []
var _fans: Array[Node3D] = []
var _silk := ShaderMaterial.new()
var _city := -1
var _elapsed := 0.

func setup(palette: Dictionary) -> void:
	var b := Batch.new(palette)
	_envelope(b)
	_gondola(b)
	_empennage(b)
	var mail := b.finish()
	_ships.append(mail)
	_ships.append(mail.duplicate())
	for i in _ships.size():
		var ship := _ships[i]
		ship.name = "Packet" if i == 0 else "Freighter"
		for s: float in SIDES:
			var rotor := _propeller(palette)
			rotor.position = Vector3(-9.8, -10.62, s * 7.35)
			ship.add_child(rotor)
			_fans.append(rotor)
		add_child(ship)
	visible = false

func advance(player: Vector2, origin: Vector2, dt: float) -> void:
	var city := atlas.nearest(player)
	var centre: Vector2 = Atlas.CITIES[city]
	# Keep the two mail runs alive as far out as the station skyline.
	# Advance the timetable without drawing while the city is unloaded.
	if city != _city:
		_city = city
		_elapsed = 0.
		_silk.set_shader_parameter("pennant", ENSIGNS[city])
	_elapsed += dt
	visible = player.distance_squared_to(centre) < 4200. * 4200.
	if not visible: return
	for i in _ships.size():
		var phase := .68 + city*1.227 - _elapsed * .022 if i == 0 else 2.39 + _elapsed * .0094
		var orbit := Vector2(sin(phase), -cos(phase)) * (140. if i == 0 else 586.)
		var p := centre - origin + orbit
		var course := PI - phase if i == 0 else -phase
		var t := _elapsed * .294 + i * 3.
		var drift := Basis(Y, course) * Basis(Z, sin(t) * .018) * Basis(X, cos(t * .723) * .041)
		var y := atlas.grade(centre.y) + (91. if i == 0 else 103.) + 1.4 * sin(t)
		_ships[i].transform = Transform3D(drift, Vector3(p.x, y, p.y))
		for j in 2:
			_fans[i * 2 + j].rotation.x = _elapsed * SIDES[j] * (5.5 if i == 0 else 7.1)

func _envelope(b: Batch) -> void:
	var silk := SphereMesh.new()
	silk.radial_segments = 96
	silk.rings = 38
	silk.height = 2.
	silk.radius = 1.
	_silk.shader = preload("envelope.gdshader")
	_silk.set_shader_parameter("weave", preload("res://assets/surfaces/rough_linen_diff_1k.jpg"))
	var hull := MeshInstance3D.new()
	hull.mesh = silk
	hull.material_override = _silk
	hull.basis = AXIAL
	hull.custom_aabb = AABB(Vector3(-11., -28., -11.), Vector3(22., 56., 22.))
	b.root.add_child(hull)
	# End caps, mooring spindle, bow lantern and upper beacon.
	for s: float in SIDES:
		b.rod(X * s * 26.66, X * s * 27.6, 2.19 if s > 0. else 1.64, BRASS, "brass")
		b.rod(X * s * 27.6, X * s * 29.6, .47, IRON, "iron")
		b.part("sphere", X * s * 29.58, Vector3.ONE * 1.13, LIGHT if s > 0. else Color("ff3726"), "glow")
	b.rod(Vector3(3., 9., 0.), Vector3(3., 10.9, 0.), .15, IRON, "iron")
	b.part("sphere", Vector3(3., 10.97, 0.), Vector3.ONE * .81, LIGHT, "glow")
	# Catenary rigging tied into the reinforced longitudinal strakes.
	for s: float in SIDES:
		for j in range(-3, 4):
			var x := j * 6.
			var t := x / 27.4
			var r := 9.16 * sqrt(1. - t * t) * (1. + .19 * t)
			var eye := Vector3(x, -.59 * r, s * .808 * r)
			b.part("sphere", eye, Vector3.ONE * .681, GOLD, "brass")
			for d: float in SIDES:
				var keel := Vector3(x * .556 + d * 1.85, -11.44, s * 2.371)
				b.rod(eye, keel, .094, IRON, "iron")

func _gondola(b: Batch) -> void:
	b.part("sphere", Y * -14.445, Vector3(24.41, 4.45, 5.47), RUSSET, "wood")
	b.box(Y * -12.988, Vector3(20.54, 3.127, 4.78), IRON, "iron")
	b.box(Y * -11.374, Vector3(23.96, .484, 5.713), BRASS, "brass")
	b.box(Y * -14.346, Vector3(22.41, .405, 5.44), GOLD, "brass")
	b.box(Y * -16.377, Vector3(12., .693, 1.27), IRON, "iron")
	for s: float in SIDES:
		# A continuous band of narrow saloon windows and a glazed observation bay.
		for i in range(-6, 7):
			b.box(Vector3(i * 1.536, -12.842, s * 2.411), Vector3(1.127, 1.653, .109), LIGHT, "glow")
		b.rod(Vector3(-10.26, -12.314, s * 2.5), Vector3(10.26, -12.314, s * 2.5), .077, GOLD, "brass")
		b.box(Vector3(s * 10.37, -12.842, 0), Vector3(.24, 1.58, 3.86), LIGHT, "glow")
		for i in range(-1, 2):
			b.box(Vector3(s * 10.52, -12.842, i * 1.356), Vector3(.21, 1.75, .146), IRON, "iron")
		# Outrigger engine pods and triangulated mounting trusses.
		var hub := Vector3(-6.833, -10.62, s * 7.35)
		b.part("sphere", hub, Vector3(5.23, 2.287, 2.287), IRON, "iron")
		for d: float in SIDES:
			b.rod(hub + X * d * .98, hub + X * d * 1.268, 1.087, GOLD, "brass")
			b.rod(hub, Vector3(-6.83 + d * 3.763, -13.62, s * 2.43), .228, BRASS, "brass")
			b.rod(hub, Vector3(-6.83 + d * 3.763, -6.97, s * 4.587), .147, IRON, "iron")
		b.rod(hub - X * 1.27, hub - X * 3.29, .363, GOLD, "brass")
		b.part("sphere", hub + X * 2.514, Vector3.ONE * .984, LIGHT, "glow")

func _empennage(b: Batch) -> void:
	# Four swept fins with stepped trailing edges and brass spars.
	for i in 4:
		var rot := Basis(X, i * PI * .5)
		var a := X * -14. + rot.y * 5.
		var tip := X * -27.43 + rot.y * 12.28
		b.rod(a, tip, .229, GOLD, "brass")
		for j in 5:
			var p := a.lerp(tip, j * .2 + .1)
			var width := 9.9 - j * 1.46
			b.part("box", p - X * width * .5, Vector3(width, 1.482, .522), RUSSET, "iron", rot)
			b.part("box", p - X * (width - .52), Vector3(.379, 1.503, .634), GOLD, "brass", rot)
		b.rod(X * -23. + rot.y * 2.18, tip, .16, IRON, "iron")
		b.part("sphere", tip, Vector3.ONE * .821, LIGHT, "glow")

func _propeller(palette: Dictionary) -> Node3D:
	var b := Batch.new(palette)
	for i in 4:
		var axes := Basis(X, i * PI * .5)
		b.part("box", axes.y * 1.829, Vector3(.269, 3.623, .656), BRASS, "brass", axes * Basis(Y, .511))
		b.part("box", axes.y * 3.673, Vector3(.278, .417, .667), GOLD, "brass", axes * Basis(Y, .511))
	return b.finish(false)
