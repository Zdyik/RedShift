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
	# Pass outboard of the shoulder before approaching the forward glazing.
	var eye := Vector3(34, 18, -4).lerp(Vector3(13, 11.5, -50), u)
	var aim := Vector3(0, 5, -23).lerp(Vector3(0, 5.8, -35), u)
	# Follow each silhouette. The cargo racks and the raised survey rotor
	# occupy the original courier's camera track.
	match ship.ship_index:
		1:
			eye = Vector3(46,23,4).lerp(Vector3(12,11,-62),u)
			aim = Vector3(14,7,-13).lerp(Vector3(0,5,-39),u)
		2:
			eye = Vector3(59,27,3).lerp(Vector3(26,17,-82),u)
			aim = Vector3(19,6,-17).lerp(Vector3(2,5,-39),u)
		3:
			eye = Vector3(54,38,-19).lerp(Vector3(19,14,-67),u)
			aim = Vector3(0,25,-6).lerp(Vector3(0,6,-34),u)
		4:
			eye = Vector3(-53,30,8).lerp(Vector3(-17,21,-75),u)
			aim = Vector3(-6,16,-11).lerp(Vector3(0,11,-45),u)
		5:
			eye = Vector3(51,15,-10).lerp(Vector3(9,19,-79),u)
			aim = Vector3(13,7,-20).lerp(Vector3(0,14,-48),u)
		6:
			eye = Vector3(41,39,18).lerp(Vector3(23,24,-71),u)
			aim = Vector3(0,19,5).lerp(Vector3(3,9,-36),u)
	_track("flyby", eye, aim, lerpf(48, 40, u), 18, .014)

func rings(u: float) -> void:
	# Stay inside the clear diameter as the illuminated hoops pass the lens.
	var eye := Vector3(-44, 28, 141).lerp(Vector3(-26, 18, 120), u)
	_track("rings", eye, Vector3(0, 8, -14), lerpf(36, 39, u), 72.0, 0.009)

func reveal(u: float) -> void:
	var eye := Vector3(-64, -115, 618).lerp(Vector3(-78, -120, 545), u)
	_frame("reveal", port.to_global(eye), ship.to_global(Vector3(0, 5, -5)), port.global_basis.y, lerpf(29, 37, u), 53, 0.021)

func wing(side: float, u: float) -> void:
	if ship.fixed_hull:
		# Street-level details of the gallery, driving wheels and observatory.
		var point: Vector3 = [Vector3(8,15,-14),Vector3(14,6,-22),Vector3(15,16,1)][ship.ship_index-4]
		var look := Vector3(point.x*side,point.y,point.z+19.*u)
		var offset := Vector3(side*48.,7.,-35.+25.*u)
		if ship.ship_index==6: offset.y+=21.
		_track("wing",look+offset,look,39.,15.,.011)
		return
	# Hold the whole moving drive in view through the translation and pitch.
	if side < 0:
		var eye := Vector3(-86,18,-36).lerp(Vector3(-78,11,-18),u)
		_track("wing",eye,Vector3(-13,4,14),lerpf(38.,36.,u),38.,.015)
	else:
		var eye := Vector3(75,26,102).lerp(Vector3(53,31,127),u)
		_track("wing",eye,Vector3(9,5,19),lerpf(39.,36.,u),57.,.012)

func latch(u: float) -> void:
	if ship.fixed_hull:
		var look: Vector3 = [Vector3(-9,13,-26),Vector3(-14,5,-24),Vector3(-8,19,2)][ship.ship_index-4]
		var offset := Vector3(-32.,3.,-15.+13.*u)
		if ship.ship_index==6: offset.y=14.
		_track("latch",look+offset,look,41.,9.,.012)
		return
	# Catch the locking shoes and the power indication on the same axle.
	var eye := Vector3(-47,13,12).lerp(Vector3(-43,11,18),u)
	_track("latch",eye,Vector3(-27.7,8.17,21.25),lerpf(42.,39.,u),5.,.02)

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
	# Keep the view between the landing shoe and the inboard edge of the drive.
	var eye := origin + Vector3(11.7 - u * .4, -5.3, 17.8 - u * .5)
	var aim := origin + Vector3(4.2, -3.65, 12.0)
	if u <= 2.0:
		# The rig is bolted to the plate. A damped impulse follows wheel
		# contact, with a smaller one when the four jaws reach their stops.
		var elapsed := (u - 1.0) * 2.36
		var kick := _impact(elapsed) + .38 * _impact(elapsed - 2.0)
		eye = origin + Vector3(11.9 - .93*u, -4.96 - .17*u, 18.1 - 1.13*u)
		eye.y += kick * .06
		aim = origin + Vector3(4.6, -4.2 - .54 * smoothstep(.0, 1.4, u) - kick * .09, 12.0)
	_frame("gear", port.to_global(eye), port.to_global(aim), port.global_basis.y, 46.0 if u <= 2.0 else 49.0, 7.0, 0.03)

func _impact(seconds: float) -> float:
	return 0.0 if seconds < 0.0 else sin(seconds * 31.0) * exp(-seconds * 8.0)

func parked(u: float) -> void:
	if ship.fixed_hull:
		_track("parked",Vector3(-91,21,-106).lerp(Vector3(-106,18,-92),u),Vector3(0,10,-10),33.5,51.,.016)
		return
	var eye := Vector3(-79, 20, -92).lerp(Vector3(-92, 14, -79), u)
	_track("parked", eye, Vector3(0, 4, -13), 31.8, 52.0, 0.021)

func ignition(u: float) -> void:
	if ship.fixed_hull:
		_track("ignition",Vector3(-58,16,79).lerp(Vector3(-52,20,85),u),Vector3(0,10,33),36.,22.,.018)
		return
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
