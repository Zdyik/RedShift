extends "res://scripts/relay_forge.gd"
## One hanging box, including the saddle irons. The local origin is the
## centre of a balcony post in plan. Only the shoots move with the wind.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const STRAP:=Vector2(0.,0.)
const CROCK:=Vector2(1.,0.)
const EARTH:=Vector2(2.,0.)
const STEM:=Vector2(3.,0.)
const LEAF:=4.
var middle:=PackedInt32Array()
var far:=PackedInt32Array()
var rng:=RandomNumberGenerator.new()

static func install(palette:Dictionary)->void:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("gallery_planter.gdshader")
	mat.set_shader_parameter("leaves",preload("nature/meadow/weed_plant_02_diff_1k.jpg"))
	mat.set_shader_parameter("scale",palette.surface.get_shader_parameter("flaking"))
	mat.set_shader_parameter("grain",palette.facade.get_shader_parameter("grime"))
	palette.gallery_plants=mat
	palette.meshes.trailing_box=new().assemble()

func _saddles()->void:
	pivot=CROCK
	var at_soil:=Vector3(0.,1.486,-.221)
	box(at_soil-Y*.126,Vector3(.832,.224,.239))
	pivot=EARTH
	box(at_soil-Y*.009,Vector3(.857,.023,.244))
	far.append_array(_idx)
	pivot=CROCK
	for s:float in [-1.,1.]:
		box(at_soil+Z*s*.129,Vector3(.881,.046,.026))
		box(at_soil+X*s*.429,Vector3(.023,.046,.245))
	middle.append_array(_idx)
	pivot=STRAP
	for s:float in [-1.,1.]:
		var q:=X*.295*s
		var start:=_idx.size()
		box(q+Vector3(0.,1.45,-.076),Vector3(.041,.437,.029))
		box(q+Vector3(0.,1.234,-.222),Vector3(.044,.032,.323))
		box(q+Vector3(0.,1.311,-.373),Vector3(.041,.161,.022))
		box(q+Vector3(0.,1.673,-.009),Vector3(.043,.022,.148))
		box(q+Vector3(0.,1.629,.06),Vector3(.041,.098,.021))
		middle.append_array(_idx.slice(start))
		rod(q+Y*1.633+Z*.062,q+Y*1.633+Z*.079,.013,.009,6)
		rod(q+Y*1.368-Z*.369,q+Y*1.368-Z*.392,.015,.011,6)
		rod(q+Y*1.169-Z*.085,q+Y*1.234-Z*.24,.017,.014,5,false)
		box(q+Y*1.205-Z*.077,Vector3(.058,.106,.029))
	pivot=CROCK
	for h:float in [1.288,1.449]:
		bevel(Vector3(0.,h,-.221),Vector3(.853,.019,.249),Basis.IDENTITY,.005)

# Sample inside three photographed blades on the dock atlas. Each curved
# blade has its own silhouette, drooping tip and twist about the midrib.
# The coarse levels reuse just the widest pair and the two endpoints.
func _blade(root:Vector3,direction:Vector3,size:float,turn:float,keep:bool)->void:
	var u:=direction.normalized()
	var v:=Z.cross(u).normalized().rotated(u,turn)
	var n:=u.cross(v)
	var k:=_pos.size()
	var dry:=rng.randf()<.093
	pivot=Vector2(LEAF,rng.randf())
	var bend:=rng.randf_range(.11,.31)
	var width:=rng.randf_range(.77,1.13)
	# Preserve a raised vein and two lobes across the transition to the tip.
	for sample:Vector2 in [Vector2(0.,0.),Vector2(.087,-.215),Vector2(.073,.207),
			Vector2(.27,-.356),Vector2(.268,0.),Vector2(.243,.365),
			Vector2(.53,-.305),Vector2(.54,0.),Vector2(.52,.326),
			Vector2(.773,-.191),Vector2(.749,.219),Vector2(1.,0.)]:
		var t:=sample.x
		var w:=sample.y
		var twist:=turn*(t-.48)*.67
		var path:=u*t+v*(w*width+.044*sin(PI*t+turn)*t)-n*(absf(w)*.29+bend*t*t-twist*w)
		var normal:=(n+v*(w*1.13-twist)+u*(2.*t*bend)).normalized()
		var photo:=Vector2(642.-426.*t,640.+49.*t+321.*w)
		if dry:photo=Vector2(131.+207.*w,176.+373.*t)
		elif pivot.y<.39:photo=Vector2(889.-474.*t,894.+45.*t+237.*w)
		_v(root+path*size,normal,photo/1024.,pivot)
	_idx.append_array([k,k+2,k+1,k+1,k+2,k+4,k+1,k+4,k+3,k+2,k+5,k+4,
		k+3,k+4,k+7,k+3,k+7,k+6,k+4,k+5,k+8,k+4,k+8,k+7,
		k+6,k+7,k+9,k+7,k+10,k+9,k+7,k+8,k+10,k+9,k+10,k+11])
	var simple:=PackedInt32Array([k,k+5,k+3,k+3,k+5,k+11])
	middle.append_array(simple)
	if keep:far.append_array(simple)

func _stem(a:Vector3,b:Vector3,r:float)->void:
	var start:=_idx.size()
	pivot=STEM
	rod(a,b,r,.92*r,3,false)
	middle.append_array(_idx.slice(start))

func _spray(root:Vector3,reach:Vector3)->void:
	var p:=root
	var phase:=rng.randf()*TAU
	for i in 6:
		var t:=(i+1.)/6.
		var q:=root+reach*t+Y*.081*sin(t*PI)+X*.017*sin(phase+t*4.)
		_stem(p,q,.005-.002*t)
		var axis:=X.rotated(Y,phase+i*2.4)+Y*(.54-t*.78)
		_blade(q,axis,rng.randf_range(.101,.159),rng.randf_range(-1.25,1.25),true)
		p=q

func _runner(x:float,drop:float,phase:float)->void:
	var p:=Vector3(x,1.48,-.205)
	# Clear the palm rail and finial, then trail down the outside. Keep
	# the tip above the shop fascia even at full extension.
	var arc:=[Vector3(x,1.684,-.148),Vector3(x,1.802,-.056),
		Vector3(x+.027,1.818,.093),Vector3(x+.041,1.757,.162)]
	for q:Vector3 in arc:
		_stem(p,q,.006)
		_blade(q,Vector3(cos(phase),.63,sin(phase)),.148,phase,true)
		phase+=2.13
		p=q
	var count:=ceili(drop/.055)
	for i in count:
		var t:=(i+1.)/count
		var a:=phase+i*2.65+rng.randf_range(-.29,.29)
		var q:=Vector3(x+.082*sin(t*4.+phase)+.024*cos(phase+t*13.),
			1.757-drop*t,.184+.028*cos(phase+t*9.))
		_stem(p,q,.0056-.0033*t)
		var axis:=Vector3(cos(a),-.38-t*.8,sin(a)*.76)
		var size:=rng.randf_range(.102,.157)*(1.-.52*t*t)
		_blade(q,axis,size,sin(a)*.95,i%2==0)
		if rng.randf()<.35:
			_blade(q,Vector3(-axis.x,-.26,.51),size*.79,cos(a),true)
		p=q

func assemble()->ArrayMesh:
	rng.seed=116509
	_saddles()
	for i in 13:
		var root:=Vector3(rng.randf_range(-.38,.38),1.477,rng.randf_range(-.322,-.135))
		_spray(root,Vector3(root.x*.31,rng.randf_range(.18,.489),rng.randf_range(-.164,.054)))
	_runner(-.321,.449,3.17)
	_runner(-.198,1.29,1.87)
	_runner(-.115,.81,5.91)
	_runner(.163,.41,3.46)
	_runner(.272,.917,2.28)
	var arr:=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=_pos
	arr[Mesh.ARRAY_NORMAL]=_nor
	arr[Mesh.ARRAY_TEX_UV]=_uv
	arr[Mesh.ARRAY_TEX_UV2]=_uv2
	arr[Mesh.ARRAY_INDEX]=_idx
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{.023:middle,.078:far})
	return mesh
