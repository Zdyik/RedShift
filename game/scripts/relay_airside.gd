extends RefCounted
## Concourse mezzanine. Nothing projects into the walkable volume below
## the suspended boards. The four low planters sit on the projector itself.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const G=preload("res://scripts/relay_garden.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("11202e")
const FRAME:=Color("354d5e")
const IVORY:=Color("d2cdc1")
const COPPER:=Color("bd6435")
const AMBER:=Color("ffb235")
const MINT:=Color("46e4ca")
const PAPER:=Color("d7f5ff")
const RADIUS:=19.8

func build(inside:Node3D,frame:Transform3D,loading = null):
	var room:=Node3D.new()
	room.name="TransferGardens"
	room.transform=frame
	inside.add_child(room)
	var greenery:=[]
	_balconies(room,greenery,loading)
	if loading: await loading.step()
	_boards(room,loading)
	if loading: await loading.step()
	_atrium(room,greenery,loading)
	if loading: await loading.step()
	var tree:=G.tree(2,11)
	var leaf:=G.Canopy.material({"tint":Color("a0edbf"),"petals":.095,"petal":Color("ffc583")})
	F.many(room,"Orchard",tree[0],G.bark_material(),greenery,[],105.,true,0.,100.)
	F.many(room,"Crown",tree[1],leaf,greenery,[],105.,true,1.,100.)

func _balconies(room:Node3D,greenery:Array,loading):
	# Two crescents of planted skywalk, carried on stayed crossheads.
	var f:=F.new(loading,"airside_skywalks")
	var poses:=[]
	for side in 2:
		var turn:=Basis(Y,PI*side)
		poses.append(Transform3D(turn,Vector3.ZERO))
		for i in 7:
			var rot:=turn*Basis(Y,(i-3)*.305)
			var scale_x:float=.83+.19*sin(7.32*i+side)
			var scale_y:float=.92+.26*cos(i*2.8+side)
			var basis:=rot*Basis(Y,i*1.78)*Basis.from_scale(Vector3(scale_x,scale_y,scale_x))
			greenery.append(Transform3D(basis,rot*Vector3(18.49,9.86,0)))
	for j in 32:
		var a:float=(j-15.5)*.069
		f.at=Transform3D(Basis(Y,a),Vector3.ZERO)
		f.paint(FRAME,.39,.56)
		f.box(Vector3(RADIUS,8.97,0),Vector3(5.28,.85,1.536))
		f.paint(IVORY,.42,.16)
		f.box(Vector3(17.275,9.29,0),Vector3(.54,1.46,1.181))
		f.paint(COPPER,.37,.36)
		f.box(Vector3(17.09,9.83,0),Vector3(.38,.25,1.185))
		f.paint(INK,.52,.06)
		f.box(Vector3(18.55,9.598,0),Vector3(2.22,.52,1.382))
		f.paint(AMBER,.34,.13,1.85)
		f.box(Vector3(16.941,8.679,0),Vector3(.179,.085,1.182))
		f.paint(IVORY,.39,.35)
		f.box(Vector3(RADIUS,8.43,0),Vector3(5.52,.25,.151))
		f.paint(PAPER,.33,.15,1.81)
		f.box(Vector3(RADIUS,8.29,0),Vector3(3.01,.047,.075))
		f.paint(FRAME,.41,.61)
		for x in [17.154,22.347]:
			f.rod(Vector3(x,9.32,0),Vector3(x,10.682,0),.049,-1.,6,false)
			for y in [10.247,10.668]:
				f.box(Vector3(x,y,0),Vector3(.084,.084,x*.07))
		if j%4==1:
			# Outer tie rods terminate in the ceiling, with a short
			# diagonal tension member supporting the inner garden lip.
			f.paint(INK,.47,.43)
			f.box(Vector3(RADIUS,8.176,0),Vector3(6.24,.466,.44))
			f.rod(Vector3(22.7,8.03,0),Vector3(22.7,23.94,0),.163,-1.,10)
			f.paint(COPPER,.36,.45)
			f.rod(Vector3(16.81,8.27,0),Vector3(12.76,23.85,0),.149,-1.,9)
			f.rod(Vector3(16.81,8.27,0),Vector3(16.613,9.03,0),.247,-1.,9)
			f.paint(IVORY,.46,.21)
			f.rod(Vector3(12.76,23.84,0),Vector3(22.7,23.84,0),.36,-1.,8)
	# The two gallery links run out to the illuminated clerestory.
	f.at=Transform3D.IDENTITY
	for side in [-1.,1.]:
		var p:=Vector3(23.04,9.29,side*10.42)
		f.paint(FRAME,.39,.54)
		f.box(p,Vector3(8.75,.72,3.316))
		f.paint(IVORY,.41,.14)
		for z in [-1.56,1.56]:
			f.box(p+Z*z,Vector3(8.88,.86,.27))
			f.box(p+Z*z+Y*1.53,Vector3(8.88,.113,.113))
			for k in 9:
				f.box(p+Vector3(-4.33+k*1.083,.91,z),Vector3(.075,1.21,.075))
		f.paint(AMBER,.32,.13,1.74)
		f.box(p-Y*.372,Vector3(8.68,.08,.27))
	F.many(room,"Skywalks",f.mesh(),W.lit([]),poses,[],135.,false,0.,97.)

func _boards(room:Node3D,loading):
	var f:=F.new(loading,"airside_boards")
	# Printed flight strips. This is static scenery, independent of the
	# interactive lift directory and its live destinations behind the globe.
	for side in [-1.,1.]:
		var inbound:bool=side<0.
		var tint:Color=MINT if inbound else AMBER
		var face:=Transform3D(Basis(Y,-side*.281),Vector3(side*13.48,5.86,-1.65))
		f.at=face
		f.paint(FRAME,.4,.58)
		f.bevel(Vector3.ZERO,Vector3(12.62,4.68,.52),Basis.IDENTITY,.129)
		for x:float in [-5.18,5.18]:
			var h:float=18.12 if side*x<0. else 2.94
			var pin:=X*x
			f.paint(INK,.38,.59)
			f.rod(pin+Y*2.26,pin+Y*h,.109,-1.,12)
			f.bevel(pin+Y*2.411,Vector3(.635,.336,.498),Basis.IDENTITY,.045)
			f.paint(COPPER,.33,.62)
			f.turned(pin,[Vector2(.218,2.542),Vector2(.218,2.627),Vector2(.158,2.66),Vector2(.14,2.718),Vector2(.14,2.837),Vector2(.116,2.848)],16)
			f.paint(IVORY,.38,.27)
			for dir:float in [-1.,1.]:
				var fastener:=pin+Vector3(dir*.206,2.457,0)
				f.rod(fastener-Z*.273,fastener+Z*.273,.047,-1.,6)
			f.rod(pin+Y*(h-.215),pin+Y*(h-.085),.171,.19,12)
		f.paint(INK,.38,.12)
		f.box(Z*.277,Vector3(12.34,4.44,.092))
		# Satin printed header under a narrow edge light. Keep the dark
		# text readable when the concourse lamps shine on the panel.
		f.paint(tint.darkened(.23),.65,.014,.46)
		f.box(Vector3(0,1.649,.342),Vector3(11.94,.926,.064))
		f.paint(FRAME,.42,.48)
		f.bevel(Vector3(0,2.163,.452),Vector3(12.2,.09,.42),Basis.IDENTITY,.019)
		f.paint(tint,.38,.03,.94)
		f.box(Vector3(0,2.119,.543),Vector3(11.87,.019,.057))
		_type(room,face,"ARRIVALS" if inbound else "DEPARTURES",Vector3(-5.61,1.651,.377),.839,INK,Kit.Type.DIN)
		_type(room,face,"GATE",Vector3(3.85,1.651,.377),.66,INK,Kit.Type.DIN)
		var lines:Array=[
			["KV 307","SHUTTLE","A1"],["LT 402","COURIER","A3"],
			["RW 125","LINER","B7"],["TK 082","TANKER","C4"]
		] if inbound else [
			["KS 440","EXPRESS","B2"],["HL 711","SHUTTLE","A5"],
			["SC 318","MAIL","C2"],["NW 256","FREIGHT","C8"]
		]
		for k in 4:
			var y:float=.699-k*.77
			f.paint(FRAME,.42,.32)
			f.box(Vector3(0,y-.373,.339),Vector3(11.856,.024,.022))
			f.paint(tint,.35,.12,1.67)
			f.box(Vector3(-5.852,y,.363),Vector3(.084,.45,.028))
			# Actual columns keep the gates and destinations aligned when a
			# narrow I and a wide W occupy different amounts of the row.
			for col in 3:
				var x:float=[-5.58,-1.66,3.85][col]
				_type(room,face,lines[k][col],Vector3(x,y,.327),.695,PAPER,Kit.Type.DATA)
		f.paint(COPPER,.36,.49)
		for x in [-6.14,6.14]:
			f.box(Vector3(x,0,.32),Vector3(.078,4.383,.116))
		# Service side faces arriving traffic. Six removable cassettes share
		# the bottom light trough and have separate folded cooling grilles.
		for j in 6:
			var cover:=Vector3((j-2.5)*2.016,0,-.295)
			f.paint(INK,.44,.37)
			f.bevel(cover,Vector3(1.995,4.342,.15),Basis.IDENTITY,.033)
			f.paint(FRAME,.34,.55)
			f.bevel(cover-Z*.067,Vector3(1.915,4.264,.076),Basis.IDENTITY,.016)
			for s:float in [-1.,1.]:
				var grille:=cover+Vector3(0,s*1.413,-.116)
				f.paint(INK,.51,.13)
				f.box(grille,Vector3(1.563,.884,.048))
				f.paint(IVORY,.39,.18)
				for k in 6:f.box(grille+Vector3(0,(k-2.5)*.139,-.033),Vector3(1.537,.044,.123),Basis(X,-.51))
				f.paint(COPPER,.35,.54)
				var latch:=cover+Vector3(s*.853,0,-.13)
				f.bevel(latch,Vector3(.11,.47,.085),Basis.IDENTITY,.017)
		f.paint(INK,.41,.34)
		f.bevel(Vector3(0,-2.348,0),Vector3(11.84,.101,.372),Basis.IDENTITY,.024)
		f.paint(PAPER,.42,.08,.82)
		for k in 8:f.box(Vector3((k-3.5)*1.428,-2.407,0),Vector3(1.394,.042,.255))
	f.place(room,"FlightBoards",W.lit([]),122.,false,loading)

func _type(room:Node3D,face:Transform3D,text:String,p:Vector3,size:float,tint:Color,font:Font):
	var label:=Kit.label(room,text,face*p,96,tint,1.,Vector3.ZERO,font,"ink" if font==Kit.Type.DIN else "glass")
	label.basis=face.basis
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	label.pixel_size=size/96.
	label.visibility_range_end=79.
	label.visibility_range_end_margin=4.

func _atrium(room:Node3D,greenery:Array,loading):
	var f:=F.new(loading,"airside_rim")
	for i in 4:
		var rot:=Basis(Y,PI*.25+i*PI*.5)
		var p:=rot*Vector3(0,1.179,4.761)
		var size:float=.458+.059*sin(i*2.)
		greenery.append(Transform3D(rot*Basis.from_scale(Vector3(.353,size,.353)),p+Y*.53))
		_planter(f,p,rot,i)
	# Shallow wayfinding inlays curve out towards each wing, outside the
	# brass circle around the hologram and the existing customs lane.
	for side in [-1.,1.]:
		f.at=Transform3D(Basis(Y,0. if side>0. else PI),Vector3.ZERO)
		for j in 25:
			var a:float=(j-12)*.098
			var rot:=Basis(Y,a)
			var p:=rot*Vector3(12.95,.019,0)
			f.paint(FRAME,.51,.28)
			f.box(p,Vector3(1.394,.028,1.277),rot)
			f.paint(AMBER if side<0. else MINT,.4,.12,1.16)
			f.box(p+Y*.021,Vector3(.088,.013,1.235),rot)
			f.paint(IVORY,.46,.17)
			f.box(p+Y*.022,Vector3(.814,.015,.05),rot)
		f.paint(COPPER,.42,.39)
		for z in [-1.92,1.92]:
			f.box(Vector3(20.6,.022,z),Vector3(14.,.038,.162))
	f.place(room,"GardenRim",W.lit([]),99.,true,loading)

func _planter(f:F,p:Vector3,rot:Basis,seed_index:int):
	# Recessed plinth, thrown ceramic, rolled rim and a drip line just
	# above the soil. Keep the original trunk origin and pot envelope.
	f.paint(INK,.57,.2)
	f.rod(p,p+Y*.106,.493,.526,24)
	f.paint(COPPER,.34,.62)
	f.turned(p,[Vector2(.489,.031),Vector2(.528,.042),Vector2(.536,.07),Vector2(.536,.096)],32)
	f.paint(IVORY,.42,.08)
	f.turned(p,[Vector2(.495,.086),Vector2(.554,.093),Vector2(.589,.125),Vector2(.609,.174),Vector2(.633,.39),Vector2(.633,.456),Vector2(.616,.498)],32)
	f.paint(FRAME,.43,.31)
	f.rod(p+Y*.463,p+Y*.553,.625,.638,32)
	f.paint(COPPER,.31,.61)
	f.turned(p,[Vector2(.615,.483),Vector2(.651,.493),Vector2(.66,.513),Vector2(.66,.548),Vector2(.646,.575),Vector2(.619,.581),Vector2(.594,.571),Vector2(.581,.548)],32)
	f.ring(p+Y*.165,Y,.605,.012,32,6)
	f.paint(Color("46382d"),.91,.02)
	f.rod(p+Y*.537,p+Y*.557,.596,-1.,32)
	f.paint(INK,.62,.04)
	f.ring(p+Y*.566,Y,.508,.014,32,6)
	for j in 20:
		var a:=float(j)*2.4+seed_index
		var turn:=rot*Basis(Y,a)
		var point:=p+turn*Vector3(.361+.087*cos(a*5.),.554,0)
		f.paint(Color("746857").lerp(Color("a39782"),.5+.5*sin(a*7.)),.76,.04)
		f.ball(point,Vector3(.049,.029,.077),7,4,turn*Basis(Y,a*.3))
	for j in 4:
		var turn:=rot*Basis(Y,j*PI*.5)
		var slot:=p+turn*Vector3(0,.361,.63)
		f.paint(FRAME,.4,.32)
		f.bevel(slot,Vector3(.25,.101,.042),turn,.008)
		f.paint(INK,.58,.07)
		f.box(slot+turn.z*.019,Vector3(.223,.072,.011),turn)
		f.paint(COPPER,.32,.62)
		f.box(slot+turn.z*.026+Y*.026,Vector3(.224,.019,.02),turn)
		f.rod(p+Y*.543+turn.z*.51,p+Y*.58+turn.z*.51,.026,-1.,8)
