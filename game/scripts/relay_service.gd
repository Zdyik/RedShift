extends RefCounted
## Bay 3 at work: the gantry that comes out to the Kestrel once she is down, cranes and carts shifting freight,
## crews at the other pads, air being moved by things large enough to move it, and the lock between the hall
## and open space. Station-local positions. Everything stands clear of the flight path and the camera moves in
## chapters/ch01_shots.gd: nothing taller than a cart between x -120 and x 118 except at the pads' far edges.
const Forge = preload("res://scripts/relay_forge.gd")
const Hardware=preload("res://scripts/dock_hardware.gd")
const Works = preload("res://scripts/relay_works.gd")
const Crowd = preload("res://scripts/relay_crowd.gd")
const Fleet = preload("res://scripts/relay_fleet.gd")
const Dressing = preload("res://scripts/bay_dressing.gd")
const FLOOR := -205.0
const STEEL := Color(.38,.40,.43)
const DARK := Color(.11,.12,.14)
const PALE := Color(.58,.60,.62)
const SAFETY := Color(.76,.42,.08)
const HI_VIS := Color(.80,.42,.10)
const WHITE_ := Color(.92,.96,1.)
const SODIUM := Color(1.,.62,.28)
const CELLS := Vector2(4,4)
enum {GANTRY, PROPELLANT, CARGO, PRESSURE, CRANE, SERVICE, CREW, AIR_WALL, CAFE, QUIET, ORCHARD, POND, SCOPE, BREAD, CONCOURSE, SUITS}
var st: Station
var root: Node3D
var gantry_mats := []
var crane_mats: Array[ShaderMaterial] = []
var flight_reserved := false
var clearance := 0.
var reach := 0.
var steam := []
var pedestrian: PlayerTP
var carts: Array[AnimatableBody3D]=[]
var cart_times: Array[float]=[]
var stacker: AnimatableBody3D
var stacker_time:=.12

func build(station: Station, parent: Node3D, tunnel: Node3D, detail := 1., loading = null):
	st = station
	root = Node3D.new()
	root.name = "Service"
	parent.add_child(root)
	_gantry()
	_cranes()
	if loading: await loading.step()
	_freight()
	_carts()
	if loading: await loading.step()
	_air()
	_pads()
	if loading: await loading.step()
	_lock(tunnel)
	_drones(detail)
	_steam()

static func art_mat(lamps: Array, more := {}) -> ShaderMaterial:
	return Works.lit(lamps,{"art":load("res://assets/ui/signs/sheet_works.png"),"wear":.7,"grime":.65}.merged(more))

static func sign_(f: Forge, cell: int, at: Vector3, size: Vector2, turn := Basis.IDENTITY, glow := .9):
	f.paint(DARK,.45,.5)
	f.box(at-turn.z*.07,Vector3(size.x+.16,size.y+.16,.12),turn)
	f.paint(Color.WHITE,.4,0.,glow,Forge.ART)
	f.panel(at+turn.z*.002,size,turn,cell,CELLS)

# ------------------------------------------------------------------ pad 3
## Gantry 3 stands against the wall and reaches for the ship when she is down: three arms, each with a deck,
## two people and a lamp ring on the end. x 0 is the tower line, the ship lies toward -x.
func _gantry():
	var f := Forge.new()
	f.paint(STEEL,.5,.55)
	for z in [-26.,0.,26.]:
		for x in [0.,5.]: f.truss(Vector3(x,0,z),Vector3(x,21.5,z),1.5,1.5,.11,14,Vector3(0,0,1))
	for x in [0.,5.]: f.truss(Vector3(x,21.5,-27),Vector3(x,21.5,27),1.6,1.6,.12,34)
	for z in [-26.,-13.,0.,13.,26.]: f.truss(Vector3(0,21.5,z),Vector3(5,21.5,z),1.,1.,.08,4)
	f.paint(DARK,.6,.5)
	var at:=Vector3(126.5,FLOOR,404.)
	var solid:=Kit.collision_body(root,at)
	solid.name="GantryFrame"
	for y in [7.,14.]:
		_gantry_plate(f,solid,Vector3(2.5,y,0),Vector3(5.6,.22,55))
		var entry:float=-4.04 if y<10. else -15.1
		_gantry_plate(f,solid,Vector3(7.19,y,entry),Vector3(4.02,.22,1.94))
		f.paint(SAFETY,.55,.3)
		for span in [[-27.4,entry-.97],[entry+.97,27.4]]:
			_guard(f,solid,Vector3(5.2,y+.1,span[0]),Vector3(5.2,y+.1,span[1]))
		for s in [-1.,1.]:_guard(f,solid,Vector3(-.2,y+.1,s*27.4),Vector3(5.2,y+.1,s*27.4))
		for z0 in [-27.4,-15.,-2.,10.,22.]:_guard(f,solid,Vector3(-.2,y+.1,z0),Vector3(-.2,y+.1,z0+6.))
		var edge:float=entry+(.94 if y<10. else -.94)
		_guard(f,solid,Vector3(5.2,y+.1,edge),Vector3(9.16,y+.1,edge))
		_guard(f,solid,Vector3(9.16,y+.1,entry-.94),Vector3(9.16,y+.1,entry+.94))
		f.paint(DARK,.6,.5)
	# Side-by-side flights with a full turn landing. Each tread meets
	# one continuous slope, avoiding a lip at the start and end of a run.
	for k in 2:
		var x:=6.42+1.84*k
		var a:=Vector3(x,0. if k==0 else 7.11,-14.16 if k==0 else -5.01)
		var b:=Vector3(x,7.11 if k==0 else 14.11,-5.01 if k==0 else -14.13)
		var slope:=Basis(Vector3.RIGHT,-atan((b.y-a.y)/(b.z-a.z)))
		Kit.box_part(solid,(a+b)*.5-slope.y*.11,Vector3(1.78,.22,a.distance_to(b)+.08),slope)
		f.paint(Color(.30,.32,.34),.55,.4)
		# open treads between two plate stringers, each with a turned-down nose and a painted edge
		var way:=signf(b.z-a.z)
		for i in 28:
			var p:=a.lerp(b,(i+.5)/28.)
			f.paint(Color(.30,.32,.34),.55,.4)
			f.box(p-Vector3.UP*.012,Vector3(1.70,.024,.29))
			f.box(p+Vector3(0,-.055,-way*.143),Vector3(1.70,.075,.012))
			for s in [-1.,1.]: f.box(p+Vector3(s*.845,-.05,0),Vector3(.012,.10,.26))
			f.paint(SAFETY,.55,.2)
			f.box(p+Vector3(0,.001,-way*.128),Vector3(1.70,.006,.036))
		f.paint(STEEL,.5,.55)
		for s in [-.872,.872]:
			f.box((a+b)*.5+Vector3.RIGHT*s-slope.y*.06,Vector3(.016,.32,a.distance_to(b)+.30),slope)
			for h in [-.16,.16]: f.box((a+b)*.5+Vector3.RIGHT*(s+signf(s)*.035)+slope.y*(h-.06),Vector3(.075,.016,a.distance_to(b)+.30),slope)
		f.paint(SAFETY,.55,.3)
		for s in [-.89,.89]:_guard(f,solid,a+Vector3.RIGHT*s,b+Vector3.RIGHT*s)
	for z in [-26.,0.,26.]:
		for x in [0.,5.]:
			Kit.box_part(solid,Vector3(x,.575,z),Vector3(1.8,1.15,3.2))
			Kit.box_part(solid,Vector3(x,11.2,z),Vector3(1.68,20.6,1.68))
	for k in 3:
		Kit.cylinder_part(solid,Vector3(2.4,3.,21.48+k*1.6),1.71,1.06,Basis(Vector3.RIGHT,PI*.5))
	# feet, bogies and the rail they run on
	for x in [0.,5.]:
		f.paint(Color(.30,.31,.32),.35,.8)
		f.box(Vector3(x,.05,0),Vector3(.5,.12,76))
		for z in [-26.,0.,26.]:
			f.paint(SAFETY,.55,.3)
			f.bevel(Vector3(x,.75,z),Vector3(1.8,.8,3.2),Basis.IDENTITY,.092)
			f.paint(DARK,.4,.6)
			for w in [-1.,1.]:
				f.rod(Vector3(x-.4,.36,z+w),Vector3(x+.4,.36,z+w),.34,.34,14)
				for s in [-1.,1.]:
					var boss:=Vector3(x+s*.89,.719,z+w)
					f.paint(STEEL,.3,.66)
					f.rod(boss,boss+Vector3.RIGHT*s*.046,.298,.253,14)
					f.paint(DARK,.4,.6)
					f.rod(boss+Vector3.RIGHT*s*.046,boss+Vector3.RIGHT*s*.089,.139,-1.,6)
	# the arms
	var arms := [[-17.,8.4,14.5],[2.,15.4,11.5],[19.,8.4,14.5]]
	for a in arms:
		var z: float = a[0]
		var y: float = a[1]
		var go: float = -a[2]
		Kit.box_part(solid,Vector3(1.6,y,z),Vector3(7.6,1.9,2.2))
		f.pivot = Vector2.INF
		f.paint(SAFETY,.55,.3)
		f.box(Vector3(1.6,y,z),Vector3(7.6,1.9,2.2))
		f.paint(DARK,.5,.6)
		f.box(Vector3(-2.3,y,z),Vector3(.3,2.3,2.6))
		f.pivot = Vector2(go,0)
		f.paint(PALE,.35,.6,0.,Forge.DOOR)
		# long enough that its heel is still in the sleeve when the head is at the hull
		f.box(Vector3(5.,y,z),Vector3(18.,1.3,1.5))
		for i in 13: f.box(Vector3(-3.4+i*1.35,y,z),Vector3(.12,1.44,1.64))
		# working deck on the end of it
		f.paint(DARK,.6,.5,0.,Forge.DOOR)
		f.box(Vector3(-5.4,y-1.0,z),Vector3(3.2,.18,6.4))
		f.paint(SAFETY,.55,.3,0.,Forge.DOOR)
		Works.railing(f,Vector3(-4.,y-.9,z-3.1),Vector3(-4.,y-.9,z+3.1),1.1,1.5)
		for s in [-3.1,3.1]: Works.railing(f,Vector3(-6.9,y-.9,z+s),Vector3(-4.,y-.9,z+s),1.1,1.5)
		f.paint(Color(.30,.31,.33),.45,.5,0.,Forge.DOOR)
		f.box(Vector3(-5.4,y-.5,z+2.3),Vector3(1.1,.9,.8))
		f.pivot = Vector2.INF
	f.paint(WHITE_,.3,0.,8.,Forge.LAMP)
	for z in [-22.,-8.,8.,22.]: f.box(Vector3(-.9,20.4,z),Vector3(.6,.4,1.8),Basis(Vector3(0,0,1),-.6))
	f.paint(Color(1.,.55,.08),.4,0.,12.,Forge.BLINK)
	for z in [-26.,26.]: f.ball(Vector3(0,22.8,z),Vector3.ONE*.24,8,5)
	sign_(f,GANTRY,Vector3(-1.,18.2,-13.),Vector2(6.8,3.4),Basis(Vector3.UP,-PI*.5),.8)
	sign_(f,SERVICE,Vector3(-1.,4.2,7.),Vector2(6.4,3.2),Basis(Vector3.UP,-PI*.5),1.7)
	sign_(f,PROPELLANT,Vector3(-1.,18.2,14.),Vector2(6.8,3.4),Basis(Vector3.UP,-PI*.5),.8)
	# umbilicals coiled at the tail end, ready
	for k in 3:
		var spool:=Vector3(2.4,3.,21.48+k*1.6)
		f.paint([Color(.46,.12,.08),Color(.62,.64,.62),Color(.12,.32,.42)][k],.53,.13)
		f.rod(spool-Vector3.BACK*.47,spool+Vector3.BACK*.47,1.399,-1.,24)
		for i in 6:
			f.ring(spool+Vector3.BACK*(i-2.5)*.151,Vector3.BACK,1.428,.079,24,5)
		f.paint(DARK,.5,.5)
		for q in [20.95,21.95]: f.rod(Vector3(2.4,3.,q+k*1.6),Vector3(2.4,3.,q+.06+k*1.6),1.71,1.71,28)
		for side in [-1.,1.]:
			var face:Vector3=spool+Vector3.BACK*side*.54
			f.paint(STEEL,.38,.6)
			for i in 3:f.box(face,Vector3(3.19,.143,.062),Basis(Vector3.BACK,PI*i/3.))
			f.paint(SAFETY,.38,.2)
			f.rod(face,face+Vector3.BACK*side*.097,.48,.399,16)
	f.paint(STEEL,.36,.62)
	f.rod(Vector3(2.4,3.,20.53),Vector3(2.4,3.,25.68),.199,-1.,16)
	for z in [20.72,25.45]:
		f.rod(Vector3(2.4,3.,z),Vector3(2.4,6.91,z),.139,-1.,12)
		f.box(Vector3(2.4,6.84,z),Vector3(.561,.135,.581))
	# crew on the fixed decks and at the foot
	for e in [[2.6,7.1,-22.,1.4,3],[3.4,7.1,-6.,-1.5,1],[2.2,14.1,12.,1.6,3],[-2.4,0.,-9.,1.9,3],[-3.2,0.,-7.6,-1.2,1],[-2.6,0.,24.,1.2,3]]:
		Crowd.still(f,Vector3(e[0],e[1],e[2]),e[3],e[4],HI_VIS if e[4]==3 else Color(.24,.28,.34),2 if e[4]==3 else 0)
	var lamps := [[Vector3(-3,19,-20),24.,WHITE_,1.8],[Vector3(-3,19,0),24.,WHITE_,1.8],[Vector3(-3,19,20),24.,WHITE_,1.8],[Vector3(8,10.,0),26.,SODIUM,1.6],[Vector3(8,3.,-18),18.,SODIUM,1.6],[Vector3(-6,2.6,7.),12.,Color(.4,.8,1.),1.2]]
	var mat := art_mat(lamps,{"lamp_soft":.018})
	gantry_mats.append(mat)
	f.place(root,"Gantry3",mat).position = at
	# The people on the arms ride with them. Their paint has its own kinds, so they get a mesh of their own.
	for a in arms:
		var g := Forge.new()
		Crowd.still(g,Vector3(-5.9,a[1]-.9,a[0]-1.3),PI*.5,3,HI_VIS,2)
		Crowd.still(g,Vector3(-5.6,a[1]-.9,a[0]+.9),PI*.5+.3,3,HI_VIS,2)
		g.paint(WHITE_,.3,0.,9.,Forge.LAMP)
		g.ring(Vector3(-7.1,a[1]+1.1,a[0]),Vector3.RIGHT,.75,.05,24,5)
		g.paint(DARK,.5,.5)
		g.ring(Vector3(-7.0,a[1]+1.1,a[0]),Vector3.RIGHT,.75,.10,24,6)
		g.rod(Vector3(-6.9,a[1]-.9,a[0]),Vector3(-6.9,a[1]+.4,a[0]),.05,.05,6)
		g.paint(Color(.35,.85,1.),.3,0.,1.6,Forge.SCREEN)
		g.panel(Vector3(-5.4,a[1]+.35,a[0]+1.88),Vector2(.9,.6),Basis(Vector3.UP,PI))
		var mi := g.place(root,"GantryCrew",art_mat([[Vector3(-7.4,a[1]+1.1,a[0]),7.,WHITE_,2.]]))
		mi.position = at
		mi.set_meta("go",-float(a[2]))
		mi.set_meta("home",at)
		riders.append(mi)

func _gantry_plate(f:Forge,body:StaticBody3D,p:Vector3,size:Vector3):
	# Chequer plate on rolled beams with a channel all round, not a slab.
	f.box(p+Vector3.UP*(size.y*.5-.012),Vector3(size.x,.024,size.z))
	for s in [-1.,1.]:
		f.box(p+Vector3(s*(size.x*.5-.012),-.09,0),Vector3(.024,.36,size.z))
		f.box(p+Vector3(0,-.09,s*(size.z*.5-.012)),Vector3(size.x,.36,.024))
		for y in [-.258,.075]:
			f.box(p+Vector3(s*(size.x*.5+.035),y,0),Vector3(.09,.022,size.z))
			f.box(p+Vector3(0,y,s*(size.z*.5+.035)),Vector3(size.x,.022,.09))
	var n:=maxi(1,int(size.z/2.9))
	for i in n:
		var z:=-size.z*.5+(i+.5)*size.z/n
		f.box(p+Vector3(0,-.02,z),Vector3(size.x-.05,.20,.012))
		f.box(p+Vector3(0,-.12,z),Vector3(size.x-.05,.016,.11))
	if size.x>5.: for x in [-1.4,1.4]:
		f.box(p+Vector3(x,-.10,0),Vector3(.014,.30,size.z-.05))
		f.box(p+Vector3(x,-.25,0),Vector3(.15,.018,size.z-.05))
	Kit.box_part(body,p,size)

func _guard(f:Forge,body:StaticBody3D,a:Vector3,b:Vector3):
	Works.railing(f,a,b)
	for h in [.605,1.1]:Kit.rail_part(body,a+Vector3.UP*h,b+Vector3.UP*h,.054)

var riders: Array[MeshInstance3D] = []

func tick(delta: float):
	# Reel in the hooks before allowing craft onto the service flight deck.
	var next:=move_toward(clearance,1. if flight_reserved else 0.,delta*.6)
	if next!=clearance:
		clearance=next
		for m in crane_mats: m.set_shader_parameter("retract",smoothstep(0.,1.,clearance))
	# Out once the clamps have her, back in before she goes.
	var want := 1. if st.pad_state=="landed" and st.pad_t>3. else 0.
	if is_equal_approx(reach,want): return
	reach = move_toward(reach,want,delta/(9. if want>0. else 4.))
	var s := smoothstep(0.,1.,reach)
	for m in gantry_mats: m.set_shader_parameter("door",s)
	for r in riders: r.position.x = (r.get_meta("home") as Vector3).x+float(r.get_meta("go"))*s

# ------------------------------------------------------------------ overhead
## Two travelling cranes on the runway beams, working the freight side while ships use the other.
func _cranes():
	for e in [[300.,-128.,58.],[520.,-139.,30.]]:
		var f := Forge.new()
		f.paint(SAFETY,.55,.3)
		for s in [-1.7,1.7]: f.truss(Vector3(-143,115.5,s),Vector3(143,115.5,s),2.2,3.4,.16,84)
		f.paint(DARK,.5,.5)
		for x in [-143.,143.]:
			f.box(Vector3(x,116.,0),Vector3(3.4,3.2,8.))
			for z in [-3.,3.]: f.rod(Vector3(x-1.,114.2,z),Vector3(x+1.,114.2,z),.7,.7,14)
		f.pivot = Vector2(e[2],84. if e[0]<400. else 96.)
		f.paint(PALE,.45,.4,0.,Forge.TROLLEY)
		f.bevel(Vector3(e[1],118.4,0),Vector3(6.4,1.8,6.4),Basis.IDENTITY,.21)
		f.bevel(Vector3(e[1]+2.,120.,0),Vector3(2.,1.6,3.),Basis.IDENTITY,.17)
		f.paint(DARK,.36,.6,0.,Forge.TROLLEY)
		for x in [-1.3,1.3]:
			f.rod(Vector3(e[1]+x,117.51,-1.73),Vector3(e[1]+x,117.51,1.73),.433,-1.,12)
		for side in [-1.,1.]:
			for i in 7:f.box(Vector3(e[1]+(i-3)*.739,118.4,side*3.2),Vector3(.321,1.125,.083),Basis(Vector3.BACK,.44))
		f.paint(DARK,.5,.6)
		var rest := 26.
		for q in [[-1.3,-.8],[1.3,-.8],[-1.3,.8],[1.3,.8]]: f.rope(Vector3(e[1]+q[0],117.5,q[1]),Vector3(e[1]+q[0],117.5-rest*.2,q[1]),.05)
		f.paint(SAFETY,.5,.4,0.,Forge.HOOK)
		f.bevel(Vector3(e[1],112.1,0),Vector3(4.4,.7,3.),Basis.IDENTITY,.113)
		f.bevel(Vector3(e[1],111.4,0),Vector3(6.2,.36,2.7))
		f.paint(DARK,.41,.49,0.,Forge.HOOK)
		for x in [-1.3,1.3]:
			f.rod(Vector3(e[1]+x,111.482,0),Vector3(e[1]+x,111.974,0),.456,-1.,12)
			for side in [-1.,1.]:
				f.box(Vector3(e[1]+x*2.063,111.294,side*1.154),Vector3(.426,.415,.409))
		f.paint(Color(.14,.32,.40) if e[0]<400. else Color(.48,.20,.10),.6,.25,0.,Forge.LOAD)
		f.bevel(Vector3(e[1],109.8,0),Vector3(6.1,2.7,2.5),Basis.IDENTITY,.079)
		f.paint(STEEL,.4,.48,0.,Forge.LOAD)
		for side in [-1.,1.]:
			for i in 13:f.box(Vector3(e[1]+(i-6)*.456,109.8,side*1.252),Vector3(.119,2.571,.106))
			f.box(Vector3(e[1],108.61,side*1.252),Vector3(6.014,.206,.157))
		f.paint(Color(1.,.55,.08),.4,0.,12.,Forge.BLINK)
		f.pivot = Vector2.INF
		for x in [-141.,141.]: f.ball(Vector3(x,118.4,0),Vector3.ONE*.4,8,5)
		f.paint(WHITE_,.3,0.,7.,Forge.LAMP)
		for x in [-90.,-45.,0.,45.,90.]: f.box(Vector3(x,113.3,0),Vector3(3.,.3,1.2))
		var paint:=art_mat([[Vector3(-90,112,0),34.,WHITE_,1.6],[Vector3(-30,112,0),34.,WHITE_,1.6],[Vector3(30,112,0),34.,WHITE_,1.6],[Vector3(90,112,0),34.,WHITE_,1.6]],{"lamp_soft":.01})
		crane_mats.append(paint)
		f.place(root,"Crane%d" % int(e[0]),paint).position = Vector3(0,FLOOR,e[0])

# ------------------------------------------------------------------ freight
## The freight wall: racks four high, a stacker that works them, and the lift it all comes up in.
func _freight():
	var at:=Vector3(-140.,FLOOR,452.)
	var rack:=Kit.collision_body(root,at)
	rack.name="RackBays"
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var f := Forge.new()
	var hues := [Color(.42,.17,.10),Color(.12,.27,.36),Color(.48,.49,.47),Color(.16,.30,.25),Color(.55,.37,.13),Color(.22,.23,.26)]
	for i in 13:
		var z := i*7.
		f.paint(SAFETY if i%4==0 else STEEL,.5,.5)
		for x in [-2.,2.]: f.rod(Vector3(x,0,z-3.4),Vector3(x,14.6,z-3.4),.13,.13,6)
		for x in [-2.,2.]:Kit.cylinder_part(rack,Vector3(x,7.3,z-3.4),.13,14.6)
		for lev in 4:
			f.paint(STEEL,.5,.5)
			for x in [-2.,2.]:Kit.box_part(rack,Vector3(x,.3+lev*3.6,z),Vector3(.2,.26,7.))
			for x in [-2.,2.]: f.box(Vector3(x,.3+lev*3.6,z),Vector3(.2,.26,7.))
			if rng.randf()<.20: continue
			f.paint(hues[rng.randi()%hues.size()]*rng.randf_range(.8,1.1),.62,.25)
			f.bevel(Vector3(0,1.85+lev*3.6,z),Vector3(3.7,2.7,6.1),Basis.IDENTITY,.09)
			Kit.box_part(rack,Vector3(0,1.85+lev*3.6,z),Vector3(3.7,2.7,6.1))
			f.paint(DARK,.6,.3)
			for q in [-2.,0.,2.]: f.box(Vector3(1.88,1.85+lev*3.6,z+q),Vector3(.05,2.4,.10))
			for h in [.693,3.01]:f.box(Vector3(1.884,h+lev*3.6,z),Vector3(.074,.124,5.871))
			if lev<2:
				f.paint(PALE,.39,.59)
				for j in 8:
					f.box(Vector3(1.861,1.831+lev*3.6,z+(j-3.5)*.692),Vector3(.048,1.994,.079))
				f.paint(SAFETY,.54,.21)
				f.box(Vector3(1.93,2.57+lev*3.6,z+1.31),Vector3(.054,.415,1.057))
			f.paint([Color(.3,1.,.5),Color(1.,.55,.15)][rng.randi()%2],.3,0.,4.,Forge.LAMP)
			f.box(Vector3(2.12,.52+lev*3.6,z+2.6),Vector3(.06,.12,.4))
	# the stacker: a mast that runs the length of the wall
	f.paint(Color(.30,.31,.32),.35,.8)
	f.box(Vector3(4.6,.06,42),Vector3(.5,.14,92))
	stacker=AnimatableBody3D.new()
	stacker.name="Stacker"
	stacker.sync_to_physics=false
	stacker.position=at
	root.add_child(stacker)
	Kit.box_part(stacker,Vector3(4.6,.8,2),Vector3(1.6,1.2,4.6))
	for side in [-1.,1.]:Kit.box_part(stacker,Vector3(4.6,8.2,2+side*1.6),Vector3(.5,14.4,.5))
	Kit.box_part(stacker,Vector3(4.6,9.6,2),Vector3(2.2,2.3,3.))
	var mast:=Forge.new()
	mast.paint(SAFETY,.55,.3)
	mast.bevel(Vector3(4.6,.8,2),Vector3(1.6,1.2,4.6),Basis.IDENTITY,.154)
	for s in [-1.,1.]: mast.box(Vector3(4.6,8.2,2+s*1.6),Vector3(.5,14.4,.5))
	mast.box(Vector3(4.6,15.4,2),Vector3(1.2,.8,4.))
	mast.paint(PALE,.45,.4)
	mast.box(Vector3(4.6,8.6,2),Vector3(2.2,.3,3.))
	mast.box(Vector3(5.3,10.,.6),Vector3(1.2,2.4,1.3))
	mast.paint(Color(.48,.20,.10),.6,.25)
	mast.box(Vector3(4.4,9.9,2.4),Vector3(1.8,2.2,2.))
	mast.paint(DARK,.51,.26)
	mast.bevel(Vector3(5.903,10.11,.6),Vector3(.065,1.568,1.073))
	mast.bevel(Vector3(5.401,.789,2.),Vector3(.067,.894,2.104))
	mast.paint(Color("428193"),.13,.22,0.,Forge.GLASS)
	mast.bevel(Vector3(5.934,10.11,.6),Vector3(.031,1.452,.957))
	for s in [-1.,1.]:
		mast.paint(PALE,.34,.68)
		var leg:=Vector3(4.848,1.423,2.+s*1.6)
		mast.rod(leg,leg+Vector3.UP*13.631,.068,-1.,10)
		mast.rod(leg-Vector3.UP*1.032,leg-Vector3.UP*.57,.175,-1.,12)
		mast.paint(DARK,.48,.37)
		mast.rod(leg-Vector3.UP*.74,leg+Vector3.RIGHT*.572-Vector3.UP*.74,.267,-1.,16)
		mast.paint(STEEL,.34,.59)
		mast.rod(leg+Vector3.RIGHT*.572-Vector3.UP*.74,leg+Vector3.RIGHT*.644-Vector3.UP*.74,.147,-1.,8)
	for i in 6:mast.box(Vector3(5.44,.464+i*.125,2),Vector3(.081,.05,1.88),Basis(Vector3.BACK,.413))
	mast.place(stacker,"Mast",art_mat([]))
	sign_(f,CRANE,Vector3(2.4,16.2,44.),Vector2(7.,3.5),Basis(Vector3.UP,PI*.5),.75)
	var lamps := []
	for i in 4: lamps.append([Vector3(9.,14.,8.+i*24.),26.,WHITE_ if i%2 else SODIUM,1.5])
	f.place(root,"FreightWall",art_mat(lamps,{"lamp_soft":.016})).position = at

	# the lift: a door the height of a house, open, with the next load on the platform
	var g := Forge.new()
	g.paint(Color(.035,.04,.045),.7,.2)
	g.box(Vector3(0,6.1,.2),Vector3(19.,12.2,.3))
	g.paint(STEEL,.5,.5)
	for s in [-1.,1.]:
		g.paint(STEEL,.45,.5)
		g.bevel(Vector3(s*10.2,6.6,1.3),Vector3(1.8,13.2,2.6),Basis.IDENTITY,.19)
		g.paint(DARK,.43,.41)
		g.box(Vector3(s*9.477,6.48,2.62),Vector3(.292,12.86,.177))
		g.box(Vector3(s*10.836,6.48,2.62),Vector3(.28,12.86,.177))
		g.paint(PALE,.34,.69)
		g.rod(Vector3(s*9.252,.159,1.022),Vector3(s*9.252,12.42,1.022),.088,-1.,12)
		for j in 8:
			g.box(Vector3(s*10.15,3.125+j*1.184,2.613),Vector3(.912,.921,.149))
			g.paint(DARK,.46,.48)
			for k in 4:g.box(Vector3(s*10.15,2.948+j*1.184+k*.121,2.693),Vector3(.654,.057,.086),Basis(Vector3.RIGHT,.41))
			g.paint(PALE,.34,.69)
		Hardware.switchbox(g,Vector3(s*10.17,1.452,2.596))
		g.paint(SAFETY,.41,.21)
		g.box(Vector3(s*10.2,.306,2.611),Vector3(1.49,.51,.131))
		g.paint(STEEL,.36,.59)
		g.rod(Vector3(s*10.17,.543,2.664),Vector3(s*10.17,1.181,2.664),.044,-1.,10)
	g.paint(STEEL,.4,.54)
	g.bevel(Vector3(0,13.4,1.3),Vector3(22.2,2.,2.6),Basis.IDENTITY,.211)
	g.paint(DARK,.51,.26)
	g.box(Vector3(0,13.4,2.614),Vector3(18.41,1.221,.314))
	g.paint(PALE,.38,.68)
	for i in 23:g.box(Vector3((i-11)*.778,13.4,2.783),Vector3(.266,1.032,.236),Basis(Vector3.BACK,.371))
	for i in 9:
		g.paint(Color(.72,.52,.07) if i%2==0 else Color(.05,.05,.05),.6,.1)
		g.box(Vector3(-8.8+i*2.2,.06,2.4),Vector3(2.2,.05,1.3))
	g.paint(Color(.26,.28,.30),.5,.5)
	for i in 4:
		var y:=12.2-i*.7
		g.paint(STEEL,.45,.52)
		g.bevel(Vector3(0,y,.9-i*.08),Vector3(18.4,.68,.18))
		g.paint(DARK,.46,.4)
		for j in 9:g.box(Vector3((j-4)*2.,y,1.-i*.08),Vector3(.111,.713,.058))
	g.paint(SAFETY,.42,.2)
	g.bevel(Vector3(0,9.729,.828),Vector3(18.42,.212,.531))
	g.paint(DARK,.43,.24)
	for i in 29:g.box(Vector3((i-14)*.621,9.729,1.096),Vector3(.302,.229,.016),Basis(Vector3.BACK,.52))
	for i in 3:
		g.paint(hues[(i*2+1)%6],.62,.25)
		var crate:=Vector3(-5.6+i*5.4,1.7,1.0)
		g.bevel(crate,Vector3(4.6,2.9,1.4),Basis.IDENTITY,.083)
		Hardware.container(g,crate+Vector3.BACK*.701,4.6,2.9)
		g.paint(DARK,.57,.34)
		g.bevel(crate-Vector3.UP*1.57,Vector3(4.517,.256,1.361))
	g.paint(SODIUM,.3,0.,5.,Forge.LAMP)
	g.box(Vector3(0,12.2,1.6),Vector3(16.,.2,.3))
	sign_(g,CARGO,Vector3(0,16.6,2.4),Vector2(7.6,3.8),Basis.IDENTITY,1.0)
	Crowd.still(g,Vector3(8.,0,4.2),.4,3,HI_VIS)
	Crowd.still(g,Vector3(7.2,0,5.),-2.2,1,Color(.26,.30,.36))
	g.place(root,"CargoLift",art_mat([[Vector3(-5,11.,3.5),18.,SODIUM,1.8],[Vector3(5,11.,3.5),18.,SODIUM,1.8]],{"lamp_soft":.02})).position = Vector3(-48.,FLOOR,219.4)
	var doors:=Kit.collision_body(root,Vector3(-48.,FLOOR,219.4))
	Kit.box_part(doors,Vector3(0,6.1,.2),Vector3(19.,12.2,.3))
	for s in [-1.,1.]:Kit.box_part(doors,Vector3(s*10.2,6.6,1.3),Vector3(1.8,13.2,2.6))
	for i in 3:Kit.box_part(doors,Vector3(-5.6+i*5.4,1.7,1.),Vector3(4.6,2.9,1.4))

## Carts that carry freight between the lift and the far pads without anybody aboard.
func _carts():
	var hues := [Color(.42,.17,.10),Color(.12,.27,.36),Color(.48,.49,.47)]
	for i in 3:
		var f := Forge.new()
		# One transform moves the load, lamps and collision. The old shader
		# animation only moved vertices and put two carts in the same lane.
		var cart:=AnimatableBody3D.new()
		cart.name="Cart%d"%i
		cart.sync_to_physics=false
		cart.position=Vector3([-38.,-44.,-55.][i],FLOOR,238.+i*4.)
		root.add_child(cart)
		carts.append(cart)
		cart_times.append([.14,.33,.73][i])
		cart.position.z=_cart_z(i,cart_times[i])
		Kit.box_part(cart,Vector3(0,.85,0),Vector3(3.2,.7,9.3))
		Kit.box_part(cart,Vector3(0,2.6,0),Vector3(2.9,2.8,6.2))
		for side in [-1.,1.]:Kit.box_part(cart,Vector3(side*1.4,.46,0),Vector3(.5,.89,6.91))
		f.paint(SAFETY,.5,.3)
		f.bevel(Vector3(0,.85,0),Vector3(3.2,.7,8.4),Basis.IDENTITY,.112)
		f.paint(DARK,.5,.5)
		for z in [-3.,-1.,1.,3.]:
			for s in [-1.4,1.4]: f.rod(Vector3(s-.25,.46,z),Vector3(s+.25,.46,z),.45,.45,14)
		f.box(Vector3(0,.95,4.4),Vector3(3.2,.5,.5))
		f.box(Vector3(0,.95,-4.4),Vector3(3.2,.5,.5))
		f.paint(hues[i],.62,.25)
		f.bevel(Vector3(0,2.6,0),Vector3(2.784,2.8,6.062),Basis.IDENTITY,.074)
		for side in [-1.,1.]:
			f.paint(hues[i].lightened(.14),.48,.36)
			for rib in 16:
				f.box(Vector3(side*1.417,2.59,(rib-7.5)*.357),Vector3(.06,2.48,.083))
			f.paint(DARK,.34,.56)
			for h in [1.295,3.91]:
				f.box(Vector3(side*1.407,h,0),Vector3(.084,.168,6.18))
			for u in [-1.,1.]:
				f.bevel(Vector3(side*1.358,2.59,u*3.01),Vector3(.177,2.77,.168))
				f.rod(Vector3(u*.47,1.51,side*3.067),Vector3(u*.47,3.7,side*3.067),.03)
			for z in [-3.,-1.,1.,3.]:
				var axle:=Vector3(side*1.651,.46,z)
				f.paint(Color("84909a"),.38,.79)
				f.rod(axle,axle+Vector3.RIGHT*side*.017,.266,.198,12)
				f.paint(DARK)
				f.rod(axle+Vector3.RIGHT*side*.017,axle+Vector3.RIGHT*side*.034,.106,.09,8)
		f.place(cart,"Deck",art_mat([]))
		var g := Forge.new()
		g.paint(Color(.6,.95,1.),.3,0.,6.,Forge.LAMP)
		for z in [-4.68,4.68]: g.box(Vector3(0,1.,z),Vector3(2.2,.12,.04))
		g.paint(Color(1.,.55,.08),.4,0.,9.,Forge.LAMP)
		g.ball(Vector3(1.4,1.4,4.2),Vector3.ONE*.13,8,5)
		g.place(cart,"Lamps",art_mat([]))

func _cart_z(i:int,t:float)->float:
	return 238.+i*4.+(370.-i*30.)*(smoothstep(.05,.42,t)-smoothstep(.55,.92,t))

func on_track(feet:Vector3)->bool:
	if absf(feet.y-FLOOR)>1.:return false
	if absf(feet.x+135.4)<1.8 and feet.z>450. and feet.z<532.:return true
	for i in carts.size():
		if absf(feet.x-carts[i].position.x)<2.42 and feet.z>_cart_z(i,0.)-5.4 and feet.z<_cart_z(i,.5)+5.4:return true
	return false

func move_carts(dt:float):
	var feet:=root.to_local(pedestrian.global_position) if is_instance_valid(pedestrian) else Vector3.ZERO
	var offset:=feet-stacker.position-Vector3(4.6,0,2.)
	if absf(offset.x)>1.96 or absf(offset.z)>4.42 or absf(offset.y)>15.:
		stacker_time=fposmod(stacker_time+dt/64.,1.)
		stacker.position.z=452.+74.*(smoothstep(.05,.42,stacker_time)-smoothstep(.55,.92,stacker_time))
	for i in carts.size():
		var cart:=carts[i]
		var off:=feet-cart.position
		if absf(off.y)<5. and absf(off.x)<2.7 and absf(off.z)<7.1:continue
		cart_times[i]=fposmod(cart_times[i]+dt/(190.+i*37.),1.)
		cart.position.z=_cart_z(i,cart_times[i])

# ------------------------------------------------------------------ air
## The hall breathes through four fans in the forward wall and grilles along the floor.
func _air():
	var f := Forge.new()
	f.paint(STEEL,.5,.5)
	f.turned(Vector3.ZERO,[Vector2(15.4,-1.),Vector2(16.6,-1.),Vector2(16.6,1.6),Vector2(15.8,2.2),Vector2(15.2,1.8)],48,Basis(Vector3.RIGHT,PI*.5))
	f.paint(Color(.02,.025,.03),.7,.2)
	f.rod(Vector3(0,0,-.9),Vector3(0,0,-.8),15.6,15.6,40)
	f.paint(Color(.40,.80,1.),.3,0.,1.1,Forge.LAMP)
	f.ring(Vector3(0,0,-.6),Vector3(0,0,1),14.9,.10,64,5)
	f.paint(Color(.26,.28,.31),.4,.6)
	f.turned(Vector3(0,0,0),[Vector2(3.4,-.6),Vector2(3.4,1.4),Vector2(2.6,2.6),Vector2(0,3.)],24,Basis(Vector3.RIGHT,PI*.5))
	f.paint(DARK,.5,.5)
	for i in 8: f.box(Vector3(cos(TAU*i/8.)*9.4,sin(TAU*i/8.)*9.4,2.),Vector3(12.4,.34,.34),Basis(Vector3(0,0,1),TAU*i/8.))
	for r in [6.,9.,12.]: f.ring(Vector3(0,0,2.),Vector3(0,0,1),r,.09,48,5)
	f.pivot = Vector2(0,0)
	f.paint(Color(.34,.36,.39),.38,.6,.0,Forge.SPIN_Z)
	for i in 7:
		var a := TAU*i/7.
		f.box(Vector3(cos(a),sin(a),0)*8.6+Vector3(0,0,.5),Vector3(11.,3.6,.22),Basis(Vector3(0,0,1),a)*Basis(Vector3.RIGHT,.5))
	var at := []
	for x in [-106.,106.]: at.append(Transform3D(Basis(Vector3.UP,PI),Vector3(x,-118.,652.4)))
	Forge.many(root,"HallFans",f.mesh(),art_mat([[Vector3(0,0,-4.),22.,Color(.45,.8,1.),2.2],[Vector3(8,12.,9.),24.,WHITE_,1.2]],{"lamp_soft":.01}),at)
	# ducts along the wall heads and floor grilles that let the damp out
	var d := Forge.new()
	d.paint(Color(.42,.44,.46),.42,.5)
	for s in [-1.,1.]:
		d.rod(Vector3(s*118.,-92.,226.),Vector3(s*118.,-92.,644.),2.6,2.6,16,false)
		for k in 21: d.ring(Vector3(s*118.,-92.,232.+k*20.),Vector3(0,0,1),2.7,.18,18,5)
		d.paint(DARK,.5,.5)
		for k in 10:
			d.box(Vector3(s*118.,-95.1,242.+k*42.),Vector3(2.,1.6,6.))
		d.paint(Color(.42,.44,.46),.42,.5)
	var grate:=Forge.new()
	grate.paint(Color("141a21"),.61,.21)
	grate.bevel(Vector3.UP*.02,Vector3(4.2,.081,4.2))
	grate.paint(STEEL,.4,.71)
	for i in 17:
		grate.box(Vector3((i-8)*.224,.088,0),Vector3(.084,.068,3.812),Basis(Vector3.BACK,.29))
	for i in 9:
		grate.box(Vector3(0,.074,(i-4)*.429),Vector3(3.861,.029,.047))
	for i in 4:
		grate.at=Transform3D(Basis(Vector3.UP,PI*.5*i),Vector3.ZERO)
		grate.paint(PALE,.36,.64)
		grate.bevel(Vector3(-.094,.079,1.996),Vector3(3.947,.064,.183))
		grate.paint(DARK,.38,.39)
		for j in 5:
			var stud:=Vector3((j-2)*.817,.109,1.992)
			grate.rod(stud,stud+Vector3.UP*.018,.037,-1.,6)
	var drains:=[]
	for e in [[-126.,392.],[-120.,334.],[122.,342.],[122.,474.],[-60.,226.],[112.,226.],[70.,636.],[-72.,636.]]:
		drains.append(Transform3D(Basis.IDENTITY,Vector3(e[0],FLOOR,e[1])))
		for i in 3: steam.append([Transform3D(Basis.from_scale(Vector3(1.6,1.9,1.6)*(1.+.3*i)),Vector3(e[0]-1.+i,FLOOR+.1,e[1]-.8+i*.7)),.75])
	Forge.many(root,"DeckStrainers",grate.mesh(),art_mat([]),drains,[],128.,false,0.,128.)
	d.place(root,"Ducts",art_mat([]))

# ------------------------------------------------------------------ crews at the other pads
func _pads():
	var f := Forge.new()
	# a tool trolley, a fuel bowser with its hose out, a work stand, and the people using them
	Crowd.still(f,Vector3(-.3,0,1.),0.,3,HI_VIS,2)
	# bowser
	f.at = Transform3D(Basis.IDENTITY,Vector3(-7.,0,-3.))
	# the hose sags where it is unsupported and lies in long bends where it is not
	var hose:=Curve3D.new()
	for h in [[Vector3(4.18,1.02,.55),Vector3(.5,0,0)],[Vector3(5.7,.066,1.5),Vector3(.9,-.10,.7)],[Vector3(8.2,.066,2.7),Vector3(1.3,0,.3)],[Vector3(11.2,.066,1.0),Vector3(1.3,0,-.5)],[Vector3(14.4,.066,1.5),Vector3(1.4,0,.5)],[Vector3(17.,2.2,2.),Vector3(.1,1.1,.1)]]:
		hose.add_point(h[0],-h[1],h[1])
	f.paint(Color(.05,.05,.055),.72)
	f.pipe(hose.tessellate(5,3.),.062,12)
	Crowd.still(f,Vector3(4.6,0,2.6),2.6,3,HI_VIS)
	f.at = Transform3D.IDENTITY
	sign_(f,PROPELLANT,Vector3(-7.,2.1,-1.60),Vector2(2.6,1.3),Basis.IDENTITY,.7)
	# work stand with a lamp on a stalk
	Crowd.still(f,Vector3(8.4,3.26,.2),-PI*.4,3,HI_VIS,2)
	Hardware.work_stand(f)
	var lamps := [[Vector3(6.4,3.6,2.4),15.,WHITE_,2.4],[Vector3(-7.,4.,3.),10.,SODIUM,1.4]]
	var at := []
	for e in [[-110.,538.,.4],[-112.,404.,-.3],[-62.,272.,PI+.5],[116.,296.,2.7],[118.,540.,PI]]: at.append(Transform3D(Basis(Vector3.UP,e[2]),Vector3(e[0],FLOOR,e[1])))
	Forge.many(root,"PadCrews",f.mesh(),art_mat(lamps,{"lamp_soft":.03}),at,[],520.)
	# Share the MultiMesh placement with the physical assembly.
	for t:Transform3D in at:
		var crew:=Kit.collision_body(root,t.origin,t.basis)
		Dressing.stand(crew,"bowser",Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-7.,0,-3.)),{"lamp_flood":Mats.lamp(Color(1.,.95,.86),.05)})
		for k in 2: Dressing.stand(crew,"tool_cabinet",Transform3D(Basis(Vector3.UP,.05-.13*k),Vector3(-.42+k*.96,0,-.04*k)),{},120.)
		Dressing.stand(crew,"drip_tray",Transform3D(Basis(Vector3.UP,.2),Vector3(1.9,0,.5)),{},60.)
		Dressing.stand(crew,"work_stand",Transform3D(Basis.IDENTITY,Vector3(8.2,0,0)),{},260.)
		Kit.box_part(crew,Vector3(0.05,.6,0),Vector3(1.9,1.1,.6))
		Kit.box_part(crew,Vector3(-11.3,1.4,-3.),Vector3(1.6,1.7,2.1))
		Kit.box_part(crew,Vector3(-7.27,.56,-3.),Vector3(7.54,.94,2.46))
		Kit.cylinder_part(crew,Vector3(-7.,2.1,-3.),1.35,6.08,Basis(Vector3.BACK,PI*.5))
		for x in [7.,9.4]:
			for z in [-1.,1.]:Kit.cylinder_part(crew,Vector3(x,1.6,z),.067,3.2)
		Kit.box_part(crew,Vector3(8.2,3.2,0),Vector3(2.8,.12,2.4))
		Kit.box_part(crew,Vector3(6.2,1.66,-.93),Vector3(.7,2.74,.57))
		Kit.cylinder_part(crew,Vector3(5.,1.9,2.2),.055,3.8)

func _drones(detail: float):
	# They look the couriers over while the crews argue about lunch.
	var fleet := Fleet.new()
	fleet.root = root
	fleet.density = 1.
	var spots := []
	var custom := []
	for i in maxi(3,int(8*detail)):
		spots.append(Transform3D.IDENTITY)
		custom.append(Color(asin(-88./3932.)/TAU,.2+.1*(i%5),fposmod(i*.381,1.),fposmod(i*.618,1.)))
	var mi := fleet._launch("HallDrones",Fleet.drone(),{"lane":3,"radius":3930.,"depth":410.,"speed":1.6,"spread":Vector2(5,150),"reach":.0042,"size":1.},spots,custom)
	mi.custom_aabb = AABB(Vector3(-130,-200,230),Vector3(90,60,360))

# ------------------------------------------------------------------ the way in from space
## Between the port and the hall: two pressure doors standing open, the crew that runs them, the pipes that
## feed them. Cold light at the far end, warm by the time you reach the deck.
func _lock(tunnel: Node3D):
	var f := Forge.new()
	const HX := 62.
	const HY := 30.
	for z in [0.,150.]:
		# door leaves, drawn back until only their teeth show
		for s in [-1.,1.]:
			f.paint(Color(.40,.42,.45),.36,.65)
			f.box(Vector3(s*(HX-.9),0,z),Vector3(2.6,HY*2.,7.))
			for i in 10:
				var y := -HY+3.+i*6.
				f.paint(Color(.72,.52,.07) if i%2==0 else Color(.07,.07,.075),.55,.2)
				f.box(Vector3(s*(HX-2.4),y,z),Vector3(1.4,5.2,4.6))
				f.paint(Color(.55,.57,.60),.25,.85)
				f.rod(Vector3(s*(HX-3.1),y,z-1.3),Vector3(s*(HX-3.5),y,z-1.3),.55,.42,12)
				f.rod(Vector3(s*(HX-3.1),y,z+1.3),Vector3(s*(HX-3.5),y,z+1.3),.55,.42,12)
			f.paint(Color(.30,1.,.55),.3,0.,5.,Forge.LAMP)
			for y in [-22.,0.,22.]: f.box(Vector3(s*(HX-2.3),y,z+3.6),Vector3(1.,.5,.14))
		f.paint(Color(.40,.42,.45),.36,.65)
		f.box(Vector3(0,HY-.7,z),Vector3(HX*2.,1.8,7.))
		f.paint(Color(.55,.57,.60),.25,.85)
		for i in 21: f.box(Vector3(-55.+i*5.5,HY-1.8,z),Vector3(1.8,.5,5.))
		f.paint(Color(.20,.21,.23),.5,.5)
		f.box(Vector3(0,-HY+.7,z),Vector3(HX*2.,.5,7.4))
	# control rooms let into both sides, a walkway in front of each, and a line of people at the glass
	for s in [-1.,1.]:
		var turn := Basis(Vector3.UP,-s*PI*.5)
		f.paint(Color(.10,.11,.13),.5,.4)
		f.box(Vector3(s*(HX-.35),-6.,75.),Vector3(1.4,9.,62.))
		for i in 8:
			f.paint([Color(1.,.74,.44),Color(1.,.74,.44),Color(.5,.78,1.)][i%3],.2,0.,1.7,Forge.PANE)
			f.panel(Vector3(s*(HX-1.07),-5.6,48.+i*7.7),Vector2(6.9,5.6),turn)
		f.paint(DARK,.6,.5)
		f.box(Vector3(s*(HX-2.6),-12.,75.),Vector3(3.6,.3,118.))
		f.paint(SAFETY,.55,.3)
		Works.railing(f,Vector3(s*(HX-4.3),-11.8,17.),Vector3(s*(HX-4.3),-11.8,133.),1.15,3.)
		f.paint(STEEL,.5,.55)
		for i in 13: f.rod(Vector3(s*(HX-.4),-15.5,19.+i*9.4),Vector3(s*(HX-4.),-12.2,19.+i*9.4),.16,.16,6)
		for i in 5: Crowd.still(f,Vector3(s*(HX-3.1),-11.85,30.+i*22.+4.*sin(i*3.)),s*(PI*.5+.4*sin(i*2.1)),[3,1,3,0,3][i],HI_VIS if i%2==0 else Color(.26,.30,.38))
		# lines: air back, water out, power along
		for k in 4:
			f.paint([Color(.46,.12,.08),Color(.58,.60,.60),Color(.12,.30,.40),Color(.30,.32,.34)][k],.45,.4)
			f.rod(Vector3(s*(HX-1.2),13.+k*2.2,8.),Vector3(s*(HX-1.2),13.+k*2.2,142.),.62-.08*k,-1.,10,false)
		f.paint(DARK,.5,.5)
		for i in 12: f.box(Vector3(s*(HX-1.1),16.4,14.+i*11.),Vector3(1.8,10.4,.5))
		sign_(f,[AIR_WALL,PRESSURE][int(s*.5+.5)],Vector3(s*(HX-2.9),4.6,8.),Vector2(8.4,4.2),turn,1.1)
		sign_(f,[SUITS,CREW][int(s*.5+.5)],Vector3(s*(HX-2.4),4.6,141.),Vector2(8.4,4.2),turn,1.0)
	var lamps := [[Vector3(-50,-4,55.),34.,Color(1.,.78,.5),1.6],[Vector3(50,-4,55.),34.,Color(1.,.78,.5),1.6],[Vector3(-50,-4,98.),34.,Color(1.,.78,.5),1.6],[Vector3(50,-4,98.),34.,Color(1.,.78,.5),1.6],
		[Vector3(-50,10,4.),34.,SODIUM,1.6],[Vector3(50,10,4.),34.,SODIUM,1.6],[Vector3(-50,10,152.),34.,Color(.5,.82,1.),1.8],[Vector3(50,10,152.),34.,Color(.5,.82,1.),1.8]]
	var mi := f.place(tunnel,"PressureLock",art_mat(lamps,{"lamp_soft":.006}))
	mi.position = Vector3(0,Station.TUN_CY,681.)

func _steam():
	var quad := QuadMesh.new()
	quad.size = Vector2(1.9,3.4)
	quad.center_offset = Vector3(0,1.6,0)
	var custom := []
	for i in steam.size(): custom.append(Color(fposmod(i*.618,1.),steam[i][1],0,0))
	Forge.many(root,"Steam",quad,Mats.sm("relay_steam",{"tint":Color(.44,.50,.56),"power":.26}),steam.map(func(s): return s[0]),custom,260.,false,6.)
