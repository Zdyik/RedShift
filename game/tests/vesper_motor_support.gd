extends SceneTree
## Support-only mesh inspection. The physics deck test checks vehicle
## hulls, while this pass also examines the high anchorages and far LOD.
const Stack=preload("res://scripts/vesper/motor_stack.gd")
const Braid=preload("res://scripts/vesper/motor_braid_frame.gd")
const Cars=preload("res://scripts/vesper/motor_body.gd")
const Link=Stack.Link
const Trunk=Stack.Trunk
const F=Stack.F
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
var errors:={}
var counts:={}

func check(ok:bool,what:String):
	if ok:return
	errors[what]=errors.get(what,0)+1

func mesh(f:F,kind:String,lod:int):
	var key:=kind+str(lod)
	counts[key]=counts.get(key,0)+f._idx.size()/3
	check(f._idx.size()>0 and f._idx.size()%3==0,kind+" empty")
	for i in f._pos.size():
		check(f._pos[i].is_finite() and f._nor[i].is_normalized(),kind+" vertex")
	for k in range(0,f._idx.size(),3):
		var a:=f._idx[k]
		var b:=f._idx[k+1]
		var c:=f._idx[k+2]
		var face:=(f._pos[b]-f._pos[a]).cross(f._pos[c]-f._pos[a])
		check(face.dot(f._nor[a]+f._nor[b]+f._nor[c])<=.00001,kind+" winding")

func stays(style:int,lod:int):
	var link:Link=Link.path(style)
	var f:=F.new()
	Stack._stays(f,link,Stack.PINK,lod)
	mesh(f,"stays",lod)
	var core:=Vector3(Link.CORE,71.,Link.CORE)
	var count:=0
	for point:Vector3 in f._pos:
		var radius:=Vector2(point.x-core.x,point.z-core.z).length()
		if radius<10.04 and point.y>70.79 and point.y<71.19:count+=1
		# Within the vertical lane slab, stay booms must remain on the
		# inner side of the carriageway. The transverse boxes are below.
		if point.y>Link.HIGH:check(radius<Link.RADIUS-Link.LIP,"high stay envelope")
		check(radius<Link.RADIUS,"stay outside coil")
	check(count>=32*6,"missing upper stay seats")

func piers(style:int,lod:int):
	var link:Link=Link.path(style)
	var depth:=Stack.COIL_DEPTH if link.turns>0 else Stack.CURVE_DEPTH
	for d in Stack._support_stations(link):
		var f:=F.new()
		Stack._pier(f,d,Stack.ORANGE,lod,link,depth)
		var base:=link.sample(d)
		var bonded:=false
		for point:Vector3 in f._pos:
			if point.y>.15:continue
			var radius:=Vector2(point.x-base.x,point.z-base.z).length()
			check(radius<1.282,"column base outside original footprint")
			bonded=true
		check(bonded,"floating pier")
		mesh(f,"pier",lod)

func crossover():
	var body:=StaticBody3D.new()
	var owner:=body.create_shape_owner(body)
	for style in [19,20]:
		var link:Trunk=Trunk.path(style)
		for lod in 3:
			var f:=F.new()
			Braid.build(f,link,lod)
			mesh(f,"braid",lod)
			var base:=link.sample(Braid.COURT)
			for p:Vector3 in f._pos:
				if p.y<5.:
					check(Vector2(p.x-base.x,p.z-base.z).length()<1.674,"unexpected foundation")
			var shape:=Stack.Batch.near_mesh(f).create_trimesh_shape()
			shape.backface_collision=true
			body.shape_owner_add_shape(owner,shape)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var state:=root.world_3d.direct_space_state
	var query:=PhysicsShapeQueryParameters3D.new()
	var hull:=BoxShape3D.new()
	for extents:Vector3 in Cars.BOUNDS:hull.size=hull.size.max(extents)
	query.shape=hull
	var gear:=Cars.running_gear(6)
	var checks:=0
	for style in [19,20]:
		var link:Trunk=Trunk.path(style)
		var d:=1. if style==19 else -1.
		# Include all three support LODs over the same through lane. A
		# coarser chord must still leave room for the tallest vehicle.
		for i in range(210,401):
			query.transform=Transform3D(Basis.IDENTITY,Vector3(-d*9.74,Trunk.HIGH+hull.size.y*.5+.15,d*(-Trunk.B+i*.25)))
			check(state.intersect_shape(query,1).is_empty(),"inside chord clips through lane at %.2f"%(i*.25))
			checks+=1
		for i in range(0,ceili(link.length*2.)):
			var frame:=link.pose(i*.5,gear)
			query.transform=frame.translated_local(Y*(hull.size.y*.5+.15))
			check(state.intersect_shape(query,1).is_empty(),"lattice clips crossover at %.2f"%(i*.5))
			checks+=1
	print("Crossover clearance samples ",checks)
	body.free()

func _initialize():
	call_deferred("_run")

func _run():
	for lod in 3:
		for ns:bool in [true,false]:
			var f:=F.new()
			var top:=(Z if ns else X)*55.+Y*(Link.HIGH if ns else Link.LOW)
			Stack._portal(f,top,X if ns else Z,Stack.CYAN,lod)
			mesh(f,"portal",lod)
			for inset:bool in [true,false]:
				f=F.new()
				Stack._upper_portal(f,137.,ns,2. if ns else 1.52,lod,Stack.CYAN,inset)
				mesh(f,"upper",lod)
		for style in 5:piers(style,lod)
		for style in [0,2]:stays(style,lod)
		var arch:=F.new()
		Stack._basket(arch,Trunk.path(15),lod)
		mesh(arch,"arch",lod)
		for style in range(15,19):
			var link:Trunk=Trunk.path(style)
			for u:float in Stack.SPANS:
				if style==15 and u>.24 and u<.76:continue
				var d:float=link.length*u
				var f:=F.new()
				Stack._pier_head(f,d,Stack.CYAN,lod,link.sample,link.rights[link.arc.bsearch(d)],0,0,2.06)
				mesh(f,"skyway",lod)
				if lod==0 and style==15:print("Arch spring ",Vector3(192.,0.,0.)+link.sample(d))
	await crossover()
	print("Support triangles ",counts)
	print("Support failures ",errors)
	quit(int(not errors.is_empty()))
