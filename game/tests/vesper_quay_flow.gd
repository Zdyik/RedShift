extends "res://tests/vesper_motorways.gd"
## --headless --path game --script res://tests/vesper_quay_flow.gd
## Follow individual cars from the last land block, around the pier and
## back onto the same road. Use the motorway test's vehicle envelope.
const Trunk=Express.Trunk
const QUAY:=21
const OUTGOING:=[[0,5,6],[1,9,10,11],[2,7,8],[3,12,13,14]]
const INCOMING:=[[2,7,8],[3,12,13,14],[0,5,6],[1,9,10,11]]
const NAMES:=["east","south","west","north"]
const CELLS:=[Vector2i(Plan.LIMIT-1,1),Vector2i(1,Plan.LIMIT-1),
	Vector2i(-Plan.LIMIT,1),Vector2i(1,-Plan.LIMIT)]
var contacts:=0
var drift:=0.
var max_speed:=0.
var min_gap:=INF
var complete:=0
var inland:=0

func _routes(sim:Express,heading:int)->Array[Express.Road]:
	var cell:Vector2i=CELLS[heading]
	var legs:Array[Express.Road]=[]
	var count:=0
	for road:Express.Road in sim.roads.values():
		if road.cell==cell and road.key.z>=QUAY:count+=1
	check(count==OUTGOING[heading].size(),"return lane count")
	for i in OUTGOING[heading].size():
		var d:int=OUTGOING[heading][i]
		var inbound:int=INCOMING[heading][i]
		var depart:Express.Road=sim.roads.get(Vector3i(cell.x,cell.y,d))
		var loop:Express.Road=sim.roads.get(Vector3i(cell.x,cell.y,QUAY+d))
		var back:Express.Road=sim.roads.get(Vector3i(cell.x,cell.y,inbound))
		check(depart!=null and loop!=null and back!=null,"missing quay leg")
		if not depart or not loop or not back:continue
		check(depart.target==loop.key and loop.target==back.key,"return lane direction")
		var next:Express.Road=sim.roads.get(back.target)
		check(next!=null and next.cell==cell-Flow.DIR[heading] and next.key.z==inbound,"inland successor")
		if next:seam(back,next)
		check(not loop.feed and not back.feed,"coast must not inject traffic")
		check(loop.viaduct==Trunk.path(QUAY+d),"wrong path profile")
		seam(depart,loop)
		seam(loop,back)
		# A real turn beyond the sea wall, with the same cross section on
		# the inbound end. The middle of the circle points across the road.
		var gear:=Cars.running_gear(6)
		var first:=Express.pose(loop,0.,gear)
		var middle:=Express.pose(loop,loop.length*.5,gear)
		var last:=Express.pose(loop,loop.length,gear)
		var out:Vector3=Flow.AX[heading]
		check(-first.basis.z.dot(out)>.9999 and last.basis.z.dot(out)>.9999,"return heading")
		check((middle.origin-first.origin).dot(out)>120. and middle.basis.z.dot(out.cross(Vector3.UP))>.999,"turn over water")
		check(absf(first.origin.y-middle.origin.y)<.003 and absf(last.origin.y-first.origin.y)<.003,"deck elevation")
		legs.append(loop)
	return legs

func _geometry(heading:int,legs:Array[Express.Road],lod:int):
	var cell:Vector2i=CELLS[heading]
	var b:=Stack.Batch.new({"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}})
	Stack.build(b,cell,lod)
	Rail.build(b,cell,lod)
	var mounted:=false
	for node in b.root.get_children():
		if not node is MeshInstance3D:continue
		if node.material_override!=Stack._material and node.material_override!=Rail.Viaduct.coat() and node.material_override!=Stack.Signs._mat:continue
		if node.mesh==Stack._decks.get(Vector3i(8,heading,lod)):mounted=true
		# The walkable deck does not include all rails, lamps and cap beams.
		# Put their actual triangles in a second, independently queried layer.
		var body:=StaticBody3D.new()
		body.name="Visual "+str(node.name)
		body.transform=node.transform
		body.collision_layer=2
		var shape:=node.mesh.create_trimesh_shape() as ConcavePolygonShape3D
		shape.backface_collision=true
		body.shape_owner_add_shape(body.create_shape_owner(body),shape)
		b.root.add_child(body)
	check(mounted,"no coast mesh")
	root.add_child(b.root)
	await physics_frame
	await physics_frame
	var state:=b.root.get_world_3d().direct_space_state
	var query:=PhysicsShapeQueryParameters3D.new()
	var hull:=BoxShape3D.new()
	for span:Vector3 in Cars.BOUNDS:hull.size=hull.size.max(span)
	query.shape=hull
	var gear:=Cars.running_gear(6)
	# Distant meshes have no separate physical road surface.
	var masks:=[1,2] if lod==0 else [2]
	for loop in legs:
		# Continue the probes onto the two land approaches at the seams.
		for s in range(-6,ceili(loop.length)+7):
			var frame:=Express.pose(loop,s,gear)
			frame.origin-=Plan.offset(cell)
			query.transform=frame.translated_local(Vector3.UP*(hull.size.y*.5+.11))
			var hits:=state.intersect_shape(query,1)
			if not hits.is_empty():
				if issues.get("quay clearance",0)<8:
					printerr("Blocked ",loop.key," LOD ",lod," at ",s," ",frame.origin," ",hits[0].collider.name)
				check(false,"quay clearance")
			for axle:float in [gear.x,gear.y]:
				for side:float in [-gear.w,gear.w]:
					var p:=frame*Vector3(side,0.,axle)
					# Sample the collider and the drawn asphalt independently.
					for mask in masks:
						var ray:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.105,p-Vector3.UP*.105,mask)
						var hit:=state.intersect_ray(ray)
						if hit.is_empty():
							if issues.get("quay gap",0)<8:
								printerr("Gap ",loop.key," LOD ",lod," at ",s," ",p," layer ",mask)
							check(false,"quay gap")
							continue
						contacts+=1
						drift=maxf(drift,absf(hit.position.y-p.y))
	b.root.free()

func _drive(sim:Express,heading:int,legs:Array[Express.Road]):
	var cell:Vector2i=CELLS[heading]
	var flow:=Flow.new(Cars)
	flow.center=cell
	var lanes:Array[Express.Road]=[]
	for road:Express.Road in sim.roads.values():
		if road.cell==cell:lanes.append(road)
	var on_loop:={}
	var landed:={}
	var totals:={}
	var returned:={}
	var last_exit:={}
	for road in legs:
		totals[road.key.z]=0
		returned[road.key.z]=0
		last_exit[road.key.z]=0
	var previous:={}
	var distances:={}
	for step in 2400:
		# Simulate walking up to the wall and inland during a return trip.
		if step==600:flow.center=cell+Flow.DIR[heading]
		if step==1200:flow.center=cell-Flow.DIR[heading]
		if step==1800:flow.center=cell
		flow.ticks+=1
		sim.update(flow)
		var current:={}
		var travel:={}
		var frames:Array[Transform3D]=[]
		var spans:Array[Vector3]=[]
		for road in lanes:
			check(sim.roads.get(road.key)==road,"retained coast block")
			var d:=road.key.z
			for car in road.traffic:
				current[car]=road
				travel[car]=car.s
				var last:Express.Road=previous.get(car)
				var changed:=last!=null and last!=road
				if changed:
					check(last.target==road.key,"wrong turnaround successor")
					if d>=QUAY:
						check(last.key.z==d-QUAY,"outgoing lane changed")
						on_loop[car]=step
					elif last.key.z>=QUAY and on_loop.has(car):
						totals[last.key.z]+=1
						last_exit[last.key.z]=step
						landed[car]=last.key.z
						on_loop.erase(car)
						complete+=1
				if d>=QUAY and absf(car.s-road.length*.5)<30.:
					max_speed=maxf(max_speed,car.speed)
					check(car.speed<=11.,"speed on return arc")
				if not changed and step%5:continue
				var frame:=Express.pose(road,car.s,flow.axles[car.kind])
				if changed:
					var before:=Express.pose(last,distances[car],flow.axles[car.kind])
					var jump:=before.origin.distance_to(frame.origin)
					max_jump=maxf(max_jump,jump)
					check(absf(jump-car.last_move)<.015,"quay handoff displacement")
					check(frame.basis.z.dot(before.basis.z)>.9999,"quay handoff tangent")
				if step%5:continue
				if d<QUAY and minf(car.s,road.length-car.s)>12.:continue
				var span:=Cars.size(car.kind)
				for j in frames.size():
					var distance:=frame.origin.distance_squared_to(frames[j].origin)
					if distance>49.:continue
					min_gap=minf(min_gap,sqrt(distance))
					check(not overlap(frame,span,frames[j],spans[j]),"return vehicle overlap")
				frames.append(frame)
				spans.append(span)
				samples+=1
		for car in on_loop:check(current.has(car),"vehicle disappeared on quay")
		# Follow the very same vehicle another 192 m beyond the loop.
		# A correct return also has to reach the next city block.
		for car in landed.keys():
			if current.has(car):continue
			var last:Express.Road=previous[car]
			var next:Express.Road=sim.roads.get(last.target)
			var arrived:=next!=null and next.traffic.has(car)
			check(arrived,"return lost before inland block")
			if arrived:
				inland+=1
				returned[landed[car]]+=1
			landed.erase(car)
		previous=current
		distances=travel
	for step in on_loop.values():check(step>600,"first coast arrivals cleared")
	for d in totals:
		check(totals[d]>=3 and last_exit[d]>1200,"continued flow on every return")
		check(returned[d]>=3,"continued flow inland")
	print(NAMES[heading]," complete round trips ",totals)

func _run():
	for heading in 4:
		var sim:=Express.new()
		sim.focus(CELLS[heading])
		var legs:=_routes(sim,heading)
		for lod in 3:await _geometry(heading,legs,lod)
		_drive(sim,heading,legs)
	check(contacts>0 and drift<.015,"wheel height on quay")
	print("Quay trips ",complete," inland ",inland," poses ",samples," nearest centres ",min_gap," max step ",max_jump,
			" arc speed ",max_speed," wheel probes ",contacts," drift ",drift," issues ",issues)
	quit(int(not issues.is_empty()))
