extends RefCounted
## Directed streets in permanent block coordinates. Only the outer edge
## of the simulation emits/retire cars, beyond the visible neighbourhood.
const Plan=preload("res://scripts/vesper/plan.gd")
const Bridge=preload("res://scripts/vesper/motor_bridge.gd")
const B:=float(Plan.BLOCK)
const OFFSET:=2.75
const INNER:=1.9
const OUTER:=5.55
const CORNER:=10.25
const LINE:=14.75
const GAP:=1.74
const STEP:=.05
const VIEW:=244.
const HALF_PERIOD:=16.
const GREEN:=11.8
const AMBER:=2.15
const DIR:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const AX:=[Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD]
# Evening demand in Plan.NAMES order. Columns follow motor_body.NAMES.
# Multiply by the lane's use at birth only. A cab from the market can
# travel all the way to the harbour without changing model or paint.
# Taxi GT Van 4x4 Exec City Util Estate Micro Muscle R Cross MPV Cold Crew Rally LWB Duo
const DISTRICT:=[
	[18,3, 8,3, 7,11, 3,7, 9,3,1, 7, 6, 3,2,3, 1,7], # Glass Market
	[ 6,1,14,6, 3, 6,12,7,10,3,1, 6, 4,11,9,2, 1,4], # Kiln Harbour
	[12,7, 3,4,17, 4, 2,8, 3,3,3,10,10, 1,2,2,10,3], # Zenith
	[16,8, 4,4, 8, 8, 3,5, 4,8,3, 7, 6, 2,2,8, 4,6], # Afterglow
	[ 6,2, 5,8, 5,13, 4,15,6,2,1,15, 7, 3,3,4, 1,8], # Rain Gardens
	[ 8,2,10,5, 4,10, 8,7,11,8,1, 5, 5, 5,7,5, 1,6]] # Old Brass
enum Route { LOCAL, KERB, THROUGH, CONNECTOR, EXPRESS }
const USE:=[
	[10, 7,10, 8, 8,14, 9,10,14, 9, 5,10, 8, 7,11,10, 6,17],
	[13, 7,12,10, 9,10,12, 9,11, 8, 5,10,13,13,12, 9, 8,10],
	[ 9,13, 7,10,12,11, 7,11, 8,12,12,12, 9, 6, 6,13,12, 8],
	[ 8,11,13,10,10, 7,12,11, 7,10, 9,11,13,13,10,10,10, 3],
	[ 7,15, 6,11,15, 6, 6,14, 4,13,16,14,11, 4, 4,14,15, 1]]
# Preferred speed relative to the rest of the lane (m/s). The signals,
# curvature, queues and wet braking limits always take precedence.
const PACE:=[.0,.56,-1.04,-.26,.12,.0,-1.04,.0,-.56,.21,.72,.0,-.51,-1.36,-1.16,.35,-.17,-.49]

class Driver:
	var serial:int
	var kind:int
	var paint:int
	var length_half:float
	var cruise:float
	var speed:float
	var distance:=1.
	var last_move:=0.
	var s:float
	var turn:int
	var prior_turn:=0
	var prior_offset:=OFFSET
	var brake:=false
	var ticket:=Vector2i.MAX
	var approach:=0
	var left:=false
	var tick:=-1
	# The same driver changes lanes and transfers to/from the expressway.
	# Keep transient momentum on the driver, never on a pooled mesh index.
	var physical:=false
	var hazard:=INF
	var reaction:=0.
	var grip:=7.6
	var hold:=0.
	var skid:=Vector2.ZERO
	var drift:=Vector2.ZERO
	var yaw:=0.
	var spin:=0.
	var dent:=0
	var crush_energy:=0.

	func road_motion(limit:float,room:float,following:bool,throttle:float,braking:float):
		var emergency:=hold>0.
		if hazard<INF:
			reaction+=STEP
			if reaction>=.32+.035*float(serial&7):
				var safe:=sqrt(maxf(0.,2.*(grip-.65)*(hazard-1.5)))
				if safe<limit:
					limit=safe
					emergency=true
		else:reaction=0.
		if hold>0.:
			hold=maxf(0.,hold-STEP)
			limit=0.
		var decel:=grip if emergency or (following and room<3.) else minf(braking,grip)
		var v:=move_toward(speed,limit,(throttle if speed<limit else decel)*STEP)
		# Signals still own the stop line. For a physical obstacle the
		# available tyre force bounds deceleration even at zero headway.
		last_move=maxf(0.,v*STEP if following or hold>0. else minf(room,v*STEP))
		brake=emergency or limit<speed-.09 or last_move<.005
		speed=last_move/STEP

	func displaced(t:Transform3D)->Transform3D:
		if yaw==0. and drift==Vector2.ZERO:return t
		t.origin+=Vector3(drift.x,0.,drift.y)
		t.basis=t.basis.rotated(Vector3.DOWN,yaw)
		return t

class Lane:
	var cell:Vector2i
	var end:Vector2i
	var direction:int
	var outer:=false
	var lateral:=OFFSET
	var base:Vector3
	var ahead:Vector3
	var right:Vector3
	var grade:=false
	var split:=false
	var district:int
	var cars:Array[Driver]=[]
	var intake:=false
	var serial:=0
	var delay:=0.
	var phase:=0.
	var yield_point:=INF
	var yield_next_turn:=false

var lanes:Dictionary={}
var holds:Dictionary={}
var center:=Vector2i.MAX
var clock:=0.
var ticks:=0
var accumulator:=0.
var lengths:=PackedFloat32Array()
var axles:Array[Vector4]=[]

func _init(models):
	for i in models.NAMES.size():
		lengths.append(models.size(i).z*.5)
		axles.append(models.running_gear(i))

static func offset(cell:Vector2i,heading:int)->float:
	# Stagger adjacent intersections. Opposite approaches share a phase.
	return fposmod((cell.x+cell.y)*4.+(heading%2)*HALF_PERIOD,HALF_PERIOD*2.)

static func inside(cell:Vector2i)->bool:
	return absi(cell.x)<Plan.LIMIT and absi(cell.y)<Plan.LIMIT

static func _key(c:Vector2i,d:int,outer:=false)->Vector3i:
	return Vector3i(c.x,c.y,d+(4 if outer else 0))

static func _choose(lane:Lane,seed_id:int)->int:
	if lane.split:return 0
	var roll:=posmod(seed_id,100)
	var turn:=1 if roll<23 else (-1 if roll<35 else 0)
	if lane.lateral!=OFFSET:turn=(1 if lane.outer else -1) if roll<26 else 0
	if inside(lane.end+DIR[(lane.direction+turn)&3]):return turn
	for t:int in [1,-1,0]:
		if lane.lateral!=OFFSET and t!=0 and (t>0)!=lane.outer:continue
		if inside(lane.end+DIR[(lane.direction+t)&3]):return t
	# At the four corners both lanes have to follow the quay. The
	# intersection reservation serialises their turns onto the same exit.
	return 1 if inside(lane.end+DIR[(lane.direction+1)&3]) else -1

static func dispatch(code:int,district:int,route:Route,queue:Array[Driver])->Driver:
	# Draw the same car on a fresh visit regardless of frame rate. Avoid a
	# procession of identical bodies, and allow the same model two places
	# back only with a different finish. No change to live merging queues.
	var last:Driver=null if queue.is_empty() else queue.back()
	var prior:Driver=null if queue.size()<2 else queue[-2]
	var demand:Array=DISTRICT[district]
	var use:Array=USE[route]
	var total:=0
	for i in demand.size():
		if not last or i!=last.kind:total+=demand[i]*use[i]
	var pick:=posmod(hash(Vector2i(code,371)),total)
	var car:=Driver.new()
	car.serial=code
	for i in demand.size():
		if last and i==last.kind:continue
		pick-=demand[i]*use[i]
		if pick<0:
			car.kind=i
			break
	car.paint=posmod(hash(Vector2i(code,1439)),6)
	if prior and prior.kind==car.kind and prior.paint==car.paint:
		car.paint=(car.paint+1+posmod(code>>10,5))%6
	return car

static func street_speed(car:Driver,lane:Lane)->float:
	return 10.6+float((car.serial>>16)&31)*.116+(1.37 if lane.lateral==INNER else 0.)+PACE[car.kind]

func _make(lane:Lane,s:float)->Driver:
	var code:=hash(Vector4i(lane.cell.x,lane.cell.y,lane.direction+(4 if lane.outer else 0),lane.serial))
	lane.serial+=1
	var route:=Route.LOCAL if lane.lateral==OFFSET else (Route.KERB if lane.outer else Route.THROUGH)
	var car:=dispatch(code,lane.district,route,lane.cars)
	car.length_half=lengths[car.kind]
	car.cruise=street_speed(car,lane)
	car.speed=car.cruise*.84
	car.s=s
	car.turn=_choose(lane,code)
	return car

func _open(cell:Vector2i,d:int,outer:bool)->Lane:
	var lane:=Lane.new()
	lane.cell=cell
	lane.direction=d
	lane.outer=outer
	if Plan.arterial(cell,d):lane.lateral=OUTER if outer else INNER
	lane.end=cell+DIR[d]
	lane.ahead=AX[d]
	lane.right=AX[(d+1)&3]
	lane.base=Plan.offset(cell)+lane.right*lane.lateral
	lane.grade=d%2==0 and (Bridge.crossing(cell) or Bridge.crossing(lane.end))
	lane.split=Bridge.crossing(lane.end)
	lane.phase=offset(lane.end,d)
	lane.district=Plan.district(cell)
	var code:=hash(_key(cell,d,outer))
	var count:=4+int((code&7)<4)
	lane.delay=2.2+float((code>>8)&15)*.29
	for i in count:
		var s:=B-25.-float((code>>(i*5))&15)-i*(143./count)
		var car:=_make(lane,s)
		if i==0 and not lane.split and fposmod(clock+lane.phase,2.*HALF_PERIOD)>=GREEN:
			car.speed=minf(car.speed,sqrt(maxf(0.,B-s-LINE-car.length_half)*5.))
		lane.cars.append(car)
	return lane

func _focus(at:Vector2i,observer:Vector3):
	# Hold on to queues, wheel phases and junction reservations across a
	# rebase. New endpoints enter at least 288 m from the observer.
	center=at
	var next:Dictionary={}
	for x in range(at.x-2,at.x+3):
		for z in range(at.y-2,at.y+3):
			var cell:=Vector2i(x,z)
			if not inside(cell):continue
			for slot in 8:
				var d:int=slot&3
				var outer:bool=slot>=4
				if outer and not Plan.arterial(cell,d):continue
				var target:Vector2i=cell+DIR[d]
				if not inside(target) or absi(target.x-at.x)>2 or absi(target.y-at.y)>2:continue
				var key:=_key(cell,d,outer)
				var lane:Lane=lanes.get(key)
				if not lane:
					lane=_open(cell,d,outer)
					# A direct arrival or restored save can place the observer
					# in traffic. Leave braking room in the freshly seeded lane.
					var rel:=observer-lane.base
					var along:=rel.dot(lane.ahead)
					var inset:=Bridge.lane_offset(along,lane.split,lane.outer).x if lane.grade else 0.
					if absf(rel.dot(lane.right)+inset)<1.8:
						for j in range(lane.cars.size()-1,-1,-1):
							var distance:=along-lane.cars[j].s
							if distance>-5. and distance<12.:lane.cars.remove_at(j)
				var from:Vector2i=cell-DIR[d]
				lane.intake=inside(from) and (absi(from.x-at.x)>2 or absi(from.y-at.y)>2)
				next[key]=lane
	lanes=next
	holds.clear()
	for lane:Lane in lanes.values():
		for car:Driver in lane.cars:
			if car.ticket!=Vector2i.MAX:_record(car)

func _record(car:Driver):
	if not holds.has(car.ticket):holds[car.ticket]=[]
	holds[car.ticket].append(car)

func _release(car:Driver):
	var group:Array=holds[car.ticket]
	group.erase(car)
	if group.is_empty():holds.erase(car.ticket)
	car.ticket=Vector2i.MAX

func _reserve(lane:Lane,car:Driver)->bool:
	if lane.split or car.ticket==lane.end:return true
	var phase:=fposmod(clock+lane.phase,HALF_PERIOD*2.)
	if phase>=GREEN:return false
	var users=holds.get(lane.end)
	if absi(lane.end.x)==Plan.LIMIT-1 and absi(lane.end.y)==Plan.LIMIT-1:
		if users:return false
		# Both approach lanes turn into the same lane at the seawall.
		# Give the other queue first refusal for one tick. A blocked
		# neighbour cannot hold an otherwise open intersection.
		var peer:Lane=lanes.get(_key(lane.cell,lane.direction,not lane.outer))
		if peer:
			if lane.yield_next_turn and not peer.cars.is_empty() and peer.cars[0].s>B-LINE-9.:
				lane.yield_next_turn=false
				return false
			lane.yield_next_turn=true
			peer.yield_next_turn=false
	if users:
		for other:Driver in users:
			# Left turns cross the opposite stream. Other opposing movements
			# are disjoint. Leave clearance for the tail before the next phase.
			if other.approach!=lane.direction and (other.left or car.turn<0 or other.approach%2!=lane.direction%2):
				return false
	car.ticket=lane.end
	car.approach=lane.direction
	car.left=car.turn<0
	_record(car)
	return true

static func _arc(turn:int,from:float,to:float)->float:
	if turn==0:return 2.*CORNER
	return PI*.5*minf(CORNER-turn*from,CORNER-turn*to)+absf(to-from)

static func _player_limit(lane:Lane,car:Driver,walker:Vector3,dist:float)->float:
	if car.prior_turn!=0 and car.s<CORNER:
		# A turning driver follows the tangent, not the extension of the
		# outbound street behind them. Look ahead along the curved path.
		for step in 7:
			var sample:=float(step)*1.7
			var point:=planar(lane,car,car.s+sample)
			var to:=walker-point.origin
			if absf(to.y)>2.5 or absf(to.dot(point.basis.x))>1.75:continue
			var travel:=-to.dot(point.basis.z)
			if travel>-.8 and travel<4.5:
				return minf(dist,maxf(0.,sample+travel-car.length_half-1.5))
		return dist
	var delta:=walker-lane.base
	var along:=delta.dot(lane.ahead)
	if along < car.s-1. or along>car.s+41.:return dist
	var inset:=Bridge.lane_offset(along,lane.split,lane.outer).x if lane.grade else 0.
	if absf(delta.dot(lane.right)+inset)>1.72:return dist
	var y:=Bridge.height(walker.x,lane.cell.y) if lane.grade else 0.
	if walker.y>y+2.5 or walker.y<y-1.3:return dist
	return minf(dist,maxf(0.,along-car.s-car.length_half-1.52))

func _advance(lane:Lane,walker:Vector3):
	var lead:Driver
	var exit:Lane
	var green:=false
	var near:=(walker-lane.base).length_squared()<55696.
	for car in lane.cars:
		# A car transferred into this lane earlier in the same fixed step
		# must not take another step on its way out of the intersection.
		if car.tick==ticks:break
		car.tick=ticks
		if car.ticket==lane.cell and car.s>13.+car.length_half:_release(car)
		var limit:=car.cruise
		var room:=INF
		if car.s<=lane.yield_point:room=lane.yield_point-car.s
		var following:=false
		if lead:
			var gap:=lead.s-car.s-lead.length_half-car.length_half-GAP
			room=minf(room,gap)
			limit=minf(limit,maxf(0.,lead.speed*.56+room*.55))
			if not lane.split:
				room=minf(room,B-LINE-car.length_half-car.s)
			following=room==gap
		elif car.s>B-58.:
			var target:=(lane.direction+car.turn)&3
			var outside:=lane.outer if car.turn==0 else car.turn>0 and Plan.arterial(lane.end,target)
			exit=lanes.get(_key(lane.end,target,outside))
			var stop:=B-LINE-car.length_half-car.s
			var clear:=true
			if exit and not exit.cars.is_empty():
				var rear:Driver=exit.cars.back()
				clear=rear.s+minf(14.,rear.speed*1.6)>14.+rear.length_half+2.*car.length_half+GAP
				var separation:=B-CORNER-car.s+_arc(car.turn,lane.lateral,exit.lateral)+rear.s-CORNER
				room=minf(room,separation-car.length_half-rear.length_half-GAP)
			if not lane.split:
				# Do not strand a queue across the zebra stripes. A vehicle
				# already committed under green completes its movement.
				if car.ticket!=lane.end and stop>maxf(2.5,car.speed*1.9):
					green=clear and fposmod(clock+lane.phase,HALF_PERIOD*2.)<GREEN
				else:
					green=(clear or car.ticket==lane.end) and _reserve(lane,car)
				if not green:room=minf(room,stop)
			else:green=true
			if car.turn!=0:limit=minf(limit,6.1+maxf(0.,stop)*.18)
		if car.prior_turn!=0 and car.s<CORNER:limit=minf(limit,6.4)
		if near and not car.physical:
			room=_player_limit(lane,car,walker,room)
		if car.ticket==lane.end and minf(room,car.hazard-1.5)<.1 and car.s+car.length_half<=B-LINE:
			_release(car)
		if room<36.:limit=minf(limit,sqrt(maxf(0.,7.1*room)))
		if car.physical:
			car.road_motion(limit,room,following,2.38,4.6)
		else:
			var velocity:=move_toward(car.speed,limit,STEP*(2.38 if limit>car.speed else 4.6))
			car.last_move=maxf(0.,minf(room,velocity*STEP))
			car.brake=limit<car.speed-.09 or car.last_move<.005
			car.speed=car.last_move/STEP
		car.s+=car.last_move
		car.distance+=car.last_move
		lead=car
	if not lane.cars.is_empty() and lane.cars[0].s>=B-CORNER:
		var leader:Driver=lane.cars.pop_front()
		if exit:
			leader.s+=2.*CORNER-B-_arc(leader.turn,lane.lateral,exit.lateral)
			leader.prior_offset=lane.lateral
			leader.prior_turn=leader.turn
			leader.turn=_choose(exit,hash(Vector3i(exit.cell.x,exit.cell.y,leader.serial)))
			exit.cars.append(leader)
		elif leader.ticket!=Vector2i.MAX:_release(leader)
	if lane.intake:
		lane.delay-=STEP
		if lane.delay<=0. and (lane.cars.is_empty() or lane.cars.back().s>41.):
			var incoming:=_make(lane,0.)
			lane.cars.append(incoming)
			lane.delay=10.6+float((incoming.serial>>21)&7)*.66

func update(observer:Vector3,dt:float,express=null):
	var at:=Vector2i(roundi(observer.x/B),roundi(observer.z/B))
	if center!=at:_focus(at,observer)
	accumulator+=clampf(dt,0.,.24)
	while accumulator>=STEP:
		accumulator-=STEP
		ticks+=1
		clock+=STEP
		for lane:Lane in lanes.values():_advance(lane,observer)
		if express:express.update(self)

static func planar(lane:Lane,car:Driver,s:float)->Transform3D:
	var ahead:=lane.ahead
	var p:=lane.base+ahead*s
	if car.prior_turn!=0 and s<CORNER:
		var sign_turn:=car.prior_turn
		# Tangent extensions accommodate a turn between different road widths.
		var radius:=minf(CORNER-car.prior_offset*sign_turn,CORNER-lane.lateral*sign_turn)
		var finish:=car.prior_offset*sign_turn+radius
		var back:=maxf(0.,finish-s)
		var angle:=minf(back/radius,PI*.5)
		ahead=lane.ahead*cos(angle)-lane.right*(sign_turn*sin(angle))
		p=lane.base+lane.ahead*(maxf(s,finish)-radius*sin(angle))+lane.right*(sign_turn*radius*(1.-cos(angle)))
		p-=ahead*maxf(0.,back-radius*PI*.5)
	elif lane.grade:
		var offset:=Bridge.lane_offset(s,lane.split,lane.outer)
		p-=lane.right*offset.x
		ahead=(ahead-lane.right*offset.y).normalized()
	return Transform3D(Basis(Vector3(-ahead.z,0.,ahead.x),Vector3.UP,-ahead),p)

func pose(lane:Lane,car:Driver)->Transform3D:
	var t:=planar(lane,car,car.s-car.last_move*(1.-accumulator/STEP))
	if lane.grade:
		# Sample both wheel contact lines against the very same deck knots
		# used for the collision mesh. The wheelbase determines chassis pitch.
		var ax:=axles[car.kind]
		var dx:=t.basis.z.x
		var front:=Bridge.height(t.origin.x+ax.x*dx,lane.cell.y)
		var rear:=Bridge.height(t.origin.x+ax.y*dx,lane.cell.y)
		var pitch:=(rear-front)/(ax.y-ax.x)
		t.origin.y=front-ax.x*pitch
		t.basis=t.basis*Basis(Vector3.RIGHT,-atan(pitch))
	return car.displaced(t)
