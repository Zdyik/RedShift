extends SceneTree
## --headless --path game --script res://tests/vesper_motorways.gd
## Check the through lanes, directional turns and collector transfers.
const Express=preload("res://scripts/vesper/motor_express.gd")
const Stack=preload("res://scripts/vesper/motor_stack.gd")
const Rail=preload("res://scripts/vesper/skyrail.gd")
const Power=preload("res://scripts/vesper/street_power.gd")
const Flow=Express.Flow
const Cars=preload("res://scripts/vesper/motor_body.gd")
const Plan=Express.Plan
const B:=float(Plan.BLOCK)
const CROSS:=29.45
const NORTH:=46.65
const EAST_WEST:=[-6.12,-2.72,2.72,6.12]
const NORTH_SOUTH:=[-9.74,-6.23,-2.72,2.72,6.23,9.74]
const FIRST:=5
const TURN:=15
const LEVEL:=17
const BRAID:=19
var issues:={}
var peak_grade:=0.
var max_jump:=0.
var samples:=0
var surfaces:={}

func check(ok:bool,label:String):
	if ok:return
	if not issues.has(label):printerr("FAIL ",label)
	issues[label]=issues.get(label,0)+1

func seam(a:Express.Road,b:Express.Road):
	var gear:=Cars.running_gear(6)
	var end:=Express.pose(a,a.length,gear)
	var start:=Express.pose(b,0.,gear)
	check(end.origin.distance_to(start.origin)<.025,"road seam")
	check(end.basis.z.dot(start.basis.z)>.9998,"road tangent")

func section(sim:Express,hub:Vector2i):
	# Recover the actual cross sections from the traffic frames, including
	# which side of the carriageway each direction uses.
	var horizontal:=[]
	var vertical:=[]
	for d in range(FIRST,TURN):
		var lane:Express.Road=sim.roads.get(Vector3i(hub.x,hub.y,d))
		check(lane!=null,"missing through lane")
		if lane==null:continue
		var frame:=Express.pose(lane,B*.5,Cars.running_gear(0))
		var p:=frame.origin-Plan.offset(hub)
		var ew:=absf(frame.basis.z.x)>.99
		var side:=p.z if ew else p.x
		var forward:=(Vector3.RIGHT if ew else Vector3.FORWARD)*signf(side)
		check(forward.dot(-frame.basis.z)>.99999,"through lane direction")
		check(absf((p.x if ew else p.z)-B*.5)<.005,"through lane midpoint")
		check(absf(p.y-(CROSS if ew else NORTH))<.005,"through lane level")
		if ew:horizontal.append(side)
		else:vertical.append(side)
		var next:Express.Road=sim.roads.get(lane.target)
		check(next!=null and next.key.z==d,"through lane continuation")
		if next:seam(lane,next)
	horizontal.sort()
	vertical.sort()
	check(horizontal.size()==4 and vertical.size()==6,"4+6 through lanes")
	for i in mini(horizontal.size(),EAST_WEST.size()):
		check(absf(horizontal[i]-EAST_WEST[i])<.005,"east-west spacing")
	for i in mini(vertical.size(),NORTH_SOUTH.size()):
		check(absf(vertical[i]-NORTH_SOUTH[i])<.005,"north-south spacing")

func turn(sim:Express,hub:Vector2i,road:Express.Road):
	var d:=road.key.z
	var braid:=d>=BRAID
	var level:=d>=LEVEL and not braid
	var sign_x:=1. if road.cell==hub+Vector2i.UP else -1.
	if braid:check(road.cell==hub and Plan.braid(hub),"high crossing address")
	else:check(d==(Plan.transfer(road.cell) if level else Plan.flyover(road.cell)),"ramp address")
	var origin:=Plan.offset(road.cell if level else hub)
	var gear:=Cars.running_gear(6)
	var start:=Express.pose(road,0.,gear).origin-origin
	var end:=Express.pose(road,road.length,gear).origin-origin
	if braid:
		var side:=1. if d==BRAID else -1.
		check(start.distance_to(Vector3(-9.74*side,NORTH,-B*side))<.025,"crossing entry position")
		check(end.distance_to(Vector3(2.*B*side,CROSS,EAST_WEST[3]*side))<.025,"crossing exit position")
		check(road.target.z==(6 if d==BRAID else 8),"crossing exit lane")
	elif level:
		var upper:=Vector3(0.,CROSS,EAST_WEST[3])
		var lower:=Vector3(0.,Express.Link.LOW,Express.Link.DRIVE)
		check(start.distance_to(upper if d==LEVEL else lower)<.03,"level entry position")
		check((end-Vector3.RIGHT*B).distance_to(lower if d==LEVEL else upper)<.03,"level exit position")
	else:
		check(start.distance_to(Vector3(B*sign_x,CROSS,-EAST_WEST[3]*sign_x))<.025,"turn entry position")
		check(end.distance_to(Vector3(9.74*sign_x,NORTH,-B*sign_x))<.025,"turn exit position")
	var sources:=0
	for source:Express.Road in sim.roads.values():
		if source.fork!=road.key:continue
		sources+=1
		if braid:check(source.key.z==(11 if d==BRAID else 14),"crossing source lane")
		seam(source,road)
	check(sources==1,"single upstream fork")
	var next:Express.Road=sim.roads.get(road.target)
	check(next!=null,"turn continuation")
	if next:seam(road,next)
	var previous:=start
	var summit:=start.y
	var descending:=false
	for i in range(1,ceili(road.length)+1):
		var frame:=Express.pose(road,minf(i,road.length),gear)
		var p:=frame.origin-origin
		var delta:=p-previous
		previous=p
		check(frame.is_finite() and absf(frame.basis.determinant()-1.)<.0001,"ramp frame")
		if braid:
			summit=maxf(summit,p.y)
			if delta.y<-.002:descending=true
			check(not descending or delta.y<.002,"single crossing summit")
			check(absf(p.x)<=2.*B+.01 and absf(p.z)<=B+.01,"crossing corridor")
		elif level:
			check(p.x>=-.01 and p.x<=B+.01 and p.z>0. and p.z<14.,"level corridor")
		else:check(p.x*sign_x>0. and p.z*sign_x<0. and maxf(absf(p.x),absf(p.z))<=B+.01,"reserved quadrant")
		check((braid or (delta.y if d!=LEVEL else -delta.y)>=-.002) and delta.length()<1.02,"continuous grade")
		peak_grade=maxf(peak_grade,absf(delta.y)/maxf(.02,Vector2(delta.x,delta.z).length()))
	if braid:check(absf(summit-Express.Trunk.CROSS_TOP)<.025,"crossing elevation")

func overlap(a:Transform3D,u:Vector3,b:Transform3D,v:Vector3)->bool:
	var delta:=a.origin-b.origin
	if absf(delta.y)>2.5 or delta.length_squared()>40.:return false
	for axis:Vector3 in [a.basis.x,a.basis.z,b.basis.x,b.basis.z]:
		var p:=absf(axis.dot(a.basis.x))*u.x+absf(axis.dot(a.basis.z))*u.z
		var q:=absf(axis.dot(b.basis.x))*v.x+absf(axis.dot(b.basis.z))*v.z
		if absf(delta.dot(axis))*2.>=p+q:return false
	return true

func traffic(hub:Vector2i,first:=TURN):
	var sim:=Express.new()
	var flow:=Flow.new(Cars)
	flow.center=hub
	sim.focus(hub)
	var lanes:Array[Express.Road]=[]
	for road:Express.Road in sim.roads.values():
		if (road.cell-hub).length_squared()>(9 if first==BRAID else 4):continue
		var d:=road.key.z
		if first==BRAID:
			# Include the two shoulders, neighbouring turns and the full
			# downstream block on each side of the two-block exit.
			if d in [6,8,11,14,15,16,19,20]:lanes.append(road)
		elif first==LEVEL:
			if d in [0,6,17,18]:lanes.append(road)
		elif d>=FIRST and d<LEVEL:lanes.append(road)
	var previous:={}
	var distances:={}
	var entries:=[0,0]
	var exits:=[0,0]
	var last_exit:=[0,0]
	var crossing:={}
	var used:={}
	# The extra overpass spans several blocks. Allow time for the cars
	# already on it at startup to clear before evaluating through flow.
	var duration:=3600 if first==BRAID else 1800
	for step in duration:
		flow.ticks+=1
		sim.update(flow)
		var current:={}
		var travel:={}
		var frames:Array[Transform3D]=[]
		var spans:Array[Vector3]=[]
		for road in lanes:
			var d:=road.key.z
			for car in road.traffic:
				used[d]=true
				current[car]=road
				travel[car]=car.s
				var last:Express.Road=previous.get(car)
				var transfer:=last!=null and last!=road
				if transfer:
					check(last.target==road.key or last.fork==road.key,"route continuity")
					if d>=first:
						entries[d-first]+=1
						crossing[car]=step
					if last.key.z>=first and crossing.has(car):
						check(road.key==last.target,"car reached scheduled exit")
						exits[last.key.z-first]+=1
						last_exit[last.key.z-first]=step
						crossing.erase(car)
				if not transfer and step%5:continue
				var frame:=Express.pose(road,car.s,flow.axles[car.kind])
				if transfer:
					var before:=Express.pose(last,distances[car],flow.axles[car.kind])
					var jump:=before.origin.distance_to(frame.origin)
					max_jump=maxf(max_jump,jump)
					check(absf(jump-car.last_move)<.03,"transfer displacement")
				if step%5 or (road.cell-hub).length_squared()>(9 if first==BRAID else 1):continue
				samples+=1
				var size:=Cars.size(car.kind)
				for i in frames.size():
					if frame.origin.distance_squared_to(frames[i].origin)>40.:continue
					check(not overlap(frame,size,frames[i],spans[i]),"vehicle overlap")
				frames.append(frame)
				spans.append(size)
		previous=current
		distances=travel
	if first==BRAID:
		for car in crossing:
			check(previous.has(car),"car disappeared before crossing exit")
			check(crossing[car]>600,"first 30 seconds of traffic cleared")
		check(last_exit.min()>duration/2,"continued flow on both crossings")
	check(used.size()==(8 if first==BRAID else (4 if first==LEVEL else 12)),"flow on every lane")
	check(entries.min()>2 and exits.min()>2,"both turns carry traffic")
	sim.focus(hub+Vector2i.ONE)
	for road in lanes:
		if road.key.z>=first:check(sim.roads.get(road.key)==road,"streamed turn retained")
	print("Routes ",first,"/",first+1," entries ",entries," end-to-end trips ",exits," cumulative poses ",samples," max transfer step ",max_jump)

# Probe the actual physics surfaces built for the streets around a hub.
# Include Meridian supports and both sides of the fork/merge seams.
func decks(hub:Vector2i,access:=false):
	var sim:=Express.new()
	sim.focus(hub)
	var world:=Node3D.new()
	var palette:={"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}}
	var cells:=[hub+2*Vector2i.LEFT,hub+Vector2i.LEFT,hub,hub+Vector2i.RIGHT] if access else [hub,hub+Vector2i.UP,hub+Vector2i.LEFT]
	if not access and Plan.braid(hub):
		cells.append_array([hub+2*Vector2i.LEFT,hub+Vector2i.RIGHT])
	var feeders:Array[AABB]=[]
	for c:Vector2i in cells:
		var b:=Stack.Batch.new(palette)
		Stack.build(b,c,0)
		Rail.build(b,c,0)
		if access:b.solid(Plan.CENTRE-Vector3.UP*.25,Vector3(B,.5,B))
		# The collision deck omits steelwork, light arms and bearing caps.
		# Check those visible triangles on a separate layer.
		for child in b.root.get_children():
			if not child is MeshInstance3D:continue
			if child.material_override not in [Stack._material,Rail.Viaduct.coat(),Stack.Signs._mat]:continue
			var body:=StaticBody3D.new()
			body.name="Mesh "+str(child.name)
			body.transform=child.transform
			body.collision_layer=2
			var id:=body.create_shape_owner(body)
			if not surfaces.has(child.mesh):
				var mesh:=child.mesh.create_trimesh_shape() as ConcavePolygonShape3D
				mesh.backface_collision=true
				surfaces[child.mesh]=mesh
			body.shape_owner_add_shape(id,surfaces[child.mesh])
			b.root.add_child(body)
		b.root.position=Plan.offset(c-hub)
		if c.y%4==0:
			Rail.Viaduct.Wires.local_line(b.root,c)
			var line:=b.root.get_child(-1) as MeshInstance3D
			feeders.append(b.root.transform*line.get_aabb())
		world.add_child(b.root)
	root.add_child(world)
	await physics_frame
	await physics_frame
	var state:=world.get_world_3d().direct_space_state
	var sweep:=PhysicsShapeQueryParameters3D.new()
	var hull:=BoxShape3D.new()
	sweep.shape=hull
	# Line 03 crosses the northbound turn at its downstream end. Test the
	# full wire and mast envelope against both the decks and their piers.
	if not access:check(not feeders.is_empty(),"Line 03 coverage")
	for box in feeders:
		hull.size=box.size+Vector3.ONE*.30
		sweep.transform=Transform3D(Basis.IDENTITY,box.get_center())
		check(state.intersect_shape(sweep,1).is_empty(),"Line 03 power clearance")
	hull.size=Vector3.ONE
	for span:Vector3 in Cars.BOUNDS:hull.size=hull.size.max(span)
	var contacts:=0
	var drift:=0.
	for road:Express.Road in sim.roads.values():
		if not cells.has(road.cell):continue
		var gear:=Cars.running_gear(6)
		for s in range(2,floori(road.length)-1,2):
			var frame:=Express.pose(road,s,gear)
			frame.origin-=Plan.offset(hub)
			sweep.transform=frame.translated_local(Vector3.UP*(hull.size.y*.5+.15))
			var hits:=state.intersect_shape(sweep,1)
			if not hits.is_empty():
				var body:StaticBody3D=hits[0].collider
				var owner:=body.shape_find_owner(hits[0].shape)
				var shape:=body.shape_owner_get_shape(owner,0) as BoxShape3D
				if issues.get("hull clearance",0)<30:
					var obstacle:=body.global_transform*body.shape_owner_get_transform(owner).origin
					printerr("Blocked ",road.key," s=",s," ",frame.origin," at ",body.name," ",obstacle," size ",shape.size if shape else "surface")
				check(false,"hull clearance")
			for axle:float in [gear.x,gear.y]:
				for side:float in [-gear.w,gear.w]:
					var p:=frame*Vector3(side,0.,axle)
					var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.18,p-Vector3.UP*.18,1))
					if hit.is_empty():
						if not issues.has("wheel contact"):printerr("Gap ",road.key," s=",s," ",p)
						check(false,"wheel contact")
						continue
					contacts+=1
					# The access taper starts as a raised lip over the street.
					# Its inner tyres are still on the level carriageway.
					if access and p.y<.14 and absf(hit.position.y)<.001:continue
					drift=maxf(drift,absf(hit.position.y-p.y))
	check(contacts>0 and drift<.035,"wheel height")
	print("Wheel contacts ",contacts," max drift ",drift)
	world.free()

func _initialize():
	call_deferred("_run")

func _run():
	var hubs:=0
	var transfers:=0
	var main:={}
	for z in range(-Plan.LIMIT,Plan.LIMIT):
		if not Plan.express_z(z):continue
		for x in range(-Plan.LIMIT,Plan.LIMIT):
			var hub:=Vector2i(x,z)
			if not Plan.exchange(hub):continue
			hubs+=1
			var gate:=hub+Vector2i.LEFT*4
			if Plan.transfer(gate)>=0 or Plan.transfer(gate+Vector2i.RIGHT)>=0:
				check(Plan.transfer(gate)==17 and Plan.transfer(gate+Vector2i.RIGHT)==18,"paired level changes")
				for c:Vector2i in [gate,gate+Vector2i.RIGHT]:
					check(Plan.square(c) and not Plan.exchange(c) and Plan.flyover(c)<0 and Plan.feeder(c)<0,"level reservation")
				transfers+=1
			# Most hubs have an elevated rail bend over the terminal.
			# On a straight run, a portal near each fork changes clearance.
			if main.size()<3 and Rail.line(z).kind[x+Plan.LIMIT]==Rail.MAIN:
				main[Express.Link.variant(hub)]=hub
			for c:Vector2i in [hub+Vector2i.UP,hub+Vector2i.LEFT]:
				check(Plan.valid(c) and Plan.square(c) and Plan.feeder(c)<0,"turn block reservation")
				check(Plan.flyover(c)==(15 if c.y<z else 16),"turn direction")
				# Street power is installed only on developed blocks. A
				# neighbouring run must not terminate on the new viaduct.
				for axis in 2:
					var from:Vector2i=c-Power.NEIGHBOUR[axis]
					if Plan.square(from):continue
					check(Power._layout(from,Plan.district(from),axis).z<=0,"wire over turn block")
	check(hubs>0 and transfers>0,"hub and level counts")
	for stop:Vector2i in Plan.STOPS:
		var hub:=stop+Vector2i.ONE
		var sim:=Express.new()
		sim.focus(hub)
		section(sim,hub)
		for d in [19,20]:
			var crossing:Express.Road=sim.roads.get(Vector3i(hub.x,hub.y,d))
			check((crossing!=null)==Plan.braid(hub),"high crossing pair")
			if crossing:turn(sim,hub,crossing)
		var quadrants:={}
		for road:Express.Road in sim.roads.values():
			if road.key.z<TURN or road.key.z>=LEVEL or (road.cell-hub).length_squared()>1:continue
			quadrants[road.cell]=road.key.z
			turn(sim,hub,road)
		check(quadrants.has(hub+Vector2i.UP) and quadrants.has(hub+Vector2i.LEFT) and quadrants.size()==2,"two ramp quadrants")
	var gate:=Vector2i(Plan.STOPS[0])+Vector2i.ONE+Vector2i.LEFT*4
	var pair:=Express.new()
	pair.focus(gate)
	for i in 2:
		var road:Express.Road=pair.roads.get(Vector3i(gate.x+i,gate.y,LEVEL+i))
		check(road!=null,"level connection")
		if road:turn(pair,gate,road)
	check(peak_grade<.11,"peak grade")
	traffic(Plan.STOPS[0]+Vector2i.ONE)
	traffic(gate,LEVEL)
	traffic(Plan.STOPS[0]+Vector2i.ONE,BRAID)
	await decks(Plan.STOPS[0]+Vector2i.ONE)
	for hub:Vector2i in main.values():await decks(hub)
	await decks(gate,true)
	print("Hubs ",hubs," paired level changes ",transfers," max grade ",peak_grade," issues ",issues)
	quit(int(not issues.is_empty()))
