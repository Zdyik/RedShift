extends RefCounted
## All dimensions in metres from the wall. One shared die per assembly.
const F = preload("res://scripts/relay_forge.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const BLACK = Color("161a1a")
const STEEL = Color("827970")
const TRIM = Color("c2b9ac")
const BRASS = Color("be884b")
const COAT = Color("d0c5ab")
const HUB = Vector3(-.123,.706,.784)
const FACE = Basis(X,PI*.5)
# Numerical tags are decoded from CUSTOM0 in cold_equipment.gdshader.
const SHELL=1
const RUBBER=2
const BLADE=3
const TAPE=4
const STOCK=5
const LENS=6
const LAMP=7
const READER=8
const COLD=9
const BORE=10
const FLARE=11
const BUTTON=12
static var plant:ArrayMesh
static var trim:ArrayMesh
static var surface:ShaderMaterial
static var outdoor:ShaderMaterial

static func finish() -> ShaderMaterial:
	if not surface:
		surface=ShaderMaterial.new()
		surface.shader=preload("res://shaders/vesper/cold_equipment.gdshader")
		Avenue.bind_wear(surface)
		surface.set_shader_parameter("juice",preload("res://assets/vesper/cold_press.png"))
	return surface

# A rolled section around a rectangular opening. Four circular quadrants
# with independent corner radius and bead width; no plate across the hole.
static func _rim(f:F,p:Vector3,span:Vector2,r:float,w:float,d:float):
	var half:=span*.5-Vector2.ONE*r
	var k:=f._pos.size()
	var reach:=minf(w*.38,d*.44)
	for i in 20:
		var a:=PI*.5*((i/5)+.25*(i%5))
		var n:=Vector3(cos(a),sin(a),0.)
		var origin:=p+Vector3(half.x if i<5 or i>=15 else -half.x,half.y if i<10 else -half.y,0.)
		for v:Vector3 in [Vector3(0.,0.,-1.),Vector3(0.,d-reach,-.84),Vector3(reach,d,-.18),
				Vector3(w-reach,d,.18),Vector3(w,d-reach,.84),Vector3(w,0.,1.)]:
			var at:=origin+n*(r+v.x)+Z*v.y
			f._v(at,n*v.z+Z*sqrt(1.-v.z*v.z),Vector2(at.x,at.y),Vector2.ONE)
		for j in 5:
			var u:=k+i*6+j
			var t:=k+((i+1)%20)*6+j
			f._idx.append_array(PackedInt32Array([u,t,u+1,u+1,t,t+1]))

static func _fastener(f:F,p:Vector3,axis:=Z,r:=.009):
	f.paint(BLACK,.51,.23,0.,RUBBER)
	f.rod(p-axis*.002,p+axis*.002,r*1.43,-1.,12)
	f.paint(STEEL,.31,.72)
	f.rod(p+axis*.002,p+axis*(r*.61),r,r*.89,6)

static func _can(f:F,p:Vector3,id:int):
	var at:=f.at
	f.at=Transform3D(Basis(Y,.194*sin(id*2.47)),p)
	f.paint(Color.WHITE,.27,.18,0.,STOCK)
	var k:=f._pos.size()
	# Necked shoulders, smaller foot and two continuous wraps. Duplicate
	# the print round the rear of the cylinder, including the neck.
	f.turned(Vector3.ZERO,[Vector2(.044,.004),Vector2(.046,.008),Vector2(.054,.014),
			Vector2(.055,.021),Vector2(.055,.173),Vector2(.054,.181),Vector2(.045,.194),Vector2(.045,.198)],28)
	for i in range(k,f._pos.size()):
		var u:=absf((i-k)%29/14.-1.)
		var v:=clampf((.194-f._uv[i].y)/.184,0.,1.)
		f._uv[i]=(Vector2(id%4,id/4)+Vector2(.028+.944*u,.024+.952*v))/Vector2(4,3)
	f.paint(TRIM,.24,.74,0.,COLD)
	for h:float in [.004,.198]:
		f.ring(Y*h,Y,.044,.0033,24,5)
	f.rod(Y*.194,Y*.197,.044,-1.,24)
	f.paint(STEEL,.32,.54,0.,COLD)
	f.rod(Y*.197,Y*.1978,.038,-1.,22)
	f.paint(TRIM,.23,.64,0.,COLD)
	f.ring(Vector3(0,.199,-.011),Y,.0084,.0027,12,4)
	f.bevel(Vector3(0,.2,.004),Vector3(.019,.0026,.017),Basis.IDENTITY,.001)
	f.at=at

static func _payment(f:F):
	var p:=Vector3(.463,1.067,.986)
	f.paint(BLACK,.47,.14,0.,RUBBER)
	_rim(f,p-Z*.07,Vector2(.319,.483),.027,.027,.105)
	f.paint(TRIM,.43,.51)
	f.soft_box(p-Z*.03,Vector3(.347,.512,.063),.019)
	f.paint(BLACK,.37,.19,0.,RUBBER)
	f.soft_box(p+Y*.162,Vector3(.317,.112,.023),.011)
	f.paint(Color("223638"),.21,.11,0.,READER)
	f.soft_box(p+Vector3(0,.161,.012),Vector3(.282,.079,.013),.006)
	# Each key has a dark bellows, a metal surround and a separate cap.
	for i in 9:
		var q:=p+Vector3(-.109+.062*(i%3),.059-.066*(i/3),.002)
		f.paint(BLACK,.46,.09,0.,RUBBER)
		f.soft_box(q,Vector3(.061,.064,.019),.009)
		f.paint(STEEL,.28,.66)
		f.soft_box(q+Z*.01,Vector3(.054,.057,.018),.008)
		if i==4:f.paint(Color("ffc16b"),.22,.13,1.,LENS)
		else:f.paint(TRIM,.31,.58)
		f.soft_box(q+Z*.016,Vector3(.048,.051,.012),.0055)
	var slot:=p+Vector3(.096,.043,.01)
	f.paint(STEEL,.39,.63)
	f.soft_box(slot-Y*.052,Vector3(.113,.214,.021),.009)
	f.paint(BLACK,.54,.11,0.,RUBBER)
	f.rod(slot,slot+Z*.018,.046,-1.,26)
	f.soft_box(slot-Y*.111+Z*.013,Vector3(.073,.069,.018),.008)
	f.paint(TRIM,.35,.61)
	f.rod(slot+Z*.018,slot+Z*.023,.041,-1.,28)
	f.soft_box(slot-Y*.111+Z*.025,Vector3(.065,.049,.024),.007,Basis(X,-.61))
	f.paint(BLACK,.57)
	f.soft_box(slot+Z*.023,Vector3(.008,.063,.005),.002)
	for s:float in [-1.,1.]:
		for h:float in [-.134,.031]:
			_fastener(f,slot+X*s*.047+Y*h+Z*.011,Z,.005)
		_fastener(f,p+X*s*.146+Y*.164+Z*.012,Z,.006)
	f.paint(BLACK,.6,.19,0.,RUBBER)
	f.soft_box(p-Y*.171,Vector3(.31,.069,.013),.006)
	f.paint(STEEL,.4,.63)
	_rim(f,p-Y*.17,Vector2(.286,.054),.009,.012,.026)
	f.soft_box(p+Vector3(0,-.203,.021),Vector3(.302,.013,.055),.005,Basis(X,.09))

static func vending(f:F) -> Array:
	f.paint(Color("243235"),.42,.35,0.,RUBBER)
	f.soft_box(Vector3(0,1.768,.858),Vector3(1.369,.745,.181),.038)
	f.soft_box(Vector3(0,1.062,.788),Vector3(1.37,.691,.048),.022)
	f.soft_box(Vector3(0,.451,.896),Vector3(1.387,.504,.229),.05)
	f.paint(STEEL,.35,.67)
	_rim(f,Vector3(0,1.758,.918),Vector2(1.166,.586),.024,.032,.118)
	_rim(f,Vector3(-.18,1.07,.819),Vector2(.941,.606),.032,.024,.221)
	f.paint(BLACK,.4,.21,0.,RUBBER)
	_rim(f,Vector3(-.18,1.07,.995),Vector2(.923,.588),.026,.012,.032)
	f.soft_box(Vector3(.457,1.066,.852),Vector3(.431,.639,.157),.026)
	f.paint(TRIM,.31,.61)
	for s:float in [-1.,1.]:
		f.paint(BLACK,.51,.13,0.,RUBBER)
		f.rod(Vector3(.605*s,.12,.875),Vector3(.605*s,.209,.875),.066,-1.,18)
		f.paint(STEEL,.41,.58)
		f.rod(Vector3(.605*s,.152,.875),Vector3(.605*s,.185,.875),.069,-1.,18)
		f.paint(TRIM,.31,.61)
		f.soft_box(Vector3(s*.694,1.209,.876),Vector3(.06,1.991,.311),.023)
		f.rod(Vector3(s*.694,.259,1.027),Vector3(s*.694,2.136,1.027),.013,-1.,12)
		for h:float in [.296,.682,1.431,2.103]:
			_fastener(f,Vector3(s*.694,h,1.037))
		for j in 7:
			var fin:=Vector3(.568*s,.319+.042*j,1.014)
			f.paint(BLACK,.55,.11,0.,RUBBER)
			f.bevel(fin,Vector3(.139,.033,.013))
			f.paint(STEEL,.4,.47)
			f.bevel(fin+Y*.016+Z*.012,Vector3(.144,.01,.036),Basis(X,.37))
	_payment(f)
	for i in 2:
		var y:=.827+.281*i
		f.paint(STEEL,.35,.65,0.,COLD)
		f.soft_box(Vector3(-.18,y-.032,.921),Vector3(.928,.061,.197),.012)
		f.paint(Color("ffeaca"),.33,.23,1.,LAMP)
		f.bevel(Vector3(-.18,y+.226,.925),Vector3(.891,.011,.044))
		for j in 6:
			var x:=-.18+(j-2.5)*.15
			var p:=Vector3(x,y,.918+.004*cos(j+i*14.))
			f.paint(STEEL,.35,.59,0.,COLD)
			f.rod(p-Y*.004,p+Y*.001,.062,-1.,22)
			_can(f,p,j+(1-i)*6)
			# The light is a convex amber lens in a crimped oval seat.
			f.at=Transform3D(Basis.from_scale(Vector3(1.86,1.,1.)),Vector3(x,y-.033,1.021))
			f.paint(BLACK,.39,.29,0.,RUBBER)
			f.rod(-Z*.004,Z*.004,.022,-1.,20)
			f.paint(Color("ffbd56"),.22,.07,1.,BUTTON)
			f.turned(Vector3.ZERO,[Vector2(.019,.004),Vector2(.018,.008),Vector2(.014,.012),
					Vector2(.008,.014),Vector2(.004,.015)],20,FACE)
			f.rod(Z*.014,Z*.015,.004,-1.,12)
			f.paint(STEEL,.29,.71)
			f.bevel(Vector3(0,-.015,.009),Vector3(.032,.009,.016),Basis.IDENTITY,.002)
			f.at=Transform3D.IDENTITY
	f.paint(BLACK,.51,.18,0.,RUBBER)
	f.soft_box(Vector3(0,.467,1.013),Vector3(.889,.26,.021),.009)
	f.paint(STEEL,.32,.61)
	_rim(f,Vector3(0,.467,1.018),Vector2(.834,.202),.04,.028,.055)
	f.soft_box(Vector3(0,.375,1.058),Vector3(.852,.023,.097),.009)
	f.soft_box(Vector3(0,.527,1.026),Vector3(.826,.097,.024),.009,Basis(X,-.115))
	return [Batch.near_mesh(f),finish()]

# A pressed, pitched blade: the root takes a steeper bite than the tip.
# Sweep the chord back and round both corners as it meets the shroud.
static func _foil(u:float,v:float,angle:float) -> Vector3:
	var r:=.072+u*(.333-.037*pow(absf(v),4.))
	var a:=angle+.6*v*(1.14-.51*u)-.43*u*u
	return Vector3(r*cos(a),r*sin(a),v*(.051-.024*u)+.022*(1.-v*v))

static func _rotor(f:F):
	f.paint(Color("928a7d"),.42,.33,0.,BLADE)
	for j in 4:
		var k:=f._pos.size()
		var a:=j*PI*.5
		for i in 8:
			var u:=float(i)/7.
			for l in 9:
				var v:=l*.25-1.
				var du:=_foil(u+.002,v,a)-_foil(u-.002,v,a)
				var dv:=_foil(u,v+.002,a)-_foil(u,v-.002,a)
				f._v(HUB+_foil(u,v,a),du.cross(dv).normalized(),Vector2(u,v),Vector2.ONE)
				if i>0 and l>0:
					var q:=k+9*i+l
					f._idx.append_array(PackedInt32Array([q-10,q-9,q-1,q-1,q-9,q]))

# Parallel-transport a tube along the curved insulation. UV measures the
# travel of the tape in metres (including the bends) and the winding angle.
static func _hose(f:F,p:Vector3,index:int):
	var r:=.031 if index==1 else .024
	var bend:=Vector3(.946-.084*index,1.27+.105*index,.146+index*.068)
	var tangent:=p+X*.124
	var k:=f._pos.size()
	var radial:=Y
	var travel:=.0
	var prev:=p
	for i in 24:
		var t:=float(i)/23.
		var a:=p.bezier_interpolate(tangent,bend+X*.082-Y*.64,bend,t)
		var dir:=p.bezier_derivative(tangent,bend+X*.082-Y*.64,bend,t).normalized()
		radial=(radial-dir*radial.dot(dir)).normalized()
		travel+=a.distance_to(prev)
		prev=a
		f.paint(COAT,.68,.06,0.,TAPE)
		for j in 11:
			var angle:=TAU*j/10.
			var n:=radial.rotated(dir,angle)
			f._v(a+n*r,n,Vector2(j*.1,travel),Vector2.ONE)
			if i>0 and j>0:
				var q:=k+i*11+j
				f._idx.append_array(PackedInt32Array([q-12,q-1,q-11,q-11,q-1,q]))
	f.paint(BLACK,.51,.08,0.,RUBBER)
	for t:float in [.26,.81]:
		var a:=p.bezier_interpolate(tangent,bend+X*.082-Y*.64,bend,t)
		var dir:=p.bezier_derivative(tangent,bend+X*.082-Y*.64,bend,t).normalized()
		f.rod(a-dir*.009,a+dir*.009,r+.004,-1.,12)
		f.box(a+Z*r,Vector3(.021,.029,.014))
	f.ring(bend-Z*bend.z,X,bend.z,r,8,10,-PI*.5,0.)
	f.rod(bend-Z*bend.z+Y*bend.z,bend-Z*(bend.z-.041)+Y*bend.z,r+.023,-1.,14)

static func _couplings(f:F):
	f.paint(COAT,.51,.25,0.,SHELL)
	f.soft_box(Vector3(.622,.449,.559),Vector3(.034,.436,.251),.016)
	for h:float in [.26,.636]:
		for z:float in [.473,.647]:
			_fastener(f,Vector3(.639,h,z),X,.013)
	for i in 2:
		var p:=Vector3(.637,.332+i*.217,.554)
		f.paint(BRASS,.31,.73,0.,FLARE)
		f.rod(p,p+X*.143,.028,-1.,16)
		f.rod(p+X*.008,p+X*.033,.045,-1.,6)
		f.rod(p+X*.088,p+X*.127,.04,-1.,6)
		var branch:=p+X*.059
		var stem:=Vector3(.12,.64,.76).normalized()
		f.rod(branch,branch+stem*.079,.024,-1.,14)
		f.rod(branch+stem*.07,branch+stem*.098,.033,-1.,6)
		f.paint(STEEL,.46,.48)
		f.rod(p+X*.03,p+X*.036,.032,-1.,18)
		f.rod(p+X*.083,p+X*.089,.032,-1.,18)
		f.rod(branch+stem*.063,branch+stem*.07,.026,-1.,14)
		f.paint(BLACK,.51,.08,0.,RUBBER)
		f.rod(p+X*.128,p+X*.183,.032,-1.,12)
		_hose(f,p+X*.171,i)

static func _guard(f:F):
	f.paint(Color("857462"),.41,.65)
	for j in 12:
		var r:=.117+.028*j
		f.ring(HUB+Z*(.155-.073*r*r),Z,r,.0048,48,5)
	for j in 8:
		var n:=Vector3(cos(j*PI*.25),sin(j*PI*.25),0.)
		f.paint(STEEL,.36,.7)
		f.rod(HUB+n*.068+Z*.148,HUB+n*.444+Z*.134,.0065,-1.,7,false)
		if j%4!=2:
			f.paint(Color("867053"),.5,.48)
			f.bevel(HUB+n*.445+Z*.121,Vector3(.089,.039,.025),Basis(Z,j*PI*.25))
			_fastener(f,HUB+n*.466+Z*.134,Z,.014)
	for s:float in [-1.,1.]:
		for y:float in [.235,1.177]:
			_fastener(f,Vector3(.572*s,y,.879),Z,.012)
		for j in 13:
			f.paint(STEEL,.45,.52)
			f.bevel(Vector3(.619*s,.306+j*.067,.296),Vector3(.03,.013,.324))
		for z:float in [.24,.73]:
			f.paint(STEEL,.42,.51)
			f.bevel(Vector3(s*.426,.175,z),Vector3(.148,.022,.162))
			f.rod(Vector3(s*.426,.099,z),Vector3(s*.426,.113,z),.068,-1.,14)
		var end:=Vector3(s*.426,.076,.985)
		f.paint(BLACK,.48,.31,0.,RUBBER)
		f.bevel(end,Vector3(.065,.037,.005))
	for j in 8:
		var q:=Vector3(.443,.31+j*.041,.884)
		f.paint(BLACK,.52,.14,0.,RUBBER)
		f.bevel(q,Vector3(.21,.033,.011))
		f.paint(COAT,.44,.33,0.,SHELL)
		f.soft_box(q+Y*.013+Z*.013,Vector3(.213,.016,.032),.006,Basis(X,.56))
	_couplings(f)

static func _case(f:F):
	f.paint(Color("383735"),.56,.41)
	f.bevel(Vector3(0,.698,.373),Vector3(1.224,.992,.58))
	f.paint(COAT,.44,.24,0.,SHELL)
	for s:float in [-1.,1.]:
		f.bevel(Vector3(.609*s,.705,.653),Vector3(.033,1.02,.413))
		f.bevel(Vector3(0,.706+.51*s,.478),Vector3(1.257,.048,.808))
		var x:=.426*s
		f.paint(BLACK,.61,.07,0.,RUBBER)
		for z:float in [.241,.73]:
			f.rod(Vector3(x,.099,z),Vector3(x,.19,z),.061,-1.,12)
		f.paint(STEEL,.43,.57)
		f.bevel(Vector3(x,.076,.5),Vector3(.088,.056,.968))
		f.paint(COAT,.44,.24,0.,SHELL)
	# Project a square blank onto the bore, retaining the four exact
	# corners. The back and front panels stop short of the blade sweep.
	var k:=f._pos.size()
	for i in 49:
		var a:=i*TAU/48.
		var n:=Vector3(cos(a),sin(a),0.)
		for r:float in [.454,.493/maxf(absf(n.x),absf(n.y))]:
			var p:=HUB+n*r
			p.z=.879
			f._v(p,Z,Vector2(p.x,p.y),Vector2.ONE)
		if i>0:
			var t:=k+i*2
			f._idx.append_array(PackedInt32Array([t-2,t,t-1,t-1,t,t+1]))
	f.soft_box(Vector3(.494,.706,.857),Vector3(.249,.986,.044),.012)
	f.soft_box(Vector3(.472,.936,.881),Vector3(.25,.396,.025),.011)
	# A real circular cavity recessed into the apron. The rotor, its
	# carrier and the protective grid all have different depths.
	f.paint(BLACK,.59,.16,0.,BORE)
	f.rod(HUB-Z*.089,HUB-Z*.081,.444,-1.,40)
	f.turned(HUB,[Vector2(.439,-.086),Vector2(.439,.091),Vector2(.449,.096),Vector2(.457,.096)],44,FACE,true)
	_rotor(f)
	f.paint(STEEL,.45,.54)
	f.rod(HUB-Z*.054,HUB+Z*.156,.098,-1.,32)
	f.ring(HUB+Z*.115,Z,.442,.013,44,6)
	f.rod(HUB+Z*.156,HUB+Z*.17,.092,.087,32)

static func install(b:Batch,pose:Transform3D,bracket:bool):
	# A closed silhouette retains the original distant shadow even after
	# the animated assembly and its wire guard have been culled.
	b.box(pose*Vector3(0,.699,.383),pose.basis.get_scale().abs()*Vector3(1.2,1.,.591),
			Color("41494b"),null,atan2(pose.basis.z.x,pose.basis.z.z))
	if not plant:
		outdoor=finish().duplicate()
		outdoor.set_shader_parameter("condenser",true)
		var coarse:=F.new()
		_case(coarse)
		plant=Batch.near_mesh(coarse)
		var close:=F.new()
		_guard(close)
		trim=Batch.near_mesh(close)
	for mesh:ArrayMesh in [plant,trim]:
		var part:=Kit.mi(b.root,mesh,outdoor)
		part.transform=pose
		part.visibility_range_end=(71. if mesh==plant else 23.)
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if bracket:
		for s:float in [-1.,1.]:
			var a:=Vector3(.426*s,-.359,.042)
			b.beam(pose*a,pose*(a+Y*.468),.107,.074,STEEL)
			b.beam(pose*a,pose*Vector3(a.x,.05,.807),.056,.061,STEEL)
