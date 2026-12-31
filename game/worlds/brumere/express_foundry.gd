extends RefCounted
## Patterns in metres. The moving parts share a single mesh per rigid body.
## +X is outboard on the master casting. Turn it round Y on the other side.
const Forge = preload("res://scripts/relay_forge.gd")
const Batch = preload("batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const OUT := Basis(Z,-PI*.5)
const FRONT := Basis(X,-PI*.5)
const SIDES := [-1.,1.]
const BLACK := Color("252928")
const CAST := Color("404541")
const RIM := Color("666861")
const BURNISHED := Color("aaa695")
const BRONZE := Color("98724c")

static func prepare(stock:Dictionary,radius:float,stroke:float,drivers:Array,rod:float) -> void:
	if stock.has("pacific_iron"): return
	var iron := ShaderMaterial.new()
	iron.shader = preload("express_metal.gdshader")
	for scan in ["deposits","flaking","flaking_n","scratches"]:
		iron.set_shader_parameter(scan,stock.surface.get_shader_parameter(scan))
	stock.pacific_iron = iron
	var window := ShaderMaterial.new()
	window.shader = preload("express_glazing.gdshader")
	for scan in ["deposits","shop_floor"]:
		window.set_shader_parameter(scan,stock.surface.get_shader_parameter(scan))
	window.set_shader_parameter("cloth",preload("res://assets/surfaces/rough_linen_diff_1k.jpg"))
	stock.pacific_glass = window
	stock.meshes.pacific_driver = _driver(radius,stroke)
	stock.meshes.pacific_coupling = _bar(drivers,false)
	stock.meshes.pacific_main = _bar([-rod,0.],true)
	stock.meshes.pacific_axle = _axle()
	stock.meshes.pacific_door = _door()
	stock.meshes.pacific_funnel = _funnel()
	stock.meshes.pacific_sash = _sash()
	stock.meshes.pacific_coal = _coal()
	stock.meshes.pacific_crest = _crest()

static func _paint(f:Forge,colour:Color,rough:=.36,metal:=.57) -> void:
	f.paint(colour.srgb_to_linear(),rough,metal)

# Even small patterns need a coarser index stream here: a single consist
# carries 72 sashes and 38 axle boxes. The profile mesh is shared.
static func _repeat(f:Forge) -> ArrayMesh:
	var source := f._source()
	source.generate_lods(55.,-1.,[])
	return source.get_mesh()

static func _driver(r:float,stroke:float) -> ArrayMesh:
	var f := Forge.new()
	# The tread lands on the railhead. Only the flange projects below it,
	# on the gauge side. The dark recess behind the tyre is a real return.
	_paint(f,BURNISHED,.21,.79)
	f.turned(Vector3.ZERO,[Vector2(r-.069,-.094),Vector2(r+.009,-.094),
		Vector2(r+.027,-.086),Vector2(r+.029,-.075),Vector2(r+.018,-.064),
		Vector2(r,-.051),Vector2(r-.002,.066),Vector2(r-.009,.079),
		Vector2(r-.048,.079),Vector2(r-.063,.07)],56,OUT)
	_paint(f,CAST)
	f.turned(Vector3.ZERO,[Vector2(.768,-.076),Vector2(r-.044,-.076),
		Vector2(r-.044,.065),Vector2(.844,.072),Vector2(.828,.082),
		Vector2(.793,.082),Vector2(.768,.061)],56,OUT)
	f.turned(Vector3.ZERO,[Vector2(.768,-.077),Vector2(.752,-.042),
		Vector2(.752,.044),Vector2(.768,.062)],56,OUT,true)
	for i in 18:
		var d := Y.rotated(X,TAU*i/18.)
		f.rod(d*.139,d*.765,.047,.029,8,false)
		f.rod(d*.654,d*.772,.029,.051,8,false)
		f.rod(d*.166,d*.269,.071,.043,8,false)
	# Cast balance weight sits opposite the crankpin, inside the rim.
	_paint(f,BLACK)
	f.ring(Vector3.ZERO,X,.695,.101,19,8,.91,PI-.91)
	for s:float in SIDES:
		var end := -Y.rotated(X,s*.66)*.695
		f.ball(end,Vector3.ONE*.101,8,5)
	_paint(f,CAST)
	f.bevel(Y*stroke*.5,Vector3(.154,stroke,.251),Basis.IDENTITY,.027)
	f.turned(Vector3.ZERO,[Vector2(0,-.097),Vector2(.184,-.097),Vector2(.213,-.06),
		Vector2(.213,.042),Vector2(.19,.094),Vector2(.149,.114),Vector2(0,.114)],30,OUT)
	f.rod(Y*stroke-X*.068,Y*stroke+X*.144,.138,.121,21)
	_paint(f,BURNISHED,.22,.7)
	f.rod(Y*stroke+X*.127,Y*stroke+X*.262,.085,.085,16)
	f.turned(Vector3.ZERO,[Vector2(.137,.103),Vector2(.141,.115),Vector2(.128,.128),
		Vector2(.082,.128),Vector2(.072,.133),Vector2(.0,.133)],28,OUT)
	_paint(f,BLACK)
	f.rod(X*.131,X*.159,.053,.051,6)
	return f.mesh()

# One recessed bar per rigid link. The bearing and keeper move with the
# centre of each end eye. No extra animation is needed for the oil cups.
static func _bar(pins:Array,main:bool) -> ArrayMesh:
	var f := Forge.new()
	var x := 1.178 if main else 1.016
	var h := .142 if main else .123
	for i in pins.size()-1:
		var p := Vector3(x,0,(pins[i]+pins[i+1])*.5)
		var l:float = pins[i+1]-pins[i]
		_paint(f,BURNISHED,.27,.67)
		f.bevel(p,Vector3(.087,h,l),Basis.IDENTITY,.009)
		_paint(f,RIM)
		f.bevel(p+X*.045,Vector3(.008,h*.57,l-.426),Basis.IDENTITY,.003)
		for s:float in SIDES:
			_paint(f,BURNISHED,.24,.74)
			f.bevel(p+X*.044+Y*s*h*.427,Vector3(.024,.023,l-.339),Basis.IDENTITY,.005)
	for z:float in pins:
		var p := Vector3(x,0,z)
		_paint(f,RIM)
		f.bevel(p,Vector3(.115,.252,.331),Basis.IDENTITY,.029)
		f.turned(p,[Vector2(.128,-.073),Vector2(.149,-.069),Vector2(.155,.042),
			Vector2(.142,.071),Vector2(.095,.071),Vector2(.0,.055)],21,OUT)
		_paint(f,BRONZE,.31,.63)
		f.rod(p+X*.064,p+X*.087,.111,.102,19)
		f.rod(p+Y*.142,p+Y*.195,.029,.038,9)
		_paint(f,BURNISHED,.23,.72)
		f.rod(p+X*.085,p+X*.104,.083,.083,16)
		_paint(f,BLACK)
		f.rod(p+X*.103,p+X*.132,.059,.059,6)
		f.rod(p+Y*.194,p+Y*.201,.042,.042,9)
		_paint(f,BURNISHED)
		f.rod(p+X*.133-Z*.041,p+X*.133+Z*.041,.009,.009,6)
	return f.mesh()

# The journal box and springs are fixed to the bogie. The wheel face
# is rotationally symmetric about its axle.
static func _axle() -> ArrayMesh:
	var f := Forge.new()
	_paint(f,RIM,.27,.73)
	f.turned(Vector3.ZERO,[Vector2(.355,-.089),Vector2(.503,-.089),Vector2(.509,-.078),
		Vector2(.486,-.057),Vector2(.486,.078),Vector2(.479,.084),Vector2(.435,.084),
		Vector2(.415,.055),Vector2(.391,.054)],28,OUT)
	_paint(f,CAST)
	f.turned(Vector3.ZERO,[Vector2(0,-.075),Vector2(.423,-.076),Vector2(.423,.048),
		Vector2(.336,-.008),Vector2(.249,-.004),Vector2(.157,.087),Vector2(.15,.17),Vector2(0,.17)],24,OUT)
	f.bevel(X*.243+Y*.04,Vector3(.211,.341,.328),Basis.IDENTITY,.025)
	_paint(f,RIM)
	f.bevel(X*.36,Vector3(.054,.245,.278),Basis.IDENTITY,.019)
	f.bevel(X*.252+Y*.199,Vector3(.284,.064,.38),Basis.IDENTITY,.01)
	_paint(f,BRONZE)
	f.rod(X*.381,X*.411,.091,.082,12)
	_paint(f,BLACK)
	f.rod(X*.409,X*.424,.048,.048,6)
	for s:float in SIDES:
		for t:float in SIDES:
			var bolt := X*.384+Z*.104*s+Y*.092*t
			f.rod(bolt,bolt+X*.024,.018,.018,6)
		for i in 4:
			var l := .493-i*.061
			f.box(Vector3(.249,.375-.036*i,s*l*.49),Vector3(.143,.029,l+.012),Basis(X,-s*.112))
		_paint(f,RIM)
		f.box(Vector3(.249,.403,s*.466),Vector3(.188,.154,.083))
		f.rod(Vector3(.323,.418,s*.466),Vector3(.36,.418,s*.466),.029,.029,8)
		_paint(f,BLACK)
	f.box(Vector3(.248,.331,0),Vector3(.172,.211,.141))
	return _repeat(f)

static func _door() -> ArrayMesh:
	var f := Forge.new()
	_paint(f,CAST,.31,.46)
	f.turned(Vector3.ZERO,[Vector2(.815,-.024),Vector2(1.092,-.021),Vector2(1.098,.026),
		Vector2(1.083,.054),Vector2(.973,.054),Vector2(.962,.066),
		Vector2(.914,.068),Vector2(.908,.049),Vector2(.83,.046)],58,FRONT)
	_paint(f,BLACK,.27,.51)
	f.turned(Vector3.ZERO,[Vector2(.806,.032),Vector2(.88,.045),Vector2(.901,.077),
		Vector2(.899,.107),Vector2(.882,.122),Vector2(.817,.123),Vector2(.793,.14),
		Vector2(.647,.179),Vector2(.364,.219),Vector2(.127,.233),Vector2(.0,.233)],58,FRONT)
	_paint(f,RIM,.29,.61)
	f.ring(-Z*.116,Z,.884,.011,56,5)
	f.ring(-Z*.129,Z,.81,.013,56,5)
	for i in 32:
		var d := X.rotated(Z,(i+.5)*TAU/32.)
		f.ball(d*1.041-Z*.053,Vector3(.024,.024,.021),7,4)
		var stud := d*.846-Z*.121
		f.rod(stud,stud-Z*.029,.025,.023,6)
	# Forged hinge straps follow the crown of the door into the pivot.
	_paint(f,CAST)
	f.rod(Vector3(.916,-.444,-.168),Vector3(.916,.444,-.168),.029,.029,13)
	for side:float in SIDES:
		var h := Vector3(.916,.331*side,-.168)
		f.bevel(h+Z*.072,Vector3(.116,.18,.118),Basis.IDENTITY,.014)
		f.bevel(h-X*.296-Z*.017,Vector3(.591,.084,.058),Basis(Y,-.099),.012)
		f.rod(h-Y*.089,h+Y*.089,.062,.062,16)
		_paint(f,BRONZE)
		for d:float in SIDES:
			f.rod(h+Y*.071*d,h+Y*.085*d,.067,.067,14)
		for x:float in [.376,.528]:
			var rivet := h-X*x-Z*(.02+.099*x)
			f.rod(rivet,rivet-Z*.025,.022,.022,6)
		_paint(f,CAST)
	# Split dart handles rather than a decorative toothed hand wheel.
	_paint(f,RIM,.21,.73)
	f.turned(Vector3.ZERO,[Vector2(.134,.223),Vector2(.136,.246),Vector2(.105,.263),
		Vector2(.093,.287),Vector2(.093,.341),Vector2(.083,.361),Vector2(0,.361)],24,FRONT)
	for d:Vector3 in [Y,-Y,-X]:
		var boss := -Z*(.322 if d.x==0. else .276)
		f.rod(boss+d*.074,boss+d*.304,.026,.018,12)
		f.ball(boss+d*.302,Vector3.ONE*.032,12,6)
	_paint(f,BRONZE)
	f.ring(-Z*.346,Z,.085,.011,26,6)
	f.rod(-Z*.355,-Z*.381,.047,.047,6)
	return f.mesh()

static func _funnel() -> ArrayMesh:
	var f := Forge.new()
	_paint(f,BLACK,.29,.36)
	f.turned(Vector3.ZERO,[Vector2(.502,4.015),Vector2(.482,4.159),Vector2(.44,4.184),
		Vector2(.388,4.233),Vector2(.351,4.37),Vector2(.339,4.875),Vector2(.352,4.93),
		Vector2(.383,5.061),Vector2(.431,5.129),Vector2(.468,5.152),Vector2(.459,5.18),
		Vector2(.411,5.182),Vector2(.41,5.275),Vector2(.427,5.29),Vector2(.426,5.314),
		Vector2(.378,5.314)],37)
	f.turned(Vector3.ZERO,[Vector2(.0,4.86),Vector2(.303,4.93),Vector2(.378,5.314)],37,Basis.IDENTITY,true)
	_paint(f,RIM)
	for dims:Vector2 in [Vector2(.446,4.18),Vector2(.345,4.895),Vector2(.462,5.17)]:
		f.ring(Y*dims.y,Y,dims.x,.013,36,5)
	for i in 16:
		var lug := X.rotated(Y,i*TAU/16.)*.438+Y*4.185
		f.rod(lug-Y*.016,lug+Y*.03,.026,.026,6)
	return f.mesh()

static func _sash() -> ArrayMesh:
	var f := Forge.new()
	_paint(f,Color("493b2f"),.51,.11)
	for s:float in SIDES:
		f.bevel(Vector3(.007,0,s*.439),Vector3(.061,.984,.067),Basis.IDENTITY,.008)
		f.bevel(Vector3(.009,s*.483,0),Vector3(.067,.064,.931),Basis.IDENTITY,.008)
	f.bevel(Vector3(.031,.228,0),Vector3(.031,.044,.834),Basis.IDENTITY,.006)
	_paint(f,BRONZE,.35,.63)
	for s:float in SIDES:
		f.box(Vector3(.037,0,s*.407),Vector3(.016,.936,.013))
		f.box(Vector3(.033,s*.457,0),Vector3(.016,.015,.827))
		f.rod(Vector3(.04,.239,.174*s),Vector3(.04,.458,.174*s),.009,.009,6)
	f.bevel(Vector3(.031,-.518,0),Vector3(.091,.034,.989),Basis.IDENTITY,.006)
	f.bevel(Vector3(.044,-.418,0),Vector3(.037,.021,.139),Basis.IDENTITY,.006)
	return _repeat(f)

static func _crest() -> ArrayMesh:
	var f := Forge.new()
	_paint(f,BRONZE,.28,.65)
	f.turned(Vector3.ZERO,[Vector2(0.,-.061),Vector2(.367,-.047),Vector2(.388,.015),
		Vector2(.374,.046),Vector2(.332,.049),Vector2(.317,.031),Vector2(0.,.031)],36,OUT)
	_paint(f,BLACK)
	f.rod(X*.029,X*.046,.318,.318,36)
	_paint(f,Color("b29062"),.26,.68)
	f.ring(X*.039,X,.35,.016,32,5)
	f.turned(Vector3.ZERO,[Vector2(.137,.041),Vector2(.144,.061),Vector2(.128,.077),
		Vector2(.091,.094),Vector2(0.,.102)],22,OUT)
	for j in 16:
		var d := Y.rotated(X,TAU*j/16.)
		f.rod(X*.05+d*.147,X*.05+d*(.288 if j%2==0 else .227),.021,.005,6)
	for s:float in SIDES:
		for i in 3:
			var l := 1.082-i*.196
			var p := Z*(.332+l*.5)*s+Y*(.174-.126*i)
			f.bevel(p,Vector3(.083,.081,l),Basis(X,-s*.139),.016)
			f.rod(p+Z*.5*l*s+Y*.073-X*.063,p+Z*.5*l*s+Y*.073+X*.047,.03,.026,7)
	return _repeat(f)

# Fracture planes on a piece of coal. The pile reuses this single 28-face
# mesh with different bedding planes, scales and orientations.
static func _coal() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0,SurfaceTool.CUSTOM_RGBA8_UNORM)
	var corners := PackedVector3Array()
	for row in 2:
		for i in 7:
			var t := (i+.32*row)*TAU/7.
			var r := .418+.096*cos(i*4.27-row)
			corners.append(Vector3(r*cos(t),.491*row-.27+.102*sin(2.*t),r*sin(t)))
	for i in 7:
		var j := (i+1)%7
		var bottom := Vector3(.151,-.418,.097)
		var top := Vector3(-.117,.403,-.059)
		for face:Array in [[bottom,corners[i],corners[j]],[top,corners[j+7],corners[i+7]],
				[corners[i],corners[i+7],corners[j]],[corners[j],corners[i+7],corners[j+7]]]:
			var a:Vector3=face[0]
			var normal:Vector3=(face[2]-a).cross(face[1]-a).normalized()
			if normal.dot(a)<0.:
				face.reverse()
				normal=-normal
			for p:Vector3 in face:
				st.set_custom(0,Color(.36,.12,0.,0.))
				st.set_normal(normal)
				st.add_vertex(p)
	return st.commit()

static func buffer_beam(b:Batch) -> void:
	var base := Vector3(0,1.054,-6.566)
	b.part("formed",base,Vector3(2.757,.428,.169),Color("6b392d"),"iron",Basis.IDENTITY,Batch.Wear.FOUNDRY)
	for side:float in SIDES:
		b.box(base+Y*.215*side,Vector3(2.802,.034,.215),CAST,"iron")
		var plate := base+X*side*.901-Z*.099
		b.part("formed",plate,Vector3(.436,.372,.063),BLACK,"iron")
		for a:float in SIDES:
			for c:float in SIDES:
				b.part("shaft",plate+Vector3(a*.171,c*.14,-.05),Vector3(.052,.038,.052),RIM,"iron",FRONT)
		for ring:Vector3 in [Vector3(.098,.17,.167),Vector3(.226,.133,.114),Vector3(.309,.087,.212)]:
			b.part("turned",plate-Z*ring.x,Vector3(2.*ring.z,ring.y,2.*ring.z),RIM if ring.x>.3 else CAST,"iron",FRONT)
		for row:float in SIDES:
			for i in 6:
				var x:float = [.186,.349,.513,.68,1.172,1.303][i]
				b.part("stud",base+Vector3(side*x,row*.138,-.091),Vector3(.048,.048,.039),RIM,"iron")
		# The pilot steps hang from the solebar, just outside the leading truck.
		var post := Vector3(side*1.209,.68,-6.412)
		b.part("formed",post,Vector3(.08,1.107,.122),CAST,"iron")
		for i in 3:
			var step := post+Vector3(.039*side,i*.256-.395,.197)
			b.part("formed",step,Vector3(.209,.055,.47),RIM,"iron")
			b.beam(step-Z*.141-Y*.168,step+Z*.161,.049,.052,BLACK,"iron")
	# The brake hoses hang in an offset loop below the stop cock.
	var hose := PackedVector3Array()
	for i in 18:
		var t := i/17.
		hose.append(Vector3(.265+.381*t,1.385-.433*t-.714*sin(t*PI),-6.682-.286*sin(t*PI)))
	for i in hose.size()-1:
		b.rod(hose[i],hose[i+1],.037,BLACK,"iron")
		b.rod(hose[i],hose[i].lerp(hose[i+1],.26),.046,RIM,"iron")
	b.rod(hose[-1],hose[-1]+Z*.078,.058,BRONZE,"brass")
