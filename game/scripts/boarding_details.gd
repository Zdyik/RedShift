extends RefCounted
## The walk-up taxi and the escalator entrances use local metres. All
## fittings are parts of shared Forge meshes. No new physics.
const F=preload("res://scripts/relay_forge.gd")
const Print=preload("res://scripts/prop_print.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SKIN:=Color("becbd0")
const BLUE:=Color("356079")
const DARK:=Color("13212f")
const GUN:=Color("475461")
const EDGE:=Color("a1adb7")
const OCHRE:=Color("d98937")
const ICE:=Color("94e4f5")
const LIGHT:=Color("ffebca")
const GLASS:=Color("163b55")
const RAW:=Vector2(999.,999.)
const SEGMENTS:=56

# Height, half width, nose and tail. Continuous loops carry the chine,
# painted belt, window seal, greenhouse, brow and roof over one profile.
const STATIONS:=[
	Vector4(.071,.97,-1.91,1.99),Vector4(.103,1.16,-2.14,2.16),
	Vector4(.26,1.39,-2.441,2.37),Vector4(.34,1.47,-2.54,2.43),
	Vector4(.381,1.49,-2.59,2.47),Vector4(.417,1.51,-2.65,2.51),
	Vector4(.569,1.547,-2.77,2.56),Vector4(.603,1.56,-2.798,2.59),
	Vector4(.82,1.574,-2.851,2.622),Vector4(.87,1.577,-2.863,2.63),
	Vector4(.96,1.564,-2.847,2.63),Vector4(1.032,1.552,-2.788,2.615),
	Vector4(1.219,1.515,-2.552,2.547),Vector4(1.261,1.507,-2.488,2.531),
	Vector4(1.31,1.487,-2.427,2.48),Vector4(1.521,1.433,-2.213,2.262),
	Vector4(1.866,1.31,-1.746,1.869),Vector4(2.056,1.231,-1.375,1.605),
	Vector4(2.109,1.187,-1.233,1.519),Vector4(2.163,1.123,-1.091,1.434),
	Vector4(2.209,1.028,-.929,1.333),Vector4(2.241,.874,-.773,1.175),
	Vector4(2.266,.624,-.55,.918)]

static func _point(row:int,q:float)->Vector3:
	var station:Vector4=STATIONS[row]
	var u:=sin(q)
	var v:=-cos(q)
	var width:=station.y*(1.+v*.029)
	return Vector3(signf(u)*pow(absf(u),.7)*width,station.x,lerpf(station.z,station.w,.5+.5*signf(v)*pow(absf(v),.714)))

static func _skin(f:F):
	for i in STATIONS.size()-1:
		match i:
			0,1,4,8,13,17:f.paint(DARK,.38,.37)
			2,6,18:f.paint(EDGE,.27,.71)
			3,5,7:f.paint(BLUE,.33,.31)
			9,12:f.paint(OCHRE,.35,.46)
			14,15,16:f.paint(GLASS,.127,.38,0.,F.GLASS)
			_:f.paint(SKIN,.32,.25)
		var start:=f._pos.size()
		for row:int in [i,i+1]:
			for j in SEGMENTS:
				var angle:=TAU*j/SEGMENTS
				var p:=_point(row,angle)
				var along:=_point(row,angle+.012)-_point(row,angle-.012)
				var up:=_point(mini(STATIONS.size()-1,row+1),angle)-_point(maxi(0,row-1),angle)
				var n:=up.cross(along).normalized()
				f._v(p,n,Vector2(angle*1.55,p.y),RAW)
		for j in SEGMENTS:
			var a:=start+j
			var b:=start+(j+1)%SEGMENTS
			f._idx.append_array(PackedInt32Array([a,b,a+SEGMENTS,b,b+SEGMENTS,a+SEGMENTS]))
	for row:int in [0,STATIONS.size()-1]:
		var base:=f._pos.size()
		var normal:=-Y if row==0 else Y
		f.paint(GUN if row==0 else SKIN,.39,.29)
		f._v(Y*STATIONS[row].x,normal,Vector2.ZERO,RAW)
		for j in SEGMENTS:
			var v:=_point(row,TAU*j/SEGMENTS)
			f._v(v,normal,Vector2(v.x,v.z),RAW)
			var a:=base+j+1
			var b:=base+(j+1)%SEGMENTS+1
			f._idx.append_array(PackedInt32Array([base,b,a] if row==0 else [base,a,b]))

static func _doors(f:F,s:float):
	# Mullions pick up each loop of the glass, right down through the
	# shut line to the running board. Both doors face the gap in the fans.
	for a:float in [.86,1.392,1.85,2.34]:
		var first:=6 if a>1. and a<2. else 13
		for i in range(first,19):
			var p:=_point(i,a*s)
			var q:=_point(i+1,a*s)
			f.paint(DARK,.37,.18)
			f.rod(p,q,.05 if i>=13 else .013,-1.,8,false)
			if i>=13:
				f.paint(EDGE,.27,.67)
				f.rod(p+X*s*.039,q+X*s*.039,.017,-1.,7,false)
	var face:=Basis(Y,s*PI*.5)
	var handle:=Vector3(s*1.553,1.12,.372)
	f.paint(DARK,.39,.14)
	f.bevel(handle,Vector3(.409,.126,.051),face,.009)
	f.paint(EDGE,.26,.69)
	for side:float in [-1.,1.]:
		var pin:=handle+Z*.141*side
		f.rod(pin,pin+face.z*.074,.037,.023,10)
	f.bevel(handle+face.z*.072,Vector3(.336,.047,.046),face,.008)
	# Painted check band follows the same longitudinal curves as the
	# shut line. Keep a narrow strip clear at either end of each door.
	f.paint(DARK,.38,.28)
	for i in 11:
		var z:=(i-5)*.066-.181
		var y:=1.031+.033*(1. if i%2 else -1.)
		var v:=(z+.103)/2.733
		var t:=signf(v)*pow(absf(v),1./.714)
		var width:=lerpf(1.564,1.552,(y-.96)/.072)
		f.panel(Vector3(s*(width*(1.+t*.029)*pow(1.-t*t,.35)+.009),y,z),Vector2(.064,.063),face*Basis(X,-.165))
	var step:=Vector3(s*1.61,.253,.056)
	f.paint(GUN,.44,.63)
	f.bevel(step,Vector3(.512,.117,1.127),Basis.IDENTITY,.022)
	f.paint(DARK,.67,.02)
	for j in 5:f.box(step+Vector3(s*(.059+j*.039),.061,0),Vector3(.022,.011,1.063))
	f.paint(ICE,.41,.12,1.26)
	f.panel(step+face.z*.257,Vector2(.981,.027),face)
	for end:float in [-1.,1.]:
		var p:=Vector3(s*1.17,.079,end*1.339)
		f.paint(GUN,.34,.61)
		f.rod(p-Y*.292,p+Y*.182,.116,.147,12)
		f.paint(EDGE,.28,.74)
		f.rod(p-Y*.156,p-Y*.055,.126,-1.,12)
		f.paint(DARK,.71,.06)
		f.bevel(p-Y*.291,Vector3(.407,.094,.629),Basis.IDENTITY,.017)
		# Two tapered outriggers carry each nacelle and its exposed
		# hydraulic lines. They stop at the inner wall of the duct.
		for k:float in [-1.,1.]:
			var root:=Vector3(s*1.119,.657,end*1.63+k*.352)
			var tip:=Vector3(s*1.581,.643,end*1.63+k*.352)
			f.paint(GUN,.4,.53)
			f.bevel((root+tip)*.5,Vector3(.597,.288,.176),Basis.IDENTITY,.027)
			f.paint(EDGE,.31,.73)
			f.rod(root+Y*.161,tip+Y*.163,.032,-1.,8)
		# Follow the rounded end with independent lamp segments.
		for k in 5:
			var angle:=s*(.103+k*.071)
			if end>0.:angle=PI-angle
			var lens:=_point(9,angle)
			var lateral:=(_point(9,angle+.01)-_point(9,angle-.01)).normalized()
			var n:=Y.cross(lateral)
			var b:=Basis(-lateral,Y,n)
			f.paint(DARK,.39,.18)
			f.bevel(lens,Vector3(.176,.184,.094),b,.018)
			f.paint(EDGE,.31,.75)
			f.bevel(lens+n*.042,Vector3(.145,.12,.032),b,.006)
			f.paint(LIGHT if end<0. else Color("ff5132"),.17,.13,1.71)
			f.bevel(lens+n*.059,Vector3(.125,.086,.024),b,.004)

# Set the rotor vanes below the lip and the protective cross-stays above
# it. A centre shaft, fastened hub and bell mouth remain visible from above.
static func _fan(f:F,c:Vector3,s:float):
	f.paint(GUN,.39,.61)
	f.turned(c,[Vector2(.804,-.205),Vector2(.808,-.172),Vector2(.811,.082),Vector2(.848,.161),Vector2(.936,.205)],32,Basis.IDENTITY,true)
	f.paint(SKIN,.35,.29)
	f.turned(c,[Vector2(.817,-.205),Vector2(.956,-.191),Vector2(1.058,-.122),
		Vector2(1.089,-.083),Vector2(1.096,.052),Vector2(1.068,.11),
		Vector2(1.024,.173),Vector2(.978,.205),Vector2(.931,.205)],32)
	f.paint(DARK,.38,.38)
	f.rod(c-Y*.037,c+Y*.037,1.099,-1.,32,false)
	f.paint(ICE,.32,.17,1.37)
	f.ring(c+Y*.148,Y,.842,.021,32,5)
	f.paint(EDGE,.31,.68)
	f.ring(c+Y*.205,Y,.937,.012,32,5)
	f.paint(OCHRE,.39,.53)
	f.ring(c-Y*.197,Y,.838,.027,32,5)
	for k in 12:
		var a:=TAU*k/12.
		var arm:=Basis(Y,a)
		var blade:=arm*Basis(Y,s*.258)*Basis(X,s*.312)
		# Spin only the vanes below the fixed stays. SPIN_Y takes an XZ
		# shaft centre in mesh coordinates and needs no per-frame script.
		f.pivot=Vector2(c.x,c.z)
		f.paint(GUN if k%2 else DARK,.36,.42,.46,F.SPIN_Y)
		f.bevel(c+arm*X*.474-Y*.06,Vector3(.605,.035,.127),blade,.007)
		f.paint(OCHRE,.31,.54,.46,F.SPIN_Y)
		f.box(c+arm*X*.474-Y*.06+blade.x*.251,Vector3(.029,.038,.125),blade)
		f.pivot=Vector2.INF
		var rim:=c+arm*X*1.073
		f.paint(GUN,.35,.62)
		f.bevel(rim,Vector3(.072,.212,.157),arm,.012)
		f.paint(EDGE,.27,.74)
		f.rod(rim+arm.x*.033,rim+arm.x*.045,.031,-1.,6)
		var bolt:=c+arm*X*.993+Y*.201
		f.rod(bolt-Y*.024,bolt+Y*.006,.019,-1.,6)
		if k%3==0:
			f.paint(BLUE,.35,.41)
			f.bevel(c+arm*Vector3(.526,.094,0),Vector3(.737,.068,.093),arm,.013)
			f.paint(EDGE,.24,.71)
			f.rod(c+arm*Vector3(.251,.132,0),c+arm*Vector3(.846,.132,0),.012,-1.,7,false)
		if k%3==1:
			f.paint(ICE,.28,.09,.97)
			f.ring(c,Y,1.098,.012,5,4,-a-.121,-a+.121)
	f.paint(DARK,.43,.38)
	f.rod(c-Y*.19,c+Y*.129,.247,.223,24)
	f.paint(EDGE,.32,.68)
	f.rod(c+Y*.129,c+Y*.174,.215,.194,24)
	f.paint(BLUE,.32,.26)
	f.rod(c+Y*.174,c+Y*.2,.167,.159,24)
	f.paint(OCHRE,.23,.71)
	f.rod(c+Y*.198,c+Y*.227,.091,.073,12)
	f.paint(DARK,.33,.41)
	for i in 6:
		var p:=c+Basis(Y,i*TAU/6.)*X*.131+Y*.199
		f.rod(p,p+Y*.016,.017,-1.,6)

static func shuttle()->Mesh:
	var f:=F.new()
	_skin(f)
	for s:float in [-1.,1.]:
		_doors(f,s)
		for z:float in [-1.,1.]:_fan(f,Vector3(2.36*s,.62,1.63*z),s*z)
		var trim:=Vector3(.721*s,2.252,.157)
		f.paint(GUN,.39,.47)
		f.bevel(trim,Vector3(.149,.096,1.553),Basis.IDENTITY,.017)
		f.paint(EDGE,.29,.71)
		for k in 11:
			f.box(trim+Vector3(0,.047,(k-5)*.117),Vector3(.135,.026,.042),Basis(X,.3))
	# Backlit, checker-striped roof identification beacon.
	f.paint(DARK,.36,.39)
	f.bevel(Vector3(0,2.282,0),Vector3(1.074,.083,.402),Basis.IDENTITY,.017)
	f.paint(OCHRE,.31,.17,.72)
	f.bevel(Vector3(0,2.386,0),Vector3(1.019,.167,.309),Basis.IDENTITY,.027)
	f.paint(DARK,.47,.1)
	for s:float in [-1.,1.]:
		for i in 14:
			f.box(Vector3((i-6.5)*.064,2.386+.032*(1. if i%2 else -1.),s*.156),Vector3(.062,.062,.006))
	return f.mesh()

static func _deck_key(f:F,p:Vector3,digit:int):
	f.paint(BLUE,.41,.21)
	f.bevel(p,Vector3(.057,.052,.023),Basis.IDENTITY,.004)
	f.paint(LIGHT,.37,.16,.82)
	var q:=p+Z*.012
	if digit>6:
		f.panel(q,Vector2(.027,.005))
		if digit==7:f.panel(q,Vector2(.005,.027))
		return
	# Deck numbers 0 through 6, standard seven-segment order.
	var mask:int=[63,6,91,79,102,109,125][digit]
	for k in 7:
		if (mask & (1<<k))==0:continue
		if k in [0,3,6]:
			f.panel(q+Y*(.016 if k==0 else (-.016 if k==3 else .0)),Vector2(.019,.0038))
		else:
			f.panel(q+Vector3(.01 if k<3 else -.01,.008 if k in [1,5] else -.008,0),Vector2(.0038,.012))

static func _reader(f:F):
	var keep:=f.at
	f.at=Transform3D(Basis(Y,-PI*.5),Vector3(-4.55,0,.84))
	f.paint(GUN,.4,.61)
	f.bevel(Y*.044,Vector3(.737,.089,.492),Basis.IDENTITY,.014)
	f.paint(DARK,.4,.37)
	f.bevel(Y*.12,Vector3(.647,.103,.428),Basis.IDENTITY,.018)
	f.bevel(Y*.695,Vector3(.57,1.107,.322),Basis.IDENTITY,.041)
	f.paint(BLUE,.4,.29)
	f.bevel(Vector3(0,.59,.164),Vector3(.478,.769,.05),Basis.IDENTITY,.01)
	for side:float in [-1.,1.]:
		f.paint(SKIN,.39,.33)
		f.bevel(Vector3(side*.276,.687,0),Vector3(.056,1.153,.369),Basis.IDENTITY,.011)
		f.paint(EDGE,.32,.71)
		for dir:float in [-1.,1.]:
			var anchor:=Vector3(side*.316,.089,dir*.185)
			f.rod(anchor,anchor+Y*.018,.025,-1.,6)
		f.paint(OCHRE,.33,.42)
		f.box(Vector3(side*.276,.73,.185),Vector3(.017,.844,.009))
	for j in 7:
		var point:=Vector3(0,.296+j*.043,.191)
		f.paint(DARK,.5,.18)
		f.panel(point,Vector2(.346,.022))
		f.paint(EDGE,.36,.68)
		f.box(point+Vector3(0,.009,.009),Vector3(.339,.006,.02),Basis(X,.24))
	# Ticket feed, status strip and moulded finger recess.
	f.paint(DARK,.44,.32)
	f.bevel(Vector3(0,.781,.209),Vector3(.418,.157,.047),Basis.IDENTITY,.009)
	f.paint(EDGE,.34,.64)
	f.bevel(Vector3(0,.729,.234),Vector3(.392,.023,.109),Basis.IDENTITY,.004)
	f.paint(ICE,.3,.14,1.26)
	f.panel(Vector3(0,.796,.234),Vector2(.327,.012))
	f.at=f.at*Transform3D(Basis(X,-.391),Vector3(0,1.246,.088))
	f.paint(SKIN,.34,.34)
	f.bevel(Vector3.ZERO,Vector3(.742,.619,.217),Basis.IDENTITY,.035)
	f.paint(GUN,.39,.58)
	f.bevel(Z*.111,Vector3(.714,.587,.036),Basis.IDENTITY,.007)
	f.paint(DARK,.37,.24)
	f.bevel(Z*.133,Vector3(.67,.548,.024),Basis.IDENTITY,.005)
	for s:float in [-1.,1.]:
		var screw:=Vector3(s*.305,.241,.145)
		f.paint(EDGE,.35,.67)
		f.rod(screw,screw+Z*.008,.011,-1.,8)
		f.paint(DARK,.41,.23)
		f.panel(screw+Z*.009,Vector2(.014,.004),Basis(Z,s*.331))
	Print.display(f,13,Vector3(-.068,.114,.146),.437,.205)
	for j in 7:
		f.paint(LIGHT if j==0 else ICE,.32,.07,1.14 if j==0 else .45)
		f.panel(Vector3(.178,.188-j*.026,.146),Vector2(.016,.016))
		f.panel(Vector3(.236,.188-j*.026,.146),Vector2(.066,.006))
	var key:=Vector3(-.222,-.133,.158)
	f.paint(GUN,.35,.37)
	f.bevel(key,Vector3(.177,.162,.032),Basis.IDENTITY,.006)
	f.paint(OCHRE,.36,.12,.51)
	f.bevel(key+Z*.018,Vector3(.15,.134,.031),Basis.IDENTITY,.006)
	f.paint(DARK,.43,.12)
	f.panel(key+Vector3(-.021,0,.034),Vector2(.017,.091))
	f.panel(key+Vector3(.011,.037,.034),Vector2(.048,.017))
	f.panel(key+Vector3(.008,.005,.034),Vector2(.042,.014))
	for j in 3:
		for i in 3:
			_deck_key(f,Vector3(-.079+.068*i,-.071-j*.063,.156),j*3+i)
	var reader:=Vector3(.208,-.132,.146)
	f.paint(EDGE,.33,.75)
	f.rod(reader,reader+Z*.024,.089,.084,24)
	f.paint(DARK,.41,.05)
	f.rod(reader+Z*.024,reader+Z*.029,.076,-1.,24)
	f.paint(ICE,.27,.18,1.27)
	for i in 3:f.ring(reader+Vector3(.027,0,.032),Z,.025+.019*i,.004,12,5,-.91,.91)
	f.at=keep

static func berth()->Mesh:
	var f:=F.new()
	_reader(f)
	var flat:=Basis(X,-PI*.5)
	for i in 64:
		var turn:=Basis(Y,i*TAU/64.)
		var centre:=turn*Vector3(0,.011,4.037)
		f.paint(GUN if i%2 else BLUE,.44,.46)
		f.box(centre,Vector3(.362,.019,.447),turn)
		f.paint(EDGE,.36,.67)
		for s:float in [-1.,1.]:
			var bolt:=centre+turn*Vector3(s*.144,.009,.166)
			f.rod(bolt,bolt+Y*.007,.018,-1.,6)
		f.paint(DARK,.47,.26)
		for k in 3:
			f.panel(centre+turn*Vector3((k-1)*.078,.011,0),Vector2(.039,.272),turn*flat*Basis(Z,-.23))
		if i%4==0:
			f.paint(OCHRE,.43,.14,.61)
			f.panel(turn*Vector3(0,.014,3.517),Vector2(.078,.25),turn*flat)
	for s:float in [-1.,1.]:
		for dir:float in [-1.,1.]:
			var shoe:=Vector3(1.17*s,.004,1.339*dir)
			f.paint(GUN,.36,.64)
			f.bevel(shoe,Vector3(.73,.046,.971),Basis.IDENTITY,.009)
			f.paint(DARK,.54,.16)
			f.box(shoe+Y*.026,Vector3(.583,.017,.856))
			f.paint(LIGHT,.32,.07,.85)
			for side:float in [-1.,1.]:
				f.panel(shoe+Vector3(side*.319,.024,0),Vector2(.022,.626),flat)
	# The physical rails at both sides of the berth already have collision.
	# Sleeve their upper edge and add inset grilles and access catches.
	for j in 3:
		var rot:=Basis(Y,PI*.5*j)
		for i in (8 if j==1 else 6):
			var p:=Vector3(-6.+i*2.,0,8.) if j==0 else (Vector3(5.,0,-7.+2.*i) if j==1 else Vector3(-6.+i*2.,0,-8.))
			f.at=Transform3D(rot,p)
			f.paint(GUN,.38,.45)
			f.bevel(Vector3(0,.512,-.084),Vector3(1.88,.757,.043),Basis.IDENTITY,.008)
			f.paint(DARK,.51,.14)
			for k in 4:
				f.box(Vector3(0,.36+k*.093,-.109),Vector3(1.472,.042,.017))
			f.paint(EDGE,.34,.67)
			f.box(Vector3(.956,.577,0),Vector3(.083,1.132,.197))
			f.bevel(Vector3(.956,1.229,0),Vector3(.158,.243,.282),Basis.IDENTITY,.015)
	return f.mesh()

static func gate()->Mesh:
	var f:=F.new()
	for lane:float in [-1.,1.]:
		var p:=Z*lane*2.-X*.576
		f.paint(GUN,.43,.59)
		f.bevel(p,Vector3(1.141,.028,3.728),Basis.IDENTITY,.006)
		f.paint(DARK,.58,.13)
		for j in 8:
			f.box(p+Vector3(-.46+j*.086,.012,0),Vector3(.039,.012,3.536))
		f.paint(OCHRE,.42,.35)
		for j in 42:
			f.box(p+Vector3(.387,.017,(j-20.5)*.086),Vector3(.316,.014,.049))
		for s:float in [-1.,1.]:
			f.paint(EDGE,.31,.73)
			f.rod(p+Z*s*1.764+Y*.01,p+Z*s*1.764+Y*.032,.05,-1.,8)
	# Short triangular return under each handrail, key-operated stop,
	# direction lamp and rubber trim. The lanes remain unobstructed.
	for side:float in [-1.,0.,1.]:
		var base:=Z*side*4.03
		f.paint(GUN,.41,.58)
		f.bevel(base+Vector3(-.204,.527,0),Vector3(.529,1.051,.278),Basis.IDENTITY,.047)
		f.paint(DARK,.53,.18)
		f.bevel(base+Vector3(-.266,.731,0),Vector3(.471,.414,.316),Basis.IDENTITY,.045)
		f.paint(SKIN,.35,.26)
		f.rod(base+Vector3(-.197,1.032,-.151),base+Vector3(-.197,1.032,.151),.269,-1.,24)
		f.paint(DARK,.48,.06)
		f.ring(base+Vector3(-.197,1.032,0),Z,.253,.055,24,6)
		for dir:float in [-1.,1.]:
			var axle:=base+Vector3(-.197,1.032,.152*dir)
			f.paint(BLUE,.39,.29)
			f.rod(axle,axle+Z*dir*.011,.196,-1.,18)
			f.paint(EDGE,.34,.73)
			f.rod(axle,axle+Z*dir*.021,.096,-1.,16)
			f.paint(DARK,.41,.18)
			f.rod(axle+Z*dir*.021,axle+Z*dir*.024,.047,-1.,6)
		var control:=base+Vector3(-.498,.694,0)
		f.paint(EDGE,.33,.69)
		f.rod(control,control-X*.022,.109,.097,20)
		if side==0.:
			f.paint(Color("e74924"),.37,.17,.63)
			f.rod(control-X*.023,control-X*.064,.054,.081,16)
		else:
			f.paint(DARK,.35,.18)
			f.rod(control-X*.022,control-X*.029,.086,-1.,20)
			var face:=Basis(Y,-PI*.5)
			if side>0.:
				f.paint(Color("76ffe0"),.32,.14,1.58)
				for s:float in [-1.,1.]:
					f.panel(control+Vector3(-.03,0,s*.028),Vector2(.089,.021),face*Basis(Z,-s*.71))
			else:
				f.paint(Color("ff5632"),.32,.13,1.55)
				f.panel(control-X*.03,Vector2(.122,.031),face)
	return f.mesh()
