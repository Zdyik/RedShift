extends SceneTree
## --headless --fixed-fps 60 --script res://tests/vesper_commuters.gd
const Crowd := preload("res://scripts/vesper/crowd.gd")
const Contacts := preload("res://scripts/vesper/road_contacts.gd")
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, msg: String) -> void:
	if ok: return
	failures += 1
	printerr("FAIL ",msg)

func solid(at: Vector3, shape: Shape3D) -> void:
	var block := StaticBody3D.new()
	var holder := CollisionShape3D.new()
	holder.shape = shape
	block.add_child(holder)
	block.position = at
	root.add_child(block)

func _run() -> void:
	solid(Vector3.ZERO,WorldBoundaryShape3D.new())
	var wall := BoxShape3D.new()
	wall.size = Vector3(.25,6.,60.)
	solid(Vector3(7.,3.,0.),wall)
	var crowd := Crowd.new()
	root.add_child(crowd)
	crowd.populate()
	var pool := crowd.road_users()
	var zero := Vector2i.ZERO
	crowd.follow(Vector3.ZERO,zero,0.)
	check(pool.size()==crowd.paths.size(),"active walker list, excluding kitchen attendants")
	for chef in crowd.cooks: check(not chef in pool,"no kitchen attendant")
	for t in 640:
		crowd.signal_clock = t*.1
		crowd.follow(Vector3.ZERO,zero,.1)
		for d in 2:
			var walker := crowd.actors[crowd.paths[Vector3i(0,0,-1-d)]]
			var along: Vector3 = Crowd.Flow.AX[d]
			var phase := fposmod(crowd.signal_clock+Crowd.Flow.offset(zero,d),32.)
			if phase>=Crowd.Flow.GREEN:
				check(absf(walker.position.dot(along))>=10.59,"no red-light crossing")
	await physics_frame
	crowd.signal_clock = 6.
	crowd.follow(Vector3.ZERO,zero,0.)
	var a := crowd.actors[crowd.paths[Vector3i(0,0,-1)]]
	var start := a.position
	var v := crowd.road_velocity(a)
	crowd.road_hit(a,Vector3(9.,4.,0.),11.,Vector3.RIGHT)
	check(crowd.road_velocity(a).is_equal_approx(v+Vector3(9.,4.,0.)),"impulse added once")
	var shift := Vector3(1152.,0.,0.)
	crowd.shift_origin(shift)
	check(a.position.distance_to(start+shift)<.001,"origin moves actor")
	check(a.position.distance_to(crowd._falls[a].position)<.001,"origin moves body")
	crowd.shift_origin(-shift)
	var peak := 0.
	var far_x := 0.
	var low := 2.
	var prev := start
	for frame in 600:
		await physics_frame
		crowd.follow(Vector3.ZERO,zero,1./60.)
		peak = maxf(a.position.y,peak)
		far_x = maxf(a.position.x,far_x)
		low = minf(crowd.road_height(a),low)
		check(a.position.distance_to(prev)<.29,"no warp")
		prev = a.position
		if not crowd._falls.has(a): break
	check(peak>.6 and peak<1.,"airborne on impact")
	check(far_x<=6.88 and far_x>4.,"swept against the wall")
	check(low<.7,"prone collider")
	check(not crowd._falls.has(a) and a.position.distance_to(start)<.18 and a.health>0.,"resumes walking")
	var before := a.health
	crowd.road_hit(a,Vector3(0.,0.,-1.5),1.5,Vector3.FORWARD)
	for frame in 120:
		await physics_frame
		crowd.follow(Vector3.ZERO,zero,1./60.)
		check(crowd.road_height(a)>1.4,"small graze leaves a pedestrian upright")
		if not crowd._falls.has(a): break
	check(a.health>=before,"graze does not cost health")
	# Feed a moving bumper through the regular collision dispatcher. The
	# same pair may overlap in two solve steps but pays for one impact.
	a = crowd.actors[crowd.paths[Vector3i(0,0,-2)]]
	var contacts := Contacts.new()
	root.add_child(contacts)
	var d := Crowd.Flow.Driver.new()
	d.kind = 0
	d.speed = 13.
	contacts._admit(d,null,null,{})
	var car := contacts.live[d]
	car.course = Vector2.UP
	car.position = a.position+Vector3.BACK*(car.hull.half.y+.18)
	car.hull.place(car.transform,car.course*d.speed,0.)
	var initial := a.health
	for i in 2:
		contacts._person(car,a,crowd.road_velocity(a),crowd.road_height(a),1./60.,0.,null,crowd)
	check(contacts.npc_events==1 and a.health<initial,"moving bumper hurts once")
	check(crowd.road_velocity(a).y>1. and d.speed<13.,"transfer from driver to pedestrian")
	var point := a.position
	for i in 8: await physics_frame
	check(a.position.y>point.y+.1 and a.position.z<point.z-1.,"launch clears bonnet")
	crowd.reset()
	check(pool.is_empty() and crowd._falls.is_empty() and crowd.free_slots.size()==Crowd.WALKERS,"no stale fall after transit")
	contacts.clear()
	contacts.queue_free()
	crowd.queue_free()
	for i in 8:await process_frame
	print("VESPER COMMUTERS peak ",peak," wall ",far_x," prone ",low," failures ",failures)
	quit(int(failures>0))
