extends SceneTree
## Compare paint-to-concrete distance on the rendered bridge AND its collider.
## This uses the route datum of each vehicle, not the deck bounding box.
const Stack=preload("res://scripts/vesper/motor_stack.gd")
const Express=preload("res://scripts/vesper/motor_express.gd")
const T=Stack.Trunk
const Link=Stack.Link
const Plan=Stack.Plan
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const Y:=Vector3.UP
const EDGE:=T.LINE_OFFSET+T.LINE_HALF
var stage:Node3D
var space:PhysicsDirectSpaceState3D
var checks:=0
var failures:={}
var widths:={}
var worst_floor:=.0

func _initialize():
	call_deferred("_run")

func check(ok:bool,msg:String,p:Vector3):
	if ok:return
	if failures.get(msg,0)<2:printerr(msg," ",p)
	failures[msg]=failures.get(msg,0)+1

func _deck(key:Vector3i):
	if stage:stage.free()
	stage=Node3D.new()
	if key.x<5:Stack._bake(key)
	elif key.x==8:Stack._coast(key)
	else:Stack._trunk(key)
	for mask in [1,2]:
		var shape:ConcavePolygonShape3D=Stack._shapes[key] if mask==1 else Stack._decks[key].create_trimesh_shape()
		shape.backface_collision=true
		var body:=StaticBody3D.new()
		body.collision_layer=mask
		body.shape_owner_add_shape(body.create_shape_owner(body),shape)
		stage.add_child(body)
	root.add_child(stage)
	await physics_frame
	await physics_frame
	space=stage.get_world_3d().direct_space_state

func _sample(label:String,p:Vector3,right:Vector3,target:float,drop:=0.):
	var widths_here:=[.0,.0]
	for mask in [1,2]:
		# Stay above the high side even when the outer gutter is lower.
		var q:=p+Y*.084
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(q,q+right*6.2,mask))
		check(not hit.is_empty(),label+" missing barrier",p)
		if hit.is_empty():return
		var w:=q.distance_to(hit.position)-EDGE
		widths_here[mask-1]=w
		check(absf(w-target)<.033,label+" unexpected shoulder",p)
		check(w>.48,label+" narrow",p)
		if mask==2:
			var span:Vector2=widths.get(label,Vector2(INF,-INF))
			widths[label]=Vector2(minf(span.x,w),maxf(span.y,w))
		for fraction:float in [.07,.91]:
			var at:=p+right*(EDGE+target*fraction)
			var floor_hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Y*.16,at-Y*.20,mask))
			check(not floor_hit.is_empty(),label+" missing road",at)
			if floor_hit.is_empty():continue
			var slope:=drop/(target+.331)
			var error:=absf(floor_hit.position.y-at.y+target*fraction*slope)
			worst_floor=maxf(worst_floor,error)
			check(error<.012,label+" crossfall",at)
		checks+=1
	check(absf(widths_here[0]-widths_here[1])<.015,label+" collider alignment",p)

# Probe a chord away from shared triangle edges, which a ray can miss
# by a few floating point units in either direction.
func _chord(label:String,path,i:int,s:float,width:float):
	var p:Vector3=path.points[i].lerp(path.points[i+1],.5)
	var n:Vector3=(path.rights[i]+path.rights[i+1]).normalized()
	_sample(label,p,n*s,width)

func _run():
	for ns in [true,false]:
		var side:=X if ns else Z
		var along:=Z if ns else X
		var name:="north" if ns else "east"
		for bay in ([false,true] if ns else [false]):
			await _deck(Vector3i(5 if ns else 6,40000 if bay else 0,0))
			for s:float in [-1.,1.]:
				for j in range(1,192):
					var p:=along*j+Y*(T.HIGH if ns else T.LOW)
					var x:=side*s
					_sample(name+" median",p+x*T.offset(9 if ns else 5),-x,.50)
					var extra:=T.bay_width(j) if bay else .0
					var drop:=extra*.02*(T.BAY_EXTRA+T.N_WIDTH-T.offset(11)-EDGE)/T.BAY_EXTRA
					var outer:=p+x*T.offset(11 if ns else 6)
					_sample("bay" if bay else name+" outside",outer,x,(.784 if ns else .694)+extra,drop)
		await _deck(Vector3i(0 if ns else 1,-1,0))
		for s:float in [-1.,1.]:
			for j in range(1,192,2):
				var p:=along*j+Y*(Link.HIGH if ns else Link.LOW)
				_sample("distributor",p+side*s*Link.DRIVE,side*s,.524)
	for d in range(15,21):
		await _deck(Vector3i(7,d,0))
		var path:T=T.path(d)
		print("Ramp ",d," guard openings ",path.throat(true)," / ",path.throat(false))
		for i in range(1,path.arc.size()-1):
			if minf(path.arc[i],path.length-path.arc[i])<18.:continue
			for s:float in [-1.,1.]:
				if s<0. and maxf(path.inside(i-1),path.inside(i+1))> -T.LIP+.001:continue
				_chord("upper ramps",path,i,s,.504)
	for style in 5:
		await _deck(Vector3i(2,style,0))
		var link:Link=Link.path(style)
		for i in range(1,link.arc.size()-1):
			if style>=3 and link.points[i].z>105.:continue
			if maxf(link.inside(i-1),link.inside(i+1))> -Link.LIP+.001:continue
			for s:float in [-1.,1.]:_chord("local ramps",link,i,s,.524)
	var bays:=0
	for x in range(-Plan.LIMIT,Plan.LIMIT):
		if not Plan.express_x(x):continue
		for z in range(-Plan.LIMIT,Plan.LIMIT):
			var c:=Vector2i(x,z)
			if not Plan.refuge(c):continue
			bays+=1
			check(not Plan.exchange(c) and Plan.flyover(c)<0,"bay at junction",Plan.offset(c))
	stage.free()
	print("Bay spans ",bays," width ranges m ",widths)
	print("Shoulder checks ",checks," worst grade deviation m ",worst_floor," failures ",failures)
	quit(int(not failures.is_empty() or bays==0 or checks<5000))
