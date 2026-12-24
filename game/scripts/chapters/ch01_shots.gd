extends RefCounted
## Chapter 1 exterior photography. Poses are in ship or dock space, focus is
## measured along the optical axis. The pilot's eye sits well forward of the CG.

var camera: Camera3D
var lens: CameraAttributesPractical
var ship: Vessel
var port: Station
var name := ""
var follow_basis := Basis.IDENTITY

func _init(ext: Camera3D, vessel: Vessel, station: Station) -> void:
	camera = ext
	ship = vessel
	port = station
	lens = CameraAttributesPractical.new()
	lens.dof_blur_far_enabled = true
	lens.dof_blur_near_enabled = true
	camera.attributes = lens

func _frame(id: String, eye: Vector3, aim: Vector3, up: Vector3, angle: float, depth: float, blur: float) -> void:
	name = id
	camera.global_transform = Transform3D(Basis.looking_at(aim - eye, up), eye)
	camera.fov = angle
	var distance := eye.distance_to(aim)
	lens.dof_blur_near_distance = maxf(0.1, distance - depth)
	lens.dof_blur_near_transition = maxf(3.0, depth * 0.8)
	lens.dof_blur_far_distance = distance + depth
	lens.dof_blur_far_transition = maxf(9.0, depth * 2.8)
	lens.dof_blur_amount = blur

func _track(id: String, offset: Vector3, look: Vector3, angle: float, depth := 52.0, blur := 0.026) -> void:
	_frame(id, ship.to_global(offset), ship.to_global(look), port.global_basis.y, angle, depth, blur)

func chase(pilot: Transform3D, offset: Vector3, look: Vector3, delta: float, fixed: bool) -> void:
	# Keep distance invariant at full thrust. Only lag the attitude, never the translation.
	if name != "chase" or fixed:
		follow_basis = pilot.basis
	else:
		follow_basis = follow_basis.slerp(pilot.basis, 1.0 - exp(-6.5 * delta))
	_frame("chase", pilot.origin + follow_basis * offset, pilot * look, follow_basis.y, 48.0, 74.0, 0.008)

func orbit(u: float) -> void:
	# Hold the ship below the relay as the camera catches the exhaust.
	var eye := Vector3(108, 14, 354).lerp(Vector3(42, 25, 146), u)
	var aim := Vector3(33, 77, -15).lerp(Vector3(8, 26, -5), u)
	_track("orbit", eye, aim, lerpf(53, 46, u), 40000, 0.0)

func flyby(u: float) -> void:
	# Pass outboard of the collar before approaching the forward glazing.
	var eye := Vector3(34, 18, -4).lerp(Vector3(13, 11.5, -50), u)
	var aim := Vector3(0, 5, -23).lerp(Vector3(0, 5.8, -35), u)
	_track("flyby", eye, aim, lerpf(48, 40, u), 18, .014)

func rings(u: float) -> void:
	# Stay inside the clear diameter as the illuminated hoops pass the lens.
	var eye := Vector3(-44, 28, 141).lerp(Vector3(-26, 18, 120), u)
	_track("rings", eye, Vector3(0, 8, -14), lerpf(36, 39, u), 72.0, 0.009)

func reveal(u: float) -> void:
	var eye := Vector3(-64, -115, 618).lerp(Vector3(-78, -120, 545), u)
	_frame("reveal", port.to_global(eye), ship.to_global(Vector3(0, 5, -5)), port.global_basis.y, lerpf(29, 37, u), 53, 0.021)

func wing(side: float, u: float) -> void:
	# Inbound the nose leads into both arcs. Outbound the engine cluster frames the release.
	if side < 0:
		var eye := Vector3(-35, 13, -42).lerp(Vector3(-21, 7, -34), u)
		# Give the two tips room at maximum vertical travel, then push in
		# on the locks as the ring closes and the blue coupling engages.
		eye.z -= 17.0 * sin(PI * smoothstep(.0, .94, u))
		var aim := Vector3(-19, 5.5, 16).lerp(Vector3(-6, 5.5, 16), smoothstep(.12, .92, u))
		_track("wing", eye, aim, lerpf(47, 44, u), 29.0, .022)
	else:
		_track("wing", Vector3(30-14*u,33-11*u,94+7*u), Vector3(6,5,14), 46.0, 37.0, 0.016)

func traverse(u: float) -> void:
	# A crane follows the running lights, then eases down toward the touchdown circle.
	var eye := Vector3(-73, -100, 399).lerp(Vector3(-26, -143, 369), u)
	var aim := ship.to_global(Vector3(0, 3, -5)).lerp(port.to_global(port.pad), 0.16 * (1.0 - u))
	_frame("traverse", port.to_global(eye), aim, port.global_basis.y, lerpf(35, 38, u), 54, 0.022)

func descend(u: float) -> void:
	var eye := port.pad + Vector3(-54, 12, -95).lerp(Vector3(-68, 6, -80), u)
	_frame("descent", port.to_global(eye), ship.to_global(Vector3(0, 3, -15)), port.global_basis.y, 36.0, 45, 0.032)

func gear(u: float) -> void:
	# Stationary pad reference retains the suspension movement through compression.
	var origin := port.pad + Vector3.UP * Vessel.GEAR_HEIGHT
	var eye := origin + Vector3(13.5 - u * 0.4, -5.3, 2.0 - u * 0.5)
	var aim := origin + Vector3(4.2, -3.65, 11.0)
	if u <= 2.0:
		# The rig is bolted to the plate. A damped impulse follows wheel
		# contact, with a smaller one when the four jaws reach their stops.
		var elapsed := (u - 1.0) * 2.36
		var kick := _impact(elapsed) + .38 * _impact(elapsed - 2.0)
		eye = origin + Vector3(16.6 - 1.25*u, -4.83 - .17*u, -2.9 + 1.9*u)
		eye.y += kick * .06
		aim = origin + Vector3(4.6, -4.2 - .54 * smoothstep(.0, 1.4, u) - kick * .09, 12.0)
	_frame("gear", port.to_global(eye), port.to_global(aim), port.global_basis.y, 46.0 if u <= 2.0 else 49.0, 7.0, 0.03)

func _impact(seconds: float) -> float:
	return 0.0 if seconds < 0.0 else sin(seconds * 31.0) * exp(-seconds * 8.0)

func parked(u: float) -> void:
	var eye := Vector3(-76, 32, -79).lerp(Vector3(-80, 26, -67), u)
	_track("parked", eye, Vector3(0, 5, -13), 38.0, 49.0, 0.025)

func ignition(u: float) -> void:
	var eye := Vector3(-43, 13, 83).lerp(Vector3(-36, 11, 79), u)
	_track("ignition", eye, Vector3(0, 5, 34), 37.0, 23.0, 0.036)

func turn(u: float) -> void:
	# Pan with the centre of mass as the bow sweeps past the viewer.
	var eye := Vector3(-54, -150, 337).lerp(Vector3(-61, -158, 456), u)
	_frame("turn", port.to_global(eye), ship.to_global(Vector3(0, 5, -7)), port.global_basis.y, 37.0, 59.0, 0.024)

func depart(u: float) -> void:
	var eye := Vector3(-108, -114, 343).lerp(Vector3(-114, -117, 429), u)
	_frame("depart", port.to_global(eye), ship.to_global(Vector3(0, 6, 3)), port.global_basis.y, lerpf(30, 39, u), 55.0, 0.022)

func escape(u: float) -> void:
	var eye := Vector3(26, 18, 139).lerp(Vector3(11, 13, 126), u)
	_track("escape", eye, Vector3(0, 7, -15), lerpf(38, 42, u), 72.0, 0.012)
