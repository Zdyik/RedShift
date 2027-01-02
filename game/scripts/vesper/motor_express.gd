extends RefCounted
## Limited-access network. A turn is a link of variable length, with a
## shared fork at the upstream end and a single merge at the downstream end.
const Plan=preload("res://scripts/vesper/plan.gd")
const Flow=preload("res://scripts/vesper/motor_flow.gd")
const Models=preload("res://scripts/vesper/motor_body.gd")
const Link=preload("res://scripts/vesper/motor_link.gd")
const Trunk=preload("res://scripts/vesper/motor_trunk.gd")
const L:=float(Plan.BLOCK)
const DT:=Flow.STEP
const RAMP:=4
const REACH:=305.
const BRAID:=73.
class Road:
	var cell:Vector2i
	var district:int
	var key:Vector3i
	var target:Vector3i
	var fork:Vector3i
	var twin:Vector3i
	var diverge:=Vector3i.MAX
	var ramp:Link
	var viaduct:Trunk
	var start:Vector3
	var facing:Basis
	var length:=L
	var traffic:Array[Flow.Driver]=[]
	var feed:=false
	var serial:=0
	var delay:=0.
	var merge:=false
	var street:Flow.Lane
	var wait:=false
	var gave_way:=false

	func ticket_key()->Vector3i:
		return key if viaduct or ramp else twin

	func quay_speed(s:float)->float:
		return 10.8+.12*maxf(0.,absf(s-length*.5)-62.)

	func turning(car:Flow.Driver)->bool:
		if fork.z==RAMP:return car.serial%3!=0
		# Independent choices at successive junctions. In particular a
		# driver climbing from the distributor need not take the next exit.
		return hash(Vector4i(fork.x,fork.y,fork.z,car.serial))%5<2

var roads:Dictionary={}
var center:=Vector2i.MAX
var tickets:Dictionary={}
var ticks:=0
var entered:=0
var joined:=0
var climbed:=0
var descended:=0

static func _key(c:Vector2i,d:int)->Vector3i:
	return Vector3i(c.x,c.y,d)

static func _make(road:Road,s:float)->Flow.Driver:
	var id:=hash(Vector4i(road.key.x,road.key.y,road.key.z+30,road.serial))
	road.serial+=1
	var main:=road.key.z in [5,7,9,10,12,13]
	var route:=Flow.Route.EXPRESS if main else Flow.Route.CONNECTOR
	var driver:=Flow.dispatch(id,road.district,route,road.traffic)
	driver.length_half=Models.size(driver.kind).z*.5
	driver.s=s
	driver.cruise=16.7+float((id>>11)&31)*.165+Flow.PACE[driver.kind]
	if road.key.z>=5:
		driver.cruise+=1.2 if road.key.z in [6,8,11,14] or road.viaduct else 3.8
	driver.speed=12.8 if road.ramp else (15. if road.viaduct else driver.cruise*.91)
	if road.key.z>=21:driver.speed=minf(driver.speed,road.quay_speed(s))
	driver.distance=1.+s
	return driver

static func _artery(road:Road,c:Vector2i,d:int):
	if d>=15:
		road.viaduct=Trunk.path(d)
		road.length=road.viaduct.length
		if d>=21:
			var inbound:=Trunk.opposite(d-21)
			road.target=_key(c,inbound)
			if inbound==6 and Plan.flyover(c)==16:road.fork=_key(c,16)
			return
		if d>=19:
			road.diverge=_key(c+Vector2i.UP,11) if d==19 else _key(c,14)
			road.twin=_key(c+Vector2i.RIGHT,6) if d==19 else _key(c+2*Vector2i.LEFT,8)
			road.target=_key(c+2*Vector2i.RIGHT,6) if d==19 else _key(c+3*Vector2i.LEFT,8)
			road.merge=true
			return
		if d>=17:
			road.diverge=_key(c,6 if d==17 else 0)
			road.twin=_key(c,0 if d==17 else 6)
			road.target=_key(c+Vector2i.RIGHT,road.twin.z)
			road.merge=true
			return
		road.diverge=_key(c+Vector2i.DOWN,8) if d==15 else _key(c,6)
		road.twin=_key(c,14) if d==15 else _key(c+Vector2i.RIGHT,11)
		road.target=_key(c+Vector2i.UP,14) if d==15 else _key(c+Vector2i.ONE,11)
		road.merge=true
		return
	var heading:=Trunk.dir(d)
	var ahead:Vector3=Flow.AX[heading]
	var side:Vector3=Flow.AX[(heading+1)&3]
	var next:Vector2i=c+Flow.DIR[heading]
	road.target=_key(next,d)
	road.facing=Basis(side,Vector3.UP,-ahead)
	road.start+=Vector3.UP*(Trunk.HIGH if d>=9 else Trunk.LOW)+side*Trunk.offset(d)
	if heading>=2:road.start-=ahead*L
	if d==8:
		if Plan.exchange(next):road.fork=_key(next+Vector2i.UP,15)
		if Plan.exchange(c):road.diverge=_key(c+Vector2i.UP,15)
	if d==6:
		if Plan.flyover(next)==16:road.fork=_key(next,16)
		if Plan.flyover(c)==16:road.diverge=_key(c,16)
	if d==14 and Plan.flyover(c)==15:
		road.twin=_key(c,15)
		road.merge=true
	if d==11 and Plan.exchange(c):
		road.twin=_key(c+Vector2i.LEFT,16)
		road.merge=true
	if d==11:
		if Plan.braid(next+Vector2i.DOWN):road.fork=_key(next+Vector2i.DOWN,19)
		if Plan.braid(c+Vector2i.DOWN):road.diverge=_key(c+Vector2i.DOWN,19)
	elif d==14:
		if Plan.braid(next):road.fork=_key(next,20)
		if Plan.braid(c):road.diverge=_key(c,20)
	elif d==6 and Plan.braid(c+Vector2i.LEFT):
		road.twin=_key(c+Vector2i.LEFT,19)
		road.merge=true
	elif d==8 and Plan.braid(c+2*Vector2i.RIGHT):
		road.twin=_key(c+2*Vector2i.RIGHT,20)
		road.merge=true

static func layout(c:Vector2i,d:int)->Road:
	var road:=Road.new()
	road.cell=c
	road.district=Plan.district(c)
	road.key=_key(c,d)
	road.start=Plan.offset(c)
	var hub:=Plan.exchange(c)
	var entry:=Plan.feeder(c)
	if d>=5:_artery(road,c,d)
	elif d==RAMP:
		road.ramp=Link.path(Link.variant(c) if hub else entry)
		road.length=road.ramp.length
		road.target=_key(c+Vector2i.RIGHT,0)
		road.twin=_key(c,0)
		road.merge=entry!=4
		if hub or entry==4:road.diverge=_key(c,3 if hub else 0)
	else:
		var next:Vector2i=c+Flow.DIR[d]
		road.target=_key(next,d)
		if d==3 and Plan.exchange(next):road.fork=_key(next,RAMP)
		if d==0 and Plan.feeder(next)==4:road.fork=_key(next,RAMP)
		if (d==3 and hub) or (d==0 and entry==4):road.diverge=_key(c,RAMP)
		if d==0 and (hub or entry==3):
			road.twin=_key(c,RAMP)
			road.merge=true
		var ahead:Vector3=Flow.AX[d]
		var side:Vector3=Flow.AX[(d+1)&3]
		road.facing=Basis(side,Vector3.UP,-ahead)
		road.start+=Vector3.UP*(Link.LOW if d%2==0 else Link.HIGH)+side*Link.DRIVE
		if d>=2:road.start-=ahead*L
	if d==6 or d==0:
		var branch:=17 if d==6 else 18
		if Plan.transfer(c+Vector2i.RIGHT)==branch:road.fork=_key(c+Vector2i.RIGHT,branch)
		var link:=Plan.transfer(c)
		if link==branch:road.diverge=_key(c,branch)
		elif link>=17:
			road.twin=_key(c,link)
			road.merge=true
	# A junction in the outermost block can feed straight into the
	# coastal return. Through and merging cars share that same successor.
	if not Plan.valid(Vector2i(road.target.x,road.target.y)) and d!=RAMP:
		var from:=road.twin if road.viaduct else road.key
		road.target=Vector3i(from.x,from.y,21+from.z)
	return road

static func _new(c:Vector2i,d:int)->Road:
	var road:=layout(c,d)
	var code:=hash(road.key)
	var pos:=road.length-(88. if road.ramp or road.viaduct else 19.)-float(code&15)
	while pos>(86. if road.ramp or road.viaduct else 12.):
		var car:=_make(road,pos)
		road.traffic.append(car)
		# Groups of close commuters interspersed with longer sight gaps.
		pos-=18.5+float((car.serial>>14)&15)+float(car.serial%5==0)*12.
	road.delay=1.35+float((code>>8)&31)*.06
	return road

static func lanes_at(c:Vector2i)->PackedInt32Array:
	var ids:=PackedInt32Array()
	if not Plan.valid(c):return ids
	var ns:=Plan.express_x(c.x)
	var ew:=Plan.express_z(c.y)
	if not ns and not ew:return ids
	if ew:ids.append_array([0,2,5,6,7,8])
	if ns:ids.append_array([1,3,9,10,11,12,13,14])
	if (ns and ew) or Plan.feeder(c)>=0:ids.append(RAMP)
	var turn:=Plan.flyover(c)
	if turn>=0:ids.append(turn)
	var access:=Plan.transfer(c)
	if access>=0:ids.append(access)
	if ns and ew and Plan.braid(c):ids.append_array([19,20])
	if absi(c.x)>=Plan.LIMIT-1 or absi(c.y)>=Plan.LIMIT-1:
		for i in ids.size():
			var d:=ids[i]
			if d<15 and d!=RAMP and not Plan.valid(c+Flow.DIR[Trunk.dir(d)]):
				ids.append(21+d)
	ids.sort()
	return ids

func focus(at:Vector2i):
	if center==at:return
	center=at
	var next:Dictionary={}
	var prior:=roads
	# A two-block flyover belongs to the hub, including its distant
	# merge. Retain its upstream queue until the last 305 m leave view.
	for x in range(at.x-4,at.x+5):
		for z in range(at.y-3,at.y+4):
			var c:=Vector2i(x,z)
			if absi(x-at.x)>3 and not Plan.express_z(z):continue
			for d in lanes_at(c):
				var key:=_key(c,d)
				next[key]=prior[key] if prior.has(key) else _new(c,d)
	roads=next
	for road:Road in roads.values():
		if road.ramp or road.viaduct:
			road.street=null
			continue
		var source:Vector2i=road.cell-Flow.DIR[Trunk.dir(road.key.z) if road.key.z>=5 else road.key.z]
		road.feed=Plan.valid(source) and not roads.has(_key(source,road.key.z))
	for key:Vector3i in tickets.keys():
		var ramp:Road=roads.get(key)
		var pair:Road=roads.get(ramp.twin) if ramp else null
		if not pair or not (tickets[key] in ramp.traffic or tickets[key] in pair.traffic):
			tickets.erase(key)

func _merge_room(road:Road,car:Flow.Driver)->float:
	# The ticket covers entry into the taper, not its entire length.
	# Once admitted, both queues follow one another by distance to exit.
	var ours:=road.length-car.s
	var other:Road=roads.get(road.twin)
	if not other:return INF
	var room:=INF
	var rival:=INF
	for driver in other.traffic:
		var remaining:=other.length-driver.s
		if remaining>=BRAID:
			rival=remaining
			break
		if remaining<ours:room=minf(room,ours-remaining-9.)
	if ours<BRAID:return room
	if not tickets.has(road.ticket_key()):
		var tie:=absf(ours-rival)<6.
		if (tie and (other.gave_way or (not road.gave_way and (road.ramp or road.viaduct)))) or (not tie and rival<ours):
			return minf(room,ours-BRAID)
		tickets[road.ticket_key()]=car
		other.gave_way=true
		road.gave_way=false
	return room if tickets[road.ticket_key()]==car else minf(room,ours-BRAID)

static func _rear(road:Road)->float:
	if road==null or road.traffic.is_empty():return INF
	return road.traffic.back().s

func _move(road:Road,flow:Flow):
	var ahead:=INF
	var lead_speed:=0.
	var out:Road
	var fork:Road
	for car in road.traffic:
		if car.tick==ticks:break
		car.tick=ticks
		var limit:=car.cruise
		if road.viaduct:limit=minf(limit,15.2+.14*maxf(0.,car.s-road.length+52.))
		if road.key.z>=21:limit=minf(limit,road.quay_speed(car.s))
		elif road.target.z>=21:limit=minf(limit,15.2+.14*(road.length-car.s))
		if road.ramp:
			limit=minf(limit,12.8+.15*maxf(0.,car.s-road.length+44.))
		var room:=ahead-car.s-9.
		if ahead==INF:
			var down:=road.ramp!=null and road.ramp.style==4
			if down:
				if road.wait:room=minf(room,road.length-61.-car.s)
				limit=minf(limit,8.8+.12*maxf(0.,road.length-68.-car.s))
			else:out=roads.get(road.target)
			if road.fork.z>=RAMP:
				fork=roads.get(road.fork)
				if fork and road.turning(car):
					limit=minf(limit,13.4+maxf(0.,road.length-car.s-12.)*.155)
			if out:
				var rear:=minf(_rear(out),_rear(fork))
				room=minf(room,road.length-car.s+rear-9.)
				if fork and road.turning(car):out=fork
		else:
			limit=minf(limit,.74*lead_speed+.4*maxf(room,0.))
		if road.merge and car.s>road.length-BRAID-46.:
			room=minf(room,_merge_room(road,car))
		# A split is still one lane until the two centrelines clear each
		# other. Through traffic must not overtake a slower turning car.
		if road.diverge!=Vector3i.MAX and car.s<BRAID:
			var pair:Road=roads.get(road.diverge)
			if pair:
				for lead in pair.traffic:
					if lead.s<=car.s:break
					if lead.s<BRAID+9.:room=minf(room,lead.s-car.s-9.)
		if room<64.:limit=minf(limit,sqrt(maxf(0.,7.65*room)))
		if car.physical:
			car.road_motion(limit,room,ahead<INF,2.9,4.8)
		else:
			var speed:=move_toward(car.speed,limit,(2.9 if limit>car.speed else 4.8)*DT)
			car.last_move=maxf(0.,minf(speed*DT,room))
			car.brake=car.last_move<.008 or limit<car.speed-.12
			car.speed=car.last_move/DT
		car.s+=car.last_move
		if road.merge and car.s>road.length-BRAID and tickets.get(road.ticket_key())==car:
			tickets.erase(road.ticket_key())
		car.distance+=car.last_move
		ahead=car.s
		lead_speed=car.speed
	if not road.traffic.is_empty() and road.traffic[0].s>=road.length:
		var driver:=road.traffic.pop_front() as Flow.Driver
		if road.ramp and road.ramp.style==4 and road.street:
			driver.s+=157.-road.length
			driver.length_half=flow.lengths[driver.kind]
			driver.cruise=Flow.street_speed(driver,road.street)
			driver.turn=Flow._choose(road.street,driver.serial)
			driver.prior_turn=0
			var k:=0
			while k<road.street.cars.size() and road.street.cars[k].s>driver.s:k+=1
			road.street.cars.insert(k,driver)
			descended+=1
		if out:
			driver.s-=road.length
			if out.ramp:entered+=1
			if road.ramp:joined+=1
			out.traffic.append(driver)
	if road.feed:
		road.delay-=DT
		if road.delay<=0. and _rear(road)>22.:
			var car:=_make(road,.0)
			road.traffic.append(car)
			road.delay=1.16+float((car.serial>>8)&7)*.173

# The two outer street lanes are 5.55 m from the centre. A car keeps
# its livery, serial, wheel phase and velocity across both handoffs.
func _street_gate(road:Road,flow:Flow):
	if road.ramp.style==3:
		var source:Flow.Lane=flow.lanes.get(Flow._key(road.cell+Vector2i.DOWN,3,true))
		if not source or _rear(road)<59.:return
		for car in source.cars:
			if car.s<35.:break
			if car.s-car.last_move>=35. or car.serial%3==0:continue
			if car.ticket!=Vector2i.MAX:continue
			source.cars.erase(car)
			car.s-=35.
			car.tick=ticks
			car.cruise=17.3+float(car.serial%19)*.16+Flow.PACE[car.kind]
			road.traffic.append(car)
			climbed+=1
			break
	elif road.ramp.style==4:
		road.street=flow.lanes.get(Flow._key(road.cell+Vector2i.RIGHT,1,true))
		if not road.street:return
		road.wait=false
		var active:=not road.traffic.is_empty() and road.traffic[0].s>road.length-119.
		road.street.yield_point=83. if active else INF
		if active:
			for car in road.street.cars:
				if car.s>83. and car.s<168.:road.wait=true

func update(flow:Flow):
	focus(flow.center)
	while ticks<flow.ticks:
		ticks+=1
		for road:Road in roads.values():
			if road.ramp and road.ramp.style>=3:_street_gate(road,flow)
			_move(road,flow)

static func pose(road:Road,s:float,axles:Vector4)->Transform3D:
	if road.ramp or road.viaduct:
		var t:=road.ramp.pose(s,axles) if road.ramp else road.viaduct.pose(s,axles)
		t.origin+=road.start
		return t
	return Transform3D(road.facing,road.start-road.facing.z*s)

func render(flow:Flow,origin:Vector3,eye:Vector3,fleet,in_frame:Callable,camera:Vector3):
	var fraction:=1.-flow.accumulator/DT
	for road:Road in roads.values():
		if road.start.distance_squared_to(eye)>pow(REACH+(386. if road.key.z>=19 else 278.),2.):continue
		for car in road.traffic:
			var s:=car.s-car.last_move*fraction
			var frame:=car.displaced(pose(road,s,flow.axles[car.kind]))
			var d2:=frame.origin.distance_squared_to(eye)
			if d2>REACH*REACH:continue
			frame.origin-=origin
			if not in_frame.call(frame.origin):continue
			var paint:Color=fleet.colours[car.kind*6+car.paint]
			paint.b+=2.*car.dent
			if road.fork.z>=RAMP and s>L-38. and road.turning(car):paint.r+=4.
			if road.ramp or (road.viaduct and road.key.z<21):
				if s<39.:paint.r+=4.
				elif s>road.length-55.:paint.r+=2.
			var roll:=car.distance-car.last_move*fraction
			fleet.submit(car.kind,frame,frame.origin.distance_squared_to(camera),paint,-roll if car.brake else roll,car.speed,car.serial)
