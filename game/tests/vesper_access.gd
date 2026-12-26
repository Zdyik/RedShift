extends SceneTree
## godot --headless --path game --fixed-fps 60 --script res://tests/vesper_access.gd
const Plan = preload("res://scripts/vesper/plan.gd")
const Access = preload("res://scripts/vesper/access.gd")
var world
var p: PlayerTP
var failed := false

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, what: String) -> void:
	if ok: return
	failed = true
	printerr("FAIL ",what)

func _inventory() -> void:
	var total := 0
	var opened := 0
	var sides := {}
	for x in range(-Plan.LIMIT,Plan.LIMIT):
		for y in range(-Plan.LIMIT,Plan.LIMIT):
			var c := Vector2i(x,y)
			var i := Access.public_corner(c)
			if Plan.square(c):
				_check(i<0,"public square has no building")
				continue
			total += 4
			if i < 0: continue
			_check(i < 4,"valid corner")
			opened += 1
			var entrance := Access.entry(c,i)
			var front := entrance.origin - entrance.basis.z*Access.DEPTH
			_check(front.distance_to(Access.centre(i)+Vector3.UP*Access.BASE)<.001,"entry local frame")
			sides[Vector2i(i,Access.side(c,i))] = true
	_check(sides.size()==8,"all eight lot-side pairs")
	_check(opened == roundi(total*.2),"20 percent to nearest whole tower")
	for stop: Vector2i in Plan.STOPS:
		_check(Access.public_corner(stop)==0 and Access.side(stop,0)==3,"signed west entrance by stop")
	print("Open ",opened," / ",total,", private ",total-opened,", entrances ",sides.size())

func _key(code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	world._input(event)

func _settle() -> void:
	for tick in 500:
		await process_frame
		if not world.loading and world.jobs.is_empty(): break
	_check(not world.loading and world.jobs.is_empty(),"loaded")
	for i in 9: await physics_frame

func _walk(ticks: int) -> void:
	Input.action_press("f")
	for i in ticks: await physics_frame
	Input.action_release("f")
	for i in 8: await physics_frame

func _jump_to(at: Vector3, yaw: float) -> void:
	p.position = at
	p.face(yaw)
	p.velocity = Vector3.DOWN*.5
	p._reset_after_warp()
	await _settle()

func _ray(a: Vector3,b: Vector3) -> bool:
	var params := PhysicsRayQueryParameters3D.create(a,b,1,[p.get_rid()])
	return not p.get_world_3d().direct_space_state.intersect_ray(params).is_empty()

func _check_suites() -> void:
	var s = world.visits.storey
	var rooms: Array = s.suites.rooms
	_check(rooms.size()==(36 if world.visits.level==1 else 6),"room count")
	for i in rooms.size():
		# From the public corridor, through the door, to just inside the studio.
		var t: Transform3D = s.global_transform * rooms[i]
		_check(not _ray(t*Vector3(0,1.35,5.41),t*Vector3(0,1.35,3.23)),"room %d entrance" % i)
		_check(_ray(t*Vector3(2.,1.35,5.41),t*Vector3(2.,1.35,3.23)),"room %d wall" % i)

func _other_doors() -> void:
	# Test the actual streamed collision shapes at all eight parcel rotations.
	var covered := {}
	for stop: Vector2i in Plan.STOPS:
		world.arrive(stop)
		await _settle()
		var visits = world.visits
		for d: Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN,
			Vector2i(1,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1)]:
			var c := stop+d
			var i := Access.public_corner(c)
			if i < 0: continue
			var side := Access.side(c,i)
			var pair := Vector2i(i,side)
			if d != Vector2i.ZERO and covered.has(pair): continue
			covered[pair] = true
			var frame := Access.entry(c,i)
			frame.origin += Plan.offset(c-world.origin)
			var outside := frame*Vector3(0,.02,3.3)
			await _jump_to(outside,side*90.)
			_check(visits.ready_door,"door prompt at %s" % c)
			_key(KEY_F)
			for j in 36: await physics_frame
			_check(not _ray(frame*Vector3(0,1.2,3.3),frame*Vector3(0,1.2,-18.)),"clear lobby %s" % c)
			_check(_ray(frame*Vector3(2.,1.2,2.),frame*Vector3(2.,1.2,-1.)),"fixed wall %s" % c)
			_check(visits.top > 1 and visits.storey!=null,"district entrance %s" % c)
			visits.reset(world)
	_check(covered.size()==8,"all door orientations tested")
	print("Entered six districts and checked ",covered.size()," entrance orientations")

func _run() -> void:
	_inventory()
	world = load("res://scenes/vesper.tscn").instantiate()
	root.add_child(world)
	await _settle()
	p = world.player
	var v = world.visits
	# Approach the opposite alley-side wall, then try the street door.
	await _jump_to(Vector3(98.,.14,52.5),-90.)
	_check(v.prompt=="No entry" and not v.ready_door,"private sign")
	_key(KEY_F)
	await _walk(72)
	_check(not v.portal and p.position.x<101.,"solid private building")
	await _jump_to(Vector3(11.3,.14,52.5),-90.)
	_check(v.ready_door and v.prompt.begins_with("[F]"),"entrance prompt")
	await _walk(64)
	_check(p.position.x < 14.48,"closed door stops player")
	_key(KEY_F)
	for i in 38: await physics_frame
	_check(v.portal and is_equal_approx(v.portal.travel,1.),"sliding leaves")
	await _walk(253)
	print("Lobby ",p.position," lift ",v.ready_lift," rooms ",v.storey.suites.active.size())
	_check(p.is_on_floor() and v.inside and v.ready_lift and not world.weather.rain.visible,"walk to lift")
	if v.ready_lift:
		_check_suites()
		_key(KEY_F)
		_check(v.selecting and not p.control,"lift capture")
		_key(KEY_ESCAPE)
		_check(not v.selecting and p.control and not world.hud.open,"cancel lift")
		_key(KEY_F)
		_key(KEY_END)
		_key(KEY_ENTER)
		var building = v.portal
		for i in 65:
			await physics_frame
			_check(not world.loading and v.portal==building and world.player==p,"lift stays in the same tower")
		print("Top ",v.top," player ",p.position," floor ",p.is_on_floor())
		_check(v.level==v.top and v.ready_lift and p.control and p.is_on_floor(),"top floor")
		_check(absf(p.position.y-Access.level_y(v.top)-Access.BASE)<.02,"absolute elevation")
		_check(not v.portal.get_parent().get_node("Crown").visible,"window view")
		_key(KEY_B)
		_check(not world.hud.aerial,"aerial disabled inside")
		_check_suites()
		_key(KEY_F)
		_key(KEY_1)
		_key(KEY_2)
		_key(KEY_ENTER)
		for i in 65: await physics_frame
		_check(v.level==12 and v.ready_lift and p.is_on_floor(),"number selection")
		_key(KEY_F)
		_key(KEY_HOME)
		_key(KEY_ENTER)
		for i in 65: await physics_frame
		_check(v.level==1 and v.portal.get_parent().get_node("Crown").visible,"return to lobby")
		await _walk(377)
		for i in 49: await physics_frame
		print("Street ",p.position," portal ",v.portal)
		_check(p.position.x<7. and not v.inside and not v.portal and world.weather.rain.visible,"walk outside and release floor")
	# Use the city map while an interior is mounted.
	await _jump_to(Vector3(11.3,.14,52.5),-90.)
	_key(KEY_F)
	for i in 37: await physics_frame
	await _walk(89)
	_check(v.inside and v.portal,"re-enter")
	# Reach the east gallery through the cross passage and enter room 107.
	await _walk(89)
	p.face(180.)
	await _walk(201)
	p.face(90.)
	await _walk(56)
	print("Suite ",v.storey.to_local(p.position)," ",v.prompt)
	_check(v.prompt.begins_with("107") and p.is_on_floor(),"walk into furnished suite")
	_key(KEY_TAB)
	await process_frame
	_check(v.chart and v.inside,"room directory")
	var release := InputEventKey.new()
	release.physical_keycode = KEY_TAB
	world._input(release)
	_check(not v.chart,"hide directory")
	var room = v.storey
	var before := p.position
	_key(KEY_M)
	_key(KEY_3)
	_key(KEY_ENTER)
	_check(not world.loading and world.hud.waypoint==2,"mark landmark from suite")
	await _settle()
	_check(v.inside and v.portal and v.storey==room and p.control and p.position.distance_to(before)<.02,"keep occupied suite")
	_check(v.prompt.begins_with("107") and world.center==Plan.STOPS[0],"room address unchanged")
	await _other_doors()
	# Let the audio mixer drain footsteps after fixed-rate headless motion.
	for i in 80:
		await process_frame
		OS.delay_msec(10)
	world.queue_free()
	for i in 10: await process_frame
	print("VESPER ACCESS ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)
