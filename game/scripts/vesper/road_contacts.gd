extends Node3D
## Near-field solid cars on the same clock and paths as the rendered fleet.
## A driver keeps its identity through turns, slip roads and origin changes.
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Express=preload("res://scripts/vesper/motor_express.gd")
const Impact=preload("res://scripts/vesper/motor_impact.gd")
const Injury=preload("res://scripts/vesper/pedestrian_hit.gd")
const FX=preload("res://scripts/vesper/crash_fx.gd")
const Crowd=preload("res://scripts/vesper/crowd.gd")
const RADIUS:=92.
const CELL:=8.
const UP:=Vector3.UP
const SHAPES_PER_KIND:=3

class Car extends StaticBody3D:
	var hull:Impact.Hull
	var driver:Flow.Driver
	var lane:Flow.Lane
	var road:Express.Road
	var course:=Vector2.ZERO
	var tick:=-1
	var touched:Dictionary={}
	var platform:=CollisionShape3D.new()
	var upper:=CollisionShape3D.new()
	var freight:CollisionShape3D

	func _init():
		collision_mask=0
		add_to_group(&"vesper_vehicles")
		add_child(platform)
		add_child(upper)

	func assign(car:Flow.Driver,shapes:Array[BoxShape3D]):
		driver=car
		driver.physical=true
		hull=Impact.Hull.new(driver.kind)
		var slot:=SHAPES_PER_KIND*car.kind
		var box:=hull.freight
		if not shapes[slot]:
			var frame:=BoxShape3D.new()
			frame.size=Vector3(hull.half.x*2.,hull.hood-.105,hull.half.y*2.)
			shapes[slot]=frame
			var cabin:=BoxShape3D.new()
			cabin.size=Vector3(hull.half.x*2.-.26,hull.cab_height-hull.hood,hull.cab.y-hull.cab.x)
			shapes[slot+1]=cabin
			if box!=Vector4.ZERO:
				var bay:=BoxShape3D.new()
				bay.size=Vector3(box.x*2.,box.y-hull.hood,box.w-box.z)
				shapes[slot+2]=bay
		platform.shape=shapes[slot]
		platform.position=UP*(hull.hood+.105)*.5
		upper.shape=shapes[slot+1]
		upper.position=Vector3(0.,(hull.cab_height+hull.hood)*.5,-(hull.cab.x+hull.cab.y)*.5)
		if box!=Vector4.ZERO:
			if not freight:
				freight=CollisionShape3D.new()
				add_child(freight)
			freight.shape=shapes[slot+2]
			freight.position=Vector3(0.,(box.y+hull.hood)*.5,(box.z+box.w)*.5)
		elif freight:
			# This pooled body may have carried a cargo box last frame.
			freight.shape=null
		collision_layer=1
		tick=-1

	func release():
		driver.physical=false
		driver.hazard=INF
		driver.reaction=0.
		driver.hold=0.
		driver.drift=Vector2.ZERO
		driver.skid=Vector2.ZERO
		driver.spin=0.
		driver.yaw=0.
		driver=null
		lane=null
		road=null
		collision_layer=0
		touched.clear()

	func integrate(dt:float):
		var d:=driver
		if not d.skid.is_zero_approx() or d.spin!=0.:
			# The road constrains heave and roll. Allow short lateral and
			# reverse skids within the carriageway before guidance resumes.
			var width:=1.12 if road or lane.grade else 2.18
			d.drift=(d.drift+d.skid*dt).limit_length(width)
			d.skid=d.skid.move_toward(Vector2.ZERO,d.grip*dt)
			if d.drift.length_squared()>=width*width-.001:d.skid=Vector2.ZERO
			d.yaw=clampf(d.yaw+d.spin*dt,-.67,.67)
			d.spin=move_toward(d.spin,0.,d.grip*.66*dt)
		elif d.hold<=0.:
			d.drift=d.drift.move_toward(Vector2.ZERO,dt*.71)
			d.yaw=move_toward(d.yaw,0.,dt*.42)

	func sample(flow:Flow,origin:Vector3,dt:float):
		integrate(dt)
		var pose:Transform3D
		if lane:pose=flow.pose(lane,driver)
		else:
			var s:=driver.s-driver.last_move*(1.-flow.accumulator/Flow.STEP)
			pose=driver.displaced(Express.pose(road,s,flow.axles[driver.kind]))
		pose.origin-=origin
		course=Impact.flat(-pose.basis.z).normalized().rotated(-driver.yaw)
		var prior:=hull.pos
		hull.place(pose,course*driver.speed+driver.skid,driver.spin)
		if tick>=0 and prior.distance_squared_to(hull.pos)<9.:hull.old=prior
		tick=flow.ticks
		transform=pose
		driver.hazard=INF

	func commit(remaining:float):
		var d:=driver
		var next:=maxf(0.,hull.vel.dot(course))
		d.skid=hull.vel-course*next
		d.spin=hull.spin
		# The route planner runs at 20 Hz. Replace only the unconsumed
		# part of its current step so the car cannot coast through a hit.
		var move:=next*Flow.STEP
		var correction:=(move-d.last_move)*remaining
		d.s+=correction
		d.distance+=correction
		d.last_move=move
		d.speed=next

	func separate(delta:Vector2):
		driver.drift+=delta
		hull.pos+=delta
		position+=Impact.space(delta)

	func dent(point:Vector2,energy:float):
		# Store the deepest local crush on this vehicle. The integer in
		# the blue channel is independent of its fractional paint colour.
		if energy<maxf(1150.,driver.crush_energy):return
		driver.crush_energy=energy
		var r:=point-hull.pos
		var x:=r.dot(hull.right)
		var z:=-r.dot(hull.forward)
		var side:=absf(x)*hull.half.y>absf(z)*hull.half.x
		var strength:=clampi(roundi(sqrt(energy/1700.)),1,7)
		var column:=clampi(roundi(x*4.)+4,0,8)
		var row:=clampi(roundi(z*4.)+11,0,22)
		driver.dent=(1+column+9*row+207*(strength-1))*(-1 if side else 1)

var fx:=FX.new()
var live:Dictionary[Flow.Driver,Car]={}
var _free:Array[Car]=[]
var _shapes:Array[BoxShape3D]=[]
var _last_tick:=-1
var _last_eye:=Vector3.INF
var _now:=0.
var events:=0
var car_events:=0
var npc_events:=0

func _ready():
	_shapes.resize(Impact.MASS.size()*SHAPES_PER_KIND)
	add_child(fx)

func clear():
	for car in live.values():
		car.release()
		_free.append(car)
	live.clear()
	_last_tick=-1
	_last_eye=Vector3.INF
	fx.clear()

func shift_origin(delta:Vector3):
	for car:Car in live.values():
		car.position+=delta
		car.hull.pos+=Impact.flat(delta)
	fx.shift_origin(delta)

func _admit(driver:Flow.Driver,lane:Flow.Lane,road:Express.Road,keep:Dictionary):
	var car:Car=live.get(driver)
	if not car:
		if _free.is_empty():
			car=Car.new()
			add_child(car)
		else:car=_free.pop_back()
		car.assign(driver,_shapes)
		live[driver]=car
	car.lane=lane
	car.road=road
	keep[driver]=true

func _collect(flow:Flow,express:Express,eye:Vector3):
	_last_tick=flow.ticks
	_last_eye=eye
	var keep:Dictionary={}
	for lane:Flow.Lane in flow.lanes.values():
		var rel:=eye-lane.base
		var side:=rel.dot(lane.right)
		if absf(side)>RADIUS+18.:continue
		var along:=rel.dot(lane.ahead)
		if along< -RADIUS-18. or along>Flow.B+RADIUS:continue
		for driver in lane.cars:
			if absf(driver.s-along)>RADIUS+18.:continue
			if flow.pose(lane,driver).origin.distance_squared_to(eye)<RADIUS*RADIUS:
				_admit(driver,lane,null,keep)
	for road:Express.Road in express.roads.values():
		if road.start.distance_squared_to(eye)>(road.length+RADIUS+18.)**2:continue
		if not (road.ramp or road.viaduct):
			var rel:=eye-road.start
			if absf(rel.dot(road.facing.x))>RADIUS:continue
		for driver in road.traffic:
			var p:=Express.pose(road,driver.s,flow.axles[driver.kind])
			if p.origin.distance_squared_to(eye)<RADIUS*RADIUS:_admit(driver,null,road,keep)
	for driver:Flow.Driver in live.keys():
		if keep.has(driver):continue
		var car:Car=live[driver]
		car.release()
		_free.append(car)
		live.erase(driver)

func _pair(a:Car,b:Car,remaining:float):
	var c:=Impact.overlap(a.hull,b.hull)
	if not c:return
	Impact.resolve(a.hull,b.hull,c)
	if c.closing>.001:
		a.commit(remaining)
		b.commit(remaining)
		var share:=a.hull.inv_mass/(a.hull.inv_mass+b.hull.inv_mass)
		a.dent(c.at,c.joules*share)
		b.dent(c.at,c.joules*(1.-share))
		if c.closing>.55:
			var hold:=clampf(.48+c.closing*.16,.65,3.5)
			for d:Flow.Driver in [a.driver,b.driver]:
				d.hold=maxf(d.hold,hold)
				d.brake=true
			# Resolve the forces at every contact but play one impact for
			# a continuous crush, even when another corner catches next.
			var last:float=a.touched.get(b,-10.)
			a.touched[b]=_now
			b.touched[a]=_now
			if _now-last>.22:
				car_events+=1
				var at:=Impact.space(c.at,a.hull.deck(c.at)+.56)
				fx.burst(at,Impact.space(c.n),c.closing,c.joules,false)
	var ratio:=a.hull.inv_mass/(a.hull.inv_mass+b.hull.inv_mass)
	var correction:=c.n*(c.depth+.003)
	a.separate(-ratio*correction)
	b.separate((1.-ratio)*correction)

func _person(car:Car,user:Node3D,velocity:Vector3,height:float,dt:float,remaining:float,injury:Injury,crowd:Crowd):
	var h:=car.hull
	var feet:=user.position
	var p:=Impact.flat(feet)
	var d:=p-h.pos
	var ahead:=d.dot(h.forward)
	var right:=d.dot(h.right)
	if ahead< -h.half.y-2. or ahead>80. or absf(right)>h.half.x+1.9:return
	var y:=feet.y-h.deck(p)
	if y>h.height+.6 or y< -height:return
	if ahead>=h.half.y-.2 and absf(right)<h.half.x+.53:
		# Look down the lane; sudden entries inside the stopping distance
		# trigger hard braking without snapping either body to a halt.
		car.driver.hazard=minf(car.driver.hazard,maxf(0.,ahead-h.half.y))
	if ahead>h.half.y+1.55:return
	var c:=Impact.person(h,feet,velocity,dt)
	if not c:return
	var prior:float=car.touched.get(user,-10.)
	car.touched[user]=_now
	if _now-prior<.34 or (not crowd and not injury.can_hit()):return
	Impact.strike(h,velocity,c)
	if c.severity<.75:return
	car.commit(remaining)
	car.dent(c.at,c.joules*.17)
	car.driver.hold=maxf(car.driver.hold,clampf(.81+c.closing*.125,.9,3.7))
	car.driver.brake=true
	var normal:=Impact.space(c.n)
	if crowd:
		crowd.road_hit(user,c.delta_v,c.severity,normal)
		npc_events+=1
	else:
		injury.impact(c.delta_v,c.severity,normal)
		events+=1
	fx.burst(Impact.space(c.at,h.deck(c.at)+h.hood*.78),normal,c.closing,c.joules,true)

func advance(flow:Flow,express:Express,player:PlayerTP,origin:Vector3,injury:Injury,crowd:Crowd,
		water:float,exposed:bool,dt:float):
	_now+=dt
	fx.wetness=water
	var eye:=player.position+origin
	flow.update(eye,dt,express)
	if flow.ticks!=_last_tick or _last_eye.distance_squared_to(eye)>16.:
		_collect(flow,express,eye)
	var remaining:=1.-flow.accumulator/Flow.STEP
	var cars:=live.values()
	var grid:Dictionary={}
	var walkers:=crowd.road_users()
	for car:Car in cars:
		car.driver.grip=lerpf(8.1,5.25,clampf(water,0.,1.))
		car.sample(flow,origin,dt)
		var key:=Vector2i((car.hull.pos/CELL).floor())
		for x in range(key.x-1,key.x+2):
			for z in range(key.y-1,key.y+2):
				var neighbours=grid.get(Vector2i(x,z))
				if neighbours:
					for other:Car in neighbours:_pair(car,other,remaining)
		if not grid.has(key):grid[key]=[]
		grid[key].append(car)
	for car:Car in cars:
		if exposed:_person(car,player,player.velocity,PlayerTP.HEIGHT,dt,remaining,injury,null)
		if car.hull.base>3. or car.hull.base< -2.:continue
		for actor in walkers:
			if absf((Impact.flat(actor.position)-car.hull.pos).dot(car.hull.right))>3.:continue
			_person(car,actor,crowd.road_velocity(actor),crowd.road_height(actor),dt,remaining,null,crowd)
