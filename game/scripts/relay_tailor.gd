extends RefCounted
## Clothes share the existing pose rig. Each pattern is cut in joint space,
## using (height, half width, half depth, forward offset) at each seam.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const WEB:=Color("242d36")
const STEEL:=Color("9babad")
const INK:=Color("14191e")
const AMBER:=Color("ed9650")
const ICE:=Color("83dff4")
const N:=20
static var patterns:={}
static var trim:ShaderMaterial

static func _cut(id:String,rows:Array)->ArrayMesh:
	if patterns.has(id):return patterns[id]
	var g:=F.new()
	for i in rows.size():
		var row:Vector4=rows[i]
		var d:Vector4=rows[mini(i+1,rows.size()-1)]-rows[maxi(i-1,0)]
		for j in N+1:
			var a:=TAU*float(j)/N
			var p:=Vector3(row.y*cos(a),row.x,row.z*sin(a)+row.w)
			var t:=Vector3(-row.y*sin(a),0,row.z*cos(a))
			var n:=Vector3(d.y*cos(a),d.x,d.z*sin(a)+d.w).cross(t).normalized()
			g._v(p,n,Vector2(float(j)/N,row.x),Vector2.ZERO)
			if i and j:
				var q: int=i*(N+1)+j
				g._idx.append_array(PackedInt32Array([q-N-2,q-N-1,q-1,q-N-1,q,q-1]))
	var mesh:=g.mesh()
	patterns[id]=mesh
	return mesh

static func piece(joint:Node3D,id:String,rows:Array,mat:Material,k:float):
	Kit.mi(joint,_cut(id,rows),mat,Vector3.ZERO,Vector3.ZERO,Vector3.ONE*k)

# Uniform details are rigid meshes. Share only the geometry, keeping the
# same joint, local scale, shadow settings and draw range on each actor.
static func _fit(g:F,parent:Node3D,id:String,k:float,reach:=22.):
	var m:=g.place(parent,id,trim,reach,reach==0.)
	m.scale=Vector3.ONE*k

static func _shared(parent:Node3D,id:String,k:float,reach:float,build:Callable):
	if not patterns.has(id):
		var g:=F.new()
		build.call(g)
		patterns[id]=g.mesh()
	var part:=Kit.mi(parent,patterns[id],trim)
	part.name=id.get_slice("_",0)
	part.scale=Vector3.ONE*k
	F._common(part,reach,reach==0.)

static func dress(j:Dictionary,spec:Dictionary,k:float,shirt:Material,trousers:Material,pilot:bool):
	var fem:bool=spec.get("female",false)
	var sw:=.179 if fem else .205
	var tag:="F" if fem else "M"
	var cloth:Color=spec.get("top",Color("283038"))
	var accent:=AMBER if pilot else cloth.lerp(Color("dbe8e9"),.56)
	piece(j.hips,"Seat"+tag,[Vector4(-.12,.084,.055,0),Vector4(-.074,.164,.096,.01),Vector4(.0,.17,.113,.007),Vector4(.115,sw*.84,.10,0)],trousers,k)
	piece(j.spine,"Jacket"+tag,[Vector4(-.04,sw*.85,.109,0),Vector4(.036,sw*.88,.114,0),Vector4(.051,sw*.86,.108,0),Vector4(.111,sw*.82,.103,0),Vector4(.21,sw*.94,.115,0)],shirt,k)
	piece(j.chest,"Yoke"+tag,[Vector4(-.032,sw*.87,.107,0),Vector4(.036,sw*.94,.114,0),Vector4(.128,sw,.112,-.002),Vector4(.201,sw*1.035,.103,0),Vector4(.226,sw,.091,0),Vector4(.252,.114,.08,0),Vector4(.26,.074,.065,0)],shirt,k)
	piece(j.chest,"Collar",[Vector4(.222,.102,.095,0),Vector4(.257,.088,.079,0),Vector4(.291,.083,.071,0),Vector4(.294,.068,.058,0),Vector4(.256,.058,.056,0)],shirt,k)
	if spec.get("coat",false):
		piece(j.hips,"Overcoat"+tag,[Vector4(-.502,.245,.151,.014),Vector4(-.49,.251,.157,.014),Vector4(-.16,.197,.134,.011),Vector4(.023,sw*.99,.126,0),Vector4(.098,sw*.91,.113,0)],shirt,k)
	if not trim:trim=Mats.sm("relay_prop",{"wear":.13,"grime":.16})
	_shared(j.hips,"UtilityBelt",k,22.,_belt)
	var f:=F.new()
	f.paint(INK,.59)
	f.pipe([Vector3(0,-.016,-.113),Vector3(0,.115,-.116),Vector3(0,.208,-.105),Vector3(0,.286,-.073)],.007,7)
	for side in [-1.,1.]:
		var o:=Vector3(side*sw*.72,.194,.016)
		f.paint(cloth.darkened(.35),.76)
		f.ball(o,Vector3(.069,.054,.099),12,7)
		f.paint(accent,.42,.24)
		f.box(o+Vector3(0,.056,0),Vector3(.027,.006,.098))
		f.paint(WEB,.68)
		f.pipe([Vector3(.02*side,.194,.106),Vector3(sw*.61*side,.187,.09),Vector3(sw*.90*side,.146,.056)],.006,7)
		if spec.get("backpack",false):
			f.paint(WEB,.71)
			f.box(Vector3(.103*side,.122,-.095),Vector3(.046,.253,.029),Basis(Z,-side*.095))
			f.paint(STEEL,.33,.65)
			f.box(Vector3(.106*side,.162,-.114),Vector3(.048,.024,.01))
	if pilot:
		f.paint(INK,.6)
		f.box(Vector3(0,.054,.248),Vector3(.25,.286,.044))
		f.paint(Color("414e55"),.48,.27)
		f.box(Vector3(0,.081,.272),Vector3(.213,.196,.017))
		for k2 in 5:
			f.paint(INK,.48,.18)
			f.box(Vector3(0,.076-.014*k2,.282),Vector3(.155,.007,.006))
		f.paint(AMBER,.54)
		f.box(Vector3(0,.155,.282),Vector3(.203,.022,.005))
		for side in [-1.,1.]:
			f.paint(WEB,.65)
			f.box(Vector3(side*.073,-.089,.313),Vector3(.029,.109,.009))
			f.paint(STEEL,.34,.66)
			f.box(Vector3(side*.073,-.072,.319),Vector3(.035,.024,.006))
		for k2 in 3:
			f.paint(ICE,.28,.15,1.5)
			f.box(Vector3(-.069+k2*.023,.106,.283),Vector3(.015,.01,.005))
	_fit(f,j.chest,"FlightTrim",k)
	for key in ["l","r"]:
		var arm:Node3D=j["sh_"+key]
		var side:float= -1. if key=="l" else 1.
		f=F.new()
		if not spec.get("sleeveless",false):
			f.paint(cloth,.77)
			f.ball(-Y*.034,Vector3(.072,.105,.078),12,8)
			f.paint(cloth.darkened(.32),.76)
			f.rod(-Y*.112,-Y*.163,.069,.065,14)
			f.paint(accent,.55,.14)
			f.rod(-Y*.136,-Y*.147,.069,.068,14)
		if not f.empty():_fit(f,arm,"Sleeve",k)
		_shared(j["wr_"+key],"Gauntlet_"+key,k,0.,_gauntlet.bind(side))
		_shared(j["an_"+key],"Boot",k,0.,_boot)

static func _belt(f:F):
	f.paint(WEB,.66)
	f.turned(Vector3.ZERO,[Vector2(.153,.055),Vector2(.174,.057),Vector2(.174,.112),Vector2(.157,.114)],22,Basis.from_scale(Vector3(1.09,1.,.74)))
	f.paint(STEEL,.35,.64)
	f.box(Vector3(0,.083,-.13),Vector3(.072,.042,.012))
	f.paint(INK,.45,.32)
	f.box(Vector3(0,.083,-.138),Vector3(.048,.027,.008))
	for side in [-1.,1.]:
		var o:=Vector3(side*.154,.054,.078)
		f.paint(WEB,.66)
		f.box(o,Vector3(.082,.118,.079),Basis(Y,side*.52))
		f.paint(INK,.5)
		f.box(o+Y*.032,Vector3(.09,.04,.086),Basis(Y,side*.52))

static func _gauntlet(f:F,side:float):
	f.paint(INK,.44,.15)
	f.rod(Y*.046,-Y*.014,.051,.044,12)
	f.paint(WEB,.63)
	f.ball(-Y*.048,Vector3(.035,.063,.046),10,6)
	f.ball(Vector3(-side*.025,-.068,-.037),Vector3(.016,.039,.022),8,5,Basis(X,.51))
	for i in 4:
		var a:=Vector3(0,-.069,.02*i-.032)
		f.rod(a,a+Vector3(-side*.008,-.068+.006*absf(i-1.),0),.014,.009,7)
	if side<0.:
		f.paint(STEEL,.32,.47)
		f.box(Vector3(-.05,.014,0),Vector3(.018,.046,.052))
		f.paint(ICE,.35,.21,.92)
		f.box(Vector3(-.06,.014,0),Vector3(.006,.03,.04))

static func _boot(f:F):
	f.paint(INK,.72)
	f.ball(Vector3(0,-.043,-.048),Vector3(.066,.027,.152),14,7)
	f.paint(WEB,.61)
	f.ball(Vector3(0,-.008,-.056),Vector3(.064,.064,.135),14,7)
	f.paint(INK,.48)
	f.ball(Vector3(0,-.019,-.143),Vector3(.059,.046,.057),12,6)
	f.rod(-Y*.024,Y*.097,.068,.079,14)
	f.paint(Color("485258"),.46,.15)
	f.rod(Y*.065,Y*.083,.08,.081,14)
	for i in 4:
		f.rod(Vector3(-.037,.05-.006*i,-.075-i*.013),Vector3(.037,.05-.006*i,-.075-i*.013),.005,-1.,6)
