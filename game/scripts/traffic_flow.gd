extends Node3D
## Streets use arc metres and a local deck normal. Only active traffic near
## the observer gets a character rig and a collision body.
const Models=preload("res://scripts/traffic_models.gd")
const Car=preload("res://scripts/traffic_car.gd")
const Q=preload("res://scripts/relay_quarters.gd")
const L=preload("res://scripts/relay_levels.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const H:=3.8
const WINDOW:=1.32
const BERTH:=Vector3(WINDOW,1.02,4.54)
var shore
var blocks
var models:=Models.new()
var deck:=-1
var serial:=0
var clock:=0.
var next_flyby:=0.
var traffic:Array[Car]=[]
var lane_cars:Dictionary={}
var batches:Dictionary={}
var parked:Array[Car]=[]
var visits:Array[Car]=[]
var sockets:={}
var next_visit:=0.
var visits_started:=0
var visits_done:=0
var diversions:=0
var merges:=0
var first_car:={}
var pilot:Car
var evicted:=[]
var test_box:=PhysicsShapeQueryParameters3D.new()

func _exit_tree() -> void:
	models.stop()

func spawn(kind:int,level:int)->Car:
	serial+=1
	var car:=Car.new()
	add_child(car)
	car.init(models,kind,level,serial)
	return car

func arc(pt:Vector3)->float:
	if deck<2:return pt.x
	var angle:=atan2(pt.x,Station.AY+L.shift(deck).y-pt.y)
	var step:=deg_to_rad(RingCity.STEP)
	var k:=roundi(angle/step)
	var x:=k*(99.75 if deck==2 else 93.46)
	return x+(Q.frame(deck,x,pt.z).affine_inverse()*pt).x

func base_at(point:Vector3)->Transform3D:
	return Q.frame(deck,arc(point),point.z)

func _batch_for(v:Car,slots:=1)->Dictionary:
	var key:=Vector2i(v.kind,v.paint_id)
	if not batches.has(key):
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=models.build(key.x,key.y,true)[0]
		mm.instance_count=16
		mm.visible_instance_count=0
		var node:=MultiMeshInstance3D.new()
		node.multimesh=mm
		node.material_override=models.material
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		batches[key]={"mm":mm,"count":0,"capacity":0,"poses":{},"order":PackedInt64Array(),"turns":{}}
	var b:Dictionary=batches[key]
	b.capacity+=slots
	if b.capacity>b.mm.instance_count:
		b.mm.instance_count*=2
		b.mm.visible_instance_count=0
	return b

var _lanes: Array = []
var _next_lane := 0
var _observer := 0.
var _air_frustum:Array[Plane]=[]
var _air_reach:=0.

func _populate(pos:Vector3):
	var lanes:=[]
	# [z, cruise height, signed speed, pitch, profile group]. Ground
	# traffic, stopping air cabs and express routes have separate lanes.
	if deck<2:
		lanes=[[193.,.909,8.,41.,0],[201.56,.909,-8.6,39.,0],[196.47,3.84,11.,58.,1],
			[187.22,7.85,-15.,42.,2],[139.,4.8,-12.,47.,1],[132.,8.,17.,53.,2],[126.,6.,14.,39.,2]]
	else:
		lanes=[[628.95,.926,9.4,30.,0],[651.05,.926,-9.9,31.,0],
			[620.8,3.27,-12.1,38.,1],[659.2,3.27,13.3,41.,1],
			[619.,15.42,16.,42.,2],[661.,15.42,-16.,42.,2],
			[635.,16.,22.,49.,2],[645.,24.,-26.,53.,2],
			[640.,11.97,16.,36.,2],[633.,29.,-22.,51.,2],
			[623.,35.,-32.,87.,2],[653.,47.,29.,84.,2],
			[640.,67.,43.,111.,2],[549.,24.,36.,109.,2],[715.,36.,-38.,115.,2]]
		for z in Q.AVENUES:
			lanes.append_array([[z-6.,17.,26.,77.,2],[z+6.,26.,-31.,89.,2]])
		if deck>=3:
			lanes.append_array([[375.,44.,23.,89.,2],[483.,32.,-25.,96.,2],[432.,68.,28.,114.,2]])
		else:
			lanes.append_array([[410.,21.,31.,91.,2],[449.,44.,-26.,103.,2]])
	_lanes=lanes
	_next_lane=0
	_observer=arc(pos)

func _add_lane(line:Array,step:int,observer:float):
	var pitch:float=line[3]*(1.27 if shore.game.quality==0 else 1.)
	var n:=floori(350./pitch) if deck<2 else ceili(482./pitch)
	var direction:=signf(line[2])
	var data:={"z":line[0],"height":line[1],"speed":absf(line[2]),"group":line[4],"size":pitch*n}
	lane_cars[line[0]]=[]
	for j in n:
		var k:int=[4,8,5,9][(j+step)%4] if line[4]==0 else [0,1,6,3,7,2][(j+step)%6]
		var car:=spawn(k,deck)
		car.batch=_batch_for(car,3 if deck>=2 and line[4]==2 else 1)
		traffic.append(car)
		lane_cars[line[0]].append(car)
		car.lane=data
		car.mode="route"
		car.facing=direction
		car.run=(-487.+j*pitch+step*2. if deck<2 else observer+(j-floori(n*.5))*pitch+fmod(16.+step*22.,pitch))
		car.next_stop=car.run+direction*(9.+fmod(17.*j+step*7.,48.))
		if line[4]==1:car.next_stop=Q.cab_stop(deck,car.next_stop+direction*12.)
		car.speed=data.speed
		car.clearance=line[1]
		car.collision_layer=0
		if line[4]==1 and j==floori(n*.5):
			if deck>=2:car.run=observer+(13. if step==2 else -14.)
			car.run=Q.cab_stop(deck,car.run)
			car.stop_time=7.
			car.speed=0.
			car.clearance=1.095
			car.next_stop=Q.cab_stop(deck,car.run+direction*80.)
		car.transform=_lane_pose(car)

func _lane_pose(car:Car)->Transform3D:
	var z:float=car.lane.z
	# The Cedar Rise taxi stream passed directly across the GT's launch
	# column. Keep the stops either side fixed and skirt the pad between them.
	if deck==3 and z==620.8:
		var hub:Dictionary=blocks.neighbourhoods.hubs[deck]
		var pad:Vector3=hub.frame*Vector3(5.11,1.04,7.81)
		z+=maxf(0.,pad.z+3.84-z)*(1.-smoothstep(3.92,9.7,absf(car.run-pad.x)))
	var q:=Q.frame(deck,car.run,z,-car.facing*PI*.5)
	q.origin+=q.basis.y*car.clearance
	return q

func _deck_change(value:int,pos:Vector3):
	_lanes.clear()
	lane_cars.clear()
	for b in batches.values():
		b.mm.visible_instance_count=0
		b.capacity=0
		b.count=0
		b.order.clear()
		b.poses.clear()
		b.turns.clear()
	for v in visits:_vacate(v)
	for group in [traffic,visits]:
		for v in group:
			v.collision_layer=0
			v.queue_free()
		group.clear()
	for item in evicted:item.actor.queue_free()
	evicted.clear()
	deck=value
	next_visit=1.68
	for car in parked:
		car.visible=car.deck==deck
		car.collision_layer=int(car.visible)
	if deck<0:return
	_populate(pos)

# The only camera that can defer a lane is the isolated express cabin.
# Preserve lane and serial order, and finish all lanes before opening.
func _finish_lanes() -> bool:
	var spread:bool=shore.lift_busy and shore.lift.phase=="run"
	var end:=Time.get_ticks_usec()+1400
	while _next_lane<_lanes.size():
		_add_lane(_lanes[_next_lane],_next_lane,_observer)
		_next_lane+=1
		if spread and Time.get_ticks_usec()>=end:return false
	_lanes.clear()
	if not first_car.has(deck):
		var hub:Dictionary=blocks.neighbourhoods.hubs[deck]
		var car:=spawn(0,deck)
		car.paint_id=0
		car.chassis.set_instance_shader_parameter("fleet_paint",models.livery(car.kind,car.paint_id))
		car.transform=hub.frame.translated_local(Vector3(5.11,1.04,7.81))
		first_car[deck]=car
		parked.append(car)
	return true

func _drive_route(v:Car,dt:float,pos:Vector3,observer:float,foot:bool):
	if v.hull.cooldown>0.:v.hull.tick(dt)
	var old:=v.transform if v.visible else v.distant_pose
	var close:=pos.distance_squared_to(old.origin)<(58.*58. if pilot else 31.*31.)
	var cruise:float=v.lane.speed
	var group:int=v.lane.group
	if deck>=2 and group==0 and absf(v.next_stop-9.4)<5.9:v.next_stop=9.4+v.facing*7.
	var gap:float=(v.next_stop-v.run)*v.facing
	var stop:=group!=2 and gap<16. and gap>0.
	if stop:cruise=minf(cruise,sqrt(11.*gap))
	if group!=2 and gap<=.09:
		v.stop_time=4.6 if group==1 else 2.65
		v.next_stop=v.run+v.facing*(86.+(v.driver_id%3)*17.)
		if group==1:v.next_stop=Q.cab_stop(deck,v.next_stop)
	if v.stop_time>0.:
		cruise=0.
		v.stop_time=maxf(0.,v.stop_time-dt)
	# Brake for pedestrians, another cab and parked vehicles before the
	# swept hull reaches them. Do not push a waiting player off the kerb.
	if close:
		var inv:=old.inverse()
		var offset:=inv*pos
		# Yield early at the north-south crossing, before a pedestrian
		# reaches the vehicle hull. Keep scheduled stops out of the crossing.
		if group==0 and deck>=2 and foot and absf(pos.x-9.4)<2.8 and absf(offset.x)<17. and absf(offset.y)<2.7:
			var crossing:float=(9.4-v.run)*v.facing
			if crossing>3.7 and crossing<27.:cruise=minf(cruise,maxf(0.,(crossing-6.6)*1.22))
		if group==2:
			# Reserve both ends of a returning pilot's merge. A following
			# flight must stop upstream, not nose-to-nose in the manoeuvre.
			for incoming in visits:
				if incoming==v or incoming.timer<10.5 or incoming.lane.is_empty() or incoming.lane.z!=v.lane.z:continue
				var first:float=(incoming.run-v.run)*v.facing
				var last:float=(arc(incoming.dock.frame*BERTH)-v.run)*v.facing
				var separation:=minf(first,last)
				if separation>5. and separation<26.:cruise=minf(cruise,maxf(0.,(separation-9.)*1.44))
		if absf(offset.y)<2.25 and absf(offset.x)<2.08 and offset.z<(-2.1 if group==0 else 1.8) and offset.z> -12.:
			cruise=minf(cruise,maxf(0.,(-offset.z-3.7)*1.54))
		if foot and group!=0 and absf(offset.y)<2.9 and absf(offset.x)<3.5 and absf(offset.z)<4.2:
			cruise=0.
			if group==1:v.stop_time=maxf(.58,v.stop_time)
		for other:Car in lane_cars[v.lane.z]:
			if other==v or other.mode!="route":continue
			var space:float=(other.run-v.run)*v.facing
			if space>0. and space<20.:cruise=minf(cruise,maxf(0.,(space-6.2)*1.42))
		for other in parked:
			if other.deck!=deck:continue
			var front:Vector3=inv*other.position
			if absf(front.y)<1.8 and absf(front.x)<2.67 and front.z<0.:
				cruise=minf(cruise,maxf(0.,(-front.z-6.6)*1.53))
	v.speed=move_toward(v.speed,cruise,dt*(22. if cruise<v.speed else 5.4))
	var old_run:=v.run
	var old_y:=v.clearance
	if group==1:
		v.clearance=move_toward(v.clearance,1.081 if v.stop_time>.45 else float(v.lane.height),dt*2.42)
		if v.clearance<2.65:v.speed=0.
	v.run+=v.facing*v.speed*dt
	var extent:float=2584. if deck==2 else 2168.
	var recycle:=false
	if deck<2:
		if v.run< -495. or v.run> -134.:
			v.run=-494.9 if v.facing>0. else -134.1
			recycle=true
	else:
		var low:=clampf(observer-v.lane.size*.5,-extent,extent-v.lane.size)
		if v.run<low or v.run>low+v.lane.size:
			var previous:=v.run
			v.run=low+fposmod(v.run-low,v.lane.size)
			# When the physics car wraps, its previous visible position may
			# still be occupied by the adjacent copy of this express lane.
			if group==2:
				var offset:=roundi((v.run-previous)/v.lane.size)
				v.batch.turns[v.driver_id]=posmod(v.batch.turns.get(v.driver_id,0)+offset,3)
			recycle=true
	if recycle:
		v.next_stop=v.run+v.facing*53.
		if group==1:v.next_stop=Q.cab_stop(deck,v.next_stop)
	var next:=_lane_pose(v)
	var distance:=next.origin.distance_squared_to(pos)
	if _air_reach>0. and group==2:
		# Continue both ends of the express lane with pure render instances.
		# At wrap the adjacent period already occupies the same transform.
		# Never add a second collision body, light, passenger or audio cue.
		for direction:float in [-1.,1.]:
			var station:float=v.run+direction*v.lane.size
			if absf(station)>extent or absf(station-observer)>_air_reach:continue
			var copy:=Q.frame(deck,station,v.lane.z,-v.facing*PI*.5)
			copy.origin+=copy.basis.y*v.clearance
			if copy.origin.distance_squared_to(pos)>_air_reach*_air_reach:continue
			_air_submit(v,copy,int(direction))
	if not pilot and clock>next_flyby and distance<24.*24. and v.speed>14. and old.origin.distance_squared_to(pos)>distance:
		next_flyby=clock+4.2
		shore.game.sfx.play_at("flyby",to_global(next.origin),self,-6.,clampf(v.speed/30.,.87,1.4),48.)
	# Far vehicles continue the same trip in a shared mesh. Keep their
	# scene bodies stationary until they need individual physics or lights.
	if distance>58.*58.:
		if v.visible:
			v.motion_known=false
			v.visible=false
			v.collision_layer=0
			if v.driver:v.seat(false)
		v.distant_pose=next
		if distance<292.*292.:
			_submit(v,next,0)
		elif group==2 and distance<_air_reach*_air_reach:
			_air_submit(v,next,0)
		return
	if not v.visible:
		v.transform=old
		v.visible=true
	var solid:=int(distance<(48.*48. if pilot else 21.*21.))
	if v.collision_layer!=solid:v.collision_layer=solid
	var motion:=global_basis*(next.origin-old.origin)
	var hit:KinematicCollision3D
	if v.collision_layer!=0 and not recycle and motion.length_squared()>.00000001:
		hit=v.move_and_collide(motion,true,.012)
	if hit:
		if pilot and hit.get_collider()==pilot and pilot.mode=="manual":
			shore.traffic.contact(v,-hit.get_normal(),hit.get_position())
		v.speed=0.
		v.run=old_run
		v.clearance=old_y
	elif motion.length_squared()>.00000001:v.transform=next
	v.velocity=-v.basis.z*v.speed
	if distance<16.*16. and not v.driver:v.seat(true)
	if distance>22.*22. and v.driver:v.seat(false)
	v.light(clock,v.speed<1. or cruise<v.speed,v.stop_time>0.,dt)

func free_at(car:Car,tr:Transform3D)->bool:
	test_box.shape=car.shape
	test_box.transform=global_transform*tr.translated_local(Vector3(0,.054 if car.air else -.085,0))
	test_box.collision_mask=1
	test_box.exclude=[car.get_rid()]
	test_box.motion=Vector3.ZERO
	return get_world_3d().direct_space_state.intersect_shape(test_box,1).is_empty()

func level_frame(r:Dictionary)->Transform3D:
	return r.d.frame.translated_local(Y*(r.i*H))

func _reserve(v:Car,r:Dictionary):
	var frame:=level_frame(r)
	v.dock={"id":r.id,"frame":frame,"address":r.d.address+" / %02d"%(r.i+1),"open":r.state.window}
	sockets[r.id]=v
	blocks.memory[r.id]=r.state

func _vacate(v:Car):
	if v.dock.is_empty():return
	var berth:Dictionary=v.dock
	sockets.erase(berth.id)
	var state:Dictionary=blocks.memory.get(berth.id,{})
	if not state.is_empty() and not berth.open:state.window=false
	v.extend(0.)
	v.dock={}

# Peel the nearest clear express off its scheduled route. Its mesh,
# driver, physical body and damage stay with it until it merges back.
func _divert(start:Transform3D,end:Transform3D)->Car:
	var best:Car
	var score:=29.
	for v in traffic:
		if not v.visible or not v.air or v.lane.group!=2 or v.stop_time>0.:continue
		var delta:=start.origin-v.position
		if absf(delta.z)>9. or absf(delta.y)>8. or delta.length()>score:continue
		if not free_at(v,start) or not free_at(v,end):continue
		if v.test_move(v.global_transform,global_basis*delta):continue
		if v.test_move(global_transform*start,global_basis*(end.origin-start.origin)):continue
		best=v
		score=delta.length()
	return best

func _visit(pos:Vector3):
	# Choose an actual streamed apartment. Never open a locked unit
	# for a delivery and never share the player's window.
	for r in blocks.live.values():
		if r.i<1 or r.state.locked or sockets.has(r.id) or r.d.deck!=deck:continue
		var frame:=level_frame(r)
		var a:Vector3=frame.affine_inverse()*pos
		if a.z<0. or a.z>21. or absf(a.x)>23. or absf(a.x-WINDOW)<6.32:continue
		if pilot and absf(a.x-WINDOW)<12.:continue
		if absf(a.y)>9.8:continue
		var occupied:=false
		for other in visits:
			if other.dock.id.x==r.id.x:occupied=true
		if occupied:continue
		var start:=frame.translated_local(BERTH+_offset(r))
		var end:=frame.translated_local(BERTH)
		var v:=_divert(start,end)
		var inbound:Transform3D
		if v:
			inbound=v.transform
			traffic.erase(v)
			diversions+=1
		elif deck>=2 and absf(start.origin.z-640.)<24. and r.i<=7:
			# Wait for the next passing flight on the main boulevard.
			next_visit=.72
			continue
		else:
			# Local dispatch covers inner courtyards away from a through lane.
			v=spawn(1+(r.d.id%3),deck)
			if not free_at(v,start) or not free_at(v,end) or v.test_move(global_transform*start,global_basis*(end.origin-start.origin)):
				v.collision_layer=0
				v.queue_free()
				continue
			v.transform=start
			inbound=start
		v.velocity=Vector3.ZERO
		v.collision_layer=1
		v.timer=-1.93 if not v.lane.is_empty() else 0.
		v.seat(true)
		v.mode="visit"
		_reserve(v,r)
		v.dock.inbound=inbound
		# The original merging point may be behind the berth. Depart in
		# the traffic direction and reserve the downstream slot instead.
		if not v.lane.is_empty():
			var limit:=2580. if deck==2 else 2164.
			var merge:=arc(end.origin)+v.facing*8.
			v.run=clampf(merge,-491.,-138.) if deck<2 else clampf(merge,-limit,limit)
			v.dock.outbound=_lane_pose(v)
		visits.append(v)
		visits_started+=1
		next_visit=4.65
		return

func _offset(r:Dictionary)->Vector3:
	# Descend clear of the service rails and the launch lane below.
	var cap:=36. if deck<2 else 145.
	return Vector3(0,clampf(cap-r.i*H,1.3,10.6),5.42)

func _commuter(v:Car,dt:float)->bool:
	var r:Dictionary=blocks.live.get(v.dock.id,{})
	if r.is_empty():return false
	var frame:Transform3D=v.dock.frame
	var t:=v.timer
	var in_time:=smoothstep(0.,2.75,t)
	var out_time:=smoothstep(11.2,14.21,t)
	var offset:=_offset(r)
	var next:=frame.translated_local(BERTH+offset*(1.-in_time+out_time))
	if t<0. or (t>14.21 and not v.lane.is_empty()):
		var portion:float=(1.-smoothstep(-1.93,0.,t)) if t<0. else smoothstep(14.21,16.14,t)
		next=next.interpolate_with(v.dock.inbound if t<0. else v.dock.outbound,portion)
		if not free_at(v,next):return true
	var motion:=global_basis*(next.origin-v.position)
	if motion.length_squared()>.00000001 and v.test_move(v.global_transform,motion):return true
	v.transform=next
	if t>=2.51 and t<10.92:r.state.window=true
	v.extend(smoothstep(2.79,3.55,t)-smoothstep(10.35,11.1,t))
	v.light(clock,t>2. and t<11.2,true)
	if t>3.53 and t<10.35:
		if r.window<.99:return true
		var pct:=smoothstep(3.54,5.87,t)-smoothstep(8.,10.34,t)
		var step:=Vector3(WINDOW,.34*(1.-smoothstep(.67,.86,pct)),lerpf(2.58,-1.83,pct))
		step.x-=smoothstep(.76,1.,pct)*.57
		var local:Vector3=frame.affine_inverse()*to_local(shore.ch.pl.global_position)
		if local.distance_to(step)<.72:return true
		v.pose_driver(frame,step,t>7.95,t<5.87 or t>8.)
	elif t>=10.35 and t<10.56:v.seat(true)
	v.timer+=dt
	if v.timer>(14.21 if v.lane.is_empty() else 16.14):
		visits_done+=1
		return false
	return true

func _rejoin(v:Car,observer:float):
	if v.timer>16.14:
		merges+=1
		v.speed=0.
	else:
		# The room streamed out before the visit ended. Reuse its vehicle
		# at the far end of the lane instead of thinning traffic on every trip.
		v.seat(false)
		v.collision_layer=0
		if deck<2:
			v.run=-494. if observer> -314. else -135.
		else:
			var extent:=2584. if deck==2 else 2168.
			var low:=clampf(observer-v.lane.size*.5,-extent,extent-v.lane.size)
			v.run=low+1. if observer>low+v.lane.size*.5 else low+v.lane.size-1.
		v.transform=_lane_pose(v)
		v.speed=v.lane.speed
	v.mode="route"
	v.timer=0.
	traffic.append(v)

static func _submit(car:Car,pose:Transform3D,period:int):
	var batch:=car.batch
	# Production serials start at 1. Leave slot value 0 free even for a
	# default-constructed car used by a preview or diagnostic.
	var slot:=1+car.driver_id*3+posmod(batch.turns.get(car.driver_id,0)+period,3)
	batch.poses[slot]=pose

func _air_submit(car:Car,pose:Transform3D,period:int):
	for plane in _air_frustum:
		if plane.distance_to(pose.origin)>8.:return
	_submit(car,pose,period)

# Forward+ uses the previous transform at the same instance index. If a
# car leaves the view, keep every surviving index that still fits the new
# prefix. Only new arrivals and the clipped tail may fill holes. No hidden
# instances are sent to the GPU. No new vehicles, lights or physics bodies.
static func _commit(batch:Dictionary):
	var poses:Dictionary=batch.poses
	var mm:MultiMesh=batch.mm
	var order:PackedInt64Array=batch.order
	var n:=poses.size()
	order.resize(n)
	for i in n:
		var id:=order[i]
		if poses.has(id):
			mm.set_instance_transform(i,poses[id])
			poses.erase(id)
		else:order[i]=0
	var vacant:=0
	for id in poses:
		while order[vacant]!=0:vacant+=1
		order[vacant]=id
		mm.set_instance_transform(vacant,poses[id])
	poses.clear()
	batch.count=n
	if mm.visible_instance_count!=n:mm.visible_instance_count=n

func flow(dt:float,pos:Vector3,current:int,foot:bool):
	models.advance()
	clock+=dt
	if current!=deck:_deck_change(current,pos)
	if deck<0:return
	if not _lanes.is_empty() and not _finish_lanes():return
	var observer:=arc(pos)
	_air_reach=0.
	if deck>=2 and shore.game.quality>0:
		var lens:=get_viewport().get_camera_3d()
		if lens:
			_air_reach=clampf(preload("res://scripts/city_horizon.gd").focal(lens)*.80,490.,710.)
			_air_frustum.clear()
			var inv:=global_transform.affine_inverse()
			for plane in lens.get_frustum():_air_frustum.append(inv*plane)
	for car in traffic:_drive_route(car,dt,pos,observer,foot)
	for b in batches.values():_commit(b)
	for car in parked:
		if car.hull.cooldown>0.:car.hull.tick(dt)
		if car.deck==deck:car.light(clock,false,false,dt)
	for i in range(visits.size()-1,-1,-1):
		var v:=visits[i]
		if not _commuter(v,dt):
			_vacate(v)
			if not v.lane.is_empty():
				_rejoin(v,observer)
			else:
				v.collision_layer=0
				v.queue_free()
			visits.remove_at(i)
	next_visit-=dt
	if next_visit<0. and visits.size()<3:
		next_visit=4.65
		_visit(pos)
	for i in range(evicted.size()-1,-1,-1):
		var e:Dictionary=evicted[i]
		if e.actor.incapacitated():continue
		e.time+=dt
		var npc:Actor=e.actor
		if e.time>8.:
			npc.queue_free()
			evicted.remove_at(i)
		elif e.time<1.24:
			npc.state="walk"
			npc.speed=1.65
			npc.position+=e.dir*dt*1.65
		else:
			npc.state="talk"
			npc.rotation.y=atan2(npc.position.x-pos.x,npc.position.z-pos.z)

func intercept(v:Car):
	# Transfer the actual vehicle, including any earlier collision damage.
	traffic.erase(v)
	lane_cars[v.lane.z].erase(v)
	if v.driver:
		var actor:=v.driver
		actor.reparent(self)
		var side:=1. if (v.to_local(shore.ch.pl.global_position)).x<0. else -1.
		var dir:=v.basis.x*side
		actor.transform=Transform3D(v.basis*Basis(Y,-side*PI*.5),v.position+dir*1.69-v.basis.y*v.clearance)
		actor.add_collider(.216)
		evicted.append({"actor":actor,"dir":dir,"time":0.})
		v.driver=null
	v.mode="park"
	v.lane={}
	v.speed=0.
	shore.hud.show_hint("Pilot displaced    /    Manual controls",2.4)
