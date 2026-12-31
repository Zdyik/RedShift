extends MultiMeshInstance3D
## One near draw per block. The prototype keeps the exact local transform of
## each bay, including the reduced upper floor and the rotations of side walls.
const Forge = preload("res://scripts/relay_forge.gd")
const Stock = preload("window_stock.gd")
const Surface = preload("casements.gdshader")
const RANGE := 41.
static var _die: ArrayMesh
static var _finish: ShaderMaterial
static var _lamplight:=.0
var _windows: Array[Transform3D]=[]
var _address:=PackedColorArray()
var _last:=Vector3.INF
var _bounds:=AABB()

static func set_light(level:float) -> void:
	_lamplight=level
	if _finish:_finish.set_shader_parameter("lamplight",level)

static func submit(parent:Node3D,shell:Mesh,poses:Array) -> void:
	if not shell.has_meta(&"jing_windows"):return
	var batch=parent.get_node_or_null("Casements")
	if not batch:
		batch=new()
		batch.name="Casements"
		parent.add_child(batch)
	batch._record(shell.get_meta(&"jing_windows"),poses)

func _record(bays:Array,poses:Array) -> void:
	for pose:Transform3D in poses:
		for bay:Array in bays:
			var t:Transform3D=pose*bay[0]
			_bounds=AABB(t.origin,Vector3.ZERO) if _windows.is_empty() else _bounds.expand(t.origin)
			_windows.append(t)
			_address.append(bay[1])
	_last=Vector3.INF

# The blade stiles and muntins share a pivot on the jamb. Only the
# photographed open leaves swing out, leaving a clear line into the room.
static func _leaf(f:Forge,side:float,central:=false) -> void:
	var x:=side*(.119 if central else .357)
	var id:=side*(2. if central else 1.)
	f.pivot=Vector2(8.,id)
	for xx:float in [-.102,.102]:
		f.bevel(Vector3(x+xx,.492,.053),Vector3(.022,.882,.053),Basis.IDENTITY,.0035)
	for y:float in [.068,.201,.839,.917]:
		f.box(Vector3(x,y,.055),Vector3(.19,.029,.049))
	f.pivot=Vector2(9.,id)
	f.box(Vector3(x,.134,.052),Vector3(.188,.11,.022))
	f.box(Vector3(x,.878,.052),Vector3(.188,.055,.023))
	f.pivot=Vector2(10.,id)
	for sign_x:float in [-1.,1.]:
		f.box(Vector3(x+sign_x*.068,.52,.058),Vector3(.009,.61,.021))
		f.box(Vector3(x+sign_x*.042,.52,.058),Vector3(.009,.401,.021))
		for y:float in [.268,.771]:
			f.box(Vector3(x+sign_x*.041,y,.059),Vector3(.102,.01,.018))
		for y:float in [.324,.715]:
			f.box(Vector3(x+sign_x*.052,y,.058),Vector3(.033,.01,.018))
	for y:float in [.367,.672]:
		f.box(Vector3(x,y,.059),Vector3(.143,.011,.02))
	f.box(Vector3(x,.519,.058),Vector3(.008,.605,.018))
	# A raised octagonal tie at the central crossing of a closed light.
	f.pivot=Vector2(7.,id)
	for j in 8:
		var t:=TAU*j/8.
		var turn:=Basis(Vector3.BACK,t)
		f.box(Vector3(x,.52,.081)+turn.y*.059,Vector3(.052,.012,.02),turn)
	if central:return
	f.pivot=Vector2(11.,id)
	for y:float in [.154,.87]:
		f.box(Vector3(side*.477,y,.085),Vector3(.041,.052,.014))
		f.box(Vector3(side*.49,y,.096),Vector3(.012,.07,.017))

static func prototype() -> ArrayMesh:
	if _die:return _die
	var f:=Forge.new()
	# X and Y in fractions of the clear width and height. Z stays in
	# metres. The original sill, retained for distant houses, is 306 mm deep.
	f.pivot=Vector2(1.,0.)
	for side:float in [-1.,1.]:
		# Raised plaster cheeks with continuous atlas registration.
		f.box(Vector3(side*.587,.353,.025),Vector3(.126,1.567,.062))
		f.pivot=Vector2(2.,0.)
		f.bevel(Vector3(side*.498,.503,.108),Vector3(.052,1.036,.237),Basis.IDENTITY,.005)
		f.pivot=Vector2(3.,0.)
		f.bevel(Vector3(side*.472,.498,.138),Vector3(.018,.96,.062),Basis.IDENTITY,.003)
		f.pivot=Vector2(2.,0.)
		f.bevel(Vector3(side*.412,-.136,.104),Vector3(.057,.161,.242),Basis(Vector3.RIGHT,-.40),.009)
		f.pivot=Vector2(1.,0.)
	f.box(Vector3(0.,-.306,.031),Vector3(1.055,.406,.077))
	f.box(Vector3(0.,1.095,.037),Vector3(1.05,.112,.082))
	f.pivot=Vector2(2.,0.)
	f.board(Vector3(0.,.989,.122),Vector3(1.084,.074,.27),Basis.IDENTITY,.006,.61)
	f.bevel(Vector3(0.,-.067,.122),Vector3(1.094,.053,.307),Basis.IDENTITY,.006)
	f.pivot=Vector2(3.,0.)
	f.box(Vector3(0.,1.038,.136),Vector3(1.112,.022,.277))
	f.box(Vector3(0.,.944,.083),Vector3(.952,.017,.176))
	f.box(Vector3(0.,-.102,.129),Vector3(1.054,.022,.232))
	f.pivot=Vector2(4.,0.)
	f.board(Vector3(0.,.006,.202),Vector3(1.14,.076,.428),Basis.IDENTITY,.008)
	f.pivot=Vector2(5.,0.)
	f.box(Vector3(0.,-.046,.351),Vector3(1.121,.023,.063))
	# The recessed kick panel on the painted bays follows the existing
	# wood carving. A narrow bead catches grazing light along both edges.
	f.pivot=Vector2(6.,0.)
	for y:float in [-.42,-.148]:
		f.bevel(Vector3(0.,y,.084),Vector3(.955,.026,.054),Basis.IDENTITY,.004)
	for side:float in [-1.,1.]:
		f.box(Vector3(side*.462,-.281,.083),Vector3(.018,.265,.046))
		_leaf(f,side)
		_leaf(f,side,true)
		f.pivot=Vector2(6.,0.)
	# Divided lights over paper, kept clear of the sliding centre panels.
	f.pivot=Vector2(12.,0.)
	for i in 3:
		f.box(Vector3((i-1)*.249,.495,.031),Vector3(.017,.905,.063))
	# The low stepped lattice of the green bays projects in front of
	# the curtain and rests on the sill, with open spaces between stiles.
	f.pivot=Vector2(13.,0.)
	for y:float in [.103,.183]:
		f.bevel(Vector3(0.,y,.118),Vector3(.954,.017,.037),Basis.IDENTITY,.003)
	for i in 11:
		var x:=(i-5)*.091
		var h:=.209 if i%3!=2 else .144
		f.bevel(Vector3(x,.041+h*.5,.121),Vector3(.012,h,.043),Basis.IDENTITY,.0024)
		if i%3==0:
			f.bevel(Vector3(x+.0455,.246,.121),Vector3(.104,.017,.041),Basis.IDENTITY,.003)
	Stock.build(f)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=f._pos
	a[Mesh.ARRAY_NORMAL]=f._nor
	a[Mesh.ARRAY_COLOR]=f._col
	a[Mesh.ARRAY_TEX_UV]=f._uv
	a[Mesh.ARRAY_TEX_UV2]=f._uv2
	a[Mesh.ARRAY_INDEX]=f._idx
	_die=ArrayMesh.new()
	_die.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	_die.custom_aabb=AABB(Vector3(-2.5,-1.5,-.03),Vector3(5.,4.75,1.12))
	return _die

func _start() -> void:
	if not _finish:
		_finish=ShaderMaterial.new()
		_finish.shader=Surface
		_finish.set_shader_parameter("lamplight",_lamplight)
		_finish.set_shader_parameter("faces",preload("res://assets/town_facades/jing_fronts.png"))
		_finish.set_shader_parameter("wood",preload("materials/weathered_planks_diff_2k.jpg"))
		_finish.set_shader_parameter("flake",preload("materials/wear/wood_peeling_paint_weathered_mask_1k.jpg"))
		_finish.set_shader_parameter("flaked_wood",preload("materials/wear/wood_peeling_paint_weathered_diff_1k.jpg"))
		_finish.set_shader_parameter("scuff",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
		_finish.set_shader_parameter("timber_n",preload("materials/weathered_planks_nor_gl_2k.jpg"))
		_finish.set_shader_parameter("carving",preload("materials/artisan/panels.png"))
		_finish.set_shader_parameter("porcelain",preload("materials/artisan/porcelain.png"))
		_finish.set_shader_parameter("weather",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
		_finish.set_shader_parameter("plaster_n",preload("res://assets/surfaces/white_plaster_02_nor_gl_1k.jpg"))
		_finish.set_shader_parameter("lime",preload("materials/wear/damaged_plaster_diff_1k.jpg"))
		_finish.set_shader_parameter("lime_n",preload("materials/wear/damaged_plaster_nor_gl_1k.jpg"))
	material_override=_finish
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=prototype()
	multimesh=mm

func _process(_delta:float) -> void:
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var eye:=to_local(camera.global_position)
	if eye.distance_squared_to(_last)<4.:return
	_last=eye
	var buffer:=PackedFloat32Array()
	var radius:=RANGE/maxf(.1,global_basis.y.length())
	if _bounds.grow(radius).has_point(eye):
		for i in _windows.size():
			var t:=_windows[i]
			var off:=eye-t.origin
			if off.length_squared()>radius*radius or off.dot(t.basis.z)<-2.5:continue
			var c:=_address[i]
			var r:=t.basis.x
			var u:=t.basis.y
			var z:=t.basis.z
			var p:=t.origin
			buffer.append_array(PackedFloat32Array([r.x,u.x,z.x,p.x,r.y,u.y,z.y,p.y,r.z,u.z,z.z,p.z,c.r,c.g,c.b,c.a]))
	if buffer.is_empty():
		hide()
		return
	if not multimesh:_start()
	var count:=buffer.size()>>4
	if multimesh.instance_count!=count:multimesh.instance_count=count
	multimesh.buffer=buffer
	show()
