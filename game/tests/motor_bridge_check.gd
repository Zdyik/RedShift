extends SceneTree
## godot --headless --fixed-fps 60 --path game --script res://tests/motor_bridge_check.gd
## Isolate the two streaming halves so approach, crown and soffit heights can
## be checked without including unrelated collisions from the street shops.
const Bridge = preload("res://scripts/vesper/motor_bridge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Plan = preload("res://scripts/vesper/plan.gd")
const Pilot = preload("res://scripts/player_tp.gd")
const UP := Vector3.UP
var errors := 0
var checks := 0
var surface: PhysicsDirectSpaceState3D

func _initialize() -> void:
	run.call_deferred()

func verify(valid: bool, message: String) -> void:
	checks+=1
	if not valid:
		if errors<8: push_error(message)
		errors+=1

func _hit(a: Vector3,b: Vector3) -> Dictionary:
	return surface.intersect_ray(PhysicsRayQueryParameters3D.create(a,b))

func _mesh_limits(mesh: ArrayMesh,label: String) -> void:
	# Check rendered steel, lights, signs and conduits as well as the
	# simplified colliders. An invisible collision test misses loose braces.
	var low:=INF
	var high:=INF
	var height:=mesh.get_aabb().end.y
	var shoulder:=0.
	var points:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in points:
		if absf(p.x)<=8.: low=minf(low,p.y)
		if p.y>=0. and p.y<2.: shoulder=maxf(shoulder,absf(p.z))
		var above:=p.y-Bridge._knot(absf(p.x))
		if absf(p.z)<7.2 and above>.031:
			high=minf(high,above)
	verify(low>5.1,label+" below marked underpass clearance "+str(low))
	verify(height<19.1,label+" collides with upper interchange")
	verify(shoulder<=8.,label+" reaches sidewalk")
	verify(high>5.,label+" low clearance over traffic "+str(high))
	print(label," top ",height," under ",low," over ",high," shoulder ",shoulder)

func _walk(host: Node3D,start: Vector3,direction: Vector3,run: float,on_bridge: bool,speed:=7.8) -> void:
	# Exercise the slope contacts with a real capsule, including both
	# joins to the original pavement and the central streaming seam.
	var walker:=CharacterBody3D.new()
	var shape:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=Pilot.RADIUS
	capsule.height=Pilot.HEIGHT
	shape.position=UP*(Pilot.HEIGHT*.5)
	shape.shape=capsule
	walker.add_child(shape)
	# Match PlayerTP._build and the normal sprint speed with no input
	# handling, actor loading or camera mounted to this test capsule.
	walker.safe_margin=.003
	walker.max_slides=8
	walker.wall_min_slide_angle=0.
	walker.floor_constant_speed=true
	walker.floor_snap_length=Pilot.SNAP
	walker.floor_max_angle=deg_to_rad(50.)
	walker.position=start+UP*.004
	host.add_child(walker)
	var worst:=0.
	for i in ceili(run*1.1*Engine.physics_ticks_per_second/speed):
		await physics_frame
		walker.velocity=direction*speed-UP*.5
		walker.move_and_slide()
		var y:=Bridge.height(float(Plan.BLOCK)+walker.position.x,1) if on_bridge else 0.
		worst=maxf(worst,absf(y-walker.position.y))
		if (walker.position-start).dot(direction)>=run: break
	verify((walker.position-start).dot(direction)>=run,"capsule blocked from "+str(start))
	verify(worst<.025,"capsule floor error from "+str(start))
	print("WALK end ",walker.position," largest deck gap ",worst)
	walker.queue_free()

func run() -> void:
	var junctions:=0
	var counts:=[0,0,0]
	var nearest:=[Vector2i(200,200),Vector2i(200,200),Vector2i(200,200)]
	for row in range(-Plan.LIMIT,Plan.LIMIT):
		for col in range(-Plan.LIMIT,Plan.LIMIT):
			var crossing:=Bridge.crossing(Vector2i(col,row))
			var h:=Bridge.height(float(col*Plan.BLOCK),row)
			verify(is_equal_approx(h,Bridge.CROWN if crossing else 0.),"map/profile mismatch")
			if crossing:
				junctions+=1
				var cell:=Vector2i(col,row)
				var style:=Bridge._style(cell)
				counts[style]+=1
				if cell.length_squared()<nearest[style].length_squared(): nearest[style]=cell
				verify(posmod(row,4)!=0 and absi(col)<Plan.LIMIT-1 and absi(row)<Plan.LIMIT-1,"port or rail overlap")
	print("BEAM / ARCH / STAYED ",counts," NEAREST ",nearest)
	verify(Bridge.INNER==1.9 and Bridge.OUTER==5.55 and Bridge.HALF_WIDTH==7.75,"arterial dimensions")
	verify(Bridge.OUTER+1.17<7.2 and Bridge.INNER+1.17<Bridge.MID_LANE and Bridge.OUTER-1.17>Bridge.MID_LANE,"vehicle envelope")
	for gate: Vector2i in Plan.STOPS:
		verify(Bridge.crossing(gate+Vector2i.ONE) and not Bridge.crossing(gate),"district gate access")
	var palette:={"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}}
	var host:=Node3D.new()
	root.add_child(host)
	var base:=Batch.new(palette)
	base.solid(Vector3(0,-.25,0),Vector3(284.,.5,32.))
	host.add_child(base.root)
	for level in [2,1,0]:
		for col in [0,1]:
			var cell:=Vector2i(col,1)
			var batch:=Batch.new(palette)
			var t:=Time.get_ticks_usec()
			Bridge.build(batch,cell,0,level)
			var elapsed:=Time.get_ticks_usec()-t
			var deck:MeshInstance3D=batch.root.get_node("Arterial road")
			var beams:MeshInstance3D=batch.root.get_child(0)
			verify(deck!=null and beams!=null,"missing flyover")
			var tris:=beams.mesh.get_faces().size()/3
			var road_tris:=deck.mesh.get_faces().size()/3
			var points:=deck.mesh.get_faces()
			var front:Vector3=(points[1]-points[0]).cross(points[2]-points[0])
			verify(front.y<0.,"road winding")
			verify(road_tris<=128 and tris<40000,"geometry budget")
			verify(is_equal_approx(deck.mesh.get_aabb().size.z,15.5),"deck width")
			if col==0:
				_mesh_limits(beams.mesh,"LOD %d frame"%level)
				_mesh_limits(batch.root.get_node("Bowstring arch").mesh,"LOD %d arch"%level)
				_mesh_limits(Bridge._span(2,level),"LOD %d stayed"%level)
			print("LOD ",level," col ",col," bridge triangles ",tris," deck ",road_tris," build us ",elapsed)
			if level==0:
				batch.root.position=Plan.offset(cell-Vector2i.ONE)
				host.add_child(batch.root)
			else:
				verify(not batch.root.has_node("Road surface"),"unexpected coarse collision")
				batch.root.free()
	await physics_frame
	await physics_frame
	surface=host.get_world_3d().direct_space_state
	var max_deviation:=0.
	var max_tyres:=0.
	var end:=int(Bridge.RUN*4.)
	for i in range(-end+1,end):
		var x:=i*.25
		var address:=float(Plan.BLOCK)+x
		var h:=Bridge.height(address,1)
		var tangent:=Bridge.slope(address,1)
		verify(absf(tangent)<=.080001,"grade")
		for tyre in [-1.87,1.87]:
			max_tyres=maxf(max_tyres,absf(Bridge.height(address+tyre,1)-h-tyre*tangent))
		for z in [-7.2,-6.72,-Bridge.OUTER,-Bridge.INNER,0.,Bridge.INNER,Bridge.OUTER,6.72,7.2]:
			var p:=Vector3(x,h,z)
			var hit:=_hit(p+UP*.2,p-UP*.3)
			verify(not hit.is_empty(),"deck hole at "+str(p))
			if hit.is_empty():continue
			var gap:=absf(hit.position.y-h)
			max_deviation=maxf(gap,max_deviation)
			verify(gap<.003,"uneven deck at "+str(p))
	for i in range(-48,49):
		for y in [.05,1.75,5.0]:
			var start:=Vector3(i*.25,y,-15.)
			verify(_hit(start,start+Vector3.BACK*30.).is_empty(),"blocked lower street")
	for s in [-1.,1.]:
		for y in [.05,1.8]:
			var start:=Vector3(-129.,y,s*8.05)
			verify(_hit(start,start+Vector3.RIGHT*258.).is_empty(),"sidewalk intrusion")
		verify(Bridge.height(Plan.BLOCK+s*Bridge.RUN,1)==0.,"foot step")
	verify(max_tyres<.009,"wheel deviation")
	await _walk(host,Vector3(-130.,0.,Bridge.OUTER),Vector3.RIGHT,260.,true)
	await _walk(host,Vector3(130.,0.,-Bridge.INNER),Vector3.LEFT,260.,true)
	await _walk(host,Vector3(-130.,0.,Bridge.INNER),Vector3.RIGHT,260.,true,4.6)
	await _walk(host,Vector3(130.,0.,-Bridge.OUTER),Vector3.LEFT,260.,true,4.6)
	await _walk(host,Vector3(-130.,0.,8.48),Vector3.RIGHT,260.,false)
	await _walk(host,Vector3(Bridge.OUTER,0.,15.),Vector3.FORWARD,30.,false)
	await _walk(host,Vector3(-11.,0.,-15.),Vector3.BACK,30.,false)
	print("CROSSINGS ",junctions," COLLISION DELTA ",max_deviation," TYRES ",max_tyres)
	print("BRIDGE CHECKS ",checks," ERRORS ",errors)
	host.queue_free()
	await process_frame
	quit(1 if errors else 0)
