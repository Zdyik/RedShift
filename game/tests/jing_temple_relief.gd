extends SceneTree
## The ramp's physical hull is intentionally continuous. Inspect the visible
## treads too, so a successful traversal cannot hide a floating or missing step.
const Bake=preload("res://tests/bake_peak_sects.gd")
const Order=preload("res://worlds/jing/peak_sites.gd")
const TOP:=39.4
const RUN:=59.2
const COUNT:=84
var faults:=0

func _check(ok:bool,label:String)->void:
	if ok:return
	if faults<12:printerr("FAIL ",label)
	faults+=1

func _inspect(index:int)->void:
	var mesh:ArrayMesh=load("res://worlds/jing/materials/sect%d.res"%index)
	var work:ArrayMesh=mesh.get_meta("stonework")
	var trim:ArrayMesh=mesh.get_meta("trim")
	var plants:PackedVector4Array=mesh.get_meta("shoots")
	var facades:=work.surface_get_arrays(0)
	var vertices:PackedVector3Array=facades[Mesh.ARRAY_VERTEX]
	var normal:PackedVector3Array=facades[Mesh.ARRAY_NORMAL]
	var tags:PackedByteArray=facades[Mesh.ARRAY_CUSTOM0]
	var widest:=PackedFloat32Array()
	var narrowest:=PackedFloat32Array()
	var left:=PackedFloat32Array()
	var right:=PackedFloat32Array()
	for bag:PackedFloat32Array in [widest,narrowest,left,right]:bag.resize(COUNT)
	narrowest.fill(INF)
	var panels:=0
	var wall:=0
	var gap:=0
	var kind:=Bake.CUT if index==0 else Bake.DECK
	for i in vertices.size():
		var v:=vertices[i]
		var mat:=roundi(tags[i*4+3]*32./255.)
		if mat==Bake.PANEL:panels+=1
		if mat==Bake.MASON:wall+=1
		if v.z<=TOP or v.z>=TOP+RUN or absf(v.x)>3.39:continue
		var dz:=(v.z-TOP)/RUN
		var height:=v.y+dz*15.
		if absf(v.x)<2.42 and .19<height and height<2.2:gap+=1
		if mat!=kind or normal[i].y<.93 or height<-.15 or height>.16:continue
		var j:=floori(dz*COUNT)
		var y:=v.y+15.*(j+.5)/COUNT
		narrowest[j]=minf(narrowest[j],y)
		widest[j]=maxf(widest[j],y)
		left[j]=minf(left[j],v.x)
		right[j]=maxf(right[j],v.x)
	for j in COUNT:
		_check(right[j]-left[j]>6.54,"stair width %d = %.2f"%[j,right[j]-left[j]])
		_check(narrowest[j]>=-.01 and widest[j]<.05 and narrowest[j]<widest[j],"tread datum %d, %.4f..%.4f"%[j,narrowest[j],widest[j]])
	_check(gap==0,"accessible headroom %d"%gap)
	_check(trim.surface_get_array_len(0)>0,"carvings and litter")
	_check(panels>0 and wall>0,"parapets and foundations")
	_check(plants.size()>0,"planted shelves")
	for p in plants:
		_check(p.w>0. and p.w<4.,"species size")
		_check(absf(p.x)>2.85 or p.z<TOP or p.z>TOP+RUN or p.y<-(p.z-TOP)/RUN*15.-1.,"roots through stairs")
	print(Order.NAMES[index]," 84 treads, ",plants.size()," plant sites, ",work.surface_get_array_index_len(0)/3," permanent triangles, ",trim.surface_get_array_index_len(0)/3," close triangles")

func _initialize()->void:
	for i in 3:_inspect(i)
	print("JING TEMPLE RELIEF ",faults," failures")
	quit(int(faults>0))
