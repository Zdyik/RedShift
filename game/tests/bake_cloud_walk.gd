extends SceneTree
## Rebuild the suspension walk, wing court and wet ledge as three instanced
## resources. Simplify only at authoring time, never while crossing a tile.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const U := Vector3.UP
const Z := Vector3.BACK
const WOOD := 0
const DECK := 1
const STONE := 2
const BRONZE := 3
const LAMP := 4
const BROCADE := 5
const FLYING := 6
const HANGING := 7
const LEAF := 8
const RELIEF := 9
var f: Forge
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	rng.seed=287952
	for part in ["walk","hall","ledge"]:
		f=Forge.new()
		match part:
			"walk": _walk()
			"hall": _hall()
			"ledge": _ledge()
		var mesh:=f.mesh()
		var path:="res://worlds/jing/materials/cloud_%s.res"%part
		print("CLOUD ",part," ",f._idx.size()/3," faces ",mesh.get_aabb())
		if ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)!=OK:
			quit(1)
			return
	quit()

func _wood(tone: String="7c3427") -> void:
	f.paint(Color(tone),.48,.0,.0,WOOD)

func _cast(tone: String="af864b") -> void:
	f.paint(Color(tone),.38,.7,.0,BRONZE)

func _stone(tone: String="aba698") -> void:
	f.paint(Color(tone),.78,.0,.0,STONE)

func _walk() -> void:
	# Each end laps onto the bank. The top at 30 mm matches the original
	# collision and the reduced-width scarf joints do not alter clearance.
	for i in 91:
		var x:=(i-45)*.312
		var tint:=Color("916746").lightened(.07*sin(i*7.8))
		tint.a=(.5+(i*5)%9)/9.
		f.paint(tint,.57,0.,0.,DECK)
		f.board(Vector3(x,-.034+rng.randf_range(-.002,.002),0),Vector3(3.56,.128,.306),Basis(U,-PI*.5),.016)
		_cast("604e35")
		for s: float in [-1.,1.]:
			var p:=Vector3(x+rng.randf_range(-.047,.047),.026,s*1.329)
			f.rod(p,p+U*.009,.021,.017,7)
	_wood("452d23")
	for z: float in [-1.33,-.44,.44,1.33]:
		f.bevel(Z*z-U*.295,Vector3(28.35,.414,.28),Basis.IDENTITY,.031)
	for i in 15:
		var p:=X*((i-7)*2.)
		f.board(p-U*.623,Vector3(4.27,.315,.335),Basis(U,PI*.5),.027)
	# Mirror the walk with a half-turn so the two masts frame opposite
	# shores. All cloth hangs outboard of the collision envelopes.
	for side: float in [-1.,1.]:
		var turn:=Basis(U,PI if side<0. else 0.)
		f.at=Transform3D(turn,Z*(1.64*side))
		_rail()
		for s: float in [-1.,1.]: _bearing(s)
		# Pennant mesh follows the prevailing valley wind, so both tails
		# stream east-southeast regardless of which end carries the mast.
		f.at=Transform3D(Basis.IDENTITY,turn*Vector3(-12.,0,2.02))
		_mast(8.4,side)
	f.at=Transform3D.IDENTITY

func _rail() -> void:
	for i in 15:
		var p:=X*(i*2.-14.)
		_wood()
		f.bevel(p+U*.417,Vector3(.183,1.41,.183),Basis.IDENTITY,.017)
		_cast("80603a")
		for h: float in [.113,.907,1.068]:
			f.bevel(p+U*h,Vector3(.202,.079,.202),Basis.IDENTITY,.01)
		_cast()
		f.turned(p,[Vector2(.124,1.09),Vector2(.154,1.14),Vector2(.141,1.18),
			Vector2(.072,1.2),Vector2(.057,1.26),Vector2(.084,1.32),Vector2(.064,1.38),Vector2(.005,1.455)],10)
		if (i-1)%3==0:
			_cast("503e30")
			f.rod(p+U*1.2,p+U*2.29,.044,.038,9)
			_cast()
			f.turned(p,[Vector2(.059,2.125),Vector2(.111,2.19),Vector2(.091,2.23),
				Vector2(.044,2.25),Vector2(.062,2.325),Vector2(.0,2.46)],8)
			if i>1: _chain(p-X*6.+U*2.16,6.,.895)
		if i==14: continue
		var mid:=p+X
		_wood("8e3928")
		f.board(mid+U*.983,Vector3(1.86,.123,.157),Basis.IDENTITY,.021)
		f.bevel(mid+U*.387,Vector3(1.86,.133,.113),Basis.IDENTITY,.013)
		f.bevel(mid+U*.144,Vector3(1.86,.078,.098),Basis.IDENTITY,.008)
		# A pierced key fret with a recessed painted insert framed by the
		# two return strokes. No opaque filler behind the outer half-bays.
		for s: float in [-1.,1.]:
			_wood("602c25")
			f.box(mid+Vector3(.651*s,.678,0),Vector3(.057,.475,.074))
			f.box(mid+Vector3(.381*s,.676,0),Vector3(.057,.475,.074))
			f.box(mid+Vector3(.511*s,.594,0),Vector3(.229,.054,.064))
			f.box(mid+Vector3(.513*s,.521,0),Vector3(.05,.135,.064))
			f.box(mid+Vector3(.514*s,.268,0),Vector3(.051,.19,.056),Basis(Z,s*.72))
			f.box(mid+Vector3(.383*s,.268,0),Vector3(.051,.19,.056),Basis(Z,-s*.72))
			_cast("9e784d")
			f.box(mid+Vector3(0,.693,.018*s),Vector3(.407,.407,.034),Basis(Z,PI*.25))
		_wood("66221b")
		f.box(mid+U*.693,Vector3(.354,.354,.083),Basis(Z,PI*.25))
		_cast()
		for s: float in [-1.,1.]:
			var center:=mid+Vector3(.0,.693,s*.046)
			f.ring(center,Z,.103,.011,12,5)
			f.ball(center,Vector3(.066,.066,.031),10,4)
			for n in 4:
				var b:=Basis(Z,PI*.5*n)
				f.box(center+b.y*.147,Vector3(.052,.052,.013),Basis(Z,PI*.25))
		_wood("652e25")
		f.bevel(mid-U*.28,Vector3(2.0,.382,.31),Basis.IDENTITY,.022)
		f.paint(Color.WHITE,.6,0.,0.,BROCADE)
		f.panel(mid+Vector3(0,-.28,.157),Vector2(1.79,.244),Basis.IDENTITY,0,Vector2(1,4))

func _chain(p: Vector3, span: float, sag: float) -> void:
	# Interlocking elliptical links. The eye's long axis is tangent to the
	# drape, alternate links roll 90 degrees around it.
	_cast("5f503c")
	var base:=f.at
	var n:=roundi(span/.094)
	for i in n:
		var t:=(i+.5)/n
		var point:=p+Vector3(span*t,-4.*t*(1.-t)*sag,0)
		var turn:=Basis(Z,atan2((8.*t-4.)*sag,span))*Basis(X,.32+PI*.5*(i%2))
		f.at=base*Transform3D(turn.scaled_local(Vector3(1.89,1.,1.)),point)
		f.ring(Vector3.ZERO,Z,.033,.009,8,4)
	f.at=base

func _bearing(s: float) -> void:
	# Stone shoes are recessed into the rim. The four overhanging courses
	# become longer and narrower towards the deck, leaving an open centre.
	for i in 5:
		_stone("89857a" if i%2==0 else "726e61")
		f.bevel(Vector3(s*(13.88+.165*i),-.71-.77*i,0),Vector3(3.13,.752,1.43-.087*i),Basis.IDENTITY,.055)
	for i in 4:
		var run:=3.34+i*1.71
		var head:=14.43-run
		var y:=-3.27+.745*i
		_wood("663426")
		# Mortised through the bearer below, with a swept tip under the
		# next tier and a bronze sleeve proud of the weather face.
		f.bevel(Vector3(s*(14.43-run*.5),y,0),Vector3(run,.371,.45),Basis.IDENTITY,.038)
		_wood("783924")
		var elbow:=Vector3(s*(head-.44),y+.19,0)
		f.bevel(elbow,Vector3(1.35,.301,.447),Basis(Z,-s*.42),.041)
		_cast("7c5934")
		f.bevel(Vector3(s*(head-1.),y+.451,0),Vector3(.19,.354,.48),Basis(Z,-s*.42),.027)
		_wood("482c23")
		var seat:=Vector3(s*(head+.246),y+.339,0)
		f.bevel(seat,Vector3(.66,.424,.63),Basis.IDENTITY,.045)
		f.bevel(seat+U*.218,Vector3(.9,.096,.79),Basis.IDENTITY,.019)
		_cast()
		f.rod(seat+Z*.302,seat+Z*.337,.091,.073,10)
	# Tie both bearer assemblies into the longitudinal beam above.
	_wood("4e3025")
	f.bevel(Vector3(9.18*s,-2.07,0),Vector3(9.71,.37,.34),Basis(Z,-.35*s),.03)

func _mast(h: float, side: float) -> void:
	var p:=U*h
	_wood("482620")
	f.rod(-U*.648,p,.119,.058,12)
	_cast()
	f.turned(p,[Vector2(.076,-.29),Vector2(.146,-.13),Vector2(.067,-.077),
		Vector2(.115,.04),Vector2(.052,.117),Vector2(.0,.593)],12)
	for y: float in [.28,1.17,h-.62,h-2.26,h-4.22]:
		var r:=.119-.056*y/h+.016
		f.rod(U*y,U*(y+.149),r,r,12)
	var bar:=U*(h-3.48)
	_cast("695039")
	f.rod(bar-Z*.16*side,bar+Z*.61*side,.042,.052,8)
	f.rod(bar+Z*.49*side,bar+Z*.49*side-U*.26,.019,.019,6)
	_lamp(bar+Z*.49*side-U*.703,.92)
	_ribbon(p-U*.44,7.36,.59)
	_ribbon(p-U*2.13,4.46,.39)

func _lamp(p: Vector3, size: float) -> void:
	var base:=f.at
	f.at=base*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),p)
	_cast("68482d")
	for s: float in [-1.,1.]:
		f.turned(U*(.366*s),[Vector2(.108,-.105),Vector2(.191,-.07),Vector2(.286,-.043),
			Vector2(.286,.004),Vector2(.189,.052),Vector2(.085,.122)],8,Basis(X,PI if s<0. else 0.))
	f.paint(Color("f4bc69"),.68,0.,0.,LAMP)
	f.turned(Vector3.ZERO,[Vector2(.18,-.344),Vector2(.23,-.24),Vector2(.23,.236),Vector2(.18,.349)],8)
	_cast("614732")
	for i in 8:
		var p0:=Basis(U,TAU*i/8.).x*.23
		f.rod(p0-U*.349,p0+U*.349,.014,.014,5,false)
	_cast("aa814d")
	f.rod(-U*.45,-U*.68,.031,.044,7)
	f.at=base

func _ribbon(p: Vector3, length_m: float, width: float) -> void:
	var seed:=rng.randf_range(0.,TAU)
	f.paint(Color.WHITE,.64,.0,.0,FLYING)
	var frame:=Basis(U,-.454)
	for i in 39:
		var t:=i/38.
		var x:=length_m*t
		var bend:=sin(x*1.51+seed)*.28*t
		for j in 6:
			var u:=j/5.
			var end_cut:=-.61*(1.-absf(2.*u-1.))*pow(t,9.)
			var fold:=.068*sin(9.2*u+x)
			var at:=Vector3(.071+x+end_cut,-t*length_m*.219-u*width*(1.-.52*t),bend+fold)
			var n:=Vector3(-.34*t*cos(x*1.51+seed),.51*cos(9.2*u+x),1.).normalized()
			var k:=f._pos.size()
			f._v(p+frame*at,frame*n,Vector2(.756+.238*u,t),Vector2(t,seed))
			if i>0 and j>0: _sheet(k,6)

func _sheet(k: int, stride: int) -> void:
	var a:=k-stride-1
	f._idx.append_array(PackedInt32Array([a,a+stride,k,k,a+1,a]))

func _hall() -> void:
	# The east and west halls face south. At the approach from the bridge
	# the long elevation is edge-on, so carry the hanging lamps around both
	# corners. Clear the central calligraphy, doors and the two spring banks.
	for s: float in [-1.,1.]:
		f.at=Transform3D.IDENTITY
		var front:=Vector3(s*6.29,5.87,5.68)
		_pendant(front,1.66)
		_pendant(Vector3(s*10.94,5.82,5.66),1.08)
		_banner(Vector3(s*3.59,5.79,5.75),.84,3.24)
		var side:=Basis(U,s*PI*.5)
		f.at=Transform3D(side,Vector3(11.*s,0,-3.))
		for x: float in [-6.2,6.2]: _pendant(Vector3(x,6.09,.86),1.41)
		for x: float in [-3.5,3.5]: _banner(Vector3(x,6.,.495),1.14,4.08)
		# Bell-shaped mounts and a weathered bronze sun dial above the
		# side windows, visible from the full length of the walk.
		var dial:=Vector3(0,4.46,.44)
		_cast("46534c")
		f.rod(dial-Z*.24,dial,.96,.91,32)
		_cast()
		for r: float in [.36,.69,.92]: f.ring(dial,Z,r,.042,36,6)
		for j in 16:
			var b:=Basis(Z,j*PI*.125)
			f.bevel(dial+b.y*.798,Vector3(.094,.156,.061),b,.017)
			f.rod(dial+b.y*.51,dial+b.y*.584,.047,.0,7)
		f.ball(dial,Vector3(.226,.226,.151),16,7)
		f.at=Transform3D(Basis.IDENTITY,Vector3(s*4.57,.046,8.24))
		_urn()
	f.at=Transform3D(Basis.IDENTITY,Vector3(10.1,0,10.56))
	_mast(8.84,1.)
	f.at=Transform3D.IDENTITY
	# Paving follows the front steps and wraps around the first turn from
	# the bridge. Stop short of the spring mouth on the southeast side.
	for row in 8:
		var z:=4.58+row*.861
		for col in 17:
			var x:=(col-8)*1.42
			if Vector2(x,z).length()>14.7 or (z>8.6 and x>1.7 and x<6.95):continue
			if (z<5.98 and absf(x)<3.41) or (row<3 and absf(x)>11.): continue
			_stone(["a69e8b","9c9487","ada89c","b6af9f"][rng.randi()%4])
			f.bevel(Vector3(x,-.025+rng.randf_range(-.004,.004),z),Vector3(1.403,.142,.848),Basis.IDENTITY,.019)
	for side: float in [-1.,1.]:
		for i in 5:
			for j in 3:
				_stone("a29a8a" if (i+j)%2 else "aaa08d")
				f.bevel(Vector3(side*(11.98+i*.979),-.017,j*1.04-1.04),Vector3(.965,.131,1.026),Basis.IDENTITY,.018)
		for i in 6:
			_stone()
			var width:=2.765 if i>=3 else 2.251
			f.bevel(Vector3(side*(13.428-width*.5),-.02,1.994+.858*i),Vector3(width,.126,.844),Basis.IDENTITY,.019)

func _pendant(hook: Vector3, size: float) -> void:
	_cast("6f5737")
	f.rod(hook,hook+U*.35,.021,.021,6)
	f.rod(hook,hook-Z*.72,.044,.043,7)
	_lamp(hook-U*(.459*size),size)

func _banner(p: Vector3, width: float, height: float) -> void:
	_cast()
	f.rod(p-X*(width*.63),p+X*(width*.63),.043,.043,10)
	for s: float in [-1.,1.]:
		f.rod(p+X*(s*width*.361),p+X*(s*width*.361)+U*.363,.021,.021,6)
	f.paint(Color.WHITE,.66,.0,.0,HANGING)
	var seed:=p.x*3.3
	for i in 15:
		var t:=i/14.
		for j in 13:
			var u:=j/12.
			var lead:=absf(u-.5)*.597*pow(t,7.)
			var q:=u*18.8+seed+sin(5.*t)*.355
			var k:=f._pos.size()
			var normal:=Vector3(-.633*cos(q),0.,1.).normalized()
			f._v(p+Vector3((u-.5)*width,-height*t+lead,.046*sin(q)),normal,Vector2(.756+.238*u,t),Vector2(t,seed))
			if i>0 and j>0: _sheet(k,13)

func _urn() -> void:
	# Lidded bronze incense tripod, with an openwork smoke vent. This is
	# distinct from the burning coal braziers elsewhere in Jing.
	_stone()
	f.turned(Vector3.ZERO,[Vector2(.89,-.115),Vector2(.865,.115),
		Vector2(.757,.138),Vector2(.751,.209),Vector2(.0,.212)],12)
	f.paint(Color("587064"),.48,.7,.0,RELIEF)
	var start:=f._pos.size()
	f.turned(Vector3.ZERO,[Vector2(.0,.501),Vector2(.49,.568),Vector2(.664,.72),
		Vector2(.706,1.002),Vector2(.617,1.137),Vector2(.557,1.157),
		Vector2(.56,1.22),Vector2(.736,1.259),Vector2(.703,1.344),Vector2(.535,1.392)],32)
	f.turned(Vector3.ZERO,[Vector2(.579,1.54),Vector2(.547,1.609),Vector2(.426,1.75),
		Vector2(.211,1.816),Vector2(.018,1.844)],32)
	for i in range(start,f._pos.size()):
		var h:=f._pos[i].y-.046
		f._uv2[i]=Vector2(((i-start)%33)*.1875,(1.39-h)/.889 if h<1.5 else (1.844-h)/.304)
	_cast("4a6257")
	for i in 3:
		var d:=Basis(U,TAU*i/3.).z
		f.rod(d*.548+U*.186,d*.462+U*.669,.08,.141,10)
	_cast("b58e54")
	for ring: Vector2 in [Vector2(.67,.736),Vector2(.698,.967),Vector2(.692,1.328),Vector2(.568,1.573)]:
		f.ring(U*ring.y,U,ring.x,.029,32,6)
	for i in 28:
		var b:=Basis(U,TAU*i/28.)
		f.rod(b.x*.545+U*1.372,b.x*.554+U*1.559,.024,.019,6)
		f.ball(b.x*.689+U*.856,Vector3(.058,.068,.058),6,4)
	f.turned(Vector3.ZERO,[Vector2(.169,1.8),Vector2(.108,1.898),
		Vector2(.149,1.963),Vector2(.106,2.08),Vector2(.0,2.216)],16)
	for s: float in [-1.,1.]:
		f.ring(X*(s*.676)+U*1.238,Z,.21,.047,18,6)

func _ledge() -> void:
	# Local z points into the void. Stems root well inside the lip, curl
	# over it at different depths and split into lighter side runners.
	for i in 21:
		var root:=Vector3(rng.randf_range(-1.63,1.63),-.23,-1.08)
		var drop:=rng.randf_range(1.26,4.86)+(2.4 if i%7==0 else 0.)
		var reach:=rng.randf_range(.13,1.19)
		var phase:=rng.randf_range(0.,TAU)
		var prev:=root
		var count:=ceili(drop*4.5)+6
		for j in count:
			var t:=float(j+1)/count
			var v:=clampf(t*count/6.,0.,1.)
			var depth:=maxf(t*count-6.,0.)/(count-6.)
			var p:=root+Vector3(.253*sin(phase+t*8.)+.458*t*cos(phase),
				.498*sin(v*PI*.796)-drop*depth,(1.07+reach)*v+.137*sin(t*12.))
			f.paint(Color("564733"),.84)
			f.rod(prev,p,.026-.018*t,.024-.018*t,5,false)
			for s: float in [-1.,1.]:
				var tip:=p+Vector3(s*rng.randf_range(.105,.36),rng.randf_range(-.076,.211),.096)
				f.paint(Color("79753e"),.8)
				f.rod(p,tip,.009,.004,4,false)
				for k in 3:
					var dir:=Vector3(s*cos(k*2.1+phase),.32-depth*1.1,.83+sin(phase+k*1.67))
					_leaf(tip,dir.normalized()*rng.randf_range(.15,.398)*(1.-.31*depth),depth)
			prev=p

func _leaf(p: Vector3, d: Vector3, depth: float) -> void:
	var side:=d.cross(Vector3(.12,.96,.34)).normalized()*d.length()*.332
	var n:=side.cross(d).normalized()
	f.paint(Color(["647135","8c9138","a99b4a","657433","4d562c"][rng.randi()%5]).darkened(.37*depth),.72,.0,.0,LEAF)
	for i in 3:
		var t:=[.0,.42,1.][i] as float
		for j in 3:
			var w:=j-1.
			var pos:=p+d*t+side*w*(1. if i==1 else .041)
			pos-=U*t*t*d.length()*.41+n*.038*(absf(w) if i==1 else 0.)
			var k:=f._pos.size()
			f._v(pos,(n+side*w*4.).normalized(),Vector2(t,w),Vector2(depth,t))
			if i>0 and j>0: _sheet(k,3)
