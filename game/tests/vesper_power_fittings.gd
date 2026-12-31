extends SceneTree
## Run headless alongside vesper_street_power.gd. The feeder and the
## short-range fittings travel separately and need the same pole datum.
const Power=preload("res://scripts/vesper/street_power.gd")
const Gear=Power.Gear
var errors:=0

func _check(ok:bool,message:String):
	if ok:return
	if errors<12:printerr(message)
	errors+=1

func _fit(kind:int,spec:int)->int:
	var mesh:=Gear.detail(Power.HEIGHT,kind,spec)
	_check(mesh==Gear.detail(Power.HEIGHT,kind,spec),"Uncached pole detail")
	_check(mesh.get_surface_count()==1,"Split detail material")
	var arrays:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var index:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	for i in points.size():
		var p:=points[i]
		_check(normals[i].is_normalized() and p.is_finite(),"Invalid detail vertex")
		_check(absf(p.x)<1. and absf(p.z)<Power.SETBACK-8. and p.y>2.35 and p.y<Power.HEIGHT+.04,"Outside pole reserve")
		if p.y>4.28 and p.y<6.26:
			_check(Power.SETBACK-p.z>9.24,"Lamp service carrier struck")
	for k in range(0,index.size(),3):
		var a:=index[k]
		var b:=index[k+1]
		var c:=index[k+2]
		var face:=(points[b]-points[a]).cross(points[c]-points[a])
		_check(face.dot(normals[a]+normals[b]+normals[c])<1.e-8,"Reversed fitting polygon")
	return index.size()/3

func _wire(a:Vector3,b:Vector3,sag:float,wind:float,steps:int):
	var f:=Power.F.new()
	Power._wire(f,a,b,.027,sag,wind,steps)
	for i in steps+1:
		var t:=float(i)/steps
		var j:=6*i
		var centre:=Power._point(a,b,sag,wind,t)
		var tangent:=Power._axis(a,b,sag,wind,t)
		_check(f._pos[j].distance_to(f._pos[j+5])<.00001,"Open jacket seam")
		if i==0:_check(centre.is_equal_approx(a),"Start terminal shifted")
		if i==steps:_check(centre.is_equal_approx(b),"End terminal shifted")
		if i==steps/2:_check(absf(centre.y-(a.y+b.y)*.5+sag)<.00002,"Wrong centre sag")
		for k in 5:
			var radial:Vector3=f._pos[j+k]-centre
			_check(absf(radial.length()-.027)<.00002 and absf(radial.dot(tangent))<.00002,"Misaligned clip")
			_check(f._uv[j+k].x<f._uv[j+k+1].x,"Reversed sheath UV")

func _installation():
	var palette:={"shell":StandardMaterial3D.new(),"glow":StandardMaterial3D.new(),"cube":BoxMesh.new(),"shapes":{}}
	for district in Power.Plan.STOPS.size():
		var cell:Vector2i=Power.Plan.STOPS[district]
		var b:=Power.Batch.new(palette)
		Power.build(b,cell,district)
		var expected:={}
		for axis in 2:
			var kit:=Power._layout(cell,district,axis)
			if kit.x<0:continue
			var frame:=Transform3D(Power.AXES[axis],Power.ORIGIN[axis])
			var stations:Array=Power.BAYS[kit.y]
			for i in stations.size():
				var seat:=frame*Transform3D(Basis.IDENTITY,Power.X*float(stations[i]))
				expected[seat]=Gear.detail(Power.HEIGHT,kit.x,(i+2*kit.y)%7)
		for item in b.root.get_children():
			if not item is MeshInstance3D or item.visibility_range_end>40.:continue
			_check(expected.get(item.transform)==item.mesh,"Fittings misaligned with parent pole")
			_check(item.material_override==Gear.material(),"Fittings use a second material")
			_check(item.visibility_range_end>16. and item.visibility_range_end<=32.,"Near fittings outside visibility budget")
			expected.erase(item.transform)
		_check(expected.is_empty(),"Missing fittings in arrival district")
		b.root.free()

func _initialize():
	var start:=Time.get_ticks_usec()
	for kind in 4:
		var counts:=PackedInt32Array()
		for spec in 7:counts.append(_fit(kind,spec))
		print("Local fittings ",kind," triangles ",counts)
	_check(Gear._details.size()==28,"Visible-detail variant count")
	print("28 fitting meshes including vertex checks ",(Time.get_ticks_usec()-start)/1000.," ms")
	_installation()
	_wire(Vector3(57.5,8.47,-.65),Vector3(86.,8.47,-.65),1.42,.093,18)
	_wire(Vector3(57.5,12.05,-.92),Vector3(65.,9.,-4.055),3.11,.044,18)
	_wire(Vector3(0.,7.92,-4.66),Vector3(2.4,7.92,4.66),2.31,.221,18)
	print("Fittings and catenary ",errors," errors")
	quit(1 if errors else 0)
