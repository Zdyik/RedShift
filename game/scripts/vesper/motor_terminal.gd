extends RefCounted
## Public charging court at a grade-separated interchange. All dimensions
## below are block-local. The existing plaza paving is the walking surface.
const Batch=preload("res://scripts/vesper/batch.gd")
const F=preload("res://scripts/relay_forge.gd")
const Plan=preload("res://scripts/vesper/plan.gd")
const Type=preload("res://scripts/vesper/typecase.gd")
const Avenue=preload("res://scripts/vesper/avenue.gd")
const Cars=preload("res://scripts/vesper/motor_body.gd")
const Shop=preload("res://scripts/vesper/street.gd")
const Stock=preload("res://scripts/vesper/street_stock.gd")
const Bed=preload("res://scripts/vesper/rain_bed.gd")
const Pylon=preload("res://scripts/vesper/motor_pylon.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const YARD:=Vector3(136.,.12,136.)
const AXIS:=Vector3(55.,.12,55.)
const FEEDERS:=[Vector3(136.,.12,55.),Vector3(55.,.12,136.)]
const BOOTH:=Vector3(0.,0.,-23.)
const SHELTER:=Vector3(14.8,0.,23.6)
const BAYS:=[-21.6,-17.4,-13.2,-9.,-4.8,4.8,9.,13.2,17.4,21.6]
const ROW:=4.48
const INK:=Color("101c29")
const PANEL:=Color("314353")
const STEEL:=Color("69818d")
const COPPER:=Color("a86438")
const ENAMEL:=Color("bbccc8")
const WHITE:=Color("d6f1ff")
const WARM:=Color("ffca81")
const HONEY:=Color("ffa331")
const ICE:=Color("50efd9")
const CORAL:=Color("fb5233")
static var _courts:={}
static var _leads:={}
static var _feeders:={}
static var _seats:=preload("res://scripts/vesper/public_seat.gd").new()
static var _sign:ShaderMaterial
static var _glass:ShaderMaterial
static var _vendors:={}
static var _fixtures:={}
static var _leaves:ArrayMesh
static var _leaf_skin:ShaderMaterial
enum { FOOD, RETAIL, GOODS, BANNER, LIGHT, RAIL, BEDS, SHADE }
const FIXTURES:=["Night kitchen","Street retail","Freight racks","Dispatch signs","Promenade lights","Safety rails","Rain gardens","Break shelters"]

# The fleet owns the car meshes. Share exact bay transforms between
# visible cars, their collision volumes and the six live charging leads.
static func parked(cell:Vector2i)->Array:
	var vehicles:=[]
	var group:=posmod(hash(cell),8)
	for side in 2:
		var face:=Basis(Y,PI*side)
		for pair in 3:
			var slot:=3*pair+posmod(group+pair+side,3)+side
			var p:Vector3=YARD+X*BAYS[slot]-face.z*ROW
			var kind:=posmod(group*5+pair*2+side,Cars.NAMES.size())
			var colour:=Cars.livery(kind,posmod(hash(cell)>>7,6)+pair+side)
			vehicles.append([Transform3D(face,p),kind,colour])
	return vehicles

static func _mesh(b:Batch,geo:ArrayMesh,where:Vector3,title:String,lod:int)->void:
	var model:=Kit.mi(b.root,geo,Avenue.finish,where,Vector3.ZERO,Vector3.ONE,lod==0)
	model.name=title

static func build(b:Batch,cell:Vector2i,district:int,lod:int,style:int)->void:
	if not Avenue.finish:
		var setup:=Avenue.new()
	_precinct(b,cell,district,lod,style==1)
	if not _courts.has(lod): _courts[lod]=_court(lod)
	_mesh(b,_courts[lod],YARD,"Induction court",lod)
	if style!=1:
		Pylon.build(b,AXIS,cell,district,style,lod)
	if lod<2:
		if not _feeders.has(lod): _feeders[lod]=_feeder(lod)
		var spots:=[]
		for i in 2:
			var axes:=Basis(Y,.5*PI*i)
			var p:Vector3=FEEDERS[i]
			spots.append(Transform3D(axes,p))
			if lod==0:
				_base(b,p,(axes*Vector3(14.82,3.54,4.29)).abs())
				Type.transfer(b.root,"ION   /   GRID",Type.CIVIC,p+Y*2.451+axes.z*2.217,i*.5*PI,4.84,.83,WHITE,"glass",88.)
		F.many(b.root,"Charge substations",_feeders[lod],Avenue.finish,spots,[],0.,lod==0)
	if lod!=0: return
	var cars:=parked(cell)
	var group:=posmod(hash(cell),8)
	if not _leads.has(group): _leads[group]=_cables(cars)
	_mesh(b,_leads[group],YARD,"Connected leads",lod)
	for item in cars:
		Cars.parked_body(b,item[0],item[1])
	_contact(b,district)

static func _cables(cars:Array)->ArrayMesh:
	var f:=F.new()
	for item in cars:
		f.at=item[0]
		f.at.origin-=YARD
		var outlet:=Vector3(0.,1.258,ROW-.511)
		var port:=Cars.socket(item[1])
		f.paint(INK,.58,.16)
		f.pipe([outlet,outlet-Z*.24-Y*.16,outlet-Z*.31-Y*.61,
			Vector3(.382,.285,(port.z+outlet.z)*.5),port+Z*.354-Y*.056,port+Z*.119],.038,7)
		f.paint(HONEY,.31,.23)
		f.rod(port-Z*.043,port+Z*.169,.079,.056,9)
		f.paint(ICE,.23,.17,1.64)
		f.rod(port+Z*.093,port+Z*.126,.072,-1.,9,false)
	return Batch.near_mesh(f)

static func _court(lod:int)->ArrayMesh:
	var f:=F.new()
	_canopy(f,lod)
	_marquee(f,lod)
	_rest(f,lod)
	if lod<2:
		for x:float in BAYS: _charger(f,x,lod)
	return Batch.near_mesh(f)

static func _rest(f:F,lod:int)->void:
	# Two covered waiting areas face the charging bays. The 16 m forecourt
	# between them preserves an unobstructed view of the service pylon.
	for s:float in [-1.,1.]:
		f.at=Transform3D(Basis.IDENTITY,Vector3(s*SHELTER.x,0.,SHELTER.z))
		f.paint(PANEL,.38,.53)
		f.box(Y*4.274,Vector3(13.49,.427,6.91))
		f.paint(ENAMEL,.36,.48)
		f.box(Y*4.56,Vector3(13.726,.161,7.164))
		f.paint(HONEY,.23,.19,1.71)
		f.box(Y*4.356,Vector3(13.553,.149,7.022))
		for sign_x:float in [-1.,1.]:
			var p:=X*sign_x*5.038
			f.paint(STEEL,.43,.56)
			f.box(p+Y*2.058,Vector3(.492,4.116,.708))
			if lod!=0: continue
			f.paint(INK,.46,.39)
			f.bevel(p+Y*.372,Vector3(.647,.744,.925),Basis.IDENTITY,.061)
			for row:float in [-1.,1.]:
				f.paint(PANEL,.31,.57)
				f.rod(p+Y*2.757,p+Y*4.101+Z*row*2.911,.169,.092,7,false)
				f.paint(WHITE,.31,.16,1.57)
				f.box(p+Y*1.735+Z*row*.359,Vector3(.105,1.903,.067))
		if lod==2:continue
		f.paint(INK,.36,.42)
		f.box(Vector3(0.,3.629,3.163),Vector3(10.557,1.191,.276))
		if lod!=0:continue
		for k in 8:
			f.paint(STEEL,.44,.47)
			f.box(Vector3((k-3.5)*1.658,4.664,0.),Vector3(1.548,.093,6.707))
		# Guidance marks are aligned to the walking axis. They stop short
		# of the transverse access lane and the centre of each waiting room.
		for k in 6:
			var p:=Vector3(-s*(SHELTER.x-2.141),.009,-4.716+k*2.343)
			f.paint(ENAMEL,.61,.08)
			f.box(p,Vector3(.112,.019,1.985))
			f.paint(HONEY,.38,.18,.76)
			f.box(p+X*s*.128,Vector3(.054,.021,.377))
	f.at=Transform3D.IDENTITY

static func _canopy(f:F,lod:int)->void:
	# The twin swept roofs drain into the central service spine. Parking
	# modules are independent of the 5.4 m public aisle through the middle.
	f.paint(PANEL,.38,.58)
	f.box(Y*5.35,Vector3(52.,.72,1.28))
	for x:float in [-23.7,-11.1,11.1,23.7]:
		var p:=X*x
		f.paint(STEEL,.36,.63)
		f.box(p+Y*2.64,Vector3(.597,5.28,.98))
		if lod!=0:continue
		f.paint(INK,.43,.37)
		f.bevel(p+Y*.565,Vector3(.98,1.13,1.41),Basis.IDENTITY,.097)
		f.paint(HONEY,.3,.27,.91)
		f.box(p+Y*.97,Vector3(1.,.116,1.436))
		for side:float in [-1.,1.]:
			f.paint(STEEL,.37,.62)
			f.rod(p+Y*3.24,p+Z*side*5.92+Y*6.197,.179,.116,8,false)
			f.paint(ENAMEL,.32,.51)
			f.box(p+Z*side*.49+Y*2.444,Vector3(.34,2.622,.089))
			f.paint(ICE,.27,.14,1.66)
			f.box(p+Z*side*.538+Y*2.427,Vector3(.074,2.54,.049))
	for side:float in [-1.,1.]:
		var face:=Basis(Y,PI if side<0. else 0.)
		f.at=Transform3D(face,Vector3.ZERO)
		var tilt:=Basis(X,-.147)
		var lip:=Vector3(0,6.713,8.9)
		f.paint(STEEL,.39,.54)
		f.box(Vector3(0.,6.062,4.46),Vector3(51.86,.361,9.055),tilt)
		f.paint(INK,.42,.57)
		f.box(lip,Vector3(52.69,.92,.687))
		f.paint(ICE,.22,.12,1.72)
		for s:float in [-1.,1.]:
			f.box(lip+Vector3(s*13.2,-.23,.359),Vector3(26.06,.116,.056))
		if lod==2: continue
		f.paint(ENAMEL,.39,.44)
		f.box(lip+Y*.402,Vector3(52.76,.182,.785))
		f.paint(PANEL,.34,.46)
		f.box(lip+Z*.4+Y*.31,Vector3(12.36,1.756,.401))
		f.paint(INK,.37,.59)
		f.box(lip+Z*.61+Y*.31,Vector3(12.11,1.543,.046))
		for x:float in [-23.7,-11.1,0.,11.1,23.7]:
			f.paint(PANEL,.46,.38)
			f.box(Vector3(x,5.835,4.46),Vector3(.31,.422,8.94),tilt)
		if lod!=0: continue
		# Ribbed roof cassettes and recessed bars. The work lights below
		# are also registered for wet material reflections by Batch.finish.
		for i in 12:
			var x:=(i-5.5)*4.264
			f.paint(PANEL,.37,.63)
			f.box(Vector3(x,6.246,4.46),Vector3(4.087,.073,7.78),tilt)
			f.paint(INK,.4,.5)
			f.box(Vector3(x,5.826,4.58),Vector3(3.73,.14,.469),tilt)
			f.paint(WHITE,.25,.11,1.43)
			f.box(Vector3(x,5.744,4.59),Vector3(3.42,.064,.304),tilt)
		for s:float in [-1.,1.]:
			f.paint(COPPER,.37,.59)
			var pt:=Vector3(s*25.64,5.811,4.39)
			f.rod(pt-tilt.z*4.437,pt+tilt.z*4.437,.139,-1.,9,false)
			f.paint(HONEY,.24,.19,1.77)
			for i in 4:
				f.box(lip+Vector3(s*(23.11+i*.69),.076,.349),Vector3(.254,.345,.049),Basis(Z,-s*.468))
	f.at=Transform3D.IDENTITY

static func _feeder(lod:int)->ArrayMesh:
	var f:=F.new()
	f.paint(INK,.48,.39)
	f.box(Y*1.772,Vector3(14.82,3.544,4.29))
	f.paint(STEEL,.38,.53)
	f.box(Y*3.597,Vector3(15.258,.294,4.702))
	f.paint(HONEY,.29,.16,1.51)
	f.box(Y*3.411,Vector3(14.996,.092,4.44))
	if lod==0:
		for side:float in [-1.,1.]:
			f.paint(PANEL,.39,.45)
			f.box(Vector3(0.,2.451,side*2.161),Vector3(5.467,1.28,.093))
			for x:float in [-6.2,-3.97,3.97,6.2]:
				var p:=Vector3(x,1.69,side*2.15)
				f.paint(STEEL,.41,.57)
				f.bevel(p,Vector3(2.036,3.205,.143),Basis.IDENTITY,.047)
				f.paint(INK,.42,.38)
				for k in 4:
					f.box(p+Vector3(0.,.54+k*.201,side*.091),Vector3(1.455,.137,.053))
				f.box(p+Vector3(.62,.026,side*.12),Vector3(.136,.628,.151))
				f.paint(ICE,.21,.12,1.53)
				f.box(p+Vector3(-.409,.162,side*.086),Vector3(.739,.096,.041))
			for k in 3:
				var r:=X*side*(2.54+1.89*k)
				f.paint(COPPER,.28,.65)
				f.rod(r+Y*3.69,r+Y*4.693,.631,.572,12)
				f.paint(INK,.41,.46)
				for y:float in [4.,4.28,4.56]:
					f.rod(r+Y*y,r+Y*(y+.092),.714,-1.,12)
			f.paint(STEEL,.37,.54)
			f.pipe([Vector3(6.29*side,4.613,0.),Vector3(6.29*side,5.282,0.),
				Vector3(5.941*side,5.638,0.),Vector3(1.132*side,5.638,0.),
				Vector3(.745*side,5.279,0.),Vector3(.745*side,3.628,0.)],.161,8)
	return Batch.near_mesh(f)

static func _charger(f:F,x:float,lod:int)->void:
	var at:=X*x
	f.paint(STEEL,.41,.46)
	f.box(at+Y*1.04,Vector3(.794,2.08,.768))
	f.paint(INK,.46,.35)
	f.box(at+Y*1.56,Vector3(.889,.938,.888))
	f.paint(ICE,.28,.17,1.85)
	f.box(at+Y*2.057,Vector3(.825,.076,.828))
	if lod!=0:return
	f.paint(PANEL,.51,.28)
	f.bevel(at+Y*.173,Vector3(1.14,.346,1.151),Basis.IDENTITY,.066)
	f.paint(COPPER,.3,.56)
	for s:float in [-1.,1.]:
		f.rod(at+X*s*.435+Y*.258,at+X*s*.435+Y*1.394,.072,-1.,7,false)
	for side:float in [-1.,1.]:
		var face:=at+Z*.454*side
		f.paint(STEEL,.45,.36)
		f.box(face+Y*1.719,Vector3(.748,.427,.091))
		f.paint(INK,.22,.42)
		f.box(face+Y*1.719+Z*side*.055,Vector3(.693,.357,.037))
		for i in 6:
			var active:=i<3+posmod(roundi(x*side),4)
			f.paint(ICE if active else STEEL,.24,.13,1.53 if active else .17)
			f.box(face+Vector3((i-2.5)*.102,1.727,side*.081),Vector3(.073,.192,.024))
		f.paint(HONEY,.32,.43)
		f.rod(face+Y*1.258,face+Y*1.258+Z*side*.087,.113,-1.,8)
		# Recessed inductive mat, edge paint and rubber wheel check.
		f.paint(PANEL,.51,.26)
		f.box(at+Z*side*ROW+Y*.005,Vector3(1.43,.012,2.559))
		f.paint(INK,.59,.08)
		f.box(at+Z*side*1.242+Y*.092,Vector3(2.14,.184,.295))
		f.paint(ENAMEL,.48,.22)
		f.box(at+Z*side*7.781+Y*.008,Vector3(2.96,.011,.091))
		f.box(at+Z*side*ROW+X*1.782+Y*.007,Vector3(.086,.011,6.916))
		f.box(at+Z*side*ROW-X*1.782+Y*.007,Vector3(.086,.011,6.916))

static func _marquee(f:F,lod:int)->void:
	# Two cable risers carry a double-faced destination display above
	# a transformer gallery. Its centre stays open as a walk-through.
	f.at=Transform3D(Basis.IDENTITY,BOOTH)
	for s:float in [-1.,1.]:
		var column:=X*s*8.
		f.paint(STEEL,.38,.57)
		f.box(column+Y*12.535,Vector3(1.4,25.07,1.71))
		f.paint(PANEL,.36,.41)
		f.box(column+Y*2.736,Vector3(2.08,5.472,2.037))
		f.paint(HONEY,.26,.18,1.93)
		f.box(column+X*s*.712+Y*14.84,Vector3(.126,17.976,.65))
		f.paint(INK,.42,.49)
		f.box(Vector3(s*17.,2.326,0.),Vector3(14.58,4.652,7.271))
		f.paint(ENAMEL,.41,.26)
		f.box(Vector3(s*17.,4.71,0.),Vector3(16.9,.538,9.261))
		f.paint(HONEY,.26,.18,1.6)
		f.box(Vector3(s*17.,4.615,0.),Vector3(16.936,.115,9.314))
		if lod==0:
			for k in 3:
				var p:=Vector3(s*(11.95+5.*k),0.,0.)
				f.paint(PANEL,.41,.48)
				f.box(p+Y*5.561,Vector3(4.137,1.239,6.488))
				f.paint(STEEL,.33,.59)
				for i in [-1.,1.]:
					f.rod(p+Y*6.18+Z*i*1.59,p+Y*6.525+Z*i*1.59,1.302,1.118,12)
				for side:float in [-1.,1.]:
					f.paint(STEEL,.42,.46)
					f.box(p+Vector3(0.,2.214,side*3.627),Vector3(4.744,4.275,.29))
					f.paint(INK,.37,.51)
					f.box(p+Vector3(0.,2.256,side*3.791),Vector3(4.37,3.933,.067))
					for j in 9:
						f.paint(PANEL,.32,.57)
						f.box(p+Vector3(0.,.616+j*.419,side*3.91),Vector3(4.082,.321,.205),Basis(X,side*.224))
					f.paint(WHITE,.27,.19,1.33)
					f.box(p+Vector3(0.,4.26,side*3.938),Vector3(3.41,.108,.087))
			for side:float in [-1.,1.]:
				for k in 3:
					var r:=column+Vector3((k-1)*.384,0.,side*.94)
					f.paint(COPPER,.38,.54)
					f.rod(r+Y*5.17,r+Y*15.7,.141,-1.,8,false)
				for y in [6.,8.,10.,12.,14.]:
					f.paint(PANEL,.4,.58)
					f.box(column+Vector3(0.,y,side*.985),Vector3(1.372,.15,.453))
	f.paint(INK,.37,.51)
	f.box(Y*19.98,Vector3(25.63,8.24,2.406))
	f.paint(ENAMEL,.41,.37)
	f.box(Y*24.159,Vector3(26.3,.372,2.89))
	f.paint(ICE,.29,.16,1.78)
	f.box(Y*23.857,Vector3(25.956,.213,2.619))
	f.paint(PANEL,.41,.39)
	f.box(Y*14.29,Vector3(14.63,2.972,1.019))
	if lod!=2:
		for side:float in [-1.,1.]:
			f.paint(PANEL,.38,.57)
			f.box(Vector3(0.,20.04,side*1.227),Vector3(25.207,7.176,.173))
			f.paint(INK,.31,.37)
			f.box(Vector3(0.,20.037,side*1.336),Vector3(24.931,6.953,.071))
			# Folded lightning glyph, embedded in a real circular bezel.
			var icon:=Vector3(-side*8.717,20.018,side*1.448)
			f.paint(STEEL,.24,.62)
			f.ring(icon,Z,2.991,.154,32,5)
			f.paint(HONEY,.26,.18,1.93)
			f.ring(icon+Z*.115*side,Z,2.984,.091,32,5)
			f.box(icon,Vector3(2.886,.519,.346))
			for t:float in [-1.,1.]:
				f.box(icon+Vector3(-t*side*.459,t*1.021,0.),Vector3(.633,2.795,.341),Basis(Z,-side*.682))
			f.paint(INK,.34,.49)
			f.box(Vector3(0.,14.29,side*.524),Vector3(14.279,2.685,.092))
	f.at=Transform3D.IDENTITY

static func _contact(b:Batch,district:int)->void:
	for x:float in BAYS:
		_base(b,YARD+X*x,Vector3(1.082,2.097,1.105))
	for x:float in [-23.7,-11.1,11.1,23.7]:
		_base(b,YARD+X*x,Vector3(.962,5.272,1.398))
	for side:float in [-1.,1.]:
		_base(b,YARD+BOOTH+X*8.*side,Vector3(2.08,5.472,2.037))
		_base(b,YARD+BOOTH+X*17.*side,Vector3(14.58,4.652,7.687))
		var bench:=YARD+Vector3(side*SHELTER.x,0.,SHELTER.z)
		_seats.place(b,Transform3D(Basis.IDENTITY,bench))
		b.solid(bench+Y*.245,Vector3(7.3,.49,1.35))
		b.solid(bench+Y*.76,Vector3(7.2,.68,.18))
		for sign_x:float in [-1.,1.]:
			_base(b,bench+X*sign_x*5.038,Vector3(.624,4.085,.803))
			b.box(bench+Vector3(0.,4.057,sign_x*1.81),Vector3(8.53,.075,.168),WARM,b.glow)
		var section:="BAYS   01 - 10" if side<0. else "BAYS   11 - 20"
		Type.transfer(b.root,section,Type.BOLD,bench+Vector3(0.,3.629,3.328),0.,7.29,1.214,WARM,"glass",142.)
		var yaw:=PI if side<0. else 0.
		Type.transfer(b.root,"ION",Type.BOLD,YARD+BOOTH+Vector3(side*1.731,20.053,side*1.398),yaw,11.613,7.82,WHITE,"glass",384.)
		Type.transfer(b.root,Plan.NAMES[district].to_upper(),Type.CIVIC,YARD+BOOTH+Vector3(0.,14.29,side*.579),yaw,13.659,2.178,Type.PORCELAIN,"glass",288.)
		Type.transfer(b.root,"FAST CHARGE   /   20",Type.BOLD,YARD+Vector3(0.,7.023,side*9.551),yaw,11.676,1.33,WHITE,"glass",173.)
		var lamp:=Kit.spot(b.root,YARD+X*side*13.2+Y*5.302,YARD+X*side*13.2,WHITE,2.715,13.,66.,false)
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=63.
		lamp.distance_fade_length=24.
		for row:float in [-1.,1.]:
			b.box(YARD+Vector3(side*13.47,6.807,row*9.272),Vector3(9.847,.103,.089),Plan.INK[district],b.glow)
	_seats.build(b,Plan.INK[district])

static func _base(b:Batch,foot:Vector3,size:Vector3)->void:
	b.solid(foot+Y*size.y*.5,size)
	if b.ground:b.ground.put(foot,size)

static func _precinct(b:Batch,cell:Vector2i,district:int,lod:int,direct:bool)->void:
	# Two low, inward-facing market streets run north and west of the
	# charger. The two central axes through the block remain unobstructed.
	if not _sign:
		_sign=ShaderMaterial.new()
		_glass=ShaderMaterial.new()
		Shop.setup_materials(_sign,_glass)
	var displays:Stock
	if lod==0:
		displays=Stock.new()
		displays.setup(_vendors)
		b.root.add_child(displays)
	var lots:=[[],[],[],[],[],[],[],[]]
	var seed_id:=posmod(hash(cell),32)
	var index:=0
	for axis in 2:
		var yaw:=axis*PI*.5
		for row in 2:
			var depth:=160. if row==0 else 112.
			for x:float in [30.,40.,50.,60.,70.,80.]:
				if row==1 and (x==50. or x==60.):continue
				var p:=Vector3(x,.12,depth) if axis==0 else Vector3(depth,.12,x)
				var edge:=0
				if x==30. or (row==1 and x==70.):edge=-1
				if x==80. or (row==1 and x==40.):edge=1
				_vendor(b,lots,displays,p,yaw+PI*row,seed_id,index,district,lod,edge if row==axis else -edge)
				index+=1
		for along:float in [32.,78.]:
			var p:=Vector3(along,.12,135.) if axis==0 else Vector3(135.,.12,along)
			var facing:=yaw+(PI if along<55. else 0.)
			lots[GOODS].append(Transform3D(Basis(Y,facing),p))
			if lod==0:
				_base(b,p,(Basis(Y,facing)*Vector3(12.27,5.471,8.54)).abs())
				for dx in [-4.,4.]:
					var load_pos:=p+Basis(Y,facing)*Vector3(dx,0.,4.678)
					displays.mount(Stock.CRATE,Transform3D(Basis(Y,facing),load_pos))
			_billboard(b,lots,p,facing,seed_id+axis*13+int(along),lod,true)
		if lod==2:continue
		for x:float in [25.,55.,85.]:
			for z:float in [103.,148.]:
				var p:=Vector3(x,.12,z) if axis==0 else Vector3(z,.12,x)
				_lamp(b,lots,p,yaw,lod)
		for x:float in [37.,73.]:
			for z:float in [122.,147.]:
				var p:=Vector3(x,.12,z) if axis==0 else Vector3(z,.12,x)
				_rail(b,lots,p,yaw,lod,z==147.)
	# The four inner kiosks live within the spiral piers, but outside the
	# accumulator skirt. The diagonal version leaves its three braces clear.
	if direct:
		for i in 4:
			var p:=Vector3(67.+i*10.,.12,78.) if i<2 else Vector3(79.,.12,46.+(i-2)*10.)
			_vendor(b,lots,displays,p,0. if i<2 else PI*.5,seed_id,index+i,district,lod,-1 if i in [0,3] else 1)
		_billboard(b,lots,Vector3(58.,.12,68.),PI*.5,seed_id+5,lod,false)
		_billboard(b,lots,Vector3(69.,.12,57.),0.,seed_id+6,lod,false)
		if lod<2:
			for s in [-1.,1.]:
				_lamp(b,lots,Vector3(70.+7.*s,.12,86.),0.,lod)
			_rail(b,lots,Vector3(79.,.12,68.),0.,lod,true)
		# North-west: low shops and a layover yard beneath the single
		# connector. Keep the central support at (32.75,32.75) isolated.
		for i in 2:
			var yaw:=i*PI*.5
			var face:=Basis(Y,yaw)
			var cargo:=Vector3(50.,.12,32.) if i==0 else Vector3(32.,.12,50.)
			lots[GOODS].append(Transform3D(face,cargo))
			if lod==0:_base(b,cargo,(face*Vector3(12.27,5.59,8.54)).abs())
			for k in 2:
				var r:=66.+k*10.
				var stall:=Vector3(r,.12,28.) if i==0 else Vector3(28.,.12,r)
				_vendor(b,lots,displays,stall,yaw,seed_id,index+4+i*2+k,district,lod,-1 if i==k else 1)
			var pause:=Vector3(47.,.12,74.) if i==0 else Vector3(61.,.12,47.)
			_waiting(b,lots,pause,yaw,lod)
			if lod<2:
				_rail(b,lots,Vector3(49.,.12,41.) if i==0 else Vector3(41.,.12,49.),yaw,lod,true)
				_rail(b,lots,Vector3(73.,.12,39.) if i==0 else Vector3(36.,.12,72.),yaw,lod,false)
				_lamp(b,lots,Vector3(86.,.12,28.) if i==0 else Vector3(28.,.12,86.),yaw,lod)
				_lamp(b,lots,Vector3(41.,.12,34.) if i==0 else Vector3(34.,.12,41.),yaw,lod)
		_waiting(b,lots,Vector3(47.,.12,59.),PI,lod)
	else:
		for i in 4:
			var yaw:=i*PI*.5
			var face:=Basis(Y,yaw)
			var p:=AXIS+face*Vector3(16.9,0.,16.9)
			_vendor(b,lots,displays,p,yaw,seed_id,index+i,district,lod)
			if lod<2:
				for s:float in [-1.,1.]:
					_lamp(b,lots,AXIS+face*Vector3(s*8.4,0.,23.),yaw,lod)
					_rail(b,lots,AXIS+face*Vector3(s*9.83,0.,29.16),yaw,lod,true)
					_rail(b,lots,AXIS+face*Vector3(s*7.4,0.,16.72),yaw,lod,false)
		_waiting(b,lots,Vector3(29.,.12,28.),PI,lod)
		_waiting(b,lots,Vector3(81.,.12,29.),PI,lod)
		_waiting(b,lots,Vector3(28.,.12,81.),PI*1.5,lod)
	# Landmark on the central route from the core to the charging court.
	_billboard(b,lots,Vector3(86.,.12,86.),PI*.5,seed_id+15,lod,false)
	if lod<2:
		for p:Vector3 in [Vector3(103.,.12,104.),Vector3(167.,.12,104.),Vector3(103.,.12,166.),Vector3(167.,.12,166.)]:
			_lamp(b,lots,p,PI*.5,lod)
		for p:Vector3 in [Vector3(104.,.12,121.),Vector3(104.,.12,149.),Vector3(167.,.12,121.),Vector3(167.,.12,149.)]:
			_rail(b,lots,p,PI*.5,lod,true)
	if lod==0:_sedges(b,lots[BEDS],seed_id)
	for kind in lots.size():
		if lots[kind].is_empty():continue
		var key:=Vector2i(kind,lod)
		if not _fixtures.has(key):_fixtures[key]=_fixture(kind,lod)
		F.many(b.root,FIXTURES[kind],_fixtures[key],Avenue.finish,lots[kind],[],0.,lod==0)

static func _waiting(b:Batch,lots:Array,p:Vector3,yaw:float,lod:int)->void:
	var pose:=Transform3D(Basis(Y,yaw),p)
	lots[SHADE].append(pose)
	if lod!=0:return
	_seats.place(b,pose)
	b.solid(p+Y*.245,(pose.basis*Vector3(7.3,.49,1.35)).abs())
	b.solid(p+Y*.76,(pose.basis*Vector3(7.2,.68,.18)).abs())
	for s:float in [-1.,1.]:
		_base(b,p+pose.basis.x*s*4.667,Vector3(.461,3.48,.461))
		for j in 3:
			var lamp:=pose*Vector3((j-1)*2.667,3.216,s*1.41)
			b.box(lamp,Vector3(1.864,.056,.184),WARM.darkened(.18 if j==1 else .0),b.glow,yaw)

static func _sedges(b:Batch,spots:Array,seed_id:int)->void:
	# Reuse the concourse leaf masks and rain shader on a shallow,
	# low-density planter. Fine foliage unloads outside the walking ring.
	if not _leaves:
		_leaf_skin=Bed.finish()
		var f:=F.new()
		for i in 12:
			var p:=Vector3((i-5.5)*.639,1.074,.226*sin(i*3.107))
			for k in 3:
				Bed.scallop(f,p,k*Bed.STEP+i,.427+.155*sin(i+k*1.291),i+k)
		_leaves=Bed.intact(f)
	var colour:=[]
	for i in spots.size():
		var v:=hash(Vector2i(seed_id,i))
		colour.append(Color(float(v&255)/255.,float((v>>8)&255)/255.,float((v>>16)&255)/255.,.5))
	F.many(b.root,"Footpath planting",_leaves,_leaf_skin,spots,colour,78.,false,.15,39.)

static func _vendor(b:Batch,lots:Array,stock:Stock,p:Vector3,yaw:float,seed_id:int,slot:int,district:int,lod:int,exposed:=2)->void:
	var axes:=Basis(Y,yaw)
	var pose:=Transform3D(axes,p)
	# Seven is coprime to the 32 shop plates. Each occupied bay keeps a
	# distinct identity, regardless of the order that the city streams.
	var page:int=Shop.TENANTS[posmod(seed_id+slot*7,32)]
	# Reverse the hot-pot and retail units on interchange lots so the
	# first night stall faces the sheltered waiting area at Glass Market.
	if page==1:page=9
	elif page==9:page=1
	var eatery:=page in Shop.FOOD
	var tint:Color=Shop.TINTS[district][page%4]
	if eatery:tint=HONEY if page%2 else CORAL
	lots[FOOD if eatery else RETAIL].append(pose)
	if lod==2:return
	# Matching illuminated awning, vertical photographic fin, rear poster
	# and wet shop glass use the same atlases as full-size city shops.
	b.box(pose*Vector3(0.,4.488,4.787),Vector3(7.58,1.895,.3),Color(tint,(page+.5)/128.),_sign,yaw)
	b.box(pose*Vector3(0.,2.98,-3.614),Vector3(7.324,3.662,.171),Color(WHITE,(64.5+Shop.POSTERS[page])/128.),_sign,yaw+PI)
	if slot%2==0 and slot<24:
		b.box(pose*Vector3(-3.953,6.815,3.959),Vector3(1.62,6.48,.273),Color(tint,(32.5+page)/128.),_sign,yaw+PI*.5)
		b.box(pose*Vector3(-3.953,8.167,3.251),Vector3(.243,.153,1.01),STEEL,null,yaw)
	if lod!=0:return
	_base(b,p,(axes*Vector3(9.424,5.667,7.168)).abs())
	var display:float=(Shop.DISPLAY[page]+.5)/12.
	if eatery:display=.45 if page in [20,30] else (.69 if page in [15,23,28] else .17)
	b.box(pose*Vector3(0.,1.759,3.585),Vector3(8.516,3.206,.163),
		Color(tint.lerp(WARM,.25),(display+(3. if eatery else float(page%3)))/5.),_glass,yaw)
	b.box(pose*Vector3(0.,3.317,4.859),Vector3(8.889,.084,.074),tint,b.glow,yaw)
	b.box(pose*Vector3(0.,1.092,-3.63),Vector3(8.743,.095,.178),tint,b.glow,yaw+PI)
	# Upper flats have occupied rear windows. Roof shades and external
	# pipes keep each box readable from the stack's two express decks.
	b.box(pose*Vector3(0.,7.193,-3.656),Vector3(7.517,1.496,.123),Color(tint.lerp(WARM,.65),display*.5),_glass,yaw+PI)
	# Return the shop display and upstairs workroom around the exposed
	# ends of each row. Skip faces looking into the next module's joint.
	for side:float in [-1.,1.]:
		if exposed!=2 and exposed!=int(side):continue
		var facing:=yaw+side*PI*.5
		b.box(pose*Vector3(side*4.792,2.093,.693),Vector3(4.113,2.526,.097),
			Color(WARM.lerp(tint,.23),.2+display*.2),_glass,facing)
		b.box(pose*Vector3(side*4.602,7.414,.683),Vector3(3.475,1.361,.082),
			Color(WARM if page%3 else WHITE,display*.5),_glass,facing)
		# A shallow folded hood with two banks of opal diffusers.
		b.box(pose*Vector3(side*5.034,3.69,.691),Vector3(4.704,.174,.793),PANEL,null,facing)
		for j:float in [-1.,1.]:
			b.box(pose*Vector3(side*5.262,3.575,.691+j*1.08),Vector3(1.743,.072,.137),WARM,b.glow,facing)
			b.beam(pose*Vector3(side*4.766,4.196,.69+j*2.06),
				pose*Vector3(side*5.368,3.748,.69+j*2.06),.039,.039,STEEL)
	b.box(pose*Vector3(0.,8.374,-3.664),Vector3(8.886,.089,.141),tint,b.glow,yaw+PI)
	if slot%3==0:
		b.box(pose*Vector3(-1.659,9.252,-.276),Vector3(4.791,.253,4.977),STEEL,null,yaw)
		b.box(pose*Vector3(-1.659,9.402,-.276),Vector3(4.582,.073,4.713),PANEL,null,yaw)
		b.box(pose*Vector3(-1.659,9.266,2.242),Vector3(4.847,.121,.116),tint,b.glow,yaw)
		for dx:float in [-3.5,.124]:
			b.box(pose*Vector3(dx,8.981,-.316),Vector3(.198,.51,4.65),INK,null,yaw)
	if eatery:
		var wood:=Color("ad502e") if page%2==0 else Color("276b72")
		b.box(pose*Vector3(0.,.587,4.094),Vector3(7.639,1.174,1.054),Color(wood,.92),_glass,yaw)
		b.box(pose*Vector3(0.,1.214,4.132),Vector3(7.791,.089,1.187),Color(.5,0.,0.,.807),_glass,yaw)
		b.box(pose*Vector3(0.,1.142,4.632),Vector3(7.563,.051,.055),HONEY,b.glow,yaw)
		_base(b,pose*Vector3(0.,0.,4.099),(axes*Vector3(7.791,1.259,1.179)).abs())
		var coffee:=page in [20,30]
		var drinks:=page in [15,23,28]
		stock.mount(Stock.TILL,pose.translated_local(Vector3(0.,1.259,4.117)))
		stock.mount(Stock.COFFEE if coffee else (Stock.TAPS if drinks else Stock.BROILER),pose.translated_local(Vector3(-2.27,1.259,4.117)))
		stock.mount(Stock.BREAD if coffee else (Stock.SPIRITS if drinks else Stock.NOODLES),pose.translated_local(Vector3(2.27,1.259,4.117)))
		for dx:float in [-3.3,3.3]:
			stock.mount(Stock.LANTERN,pose.translated_local(Vector3(dx,2.771,4.699)))
	else:
		var cases:=[Stock.CHINA,Stock.DRINKS,Stock.GIFT,Stock.OPTICS,Stock.FLORIST]
		stock.mount(cases[page%5],pose.translated_local(Vector3(-1.574,.003,3.698)))
		_base(b,pose*Vector3(-1.574,0.,3.966),(axes*Vector3(3.44,2.782,.542)).abs())
		var plinth:=pose.translated_local(Vector3(2.11,0.,3.852))
		stock.mount(Stock.SILL,plinth.scaled_local(Vector3(.807,1.,1.)))
		_base(b,plinth.origin,(axes*Vector3(3.242,.698,.468)).abs())
		b.box(pose*Vector3(2.11,.311,3.757),Vector3(3.274,.622,.358),PANEL,null,yaw)
		b.box(pose*Vector3(2.11,1.981,3.762),Vector3(2.822,1.411,.146),Color(WHITE,(64.5+Shop.POSTERS[page])/128.),_sign,yaw)
	# Habitation above the shops is shallow and ribbed. Alternate warm and
	# cool windows, and let the container colour show between them.
	for dx:float in [-2.27,2.27]:
		b.box(pose*Vector3(dx,7.011,2.991),Vector3(3.1,1.384,.082),Color(WARM if page%3 else WHITE,display*.44),_glass,yaw)

static func _billboard(b:Batch,lots:Array,p:Vector3,yaw:float,id:int,lod:int,freight:bool)->void:
	var frame:=Basis(Y,yaw)
	var root:=p+Y*5.573 if freight else p
	lots[BANNER].append(Transform3D(frame,root))
	if lod==0 and not freight:_base(b,p,Vector3(2.17,6.31,2.17))
	if lod==2:return
	for s:float in [-1.,1.]:
		var page:=posmod(id+int(s)*3,24)
		b.box(root+frame.z*s*.543+Y*11.081,Vector3(6.402,12.804,.193),Color(WHITE,(96.5+page)/128.),_sign,yaw)

static func _lamp(b:Batch,lots:Array,p:Vector3,yaw:float,lod:int)->void:
	lots[LIGHT].append(Transform3D(Basis(Y,yaw),p))
	if lod==0:
		_base(b,p,Vector3(.744,2.884,.744))
		b.box(p+Y*7.793,Vector3(4.504,.126,.28),WARM,b.glow,yaw)
		# Keep the common lobby lights in the distance-faded street budget.
		if absf(p.x-55.)<.5 or absf(p.z-55.)<.5:
			var lamp:=Kit.spot(b.root,p+Y*7.685,p,WARM,2.14,12.76,51.,false)
			lamp.distance_fade_enabled=true
			lamp.distance_fade_begin=35.
			lamp.distance_fade_length=18.

static func _rail(b:Batch,lots:Array,p:Vector3,yaw:float,lod:int,garden:bool)->void:
	var frame:=Basis(Y,yaw)
	lots[BEDS if garden else RAIL].append(Transform3D(frame,p))
	if lod==0:
		_base(b,p,(frame*Vector3(8.22,1.092,1.68 if garden else .255)).abs())
		b.box(p+Y*.918,Vector3(8.096,.105,1.757 if garden else .28),ICE if garden else HONEY,b.glow,yaw)

static func _fixture(kind:int,lod:int)->ArrayMesh:
	var f:=F.new()
	match kind:
		FOOD,RETAIL:
			f.paint(PANEL,.48,.4)
			f.box(Y*2.808,Vector3(9.438,5.616,7.11))
			f.paint(Color("845038") if kind==FOOD else STEEL,.46,.38)
			f.box(Y*7.127-Z*.332,Vector3(9.101,3.102,6.55))
			f.paint(INK,.39,.48)
			f.box(Vector3(0.,3.459,4.17),Vector3(9.829,.215,1.489))
			f.box(Vector3(0.,4.539,4.596),Vector3(8.07,2.105,.305))
			f.box(Y*8.78-Z*.332,Vector3(9.399,.232,6.743))
			if lod==0:
				for dx:float in [-2.63,-.87,.87,2.63]:
					f.paint(STEEL,.31,.64)
					f.box(Vector3(dx,7.189,-3.733),Vector3(.124,1.617,.172))
				f.paint(INK,.37,.53)
				f.box(Vector3(0.,6.383,-3.797),Vector3(8.041,.173,.416))
				for side:float in [-1.,1.]:
					f.paint(STEEL,.41,.51)
					f.box(Vector3(side*4.443,1.735,3.641),Vector3(.337,3.434,.44))
					f.box(Vector3(side*4.436,6.702,-.31),Vector3(.257,.272,6.773))
					f.paint(PANEL,.43,.48)
					f.box(Vector3(side*2.27,7.018,2.931),Vector3(3.341,1.632,.088))
					f.paint(ENAMEL,.39,.36)
					f.box(Vector3(side*2.27,6.234,3.132),Vector3(3.417,.104,.539))
					f.paint(INK,.37,.53)
					f.box(Vector3(side*2.27,7.817,3.155),Vector3(3.578,.149,.604))
					for dx:float in [-.613,.613]:
						f.box(Vector3(side*2.27+dx,7.023,3.047),Vector3(.075,1.53,.078))
					# Rear maintenance tubes, condenser, roofer's upstand.
					var duct:=Vector3(4.244*side,0.,-3.691)
					f.paint(COPPER,.37,.56)
					f.rod(duct+Y*.28,duct+Y*8.624,.107,-1.,7,false)
					f.paint(STEEL,.37,.64)
					f.box(duct+Y*5.548,Vector3(.351,.194,.422))
					f.box(Y*5.451+Z*side*3.585,Vector3(9.598,.211,.362))
					f.paint(ICE if kind==RETAIL else HONEY,.26,.15,1.53)
					f.box(Y*5.543+X*side*4.715+Z*.678,Vector3(.089,.064,3.666))
					f.box(Y*8.878+Z*side*3.326-Z*.33,Vector3(8.829,.083,.211))
					_vendor_end(f,side)
				f.paint(PANEL,.42,.42)
				f.box(Vector3(2.6,9.274,-.385),Vector3(2.772,.809,3.062))
				f.paint(INK,.42,.59)
				f.rod(Vector3(2.6,9.619,-.385),Vector3(2.6,9.837,-.385),1.12,-1.,10)
				f.paint(STEEL,.37,.53)
				for i in 5:
					f.box(Vector3(2.6,9.845,(i-2)*.362-.385),Vector3(1.871,.071,.139))
				if kind==FOOD:
					f.paint(COPPER,.36,.58)
					for dx:float in [-2.69,-1.96]:
						var flue:=Vector3(dx,8.791,-3.348)
						f.rod(flue,flue+Y*.889,.237,-1.,8)
						f.paint(STEEL,.34,.66)
						f.rod(flue+Y*.781,flue+Y*.989,.317,.261,8)
					for i in 8:
						f.paint(CORAL if i%3 else PANEL,.57,.09)
						f.box(Vector3((i-3.5)*.68,3.066,4.671),Vector3(.64,.586+.083*sin(i),.039))
		GOODS:
			# Two storeys of interlocked ISO modules with colour-coded ribs.
			for row in 3:
				for level in 2:
					var p:=Vector3(0.,level*2.803+1.401,(row-1)*2.875)
					f.paint([Color("994b36"),Color("49646e"),Color("285659"),Color("975833")][(row+level*2)%4],.54,.32)
					f.box(p,Vector3(12.276,2.769,2.812))
					if lod!=0:continue
					for s:float in [-1.,1.]:
						f.paint(INK,.41,.38)
						f.box(p+X*s*6.148,Vector3(.088,2.574,2.617))
						for side:float in [-1.,1.]:
							f.paint(STEEL,.42,.46)
							f.box(p+Vector3(6.207*s,0.,side*.648),Vector3(.065,2.389,1.22))
							f.paint(ENAMEL,.33,.6)
							f.box(p+Vector3(6.282*s,0.,side*.363),Vector3(.113,2.682,.072))
						if absf(row-1.-s)>.01:continue
						f.paint(PANEL,.41,.41)
						for k in 14:
							f.box(p+Vector3((k-6.5)*.863,0.,s*1.41),Vector3(.191,2.43,.108))
						f.paint(HONEY,.32,.24,.92)
						f.box(p+Vector3(0.,1.288,s*1.425),Vector3(11.832,.079,.072))
		BANNER:
			f.paint(PANEL,.45,.51)
			f.box(Y*2.765,Vector3(2.17,5.53,2.17))
			f.paint(INK,.42,.39)
			f.box(Y*11.082,Vector3(7.101,13.457,1.05))
			f.paint(HONEY,.24,.19,1.87)
			f.box(Y*17.821,Vector3(7.236,.287,1.146))
			if lod==0:
				for s:float in [-1.,1.]:
					f.paint(STEEL,.41,.63)
					f.box(Vector3(3.542*s,11.,0.),Vector3(.276,14.682,1.223))
					f.rod(Y*1.734+X*.86*s,Y*4.627+X*3.541*s,.229,.184,8)
					f.paint(ICE,.19,.11,1.98)
					f.box(Vector3(3.683*s,11.,0.),Vector3(.099,13.768,.361))
					f.paint(PANEL,.41,.36)
					for y:float in [5.528,9.294,13.06,16.826]:
						f.box(Vector3(3.696*s,y,0.),Vector3(.216,.46,1.412))
		LIGHT:
			f.paint(STEEL,.43,.61)
			f.rod(Y*.25,Y*8.126,.24,.138,8)
			f.paint(PANEL,.46,.51)
			f.box(Y*1.066,Vector3(.747,2.132,.747))
			f.box(Y*8.016,Vector3(4.911,.368,.743))
			if lod==0:
				f.paint(ICE,.24,.17,1.77)
				f.box(Y*1.917,Vector3(.774,.108,.774))
				f.paint(STEEL,.39,.62)
				for s:float in [-1.,1.]:
					f.rod(Y*6.536,Y*7.98+X*2.079*s,.075,-1.,7,false)
					f.paint(HONEY,.23,.17,1.22)
					f.box(Y*8.039+X*2.461*s,Vector3(.062,.178,.584))
		SHADE:
			f.paint(PANEL,.42,.43)
			f.box(Y*3.519,Vector3(11.518,.323,5.067))
			f.paint(STEEL,.34,.61)
			f.box(Y*3.789,Vector3(11.674,.169,5.211))
			f.paint(INK,.29,.47)
			f.box(Y*3.677,Vector3(11.619,.095,5.193))
			for s:float in [-1.,1.]:
				var foot:=X*4.667*s
				f.paint(STEEL,.41,.59)
				f.box(foot+Y*1.74,Vector3(.461,3.48,.461))
				if lod!=0:continue
				f.paint(INK,.41,.27)
				f.box(foot+Y*.34,Vector3(.671,.68,.691))
				f.paint(HONEY,.22,.13,1.31)
				f.box(foot+Y*.655,Vector3(.692,.084,.71))
				for row:float in [-1.,1.]:
					f.paint(STEEL,.41,.57)
					f.rod(foot+Y*2.231,foot+Y*3.395+Z*2.284*row,.089,.052,6,false)
			if lod==0:
				# Segmented rain gutter, recessed lamp cassettes, drain tube
				# and steel ribs beneath the waiting shelter.
				for row:float in [-1.,1.]:
					f.paint(INK,.36,.41)
					f.box(Z*row*2.48+Y*3.319,Vector3(11.49,.166,.142))
					for k in 3:
						var a:=Vector3((k-1)*2.667,3.305,row*1.41)
						f.paint(ENAMEL,.39,.54)
						f.bevel(a,Vector3(2.126,.144,.371))
						f.paint(INK,.33,.52)
						f.box(a-Y*.08,Vector3(1.993,.05,.302))
					for k in 5:
						f.paint(ICE,.36,.09,.97)
						f.box(Vector3((k-2)*2.312,3.676,row*2.6),Vector3(1.44,.062,.041))
					f.paint(COPPER,.42,.59)
					f.pipe([Vector3(4.667*row,.137,.265),Vector3(4.667*row,3.134,.265),
						Vector3(4.667*row,3.286,.462),Vector3(4.667*row,3.344,2.473)],.052,8)
				f.paint(PANEL,.37,.51)
				for k in 7:
					f.box(Y*3.875+X*(k-3)*1.57,Vector3(1.473,.047,4.812))
					f.box(Y*3.267+X*(k-3)*1.333,Vector3(.097,.202,4.823))
		RAIL,BEDS:
			f.paint(STEEL,.43,.47)
			f.box(Y*1.027,Vector3(8.238,.122,1.852 if kind==BEDS else .33))
			if kind==BEDS:
				f.paint(PANEL,.48,.29)
				f.box(Y*.494,Vector3(8.22,.988,1.684))
				f.paint(INK,.61,.1)
				f.box(Y*1.084,Vector3(8.022,.049,1.458))
			else:
				for x:float in [-3.87,0.,3.87]:
					f.box(Vector3(x,.508,0.),Vector3(.183,1.016,.242))
				f.paint(PANEL,.42,.52)
				f.box(Y*.474,Vector3(8.144,.461,.106))
	return Batch.near_mesh(f)

static func _vendor_end(f:F,side:float)->void:
	# End service riser stays within the 28 cm joint allowance. All ribs,
	# straps and covers are baked into the same multi-mesh as the shop.
	var u:=X*side
	f.paint(INK,.49,.46)
	f.box(u*4.744+Y*2.093+Z*.693,Vector3(.058,2.746,4.344))
	f.box(u*4.56+Y*7.414+Z*.683,Vector3(.047,1.547,3.704))
	f.box(u*4.78+Y*2.695-Z*2.207,Vector3(.158,1.846,1.324))
	f.paint(STEEL,.41,.67)
	for j in 9:
		f.box(u*4.875+Y*(1.978+.176*j)-Z*2.207,Vector3(.142,.089,1.216),Basis(Z,.38*side))
	# The cooler above the display draws through a folded bank of louvers.
	# Its insulated supply and return turn down into the service riser.
	f.paint(STEEL,.41,.57)
	f.bevel(u*4.793+Y*4.628+Z*1.154,Vector3(.174,1.021,2.698))
	f.paint(INK,.37,.48)
	f.box(u*4.882+Y*4.628+Z*1.034,Vector3(.024,.806,2.224))
	for j in 5:
		f.paint(STEEL.darkened(.16+.21*(j%2)),.45,.54)
		f.box(u*4.915+Y*(4.285+.163*j)+Z*1.034,Vector3(.093,.08,2.231),Basis(Z,-.49*side))
	for j in 2:
		var elbow:=u*4.812+Y*(4.53+.23*j)-Z*(1.89+.23*j)
		f.paint(COPPER if j==0 else ENAMEL,.45,.58)
		f.pipe([elbow+Z*(1.78+.23*j),elbow+Z*.15,elbow-Y*.125,elbow-Y*(.978+.23*j)],.053,8)
	f.paint(STEEL,.41,.67)
	for j:float in [-1.,1.]:
		f.box(u*4.846+Y*2.093+Z*(.693+j*2.028),Vector3(.135,2.704,.127))
		f.box(u*4.855+Y*(2.093+j*1.29)+Z*.693,Vector3(.225,.099,4.28))
		f.box(u*4.684+Y*(7.414+j*.71)+Z*.683,Vector3(.319,.122,3.791))
		f.box(u*4.679+Y*7.414+Z*(.683+j*.617),Vector3(.096,1.35,.089))
	f.box(u*4.854+Y*2.093+Z*.19,Vector3(.103,2.52,.073))
	f.box(u*4.862+Y*2.956+Z*.69,Vector3(.097,.084,4.097))
	f.paint(COPPER,.45,.56)
	var pipe:=u*4.837-Z*3.143
	f.pipe([pipe+Y*.18,pipe+Y*5.714,pipe+Y*5.968-u*.162,pipe+Y*8.451-u*.162],.106,10)
	for h:float in [.486,1.69,3.901,5.33,6.414,8.206]:
		var a:=pipe+Y*h-u*(.162 if h>6. else .0)
		f.paint(ENAMEL,.38,.53)
		f.rod(a-Y*.044,a+Y*.044,.131,.131,8,false)
		f.paint(INK,.43,.38)
		f.box(a-u*.118,Vector3(.116,.144,.333))
	f.paint(PANEL,.48,.46)
	f.bevel(u*4.827+Y*1.111-Z*2.198,Vector3(.224,1.08,1.236))
	f.paint(HONEY,.34,.17,1.29)
	f.box(u*4.945+Y*1.371-Z*2.403,Vector3(.026,.057,.529))
