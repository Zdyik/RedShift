extends RefCounted
## Heavy lift at the blind end of Dock 3. The cargo bridge is parked
## across the two forward berths, separate from the moving light cranes.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Hardware=preload("res://scripts/dock_hardware.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("11202c")
const STEEL:=Color("45596b")
const SILVER:=Color("a4afb5")
const RED:=Color("c44222")
const OCHRE:=Color("e99728")
const WHITE:=Color("e1e3d9")
const ICE:=Color("b6e6ff")
const GOLD:=Color("ffb458")
const TURQUOISE:=Color("348084")

func build(parent:Node3D):
	_bridge(parent)
	_galleries(parent)

# Local coordinates in metres from the centre of the bridge span.
func _bridge(parent:Node3D):
	var f:=F.new()
	for s in [-1.,1.]:
		# Suspended runways with a continuous rail and end stops. Each
		# bogie bears on its own rail rather than hanging from the truss.
		var x:float=s*127.
		f.paint(STEEL,.49,.51)
		f.box(Vector3(x,-8.,4.),Vector3(4.4,3.4,90.))
		for j in 4:
			var z:float=-35.+j*26.
			f.box(Vector3(x,-8.8,z),Vector3(7.2,5.3,3.6))
			f.box(Vector3(s*137.,-8.,z),Vector3(24.,2.7,3.))
			# Hangers sit outside the sweep of the wheel flanges.
			f.box(Vector3(s*135.5,12.5,z),Vector3(2.1,41.2,2.3))
			f.box(Vector3(s*142.,-.45,z),Vector3(2.,20.,2.6),Basis(Z,-s*.756))
		f.paint(SILVER,.32,.76)
		f.box(Vector3(x,-6.02,4.),Vector3(1.46,.58,90.))
		f.paint(RED,.44,.17)
		f.bevel(Vector3(x,-3.41,0),Vector3(8.1,4.,24.4),Basis.IDENTITY,.44)
		for end in [-1.,1.]:
			f.box(Vector3(x,-4.21,4.+end*43.),Vector3(4.38,3.61,2.3))
			f.paint(INK,.41,.61)
			var axle:=Vector3(x,-4.21,9.*end)
			f.rod(axle-X*4.2,axle+X*4.2,1.54,-1.,12)
			f.paint(OCHRE,.4,.22)
			f.rod(axle-X*4.41,axle+X*4.41,.8,-1.,10)
			f.paint(RED,.44,.17)
		# Deep plate chords with open Warren webs between them.
		var z0:float=s*6.8
		f.paint(INK,.44,.51)
		f.box(Vector3(0,-4.43,z0),Vector3(252.,1.82,4.5))
		f.paint(RED,.43,.18)
		f.box(Vector3(0,6.28,z0),Vector3(259.,3.15,3.95))
		f.box(Vector3(0,-2.86,z0),Vector3(259.,2.7,4.05))
		for j in 24:
			var cx:float=-120.75+j*10.5
			var turn:=Basis(Z,.605 if j%2==0 else -.605)
			f.box(Vector3(cx,1.58,z0),Vector3(13.2,1.57,1.8),turn)
			f.box(Vector3(cx-5.25,1.58,z0),Vector3(.63,8.34,1.3))
		f.paint(SILVER,.35,.67)
		f.box(Vector3(0,7.96,z0),Vector3(252.,.41,1.6))
		f.paint(OCHRE,.45,.16)
		for j in 12:
			var cx:float=-115.5+j*21.
			f.box(Vector3(cx,-3.42,z0+s*2.076),Vector3(20.57,.68,.18))
			f.box(Vector3(cx,5.78,z0+s*2.079),Vector3(1.35,3.97,.36))
			f.paint(INK,.51,.39)
			f.box(Vector3(cx,-5.48,z0),Vector3(6.5,.92,2.15))
			f.paint(ICE,.4,.06,3.55)
			f.box(Vector3(cx,-5.89,z0+.52*s),Vector3(5.62,.49,1.54))
			f.paint(OCHRE,.45,.16)
	# The two fixed end diaphragms tie the front and rear girders together.
	for x in [-118.,118.]:
		f.paint(RED,.44,.21)
		f.box(Vector3(x,1.64,0),Vector3(14.8,11.88,17.73))
		for j in 5:
			f.paint(WHITE,.51,.08)
			f.box(Vector3(x-5.12+j*2.56,1.69,8.95),Vector3(1.32,7.73,.29),Basis(Z,-.39))
		f.paint(GOLD,.41,.1,3.4)
		f.box(Vector3(x,7.97,0),Vector3(3.5,1.,4.44))
	# Flexible power cable hangs in catenaries from the track to the carriage.
	f.paint(INK,.67,.12)
	for k in 8:
		var p:=Vector3(-112.+k*16.,-4.,8.3)
		var drop:float=5.1+float(k%3)*.84
		for j in range(1,7):
			var u:=j/6.
			var b:=Vector3(-112.+k*16.+u*16.,-4.-4.*drop*u*(1.-u),8.3)
			f.rod(p,b,.214,-1.,6,false)
			p=b
	f.paint(RED,.45,.09)
	f.bevel(Vector3(73.,1.54,8.97),Vector3(50.,9.88,.791),Basis.IDENTITY,.294)
	f.paint(INK,.48,.44)
	f.box(Vector3(73.,6.82,10.09),Vector3(51.,.86,3.18))
	f.paint(WHITE,.36,.1,2.61)
	for x in [55.,73.,91.]:f.box(Vector3(x,6.335,10.993),Vector3(9.11,.29,.87))
	_hoist(f)
	var paint:=W.lit([[Vector3(72.,6.2,16.),41.,WHITE,2.69],[Vector3(5.,-20.,16.),38.,GOLD,3.74],
			[Vector3(36.,-29.,11.),32.,ICE,3.35],[Vector3(-81.,-9.,15.),85.,GOLD,2.95]],{"lamp_soft":.0015,"wear":.34,"grime":.42})
	var frame:=f.place(parent,"HeavyLift03",paint,690.)
	frame.position=Vector3(0,-107.,276.)
	var plate:=Kit.label(frame,"HEAVY LIFT   /   03",Vector3(73.,1.69,9.424),110,WHITE,1.19,Vector3.ZERO,Ui.head)
	plate.pixel_size=.045
	plate.visibility_range_end=643.

func _hoist(f:F):
	f.at=Transform3D(Basis.IDENTITY,X*28.)
	# The trolley rides above both rails. The wire falls are routed through
	# the clear centre slot to a short spreader with pinned lifting shoes.
	f.paint(INK,.43,.41)
	f.bevel(Y*9.38,Vector3(27.4,2.47,22.3),Basis.IDENTITY,.43)
	f.paint(OCHRE,.42,.18)
	f.bevel(Vector3(0,4.62,10.42),Vector3(27.7,9.46,3.36),Basis.IDENTITY,.74)
	f.bevel(Vector3(-6.,13.35,0),Vector3(11.3,5.62,13.15),Basis.IDENTITY,.81)
	for s in [-1.,1.]:
		var x:float=s*8.13
		f.paint(INK,.41,.42)
		f.box(Vector3(x,4.85,12.06),Vector3(8.11,5.58,.5))
		f.paint(STEEL,.39,.58)
		for j in 5:f.box(Vector3(x,3.01+j*.931,12.52),Vector3(7.58,.5,.79),Basis(X,.34))
		f.paint(SILVER,.37,.64)
		f.rod(Vector3(x,10.85,-4.7),Vector3(x,10.85,4.7),2.4,-1.,12)
		f.paint(INK,.48,.41)
		for j in 13:
			f.ring(Vector3(x,10.85,(j-6)*.705),Z,2.338,.147,16,4)
		f.paint(OCHRE,.42,.18)
		for end in [-4.693,4.693]:
			f.rod(Vector3(x,10.85,end-.178),Vector3(x,10.85,end+.178),2.649,-1.,18)
		for z in [-3.44,3.44]:
			f.paint(SILVER,.37,.64)
			for k in [-1.,1.]:
				f.rod(Vector3(x+k*1.63,10.72,z),Vector3(x+k*1.13,-27.9,z),.154,-1.,6,false)
			f.paint(INK,.53,.53)
			f.rod(Vector3(x,-27.9,z-.57),Vector3(x,-27.9,z+.57),1.62,-1.,12)
			f.paint(SILVER,.41,.64)
			f.rod(Vector3(x,-27.9,z-.78),Vector3(x,-27.9,z+.78),.81,-1.,10)
			for face in [-1.,1.]:
				var joint:=Vector3(x,-27.9,z+face*.724)
				f.paint(OCHRE,.42,.23)
				f.bevel(joint-Y*.785,Vector3(1.464,2.849,.351),Basis.IDENTITY,.167)
				f.paint(STEEL,.38,.58)
				f.rod(joint,joint+Z*face*.428,.479,-1.,8)
	f.paint(RED,.44,.12)
	f.bevel(Vector3(0,-30.7,0),Vector3(29.5,3.43,8.29),Basis.IDENTITY,.32)
	f.paint(INK,.42,.4)
	for x in [-12.6,12.6]:
		f.box(Vector3(x,-32.25,0),Vector3(2.9,3.86,9.02))
		f.box(Vector3(x,-34.38,0),Vector3(4.12,.97,9.7))
	for j in 12:f.box(Vector3(-9.9+j*1.8,-30.66,4.17),Vector3(.902,2.44,.13),Basis(Z,.41))
	f.paint(GOLD,.31,.18,3.86)
	for x in [-12.6,12.6]:f.box(Vector3(x,-31.04,4.61),Vector3(2.26,.55,.35))
	# Sloping, glazed operator cage suspended from the outer edge.
	f.paint(STEEL,.47,.53)
	f.box(Vector3(-16.,.83,9.4),Vector3(3.11,17.37,4.31))
	f.paint(OCHRE,.49,.19)
	f.bevel(Vector3(-16.,-8.6,10.42),Vector3(9.68,7.19,7.19),Basis.IDENTITY,.71)
	f.paint(Color("24485f"),.15,.34,0.,F.GLASS)
	f.box(Vector3(-16.,-8.54,14.03),Vector3(8.27,4.08,.51),Basis(X,-.13))
	f.paint(INK,.43,.67)
	for i in [-1.,1.]:f.box(Vector3(-16.+i*1.823,-8.54,14.34),Vector3(.29,4.53,.27),Basis(X,-.13))
	f.box(Vector3(-16.,-5.53,13.76),Vector3(10.43,.69,3.33))
	f.paint(ICE,.38,.08,3.31)
	f.box(Vector3(-16.,-5.95,14.76),Vector3(7.86,.29,.72))
	f.at=Transform3D.IDENTITY

# A suspended transfer level between the lower glazing and the fan loads.
# The three signed bays on either side have a clear opening above the walk.
func _galleries(parent:Node3D):
	var f:=F.new()
	f.paint(INK,.47,.45)
	f.box(Vector3(0,-.73,7.3),Vector3(40.,1.54,14.6))
	f.paint(STEEL,.46,.55)
	f.box(Vector3(0,-1.84,13.52),Vector3(40.,.77,1.92))
	for s in [-1.,1.]:
		f.box(Vector3(s*17.,-3.2,7.),Vector3(1.41,1.53,14.91),Basis(X,-.314))
		f.box(Vector3(s*17.,-.19,.72),Vector3(2.87,12.81,1.54))
	f.paint(RED,.39,.21)
	f.box(Vector3(0,-.62,14.62),Vector3(39.9,1.24,.27))
	f.paint(OCHRE,.44,.15)
	for y in [.61,1.39]:f.box(Vector3(0,y,14.486),Vector3(40.,.117,.126))
	for j in 14:f.box(Vector3(-18.57+j*2.857,.71,14.486),Vector3(.147,1.569,.16))
	for lane in 3:
		var y:=1.57+lane*1.29
		f.paint([SILVER,TURQUOISE,OCHRE][lane],.43,.36)
		f.rod(Vector3(-20.,y,4.156),Vector3(20.,y,4.156),.601,-1.,10,false)
		f.paint(INK,.42,.56)
		for x in [-17.,-5.,5.,17.]:f.rod(Vector3(x-.28,y,4.156),Vector3(x+.28,y,4.156),.716,-1.,8)
		Hardware.coupling(f,Vector3(.876*lane,y,4.156),X,.601)
	f.paint(ICE,.36,.11,2.48)
	for x in [-10.,10.]:f.box(Vector3(x,-1.42,14.561),Vector3(12.,.213,.282))
	var spans:=[]
	var bays:=[]
	var buffers:=[]
	for s in [-1.,1.]:
		for i in 11:
			var t:=Transform3D(Basis(Y,-s*PI*.5),Vector3(s*148.,-156.,235.+40.*i))
			spans.append(t)
			# The squat return units leave the inbound direction boards
			# visible from the neighbouring pad even at a grazing angle.
			if i in [2,5,9]:bays.append(t)
			if i in [3,6,8]:buffers.append(t)
	F.many(parent,"TransferWalk",f.mesh(),W.lit([[Vector3(0,3.1,11.),25.,ICE,2.4]],{"lamp_soft":.006}),spans,[],631.,false,0.,760.)
	_receivers(parent,buffers)
	f=F.new()
	# Upper loading cells. A pair of coolant receivers feeds the hose
	# station below the perforated canopy. Plinths carry the tank rings.
	f.paint(INK,.49,.37)
	f.box(Vector3(0,7.29,2.46),Vector3(31.,14.58,4.81))
	f.box(Vector3(0,14.56,7.46),Vector3(33.2,1.14,14.91))
	for s in [-1.,1.]:
		var x:float=s*14.63
		f.paint(RED,.43,.22)
		f.bevel(Vector3(x,7.,9.861),Vector3(2.238,14.,3.2),Basis.IDENTITY,.27)
		f.box(Vector3(x,11.6,12.),Vector3(1.88,6.284,1.53),Basis(X,.685))
		f.paint(SILVER,.4,.61)
		f.box(Vector3(x,6.3,11.54),Vector3(.642,10.94,.332))
		f.paint(ICE,.39,.05,2.7)
		f.box(Vector3(x,6.3,11.726),Vector3(.286,6.35,.164))
	for j in 2:
		var x:float=-9.76+5.69*j
		var hub:=Vector3(x,0,8.51)
		f.paint(STEEL,.47,.65)
		f.rod(hub,hub+Y*1.96,2.71,-1.,12)
		f.paint(SILVER if j==0 else TURQUOISE,.47,.28)
		f.turned(hub,[Vector2(1.6,1.82),Vector2(2.37,2.38),Vector2(2.37,10.95),Vector2(1.93,11.66),Vector2(.764,11.94)],14)
		f.paint(INK,.39,.46)
		for y in [3.31,9.71]:f.rod(hub+Y*y,hub+Y*(y+.31),2.402,-1.,14)
		f.paint(OCHRE,.42,.29)
		f.rod(hub+Y*8.41,hub+Y*9.46,2.411,-1.,14)
		f.rod(hub+Y*11.88,hub+Y*14.17,.753,-1.,10)
		f.paint(INK,.47,.39)
		f.box(hub+Vector3(0,5.91,2.35),Vector3(.68,3.92,.147))
		f.paint(ICE,.4,.12,1.63)
		f.box(hub+Vector3(0,5.34,2.49),Vector3(.247,2.14,.164))
	# Hose drums and the two smaller feeds share an armoured cabinet.
	f.paint(STEEL,.46,.49)
	f.bevel(Vector3(6.39,6.97,6.24),Vector3(13.28,13.85,3.08),Basis.IDENTITY,.47)
	for j in 2:
		var hub:=Vector3(3.61+5.71*j,8.9,7.74)
		f.paint(INK,.51,.29)
		f.rod(hub,hub+Z*1.89,2.67,-1.,16)
		f.paint(RED if j==0 else STEEL,.43,.21)
		f.ring(hub+Z*1.89,Z,2.08,.25,16,5)
		for i in 3:
			var turn:=Basis(Z,i*PI/3.+j*.47)
			f.box(hub+Z*1.96,Vector3(4.03,.25,.21),turn)
		f.paint(SILVER,.39,.74)
		f.rod(hub+Z*1.88,hub+Z*2.55,.59,-1.,10)
		f.paint(INK,.61,.11)
		var feed:=hub+X*1.81+Z
		f.pipe([feed,feed-Y*4.7,feed-Y*6.03-X*1.32,feed-Y*6.03-X*2.44,feed-Y*4.61-X*3.81],.258,6)
		f.paint(OCHRE,.45,.18)
		f.box(feed-Y*4.61-X*3.81,Vector3(.84,1.32,2.08))
	f.paint(OCHRE,.43,.27)
	f.box(Vector3(0,14.51,14.87),Vector3(33.26,1.36,.41))
	f.paint(GOLD,.3,.08,3.78)
	for x in [-8.,8.]:f.box(Vector3(x,13.81,13.9),Vector3(12.61,.394,1.47))
	var wash:=W.lit([[Vector3(-8.,13.38,13.61),19.,GOLD,2.66],[Vector3(8.,13.38,13.61),19.,ICE,2.37]],{"lamp_soft":.007})
	F.many(parent,"CoolantExchange",f.mesh(),wash,bays,[],592.,false,0.,760.)
	_racks(parent)

func _receivers(parent:Node3D,poses:Array):
	var f:=F.new()
	var hub:=Vector3(-3.6,3.81,8.02)
	f.paint(STEEL,.42,.61)
	f.turned(hub,[Vector2(.56,-11.37),Vector2(2.36,-10.46),Vector2(2.97,-9.3),Vector2(2.97,9.3),Vector2(2.36,10.46),Vector2(.56,11.37)],14,Basis(Z,PI*.5))
	for s in [-1.,1.]:
		var p:Vector3=hub+X*s*7.36
		f.paint(INK,.49,.46)
		f.box(p-Y*3.,Vector3(2.81,1.62,6.33))
		f.rod(p-X*.491,p+X*.491,3.072,-1.,14)
		f.paint(OCHRE,.4,.24)
		f.rod(p-X*.215,p+X*.215,3.11,-1.,14)
		f.paint(SILVER,.35,.57)
		var valve:Vector3=hub+X*s*11.26
		f.pipe([valve,valve+X*s*1.47,valve+X*s*1.47-Y*3.76],.512)
		Hardware.coupling(f,valve+X*s*.713,X,.512)
		Hardware.coupling(f,valve+X*s*1.47-Y*2.671,Y,.512)
	f.paint(INK,.41,.48)
	f.bevel(Vector3(11.65,3.5,7.75),Vector3(5.47,7.,7.05),Basis.IDENTITY,.28)
	f.paint(SILVER,.41,.58)
	for i in 7:f.box(Vector3(11.65,1.46+i*.67,11.52),Vector3(4.61,.29,.71),Basis(X,.314))
	f.paint(RED,.4,.23)
	f.box(Vector3(11.65,7.,7.75),Vector3(5.88,.73,7.69))
	f.paint(ICE,.31,.06,2.1)
	f.box(Vector3(11.65,6.53,11.55),Vector3(3.54,.26,.41))
	F.many(parent,"ReturnReceivers",f.mesh(),W.lit([[Vector3(8.,7.05,13.2),22.,ICE,2.23]],{"lamp_soft":.008}),poses,[],583.,false,0.,760.)

# The two upper freight buffers flank the control gallery. Keep the deck,
# service carts, customs doors and the existing fan faces unobstructed.
func _racks(parent:Node3D):
	var f:=F.new()
	f.paint(INK,.55,.44)
	f.box(Vector3(0,10.,2.05),Vector3(33.,20.,4.1))
	for i in 3:
		f.paint(STEEL,.41,.53)
		f.box(Vector3(0,i*9.1,6.2),Vector3(34.4,1.041,12.68))
		f.paint(OCHRE,.45,.11)
		f.box(Vector3(0,i*9.1,12.61),Vector3(34.52,.638,.29))
		if i==0:continue
		f.paint(WHITE,.41,.1,2.69)
		f.box(Vector3(0,i*9.1-.66,12.11),Vector3(32.46,.281,1.04))
	for i in 4:
		var x:=10.76*(i-1.5)
		f.paint(RED,.46,.14)
		f.box(Vector3(x,9.28,11.69),Vector3(1.16,20.06,1.66))
		f.box(Vector3(x,-2.386,6.),Vector3(.81,1.53,13.12),Basis(X,-.317))
		if i==3:continue
		for j in 2:
			var pos:=Vector3(x+5.38,j*9.1+3.78,7.611)
			var tint:Color=[Color("305259"),Color("944431"),STEEL,Color("858b84"),Color("916039"),INK][i+3*j]
			f.paint(tint,.471,.19)
			f.bevel(pos,Vector3(9.04,6.57,6.3),Basis.IDENTITY,.24)
			f.paint(tint.darkened(.32),.431,.27)
			for k in 9:f.box(pos+Vector3((k-4)*.92,0,3.22),Vector3(.477,5.86,.216))
			f.paint(INK,.4,.42)
			for s in [-1.,1.]:f.box(pos+Vector3(3.96*s,0,3.46),Vector3(.39,6.58,.41))
			for s in [-1.,1.]:
				var lock:=pos+Vector3(s*.77,0,3.54)
				f.paint(SILVER,.38,.57)
				f.rod(lock-Y*3.13,lock+Y*3.13,.176,-1.,6)
				f.paint(INK,.44,.48)
				for y in [-2.34,2.34]:f.box(lock+Y*y,Vector3(.76,.51,.44))
			f.paint(SILVER,.47,.12)
			f.box(pos+Vector3(-1.87,1.58,3.48),Vector3(2.86,1.33,.123))
			f.paint(INK,.56,.12)
			for m in 4:f.box(pos+Vector3(-2.91+.39*m,1.58,3.59),Vector3(.176,.876,.107))
	var rack:=W.lit([[Vector3(0,8.43,15.),24.,ICE,1.31],[Vector3(0,17.55,15.),23.,GOLD,1.37]],{"lamp_soft":.003})
	var poses:=[]
	for x in [-110.,110.]:poses.append(Transform3D(Basis.IDENTITY,Vector3(x,-192.,216.)))
	F.many(parent,"FreightBuffers",f.mesh(),rack,poses,[],674.,false,0.,760.)
