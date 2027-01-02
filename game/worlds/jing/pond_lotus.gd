extends RefCounted
## Shared local coordinates for the water, floating leaves and emergent stems.
## Reserve the middle of the canal for the bridge and moored boats.
const Forge=preload("res://scripts/relay_forge.gd")
const Y:=Vector3.UP
const GOLDEN:=2.3999632297
const POOLS:=[Vector2(-4.28,-6.34),Vector2(-3.89,-3.93),Vector2(-2.28,7.28),
	Vector2(.53,8.15),Vector2(4.24,3.97),Vector2(3.6,2.48),Vector2(3.37,-7.22),
	Vector2(-4.36,1.39)]
const BANK:=[Vector2(8.34,-5.89),Vector2(18.69,5.78),Vector2(27.17,-6.08),
	Vector2(35.78,-5.98),Vector2(45.41,5.87),Vector2(52.77,5.62),Vector2(71.17,-5.61)]
const STEM:=0
const PAD:=1
const PETAL:=2
const POLLEN:=3
var f:=Forge.new()
var level:float
var detail:int
var rng:=RandomNumberGenerator.new()

static func append(mesh:ArrayMesh,canal:bool,lod:int) -> void:
	if lod>2:return
	var builder=new()
	builder.level=.303 if canal else .311
	builder.detail=lod
	if canal:
		for s:float in [-1.,1.]:
			for i in BANK.size():builder._clump(s*BANK[i],i+(22 if s>0. else 1))
	else:
		for i in POOLS.size():builder._clump(POOLS[i],i)
	var slot:=mesh.get_surface_count()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,builder.f._arrays(),[],{},Forge.FORM)
	mesh.surface_set_material(slot,_finish(builder.level))
	mesh.surface_set_name(slot,"Lotus")

static func _finish(y:float)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("pond_lotus.gdshader")
	mat.set_shader_parameter("waterline",y)
	return mat

## One multi-mesh page at the wharf. Both flower heads share the river's
## elevation grid. Unlike the garden basins, the page has no distance tiers
## of its own, so generate the simplification chain once on its shared mesh.
static func wharf()->ArrayMesh:
	var builder=new()
	builder.level=0.
	builder.detail=0
	builder._clump(Vector2(-.69,.23),0)
	builder._clump(Vector2(.94,-.61),5)
	var mesh:ArrayMesh=builder.f.mesh()
	mesh.surface_set_material(0,_finish(0.))
	mesh.surface_set_name(0,"WharfLotus")
	mesh.custom_aabb=AABB(Vector3(-2.5,-9.2,-2.5),Vector3(5.,10.15,5.))
	return mesh

func _clump(centre:Vector2,id:int):
	rng.seed=96821+id*251
	var phi:=rng.randf()*TAU
	var base:=Vector3(centre.x,level,centre.y)
	var count:=rng.randi_range(5,8)
	for j in count:
		var a:=phi+GOLDEN*j
		var d:=Vector3(sin(a),0.,cos(a))
		var p:=base+d*sqrt(.161+.087*j)
		var raised:=j==0 or (j==3 and id%3==1)
		var span:=rng.randf_range(.205,.342)
		var lift:=rng.randf_range(.162,.325) if raised else rng.randf_range(.008,.014)
		var phase:=rng.randf()
		if detail==2 and j>=4:continue
		var root:=p-d*.094
		root.y=-.68 if level==0. else .08
		var tip:=p+Y*lift
		if detail==0 or raised:
			_stem(root,tip,phase,.008)
		_pad(tip,span,a,phase,raised)
	if id%4!=3 and detail<2:
		var bud:=id%4==1
		var head:=base+Y*(.39+.12*sin(id*1.76+.56))
		var root:=base+Vector3(-.04,-.68 if level==0. else .08-level,.049)
		_stem(root,head,.28,.009)
		_bloom(head,phi,bud)

func _stem(root:Vector3,tip:Vector3,phase:float,r:float):
	f.paint(Color("657038"),.62,0.,0.,STEM)
	f.pivot=Vector2(phase,0.)
	if detail==0 and tip.y>level+.086:
		# Bow under the emerging bud. Give the petiole room to bend in
		# the wind without sliding its bottom ring across the gravel.
		var mid:=root.lerp(tip,.598)
		var offset:=Vector3(sin(phase*TAU),0.,cos(phase*TAU))*.022
		var bow:=mid+offset
		f.rod(root,bow+Y*.001,r,r*.87,7,false)
		f.rod(bow-Y*.001,tip,r*.87,r*.72,7,false)
	else:
		f.rod(root,tip,r,r*.72,6 if detail==0 else 4,false)
	f.pivot=Vector2.INF

func _pad(tip:Vector3,r:float,a:float,phase:float,raised:bool):
	var n:int=[40,18,9][detail]
	var rings:int=[3,2,1][detail]
	var start:=f._pos.size()
	var col:=Color("2c6050").lerp(Color("92a645"),.23+.63*phase)
	f.paint(col,.45,0.,0.,PAD)
	var tag:=Vector2(phase,float(raised))
	var axis:=Vector3(cos(a+.14),0.,-sin(a+.14))
	var tilt:=axis*.23 if raised else Vector3(sin(a),0.,cos(a))*.009
	f._v(tip,(Y-tilt).normalized(),Vector2.ZERO,tag)
	for j in n:
		var angle:=TAU*j/n
		var dir:=Vector3(sin(a+angle),0.,cos(a+angle))
		var uv:=Vector2(cos(angle),sin(angle))
		var radius:=r*(.964+.036*sin(angle*3.+a)+.027*cos(angle*7.)+.013*sin(angle*13.+a))
		var fold:=sin(4.*angle+a)+.47*sin(9.*angle)+.19*cos(17.*angle+a)
		var slope_a:=4.*cos(4.*angle+a)+4.23*cos(9.*angle)-3.23*sin(17.*angle+a)
		var height:=.017+.028*fold if raised else .007+.011*fold
		var tangent:=Vector3(dir.z,0.,-dir.x)
		var crease:=slope_a*(.028 if raised else .011)
		var slope:=tilt.dot(dir)
		for k in rings:
			var q:=1. if k==rings-1 else (.54 if k==0 else .864)
			var curl:=pow(q,4.)
			var p:=tip+dir*(q*radius)+Y*(height*curl+q*radius*slope)
			var normal:=(Y-tilt-(dir*4.*height+tangent*crease)*(q*q*q/radius)).normalized()
			f._v(p,normal,q*uv,tag)
		var l:=start+1+j*rings
		var h:=start+1+((j+1)%n)*rings
		f._idx.append_array(PackedInt32Array([start,h,l]))
		for k in rings-1:
			f._idx.append_array(PackedInt32Array([l+k,h+k,l+k+1,h+k,h+k+1,l+k+1]))

func _bloom(head:Vector3,a:float,bud:bool):
	var count:=(9 if bud else 21) if detail==0 else (6 if bud else 10)
	var steps:=6 if detail==0 else 3
	var cols:=4 if detail==0 else 2
	for j in count:
		var t:=float(j)/count
		var b:=Basis(Y,a+j*GOLDEN)
		var spread:=.018-.026*t if bud else .138-.103*t
		var high:=(.134+.022*t if bud else .046+.109*t)+.007*sin(a+3.7*j)
		var width:=.026 if bud else .053-.023*t
		var col:=Color("f5a8bf").lerp(Color("fff0db"),.39+.38*sin(j*4.13+a))
		f.paint(col,.54,0.,0.,PETAL)
		var k:=f._pos.size()
		for v in steps+1:
			var q:=float(v)/steps
			var arc:=sin(PI*q)
			var span:=width*(.038+pow(maxf(arc,0.),.69))
			for u in cols+1:
				var s:=float(u)*2./cols-1.
				var p:=b.y*(q*high+s*s*span*.24)+b.z*(.008+q*spread+arc*.027-s*s*span*.37)+b.x*(s*span)
				var n:=(b.z*(high+.03)-b.y*(spread+cos(q*PI)*.08)+b.x*(s*.69*high)).normalized()
				f._v(head+p,n,Vector2(s,q),Vector2(.28,0.))
				if u<cols and v<steps:
					var i:=k+u+v*(cols+1)
					f._idx.append_array(PackedInt32Array([i,i+cols+1,i+1,i+1,i+cols+1,i+cols+2]))
	f.pivot=Vector2(.28,0.)
	f.paint(Color("879449"),.63,0.,0.,STEM)
	f.turned(head,[Vector2(.006,-.015),Vector2(.012,-.004),Vector2(.018,.003),
		Vector2(.015,.009)],11 if detail==0 else 6)
	if not bud:_heart(head,a)
	f.pivot=Vector2.INF

func _heart(head:Vector3,a:float):
	f.paint(Color("e3b83b"),.59,0.,0.,POLLEN)
	f.rod(head,head+Y*.069,.008,.021,14 if detail==0 else 6)
	if detail>0:return
	# The central receptacle widens towards the seed pits. Separate filaments
	# and anthers catch a warm fringe of light against the inner petals.
	for i in 21:
		var b:=Basis(Y,a+i*GOLDEN)
		var tip:=head+b.z*(.029+.005*cos(i*1.43))+Y*(.057+.009*sin(i*4.08))
		f.paint(Color("ffd563"),.65,0.,0.,POLLEN)
		f.rod(head+b.z*.011+Y*.021,tip,.0015,.0011,4,false)
		f.paint(Color("dc801d"),.62,0.,0.,POLLEN)
		f.rod(tip,tip+b.z*.003+Y*.008,.0025,.0012,4,false)
	for i in 10:
		var b:=Basis(Y,a+i*GOLDEN)
		var p:=head+Y*.069+b.z*(.0053*sqrt(i))
		f.paint(Color("8b6127"),.62,0.,0.,POLLEN)
		f.rod(p,p+Y*.002,.0028,.0012,5,false)
