extends SceneTree
## Validate the two sealed lines independently of timetable and render rate.
## The wheel tread, carrier shoe and near/far windows share one metre datum.
const Traffic=preload("res://scripts/vesper/transit.gd")
const Models=Traffic.Rail.Stock
const F=Models.F
const Wires=Models.Wires
const Rail=Traffic.Meridian
var errors:={}
var checks:=0

func verify(ok:bool,reason:String):
	checks+=1
	if ok:return
	if not errors.has(reason):printerr(reason)
	errors[reason]=errors.get(reason,0)+1

func examine(mesh:Mesh,high:bool,near:bool,driving:bool):
	var glazed:=near and not driving
	verify(mesh.get_surface_count()==(2 if glazed else 1),"one shell and one close glass pass")
	var data:=mesh.surface_get_arrays(0)
	var xyz:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var paint:PackedByteArray=data[Mesh.ARRAY_CUSTOM0]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var windows:=[0,0]
	var seats:=[0,0]
	var lights:=0
	var lenses:=0
	var tread:={}
	var rail:=(.296-1.29)/1.16 if high else 12.4065-13.56
	var gauge:=1.18/1.16 if high else 1.071/1.09
	for i in xyz.size():
		var p:=xyz[i]
		verify(p.is_finite() and normals[i].is_finite(),"non-finite vertex or normal")
		verify(p.y>rail-.002,"body below railhead")
		if near and not driving and absf(p.y-rail)<.002 and absf(absf(p.z)-gauge)<.099:
			tread[Vector2i(roundi(p.x*100.),signi(roundi(p.z)))]=true
		var kind:=roundi(paint[4*i+3]*F.KINDS/255.)
		if kind==F.WINDOWS:windows[int(p.z>0.)]+=1
		if kind==F.TINT:lenses+=1
		if kind==Models.Saloon.FABRIC:
			seats[int(p.z>0.)]+=1
			verify(absf(absf(p.x)-3.66)>1.03 and absf(p.z)>.64 and absf(p.z)<1.37,"seat blocks a door or aisle")
		if kind==Models.Saloon.DIFFUSER:lights+=1
	if glazed:
		verify(windows==[0,0],"opaque pane covers the interior")
		verify(seats[0]>0 and seats[0]==seats[1] and lights>0,"missing seats or cabin lights")
		verify(mesh.surface_get_material(0)==Models.material(),"missing opaque finish")
		verify(mesh.surface_get_material(1)==Models.Saloon.glazing(),"missing glass finish")
		data=mesh.surface_get_arrays(1)
		xyz=data[Mesh.ARRAY_VERTEX]
		normals=data[Mesh.ARRAY_NORMAL]
		paint=data[Mesh.ARRAY_CUSTOM0]
		indices=data[Mesh.ARRAY_INDEX]
		for i in xyz.size():
			verify(xyz[i].is_finite() and normals[i].is_finite(),"invalid glazing geometry")
			verify(roundi(paint[4*i+3]*F.KINDS/255.)==F.WINDOWS,"opaque geometry in glass pass")
			windows[int(xyz[i].z>0.)]+=1
	if driving:
		verify(lenses>0,"driving cab without reversible optics")
	else:
		var count:=11*(16 if near else 4)
		verify(windows==[count,count],"opposite doors or bay count differ")
		if near:verify(tread.size()==8,"all eight treads must meet the railhead")
		if high:
			var contact:=mesh.get_aabb().end.y*1.16+1.29+Wires.WIRE
			verify(absf(contact-Wires.CONTACT)<.003,"collector misses conductor")
	for j in range(0,indices.size(),3):
		var a:=indices[j]
		if roundi(paint[4*a+3]*F.KINDS/255.)!=F.WINDOWS:continue
		var n:Vector3=(xyz[indices[j+2]]-xyz[a]).cross(xyz[indices[j+1]]-xyz[a])
		verify(n.dot(normals[a])>0.,"inverted window pane")
	print("high=",high," near=",near," cab=",driving," triangles=",mesh.surface_get_array_index_len(0)/3," rail contacts=",tread.size())

func timetable(transit:Traffic):
	# Pass through both LOD boundaries during a full headway, then rebase
	# without changing the observation point in world coordinates.
	var line:=Rail.new()
	var bounds:=BoxMesh.new()
	line.prepare(transit._group,bounds,bounds,ShaderMaterial.new(),bounds,bounds)
	var route:=Rail.line(1)
	var station:=route.chain[Rail.L+1]+128.
	var observer:=Rail.pose(route,station,Rail.GAUGE).origin+Vector3(0.,1.29,Rail.B)
	var sizes:={}
	for i in 80:
		var seconds:=Rail.HEADWAY*i/(80.*16.8)
		var previous:=Vector4i.ZERO
		for shift:Vector3 in [Vector3.ZERO,Vector3(192.,0.,192.)]:
			line.update(observer,shift,seconds)
			var counts:=Vector4i(line.cars.visible_instance_count,line.close_cars.visible_instance_count,
					line.caps.visible_instance_count,line.close_caps.visible_instance_count)
			verify((counts.x+counts.y)*2==(counts.z+counts.w)*Rail.COUNT,"orphaned cab or coach")
			verify(counts.x>0 and counts.z>0,"missing distant train")
			if shift!=Vector3.ZERO:verify(counts==previous,"origin jump affected train batches")
			previous=counts
			sizes[counts.y]=true
	verify(sizes.size()>2,"near/far transition not exercised")

func _initialize():
	var transit:=Traffic.new()
	for high in [false,true]:
		for near in [false,true]:
			var coach:=Models.coach(Traffic.COACH,high) if near else transit._saloon(high)
			examine(coach,high,near,false)
			examine(Models.cab(high,not near),high,near,true)
	timetable(transit)
	transit.free()
	print(checks," rolling-stock checks ",errors)
	quit(0 if errors.is_empty() else 1)
