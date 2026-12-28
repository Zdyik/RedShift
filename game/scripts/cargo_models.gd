extends RefCounted
## Shared metric models. The stockroom, hand, preview and dropped objects all
## draw the same mesh, with its local origin resting on the support surface.
const C=preload("res://scripts/cargo_list.gd")
const F=preload("res://scripts/relay_forge.gd")
const Arsenal=preload("res://scripts/arsenal_data.gd")
const Field=preload("res://scripts/cargo_field_models.gd")
const Print=preload("res://scripts/prop_print.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const D:=Color("18242c")
const B:=Color("384755")
const M:=Color("93a5af")
const P:=Color("e2dfcc")
const T:=Color("6ea9b8")
const A:=Color("b44332")
const W:=Color("a56239")
const G:=Color("6d9b64")
const L:=Color("395779")
var shapes:={}
var bases:={}

# Cache the sole and the colour of its lower rim while the CPU mesh is
# available. Never read the mesh back from the renderer per instance.
static func measure_base(builder:F)->Dictionary:
	var points:=builder._pos
	var bottom:=INF
	for pt in points:bottom=minf(bottom,pt.y)
	# Suspended items and multi-level props need an authored support.
	if absf(bottom)>.005:return {}
	var low:=Vector2(INF,INF)
	var high:=-low
	var total:=Vector3.ZERO
	var n:=0
	var colour:=Vector3.ZERO
	var band:=PackedVector2Array()
	for i in points.size():
		var pt:=points[i]
		var c:=builder._col[i]
		var linear:=c.srgb_to_linear()
		colour+=Vector3(linear.r,linear.g,linear.b)*(1.-float(builder._pay[4*i+1])/255.)
		if pt.y>bottom+.014:continue
		total+=Vector3(c.r,c.g,c.b)
		n+=1
		if pt.y>bottom+.0026:continue
		var q:=Vector2(pt.x,pt.z)
		band.append(q)
		low=low.min(q)
		high=high.max(q)
	if n==0:return {}
	var rgb:=total/n
	var result:={"pigment":Color(rgb.x,rgb.y,rgb.z).srgb_to_linear()}
	colour/=points.size()
	result.diffuse=Color(colour.x,colour.y,colour.z)
	var halfsize:=(high-low)*.5
	if band.size()<4 or minf(halfsize.x,halfsize.y)<.006:return result
	var centre:=(high+low)*.5
	var corner:=0.
	for v in band:
		corner=maxf(corner,((v-centre)/halfsize).length())
	var minor:=minf(halfsize.x,halfsize.y)
	var curve:=minor*clampf((1.414214-corner)/.414214,.06,1.)
	result.foot=Color(halfsize.x,halfsize.y,curve,.74)
	result.offset=Vector3(centre.x,0.,centre.y)
	return result
var f:F

## Weapons carry their own finish. Everything else shares one.
static func finish(id:int,common:Material,studio:=false)->Material:
	return Arsenal.material(id,studio) if C.ARMS.has(id) else common

func get_mesh(id:int)->Mesh:
	if C.ARMS.has(id):return Arsenal.mesh(id)
	if not shapes.has(id):
		f=F.new()
		if id>=C.ARRAY:
			Field.new().build(f,id)
		elif C.is_arm(id):
			preload("res://scripts/arsenal_models.gd").new().build(f,id)
		else:_model(id)
		bases[id]=measure_base(f)
		shapes[id]=f.mesh()
		f=null
	return shapes[id]

func box(c:Color,x:float,y:float,z:float,w:float,h:float,d:float,glow:=0.,rot:=Basis.IDENTITY,kind:=0):
	if kind:Field.surface(f,c,kind)
	else:f.paint(c,.36,.41,glow)
	if glow==0. and minf(w,minf(h,d))>.012:
		f.bevel(Vector3(x,y,z),Vector3(w,h,d),rot,.006)
	else:f.box(Vector3(x,y,z),Vector3(w,h,d),rot)

func cyl(c:Color,base:Vector3,direction:Vector3,r:float,r2:=-1.,lit:=0.,n:=20):
	f.paint(c,.3,.45,lit)
	f.rod(base,base+direction,r,r2,n)

func rim(c:Color,pt:Vector3,axis:Vector3,r:float,gauge:float,lit:=0.):
	f.paint(c,.24,.51,lit)
	f.ring(pt,axis,r,gauge,24,6)

func lines(x:float,y:float,z:float,width:float,c:=P,kind:=0):
	for j in 9:
		box(c,x+width*(j-4)*.11,y,z,width*(.027 if j%3 else .078),width*.24,.0013,0.,Basis.IDENTITY,kind)

func band(c:Color,y:float,h:float,r:float,r2:=-1.,lit:=0.):
	cyl(c,Y*y,Y*h,r,r2,lit)

func glazed(c:Color,y:float,h:float,r:float,r2:=-1.):
	Field.surface(f,c,Field.GLAZE)
	f.rod(Y*y,Y*(y+h),r,r2,40)



func optic(pt:Vector3,r:float,deep:float):
	cyl(D,pt,Z*deep,r)
	for j in 3:
		var p:=pt+Z*deep*(.25+j*.25)
		rim(B,p,Z,r,.018*r)
		rim(D,p+Z*.0025,Z,r,.014*r)
	for j in 4:rim(M if j==0 else B,pt+Z*deep*(.08+j*.19),Z,r,.032*r)
	var end:=pt+Z*deep
	cyl(B,end,.012*Z,r,r*.89)
	cyl(D,end+.012*Z,.003*Z,r*.84)
	rim(M,end+.015*Z,Z,r*.79,r*.021)
	rim(T,end+.016*Z,Z,r*.675,r*.012,.37)
	f.paint(Color("12314b"),.1,.66,.1)
	f.ball(end+.016*Z,Vector3(.62*r,.62*r,.19*r),40,18)
	rim(L,end+Z*(.016+r*.147),Z,r*.412,r*.012,.22)
	rim(D,end+Z*(.016+r*.169),Z,r*.323,r*.029)
	cyl(Color("0a121d"),end+Z*(.016+r*.182),Z*.0016,r*.21)
	f.paint(T,.14,.31,1.34)
	f.ball(end+Vector3(-.23,.29,.16)*r,Vector3.ONE*r*.042,10,6)

func _instrument(id:int):
	var sensor:=id==C.SCAN
	var light:=id==C.LAMP
	var drive:=id==C.DRIVE
	var outer:Color=Color("333c45") if sensor else (P if light else (L if drive else B))
	box(D,0,.087,0,.297,.166,.155)
	box(B,0,.16,-.008,.266,.037,.153)
	for s in [-1.,1.]:
		box(outer,.126*s,.092,-.01,.061,.154,.173)
		box(D,.126*s,.02,-.01,.066,.035,.183)
		box(M,.126*s,.033,-.01,.067,.008,.184)
		box(D,.129*s,.147,-.01,.068,.012,.181)
		for j in 5:box(B,.158*s,.059+j*.015,-.009,.009,.007,.116)
		for h in [.046,.157]:
			cyl(D,Vector3(.126*s,h,.074),Z*.009,.008)
			cyl(M,Vector3(.126*s,h,.083),Z*.002,.004)
		box(outer,.099*s,.181,-.031,.043,.022,.088)
	box(D,0,.18,-.008,.13,.03,.103)
	box(M,0,.196,-.006,.098,.004,.084)
	box(D,0,.199,-.006,.081,.003,.065)
	for j in 3:box(T,-.022+j*.022,.202,-.004,.014,.003,.036,.78)
	box(B,0,.082,-.081,.21,.121,.022)
	box(D,0,.096,-.094,.173,.079,.006)
	for j in 7:box(T,-.065+j*.02,.083,-.099,.009,.016+j%4*.009,.003,.9)
	if drive:
		for s in [-1.,1.]:
			var pt:=Vector3(.051*s,.082,.073)
			cyl(M,pt,Z*.062,.046,.039)
			cyl(D,pt+Z*.061,Z*.015,.04,.036)
			rim(T,pt+Z*.077,Z,.033,.004,1.45)
			for j in 9:
				var spin:=Basis(Z,j*TAU/9.)
				f.paint(M)
				f.box(pt+Z*.078+spin*Y*.016,Vector3(.007,.025,.006),spin*Basis(Z,.33))
	elif sensor:
		for s in [-1.,1.]:
			box(D,.159*s,.092,-.008,.009,.095,.152)
			box(Color("424951"),.163*s,.092,-.008,.003,.09,.147)
			for j in 12:
				box(D,.165*s,.078,-.065+j*.01,.002,.047,.005,0.,Basis(X,.26))
			for k in [-1.,1.]:
				cyl(M,Vector3(s*.164,.126,k*.059),X*.002*s,.004)
				cyl(D,Vector3(s*.166,.126,k*.059),X*.001*s,.002)
		box(B,-.087,.168,.078,.118,.03,.014)
		box(D,-.088,.168,.085,.108,.021,.002)
		box(A,-.143,.163,.087,.007,.012,.003)
		box(Color("65717e"),-.019,.09,.079,.226,.14,.032)
		optic(Vector3(-.039,.092,.088),.072,.078)
		box(D,.084,.088,.103,.072,.105,.022)
		for j in 9:box(T if j<6 else B,.084,.053+j*.006,.115,.042,.003,.002,.7 if j<6 else 0.)
		lines(.084,.127,.115,.047,M)
		for j in 3:box(A,.069+j*.008,.148,.115,.005,.012,.003,0.,Basis(Z,-.32))
		for j in 32:
			var axis:=Basis(Z,TAU*j/32.)
			var pos:=Vector3(-.039,.092,.142)+axis*Y*.072
			box(B,pos.x,pos.y,pos.z,.006,.004,.026,0.,axis)
		for j in 3:
			rim(B,Vector3(.119,.181+j*.009,-.058),Y,.013,.002)
		for j in 7:box(A if j==1 else D,-.158,.068+j*.009,-.011,.008,.004,.127)
		cyl(D,Vector3(.119,.167,-.058),Y*.109,.012,.007)
		cyl(A,Vector3(.119,.265,-.058),Y*.017,.008)
		lines(-.12,.103,.096,.046,D)
	elif light:
		cyl(B,Y*.087+Z*.075,Z*.043,.078,.08)
		cyl(P,Y*.087+Z*.116,Z*.007,.068,-1.,1.02)
		rim(M,Y*.087+Z*.12,Z,.075,.007)
		for j in 7:
			var pt:=Vector3(sin(j*PI/3.),cos(j*PI/3.),0.)*(.042 if j!=6 else 0.)+Y*.087+Z*.124
			cyl(Color("fff1cb"),pt,Z*.003,.016,-1.,1.86,6)
	else:
		box(P,0,.108,.079,.255,.088,.018)
		optic(Y*.08+Z*.078,.072,.103)
		box(D,-.073,.165,.072,.076,.041,.037)
		box(T,-.073,.165,.093,.056,.026,.006,.4)

# The potter's pull leaves the opening slightly oval and the lip uneven.
# Deform the decal and the bands along with the body, keeping the liquid
# level and the foot flat. The last few degrees of the handle flatten at
# the thumb rest. These adjustments are applied once to the cached mesh.
func _shape_mug(first:int,handle:int):
	for i in range(first,f._pos.size()):
		var v:=f._pos[i]
		var n:=f._nor[i]
		var a:=atan2(v.z,v.x)
		var flare:=smoothstep(.012,.153,v.y)
		var oval:=(.0086*cos(a*2.+.64)+.0038*sin(a*3.))*flare
		var rim:=smoothstep(.1635,.17,v.y)
		var ripple:=.00094*sin(a*3.+.24)+.00043*cos(a*5.)
		var tangent:=Vector3(-sin(a),0,cos(a))
		var radial:=Vector3(cos(a),0,sin(a))
		v+=Vector3(v.x,0,v.z)*oval+Y*ripple*rim
		var slope:=(-.0172*sin(a*2.+.64)+.0114*cos(a*3.))*flare
		n-=tangent*(slope*radial.dot(n)+rim*n.y*(.00282*cos(a*3.+.24)-.00215*sin(a*5.))/.068)
		if i>=handle:
			var thumb:=smoothstep(.094,.117,v.y)*smoothstep(.074,.092,v.x)
			v.z*=1.+thumb*.24
			v.y-=thumb*.0024
			n.z/=1.+thumb*.24
		f._pos[i]=v
		f._nor[i]=n.normalized()

func _model(id:int):
	match id:
		C.SCAN,C.LAMP,C.DRIVE,C.CAMERA:_instrument(id)
		C.TEA:
			var first:=f._pos.size()
			# A continuous wheel-thrown profile. Adjacent glaze bands meet
			# on the same rings instead of overlapping two tapered cups.
			Field.surface(f,Color("9b7252"),Field.PAPER)
			f.rod(Vector3.ZERO,Y*.009,.054,.056,40)
			Field.surface(f,Color("35635d"),Field.GLAZE)
			f.turned(Vector3.ZERO,[Vector2(.056,.009),Vector2(.058,.014),Vector2(.059,.042)],40)
			f.turned(Vector3.ZERO,[Vector2(.069,.126),Vector2(.072,.154)],40)
			Field.surface(f,Color("203b38"),Field.GLAZE)
			f.turned(Vector3.ZERO,[Vector2(.059,.042),Vector2(.069,.126)],40)
			f.paint(Color("be8f55"),.41,.56)
			for j in 2:
				var r:=.059+.01*j
				var y:=.042+.084*j
				f.turned(Vector3.ZERO,[Vector2(r+.00042,y-.001),Vector2(r+.00067,y+.001)],40)
			Print.wrap(f,34,Y*.042,.05946,.084,2.23,.06946)
			Field.surface(f,Color("325650"),Field.GLAZE)
			for y in [.037,.134]:
				f.ball(Vector3(.064,y,0),Vector3(.017,.015,.018),18,8)
			# Open inner rim and a shallow concave meniscus.
			f.pivot=Vector2(983.,1000.)
			Field.surface(f,D,Field.GLAZE)
			f.turned(Vector3.ZERO,[Vector2(.072,.154),Vector2(.073,.165),Vector2(.072,.17)],48)
			Field.surface(f,P,Field.GLAZE)
			f.turned(Vector3.ZERO,[Vector2(.062,.155),Vector2(.062,.171)],48,Basis.IDENTITY,true)
			f.ring(Y*.171,Y,.068,.006,64,12)
			Field.surface(f,Color("733516"),Field.TEA)
			f.rod(Y*.157,Y*.161,.059,.059,48)
			f.turned(Vector3.ZERO,[Vector2(.0589,.161),Vector2(.061,.1616),Vector2(.0622,.1632)],48,Basis.IDENTITY,true)
			Field.surface(f,Color("325650"),Field.GLAZE)
			var handle:=f._pos.size()
			f.ring(Vector3(.065,.085,0),Z,.049,.01,34,12,PI-1.84,PI+1.73)
			f.pivot=Vector2.INF
			_shape_mug(first,handle)
		C.BOTTLE,C.TONIC:
			preload("res://scripts/prop_cellar.gd").bottle(f,Vector3.ZERO,0 if id==C.BOTTLE else 1,.061,.325 if id==C.BOTTLE else .245)
		C.TIN:
			var can:=Field.new()
			can.f=f
			can.tin(6)
		C.SEED,C.REEF,C.CELL:
			var h:=.224
			var coat:=Color("356774") if id==C.REEF else (Color("496641") if id==C.SEED else B)
			Field.surface(f,D,Field.RUBBER)
			f.rod(Vector3.ZERO,Y*.017,.058,.062,36)
			band(M,.016,.014,.063)
			f.paint(coat,.22,.0,0.,27 if id==C.CELL else 25)
			f.turned(Vector3.ZERO,[Vector2(.061,.03),Vector2(.061,.157),Vector2(.058,.169),Vector2(.045,.181)],40)
			var label:=36 if id==C.CELL else (37 if id==C.SEED else 38)
			Print.wrap(f,label,Y*.045,.0617,.087,1.61)
			band(M,.176,.009,.051)
			band(D,.185,.009,.047)
			band(A if id==C.CELL else W,.194,.027,.05)
			band(M,.221,.003,.049,.042)
			for j in 32:
				var a:=j*TAU/32.
				box(B,sin(a)*.05,.207,cos(a)*.05,.003,.018,.0015,0.,Basis(Y,a))
			for y in [.033,.14,.157]:rim(M,Y*y,Y,.061,.00145)
			for j in 5:
				var a:=1.26+j*.94
				var turn:=Basis(Y,a)
				f.paint(D,.36,.45)
				f.bevel(turn*Z*.061+Y*.092,Vector3(.022,.123,.006),turn,.002)
				for k in 6:
					f.paint((T if id!=C.SEED else G) if k<4 else B,.29,.14,.74 if k<4 else 0.)
					f.box(turn*Z*.064+Y*(.056+.012*k),Vector3(.015,.007,.001),turn)
			if id==C.CELL:
				for s in [-1.,1.]:
					cyl(D,Vector3(s*.018,h,0),Y*.004,.012)
					cyl(M,Vector3(s*.018,h,0),Y*.015,.009)
			else:
				band(D,h,.002,.033)
				rim(M,Y*.226,Y,.029,.0016)
				for j in 9:
					var pt:=Basis(Y,j*2.4)*Z*(.006+.009*(j%2))+Y*.226
					f.paint(G if id==C.SEED else T,.24,.07)
					f.ball(pt,Vector3(.004,.003,.008),9,4,Basis(Y,j*2.4))
		C.MEAL,C.PLATE:
			var soup:=id==C.MEAL
			var h:=.113 if soup else .037
			Field.surface(f,Color("224857") if soup else P,Field.GLAZE)
			f.turned(Vector3.ZERO,[Vector2(0.,.006),Vector2(.051,.005),Vector2(.054,0),
				Vector2(.062,0),Vector2(.065,.01),Vector2(.083,h*.28+.007 if soup else .0104),
				Vector2(.097,.0503 if soup else .012),Vector2(.137,h*.71+.003 if soup else .027),
				Vector2(.156,h-.007),Vector2(.159,h)],48)
			Field.surface(f,Color("eadfbf"),Field.GLAZE)
			if soup:
				f.turned(Vector3.ZERO,[Vector2(0.,.014),Vector2(.06,.014),Vector2(.081,h*.28+.014),
					Vector2(.131,h*.71+.011),Vector2(.15,h),Vector2(.155,h+.001)],48,Basis.IDENTITY,true)
			else:
				# Recessed well and two raised shoulders under the underglaze.
				f.pivot=Vector2(985.,1000.)
				f.turned(Vector3.ZERO,[Vector2(0.,.014),Vector2(.071,.014),Vector2(.089,.015),
					Vector2(.096,.017),Vector2(.102,.021),Vector2(.11,.027),Vector2(.116,.029),
					Vector2(.121,.0297),Vector2(.136,.0331),Vector2(.142,.0356),
					Vector2(.146,.0356),Vector2(.15,h),Vector2(.155,h+.001)],64,Basis.IDENTITY,true)
				f.pivot=Vector2.INF
			rim(Color("c99555"),Y*h,Y,.156,.0035)
			for j in 2:rim(Color("35636d"),Y*(h-.002-j*.001),Y,.149-.004*j,.001)
			if soup:
				f.paint(Color("863912"),.146,.0,0.,27)
				f.rod(Y*.09,Y*.095,.127,.137,48)
				# Bundles of buckwheat, an egg and scallion rings break the surface.
				for j in 19:
					var rot:=Basis(Y,TAU*j/19.)
					var anchor:=rot*Z*(.036+.038*(j%3)*.5)+Y*(.095+.002*sin(j))
					f.paint(Color("ecb65f").lightened(.102*(j%3)),.32)
					f.ring(anchor,rot*Vector3(.07,1.,.18),.037+.003*(j%4),.0034,18,5,-1.,3.84)
				for j in 13:
					var anchor:=Basis(Y,j*2.4)*Z*(.027+.019*(j%5))+Y*.102
					f.paint(Color("467334"),.33)
					f.ring(anchor,Vector3(.2,1.,.28*sin(j)),.008,.0024,9,4)
				var egg:=Vector3(-.072,.102,.027)
				f.paint(P,.49)
				f.ball(egg,Vector3(.039,.012,.048),20,9)
				f.paint(Color("ed861e"),.26)
				f.ball(egg+Y*.009,Vector3(.024,.009,.026),18,7)
				for x in [.018,.042]:
					var start:=Vector3(x,.083,0)
					var v:=Vector3(.096,.23,.059)
					cyl(W,start,v,.0038,.0065)
					for j in 3:cyl(D,start+v*(.86+j*.039),v*.014,.0066)
			else:
				for j in 2:rim(Color("25526c"),Y*.015,Y,.066+j*.005,.00115)
		C.FRUIT,C.QUARTZ,C.POT,C.JAR:
			if id==C.FRUIT:
				# The bottom flare and the recessed calyx break the perfect sphere.
				f.paint(Color("ba431a"),.44,0.,0.,26)
				f.turned(Vector3.ZERO,[Vector2(0,.007),Vector2(.025,0),Vector2(.046,.006),
					Vector2(.066,.021),Vector2(.078,.043),Vector2(.078,.069),Vector2(.069,.093),
					Vector2(.051,.114),Vector2(.042,.142),Vector2(.031,.156),Vector2(.015,.159),Vector2(0,.151)],36)
				f.paint(Color("60321f"),.71)
				f.rod(Y*.15,Y*.19-X*.012,.005,.0035,10)
				f.paint(Color("477033"),.51)
				f.ball(Vector3(.024,.177,0),Vector3(.037,.003,.014),16,6,Basis(Z,.16))
				f.paint(Color("adc559"),.56)
				f.rod(Y*.175-X*.006,Y*.184+X*.054,.0011,.0004,6,false)
			elif id==C.QUARTZ:
				for j in 7:
					var q:=Vector3(cos(j*4.),0,sin(j*4.))*.056
					var t:=q*.47+Y*(.099+.139*absf(sin(j*3.91)))
					cyl(L.lightened(.07*j),q+Y*.012,t,.034,.031,.25,6)
					cyl(T,q+Y*.012+t,Y*.047,.031,.001,.34,6)
			elif id==C.POT:
				Field.surface(f,Color("d4c3a4"),Field.GLAZE)
				f.turned(Vector3.ZERO,[Vector2(0,.004),Vector2(.091,0),Vector2(.095,.009),Vector2(.117,.102),
					Vector2(.125,.107),Vector2(.129,.135),Vector2(.127,.142),Vector2(.118,.143),Vector2(.114,.134)],36)
				rim(W,Y*.107,Y,.124,.0031)
				Field.surface(f,Color("332117"),Field.PAPER)
				f.rod(Y*.124,Y*.136,.113,.117,32)
				for j in 21:
					var q:=Basis(Y,j*2.4)*Z*(.021+.013*(j%7))+Y*.136
					f.paint(Color("50402e").lightened(.031*(j%4)),.8)
					f.ball(q,Vector3(.008,.004,.007),7,4)
				preload("res://scripts/relay_botany.gd").tuft(f,Y*.136,.28,1,26)
			else:
				Field.surface(f,Color("297774"),Field.GLAZE)
				f.turned(Vector3.ZERO,[Vector2(0,.008),Vector2(.081,0),Vector2(.091,.003),Vector2(.093,.015),
					Vector2(.112,.037),Vector2(.123,.066),Vector2(.125,.104),Vector2(.119,.137),
					Vector2(.098,.181),Vector2(.071,.207),Vector2(.062,.232),Vector2(.066,.253),
					Vector2(.076,.272),Vector2(.074,.279),Vector2(.063,.278),Vector2(.055,.255),Vector2(.051,.232)],40)
				Field.surface(f,Color("143130"),Field.GLAZE)
				f.turned(Vector3.ZERO,[Vector2(0,.024),Vector2(.077,.03),Vector2(.111,.078),
					Vector2(.107,.123),Vector2(.089,.173),Vector2(.054,.21),Vector2(.051,.232)],40,Basis.IDENTITY,true)
				rim(W,Y*.276,Y,.074,.0041)
				for j in 4:
					Field.surface(f,Color("d5deb3"),Field.GLAZE)
					f.ring(Y*(.138+j*.011),Y,.1185-j*.0052,.0026,40,5)
				for j in 16:
					var turn:=Basis(Y,TAU*j/16.)
					f.paint(Color("bca25c"),.32,.44)
					f.panel(turn.z*.126+Y*.092,Vector2(.019,.019),turn*Basis(Z,PI*.25))
		C.COIL,C.LENS,C.GYRO:
			if id==C.GYRO:
				band(D,0,.035,.114)
				for j in 3:rim(M if j<2 else W,Y*.151,Vector3(.85*j,.45*j-1.,.81),.15-j*.021,.013)
				f.paint(T,.2,.24,1.2)
				f.ball(Y*.151,Vector3.ONE*.062,18,9)
			elif id==C.LENS:
				optic(Y*.079-Z*.074,.079,.093)
			else:
				band(D,0,.211,.072)
				for j in 12:rim(W.lightened(.14*(j%2)),Y*(.023+.015*j),Y,.079,.009)
				for y in [.014,.201]:band(B,y,.013,.096)
				band(M,.214,.043,.051)
				band(D,.257,.002,.044)
		C.GEL,C.CIRCUIT,C.BOOK,C.MAP,C.LOG,C.TAPE,C.TABLET:
			var colour:Color={C.GEL:Color("b6382f"),C.CIRCUIT:G,C.BOOK:W,C.MAP:L,C.LOG:A,C.TAPE:B,C.TABLET:D}[id]
			var w:=.128 if id in [C.BOOK,C.MAP,C.GEL] else .209
			var h:=.287 if id in [C.BOOK,C.MAP] else .162
			var d:=.069 if id!=C.LOG else .14
			var bound:=id in [C.BOOK,C.MAP]
			if bound:
				Field.binding(f,id-C.BOOK,colour,w,h,d)
				return
			box(colour,0,h*.5,0,w,h,d)
			box(D,0,h*.585,d*.5,w*.88,h*.64,.004)
			var code:int={C.GEL:35,C.LOG:40,C.TAPE:41,C.TABLET:42,C.CIRCUIT:39}[id]
			var face:=d*.5+.0024
			if id in [C.CIRCUIT,C.TABLET]:
				Print.face(f,code,Vector3(-.026,.095,face),.115,.095)
				for j in 7:
					box(T if j<5 else B,.055,.061+.011*j,face,.039,.005,.002,.74 if j<5 else 0.)
				for i in 5:box(B,.063,.159,(i-2)*.009,.053,.008,.004)
				for i in 3:
					cyl(M,Vector3(.045+.016*i,.023,.034),Z*.003,.006)
				box(Color("15222b"),-.037,.024,.035,.105,.019,.003)
				for j in 20:box(B,-.081+j*.0045,.024,.037,.0018,.014,.001)
			elif id==C.GEL:
				Print.face(f,code,Vector3(0,.094,face),.098,.096)
				for i in 15:box(P,(i-7)*.007,.019,.035,.004,.017,.001)
			else:
				for s in [-1.,1.]:
					var spindle:=Vector3(w*.22*s,h*.6,d*.5)
					cyl(M,spindle,Z*.009,h*.19)
					cyl(D,spindle+Z*.009,Z*.004,h*.11)
					for j in 6:
						var rot:=Basis(Z,j*TAU/6.)
						f.paint(B,.37,.71)
						f.box(spindle+rot.y*.012+Z*.013,Vector3(.005,.01,.002),rot)
				Print.face(f,code,Vector3(0,.023,d*.5+.0013),.112,.039)
			for side in [-1.,1.]:
				for y in [.015,h-.015]:
					var pin:=Vector3((w*.5-.012)*side,y,d*.5)
					cyl(M,pin,Z*.0014,.0033,-1.,0.,10)
					f.paint(D,.53)
					f.panel(pin+Z*.00145,Vector2(.005,.001),Basis(Z,.8*side))
		C.BOX:
			box(B,0,.195,0,.52,.39,.39,0.,Basis.IDENTITY,Field.ENAMEL)
			for s in [-1.,1.]:
				box(A,.205*s,.205,0,.051,.41,.422,0.,Basis.IDENTITY,Field.ENAMEL)
				box(M,.205*s,.239,.217,.071,.1,.031)
			for y in [.041,.365]:box(D,0,y,0,.573,.074,.438,0.,Basis.IDENTITY,Field.RUBBER)
			box(P,-.031,.208,.196,.212,.146,.005,0.,Basis.IDENTITY,Field.PAPER)
			Print.face(f,43,Vector3(-.031,.208,.199),.201,.139)
			for side in [-1.,1.]:
				box(D,.205*side,.238,.234,.052,.079,.006)
				box(M,.205*side,.251,.238,.039,.047,.006)
				box(B,.205*side,.237,.242,.028,.009,.006)
				var grip:=Vector3(.28*side,.228,0)
				for a in [-1.,1.]:
					box(B,.267*side,.228,.083*a,.052,.041,.027)
					cyl(M,grip+Z*.083*a,X*.012*side,.011)
				Field.surface(f,D,Field.RUBBER)
				f.rod(grip-Z*.082,grip+Z*.082,.014,-1.,16)
		C.TOOL:
			cyl(B,Y*.046-X*.184,X*.23,.046,.042)
			for j in 5:rim(A,Vector3(-.166+.038*j,.046,0),X,.042,.005)
			cyl(M,Y*.046+X*.042,X*.152,.019)
			cyl(D,Y*.046+X*.194,X*.051,.026,.021,0.,6)
			for i in 9:
				var turn:=Basis(X,TAU*i/9.)
				Field.surface(f,D,Field.RUBBER)
				f.bevel(Vector3(-.071,.046,0)+turn.z*.043,Vector3(.194,.011,.006),turn,.001)
			for j in 4:rim(B,Vector3(.052+j*.009,.046,0),X,.022,.0036)
			cyl(M,Y*.046+X*.244,X*.009,.018,.013,0.,6)
			cyl(B,Y*.046+X*.253,X*.016,.009,-1.,0.,6)
		C.PILLOW:
			preload("res://scripts/relay_bedding.gd").pillow(f,Field.CLOTH)
