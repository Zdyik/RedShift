extends SceneTree
## Headless checks for the two quality levels, plus a real collision query.
const Entry=preload("res://scripts/water_entry.gd")
var failures:=0

func check(ok:bool,note:String) -> void:
	if ok:
		print("PASS ",note)
	else:
		failures+=1
		printerr("FAIL ",note)

func closed(data:Array,layer:int) -> bool:
	var verts:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var edges:={}
	var outer:=false
	var inner:=false
	var roll:=false
	for i in range(0,ids.size(),3):
		if int(verts[ids[i]].z)!=layer:continue
		for j in 3:
			var a:=ids[i+j]
			var b:=ids[i+(j+1)%3]
			var norm:=normals[a]
			if a==b or int(verts[b].z)!=layer or not norm.is_finite():return false
			if norm.x>.99:outer=true
			if norm.x<-.99:inner=true
			if norm.y>.99 and verts[a].y>.999:roll=true
			var key:=Vector2i(a,b)
			if edges.has(key):return false
			edges[key]=true
	if not (outer and inner and roll):return false
	for edge:Vector2i in edges:
		if not edges.has(Vector2i(edge.y,edge.x)):return false
	return true

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var emitter:=Entry.new()
	emitter.hide()
	root.add_child(emitter)
	for n:int in [72,144]:
		var data:=emitter._mesh(n,3,4).surface_get_arrays(0)
		for layer:int in [0,3]:
			check(closed(data,layer),"Closed and consistently wound shell %d at %d samples"%[layer,n])
		var counts:=Vector2i.ZERO
		var strands:={}
		var thread_valid:=true
		for point:Vector3 in data[Mesh.ARRAY_VERTEX]:
			if point.z== -1.:counts.x+=1
			if point.z== -2.:counts.y+=1
			if point.z== -3.:
				thread_valid=thread_valid and int(point.x)%3==1 and point.y>=0. and point.y<=1.
				var row:=Vector2i(roundi(point.x),roundi(point.y*5.))
				strands[row]=strands.get(row,0)+1
		check(counts.x==n*12 and counts.x==counts.y,"Triads of detached drops and raised foam at %d samples"%n)
		for count:int in strands.values():thread_valid=thread_valid and count==(6 if n>=100 else 4)
		check(thread_valid and strands.size()==n*2,"Six cross sections per ligament share the leading bead at %d samples"%n)
	# A pier-size collision box with its near face 0.5 m to the right.
	var body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(.4,1.,.8)
	shape.shape=box
	body.add_child(shape)
	body.position=Vector3(.7,0.,0.)
	root.add_child(body)
	await physics_frame
	await physics_frame
	var wall:=emitter._wall_contact(Vector2.ZERO,Vector2.RIGHT,1.2)
	check(wall.is_equal_approx(Vector4(-1.,0.,.5,0.)),"Steep static face identified in the strike frame")
	check(Entry.rebound(Vector2(.75,.14),wall).is_equal_approx(Vector2(.44,.14)),"Incoming momentum turns outwards and preserves tangent")
	check(Entry.rebound(Vector2(.74,1.1),wall)==Vector2(.74,1.1),"Drops outside the pile width pass by")
	check(Entry.rebound(Vector2(-.31,.1),wall)==Vector2(-.31,.1),"No impulse before contact")
	var rotated:=emitter._wall_contact(Vector2.ZERO,Vector2.UP,1.2)
	check(Entry.rebound(Vector2(.0,.75),rotated).is_equal_approx(Vector2(0.,.44)),"Rebound follows the rotated strike frame")
	check(emitter._wall_contact(Vector2.ZERO,Vector2.RIGHT,.36)==Vector4.ZERO,"Distant obstacles do not deflect water")
	var bank:=StaticBody3D.new()
	var bottom:=CollisionShape3D.new()
	var slab:=BoxShape3D.new()
	slab.size=Vector3(4.,.2,4.)
	bottom.shape=slab
	bank.add_child(bottom)
	bank.rotation.z=-atan(.25)
	bank.position=Vector3(5.,-.23,0.)
	root.add_child(bank)
	await physics_frame
	await physics_frame
	var plane:=emitter._bed_contact(Vector2(5.,0.),Vector2.RIGHT)
	check(absf(plane.x-.25)<.004 and absf(plane.y)<.004 and absf(plane.z-.127)<.005,"Measure water column and bed slope on submerged terrain")
	check(Entry.over_water(plane,Vector2.RIGHT) and not Entry.over_water(plane,Vector2.LEFT),"Reject uphill return on dry shore")
	var reverse:=emitter._bed_contact(Vector2(5.,0.),Vector2.LEFT)
	check(reverse.is_equal_approx(Vector3(-plane.x,-plane.y,plane.z)),"Bed gradient follows the local direction of ejection")
	check(emitter._bed_contact(Vector2(9.,0.),Vector2.LEFT)==Vector3(0.,0.,1.),"No bank restriction in open water")
	bank.queue_free()
	body.queue_free()
	emitter.queue_free()
	await process_frame
	quit(int(failures>0))
