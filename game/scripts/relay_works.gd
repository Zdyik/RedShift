extends RefCounted
## The working parts of the wheel: what the ships tie up to, and what the crews need to keep it running.
##   Piers        two to every eighth of the rim, with ships alongside and cranes shifting their boxes.
##   Service rail round both sides of the front face, with crawlers on it, for the plating crews.
##   Platforms    where a panel is off and somebody is welding. The nearest are beside Bay 3, for scale.
##   Manifolds    pumps and headers that feed the radiator blades.
##   Aerials      radar and relay dishes on the claws.
## Positions use the rim frame of relay_exterior.gd: x along the ring, y toward the axis, z proud of the front.
const Forge = preload("res://scripts/relay_forge.gd")
const Fleet = preload("res://scripts/relay_fleet.gd")
const PIER_AT := 11.25                   # degrees either side of each 45
const PIER_Z := -200.0                   # rim frame
const PIER_HALF := Vector3(84,0,104)     # what Station.resolve() keeps ships out of
const PIER_R := 4318.0
const RAIL_Y := 182.0
const STEEL := Color(.40,.42,.45)
const DARK := Color(.14,.15,.17)
const PALE := Color(.62,.64,.66)
const SAFETY := Color(.74,.42,.08)
const FLOOD := Color(.86,.94,1.)
const SODIUM := Color(1.,.62,.28)
var root: Node3D
var ext

func build(parent: Node3D, exterior_, density := 1.) -> Node3D:
	ext = exterior_
	root = Node3D.new()
	root.name = "Works"
	parent.add_child(root)
	_piers()
	_rail(density)
	_platforms()
	_manifolds()
	_aerials()
	_lock_arms()
	return root

static func lit(lamps: Array, more := {}) -> ShaderMaterial:
	# lamps: [place, reach, colour, strength]
	var at := PackedVector4Array()
	var c := PackedVector3Array()
	for l in lamps:
		at.append(Vector4(l[0].x,l[0].y,l[0].z,l[1]))
		c.append(Vector3(l[2].r,l[2].g,l[2].b)*float(l[3]))
	at.resize(8)
	c.resize(8)
	return Mats.sm("relay_prop",{"lamps":at,"lamp_c":c,"lamp_n":lamps.size()}.merged(more))

## A figure in a hard suit, 2.1 m, arms ahead at the work.
static func suit(f: Forge, at: Vector3, yaw := 0., lean := 0.):
	var keep := f.at
	f.at = f.at*Transform3D(Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,lean),at)
	f.paint(Color(.72,.73,.74),.6,.05)
	f.ball(Vector3(0,1.22,0),Vector3(.30,.40,.24),10,7)
	for s in [-1.,1.]:
		f.pipe([Vector3(s*.13,.95,0),Vector3(s*.16,.5,-.06),Vector3(s*.16,.08,0)],.115,6)
		f.pipe([Vector3(s*.30,1.42,0),Vector3(s*.40,1.12,-.12),Vector3(s*.22,1.15,-.48)],.085,6)
	f.paint(SAFETY,.6,.05)
	f.box(Vector3(0,1.25,.27),Vector3(.46,.62,.24))
	f.box(Vector3(0,.98,0),Vector3(.52,.08,.44))
	f.paint(Color(.70,.72,.74),.35,.1)
	f.ball(Vector3(0,1.80,0),Vector3(.22,.24,.23),12,8)
	f.paint(Color(.30,.20,.06),.08,.8)
	f.ball(Vector3(0,1.81,-.07),Vector3(.17,.15,.19),10,7)
	f.paint(Color(.9,.96,1.),.3,0.,10.,Forge.LAMP)
	for s in [-1.,1.]: f.ball(Vector3(s*.24,1.92,-.08),Vector3.ONE*.045,6,4)
	f.at = keep

static func railing(f: Forge, a: Vector3, b: Vector3, high := 1.1, step := 2.):
	# Tube on bolted feet, handrail, knee rail and toe plate. The handrail runs past the last post and comes back
	# down to the knee rail, so no tube ends in the air.
	var n := maxi(1,int(a.distance_to(b)/step))
	var run := (b-a).normalized()
	var flat := Vector3(run.x,0,run.z).normalized()
	var turn := Basis(flat.cross(Vector3.UP),Vector3.UP,-flat) if flat.length_squared()>.5 else Basis.IDENTITY
	var level := absf(run.y)<.05
	for i in n+1:
		var p := a.lerp(b,float(i)/n)
		if i==0: p += run*.10
		if i==n: p -= run*.10
		f.rod(p,p+Vector3.UP*(high-.02),.024,.024,8,false)
		f.box(p+Vector3.UP*.008,Vector3(.11,.016,.15),turn)
	f.pipe([a+run*.10+Vector3.UP*high*.55,a+Vector3.UP*high*.55,a+Vector3.UP*high,b+Vector3.UP*high,b+Vector3.UP*high*.55,b-run*.10+Vector3.UP*high*.55],.026,8)
	f.rod(a+Vector3.UP*high*.55,b+Vector3.UP*high*.55,.020,.020,8,false)
	if level: f.box((a+b)*.5+Vector3.UP*.075,Vector3(.008,.13,a.distance_to(b)),turn)

## A flight of open steel stairs from 'low' to 'high' (the line through the middle of the treads): two channel
## stringers, bent-plate treads bolted between them, each with a gripped nose in the edge colour. 'top' is how far
## the walking face stands above that line.
static func flight(f: Forge, low: Vector3, high: Vector3, wide: float, n: int, steel: Color, tread: Color, edge: Color, top := .025):
	var dir := Vector3(high.x-low.x,0,high.z-low.z).normalized()
	var across := dir.cross(Vector3.UP)
	var level := Basis(across,Vector3.UP,-dir)
	var along := (high-low).normalized()
	var up := across.cross(along)
	var slope := Basis(across,up,-along)
	var step := (high-low)/n
	var go := absf(step.dot(dir))
	var length := low.distance_to(high)
	f.paint(steel,.46,.35)
	for s in [-1.,1.]:
		var c: Vector3 = (low+high)*.5+across*s*(wide*.5-.008)-up*.08+Vector3.UP*top
		f.box(c,Vector3(.014,.34,length+.16),slope)
		for h in [-1.,1.]: f.box(c+across*s*.034+up*h*.163,Vector3(.076,.014,length+.16),slope)
	for i in n:
		var p := low+step*(i+.5)+Vector3.UP*(top-.014)
		f.paint(tread,.52,.35)
		f.box(p,Vector3(wide-.05,.026,go+.022),level)
		f.box(p-dir*(go*.5+.004)-Vector3.UP*.030,Vector3(wide-.05,.060,.010),level)
		f.box(p+dir*(go*.5-.004)+Vector3.UP*.026,Vector3(wide-.05,.050,.008),level)
		for s in [-1.,1.]: f.box(p+across*s*(wide*.5-.028)-Vector3.UP*.045,Vector3(.010,.075,go*.74),level)
		f.paint(edge,.62,.10)
		f.box(p-dir*(go*.5-.024)+Vector3.UP*.0145,Vector3(wide-.12,.005,.042),level)

func _pier() -> ArrayMesh:
	var f := Forge.new()
	# The mast: a lattice the size of a tower block, a lift shaft up its middle.
	f.paint(STEEL,.5,.55)
	f.truss(Vector3(0,30,0),Vector3(0,-292,0),20.,20.,1.1,15,Vector3(0,0,1))
	f.paint(DARK,.5,.6)
	f.rod(Vector3(0,20,0),Vector3(0,-290,0),4.6,4.6,14)
	f.paint(PALE,.4,.4)
	for y in [-46.,-112.,-178.,-244.]:
		f.box(Vector3(0,y,0),Vector3(30,5,30))
		f.box(Vector3(0,y+3.4,0),Vector3(33,.7,33))
	f.paint(Color(.95,.80,.55),.3,0.,2.2,Forge.LAMP)
	for y in [-46.,-112.,-178.,-244.]:
		for s in [-1.,1.]: f.box(Vector3(s*15.2,y,0),Vector3(.3,1.4,24))
		f.box(Vector3(0,y,15.2),Vector3(24,1.4,.3))
	# Crew lifts riding outside the shaft.
	f.paint(SAFETY,.5,.3)
	f.pivot = Vector2(-118,46)
	f.paint(SAFETY,.5,.3,0.,Forge.SLIDE_Y)
	f.box(Vector3(7.4,-116,0),Vector3(4.4,6,5))
	f.box(Vector3(-7.4,-116,2),Vector3(4.4,6,5))
	f.pivot = Vector2.INF
	# Berths: a gangway and two clamps each side, and a crane beam over the ship.
	for s in [-1.,1.]:
		for z in [-52.,52.]:
			f.paint(STEEL,.5,.55)
			f.truss(Vector3(s*10,-160,z*.25),Vector3(s*31,-160,z),5.,5.,.5,4,Vector3.UP)
			f.paint(SAFETY,.5,.35)
			f.box(Vector3(s*33,-160,z),Vector3(3,22,6))
			f.paint(DARK,.5,.6)
			for y in [-9.,9.]: f.box(Vector3(s*35.5,-160+y,z),Vector3(4,3,5))
		f.paint(PALE,.4,.35)
		f.pipe([Vector3(s*8,-178,-8),Vector3(s*24,-176,-20),Vector3(s*33,-172,-20)],2.6,12)
		f.paint(Color(.95,.86,.66),.3,0.,2.,Forge.LAMP)
		f.pipe([Vector3(s*10,-175.2,-9.4),Vector3(s*24,-173.2,-20)],.35,6)
		# fuel lines
		f.paint(Color(.50,.12,.08),.45,.3)
		f.pipe([Vector3(s*5,-200,9),Vector3(s*20,-204,16),Vector3(s*30,-186,20)],.9,8)
		f.paint(Color(.70,.72,.70),.45,.3)
		f.pipe([Vector3(s*5,-200,12),Vector3(s*22,-207,19),Vector3(s*30,-186,23)],.9,8)
		# crane beam
		f.paint(SAFETY,.55,.35)
		f.truss(Vector3(0,-128,s*22),Vector3(s*74,-128,s*22),6.,5.,.5,12,Vector3.UP)
		f.pipe([Vector3(0,-100,s*22),Vector3(s*52,-125,s*22)],.5,6)
	# The cranes themselves work along +x; a turned copy does the other side.
	for turn in [0.,PI]:
		f.at = Transform3D(Basis(Vector3.UP,turn),Vector3.ZERO)
		f.pivot = Vector2(-32,20)
		if turn>0.: f.pivot = Vector2(32,20)
		var sx := 52. if turn==0. else -52.
		f.at = Transform3D.IDENTITY
		var z := 22. if turn==0. else -22.
		f.paint(DARK,.5,.6,0.,Forge.TROLLEY)
		f.box(Vector3(sx,-131.6,z),Vector3(7,2.4,7))
		f.paint(DARK,.5,.6)
		for q in [-2.4,2.4]: f.rope(Vector3(sx+q,-132,z),Vector3(sx+q,-138,z),.14)
		f.paint(SAFETY,.5,.4,0.,Forge.HOOK)
		f.box(Vector3(sx,-138.4,z),Vector3(6,1.,12))
		f.paint(Color(.18,.36,.44),.6,.25,0.,Forge.LOAD)
		f.box(Vector3(sx,-141.9,z),Vector3(5.8,5.8,13.4))
		f.pivot = Vector2.INF
	# Boxes waiting on the landings.
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 16:
		f.paint([Color(.46,.17,.10),Color(.12,.28,.40),Color(.55,.56,.54),Color(.60,.40,.14)][rng.randi()%4],.62,.25)
		f.box(Vector3((i%4)*7.-10.5,[-105.8,-171.8][i/8],[-9.,9.][(i/4)%2]),Vector3(6,5.8,13))
	# Control cab at the foot, floodlights, and the red lamp every pilot looks for.
	f.paint(PALE,.4,.4)
	f.turned(Vector3(0,-312,0),[Vector2(3,0),Vector2(11,5),Vector2(17,12)],24)
	f.turned(Vector3(0,-312,0),[Vector2(18,17),Vector2(15,22),Vector2(9,25),Vector2(5,30)],24)
	f.paint(Color(1.,.80,.52),.2,0.,2.4,Forge.LAMP)
	f.turned(Vector3(0,-312,0),[Vector2(17,12),Vector2(18,17)],24)
	f.paint(Color(1.,.12,.06),.3,0.,12.,Forge.BLINK)
	f.ball(Vector3(0,-314.5,0),Vector3.ONE*2.2,12,8)
	f.paint(FLOOD,.3,0.,8.,Forge.LAMP)
	for s in [-1.,1.]:
		for z in [-1.,1.]:
			f.box(Vector3(s*16,-108.6,z*17),Vector3(2.6,1.6,1.),Basis(Vector3.RIGHT,z*.6))
			f.box(Vector3(s*16,-240.6,z*17),Vector3(2.6,1.6,1.),Basis(Vector3.RIGHT,-z*.6))
	return f.mesh()

func _piers():
	var at := []
	var where := []
	for k in 8:
		for s in [-1.,1.]:
			var phi: float = 45.*k+s*PIER_AT
			at.append(ext.rim(deg_to_rad(phi))*Transform3D(Basis.IDENTITY,Vector3(0,0,PIER_Z)))
			where.append(at.size()-1)
	var lamps := [[Vector3(30,-105,34),150.,FLOOD,3.4],[Vector3(-30,-105,34),150.,FLOOD,3.4],[Vector3(30,-105,-34),150.,FLOOD,3.4],[Vector3(-30,-105,-34),150.,FLOOD,3.4],
		[Vector3(0,-240,40),130.,SODIUM,2.4],[Vector3(0,-240,-40),130.,SODIUM,2.4]]
	var yard := {"lamp_soft":.0009,"wear":.8,"grime":.7}
	Forge.many(root,"Piers",_pier(),lit(lamps,yard),at)
	# Ships alongside. Their paint comes from the instance; the floodlights are the pier's.
	var berths := {"box":[],"tank":[],"liner":[]}
	var paint := {"box":[],"tank":[],"liner":[]}
	var coat := [Color(.85,.30,.12),Color(.16,.42,.62),Color(.80,.78,.70),Color(.14,.50,.40),Color(.55,.18,.36)]
	for i in at.size():
		var f: Transform3D = at[i]
		for s in [-1.,1.]:
			var j: int = (i*2+(1 if s>0. else 0))
			var kind: String = ["box","tank","box","","tank","box"][j%6]
			if kind=="": continue
			var x := 53. if kind=="box" else 48.
			berths[kind].append(f*Transform3D(Basis(Vector3.UP,PI if j%4<2 else 0.),Vector3(s*x,-160,0)))
			paint[kind].append(Color(coat[j%5],1.))
		if i%3==1:
			berths.liner.append(f*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(0,-352,0)))
			paint.liner.append(Color(coat[(i+2)%5],1.))
	var near := [[Vector3(-40,60,30),190.,FLOOD,2.6],[Vector3(40,60,-30),190.,FLOOD,2.6]]
	for q in [["box",Fleet.freighter(8,9)],["tank",Fleet.tanker()],["liner",Fleet.liner()]]:
		Forge.many(root,"Moored_"+q[0],q[1],lit(near,{"lamp_soft":.0007}),berths[q[0]],paint[q[0]])

func _rail(density: float):
	# Two rails on stand-offs, front face only, stopping short of Bay 3's fairing.
	var f := Forge.new()
	f.paint(STEEL,.4,.7)
	var from := deg_to_rad(4.3)
	var n := 300
	for y in [-3.4,3.4]:
		var last := Vector3.ZERO
		for i in n+1:
			var p := Station.ring_at(lerpf(from,TAU-from,float(i)/n),4000.-RAIL_Y-y,861.+51.)
			if i>0: f.rod(last,p,.42,.42,6,false)
			last = p
	f.place(root,"ServiceRail",Mats.sm("relay_prop"),0.)
	var stand := Forge.new()
	stand.paint(DARK,.5,.6)
	stand.box(Vector3(0,0,45),Vector3(2.2,10,12))
	stand.paint(Color(.25,.85,1.),.3,0.,5.,Forge.BLINK)
	stand.box(Vector3(0,6.2,50),Vector3(.8,.8,.8))
	var at := []
	for i in 190:
		var phi := lerpf(from,TAU-from,(i+.5)/190.)
		at.append(ext.rim(phi)*Transform3D(Basis.IDENTITY,Vector3(0,RAIL_Y,0)))
	Forge.many(root,"RailStands",stand.mesh(),Mats.sm("relay_prop"),at,[],5200.)
	# Crawlers: a cab, a winch and a reach arm.
	var c := Forge.new()
	c.paint(SAFETY,.55,.3)
	c.box(Vector3(0,3.2,0),Vector3(8.4,3.2,15))
	c.paint(DARK,.5,.6)
	for s in [-1.,1.]:
		for z in [-5.,5.]: c.rod(Vector3(s*3.4-.6,1.,z),Vector3(s*3.4+.6,1.,z),1.1,1.1,12)
	c.paint(PALE,.4,.35)
	c.box(Vector3(0,6.2,-4.4),Vector3(6,3.2,5))
	c.paint(Color(1.,.84,.6),.2,0.,2.6,Forge.LAMP)
	c.box(Vector3(0,6.6,-7.),Vector3(5.2,1.5,.2))
	c.paint(STEEL,.45,.6)
	c.pivot = Vector2(0,4.5)
	c.paint(STEEL,.45,.6,0.,Forge.ARM)
	c.rod(Vector3(0,5,4.5),Vector3(0,9,4.5),1.2,1.,10)
	c.truss(Vector3(0,9,4.5),Vector3(0,14,19),1.4,1.4,.16,8)
	c.box(Vector3(0,13.4,20.4),Vector3(3.4,2.6,3.))
	c.pivot = Vector2.INF
	c.paint(FLOOD,.3,0.,9.,Forge.LAMP)
	for s in [-1.,1.]: c.ball(Vector3(s*2.6,5.,-7.8),Vector3.ONE*.5,8,5)
	c.paint(Color(1.,.55,.08),.4,0.,12.,Forge.BLINK)
	c.ball(Vector3(0,8.4,-4.4),Vector3.ONE*.5,8,5)
	var custom := []
	var spots := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in int(34*maxf(density,.5)):
		var a := lerpf(.035,.965,(i+rng.randf_range(.1,.9))/34.)
		if i==0: a = .0245
		if i==1: a = 1.-.0262
		spots.append(Transform3D.IDENTITY)
		custom.append(Color(a,rng.randf(),.5,rng.randf()))
	var mi := Forge.many(root,"Crawlers",c.mesh(),Mats.sm("relay_fleet",{"lane":3,"radius":4000.-RAIL_Y,"depth":861.+51.4,"speed":9.,"spread":Vector2.ZERO,"reach":.016,"stand":1.}),spots,custom)
	mi.add_to_group(&"relay_density")
	mi.custom_aabb = AABB(Vector3(-4000,-200,800),Vector3(8000,8000,200))

func _platforms():
	# A panel is off. Two people, a welding arm, lamps, and the pipes they came for.
	var f := Forge.new()
	f.paint(DARK,.6,.5)
	f.box(Vector3(0,-7.4,6.5),Vector3(34,.35,7))
	f.paint(SAFETY,.55,.3)
	railing(f,Vector3(-17,-7.2,9.8),Vector3(17,-7.2,9.8))
	railing(f,Vector3(-17,-7.2,3.2),Vector3(-17,-7.2,9.8))
	railing(f,Vector3(17,-7.2,3.2),Vector3(17,-7.2,9.8))
	f.paint(STEEL,.5,.55)
	for x in [-15.,0.,15.]: f.rod(Vector3(x,-7.5,9.),Vector3(x,-13,0),.22,.22,6)
	for x in [-16.4,16.4]: f.truss(Vector3(x,-8,8),Vector3(x,15,8),1.2,1.2,.10,14,Vector3(0,0,1))
	f.truss(Vector3(-17,15,8),Vector3(17,15,8),1.2,1.2,.10,20,Vector3(0,0,1))
	# the open bay
	f.paint(Color(.05,.055,.06),.7,.4)
	f.box(Vector3(0,1,.3),Vector3(25,14,.5))
	f.paint(STEEL,.5,.5)
	for e in [[-12.6,1.,.5,15.],[12.6,1.,.5,15.]]: f.box(Vector3(e[0],e[1],.8),Vector3(e[2],e[3],1.2))
	for y in [-6.3,8.3]: f.box(Vector3(0,y,.8),Vector3(25.7,.5,1.2))
	var hue := [Color(.36,.37,.39),Color(.50,.51,.52),Color(.24,.26,.29),Color(.44,.17,.10),Color(.33,.35,.38),Color(.47,.48,.50),Color(.16,.31,.40)]
	for i in 7:
		f.paint(hue[i],.42,.55)
		f.rod(Vector3(-12.2,-4.6+i*1.9,1.),Vector3(12.2,-4.6+i*1.9,1.),.42+.16*(i%3),-1.,10,false)
		f.paint(STEEL,.4,.7)
		for x in [-8.,-1.,6.]: f.ring(Vector3(x+i%2*2.,-4.6+i*1.9,1.),Vector3.RIGHT,.62+.16*(i%3),.14,14,6)
	# the panel they took off, hung to one side
	f.paint(Color(.30,.36,.45),.4,.4)
	f.box(Vector3(9,10.5,7.),Vector3(13,8,.4),Basis(Vector3.UP,.3))
	f.paint(DARK,.5,.5)
	f.rod(Vector3(5,14.6,7.),Vector3(5,15,8),.08,.08,5,false)
	# the welding arm
	f.paint(SAFETY,.5,.35)
	f.box(Vector3(-9,-6.4,6),Vector3(2.4,1.6,2.4))
	f.pipe([Vector3(-9,-5.6,6),Vector3(-9.6,-1.4,6.8),Vector3(-6.2,1.6,4.6),Vector3(-5.4,.9,2.)],.34,8)
	f.paint(Color(.72,.86,1.),.3,0.,12.,Forge.WELD)
	f.ball(Vector3(-5.3,.8,1.7),Vector3.ONE*.42,8,6)
	f.paint(DARK,.6,.4)
	f.rod(Vector3(3.2,-6.2,7.5),Vector3(5.4,-6.2,7.5),1.,1.,14)
	f.paint(FLOOD,.3,0.,9.,Forge.LAMP)
	for x in [-11.,11.]: f.box(Vector3(x,14.4,7.4),Vector3(1.6,.6,.8),Basis(Vector3.RIGHT,.7))
	f.paint(Color(1.,.55,.08),.4,0.,12.,Forge.BLINK)
	for x in [-16.4,16.4]: f.ball(Vector3(x,16.,8),Vector3.ONE*.4,8,5)
	suit(f,Vector3(-2.6,-7.2,5.4),.4)
	suit(f,Vector3(4.6,-7.2,5.),-.2,-.1)
	suit(f,Vector3(12.4,-7.2,7.4),2.4)
	var mesh := f.mesh()
	var lamps := [[Vector3(-9,12,9),46.,FLOOD,3.2],[Vector3(9,12,9),46.,FLOOD,3.2],[Vector3(-5,1,3.4),16.,Color(.6,.8,1.),1.6]]
	var at := []
	for e in [[-5.35,402.],[5.5,402.],[9.4,402.],[-10.2,402.]]: at.append([e[0],e[1]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in 26: at.append([rng.randf_range(14.,346.),402.])
	var spots := at.map(func(e): return ext.rim(deg_to_rad(e[0]))*Transform3D(Basis.IDENTITY,Vector3(0,e[1],37.)))
	Forge.many(root,"Platforms",mesh,lit(lamps,{"lamp_soft":.012}),spots,[],4200.)

func _manifolds():
	# Under every radiator blade: a pump, its header and two feeds. Heat goes out red and comes home blue.
	var f := Forge.new()
	f.paint(STEEL,.5,.55)
	f.box(Vector3(0,-9,0),Vector3(44,10,30))
	f.paint(PALE,.4,.4)
	for x in [-13.,13.]:
		f.turned(Vector3(x,-14,17),[Vector2(5.4,0),Vector2(6.4,2),Vector2(6.4,13),Vector2(4.6,16),Vector2(0,17)],18)
	f.paint(Color(.55,.16,.08),.45,.4)
	f.rod(Vector3(-62,-6,24),Vector3(62,-6,24),2.4,2.4,12)
	f.paint(Color(.13,.33,.46),.45,.4)
	f.rod(Vector3(-62,-12,24),Vector3(62,-12,24),2.4,2.4,12)
	f.paint(DARK,.5,.6)
	for x in range(-56,57,16):
		f.ring(Vector3(x,-6,24),Vector3.RIGHT,2.7,.5,16,6)
		f.ring(Vector3(x,-12,24),Vector3.RIGHT,2.7,.5,16,6)
	f.pivot = Vector2(0,33)
	for x in [-13.,13.]:
		f.pivot = Vector2(x,17)
		f.paint(DARK,.4,.7,3.,Forge.SPIN_Y)
		for i in 5:
			var a := TAU*i/5.
			f.box(Vector3(x,-15.2,17)+Vector3(cos(a),0,sin(a))*2.7,Vector3(4.4,.3,1.3),Basis(Vector3.UP,-a)*Basis(Vector3.RIGHT,.4))
	f.pivot = Vector2.INF
	f.paint(Color(1.,.36,.10),.4,0.,3.,Forge.CHASE)
	f.box(Vector3(0,-8.9,26.6),Vector3(120,.5,.3))
	f.paint(SODIUM,.4,0.,6.,Forge.LAMP)
	for x in [-20.,20.]: f.box(Vector3(x,-3.6,15.4),Vector3(3,.8,.8))
	var at := []
	for k in 8:
		for i in 7:
			var phi := deg_to_rad(22.3+45.*k+(i-3)*1.78)
			for z in [-120.,-450.,-780.]: at.append(ext.rim(phi)*Transform3D(Basis.IDENTITY,Vector3(0,-8,z)))
	Forge.many(root,"Manifolds",f.mesh(),lit([[Vector3(-20,-6,34),60.,SODIUM,2.],[Vector3(20,-6,34),60.,SODIUM,2.]],{"lamp_soft":.004}),at,[],6500.)

func _aerials():
	var f := Forge.new()
	f.paint(STEEL,.5,.55)
	f.truss(Vector3(0,0,0),Vector3(0,46,0),7.,7.,.5,7,Vector3(0,0,1))
	f.paint(PALE,.4,.4)
	f.turned(Vector3(0,44,0),[Vector2(6,0),Vector2(6,3),Vector2(4,5)],16)
	# a sweeping bar and a dish that searches
	f.pivot = Vector2(0,0)
	f.paint(PALE,.4,.4,.15,Forge.SPIN_Y)
	f.box(Vector3(0,51,0),Vector3(30,3.4,2.2),Basis(Vector3.RIGHT,.2))
	f.rod(Vector3(0,47,0),Vector3(0,50,0),1.4,1.4,8)
	f.paint(PALE,.4,.4,0.,Forge.ARM)
	f.turned(Vector3(0,26,16),[Vector2(0,0),Vector2(6,.9),Vector2(11,3.2),Vector2(15,7)],26,Basis(Vector3.RIGHT,.95))
	f.turned(Vector3(0,26,16)+Basis(Vector3.RIGHT,.95)*Vector3(0,.3,0),[Vector2(0,0),Vector2(6,.9),Vector2(11,3.2),Vector2(15,7)],26,Basis(Vector3.RIGHT,.95),true)
	f.rod(Vector3(0,26,4),Vector3(0,26,17),1.3,1.,8)
	f.rod(Vector3(0,26,16),Vector3(0,26,16)+Basis(Vector3.RIGHT,.95)*Vector3(0,11,0),.3,.3,6)
	f.pivot = Vector2.INF
	f.paint(Color(1.,.12,.06),.3,0.,12.,Forge.BLINK)
	f.ball(Vector3(0,56,0),Vector3.ONE*1.3,10,6)
	var at := []
	for k in 48:
		if k%4!=1: continue
		var face := ext.rim(deg_to_rad(3.75+7.5*k)) as Transform3D
		at.append(face*Transform3D(Basis(Vector3.RIGHT,PI*.5),Vector3(9,470,38)))          # out from the front face
		at.append(face*Transform3D(Basis(Vector3.RIGHT,PI),Vector3(0,-16,-620)))            # and off the rim
	Forge.many(root,"Aerials",f.mesh(),Mats.sm("relay_prop"),at)

func _lock_arms():
	# Every freight lock has a pair of loading arms and a marshalling board.
	var f := Forge.new()
	f.paint(SAFETY,.55,.3)
	f.box(Vector3(0,0,2),Vector3(9,12,6))
	f.pivot = Vector2(0,6)
	f.paint(STEEL,.45,.55,0.,Forge.ARM)
	f.rod(Vector3(0,0,6),Vector3(0,7,8),2.,1.7,10)
	f.truss(Vector3(0,7,8),Vector3(3,12,30),2.4,2.4,.26,8)
	f.truss(Vector3(3,12,30),Vector3(9,1,44),2.,2.,.22,6)
	f.box(Vector3(9,-1,45),Vector3(6,3,5))
	f.pivot = Vector2.INF
	f.paint(SODIUM,.3,0.,7.,Forge.LAMP)
	f.box(Vector3(0,7.4,5.2),Vector3(4,1,.6))
	var at := []
	for k in range(1,48):
		var face := ext.rim(deg_to_rad(7.5*k)) as Transform3D
		for s in [-1.,1.]: at.append(face*Transform3D(Basis.from_scale(Vector3(-s,1,1)),Vector3(s*92,88,24)))
	Forge.many(root,"LockArms",f.mesh(),lit([[Vector3(0,8,12),50.,SODIUM,1.8]],{"lamp_soft":.004}),at,[],6000.)
