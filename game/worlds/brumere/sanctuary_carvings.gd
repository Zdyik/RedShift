extends "minster_lights.gd"
## Reuse the stone cutters' two-centre arches on the furniture. All bays,
## capitals and seats share meshes between parishes. Dimensions in metres.
var sockets:Array[Vector4]=[]
const TILE:=Vector2(8.,0.)
const VELVET:=Vector2(10.,0.)
const PEWTER:=Vector2(11.,0.)
const WIDTH:=6.48
const HALF:=3.15
const SPRING:=15.32
const CROWN:=25.12
const RETURNS:=[-17.43,-9.66,-4.99,.19,5.93,11.668,20.37]
var _span:=Vector2(-WIDTH,WIDTH)
var _left:=Vector2(-HALF,HALF)
var _right:=Vector2(-HALF,HALF)

func support()->ArrayMesh:
	pivot=Vector2(ASHLAR,0.)
	turned(Vector3.ZERO,[Vector2(.827,-.035),Vector2(.827,.174),Vector2(.779,.231),
		Vector2(.727,.231),Vector2(.727,.59),Vector2(.642,.694)],12)
	pivot=Vector2(MOULD,0.)
	turned(Vector3.ZERO,[Vector2(.632,.681),Vector2(.661,.704),Vector2(.68,.746),
		Vector2(.674,.78),Vector2(.623,.808),Vector2(.6,.851),Vector2(.635,.89),
		Vector2(.608,.924),Vector2(.479,.974),Vector2(.471,6.28),
		Vector2(.65,6.44),Vector2(.807,6.73),Vector2(.81,6.827),
		Vector2(.866,6.91),Vector2(.864,7.08),Vector2(.58,7.16)],16)
	for j in 12:
		var d:=X.rotated(Y,j*TAU/12.)
		var thick:=j%3==0
		var r:=.167 if thick else .11
		var foot:=d*.483
		pivot=Vector2(ASHLAR,j)
		turned(foot,[Vector2(r+.061,.76),Vector2(r+.045,.885),
			Vector2(r,.99),Vector2(r,6.18),Vector2(r+.027,6.223),
			Vector2(r+.031,6.276),Vector2(r,6.302),Vector2(r+.118,6.58)],10)
		pivot=Vector2(MOULD,j)
		var base:=d*.592+Y*6.32
		for s:float in BOTH:
			var tip:=d*.193+Y*.346+d.cross(Y)*s*.112
			rod(base,base+tip,.064,.044,6)
			ball(base+tip,Vector3(.087,.116,.094),7,4)
		if thick:
			pivot=Vector2(BRASS,0.)
			ring(foot+Y*6.228,Y,r+.026,.017,10,4)
	return Mason._seal(self)

# One half-bay of a pointed arcade, mirrored over its keystone. Include
# the stone above the soffit so no rectangular beam can show through.
func arcade()->ArrayMesh:
	var section:=[]
	for s:float in BOTH:
		var r:=[Vector3(2.71,.0,COVE),Vector3(2.71,.344,ASHLAR),
			Vector3(2.79,.419,MOULD),Vector3(2.857,.402,MOULD),Vector3(2.9,.319,COVE),
			Vector3(3.,.317,ASHLAR),Vector3(3.061,.491,MOULD),Vector3(3.16,.528,MOULD),
			Vector3(3.253,.42,ASHLAR),Vector3(3.305,.313,COVE)]
		if s<0.:r.reverse()
		for a:Vector3 in r:
			if s>0. and a.y==0.:continue
			section.append(Vector3(a.x,a.y*s,a.z))
	_arch(Vector3.ZERO,0.,1.33,17,section)
	pivot=Vector2(ASHLAR,0.)
	for s:float in BOTH:
		var prev:=s*HALF*X
		for j in range(1,18):
			var t:=j*PI/51.
			var a:=Vector3(s*HALF*(2.*cos(t)-1.),HALF*sin(t)*1.33/.8660254,0.)
			for side:float in BOTH:
				var delta:=Z*.305*side
				Mason._face(self,prev+delta,a+delta,Vector3(a.x,5.65,delta.z),
					Vector3(prev.x,5.65,delta.z),Z*side)
			prev=a
	pivot=Vector2(MOULD,1.)
	box(Y*5.43,Vector3(6.3,.24,.888))
	box(Y*5.16,Vector3(6.3,.094,.734))
	for j in 18:
		box(Vector3((j-8.5)*.35,5.011,0.),Vector3(.169,.217,.753))
	return Mason._seal(self)

# The four webs are the upper envelope of two intersecting pointed
# barrel vaults. The diagonal ribs sample the same groin as the lining.
func _web(a:float,c:float)->Vector3:
	var t:=minf(absf(a),absf(c))
	var rise:=sqrt(maxf(0.,(1.-t)*(3.+t)/3.))
	var u:=(a+1.)*.5
	var ends:=_left.lerp(_right,u)
	return Vector3(lerpf(_span.x,_span.y,u),SPRING+(CROWN-SPRING)*rise-.267*(a*a+c*c),lerpf(ends.x,ends.y,(c+1.)*.5))

func vault()->ArrayMesh:
	_bay()
	return Mason._seal(self)

# The internal arcade and the transept use different bay lengths. Skew
# each web between the actual two pairs of capitals. Neighbouring webs
# must share an edge even where the outer wall changes width.
func aisles()->ArrayMesh:
	for s:float in BOTH:
		for j in 6:
			_span=Vector2(6.48,9.68 if j==0 else 12.5)*s
			_left=Vector2(-17.43+j*6.3,-17.43+(j+1)*6.3)
			_right=Vector2(RETURNS[j],RETURNS[j+1])
			_bay()
		for j in [3,4]:
			_span=Vector2(12.5,19.61)*s
			_left=Vector2(RETURNS[j],RETURNS[j+1])
			_right=_left
			_bay()
	return Mason._seal(self)

func _bay()->void:
	const N:=12
	for sx:float in BOTH:
		for sz:float in BOTH:
			pivot=Vector2(ASHLAR,0.)
			for j in N:
				var a:=sx*sin(j*PI/(2.*N))
				var u:=sx*sin((j+1)*PI/(2.*N))
				for k in N:
					var c:=sz*sin(k*PI/(2.*N))
					var v:=sz*sin((k+1)*PI/(2.*N))
					Mason._face(self,_web(a,c),_web(u,c),_web(u,v),_web(a,v),-Y)
			for end:Vector2 in [Vector2.ZERO,Vector2(sx,0.),Vector2(0.,sz),Vector2(sx*.56,0.)]:
				if end.x==0. and end.y>0.:continue
				var root:=Vector2(sx,sz)
				var last:=_web(sx,sz)
				for j in range(1,N+1):
					var q:=root.lerp(end,1.-cos(j*PI/(2.*N)))
					var pt:=_web(q.x,q.y)
					pivot=Vector2(MOULD,j)
					var r:=.106 if end.x!=0. and end.y==0. and absf(end.x)<.8 else .189
					rod(last,pt,r,r,9,false)
					pivot=Vector2(BRASS,0.)
					rod(last-Y*r*.85,pt-Y*r*.85,.036,.036,6,false)
					last=pt
				if absf(end.x)<.9 and end!=Vector2.ZERO:
					ball(last-Y*.17,Vector3(.244,.212,.244),9,5)
	pivot=Vector2(BRASS,0.)
	var centre:=_web(0.,0.)
	ball(centre-Y*.073,Vector3(.463,.363,.463),14,7)
	for j in 10:
		ball(centre-Y*.171+X.rotated(Y,TAU*j/10.)*.418,Vector3.ONE*.142,7,4)

func _taper(p:Vector3,h:float)->void:
	pivot=Vector2(BRASS,0.)
	turned(p,[Vector2(.097,0.),Vector2(.091,.03),Vector2(.043,.053),
		Vector2(.028,.208),Vector2(.066,.233),Vector2(.092,.285),Vector2(.061,.308)],10)
	# A shallow flared drip pan and a moulded socket.
	pivot=Vector2(BRASS,1.)
	turned(p,[Vector2(.059,.284),Vector2(.093,.308),Vector2(.096,.318),
		Vector2(.092,.32),Vector2(.064,.311),Vector2(.054,.316),Vector2(.05,.333)],16)
	ring(p+Y*.316,Y,.093,.005,16,5)
	rod(p+Y*.313,p+Y*.33,.054,.05,16)
	sockets.append(Vector4(p.x,p.y+.326,p.z,h-.306))

func _spire(p:Vector3,height:float)->void:
	pivot=Vector2(RAISED,1.)
	turned(p,[Vector2(.125,0.),Vector2(.13,.087),Vector2(.091,.192),
		Vector2(.107,height*.43),Vector2(.062,height*.69),Vector2(.016,height)],8)
	pivot=Vector2(BRASS,1.)
	ring(p+Y*height*.413,Y,.098,.019,10,4)
	ball(p+Y*height,Vector3.ONE*.036,6,4)

func chandelier()->ArrayMesh:
	pivot=Vector2(IRON,0.)
	rod(Y*1.839,Y*16.8,.039,.039,8,false)
	for h:float in [-.113,.114]:
		ring(Y*h,Y,1.504,.042,44,7)
		pivot=Vector2(BRASS,h)
		ring(Y*h,Y,1.546,.014,44,5)
		pivot=Vector2(IRON,0.)
	for j in 24:
		var d:=Z.rotated(Y,j*TAU/24.)
		pivot=Vector2(IRON,0.)
		ring(d*1.5,d,.106,.019,10,5)
		if j%2:continue
		var p:=d*1.506
		rod(p-Y*.162,p+Y*.18,.039,.04,6)
		if j%6==0:
			rod(p+Y*.108,Y*2.023,.027,.027,6)
			for k in 7:
				var q:=(p+Y*.108).lerp(Y*2.023,k/7.)
				ring(q,d.cross(Y),.064,.016,8,4)
		_taper(p+Y*.143,.66)
	pivot=Vector2(BRASS,0.)
	turned(Vector3.ZERO,[Vector2(.033,1.57),Vector2(.223,1.84),Vector2(.273,1.87),
		Vector2(.221,2.09),Vector2(.119,2.264),Vector2(.173,2.336)],12)
	return Mason._seal(self)

func candelabrum()->ArrayMesh:
	pivot=Vector2(BRASS,0.)
	turned(Vector3.ZERO,[Vector2(.319,0.),Vector2(.323,.092),Vector2(.237,.119),
		Vector2(.213,.248),Vector2(.091,.358),Vector2(.061,1.143),
		Vector2(.142,1.26),Vector2(.141,1.321),Vector2(.072,1.411),
		Vector2(.054,1.852),Vector2(.161,1.897)],12)
	_taper(Y*1.859,.689)
	for j in 6:
		var d:=Z.rotated(Y,j*TAU/6.)
		var p:=d*.257+Y*1.564
		pivot=Vector2(BRASS,0.)
		rod(Y*1.289,p,.033,.022,7)
		_taper(p,.543+.081*cos(j*17.))
	return Mason._seal(self)

# One bay of the reredos, repeated on stepped cills. +Z faces the congregation.
func shrine()->ArrayMesh:
	pivot=Vector2(OAK,0.)
	box(Y*2.74,Vector3(1.429,5.47,.368))
	pivot=VELVET
	bevel(Y*2.609+Z*.204,Vector3(1.092,3.008,.071))
	_arch(Z*.163+Y*.733,3.309,1.84,12,[Vector3(.508,.12,RAISED),
		Vector3(.508,.223,BRASS),Vector3(.538,.261,RAISED),
		Vector3(.557,.208,OAK),Vector3(.604,.225,BRASS),
		Vector3(.619,.297,RAISED),Vector3(.693,.242,OAK)])
	for s:float in BOTH:
		var col:=X*s*.678+Z*.349
		pivot=Vector2(RAISED,0.)
		rod(col,col+Y*5.79,.113,.089,8)
		for h:float in [.34,.55,3.91,4.06,5.47,5.71]:
			pivot=Vector2(BRASS,0.)
			rod(col+Y*h,col+Y*(h+.079),.141,.119,8)
		_spire(col+Y*5.777,1.43)
		var head:=col+Y*5.325
		var tip:=Z*.349+Y*6.65
		pivot=Vector2(RAISED,0.)
		rod(head,tip,.105,.073,8)
		for i in 6:
			pivot=Vector2(BRASS,0.)
			var start:=head.lerp(tip,(i+.5)/6.)
			rod(start,start+Vector3(.127*s,.214,.076),.057,.009,6)
	_spire(Y*6.57+Z*.341,.659)
	pivot=Vector2(BRASS,0.)
	for h:float in [.234,.63,5.39]:
		box(Y*h+Z*.21,Vector3(1.426,.073,.264))
	ring(Y*4.274+Z*.317,Z,.235,.022,20,5)
	for j in 8:
		var d:=Y.rotated(Z,j*TAU/8.)
		var p:=Y*2.782+Z*.283
		rod(p+d*.16,p+d*(.46 if j%2 else .682),.041,.009,6)
	ring(Y*2.782+Z*.283,Z,.21,.039,18,5)
	for j in 4:
		_taper(Vector3((j-1.5)*.311,.668,.285),.57+.062*sin(12.76*j))
	return Mason._seal(self)

func organ()->ArrayMesh:
	pivot=Vector2(OAK,1.)
	box(Vector3(0,2.53,-.412),Vector3(3.855,5.08,.32))
	for y:float in [.14,.42,1.241,1.387]:
		bevel(Y*y,Vector3(4.101,.211,1.016),Basis.IDENTITY,.037)
	for i in range(-8,9):
		var span:=float(absi(i))/8.
		var p:=X*.212*i+Y*1.383+Z*(.064+.198*span)
		var h:=3.44+2.516*span+.791*cos(PI*i*.25)
		pivot=PEWTER
		turned(p,[Vector2(.034,0.),Vector2(.097,.561),Vector2(.095,.691),
			Vector2(.112,.732),Vector2(.111,.813),Vector2(.095,.855),
			Vector2(.095,h),Vector2(.099,h+.037)],12)
		pivot=Vector2(IRON,0.)
		box(p+Y*.844+Z*.092,Vector3(.119,.081,.019))
		pivot=Vector2(BRASS,0.)
		ring(p+Y*(h-.062),Y,.099,.013,12,5)
		if i%4==0:
			var stanchion:=Vector3(i*.212,0.,.445)
			pivot=Vector2(RAISED,0.)
			rod(stanchion,stanchion+Y*.99,.056,.061,8)
			_spire(stanchion+Y,1.111)
	for s:float in BOTH:
		var p:=X*1.933*s+Z*.216
		pivot=Vector2(OAK,0.)
		bevel(p+Y*4.11,Vector3(.318,8.19,.584))
		_spire(p+Y*8.19,1.433)
		for y:float in [1.49,3.55,7.979]:
			pivot=Vector2(BRASS,0.)
			box(p+Y*y,Vector3(.391,.146,.658))
	return Mason._seal(self)

func table()->ArrayMesh:
	pivot=Vector2(MOULD,0.)
	bevel(Y*.114,Vector3(4.67,.229,1.41),Basis.IDENTITY,.033)
	bevel(Y*.649,Vector3(4.44,.97,1.23))
	bevel(Y*1.182,Vector3(4.849,.21,1.548),Basis.IDENTITY,.041)
	pivot=VELVET
	box(Y*1.303,Vector3(3.74,.037,1.513))
	for s:float in BOTH:
		pivot=VELVET
		box(Y*.832+Z*s*.687,Vector3(3.68,.891,.067))
		pivot=Vector2(BRASS,0.)
		for y:float in [.401,.502,1.207]:
			box(Y*y+Z*s*.728,Vector3(3.718,.027,.023))
		for k in range(-3,4):
			var p:=Vector3(k*.52,.842,.731*s)
			for a:float in BOTH:
				for t:float in BOTH:
					var l:=p+X*.191*a
					rod(l,p+Y*t*.25,.014,.014,5)
			ring(p,Z,.109,.017,14,4)
		for k in 3:_taper(Vector3((k*.27+1.31)*s,1.311,0.),.66+.135*k)
	pivot=Vector2(BRASS,0.)
	rod(Y*1.308,Y*3.938,.061,.044,9)
	rod(Y*3.148-X*.639,Y*3.148+X*.639,.043,.043,9)
	for p:Vector3 in [Y*3.938,Y*3.148-X*.639,Y*3.148+X*.639]:
		ball(p,Vector3.ONE*.097,8,5)
	return Mason._seal(self)

func votive()->ArrayMesh:
	pivot=Vector2(IRON,0.)
	for s:float in BOTH:
		for t:float in BOTH:
			var root:=Vector3(s*.683,0.,t*.27)
			turned(root,[Vector2(.081,0.),Vector2(.086,.046),Vector2(.042,.129),
				Vector2(.031,.614),Vector2(.056,.689),Vector2(.042,.85)],8)
			rod(root+Y*.191,Vector3(0,.634,0.),.017,.017,7)
			rod(root+Y*.618,root+Y*.866,.038,.052,9)
		rod(Vector3(s*.685,.635,-.27),Vector3(s*.685,1.249,-.27),.024,.018,8)
	box(Y*.803,Vector3(1.556,.091,.692))
	for j in 3:
		var p:=Vector3(0.,.908+.144*j,.222-.222*j)
		pivot=Vector2(IRON,0.)
		bevel(p-Y*(.028+j*.072),Vector3(1.56,.071+j*.144,.221),Basis.IDENTITY,.009)
		pivot=Vector2(13.,1.)
		for y:float in [.018,.082]:
			rod(p-X*.784+Z*.107+Y*y,p+X*.784+Z*.107+Y*y,.007,.007,8)
		for i in 23:
			var q:=p+X*(i-11.)*.066+Z*.107+Y*.049
			ring(q,Z,.031,.0043,14,5)
			if i%2==1:rod(q-Z*.004,q+Z*.004,.032,.03,14)
		for side:float in BOTH:
			var corner:=p+X*.774*side+Z*.107
			rod(corner-Y*.033,corner+Y*.087,.018,.014,9)
			ball(corner+Y*.092,Vector3.ONE*.021,9,5)
		for i in 9:
			var seed:=float(hash(Vector2i(i,j+45))&65535)/65535.
			var q:=p+X*((i-4.)*.169+.017*sin(87.*seed))+Z*(.019*cos(i*13.+j))+Y*.009
			pivot=Vector2(13.,i)
			turned(q,[Vector2(.048,-.003),Vector2(.064,.007),Vector2(.066,.014),
				Vector2(.059,.016),Vector2(.045,.012),Vector2(.043,.019)],15)
			pivot=Vector2(IRON,0.)
			rod(q,q+Y*.017,.043,.045,14)
			if (i*7+j)%11==3:continue
			var h:=.081+.151*seed+.022*sin(4.54*i+j)
			if (i+j*2)%5==0:h=-.053-.036*seed
			sockets.append(Vector4(q.x,q.y+.016,q.z,h))
	return Mason._seal(self)
