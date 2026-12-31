extends SceneTree
## Run headless. Check the six arrivals and every reusable span prototype,
## including their geometry, walking clearances and opposite-side anchors.
const Power=preload("res://scripts/vesper/street_power.gd")
const Plan=Power.Plan
const Gear=Power.Gear
const Batch=Power.Batch
const Y:=Vector3.UP
var errors:=0
var triangles:=0

func _check(ok:bool,message:String):
	if not ok:
		if errors<10:printerr(message)
		errors+=1

func _mesh(mesh:ArrayMesh,across:bool,alley:=false):
	var arrays:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var high:=-INF
	var bottom:=INF
	for i in vertices.size():
		var p:=vertices[i]
		if p.z>Power.SETBACK-8.:bottom=minf(bottom,p.y)
		high=maxf(high,p.z)
		_check(p.is_finite() and normals[i].is_finite() and normals[i].length_squared()>.91,"Invalid cable vertex")
		if p.y<2.35:_check(absf(p.z)<.46 and not across,"Pedestrian clearance")
		if not across and not alley and p.y>4.28 and p.y<6.26:
			_check(Power.SETBACK-p.z>9.24,"Lamp service carrier enters pole")
		if alley:_check(p.y>4.7 and absf(p.z)<5.11,"Alley wiring outside mounting strip")
	for k in range(0,indices.size(),3):
		var a:=indices[k]
		var b:=indices[k+1]
		var c:=indices[k+2]
		var cross:=(vertices[b]-vertices[a]).cross(vertices[c]-vertices[a])
		_check(cross.dot(normals[a]+normals[b]+normals[c])<1.e-8,"Reversed wire polygon")
	if alley:
		_check(high>4.99,"Unseated alley bracket")
	elif across:
		_check(bottom>5.3,"Subscriber wire over carriageway")
		_check(high>=Power.SETBACK+Power.FRONT-.02,"Missing wall socket")
	else:_check(high<Power.SETBACK-8.,"Pole inside carriageway")
	triangles+=indices.size()/3

func _initialize():
	var palette:={"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}}
	var start:=Time.get_ticks_usec()
	var roads:=PackedInt32Array()
	for i in Plan.STOPS.size():
		var stop:Vector2i=Plan.STOPS[i]
		var b:=Batch.new(palette)
		Power.build(b,stop,i)
		_check(b.body!=null and b.body.get_shape_owners().size()>=4,"Landing has no pole run")
		_check(Power._layout(stop,i,0).x==Power.MAIN[i],"Unexpected arrival tier")
		b.root.free()
		var lines:=0
		for x in range(-10,11):
			for z in range(-10,11):
				var cell:=stop+Vector2i(x,z)
				if Plan.square(cell):continue
				for axis in 2:
					var kit:=Power._layout(cell,i,axis)
					if kit.x<0:continue
					if axis==0:_check(not Plan.express_x(cell.x),"Northbound bearing overlap")
					else:_check(not Plan.express_z(cell.y) and cell.y%4!=0,"Rail or bridge overlap")
					if kit.z:_check(not Plan.square(cell+Power.NEIGHBOUR[axis]),"Cross-street lead over plaza")
					lines+=Gear.COUNT[kit.x]
		roads.append(lines)
	_check(roads[5]>roads[2]*3 and roads[1]>roads[4]*3,"Old district density")
	print("Arrival kits and layout ",(Time.get_ticks_usec()-start)/1000.," ms. Running conductors by district ",roads)
	for k in 4:
		for i in 4:_mesh(Power._alley_kit(k,i),false,true)
		for variant in Power.BAYS.size():
			var clock:=Time.get_ticks_usec()
			var mesh:=Power._feeder(k,variant)
			var tails:=Power._subscribers(k,variant)
			print(k,"/",variant," triangles ",(mesh.surface_get_array_index_len(0)+tails.surface_get_array_index_len(0))/3,
				" build ms ",(Time.get_ticks_usec()-clock)/1000.)
			_mesh(mesh,false)
			_mesh(tails,true)
	print("Street power ",triangles," triangles. ",errors," errors")
	quit(1 if errors else 0)
