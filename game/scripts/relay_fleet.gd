extends RefCounted
## Everything that flies round Kessari and has somewhere to be: shuttles, liners, box ships, tankers, tugs
## and service drones. The lanes run in relay_fleet.gdshader, so nothing here is touched again after build.
##   Ring road    two lanes in front of the wheel, one each way, marked by buoys. Both swing wide of Bay 3.
##   Freight      box ships and shuttles braking into the locks and leaving again.
##   Moorings     the ships lying at the piers are placed by relay_works.gd.
const Forge = preload("res://scripts/relay_forge.gd")
const FWD := Basis(Vector3(1,0,0),Vector3(0,0,-1),Vector3(0,1,0))    # a turned form that points where the ship flies
const HULL := Color(.63,.65,.67)
const GREY := Color(.36,.38,.41)
const DARK := Color(.15,.16,.18)
const RUST := Color(.42,.26,.17)
const BURN := Color(.55,.80,1.)
const WARM := Color(1.,.72,.42)

static func _engine(f: Forge, p: Vector3, r: float, long: float):
	f.paint(GREY,.4,.7)
	f.turned(p,[Vector2(r*.7,long*.5),Vector2(r,long*.3),Vector2(r,-long*.3),Vector2(r*.82,-long*.5),Vector2(r*.70,-long*.5)],16,FWD)
	f.paint(BURN,.4,0.,5.,Forge.LAMP)
	f.turned(p,[Vector2(0,-long*.47),Vector2(r*.70,-long*.44)],16,FWD)
	f.paint(GREY,.45,.6)

static func _nav(f: Forge, half: float, z: float, top: float, r: float):
	# Port red, starboard green, white strobe on the spine: the same rule every ship here follows.
	for e in [[Vector3(-half,0,z),Color(1.,.10,.06)],[Vector3(half,0,z),Color(.10,1.,.30)]]:
		f.paint(e[1],.3,0.,9.,Forge.LAMP)
		f.ball(e[0],Vector3.ONE*r,8,5)
	f.paint(Color(1.,.97,.9),.3,0.,12.,Forge.BLINK)
	f.ball(Vector3(0,top,z*.4),Vector3.ONE*r*1.2,8,5)

## A short-haul shuttle, 26 m, forty seats.
static func shuttle() -> ArrayMesh:
	var f := Forge.new()
	f.at = Transform3D(Basis.from_scale(Vector3(1.25,.82,1.)),Vector3.ZERO)
	f.paint(HULL,.35,.35)
	f.turned(Vector3.ZERO,[Vector2(0,13),Vector2(.9,12.4),Vector2(1.8,11),Vector2(2.6,8.4),Vector2(3.,5),Vector2(3.05,-6),Vector2(2.7,-9),Vector2(2.1,-11),Vector2(0,-11)],22,FWD)
	f.paint(Color.WHITE,.4,.2,0.,Forge.TINT)
	f.turned(Vector3.ZERO,[Vector2(3.09,4.),Vector2(3.13,3.4),Vector2(3.13,-3),Vector2(3.09,-3.6)],22,FWD)
	f.at = Transform3D.IDENTITY
	f.paint(Color(.05,.07,.10),.08,.2)
	f.ball(Vector3(0,1.05,-8.8),Vector3(1.75,.95,2.4),16,8)
	f.paint(WARM,.3,0.,2.4,Forge.LAMP)
	for s in [-1.,1.]:
		for i in 9: f.box(Vector3(s*3.72,.55,-4.4+i*1.15),Vector3(.12,.55,.62))
	f.paint(GREY,.45,.6)
	for s in [-1.,1.]:
		f.box(Vector3(s*4.3,-.3,5.8),Vector3(2.4,.45,4.6))
		f.box(Vector3(s*2.,2.9,8.2),Vector3(.3,3.2,3.),Basis(Vector3(0,0,1),-s*.35))
		_engine(f,Vector3(s*5.6,-.3,6.4),1.15,7.)
	_nav(f,6.9,5.,4.6,.22)
	return f.mesh()

## A cruise liner: 330 m of cabins round a spine, with a promenade under glass.
static func liner() -> ArrayMesh:
	var f := Forge.new()
	f.at = Transform3D(Basis.from_scale(Vector3(1.,.80,1.)),Vector3.ZERO)
	f.paint(Color(.72,.73,.74),.32,.3)
	f.turned(Vector3.ZERO,[Vector2(0,165),Vector2(5,161),Vector2(11,150),Vector2(18,128),Vector2(23,98),Vector2(25,60)],36,FWD)
	f.turned(Vector3.ZERO,[Vector2(25,20),Vector2(25,12)],36,FWD)
	f.turned(Vector3.ZERO,[Vector2(24,-34),Vector2(22,-60),Vector2(17,-92),Vector2(13,-120),Vector2(11,-128)],36,FWD)
	f.paint(Color(.30,.32,.35),.35,.4,1.5,Forge.WINDOWS)
	f.turned(Vector3.ZERO,[Vector2(25,60),Vector2(25.8,58),Vector2(25.8,22),Vector2(25,20)],48,FWD)
	f.turned(Vector3.ZERO,[Vector2(25,12),Vector2(25.8,10),Vector2(25.4,-32),Vector2(24,-34)],48,FWD)
	f.paint(Color.WHITE,.35,.2,0.,Forge.TINT)
	f.turned(Vector3.ZERO,[Vector2(22.3,-62),Vector2(22.5,-64),Vector2(21.1,-72),Vector2(20.7,-73)],36,FWD)
	f.at = Transform3D.IDENTITY
	# promenade deck and bridge
	f.paint(Color(1.,.80,.52),.2,0.,1.6,Forge.LAMP)
	f.box(Vector3(0,20.6,-8),Vector3(9,1.6,86))
	f.paint(Color(.10,.13,.17),.08,.3)
	f.ball(Vector3(0,20.6,-8),Vector3(7.5,4.6,50),18,10)
	f.paint(HULL,.35,.4)
	f.box(Vector3(0,17,-98),Vector3(16,4,18))
	f.paint(Color(.85,.95,1.),.2,0.,2.6,Forge.LAMP)
	f.box(Vector3(0,17.8,-107.2),Vector3(15,1.3,.4))
	# drive section on outriggers, radiators between
	for i in 4:
		var a := PI*.25+PI*.5*i
		var d := Vector3(cos(a),sin(a),0)
		f.paint(GREY,.4,.6)
		f.rod(d*10+Vector3(0,0,112),d*27+Vector3(0,0,126),2.2,2.8,10)
		_engine(f,d*28+Vector3(0,0,138),6.5,40.)
	f.paint(DARK,.5,.7)
	f.turned(Vector3.ZERO,[Vector2(11,-128),Vector2(12,-134),Vector2(9,-152),Vector2(0,-153)],20,FWD)
	f.paint(Color(.55,.16,.08),.6,.3,.35,Forge.LAMP)
	for s in [-1.,1.]: f.box(Vector3(s*30,0,104),Vector3(30,.6,24))
	_nav(f,46,104,25,1.1)
	return f.mesh()

## A box ship: bridge, spine, drive, and as many containers as it can hold on to.
static func freighter(rows := 7, seed := 3) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var f := Forge.new()
	var bay := 15.
	var half := rows*bay*.5
	f.paint(GREY,.5,.6)
	f.truss(Vector3(0,0,-half-6),Vector3(0,0,half+8),6.,6.,.5,rows*2)
	f.rod(Vector3(0,0,-half-6),Vector3(0,0,half+8),1.4,1.4,10)
	var box := [Color(.46,.17,.10),Color(.12,.28,.40),Color(.55,.56,.54),Color(.16,.33,.27),Color(.60,.40,.14),Color(.24,.25,.28),Color(.42,.13,.22)]
	for i in rows:
		for s in 4:
			for j in 4:
				if rng.randf()<.13: continue
				var c: Color = box[rng.randi()%box.size()]
				f.paint(c*rng.randf_range(.8,1.1),.62,.25)
				var a := s*PI*.5
				var turn := Basis(Vector3(0,0,1),a)
				f.box(turn*Vector3((j%2-.5)*6.2,8.2+(j/2)*6.2,0)+Vector3(0,0,-half+bay*(i+.5)),Vector3(5.8,5.8,13.4),turn)
		f.paint(DARK,.5,.7)
		f.box(Vector3(0,0,-half+bay*i),Vector3(14,14,.8))
	# bridge
	f.paint(HULL,.42,.35)
	f.box(Vector3(0,3,-half-16),Vector3(18,16,14))
	f.box(Vector3(0,12.5,-half-17),Vector3(24,5,9))
	f.box(Vector3(0,-2,-half-25),Vector3(12,8,6),Basis(Vector3.RIGHT,.35))
	f.paint(Color(.22,.24,.27),.4,.3,1.8,Forge.WINDOWS)
	for s in [-1.,1.]: f.box(Vector3(s*9.2,3,-half-16),Vector3(.4,12,12))
	f.paint(Color(.95,.86,.66),.2,0.,2.6,Forge.LAMP)
	f.box(Vector3(0,12.9,-half-21.7),Vector3(23,1.4,.3))
	# drive
	f.paint(GREY,.5,.55)
	f.box(Vector3(0,0,half+18),Vector3(24,18,20))
	f.paint(Color.WHITE,.5,.3,0.,Forge.TINT)
	f.box(Vector3(0,9.4,half+18),Vector3(20,.8,16))
	f.box(Vector3(0,15.3,-half-17),Vector3(16,.6,7))
	for x in [-7.,7.]:
		for y in [-5.,5.]: _engine(f,Vector3(x,y,half+32),3.6,12.)
	f.paint(Color(1.,.62,.28),.4,0.,6.,Forge.LAMP)
	for i in rows+1: f.box(Vector3(0,21.4,-half+bay*i),Vector3(.9,.5,.9))
	_nav(f,13,-half-17,17.4,.7)
	return f.mesh()

## A tanker: reaction mass in a row of spheres.
static func tanker() -> ArrayMesh:
	var f := Forge.new()
	f.paint(GREY,.5,.6)
	for s in [-1.,1.]: f.truss(Vector3(s*9,-9,-62),Vector3(s*9,-9,62),4.,4.,.4,14)
	for i in 5:
		f.paint(Color(.66,.67,.66) if i%2==0 else Color(.60,.55,.44),.45,.3)
		f.ball(Vector3(0,1,-48+i*24),Vector3.ONE*11.4,24,14)
		f.paint(DARK,.5,.6)
		f.ring(Vector3(0,1,-48+i*24),Vector3(0,0,1),11.7,.6,32,6)
	f.paint(Color.WHITE,.45,.3,0.,Forge.TINT)
	f.pipe([Vector3(0,13.4,-60),Vector3(0,13.4,60)],1.2,8)
	f.paint(HULL,.42,.35)
	f.box(Vector3(0,-1,-72),Vector3(17,15,16))
	f.paint(Color(.95,.86,.66),.2,0.,2.6,Forge.LAMP)
	f.box(Vector3(0,3.4,-80.2),Vector3(15,1.6,.3))
	f.paint(GREY,.5,.55)
	f.box(Vector3(0,0,70),Vector3(20,16,16))
	for x in [-6.,6.]: _engine(f,Vector3(x,0,84),5.,14.)
	f.paint(Color(1.,.35,.12),.4,0.,10.,Forge.BLINK)
	f.ball(Vector3(0,15.6,0),Vector3.ONE*.8,8,5)
	_nav(f,10,-72,8,.7)
	return f.mesh()

## A yard tug: mostly engine, two arms, one pilot.
static func tug() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color(.70,.45,.10),.55,.3)
	f.box(Vector3(0,0,1),Vector3(6,4,7))
	f.paint(DARK,.5,.5)
	f.box(Vector3(0,0,-3.2),Vector3(5,3,1.6))
	f.box(Vector3(0,2.6,0),Vector3(3.6,1.6,4))
	f.paint(Color(.95,.86,.66),.2,0.,2.,Forge.LAMP)
	f.box(Vector3(0,2.7,-2.1),Vector3(3.2,.9,.2))
	f.paint(GREY,.45,.6)
	for s in [-1.,1.]:
		f.pipe([Vector3(s*2.6,-.6,-3.5),Vector3(s*4.2,-.2,-6.6),Vector3(s*2.2,-.4,-9.4)],.38,8)
		f.box(Vector3(s*2.,-.4,-9.8),Vector3(.5,1.6,1.4))
		_engine(f,Vector3(s*4.4,0,3),1.5,6.)
	f.paint(Color(.92,.96,1.),.2,0.,10.,Forge.LAMP)
	for s in [-1.,1.]: f.ball(Vector3(s*1.8,1.2,-4.1),Vector3.ONE*.34,8,5)
	f.paint(Color(1.,.55,.08),.4,0.,12.,Forge.BLINK)
	f.ball(Vector3(0,3.8,1),Vector3.ONE*.36,8,5)
	return f.mesh()

## A service drone, 2.4 m: a camera, four thrusters, a tool arm.
static func drone() -> ArrayMesh:
	var f := Forge.new()
	f.paint(HULL,.4,.3)
	f.ball(Vector3.ZERO,Vector3(.72,.42,.9),16,9)
	f.paint(DARK,.4,.6)
	for s in [-1.,1.]:
		for z in [-.55,.65]:
			f.rod(Vector3(s*.5,0,z),Vector3(s*1.05,.08,z*1.25),.07,.07,6)
			f.ring(Vector3(s*1.05,.08,z*1.25),Vector3.UP,.30,.055,16,6)
			f.paint(BURN,.4,0.,3.,Forge.LAMP)
			f.rod(Vector3(s*1.05,.02,z*1.25),Vector3(s*1.05,.05,z*1.25),.2,.2,10)
			f.paint(DARK,.4,.6)
	f.pipe([Vector3(0,-.35,-.3),Vector3(.1,-.85,-.7),Vector3(.05,-.7,-1.3)],.055,6)
	f.paint(Color(.65,.92,1.),.2,0.,6.,Forge.LAMP)
	f.ball(Vector3(0,.06,-.84),Vector3(.2,.16,.12),10,6)
	f.paint(Color(1.,.55,.08),.4,0.,12.,Forge.BLINK)
	f.ball(Vector3(0,.45,.2),Vector3.ONE*.07,6,4)
	return f.mesh()

static func buoy() -> ArrayMesh:
	var f := Forge.new()
	f.paint(GREY,.5,.5)
	f.rod(Vector3(0,-5,0),Vector3(0,5,0),.7,.4,8)
	f.box(Vector3(0,-1,0),Vector3(9,.3,2.6))
	f.paint(Color(.25,.85,1.),.3,0.,12.,Forge.BLINK)
	f.ball(Vector3(0,6,0),Vector3.ONE*1.5,10,6)
	return f.mesh()

# ------------------------------------------------------------------ the lanes
var root: Node3D
var density := 1.

func build(parent: Node3D, density_ := 1.) -> Node3D:
	density = density_
	root = Node3D.new()
	root.name = "Traffic"
	parent.add_child(root)
	var ships := {"shuttle":shuttle(),"liner":liner(),"box":freighter(),"tanker":tanker(),"tug":tug(),"drone":drone()}
	# The ring road. Anticlockwise on the outside, clockwise on the inside, slow traffic nearest the wheel.
	for way in [1.,-1.]:
		var r := 4300. if way>0. else 3560.
		var z := 1330. if way>0. else 1210.
		var over := 560. if way>0. else -300.
		var road := {"lane":0,"radius":r,"depth":z,"over":over}
		_fleet("Shuttles",ships.shuttle,road.merged({"speed":62.*way,"spread":Vector2(26,22),"size":1.35}),54,11+int(way))
		_fleet("Boxships",ships.box,road.merged({"speed":34.*way,"spread":Vector2(10,14),"depth":z+90.}),9,21+int(way))
		_fleet("Tugs",ships.tug,road.merged({"speed":45.*way,"spread":Vector2(40,30),"depth":z-60.,"size":1.3}),16,31+int(way))
		var posts := []
		for i in 120:
			var a := TAU*i/120.
			var b := wrapf(a,-PI,PI)
			var rr: float = r+over*exp(-pow(b/.13,2.))
			for s in [-1.,1.]: posts.append([Transform3D(Station.ring_basis(a),Station.ring_at(a,rr+s*52.,z)),i])
		var custom := posts.map(func(p): return Color(0,0,0,fposmod(-p[1]*way/20.,1.)))
		Forge.many(root,"BuoysOut" if way>0. else "BuoysIn",buoy(),Mats.sm("relay_buoy",{"way":way}),posts.map(func(p): return p[0]),custom)
	_fleet("Liners",ships.liner,{"lane":0,"radius":4900.,"depth":1900.,"speed":26.,"spread":Vector2(120,200),"over":300.},5,41)
	_fleet("Tankers",ships.tanker,{"lane":0,"radius":4720.,"depth":1560.,"speed":-24.,"spread":Vector2(60,60),"over":380.},6,42)
	# Work at the freight locks. Nothing uses the four next to Bay 3 while a pilot may be on the approach.
	var locks := []
	for k in range(-20,21):
		if absi(k)>=4 and posmod(k,6)!=3: locks.append(k*7.5/360.)
	_locks("LockShuttles",ships.shuttle,locks,{"size":1.15,"cycle":Vector3(74,2400,3912)},51,46)
	_locks("LockBoxes",ships.box,locks,{"size":.42,"cycle":Vector3(120,2900,3912)},52,22)
	# Inspection drones walk their beats over the front shell and the rim.
	_fleet("ShellDrones",ships.drone,{"lane":3,"radius":3730.,"depth":905.,"speed":7.,"spread":Vector2(300,16),"reach":.02,"stand":1.,"size":2.2},90,61)
	_fleet("RimDrones",ships.drone,{"lane":3,"radius":4046.,"depth":430.,"speed":8.,"spread":Vector2(12,330),"reach":.02,"size":2.2},70,62)
	_fleet("RimTugs",ships.tug,{"lane":3,"radius":4090.,"depth":420.,"speed":14.,"spread":Vector2(24,260),"reach":.035},26,63)
	# Far traffic: the long haul lanes that meet at the station.
	for e in [[Vector3(-14000,2600,-5200),Vector3(9000,5200,9000),70.],[Vector3(12000,-1200,-7000),Vector3(-8000,3000,11000),-60.]]:
		_fleet("Haulers",ships.box,{"lane":2,"from":e[0],"to":e[1],"speed":absf(e[2]),"spread":Vector2(90,60),"size":1.3},16,71+int(e[2]))
		_fleet("Couriers",ships.shuttle,{"lane":2,"from":e[1],"to":e[0],"speed":190.,"spread":Vector2(160,90),"size":2.4},22,81+int(e[2]))
	return root

func _fleet(title: String, mesh: Mesh, how: Dictionary, count: int, seed: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var n := maxi(1,int(count*density))
	var spots := []
	var custom := []
	for i in n:
		spots.append(Transform3D.IDENTITY)
		var place := (i+rng.randf_range(-.35,.35))/n
		# Nothing keeps station within 350 m of Bay 3's door.
		if how.lane==3 and absf(wrapf(place,-.5,.5))<.014: place = .014+.006*rng.randf() if i%2 else -.014-.006*rng.randf()
		custom.append(Color(place,rng.randf(),rng.randf(),rng.randf()))
	# Spread every prefix around the whole lane, including the low tier.
	for i in range(n-1,0,-1):
		var j:=rng.randi_range(0,i)
		var tmp:Color=custom[i]
		custom[i]=custom[j]
		custom[j]=tmp
	return _launch(title,mesh,how,spots,custom)

func _locks(title: String, mesh: Mesh, locks: Array, how: Dictionary, seed: int, count: int):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var spots := []
	var custom := []
	for i in int(count*density):
		spots.append(Transform3D.IDENTITY)
		custom.append(Color(locks[(i*7)%locks.size()],rng.randf(),rng.randf(),rng.randf()))
	_launch(title,mesh,how.merged({"lane":1}),spots,custom)

func _launch(title: String, mesh: Mesh, how: Dictionary, spots: Array, custom: Array) -> MultiMeshInstance3D:
	var mi := Forge.many(root,title,mesh,Mats.sm("relay_fleet",how),spots,custom)
	mi.add_to_group(&"relay_density")
	# The instances all sit at the origin; the shader sends them out, so the box has to be given.
	if WAKES.has(title):
		# tint, strength, length, width, where it starts
		var w: Array = WAKES[title]
		var big: float = how.get("size",1.)
		var quad := QuadMesh.new()
		var streak := Forge.many(root,title+"Wake",quad,Mats.sm("relay_wake",how.merged({"tint":w[0],"power":w[1],"tail":w[2]*big,"wide":w[3]*big,"nose":w[4]*big})),spots,custom)
		streak.add_to_group(&"relay_density")
		streak.custom_aabb = _reach(how)
	mi.custom_aabb = _reach(how)
	return mi

const WAKES := {"Shuttles":[Color(.45,.78,1.),1.5,74.,1.5,10.],"Boxships":[Color(1.,.60,.26),1.3,120.,5.,92.],"Tugs":[Color(1.,.66,.30),1.2,26.,1.3,5.],
	"Liners":[Color(.60,.70,1.),1.6,240.,9.,150.],"Tankers":[Color(1.,.60,.26),1.3,120.,5.,86.],"LockShuttles":[Color(.45,.78,1.),1.3,46.,1.5,10.],
	"LockBoxes":[Color(1.,.60,.26),1.2,110.,4.,92.],"Haulers":[Color(1.,.60,.26),1.4,260.,6.,92.],"Couriers":[Color(.45,.78,1.),1.8,260.,2.4,10.]}

static func _reach(how: Dictionary) -> AABB:
	if how.lane==2: return AABB(Vector3(-15000,-6000,-9000),Vector3(30000,20000,21000))
	return AABB(Vector3(-5400,-1700,-100),Vector3(10800,10900,3900))
