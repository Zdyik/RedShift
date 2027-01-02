extends SceneTree
## Reproducible, deliberately short headways. No scripted knockback or hits.
## --fixed-fps 30 --disable-vsync --script res://tests/vesper_road_impacts.gd -- review [film]
const Flow=preload("res://scripts/vesper/motor_flow.gd")
var city
var pilot:PlayerTP
var flow:Flow
var lane:Flow.Lane
var lens:=Camera3D.new()
var failures:=0
var film:=false

func _initialize():_run.call_deferred()

func check(ok:bool,message:String):
	if not ok:
		failures+=1
		push_error(message)

func _driver(kind:int,z:float,speed:float)->Flow.Driver:
	var car:=flow._make(lane,192.-z)
	car.kind=kind
	car.paint=0
	car.length_half=flow.lengths[kind]
	car.turn=0
	car.serial=64
	car.cruise=speed
	car.speed=speed
	lane.cars.append(car)
	return car

func _stage(at:Vector3):
	city.contacts.clear()
	city.injury.reset()
	for driver in lane.cars:
		if driver.ticket!=Vector2i.MAX:flow._release(driver)
	lane.cars.clear()
	pilot.velocity=Vector3.ZERO
	pilot.spawn_at(at,160.)
	pilot.pitch=4.
	city.hud.hide_hud=true
	city.hud.queue_redraw()
	lens.make_current()

func _run():
	var args:=OS.get_cmdline_user_args()
	if not args.has("review"):
		lens.free()
		quit(1)
		return
	film=args.has("film")
	city=preload("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	pilot=city.player
	flow=city.transit.flow
	while city.loading or flow.ticks<4:await process_frame
	city.hud.hide()
	city.visits.hide()
	city.add_child(lens)
	lens.fov=52.
	lens.far=960.
	lane=flow.lanes[Vector3i(0,1,3)]
	print("SOLIDS ",city.contacts.live.size()," vehicles, pedestrians ",city.crowd.road_users().size())
	await _stop()
	await _rear()
	await _strike(false)
	if film:await _strike(true)
	await _side()
	await _crosswalk()
	print("TRAFFIC IMPACT ",failures," failures")
	city.queue_free()
	for i in 8:await process_frame
	quit(int(failures>0))

func _stop():
	_stage(Vector3(2.75,.003,65.))
	var car:=_driver(0,94.,11.)
	for i in 126:
		await process_frame
		lens.look_at_from_position(Vector3(8.,2.15,61.+i*.028),Vector3(2.75,1.,71.-i*.031))
		if i==4:print("CUT yield ",Engine.get_frames_drawn()," 120")
	var solid:StaticBody3D=city.contacts.live.get(car)
	var gap:=192.-car.s-car.length_half-65.
	print("STOP speed ",car.speed," clearance ",gap," hp ",city.injury.hp)
	check(car.speed<.16 and gap>.36 and gap<2. and city.injury.hp==100.,"Missed safe stop")
	check(solid!=null and pilot.test_move(pilot.global_transform,Vector3.BACK*2.),"Missing actual bumper collider")
	pilot.position.x=6.
	for i in 27:await process_frame
	check(car.speed>1.,"Driver did not resume")

func _rear():
	_stage(Vector3(7.,.003,74.))
	var front:=_driver(5,64.,0.)
	front.hold=3.
	var rear:=_driver(6,78.,14.)
	var events:int=city.contacts.car_events
	var peak:=0.
	var gap:=99.
	for i in 102:
		await process_frame
		var target:=192.-front.s+1.8
		lens.look_at_from_position(Vector3(9.,2.1,target-3.5),Vector3(2.75,.88,target))
		if i==4:print("CUT rear ",Engine.get_frames_drawn()," 96")
		peak=maxf(peak,front.speed)
		var one:StaticBody3D=city.contacts.live.get(front)
		var two:StaticBody3D=city.contacts.live.get(rear)
		if one and two:gap=minf(gap,two.position.z-one.position.z-front.length_half-rear.length_half)
	print("REAR events ",city.contacts.car_events-events," pushed ",peak," gap ",gap," final speeds ",front.speed," ",rear.speed)
	check(city.contacts.car_events>events and peak>4. and gap>-.09,"Rear impact failed")
	check(front.dent>0 and rear.dent>0,"No bumper damage")

func _side():
	_stage(Vector3(7.,.003,9.))
	var north:Flow.Lane=flow.lanes[Vector3i(0,0,3)]
	var east:Flow.Lane=flow.lanes[Vector3i(0,0,0)]
	# Both cars start inside the intersection, beyond the signals.
	for branch:Flow.Lane in flow.lanes.values():
		for d:Flow.Driver in branch.cars.duplicate():
			var t:=flow.pose(branch,d)
			if t.origin.length()>26.:continue
			if d.ticket!=Vector2i.MAX:flow._release(d)
			branch.cars.erase(d)
	lane=east
	var target:=_driver(4,194.2,8.)
	lane=north
	var striking:=_driver(3,204.,13.)
	var peak:=0.
	var events:int=city.contacts.car_events
	for i in 102:
		await process_frame
		lens.look_at_from_position(Vector3(10.8,3.2,-4.5+i*.035),Vector3(2.7,1.,4.5-i*.047))
		if i==3:print("CUT side ",Engine.get_frames_drawn()," 96")
		peak=maxf(peak,maxf(absf(target.yaw),absf(striking.yaw)))
	print("SIDE contacts ",city.contacts.car_events-events," yaw ",rad_to_deg(peak)," dent ",target.dent)
	check(peak>.03 and target.dent<0,"Side hit did not turn or damage the struck car")

func _strike(pov:bool):
	_stage(Vector3(2.75,.003,65.))
	var car:=_driver(1,78.,15.)
	if pov:
		city.hud.hide_hud=false
		city.hud.queue_redraw()
		pilot.face(119.)
		pilot.cam.make_current()
	var peak:=0.
	var events:int=city.contacts.events
	var worst:=100.
	var bridge:=0.
	for i in 186:
		await process_frame
		peak=maxf(peak,pilot.position.y)
		worst=minf(worst,city.injury.hp)
		var pos:=pilot.position
		var z:=pos.z+maxf(0.,2.8-i*.087)
		lens.look_at_from_position(Vector3(8.1,1.69,z-2.65),Vector3(2.75,1.02+pos.y*.35,z))
		if i==3:print("CUT ","pov" if pov else "flight"," ",Engine.get_frames_drawn()," 180")
		if i%15==0:print("STEP ",i," foot ",pos," speed ",pilot.velocity," car ",192.-car.s," hp ",city.injury.hp)
		if city.contacts.live.has(car):
			bridge=maxf(bridge,pos.z-(city.contacts.live[car].position.z-car.length_half))
	print("THROW hits ",city.contacts.events-events," rise ",peak," reach ",65.-pilot.position.z," HP ",worst," overlap ",bridge," recovered ",not city.injury.active)
	check(city.contacts.events-events==1 and peak>.35 and worst<80. and worst>0.,"Failed impact/damage or double hit")
	check(pilot.position.z<58. and bridge<.3 and not city.injury.active,"Failed flight or recovery")

func _crosswalk():
	_stage(Vector3(7.,.003,19.))
	# A red-light incursion for the fixture. Synchronise the signal,
	# then let a regular commuter walk into the path of the vehicle.
	var key:=Vector3i(0,0,-1)
	var zebra:=11. if hash(key)%2 else -11.
	flow.clock=6.68
	for branch:Flow.Lane in flow.lanes.values():
		for d:Flow.Driver in branch.cars.duplicate():
			var t:=flow.pose(branch,d)
			if t.origin.length()>38.:continue
			if d.ticket!=Vector2i.MAX:flow._release(d)
			branch.cars.erase(d)
	lane=flow.lanes[Vector3i(0,1,3) if zebra>0. else Vector3i(0,0,3)]
	var car:=_driver(0,zebra+12.1+(0. if zebra>0. else 192.),12.4)
	if zebra>0.:
		car.ticket=lane.end
		car.approach=3
		flow._record(car)
	var prior:int=city.contacts.npc_events
	var peak:=0.
	var reach:=0.
	for i in 126:
		await process_frame
		if not city.crowd.paths.has(key):continue
		var person:Actor=city.crowd.actors[city.crowd.paths[key]]
		var z:=person.position.z+maxf(0.,2.5-i*.09)
		lens.look_at_from_position(Vector3(-3.8,2.05,z-3.4),Vector3(2.75,1.+person.position.y*.4,z))
		if i==3:print("CUT walk ",Engine.get_frames_drawn()," 120")
		peak=maxf(peak,person.position.y)
		reach=maxf(reach,zebra-person.position.z)
	print("CROSSWALK hits ",city.contacts.npc_events-prior," rise ",peak," reach ",reach)
	check(city.contacts.npc_events>prior and peak>.2 and reach>4.,"Commuter not struck")
