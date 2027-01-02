extends SceneTree
## Full production meshes. Distances and contact positions are in metres.
const Bodies=preload("res://scripts/vesper/motor_body.gd")
const Impact=preload("res://scripts/vesper/motor_impact.gd")
var failures:=0
var models:=Bodies.new()

func check(ok:bool,note:String):
	if not ok:
		push_error(note)
		failures+=1

func inspect(kind:int,geo:ArrayMesh,far:bool,pass_glass:bool)->int:
	var data:=geo.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var code:PackedByteArray=data[Mesh.ARRAY_CUSTOM0]
	var pivots:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var attributes:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var axles:=Bodies.running_gear(kind)
	var errors:=0
	var missing:=0
	var feet:Dictionary={}
	var lamps:=0
	var covers:=0
	var pools:=Vector2i.ZERO
	for j in points.size():
		var v:=points[j]
		if not v.is_finite() or not normals[j].is_finite():errors+=1
		var material:=roundi(code[j*4+3]*32./255.)
		if pass_glass and material==24:
			covers+=1
			if not pivots[j].is_finite() or pivots[j].clamp(Vector2.ZERO,Vector2.ONE)!=pivots[j]:errors+=1
		if pass_glass and material==13:
			var mounts:Vector4=Bodies.LAMPS[kind]
			var target:=Vector2(mounts.x,mounts.y) if v.z<0. else Vector2(mounts.z,mounts.w)
			var actual:=Vector2(attributes[j].r,attributes[j].g*2.)
			if actual.distance_to(target)>.01:errors+=1
			pools[0 if v.z<0. else 1]+=1
		if material==9:
			if absf(pivots[j].x-axles.z)>.001: errors+=1
			if minf(absf(pivots[j].y-axles.x),absf(pivots[j].y-axles.y))>.001:errors+=1
			if v.y<.002:feet[Vector2(signf(v.x),signf(v.z))]=true
		if code[j*4+2]>.0:lamps+=1
	for j in range(0,indices.size(),3):
		var v:=points[indices[j]]
		var e:=points[indices[j+1]]-v
		if e.cross(points[indices[j+2]]-v).length_squared()<1e-18:missing+=1
	var label:=str(Bodies.NAMES[kind]," ",far," ",pass_glass)
	check(errors==0,label+" invalid vertex or axle "+str(errors))
	check(missing==0,label+" degenerate triangles "+str(missing))
	if pass_glass:
		check(covers>0 and pools==Vector2i(4,4),label+" lens covers and road returns")
	else:
		check(feet.size()==4 and lamps>0,label+" contact and optics")
		var box:=geo.get_aabb()
		var bounds:=Bodies.size(kind)
		var limits:=Vector3(bounds.x*.5,bounds.y,bounds.z*.5)
		var extent:=box.position.abs().max(box.end.abs())
		check(box.position.y>-.02 and extent.x<limits.x+.028 and extent.y<limits.y+.04 and extent.z<limits.z+.068,label+" body "+str(box)+" rated "+str(bounds))
	return indices.size()/3

func _initialize():
	for atlas:Texture2D in [preload("res://assets/vesper/motor_market.webp"),preload("res://assets/vesper/motor_upper.webp")]:
		check(atlas.get_width()*2==atlas.get_height()*3 and atlas.get_image().has_mipmaps(),atlas.resource_path+" six faces and mip chain")
	check(Bodies.NAMES.size()==Impact.MASS.size(),"collision catalogue")
	check(Bodies.LAMPS.size()==Bodies.NAMES.size(),"lamp sockets")
	for k in Bodies.NAMES.size():
		var close:=models.build(k,0)
		var far:=models.build(k,0,true)
		var body:=inspect(k,close[0],false,false)
		var glass:=inspect(k,close[1],false,true)
		var traffic:=inspect(k,far[0],true,false)
		print(Bodies.NAMES[k]," triangles ",body," glass ",glass," distant ",traffic)
		check(traffic<(body+glass)/4,"LOD complexity")
		check(models.build(k,5)[0]==close[0],"shared paint geometry")
		check(Bodies.LIVERIES[k].size()==6,"colour table")
	print("FLEET GEOMETRY ",failures," failures")
	quit(int(failures>0))
