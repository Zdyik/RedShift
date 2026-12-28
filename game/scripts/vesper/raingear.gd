extends RefCounted
## Rain equipment fits the articulated stand-in. Imported characters retain their
## own surfaces and animation. Patterns and rigid attachments are shared by size.
const F = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := Color("1f262b")
const STRAP := Color("3d4649")
const STRIPE := Color("bfccd0")
const COPPER := Color("d97432")
const STEEL := Color("899298")
const LED := Color("95dbef")
const GRIP := Vector3(-.009,-.065,-.016)
var hardware := Mats.sm("relay_prop",{"wear":.16,"grime":.15})
var fits := {}
var fabrics := {}
var drapes := {}
var long_coat := _coat()
var short_coat := _coat(.75)
var shield := _screen()
var visor := ShaderMaterial.new()

func _init() -> void:
	visor.shader = preload("res://shaders/vesper/visor.gdshader")

func _fabric(dye: Color, tails: bool, trousers: bool) -> Material:
	var key := Vector3i(dye.to_rgba32(),int(tails),int(trousers))
	if not fabrics.has(key):
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/vesper/raincoat.gdshader")
		mat.set_shader_parameter("weave",preload("res://assets/surfaces/rough_linen_diff_1k.jpg"))
		mat.set_shader_parameter("finish",preload("res://assets/surfaces/fabric_leather_01_rough_1k.jpg"))
		mat.set_shader_parameter("dye",dye)
		mat.set_shader_parameter("tails",tails)
		mat.set_shader_parameter("trousers",trousers)
		fabrics[key] = mat
	return fabrics[key]

func fit(a: Actor, variant: int) -> void:
	if a.model: return
	var hero := variant<0
	var k: float = a.spec.height / 1.75
	var tag := "F" if a.spec.female else "M"
	var tails: Mesh = Actor.Tailor.patterns.get("Overcoat"+tag)
	var canvas := preload("res://shaders/relay_canvas.gdshader")
	var dye: Color = a.spec.top
	for part: MeshInstance3D in a.body.find_children("*","MeshInstance3D",true,false):
		if a.J.head.is_ancestor_of(part) or part.get_parent()==a.J.neck:
			part.hide()
			continue
		var cloth := part.material_override as ShaderMaterial
		if not cloth or cloth.shader!=canvas: continue
		var pants: bool = cloth.get_shader_parameter("dye")==a.spec.pants
		var lower := part.mesh==tails
		part.material_override = _fabric(a.spec.pants if pants else dye,lower,pants)
		if part.mesh is CapsuleMesh:
			var bone := String(part.get_parent().name).get_slice("_",0)
			if bone in ["sh","el","kn","hip"]:
				part.mesh = _sleeve(bone)
				part.position = Vector3.ZERO
				part.scale = Vector3.ONE*k
		if lower:
			part.mesh = long_coat if hero or variant%2==0 else short_coat
			part.extra_cull_margin = .32
			drapes[a] = part
	_item(a.J.neck,"Sealed collar",_collar,k,0.)
	_item(a.J.head,"Rain shell",_helmet,k,0.)
	_item(a.J.head,"Air filter",_mask,k,0.)
	var screen := Kit.mi(a.J.head,shield,visor,Vector3.ZERO,Vector3.ZERO,Vector3.ONE*k)
	screen.layers |= Actor.CHAR_LAYER
	screen.set_instance_shader_parameter("optics",Color(["70cbd9","ce8247","95a1ea","85bbb6"][posmod(variant,4)]))
	if hero or variant%3==1 or variant%5==0:
		_item(a.J.head,"Storm hood",_hood,k,0.)
	else:
		_item(a.J.head,"Commuter audio",_headset,k,23.)
		if variant%2==0: _item(a.J.head,"Brow",_brow,k,22.)
	if not hero and variant%3!=1:
		# Replace the open palm with a gloved hand curled around the shaft.
		a.prop_r.get_node("Gauntlet").hide()
		_item(a.prop_r,"Glove",_glove,k,0.)
	if a.spec.get("backpack",false):
		_item(a.J.chest,"Rain pack",_pack,k,0. if hero else 16.)
	elif a.spec.has("backpack"):
		_item(a.J.chest,"Crossbody",_bag,k,18.)
	for side in ["l","r"]:
		var shoulder: Node3D = a.J["sh_"+side]
		shoulder.get_node("Sleeve").hide()
		_item(shoulder,"Sleeve cuff",_cuff,k,0. if hero else 15.)

func _item(joint: Node3D,id: String,pattern: Callable,k: float,reach: float) -> void:
	if not fits.has(id):
		var f := F.new()
		pattern.call(f)
		fits[id] = Batch.near_mesh(f)
	var m := Kit.mi(joint,fits[id],hardware,Vector3.ZERO,Vector3.ZERO,Vector3.ONE*k,reach<=0.)
	m.layers |= Actor.CHAR_LAYER
	m.name = id
	m.visibility_range_end = reach
	m.visibility_range_end_margin = minf(.9,reach*.06)

func adjust(a: Actor) -> void:
	if not drapes.has(a): return
	var m: MeshInstance3D = drapes[a]
	var l: Node3D = a.J.hip_l
	var r: Node3D = a.J.hip_r
	m.set_instance_shader_parameter("knees",-.44*Vector2(l.basis.y.z,r.basis.y.z))

func _coat(length := 1.) -> ArrayMesh:
	var f := F.new()
	# Two open fronts, a rear vent, six sewn gores. UV runs around the waist.
	var rows := [Vector4(-.439,.251,.185,.021),Vector4(-.427,.255,.186,.02),
		Vector4(-.378,.248,.182,.02),Vector4(-.30,.237,.172,.016),
		Vector4(-.18,.214,.155,.012),Vector4(-.07,.202,.143,.006),
		Vector4(.029,.189,.129,.002),Vector4(.082,.169,.116,0)]
	for side: float in [-1.,1.]:
		for i in rows.size():
			var row: Vector4 = rows[i]
			var loose := smoothstep(.05,.44,-row.x)
			for j in 31:
				var t := float(j)/30.
				var front := .09+loose*.42
				var angle := lerpf(front,PI-smoothstep(.21,.44,-row.x)*.12,t)
				var n := Vector3(side*sin(angle),.15,-cos(angle)).normalized()
				var fold := (.012*sin(angle*9.+row.x*3.)+.005*sin(angle*17.))*loose
				var p := Vector3(n.x*row.y,row.x if row.x>0. else row.x*length,n.z*row.z+row.w)
				p.y -= loose*(.020*n.z+.008*cos(angle*8.))
				f._v(p+n*fold,n,Vector2(.5+.5*t*side,row.x),Vector2.ZERO)
				if not i or not j: continue
				var q := f._pos.size()-1
				if side>0: f._idx.append_array([q-32,q-31,q-1,q-31,q,q-1])
				else: f._idx.append_array([q-32,q-1,q-31,q-31,q-1,q])
	return Batch.near_mesh(f)

func _hood(f: F) -> void:
	# The opening widens around the jaw. The brow projects beyond the face.
	var rows := [Vector4(-.089,.139,.138,.007),Vector4(-.05,.143,.151,.01),
		Vector4(.008,.128,.142,.02),Vector4(.09,.123,.142,.027),
		Vector4(.173,.122,.155,.016),Vector4(.205,.119,.163,.004),
		Vector4(.235,.094,.129,.006),Vector4(.258,.061,.081,.015),Vector4(.269,.003,.003,.018)]
	var seams := [[],[],[]]
	f.paint(Color("414b55"),.44,.1)
	for i in rows.size():
		var row: Vector4 = rows[i]
		var opening: float = [.11,.19,.49,.77,.57,.085,.0,.0,.0][i]
		for j in 33:
			var angle := lerpf(opening,TAU-opening,float(j)/32.)
			var n := Vector3(sin(angle),smoothstep(.16,.26,row.x)*2.-.1,-cos(angle)).normalized()
			var wrinkle := sin(angle*9.+i*.8)*.003
			var p := Vector3(row.y*sin(angle),row.x,-row.z*cos(angle)+row.w)+wrinkle*n
			f._v(p,n,Vector2(angle*.14,row.x),Vector2.ZERO)
			if j in [0,16,32]: seams[j>>4].append(p)
			if i>0 and j>0:
				var q := f._pos.size()-1
				f._idx.append_array([q-34,q-33,q-1,q-33,q,q-1])
	f.paint(INK,.51)
	for seam in seams: f.pipe(seam,.005,6)
	f.paint(STRIPE,.37,.25)
	f.pipe(seams[1].slice(2,8),.0028,6)
	for s: float in [-1.,1.]:
		f.paint(INK,.61)
		f.pipe([Vector3(.067*s,-.016,-.105),Vector3(.07*s,-.086,-.137),Vector3(.055*s,-.154,-.123)],.003,6)
		f.paint(COPPER,.31,.66)
		f.rod(Vector3(.055*s,-.154,-.123),Vector3(.054*s,-.168,-.123),.005,.005,6)

func _glove(f: F) -> void:
	f.paint(INK,.46)
	f.rod(Vector3.UP*.036,-Y*.024,.051,.041,12)
	f.paint(STRAP,.63)
	f.ball(Vector3(.017,-.045,-.013),Vector3(.031,.044,.052),12,7)
	f.at = Transform3D(Basis(X,.31),GRIP)
	for i in 4:
		var h := (i-1.5)*.022
		f.paint(INK,.51)
		f.pipe([Vector3(.035,.0,h),Vector3(.023,-.031,h),
			Vector3(-.017,-.034,h),Vector3(-.032,-.012,h)],.011,6)
	f.paint(STRAP,.57)
	f.pipe([Vector3(.012,.028,-.027),Vector3(-.025,.026,-.029),Vector3(-.038,.003,-.026)],.015,7)

func _headset(f: F) -> void:
	for side: float in [-1.,1.]:
		var p := Vector3(.097*side,.083,.001)
		f.paint(INK,.47)
		f.rod(p,p+X*side*.022,.036,.034,16)
		f.paint(STEEL,.29,.71)
		f.ring(p+X*side*.022,X,.027,.003,16,5)
		f.paint(LED,.32,.31,.94)
		f.rod(p+X*side*.023,p+X*side*.025,.009,.009,10)

func _sleeve(bone: String) -> Mesh:
	if fits.has(bone): return fits[bone]
	var f := F.new()
	var cut: Array
	match bone:
		"sh": cut = [[.012,-.327],[.056,-.316],[.072,-.278],[.069,-.253],[.079,-.231],
			[.072,-.198],[.075,-.16],[.082,-.096],[.084,-.074],[.091,-.021],
			[.09,.019],[.072,.054],[.042,.067],[.009,.071]]
		"el": cut = [[.042,-.252],[.055,-.236],[.056,-.208],[.062,-.199],[.057,-.18],
			[.067,-.12],[.071,-.093],[.067,-.069],[.074,-.056],[.072,-.029],
			[.069,.016],[.053,.04],[.019,.055]]
		"hip": cut = [[.038,-.47],[.068,-.46],[.081,-.409],[.078,-.372],[.089,-.312],
			[.093,-.162],[.09,.016],[.049,.036]]
		_: cut = [[.049,-.423],[.068,-.389],[.069,-.33],[.076,-.301],[.069,-.284],
			[.083,-.176],[.072,-.094],[.08,-.066],[.076,.007],[.069,.04],[.041,.053]]
	var profile := []
	for ring in cut: profile.append(Vector2(ring[0],ring[1]))
	f.turned(Vector3.ZERO,profile,18,Basis.from_scale(Vector3(1.,1.,1.04)))
	# Bias-cut wrinkles break the symmetry of stacked rings.
	for i in f._pos.size():
		var v: Vector3 = f._pos[i]
		var n: Vector3 = f._nor[i]
		var crease := sin(v.x*30.+v.z*19.+v.y*16.)
		f._pos[i] += n*.003*crease+Y*.005*crease
	fits[bone] = Batch.near_mesh(f)
	return fits[bone]

func _collar(f: F) -> void:
	f.paint(Color("222931"),.59)
	f.turned(Vector3.ZERO,[Vector2(.103,-.01),Vector2(.118,.019),Vector2(.111,.043),
		Vector2(.117,.051),Vector2(.107,.073),Vector2(.094,.089),Vector2(.066,.099)],24)
	f.paint(STRAP,.47)
	f.ring(Y*.049,Y,.113,.004,24,6)
	f.paint(STEEL,.38,.74)
	f.soft_box(Vector3(0,.036,-.115),Vector3(.025,.031,.01),.003)

func _helmet(f: F) -> void:
	# Tapered composite shell, jaw seal and recessed gasket behind the visor.
	f.paint(Color("263139"),.32,.28)
	f.turned(Z*.007,[Vector2(.062,-.005),Vector2(.081,.019),Vector2(.092,.057),
		Vector2(.099,.107),Vector2(.103,.146),Vector2(.104,.174),Vector2(.094,.201),
		Vector2(.074,.221),Vector2(.044,.234),Vector2(.002,.238)],28,Basis.from_scale(Vector3(1.,1.,1.11)))
	f.paint(INK,.35)
	for t: float in [0.,1.]:
		var rim := []
		for i in 21: rim.append(_lens(float(i)/20.,t))
		f.pipe(rim,.005,5)
	for side: float in [-1.,1.]:
		var p := Vector3(side*.087,.142,.018)
		f.paint(STRAP,.3,.26)
		f.soft_box(p,Vector3(.036,.064,.107),.011)
		f.paint(INK,.42)
		for i in 4:
			f.box(p+Vector3(side*.019,.006,.015*i-.019),Vector3(.003,.03,.007),Basis(X,.33))
		f.paint(COPPER,.4,.43)
		f.pipe([Vector3(side*.098,.185,-.014),Vector3(side*.073,.213,-.035),
			Vector3(side*.044,.223,-.046)],.003,6)
		f.paint(LED,.32,.1,.91)
		f.rod(Vector3(side*.103,.136,-.041),Vector3(side*.106,.162,-.041),.003,.003,6)

func _brow(f: F) -> void:
	f.paint(Color("4c595e"),.41,.18)
	f.ball(Vector3(0,.181,-.08),Vector3(.109,.012,.08),20,7,Basis(X,-.08))
	f.paint(INK,.45)
	f.ball(Vector3(0,.176,-.08),Vector3(.11,.008,.081),20,7,Basis(X,-.08))

func _lens(u: float, v: float) -> Vector3:
	var angle := (u-.5)*2.82
	var arc := sin(PI*v)
	var edge := pow(absf(u*2.-1.),2.)
	var bridge := .019*exp(-angle*angle*19.)*(1.-v)
	return Vector3(sin(angle)*(.104+.008*arc),.082+bridge+v*.094+(.034-.047*v)*edge,
		-cos(angle)*(.129+.009*arc))

func _screen() -> Mesh:
	var f := F.new()
	for i in 9:
		for j in 33:
			var u := float(j)/32.
			var v := float(i)/8.
			var a := _lens(u+.002,v)-_lens(u-.002,v)
			var b := _lens(u,v+.002)-_lens(u,v-.002)
			f._v(_lens(u,v),b.cross(a).normalized(),Vector2(u,v),Vector2.ZERO)
			if not i or not j: continue
			var q := f._pos.size()-1
			f._idx.append_array([q-34,q-33,q-1,q-33,q,q-1])
	return Batch.near_mesh(f)

func _mask(f: F) -> void:
	f.paint(Color("252f38"),.46,.12)
	f.turned(Vector3(0,0,-.079),[Vector2(.034,.003),Vector2(.067,.024),
		Vector2(.079,.057),Vector2(.071,.088),Vector2(.036,.107),Vector2(.018,.108)],
		20,Basis.from_scale(Vector3(1.,1.,.906)))
	for s: float in [-1.,1.]:
		var p := Vector3(s*.054,.049,-.125)
		var n := Vector3(s*.62,0.,-.784)
		f.paint(INK,.44)
		f.rod(p-n*.016,p+n*.009,.026,.026,14)
		f.paint(STEEL,.24,.71)
		f.ring(p+n*.009,n,.02,.0025,16,6)
		f.paint(COPPER,.39,.55)
		f.ring(p+n*.009,n,.016,.0014,16,6)
		f.paint(STRAP,.45)
		for i in 4:
			var axis := Vector3(.784,0.,s*.62)
			var at := p+n*.011+Y*(i-1.5)*.006
			f.rod(at-axis*.012,at+axis*.012,.0017,.0017,5)
		f.pipe([p,Vector3(s*.086,.064,-.068),Vector3(s*.091,.071,.0)],.008,7)
	f.paint(INK,.54)
	for i in 5:
		f.box(Vector3(0,.037+i*.009,-.15),Vector3(.034,.004,.003))
	f.paint(LED,.33,.1,.65)
	f.box(Vector3(0,.083,-.143),Vector3(.026,.002,.003))

func _pack(f: F) -> void:
	for s: float in [-1.,1.]:
		var turn := Basis(Z,s*.083)
		var edge := X*s*.131
		f.paint(STRAP,.63)
		f.soft_box(edge+Vector3(0,.066,.229),Vector3(.044,.348,.084),.012,turn)
		f.paint(INK,.5)
		f.soft_box(edge+Vector3(0,.073,.274),Vector3(.033,.319,.016),.006,turn)
		f.paint(STRIPE,.34,.27)
		f.box(edge+Vector3(0,.127,.285),Vector3(.021,.079,.003),turn)
		f.paint(STEEL,.32,.66)
		f.box(edge+Vector3(s*.006,.021,.285),Vector3(.036,.022,.009),turn)
		f.paint(INK,.63)
		f.box(edge+Vector3(s*.006,.021,.291),Vector3(.023,.011,.004),turn)
		f.paint(COPPER,.55)
		f.pipe([edge+Vector3(s*.006,.021,.294),edge+Vector3(.003,.001,.292),edge+Vector3(.008,-.009,.289)],.003,6)
	f.paint(STRAP,.64)
	f.soft_box(Vector3(0,.221,.187),Vector3(.245,.069,.169),.028)
	f.paint(INK,.58)
	f.pipe([Vector3(-.084,.221,.251),Vector3(-.068,.254,.269),Vector3(.072,.254,.269),Vector3(.09,.221,.251)],.01)
	f.paint(COPPER,.43,.22)
	f.box(Vector3(-.045,-.034,.282),Vector3(.069,.026,.005))
	f.paint(STRIPE,.48,.11)
	for j in 5:
		f.box(Vector3(.017+.008*j,-.034,.282),Vector3(.004,.022,.004),Basis(Z,.26))
	f.paint(INK,.68)
	f.soft_box(Vector3(.016,-.125,.286),Vector3(.193,.068,.048),.013)
	f.paint(STRAP,.49)
	f.pipe([Vector3(-.077,-.123,.303),Vector3(-.074,-.114,.311),Vector3(.107,-.114,.311)],.004,6)

func _bag(f: F) -> void:
	f.paint(INK,.59)
	for side: float in [-1.,1.]:
		f.box(Vector3(.003,.052,.105*side),Vector3(.037,.454,.02),Basis(Z,-.63))
	f.soft_box(Vector3(-.104,-.11,.134),Vector3(.216,.147,.087),.027,Basis(Z,-.22))
	f.paint(STRAP,.5)
	f.soft_box(Vector3(-.102,-.097,.181),Vector3(.227,.078,.02),.008,Basis(Z,-.22))
	f.paint(STEEL,.33,.72)
	f.box(Vector3(-.098,-.129,.198),Vector3(.039,.024,.008),Basis(Z,-.22))

func _cuff(f: F) -> void:
	f.paint(INK,.54)
	f.rod(-Y*.115,-Y*.183,.084,.081,18)
	f.paint(STRIPE,.46,.06,.12)
	for r in [.136,.148]:
		f.rod(-Y*r,-Y*(r+.007),.085,.085,18)
