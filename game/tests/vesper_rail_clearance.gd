extends SceneTree
## Check the upper road and its six ramps against the M7 span meshes,
## covering both visible rail LODs and the full width of the shoulders.
const Rail=preload("res://scripts/vesper/skyrail.gd")
const Trunk=preload("res://scripts/vesper/motor_trunk.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Plan=Rail.Plan
const Y:=Vector3.UP
const X:=Vector3.RIGHT
var errors:={}
var samples:=0
var hull:=BoxShape3D.new()
var query:=PhysicsShapeQueryParameters3D.new()
var shapes:={}

func _initialize():
	query.shape=hull
	query.margin=.01
	call_deferred("_run")

func _run():
	var variants:={}
	for row in range(-Plan.LIMIT,Plan.LIMIT):
		if not Plan.express_z(row):continue
		var rail:=Rail.line(row)
		for x in range(-Plan.LIMIT,Plan.LIMIT):
			var c:=Vector2i(x,row)
			var i:=x+Rail.L
			var style:=Plan.transfer(c)
			var k:=rail.kind[i]
			var court:=int(k==Rail.MAIN and Plan.exchange(c))
			variants[Vector4i(0,k,court,0)]=c
			if style>=17:variants[Vector4i(style,k,court,0)]=c
			if Plan.exchange(c):variants[Vector4i(15,k,court,0)]=c
			if Plan.flyover(c)==16:variants[Vector4i(16,k,court,0)]=c
			if Plan.braid(c):
				variants[Vector4i(19,k,court,rail.kind[i+1])]=c
				variants[Vector4i(20,k,rail.kind[i-1],rail.kind[i-2])]=c
	for key:Vector4i in variants:
		await _sample(variants[key],key.x)
	print("M7 alignments ",variants.size()," checks ",samples," conflicts ",errors)
	quit(int(not errors.is_empty()))

func _sample(c:Vector2i,style:int):
	var world:=Node3D.new()
	var palette:={"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}}
	for dx in range(-2 if style==20 else 0,2 if style==19 else 1):
		for lod in 2:
			var b:=Batch.new(palette)
			Rail.build(b,c+Vector2i(dx,0),lod)
			for node in b.root.get_children():
				if not node is MeshInstance3D or node.material_override!=Rail.Viaduct.coat():continue
				if not shapes.has(node.mesh):
					var shape:=node.mesh.create_trimesh_shape() as ConcavePolygonShape3D
					shape.backface_collision=true
					shapes[node.mesh]=shape
				var body:=StaticBody3D.new()
				body.transform=node.transform.translated(X*dx*Plan.BLOCK)
				body.shape_owner_add_shape(body.create_shape_owner(body),shapes[node.mesh])
				world.add_child(body)
			b.root.free()
	root.add_child(world)
	await physics_frame
	await physics_frame
	var state:=world.get_world_3d().direct_space_state
	if style>=15:
		var road:Trunk=Trunk.path(style)
		var half:=Trunk.CROSS_LIP if style>=19 else Trunk.LIP
		var depth:=1.76 if style>=19 else 2.06
		for i in ceili(road.length*2.):
			var s:=i*.5
			var p:=road.sample(s)
			if style==15:p.z-=Plan.BLOCK
			var run:=(road.sample(s+.25)-road.sample(s-.25)).normalized()
			var side:=run.cross(Y).normalized()
			var frame:=Transform3D(Basis(side,side.cross(run),-run),p)
			_check(state,c,style,s,frame,half+.14,-depth,1.16)
			_check(state,c,style,s,frame,half-.32,1.16,4.4)
	else:
		for x in range(Plan.BLOCK*2):
			var frame:=Transform3D(Basis(Y,-PI*.5),Vector3(x*.5,Trunk.LOW,0.))
			_check(state,c,0,x*.5,frame,Trunk.E_WIDTH+.14,-1.52,1.16)
			_check(state,c,0,x*.5,frame,Trunk.E_WIDTH-.32,1.16,4.4)
	world.free()

func _check(state:PhysicsDirectSpaceState3D,c:Vector2i,style:int,s:float,frame:Transform3D,half:float,base:float,top:float):
	hull.size=Vector3(half*2.,top-base,.51)
	query.transform=frame.translated_local(Y*((base+top)*.5))
	samples+=1
	if state.intersect_shape(query,1).is_empty():return
	if errors.get(style,0)<5:printerr("M7 obstruction ",c," route ",style," at ",s," ",frame.origin," band ",base)
	errors[style]=errors.get(style,0)+1
