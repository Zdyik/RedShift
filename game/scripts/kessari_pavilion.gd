extends RefCounted
## The service side faces -Z. All dimensions are local to TeaHouse in metres.
## Keep the landing, counter footprint and serving gap of the playable shift.
const F = preload("res://scripts/relay_forge.gd")
const W = preload("res://scripts/relay_works.gd")
const P = preload("res://scripts/prop_print.gd")
const E = preload("res://scripts/relay_exterior.gd")
const Goods = preload("res://scripts/street_goods.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const FRONT := Basis(Vector3(-1,0,0),Vector3(0,1,0),Vector3(0,0,-1))
const GOLD := Color("d5a466")
const COPPER := Color("995833")
const WALNUT := Color("753d25")
const TEAL := Color("195351")
const INK := Color("13272b")
const AMBER := Color("ffbc68")
const BONE := Color("fae4bf")
const ENAMEL := Vector2(999.,993.)
const LINEN := Vector2(999.,996.)

static func _material(lamps: Array) -> ShaderMaterial:
	return W.lit(lamps, {"air":1., "wear":.12, "grime":.06,
		"shop_print":preload("res://assets/ui/shop_transfer.png"),
		"print_sheet":preload("res://assets/ui/prop_print.png")})

static func dress(host: Node3D, tables: Array, loading = null):
	var casework := F.new(loading,"kessari_shell")
	if not casework.is_cached():
		_canopy(casework)
		_fascia(casework)
		_frame(casework)
		_receiving(casework)
	var frame_mat := _material([[Vector3(-3.41,3.28,-3.12),5.,AMBER,1.47],
		[Vector3(3.41,3.28,-3.12),5.,AMBER,1.47],[Vector3(0,1.37,-3.61),4.5,BONE,1.06],
		[Vector3(-2.28,2.87,3.8),4.83,Color("91dcff"),1.64],[Vector3(2.18,2.91,3.32),4.87,AMBER,1.63]])
	casework.place(host,"TeaPavilion",frame_mat,158.,true,loading).layers |= RingCity.StreetLights.MIRROR
	var shelves := F.new(loading,"kessari_shelves")
	var wall_lamps := []
	for x:float in [-3.,-1.,1.,3.]:
		if not shelves.is_cached(): _pantry(shelves,x)
		wall_lamps.append([Vector3(x,2.52,.38),2.78,Color("ffcf8c"),3.06])
	for s:float in [-1.,1.]:
		if not shelves.is_cached(): _openwork(shelves,s)
		wall_lamps.append([Vector3(4.28*s,2.13,-.91),2.57,AMBER,1.68])
	shelves.place(host,"TeaApothecary",_material(wall_lamps),58.,true,loading)
	var touch := F.new(loading,"kessari_tasting")
	_settings(touch,host,tables)
	touch.place(host,"TeaTasting",_material([[Vector3(-.75,2.07,-7.48),2.12,BONE,1.24],[Vector3(3.,2.07,-6.77),2.32,BONE,1.09],
		[Vector3(-4.,2.07,-6.92),2.32,BONE,1.08]]),35.,true,loading)

# Sweep against the same superellipse as the hull. Each frame has its Z
# axis normal to the skin so reveal widths stay constant around the corners.
static func _rail(a: float, roof: bool) -> Transform3D:
	var w := 7.35 if roof else 5.72
	var d := 3.72 if roof else 2.2
	var power := 2.9 if roof else 3.2
	var p := E._super(a,w,d,power)
	var q := E._super(a+.001,w,d,power)-E._super(a-.001,w,d,power)
	var along := Vector3(q.x,0,-q.y).normalized()
	return Transform3D(Basis(along,Y,along.cross(Y)),Vector3(p.x,0,(-.25 if roof else .3)-p.y))

static func _ribbon(f:F,frames:Array,lo:Vector2,hi:Vector2):
	var k := f._pos.size()
	var u := 0.
	var normal := Vector3(0,lo.x-hi.x,hi.y-lo.y).normalized()
	for i in frames.size():
		var tr:Transform3D=frames[i]
		if i>0: u+=tr.origin.distance_to(frames[i-1].origin)
		for p:Vector2 in [lo,hi]:
			f._v(tr*Vector3(0,p.y,p.x),tr.basis*normal,Vector2(u,p.y),Vector2(999.,999.))
		if i>0:
			var j:=k+2*i
			f._idx.append_array(PackedInt32Array([j-2,j-1,j,j,j-1,j+1]))

static func _canopy(f:F):
	var rim:=[]
	var inside:=[]
	for i in 145:
		var pose:=_rail(TAU*i/144.,true)
		rim.append(pose)
		inside.append(pose.translated_local(-Z*.31))
	f.paint(INK,.27,.48)
	_ribbon(f,rim,Vector2(-.16,3.677),Vector2(.013,4.043))
	f.paint(GOLD,.26,.72)
	_ribbon(f,rim,Vector2(-.162,3.656),Vector2(-.11,3.716))
	_ribbon(f,rim,Vector2(.014,4.016),Vector2(.026,4.063))
	f.paint(AMBER,.38,.1,1.48)
	_ribbon(f,rim,Vector2(-.102,3.719),Vector2(-.089,3.745))
	f.paint(WALNUT,.44,.02,0.,F.TIMBER)
	_ribbon(f,inside,Vector2(0,3.64),Vector2(.152,3.661))
	# Individual rosewood blades turn down over the soffit, with brass
	# shoes on every sixth rib. The middle line clears all three menus.
	for i in 144:
		var a:Transform3D=rim[i]
		var b:Transform3D=rim[i+1]
		var right:=(b.origin-a.origin).normalized()
		var rot:=Basis(right,Y,right.cross(Y))
		var mid:=(a.origin+b.origin)*.5
		var span:=a.origin.distance_to(b.origin)
		var n:=maxi(1,roundi(span/.122))
		for j in n:
			var p:=mid+right*(span*((j+.5)/n-.5))
			f.paint(WALNUT.lightened(.034*(j%3)),.42,.02,0.,F.TIMBER)
			f.box(p+Y*3.875-rot.z*.043,Vector3(span/n*.72,.21,.089),rot*Basis(X,.36))
		f.paint(GOLD if i%6==0 else WALNUT,.38,.38 if i%6==0 else .04)
		f.box(mid+Y*3.737-rot.z*.522,Vector3(.073,.13,.803),rot*Basis(X,.184))

static func _fascia(f:F):
	var frames:=[]
	# Equal chord lengths for the inlaid flutes, even at the flat front.
	var old:=_rail(-.031*PI,false)
	frames.append(old)
	for i in range(1,961):
		var tr:=_rail(PI*(-.031+1.062*i/960.),false)
		var length:=old.origin.distance_to(tr.origin)
		if length<.116 and i<960: continue
		frames.append(tr)
		var mid:=(old.origin+tr.origin)*.5
		var tangent:=(tr.origin-old.origin).normalized()
		var rot:=Basis(tangent,Y,tangent.cross(Y))
		var tilt:=rot*Basis(X,.31)
		f.paint(WALNUT.lightened(.017*((frames.size()*7)%5)),.37,.05,0.,F.TIMBER)
		f.box(mid+rot.z*.179+Y*.534,Vector3(length*.864,.611,.068),tilt)
		if frames.size()%9==0:
			f.paint(GOLD,.27,.76)
			f.box(mid+rot.z*.216+Y*.523,Vector3(.017,.542,.009),tilt)
		old=tr
	f.paint(TEAL,.27,.31)
	_ribbon(f,frames,Vector2(.058,.196),Vector2(.26,.829))
	_ribbon(f,frames,Vector2(.277,.83),Vector2(.353,1.047))
	f.paint(GOLD,.25,.78)
	for band in [[.118,.192,.142,.244],[.291,.798,.318,.847],[.355,1.011,.372,1.046]]:
		_ribbon(f,frames,Vector2(band[0],band[1]),Vector2(band[2],band[3]))
	f.paint(AMBER,.28,.21,1.77)
	_ribbon(f,frames,Vector2(.324,.855),Vector2(.331,.875))
	f.paint(INK,.25,.32)
	_ribbon(f,frames,Vector2(.365,1.045),Vector2(.362,1.102))
	_ribbon(f,frames,Vector2(.362,1.102),Vector2(.286,1.134))
	f.paint(GOLD,.28,.78)
	_ribbon(f,frames,Vector2(.371,1.071),Vector2(.37,1.087))
	# Recessed brass maker's plate in the middle of the fluting.
	var c:=Vector3(0,.563,-2.15)
	var face:=FRONT*Basis(X,.31)
	f.paint(COPPER,.28,.67)
	f.bevel(c,Vector3(.638,.544,.074),face,.028)
	f.paint(INK,.21,.2)
	f.bevel(c+face.z*.04,Vector3(.59,.503,.021),face,.009)
	P.face(f,34,c+face.z*.052,.501,.489,face)

static func _frame(f:F):
	# The illuminated sign over the pavilion has two faces.
	for s:float in [-1.,1.]:
		for x in [2.76,4.36]:
			f.paint(INK,.32,.56)
			f.box(Vector3(x*s,4.72,-1.05),Vector3(.19,1.14,.154))
			f.paint(GOLD,.29,.72)
			f.box(Vector3(x*s,4.46,-1.05),Vector3(.228,.09,.179))
		# The kiosk rests on two built-up piers behind the curved ends.
		var p:=X*5.17*s-Z*.46
		f.paint(INK,.32,.41)
		f.rod(p+Y*.15,p+Y*3.89,.29,.223,20)
		for j in 12:
			var b:=Basis(Y,j*TAU/12.)
			f.paint(WALNUT,.41,.08,0.,F.TIMBER)
			f.box(p+b.z*.265+Y*2.294,Vector3(.099,2.613,.076),b)
		for y in [1.14,1.22,3.48,3.63]:
			f.paint(GOLD,.32,.68)
			f.rod(p+Y*y,p+Y*(y+.046),.325,.328,20)
		f.paint(TEAL,.31,.27)
		f.turned(p,[Vector2(.325,3.38),Vector2(.353,3.548),Vector2(.442,3.708),Vector2(.603,3.83)],24)
		for j in 2:
			var hook:=Vector3(s*(5.13-j*.47),3.75,-2.06-j*.32)
			_shade(f,hook,.576+j*.312,.198-j*.031)
	# A pair of slim brass suspension rods and an enamel housing on each menu.
	var tip:=FRONT*Basis(X,.12)
	for x in [-3.45,0.,3.45]:
		var panel:=Vector3(x,2.98,-2.35)
		for s:float in [-1.,1.]:
			var end:=panel+tip.x*.79*s+tip.y*.588
			f.paint(GOLD,.27,.76)
			f.rod(end,end+Y*.33,.014,-1.,8)
			f.box(panel+tip.y*.593*s,Vector3(2.153,.024,.064),tip)
			f.paint(INK,.28,.41)
			f.box(panel+tip.x*1.064*s,Vector3(.035,1.19,.069),tip)

static func _shade(f:F,hook:Vector3,drop:float,r:float):
	var c:=hook-Y*drop
	f.paint(GOLD,.33,.62)
	f.rod(c,hook+Y*.091,.012,-1.,8)
	f.rod(hook,hook+Y*.066,.068,-1.,12)
	for s:float in [-1.,1.]:
		f.paint(TEAL,.25,.28)
		f.rod(c+Y*s*r*1.07,c+Y*s*r*1.37,.56*r,.36*r,16)
		f.paint(GOLD,.32,.67)
		f.ring(c+Y*s*r*1.174,Y,r*.52,.012,16,5)
	var curve:=[]
	for i in 11:
		var t:=i*.2-1.
		curve.append(Vector2(r*(.54+.45*sqrt(1.-t*t)),r*t*1.14))
	f.paint(Color("ffbd76"),.64,0.,1.51)
	f.turned(c,curve,24)
	f.paint(COPPER,.4,.29)
	for j in 10:
		var b:=Basis(Y,TAU*j/10.)
		var path:=[]
		for point:Vector2 in curve:
			path.append(c+b.z*point.x+Y*point.y)
		f.pipe(path,.005,4)
	f.rod(c-Y*r*1.35,c-Y*r*1.88,.024,.033,9)

# Each bay fits exactly between the pressure jackets. The centre is kept
# low enough to see Yun and the pickup markers through the service queue.
static func _pantry(f:F,x:float):
	var saved:=f.at
	f.at=Transform3D(FRONT,Vector3(x,0,1.29))
	f.paint(WALNUT,.42,.02,0.,F.TIMBER)
	f.bevel(Y*1.941,Vector3(1.255,3.57,.147))
	f.paint(TEAL,.34,.21)
	f.box(Y*1.876+Z*.103,Vector3(1.157,3.199,.082))
	for side in [-1.,1.]:
		f.paint(WALNUT,.46,0.,0.,F.TIMBER)
		f.box(X*side*.6+Y*1.932+Z*.254,Vector3(.07,3.55,.388))
		f.paint(GOLD,.3,.7)
		f.box(X*side*.596+Y*1.94+Z*.45,Vector3(.028,3.44,.016))
		f.paint(AMBER,.34,.04,1.02)
		f.box(X*side*.558+Y*2.156+Z*.184,Vector3(.013,2.154,.063))
	var middle:=absf(x)<2.
	var levels:Array=[.93,1.421,2.724,3.21] if middle else [.93,1.421,1.859,2.295,2.724,3.21]
	for i in levels.size():
		var h:float=levels[i]
		f.paint(WALNUT,.48,.02,0.,F.TIMBER)
		f.bevel(Vector3(0,h-.034,.297),Vector3(1.156,.068,.401),Basis.IDENTITY,.011)
		f.paint(GOLD,.28,.69)
		f.box(Vector3(0,h-.025,.502),Vector3(1.133,.01,.011))
		f.paint(Color("ffc079"),.37,.14,1.74)
		f.box(Vector3(0,h-.071,.44),Vector3(1.107,.015,.036))
		if i==levels.size()-1:continue
		if middle and i==1:
			P.transfer(f,9 if x>0 else 13,Vector3(0,2.026,.152),1.066,1.178)
			for z in [1.44,2.61]:
				f.paint(GOLD,.32,.67)
				f.rod(Vector3(-.54,z,.176),Vector3(.54,z,.176),.024,-1.,10)
			continue
		var ids:=[34,6,7,2,21,1]
		for j in 4:
			var n:=posmod(j+i*2+int(x)+3,6)
			var p:=Vector3(.268*(j-1.5),h,.329)
			var top:=.274+.026*((j/2+i)%3)
			if (i+int(x))%2==0:
				f.paint(INK if j%2 else TEAL,.27,.2)
				f.rod(p,p+Y*top,.115,-1.,16)
				f.paint(GOLD,.32,.69)
				f.rod(p+Y*(top-.027),p+Y*(top+.013),.119,-1.,16)
				f.rod(p,p+Y*.014,.117,-1.,16)
				P.wrap(f,ids[n],p+Y*.035,.117,top-.084,2.08,-1.,9)
			else:
				f.paint(INK,.43,.12)
				f.box(p+Y*top*.5,Vector3(.239,top,.222))
				P.face(f,ids[n],p+Y*top*.5+Z*.112,.213,top-.046)
				f.paint(GOLD,.41,.45)
				f.box(p+Y*top,Vector3(.241,.018,.231))
	f.at=saved

static func _openwork(f:F,side:float):
	var keep:=f.at
	f.at=Transform3D(Basis(Y,PI-side*1.12),Vector3(4.948*side,0,.539))
	# Rounded radial braces behind the end columns.
	for j in 12:
		var x:=(j-5.5)*.109
		f.paint(WALNUT.lightened(.025*(j%3)),.44,0.,0.,F.TIMBER)
		f.box(Vector3(x,2.291,0),Vector3(.083,2.919,.129),Basis(Y,.31*side))
	for y in [1.12,2.47,3.53]:
		f.paint(GOLD,.28,.63)
		f.box(Vector3(0,y,.081),Vector3(1.39,.054,.074))
	f.at=keep

static func _receiving(f:F):
	var hatch:=Vector3(-2.7,1.66,2.6)
	# Locking dogs and a recessed seal around the blue delivery iris.
	f.paint(COPPER,.33,.7)
	f.ring(hatch+Z*.243,Z,1.379,.035,64,6)
	for j in 12:
		var b:=Basis(Z,j*TAU/12.)
		var p:=hatch+b.y*1.372+Z*.235
		f.paint(INK,.33,.49)
		f.bevel(p,Vector3(.263,.384,.146),b,.032)
		f.paint(GOLD,.29,.71)
		f.box(p+b.y*.021+Z*.074,Vector3(.204,.097,.019),b)
		for s:float in [-1.,1.]:
			f.paint(Color("c1c6bc"),.31,.73)
			var a:=p+b.y*.145*s+Z*.07
			f.rod(a,a+Z*.015,.029,-1.,6)
	# Packing cabinets follow the wall. Clear the porter's display and
	# leave the hover cart path (outside z=3.2) completely unobstructed.
	for j in range(-1,5):
		var x:=j*.805+.108
		var z:=2.76-.052*maxf(0.,x-1.)**2
		var b:=Basis(Y,.14*maxf(0.,x-1.))
		var p:=Vector3(x,.857,z)
		f.paint(INK,.4,.52)
		f.bevel(p,Vector3(.791,1.162,.521),b,.034)
		for k in 3:
			var a:=p+b.y*(k-1)*.349+b.z*.274
			f.paint(TEAL,.33,.21)
			f.bevel(a,Vector3(.737,.323,.052),b,.013)
			f.paint(GOLD,.37,.64)
			f.box(a+b.y*.032+b.z*.043,Vector3(.32,.036,.042),b)
			f.paint(AMBER,.38,.1,1.07)
			f.box(a+b.x*.282+b.z*.031,Vector3(.042,.019,.005),b)
		f.paint(WALNUT,.38,.05,0.,F.TIMBER)
		f.box(p+Y*.597,Vector3(.805,.064,.592),b)
		f.paint(GOLD,.31,.62)
		f.box(p+Y*.569+b.z*.291,Vector3(.795,.025,.018),b)
		if j>=3:
			f.paint(INK,.38,.34)
			f.bevel(p+Y*1.338-b.z*.114,Vector3(.774,1.424,.288),b,.026)
			for k in 14:
				f.paint(COPPER,.38,.55)
				f.box(p+Y*(.756+k*.091)+b.z*.035,Vector3(.637,.047,.056),b*Basis(X,-.24))
	# Ceiling conduit and mounting bracket for the original manifest.
	f.paint(INK,.38,.38)
	f.bevel(Vector3(1.05,1.961,2.852),Vector3(1.868,1.243,.104))
	for x in [.269,1.829]:
		f.paint(GOLD,.25,.73)
		f.rod(Vector3(x,2.55,2.845),Vector3(x,3.93,2.845),.033,-1.,9)
	f.paint(AMBER,.48,0.,1.66)
	f.box(Vector3(1.05,2.621,2.863),Vector3(1.801,.034,.056))

# A thin porcelain section, a rolled gold lip, and a separate filled well.
static func _bowl(f:F,p:Vector3,tint:Color):
	f.paint(GOLD,.28,.71)
	f.rod(p,p+Y*.011,.051,.054,24)
	f.paint(tint,.21)
	f.pivot=ENAMEL
	f.turned(p,[Vector2(.047,.008),Vector2(.052,.017),Vector2(.075,.034),
		Vector2(.09,.056),Vector2(.096,.086),Vector2(.106,.108),Vector2(.109,.114)],32)
	f.paint(BONE,.25)
	f.turned(p,[Vector2(.069,.039),Vector2(.085,.058),Vector2(.091,.087),Vector2(.104,.114)],32,Basis.IDENTITY,true)
	f.pivot=Vector2.INF
	f.paint(GOLD,.27,.68)
	f.ring(p+Y*.114,Y,.106,.0033,32,5)
	f.ring(p+Y*.068,Y,.093,.0019,32,4)
	for j in 16:
		var b:=Basis(Y,TAU*j/16.)
		f.ball(p+b.z*.086+Y*.051,Vector3(.004,.012,.0016),6,4,b*Basis(X,.62)*Basis(Z,.41))
	f.paint(Color("ad541a"),.105,.26)
	f.rod(p+Y*.079,p+Y*.091,.089,.094,32)
	f.paint(Color("ffc666"),.25,.16)
	for i in 5:
		f.ball(p+Vector3(.042*cos(2.2*i),.091,.057*sin(i*2.7)),Vector3(.012,.0016,.0042),7,4,Basis(Y,i*2.1))

static func _plate(f:F,p:Vector3,r:float):
	f.paint(TEAL,.22,.09)
	f.rod(p,p+Y*.018,r*.612,r,32)
	f.paint(BONE,.24)
	f.rod(p+Y*.018,p+Y*.023,r,r*.98,32)
	f.paint(GOLD,.25,.65)
	f.ring(p+Y*.024,Y,r*.977,.0025,32,5)
	f.ring(p+Y*.024,Y,r*.735,.0018,32,4)

static func _sweets(f:F,p:Vector3):
	_plate(f,p,.106)
	for i in 3:
		var b:=Basis(Y,i*TAU/3.)
		var c:=p+Y*.024+b.z*.051
		var tint:Color=[Color("e18932"),Color("9aa849"),Color("d56d56")][i]
		f.paint(tint,.5)
		f.rod(c,c+Y*.039,.037,.035,16)
		for k in 9:
			var d:=Basis(Y,TAU*k/9.).z
			f.ball(c+Y*.02+d*.034,Vector3(.007,.02,.007),6,4)
		f.paint(tint.lightened(.23),.41)
		f.ring(c+Y*.039,Y,.026,.0025,16,4)
		for j in 5:
			var petal:=Basis(Y,TAU*j/5.)
			f.ball(c+Y*.04+petal.z*.011,Vector3(.004,.002,.009),6,3,petal)

static func _tin(f:F,p:Vector3,cell:int,h:float):
	f.paint(INK,.31,.19)
	f.rod(p,p+Y*h,.074,-1.,24)
	f.paint(GOLD,.33,.65)
	f.rod(p,p+Y*.014,.075,-1.,24)
	f.rod(p+Y*(h-.018),p+Y*(h+.008),.077,.074,24)
	f.paint(TEAL,.24,.28)
	f.rod(p+Y*(h+.009),p+Y*(h+.011),.065,-1.,24)
	P.wrap(f,cell,p+Y*.021,.075,h-.049,2.48)

static func _settings(f:F,host:Node3D,tables:Array):
	var steam:=[]
	var phases:=[]
	for i in tables.size():
		var p:Vector3=tables[i]+Y*1.095
		f.at=Transform3D(FRONT*Basis(Y,(i-1)*.49-.14),p)
		var cup:=Vector3(-.17,0,.104)
		# Rebuild the vapour instances even when the static ceramics are cached.
		steam.append(Transform3D(Basis.from_scale(Vector3.ONE*.128),f.at*(cup+Y*.115)))
		phases.append(Color(i*.319,.86,0,0))
		if f.is_cached():continue
		_plate(f,cup,.133)
		_bowl(f,cup+Y*.023,TEAL)
		if i==1:_sweets(f,Vector3(.118,0,.122))
		else:
			_plate(f,Vector3(.144,0,.103),.127)
			_bowl(f,Vector3(.144,.023,.103),BONE)
		var vase:=Vector3(-.177,0,-.186)
		f.paint(TEAL,.21,.09)
		f.pivot=ENAMEL
		f.turned(vase,[Vector2(.052,0),Vector2(.076,.049),Vector2(.078,.11),Vector2(.068,.143),
			Vector2(.031,.187),Vector2(.025,.226),Vector2(.033,.25)],24)
		f.pivot=Vector2.INF
		f.paint(GOLD,.28,.71)
		f.ring(vase+Y*.248,Y,.032,.0048,20,5)
		for j in 3:
			var bloom:=vase+Vector3((j-1)*.123,.413+.118*cos(j*2.28+.38*i),.034*sin(3.7*j))
			Goods.flower(f,vase+Y*.234,bloom,[3,5,0][i],j+4*i,.055)
		var mat:=Vector3(.085,0,-.174)
		f.paint(Color("994932"),.82)
		f.pivot=LINEN
		f.bevel(mat+Y*.006,Vector3(.291,.011,.18),Basis.IDENTITY,.003)
		f.pivot=Vector2.INF
		if i!=2:_tin(f,mat+Y*.012,34,.182)
		else:
			for j in 2:
				f.paint(GOLD,.31,.72)
				var tip:=mat+Y*.016+Z*(j-.5)*.059
				f.rod(tip-X*.115,tip+X*.082,.007,.004,8)
				f.ball(tip+X*.094,Vector3(.031,.005,.016),10,5)
	f.at=Transform3D.IDENTITY
	# One small, shared steam mesh. The steam starts at the liquid surface.
	var card:=QuadMesh.new()
	card.size=Vector2(1.65,3.32)
	card.center_offset=Vector3(0,1.64,0)
	F.many(host,"FirstFlush",card,Mats.sm("relay_steam",{"power":.27,"rise":.135,
		"tint":Color("ffe4c7")}),steam,phases,19.,false,.42)
