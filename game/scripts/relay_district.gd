extends RefCounted
## The trade canyon at street level: the shops, stalls and hotels that stand in the middle of the deck, the
## people in them, and the works that make its weather. Each building is one mesh lit by its own lamps
## (relay_prop.gdshader), so a street of them costs a few dozen draws.
##
## Building frame: x along the shopfront, y up, front at z 0 facing +z, the building behind it.
## Street frame: metres from the lift along the ring, and station z. Rows stand at z 394 and z 447 with their
## fronts toward the lift. Kept open: the way from the lift to the trams, and the paths to both mission stalls.
const Forge = preload("res://scripts/relay_forge.gd")
const Works = preload("res://scripts/relay_works.gd")
const Crowd = preload("res://scripts/relay_crowd.gd")
const Garden = preload("res://scripts/relay_garden.gd")
const FACET := 99.75                      # the deck is flat for this many metres
const BACK := 3.14159265                          # turns a front to face the lift
const WARM := Color(1.,.70,.40)
const COOL := Color(.62,.84,1.)
const WHITE_ := Color(1.,.93,.84)
const STEEL := Color(.36,.38,.41)
const DARK := Color(.10,.11,.13)
const CELLS := Vector2(4,8)
enum {NOODLE, ARCADE, CLINIC, STACK, PARTS, SEEDS, WASH, VELVET, FISH, FRUIT, CLOTH, SALVAGE, CROSS, SIDE_A, SIDE_B, MAP, CLOUD, RINSE, BOWLS, POURED, OXYGEN, OUTBOUND, COLA, HOTCOLD, WET, CLEAR, TODAY, RACER, LOST, GAP, CISTERN}
# What stands where: metres from the lift, station z of the front, yaw.
const PLAN := {
	"noodle":[[-42.,393.,BACK],[118.,447.,BACK],[-226.,447.,BACK],[330.,394.,BACK]],
	"wash":[[-58.,393.,BACK],[104.,394.,BACK],[-262.,394.,BACK],[372.,447.,BACK]],
	"parts":[[-77.,393.,BACK],[66.,447.,BACK],[300.,447.,BACK],[-300.,447.,BACK]],
	"seeds":[[21.,394.,BACK],[-86.,447.,BACK],[210.,394.,BACK]],
	"clinic":[[38.,394.,BACK],[-172.,447.,BACK],[352.,394.,BACK]],
	"arcade":[[-29.,447.,BACK],[80.,394.,BACK],[-240.,394.,BACK],[222.,447.,BACK]],
	"stack":[[36.,447.,BACK],[-62.,447.,BACK],[-126.,394.,BACK],[186.,447.,BACK],[250.,394.,BACK],[-330.,394.,BACK]],
	"velvet":[[14.,447.,BACK],[-108.,394.,BACK],[140.,447.,BACK],[-282.,447.,BACK]],
	"tower":[[92.,447.,BACK],[-154.,394.,BACK],[284.,394.,BACK],[-352.,447.,BACK]],
	"stalls":[[-7.,447.,BACK],[62.,394.,BACK],[-146.,447.,BACK],[162.,447.,BACK],[-204.,447.,BACK]]}
# Shopfront width and depth, for keeping lamps, planters and people out of them.
const SIZE := {"noodle":Vector2(13,14),"wash":Vector2(11,14),"parts":Vector2(15,16),"seeds":Vector2(12,14),"clinic":Vector2(13,14),"arcade":Vector2(15,16),"stack":Vector2(16,14),"velvet":Vector2(14,16),"tower":Vector2(13,15),"stalls":Vector2(18,3)}

## Is this spot on the street already spoken for? x in metres from the lift, z in station space.
static func taken(x: float, z: float, room := 2.) -> bool:
	if absf(x-30.)<12.+room and absf(z-369.)<12.+room:return true
	if minf(absf(x-404.),absf(x+398.))<12.+room and absf(z-398.)<10.+room:return true
	for kind in PLAN:
		for e in PLAN[kind]:
			if absf(x-e[0])<SIZE[kind].x*.5+room and z>e[1]-room-1. and z<e[1]+SIZE[kind].y+room: return true
	for stop in [-392.,44.,430.]:
		if absf(z-430.)<10.+room and absf(x-stop)<62.: return true
	if Vector2(x+118.,z-466.).length()<14.5+room: return true
	return absf(x)<12. and z<420. and z>342.             # the way out of the lift stays open
var root: Node3D
var arch                                  # relay_architecture: block() for collision
var detail := 1.
var steam := []                           # [Transform3D, colour]

static func street(x: float, z: float, yaw := 0., up := 0.) -> Transform3D:
	var j := roundf(x/FACET)
	return RingCity.Tf(j*RingCity.STEP,RingCity.TF-RingCity.PAVING,z)*Transform3D(Basis(Vector3.UP,yaw),Vector3(x-j*FACET,up,0))

func build(architecture, canyon: Node3D, detail_ := 1.):
	arch = architecture
	detail = detail_
	root = Node3D.new()
	root.name = "District"
	canyon.add_child(root)
	_shops()
	_small()
	_cliff_work()
	_cloudworks()
	_mist()
	_steam()

static func art_mat(lamps: Array, more := {}) -> ShaderMaterial:
	return Works.lit(lamps,{"art":load("res://assets/ui/signs/sheet_market.png"),"air":1.,"wear":.35}.merged(more))

# ------------------------------------------------------------------ kit of parts
static func sign_(f: Forge, cell: int, at: Vector3, size: Vector2, turn := Basis.IDENTITY, glow := 1.3):
	f.paint(DARK,.45,.5)
	f.box(at-turn.z*.07,Vector3(size.x+.14,size.y+.14,.12),turn)
	f.paint(Color.WHITE,.3,0.,glow,Forge.ART)
	f.panel(at+turn.z*.002,size,turn,cell,CELLS)

static func blade_sign(f: Forge, cell: int, at: Vector3, size: Vector2, glow := 1.3):
	# hangs out over the walk and reads from both ways
	f.paint(STEEL,.4,.6)
	for y in [-.35,.35]: f.rod(at+Vector3(0,size.y*y,-size.x*.5-.5),at+Vector3(0,size.y*y,-size.x*.5+.1),.03,.03,6)
	sign_(f,cell,at+Vector3(.075,0,0),size,Basis(Vector3.UP,PI*.5),glow)
	sign_(f,cell,at-Vector3(.075,0,0),size,Basis(Vector3.UP,-PI*.5),glow)

static func shell(f: Forge, w: float, d: float, h: float, wall: Color, deck := Color(.22,.21,.20)):
	f.paint(deck,.45,.1)
	f.box(Vector3(0,-.12,-d*.5),Vector3(w,.40,d))
	f.paint(wall,.62,.08)
	f.box(Vector3(0,h*.5,-d+.15),Vector3(w,h,.3))
	for s in [-1.,1.]: f.box(Vector3(s*(w*.5-.15),h*.5,-d*.5),Vector3(.3,h,d))
	f.paint(wall*.55,.7,.05)
	f.box(Vector3(0,h+.2,-d*.5),Vector3(w,.4,d))
	# the back of the shop is somebody's street too
	f.paint(DARK,.5,.5)
	f.box(Vector3(w*.22,1.1,-d-.03),Vector3(1.1,2.2,.08))
	f.paint(STEEL,.45,.6)
	f.pipe([Vector3(-w*.36,0,-d-.14),Vector3(-w*.36,h,-d-.14)],.07,7)
	f.pipe([Vector3(-w*.36+.3,0,-d-.14),Vector3(-w*.36+.3,h*.6,-d-.14),Vector3(w*.40,h*.6,-d-.14)],.05,7)
	f.box(Vector3(-w*.08,.55,-d-.45),Vector3(1.6,1.1,.75))
	f.paint(WARM,.4,0.,3.,Forge.LAMP)
	f.box(Vector3(w*.22,2.45,-d-.12),Vector3(.5,.08,.12))

static func fan_unit(f: Forge, at: Vector3, turn: Basis):
	f.paint(Color(.62,.63,.62),.55,.2)
	f.box(at+turn.z*.18,Vector3(.95,.66,.36),turn)
	f.paint(DARK,.5,.5)
	f.rod(at+turn.z*.34,at+turn.z*.375,.27,.27,14)

static func storeys(f: Forge, w: float, d: float, y: float, n: int, wall: Color, seed: int, style := 0):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var high := 3.05
	for i in n:
		var y0 := y+i*high
		var push := .35*sin(i*2.1+seed)            # storeys do not quite line up: they were added one at a time
		var tone := wall*(.88+.2*rng.randf())
		f.paint(tone,.62,.08)
		f.box(Vector3(push,y0+high*.5,-d*.5),Vector3(w-.5,high-.10,d-.5))
		f.paint(wall*.5,.6,.2)
		f.box(Vector3(push,y0+.03,-d*.5),Vector3(w-.2,.14,d-.2))
		for side in 4:
			var turn := Basis(Vector3.UP,side*PI*.5)
			var run := (w if side%2==0 else d)-1.
			var out := (d if side%2==0 else w)*.5-.25
			var k := int(run/2.45)
			for j in k:
				if rng.randf()<.10: continue
				var x := (j-(k-1)*.5)*run/k
				var at := Vector3(push,y0+1.55,-d*.5)+turn*Vector3(x,0,out)
				var r := rng.randf()
				var tall := 1.30 if style!=2 else 2.1
				var wide := 1.80 if style!=2 else .70
				f.paint(wall*.42,.5,.3)
				f.box(at+turn*Vector3(0,0,.03),Vector3(wide+.2,tall+.2,.12),turn)
				if r<.44: f.paint(WARM*rng.randf_range(.8,1.),.2,0.,rng.randf_range(1.,2.4),Forge.PANE)
				elif r<.54: f.paint(Color(.45,.66,1.),.2,0.,1.8,Forge.PANE)
				elif r<.62: f.paint(Color(1.,.42,.66),.2,0.,1.6,Forge.PANE)
				else: f.paint(Color(.30,.36,.46),.10,.2,.10,Forge.PANE)
				f.panel(at+turn*Vector3(0,0,.096),Vector2(wide,tall),turn)
				var extra := rng.randf()
				if extra<.24: fan_unit(f,at+turn*Vector3(.2,-1.15,.0),turn)
				elif extra<.42:
					# a balcony the size of a coffin, with everything they own on it
					f.paint(STEEL,.5,.5)
					f.box(at+turn*Vector3(0,-.98,.45),Vector3(1.8,.08,.9),turn)
					for q in [[Vector3(0,-.42,.88),Vector3(1.8,.05,.04)],[Vector3(0,-.70,.88),Vector3(1.8,.04,.03)],[Vector3(-.88,-.60,.88),Vector3(.04,.78,.04)],[Vector3(.88,-.60,.88),Vector3(.04,.78,.04)]]:
						f.box(at+turn*q[0],q[1],turn)
					if rng.randf()<.6:
						f.paint(Color(.14,.30,.12),.8)
						for m in 3: f.ball(at+turn*Vector3(-.5+m*.45,-.72,.62),Vector3(.24,.30,.22)*rng.randf_range(.8,1.2),8,5)
					else:
						for m in 3:
							f.paint(Color.from_hsv(rng.randf(),.45,.55),.8,0.,0.,Forge.SWAY)
							f.box(at+turn*Vector3(-.55+m*.5,.10,.80),Vector3(.36,.62,.015),turn)
						f.paint(DARK,.6)
						f.rod(at+turn*Vector3(-.88,.44,.80),at+turn*Vector3(.88,.44,.80),.012,.012,4,false)
	f.paint(STEEL,.45,.6)
	for x in [-w*.5+.06,w*.5-.06]: f.pipe([Vector3(x,y,.0),Vector3(x,y+n*high+.3,.0)],.08,7)

static func roof(f: Forge, w: float, d: float, y: float, seed: int, board := -1):
	var rng := RandomNumberGenerator.new()
	rng.seed = seed*7+1
	f.paint(Color(.17,.17,.18),.7,.1)
	f.box(Vector3(0,y+.1,-d*.5),Vector3(w-.2,.24,d-.2))
	f.paint(STEEL,.55,.4)
	for e in [[Vector3(0,y+.5,-.18),Vector3(w-.2,.7,.12)],[Vector3(0,y+.5,-d+.18),Vector3(w-.2,.7,.12)],[Vector3(w*.5-.16,y+.5,-d*.5),Vector3(.12,.7,d-.3)],[Vector3(-w*.5+.16,y+.5,-d*.5),Vector3(.12,.7,d-.3)]]: f.box(e[0],e[1])
	# tank, vents, mast
	f.paint(Color(.46,.42,.36),.6,.2)
	var tx := w*.28*(1. if rng.randf()<.5 else -1.)
	f.turned(Vector3(tx,y+.9,-d*.68),[Vector2(0,0),Vector2(1.1,0),Vector2(1.1,2.1),Vector2(.2,2.7),Vector2(0,2.7)],16)
	f.paint(STEEL,.5,.6)
	for q in [[-.8,-.8],[.8,-.8],[-.8,.8],[.8,.8]]: f.rod(Vector3(tx+q[0],y+.2,-d*.68+q[1]),Vector3(tx+q[0],y+.95,-d*.68+q[1]),.05,.05,5,false)
	for k in 2:
		var at := Vector3(-tx+k*1.7-1.,y+.2,-d*(.35+.2*k))
		f.paint(Color(.55,.56,.56),.5,.4)
		f.turned(at,[Vector2(.62,0),Vector2(.62,.8),Vector2(.74,1.),Vector2(.70,1.)],16)
		f.pivot = Vector2(at.x,at.z)
		f.paint(DARK,.4,.6,3.,Forge.SPIN_Y)
		for m in 4: f.box(at+Vector3(cos(m*PI*.5)*.3,.9,sin(m*PI*.5)*.3),Vector3(.56,.03,.2),Basis(Vector3.UP,-m*PI*.5)*Basis(Vector3.RIGHT,.5))
		f.pivot = Vector2.INF
	f.paint(STEEL,.5,.6)
	f.rod(Vector3(-tx*1.2,y+.2,-d*.8),Vector3(-tx*1.2,y+5.4,-d*.8),.05,.02,6)
	for k in 3: f.rod(Vector3(-tx*1.2-.6+k*.1,y+3.+k*.7,-d*.8),Vector3(-tx*1.2+.6-k*.1,y+3.+k*.7,-d*.8),.015,.015,4,false)
	f.paint(Color(1.,.14,.08),.3,0.,10.,Forge.BLINK)
	f.ball(Vector3(-tx*1.2,y+5.5,-d*.8),Vector3.ONE*.09,8,5)
	if board>=0:
		f.paint(STEEL,.5,.55)
		for x in [-2.6,0.,2.6]: f.truss(Vector3(x,y+.2,-1.2),Vector3(x,y+4.6,-1.2),.4,.4,.035,7,Vector3(0,0,1))
		sign_(f,board,Vector3(0,y+3.,-.85),Vector2(7.6,3.8),Basis.IDENTITY,1.5)

static func fascia(f: Forge, w: float, h: float, back: Color, cell: int, wide := 3.0, glow := 1.4):
	f.paint(back,.5,.2)
	f.box(Vector3(0,h-.55,.12),Vector3(w,1.45,.24))
	f.paint(back*.6,.45,.4)
	f.box(Vector3(0,h-1.32,.35),Vector3(w,.10,.72))
	sign_(f,cell,Vector3(-w*.5+wide*.5+.35,h-.52,.33),Vector2(wide,wide*.42),Basis.IDENTITY,glow)

static func flank(f: Forge, w: float, d: float, h: float, seed: int, mural := -1):
	# The sides and back of a building, which are the front of somebody else's walk home: pipes, vents, a lit
	# door, last month's posters, a few windows if there is height for them.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed*13+5
	for side in 3:
		var turn := Basis(Vector3.UP,[PI*.5,-PI*.5,PI][side])
		var run := d if side<2 else w
		var out := (w if side<2 else d)*.5
		var mid := Vector3(0,0,-d*.5)
		var at := func(x: float, y: float, z: float) -> Vector3: return mid+turn*Vector3(x,y,out+z)
		f.paint(STEEL,.45,.55)
		for k in 2:
			var x := run*(-.42+.80*k)+rng.randf_range(-.4,.4)
			f.pipe([at.call(x,.1,.12),at.call(x,h-.3,.12)],.075,7)
			f.pipe([at.call(x+.26,.1,.10),at.call(x+.26,h*.62,.10),at.call(x+(.26+run*.3)*(1. if k==0 else -1.),h*.62,.10)],.05,6)
			for y in range(1,int(h),2): f.box(at.call(x+.1,y,.08),Vector3(.62,.08,.16),turn)
		for k in int(run/4.):
			var x := (k-(int(run/4.)-1)*.5)*3.6
			if rng.randf()<.55: fan_unit(f,at.call(x,rng.randf_range(2.6,maxf(2.8,h-1.2)),0.),turn)
			else:
				f.paint(DARK,.5,.5)
				f.box(at.call(x,rng.randf_range(2.4,maxf(2.6,h-1.)),.05),Vector3(1.3,.8,.10),turn)
				f.paint(STEEL,.4,.6)
			for i in 2:
				sign_(f,[LOST,OXYGEN,COLA,RACER,CISTERN,OUTBOUND,WET,TODAY][rng.randi()%8],at.call(x-.8+i*1.35,1.5+.12*sin(k*3.+i),.10),Vector2(1.16,.58),turn,rng.randf_range(.35,.75))
		f.paint(Color(.13,.15,.17),.5,.4)
		f.box(at.call(run*.30,1.1,.04),Vector3(1.1,2.2,.09),turn)
		f.paint(WARM if side!=1 else Color(.5,.85,1.),.4,0.,3.2,Forge.LAMP)
		f.box(at.call(run*.30,2.42,.12),Vector3(.55,.09,.14),turn)
		if h>6.5:
			for k in int(run/2.6):
				var r := rng.randf()
				f.paint([WARM,Color(.5,.72,1.),Color(1.,.42,.66),Color(.30,.36,.46)][mini(3,int(r*5.))],.2,0.,.10 if r>.6 else 1.5,Forge.PANE)
				f.panel(at.call((k-(int(run/2.6)-1)*.5)*2.5,h-1.6,.03),Vector2(1.5,1.1),turn)
		if mural>=0 and side==0 and h>4.5: sign_(f,mural,at.call(0.,h*.62,.56),Vector2(minf(run-2.,7.6),minf(run-2.,7.6)*.5),turn,.95)

static func stool(f: Forge, at: Vector3, seat := Color(.55,.14,.10)):
	f.paint(STEEL,.35,.8)
	f.rod(at,at+Vector3(0,.62,0),.035,.035,7)
	f.rod(at,at+Vector3(0,.03,0),.20,.18,12)
	f.paint(seat,.55)
	f.rod(at+Vector3(0,.62,0),at+Vector3(0,.70,0),.19,.19,14)

static func lantern(f: Forge, at: Vector3, r := .24, c := Color(1.,.36,.16), glow := 1.3):
	f.paint(DARK,.6,.3)
	f.rod(at+Vector3(0,r*1.2,0),at+Vector3(0,r*1.2+.5,0),.01,.01,4,false)
	f.paint(c,.6,0.,glow,Forge.LAMP)
	f.ball(at,Vector3(r,r*1.15,r),12,8)
	f.paint(DARK,.5,.4)
	for y in [-1.12,1.12]: f.rod(at+Vector3(0,r*y-.02,0),at+Vector3(0,r*y+.02,0),r*.5,r*.5,10)

# ------------------------------------------------------------------ the shops
## Ghost Noodle. A counter, a cook, broth that has not been off the heat since the station was finished.
static func noodle() -> Array:
	var f := Forge.new()
	var w := 13.
	var d := 8.
	var h := 4.1
	shell(f,w,d,h,Color(.42,.27,.19),Color(.24,.16,.12))
	f.paint(Color(.34,.18,.10),.5)
	f.box(Vector3(0,.56,-1.7),Vector3(w-2.4,1.12,.5))
	for i in 24: f.box(Vector3(-w*.5+1.45+i*.44,.56,-1.42),Vector3(.30,1.0,.05))
	f.paint(Color(.58,.38,.20),.32)
	f.box(Vector3(0,1.15,-1.6),Vector3(w-2.2,.07,.85))
	for i in 9: stool(f,Vector3(-4.6+i*1.15,.08,-.72))
	# range and shelves behind
	f.paint(Color(.55,.56,.57),.28,.9)
	f.box(Vector3(-.4,.52,-4.3),Vector3(9.4,.95,1.1))
	f.box(Vector3(-.4,3.1,-4.9),Vector3(9.6,.8,1.5),Basis(Vector3.RIGHT,.12))
	for i in 5:
		var x := -4.+i*1.75
		f.paint(Color(.60,.61,.62),.25,.9)
		f.rod(Vector3(x,1.,-4.25),Vector3(x,1.5,-4.25),.36,.36,16,false)
		f.paint(Color(.48,.24,.08),.2,0.,.7,Forge.LAMP)
		f.rod(Vector3(x,1.40,-4.25),Vector3(x,1.42,-4.25),.34,.34,16)
		f.paint(Color(1.,.42,.10),.5,0.,3.,Forge.PULSE)
		f.ring(Vector3(x,.99,-4.25),Vector3.UP,.30,.02,14,4)
	f.paint(WHITE_,.4,0.,1.7,Forge.GOODS)
	f.panel(Vector3(-.4,2.1,-d+.34),Vector2(11.4,1.7))
	for i in 3: sign_(f,[BOWLS,POURED,BOWLS][i],Vector3(-3.6+i*3.6,3.32,-3.3),Vector2(1.9,.95),Basis(Vector3.RIGHT,.18),1.6)
	Crowd.still(f,Vector3(-2.2,.08,-3.3),PI,2,Color(.80,.78,.72),2)
	Crowd.still(f,Vector3(2.4,.08,-3.4),.2,0,Color(.76,.74,.70),2)
	for e in [[-3.45,0,Color(.22,.30,.42)],[-2.3,1,Color(.48,.28,.16)],[1.15,2,Color(.24,.38,.34)],[3.45,0,Color(.46,.16,.22)]]:
		Crowd.still(f,Vector3(e[0],.20,-.72),0.,e[1],e[2],1)
		f.paint(Color(.78,.76,.72),.3)
		f.turned(Vector3(e[0],1.19,-1.42),[Vector2(.06,0),Vector2(.15,.08),Vector2(.16,.10)],12)
		f.paint(Color(.62,.34,.12),.3)
		f.rod(Vector3(e[0],1.26,-1.42),Vector3(e[0],1.265,-1.42),.145,.145,12)
	# door cloth and lanterns
	for i in 10:
		f.paint(Color(.52,.09,.07) if i%2==0 else Color(.62,.55,.44),.85,0.,0.,Forge.SWAY)
		f.box(Vector3(-5.6+i*1.24,2.62,.02),Vector3(1.14,.62,.02))
	f.paint(DARK,.5,.4)
	f.rod(Vector3(-6.2,2.95,.02),Vector3(6.2,2.95,.02),.03,.03,6,false)
	for i in 7: lantern(f,Vector3(-5.4+i*1.8,2.35,.62))
	fascia(f,w,h,Color(.50,.12,.09),NOODLE,3.6,1.15)
	storeys(f,w,d,h+.3,2,Color(.46,.38,.30),11)
	roof(f,w,d,h+6.4,3)
	flank(f,w,d,h,6)
	blade_sign(f,NOODLE,Vector3(w*.5-.5,h+2.4,1.7),Vector2(2.4,1.2),1.2)
	return [f.mesh(),[[Vector3(-4.,3.1,-2.6),9.,WARM,2.2],[Vector3(0,3.1,-2.6),9.,WARM,2.2],[Vector3(4.,3.1,-2.6),9.,WARM,2.2],[Vector3(-2.,1.5,-4.6),6.,Color(1.,.5,.2),1.2],[Vector3(-3.5,2.4,1.1),7.,Color(1.,.40,.20),1.3],[Vector3(3.5,2.4,1.1),7.,Color(1.,.40,.20),1.3]],
		Vector3(w,h,d),Color(1.,.55,.28),[Vector3(-2.2,1.6,-4.2),Vector3(1.3,1.6,-4.2),Vector3(5.,h+7.2,-5.)]]

## Holo Arcade: twelve cabinets, a claw machine that has never lost, and a picture two storeys high.
static func arcade() -> Array:
	var f := Forge.new()
	var w := 15.
	var d := 11.
	var h := 5.
	shell(f,w,d,h,Color(.10,.08,.17),Color(.07,.06,.10))
	var tint := [Color(1.,.24,.62),Color(.20,.85,1.),Color(1.,.80,.22),Color(.45,1.,.45),Color(.66,.42,1.)]
	for row in 3:
		for i in 6:
			if row==0 and i in [2,3]: continue
			var at := Vector3(-5.6+i*2.24,.08,-2.4-row*3.1)
			var turn := Basis(Vector3.UP,0. if row<2 else 0.)
			f.paint(Color(.05,.05,.08),.35,.2)
			f.box(at+Vector3(0,.55,-.1),Vector3(.86,1.1,.8),turn)
			f.box(at+Vector3(0,1.45,-.35),Vector3(.86,1.0,.35),turn)
			f.paint(tint[(i+row*2)%5],.4,0.,1.6,Forge.SCREEN)
			f.panel(at+Vector3(0,1.48,-.165),Vector2(.72,.62),turn*Basis(Vector3.RIGHT,-.18))
			f.paint(tint[(i+row)%5],.4,0.,2.6,Forge.LAMP)
			f.box(at+Vector3(0,2.02,-.26),Vector3(.86,.18,.3))
			for s in [-1.,1.]: f.box(at+Vector3(s*.44,.9,-.02),Vector3(.02,1.6,.03))
			if (i*3+row)%4==0: Crowd.still(f,at+Vector3(0,0,.72),0.,(i+row)%4,Color.from_hsv(fposmod(i*.27+row*.4,1.),.4,.4),2)
	# claw machine by the door
	f.paint(Color(.70,.12,.40),.35,.2)
	f.box(Vector3(-6.2,.5,-1.),Vector3(1.4,1.,1.4))
	f.box(Vector3(-6.2,2.5,-1.),Vector3(1.4,.3,1.4))
	f.paint(WHITE_,.3,0.,1.6,Forge.GOODS)
	for k in 4:
		var t := Basis(Vector3.UP,k*PI*.5)
		f.panel(Vector3(-6.2,1.65,-1.)+t*Vector3(0,0,.60),Vector2(1.2,1.3),t)
	f.paint(Color(.35,.95,1.),.3,0.,3.,Forge.CHASE)
	for x in [-w*.5+.1,w*.5-.1]: f.box(Vector3(x,h*.5,.05),Vector3(.10,h,.10))
	f.box(Vector3(0,h-.05,.05),Vector3(w,.10,.10))
	# the marquee: a lit drum of a wall over the door
	f.paint(Color(.06,.05,.10),.4,.4)
	f.box(Vector3(0,h+3.2,-d*.5),Vector3(w,6.,d))
	var n := 9
	for i in n:
		var a := lerpf(-.62,.62,(i+.5)/n)
		var at := Vector3(sin(a)*11.5,h+3.25,cos(a)*11.5-9.15)
		f.paint(Color.WHITE,.3,0.,1.9,Forge.ART)
		var k := f._pos.size()
		f.panel(at,Vector2(1.62,5.0),Basis(Vector3.UP,a),0,Vector2.ONE)
		var cell := Vector2(RACER%4,RACER/4)
		for q in 4:
			var s := Vector2([-.5,.5,-.5,.5][q],[.5,.5,-.5,-.5][q])
			f._uv[k+q] = (cell+Vector2((i+s.x+.5)/n,s.y+.5))/CELLS
	f.paint(Color(.03,.03,.05),.4,.5)
	f.box(Vector3(0,h+.62,.25),Vector3(w,.35,.9))
	f.box(Vector3(0,h+5.9,.25),Vector3(w,.35,.9))
	sign_(f,ARCADE,Vector3(3.6,h-.65,.35),Vector2(3.6,1.8),Basis.IDENTITY,1.7)
	roof(f,w,d,h+6.2,9)
	flank(f,w,d,h+6.,2,OUTBOUND)
	Crowd.still(f,Vector3(-4.2,.08,.9),2.6,2,Color(.20,.34,.40))
	Crowd.still(f,Vector3(-3.4,.08,1.3),-1.2,1,Color(.42,.20,.30))
	return [f.mesh(),[[Vector3(-4,3.6,-3),9.,Color(1.,.28,.66),1.6],[Vector3(4,3.6,-3),9.,Color(.25,.8,1.),1.6],[Vector3(0,3.6,-7),10.,Color(.6,.35,1.),1.4],[Vector3(0,h+3,4),10.,Color(.8,.35,1.),1.0]],Vector3(w,h,d),Color(.85,.35,1.),[]]

## Spin Clinic. White, quiet, open every shift.
static func clinic() -> Array:
	var f := Forge.new()
	var w := 12.
	var d := 9.
	var h := 4.
	shell(f,w,d,h,Color(.80,.84,.83),Color(.62,.66,.65))
	f.paint(Color(.06,.50,.46),.35,.1)
	f.box(Vector3(0,.55,-4.),Vector3(4.6,1.1,.8))
	f.paint(Color(.88,.90,.90),.25)
	f.box(Vector3(0,1.13,-3.95),Vector3(4.9,.07,1.))
	f.paint(Color(.30,1.,.85),.3,0.,1.5,Forge.SCREEN)
	for x in [-1.3,1.3]: f.panel(Vector3(x,1.45,-4.2),Vector2(.62,.42),Basis(Vector3.UP,PI))
	sign_(f,TODAY,Vector3(-3.,2.35,-d+.4),Vector2(2.8,1.4),Basis.IDENTITY,1.1)
	# scanner: a ring that turns round a couch
	f.paint(Color(.84,.87,.87),.3)
	f.ring(Vector3(3.7,1.35,-5.8),Vector3(1,0,0),1.05,.24,30,10)
	f.box(Vector3(3.7,.75,-5.8),Vector3(3.2,.14,.72))
	f.box(Vector3(3.7,.35,-5.8),Vector3(1.,.7,.5))
	f.paint(Color(.30,1.,.85),.3,0.,3.,Forge.CHASE)
	f.ring(Vector3(3.7,1.35,-5.8),Vector3(1,0,0),.80,.02,30,5)
	# waiting bench and three people on it
	f.paint(Color(.30,.36,.38),.5,.2)
	f.box(Vector3(-4.6,.45,-2.2),Vector3(.6,.08,3.4))
	for z in [-3.6,-.8]: f.box(Vector3(-4.6,.24,z),Vector3(.5,.4,.08))
	Crowd.still(f,Vector3(-4.6,.02,-3.1),-PI*.5,0,Color(.32,.36,.46),1)
	Crowd.still(f,Vector3(-4.6,.02,-1.5),-PI*.5,1,Color(.40,.30,.24),1)
	Crowd.still(f,Vector3(.3,.08,-4.9),PI,0,Color(.80,.86,.86))
	Crowd.still(f,Vector3(.9,.08,-2.6),0.,2,Color(.34,.26,.44))
	# glass front in five bays, door open
	for i in 6:
		if i==3: continue
		f.paint(Color(.50,.54,.55),.3,.8)
		f.box(Vector3(-w*.5+.3+i*2.28,h*.5-.7,-.1),Vector3(.09,h-1.4,.12))
	f.paint(COOL,.3,0.,2.2,Forge.LAMP)
	for z in [-2.5,-5.5]: f.box(Vector3(0,h-.05,z),Vector3(w-2.,.06,.16))
	fascia(f,w,h,Color(.84,.87,.86),CLINIC,3.4,1.1)
	# the cross on its pole
	f.paint(STEEL,.4,.7)
	f.rod(Vector3(w*.5-.8,h,.3),Vector3(w*.5-.8,h+3.6,.3),.07,.07,8)
	f.paint(Color(.14,1.,.72),.3,0.,2.6,Forge.PULSE)
	for e in [Vector3(.62,1.9,.18),Vector3(1.9,.62,.18)]: f.box(Vector3(w*.5-.8,h+4.6,.3),e)
	# roof garden for the long-term patients
	f.paint(Color(.60,.63,.62),.5,.2)
	f.box(Vector3(0,h+.75,-.3),Vector3(w,.75,.4))
	for i in 9:
		f.paint(Color(.12,.27,.12)*(1.+.2*(i%3)),.85)
		f.ball(Vector3(-5.2+i*1.3,h+1.3,-.5-(i%2)*.4),Vector3(.62,.55+.18*(i%3),.55),9,6)
	storeys(f,w-2.,d-2.4,h+.4,1,Color(.72,.76,.76),23,2)
	roof(f,w-2.,d-2.4,h+3.5,5)
	return [f.mesh(),[[Vector3(-3,3.6,-2.6),9.,COOL,2.],[Vector3(3,3.6,-2.6),9.,COOL,2.],[Vector3(-3,3.6,-6.),9.,COOL,2.],[Vector3(3,3.6,-6.),9.,COOL,2.],[Vector3(5.,h+4.4,1.4),5.,Color(.2,1.,.75),.9]],Vector3(w,h,d),Color(.60,.92,1.),[]]

## Stack Hotel: forty drawers, each with a mattress in it.
static func stack() -> Array:
	var f := Forge.new()
	var w := 14.4
	var d := 8.
	var rng := RandomNumberGenerator.new()
	rng.seed = 61
	f.paint(Color(.17,.17,.18),.5,.4)
	f.box(Vector3(0,9.2,-d*.5-.8),Vector3(w,18.8,d-1.6))
	f.paint(Color(.20,.19,.17),.5,.2)
	f.box(Vector3(0,-.12,-d*.5),Vector3(w,.4,d))
	for lev in 6:
		for i in 6:
			var c := Vector3(-5.9+i*2.36,3.5+lev*2.42,-1.)
			var yellow := (lev*6+i)%7==3
			f.paint(Color(.85,.68,.14) if yellow else Color(.70,.69,.66),.42,.1)
			for e in [[Vector3(0,1.06,0),Vector3(2.16,.16,1.9)],[Vector3(0,-1.06,0),Vector3(2.16,.16,1.9)],[Vector3(1.0,0,0),Vector3(.16,2.,1.9)],[Vector3(-1.0,0,0),Vector3(.16,2.,1.9)]]: f.box(c+e[0],e[1])
			var open := rng.randf()
			if open<.42:
				# somebody is home
				var lamp := [WARM,Color(.55,.72,1.),Color(1.,.5,.6)][rng.randi()%3] as Color
				f.paint(lamp*.55,.6,0.,.55,Forge.LAMP)
				f.panel(c+Vector3(0,0,-.8),Vector2(1.84,1.96))
				f.paint(Color(.62,.60,.56),.8)
				f.box(c+Vector3(0,-.74,-.1),Vector3(1.8,.30,1.5))
				f.paint(Color.from_hsv(rng.randf(),.5,.5),.85)
				f.box(c+Vector3(.15,-.55,.05),Vector3(1.4,.14,1.2))
				f.paint(lamp,.3,0.,3.,Forge.LAMP)
				f.box(c+Vector3(0,.92,.2),Vector3(1.2,.05,.1))
				if open<.22: Crowd.still(f,c+Vector3(-.3,-1.02,.35),PI,rng.randi()%3,Color.from_hsv(rng.randf(),.35,.45),1)
			else:
				# shutter down, with a little light saying whether it is taken
				f.paint(Color(.30,.31,.33),.45,.4)
				f.box(c+Vector3(0,0,.62),Vector3(1.86,1.98,.06))
				f.paint(Color(.22,.23,.25),.5,.4)
				for s in 6: f.box(c+Vector3(0,-.8+s*.32,.66),Vector3(1.84,.03,.03))
				f.paint(Color(1.,.24,.12) if open<.8 else Color(.2,1.,.45),.3,0.,5.,Forge.LAMP)
				f.box(c+Vector3(.72,.78,.67),Vector3(.12,.12,.03))
		# walkway and rail on every level
		var y := 2.36+lev*2.42
		if lev>0:
			f.paint(STEEL,.5,.55)
			f.box(Vector3(0,y,.55),Vector3(w,.08,1.1))
			f.paint(Color(.85,.68,.14),.5,.3)
			for q in [.5,1.]: f.rod(Vector3(-w*.5,y+q,1.06),Vector3(w*.5,y+q,1.06),.022,.022,5,false)
			for i in 9: f.rod(Vector3(-w*.5+i*w/8.,y,1.06),Vector3(-w*.5+i*w/8.,y+1.,1.06),.022,.022,5,false)
	f.paint(Color(.85,.68,.14),.5,.3)
	for lev in 5:
		var x0 := -w*.5-.2
		f.truss(Vector3(x0-.7,2.4+lev*2.42,.55),Vector3(x0-.7,4.82+lev*2.42,-1.4 if lev%2==0 else 2.),.9,.14,.03,7,Vector3(0,0,1))
	# lobby
	f.paint(Color(.92,.74,.16),.45,.1)
	f.box(Vector3(0,2.2,-.05),Vector3(w,.36,.5))
	f.paint(Color(.13,.13,.12),.4,.2)
	f.box(Vector3(-2.4,.6,-1.4),Vector3(3.4,1.2,.7))
	f.paint(Color(1.,.82,.3),.3,0.,1.6,Forge.SCREEN)
	f.panel(Vector3(-2.4,1.5,-1.55),Vector2(1.1,.5))
	f.paint(WHITE_,.3,0.,1.5,Forge.GOODS)
	f.panel(Vector3(3.6,1.1,-2.3),Vector2(5.4,1.9))
	Crowd.still(f,Vector3(-2.4,.08,-2.1),PI,1,Color(.72,.58,.16))
	Crowd.still(f,Vector3(-1.9,.08,-.5),.2,0,Color(.26,.28,.36))
	f.paint(WARM,.3,0.,2.6,Forge.LAMP)
	f.box(Vector3(0,2.0,-1.),Vector3(w-1.5,.06,.14))
	sign_(f,STACK,Vector3(-3.7,21.1,-.6),Vector2(6.6,3.3),Basis.IDENTITY,1.0)
	blade_sign(f,STACK,Vector3(w*.5+.1,6.4,1.9),Vector2(2.2,1.1),1.)
	roof(f,w,d-1.6,18.5,8)
	flank(f,w,d-.0,18.4,5,STACK)
	return [f.mesh(),[[Vector3(-3.5,2.,.4),8.,WARM,2.],[Vector3(3.5,2.,.4),8.,WARM,2.],[Vector3(-4,10,3.4),12.,Color(1.,.80,.45),.9],[Vector3(4,13,3.4),12.,Color(1.,.80,.45),.9]],Vector3(w,18.,d),Color(1.,.80,.42),[]]

## Parts & Spares. If it flew once, a piece of it is in here.
static func parts() -> Array:
	var f := Forge.new()
	var w := 15.
	var d := 11.
	var h := 5.2
	shell(f,w,d,h,Color(.27,.28,.29),Color(.17,.17,.17))
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for lev in 4:
		f.paint(STEEL,.5,.6)
		f.box(Vector3(-2.2,.4+lev*1.15,-d+1.),Vector3(9.6,.07,1.1))
		f.box(Vector3(-w*.5+1.,.4+lev*1.15,-5.2),Vector3(1.1,.07,7.))
		for i in 11:
			f.paint([Color(.52,.24,.10),Color(.18,.30,.38),Color(.50,.50,.48),Color(.36,.36,.20),Color(.24,.25,.27)][rng.randi()%5],.6,.3)
			var s := Vector3(rng.randf_range(.3,.75),rng.randf_range(.25,.8),rng.randf_range(.4,.9))
			if rng.randf()<.3: f.rod(Vector3(-6.5+i*.86-.3,.44+lev*1.15+s.x*.5,-d+1.),Vector3(-6.5+i*.86+.3,.44+lev*1.15+s.x*.5,-d+1.),s.x*.5,s.x*.5,12)
			else: f.box(Vector3(-6.5+i*.86,.44+lev*1.15+s.y*.5,-d+1.),s)
			if i<8: f.box(Vector3(-w*.5+1.,.44+lev*1.15+s.z*.4,-8.2+i*.85),Vector3(s.z,s.z*.8,s.x))
	# an engine on a stand, half stripped, and the arm that is doing it
	f.paint(Color(.62,.63,.64),.3,.7)
	f.turned(Vector3(1.4,1.55,-4.2),[Vector2(.5,-1.9),Vector2(.95,-1.3),Vector2(1.05,.2),Vector2(.8,.9),Vector2(.6,1.2)],22,Basis(Vector3(0,0,1),PI*.5))
	f.paint(Color(.45,.26,.16),.4,.8)
	f.turned(Vector3(1.4,1.55,-4.2),[Vector2(.42,-2.9),Vector2(.8,-2.75),Vector2(.5,-1.9)],22,Basis(Vector3(0,0,1),PI*.5))
	for i in 7:
		var a := TAU*i/7.
		f.pipe([Vector3(-.2,1.55+cos(a)*.7,-4.2+sin(a)*.7),Vector3(1.,1.55+cos(a)*1.12,-4.2+sin(a)*1.12),Vector3(2.6,1.55+cos(a)*1.05,-4.2+sin(a)*1.05)],.05,6)
	f.paint(Color(.72,.40,.08),.5,.3)
	for x in [0.,2.6]:
		f.box(Vector3(x,.35,-4.2),Vector3(.2,.7,1.8))
	f.box(Vector3(5.2,.4,-4.6),Vector3(1.2,.8,1.2))
	f.pipe([Vector3(5.2,.8,-4.6),Vector3(5.4,2.7,-4.5),Vector3(3.7,3.4,-4.3),Vector3(3.,2.7,-4.2)],.17,9)
	f.paint(Color(.7,.85,1.),.3,0.,12.,Forge.WELD)
	f.ball(Vector3(2.95,2.6,-4.2),Vector3.ONE*.11,8,5)
	# hoist on a beam that runs out over the walk
	f.paint(Color(.80,.52,.10),.5,.3)
	f.box(Vector3(6.4,h-.45,-2.2),Vector3(.22,.34,8.))
	f.box(Vector3(6.4,h-.75,.6),Vector3(.5,.3,.6))
	f.paint(DARK,.5,.6)
	f.rod(Vector3(6.4,h-.9,.6),Vector3(6.4,2.5,.6),.02,.02,5,false)
	f.paint(Color(.55,.56,.57),.35,.6)
	f.turned(Vector3(6.4,1.5,.6),[Vector2(.1,0),Vector2(.42,.2),Vector2(.42,.8),Vector2(.1,1.)],14)
	Crowd.still(f,Vector3(3.9,.08,-2.9),2.7,3,Color(.75,.40,.10),2)
	Crowd.still(f,Vector3(-2.4,.08,.7),PI*.5,1,Color(.34,.30,.24))
	f.paint(WHITE_,.3,0.,3.,Forge.LAMP)
	for x in [-4.,0.,4.]: f.box(Vector3(x,h-.06,-3.8),Vector3(.18,.06,3.6))
	# shutter rolled up, hazard sill
	f.paint(Color(.45,.46,.47),.4,.6)
	f.rod(Vector3(-w*.5+.4,h-1.55,-.3),Vector3(w*.5-.4,h-1.55,-.3),.28,.28,14)
	fascia(f,w,h+.2,Color(.16,.17,.18),PARTS,4.2,1.4)
	roof(f,w,d,h+.5,14,OUTBOUND)
	flank(f,w,d,h,4,PARTS)
	return [f.mesh(),[[Vector3(-4,4.4,-3.4),10.,WHITE_,2.2],[Vector3(0,4.4,-3.4),10.,WHITE_,2.2],[Vector3(4,4.4,-3.4),10.,WHITE_,2.2],[Vector3(0,4.2,-8.),9.,WARM,1.6]],Vector3(w,h,d),Color(1.,.82,.62),[]]

## Seed Bank: a glasshouse with a till in it.
static func seeds() -> Array:
	var f := Forge.new()
	var w := 11.
	var d := 9.
	var h := 3.6
	f.paint(Color(.26,.22,.17),.6)
	f.box(Vector3(0,-.12,-d*.5),Vector3(w,.4,d))
	var ribs := Color(.55,.58,.52)
	for i in 6:
		var z := -.2-i*(d-.4)/5.
		f.paint(ribs,.4,.5)
		var last := Vector3(-w*.5,0,z)
		for k in range(1,11):
			var a := PI*k/10.
			var p := Vector3(-cos(a)*w*.5,1.9+sin(a)*3.1,z)
			if k==1:
				f.rod(last,Vector3(-w*.5,1.9,z),.07,.07,6)
				last = Vector3(-w*.5,1.9,z)
			f.rod(last,p,.06,.06,6)
			last = p
		f.rod(last,Vector3(w*.5,0,z),.07,.07,6)
	for k in [1,3,5,7,9]:
		var a: float = PI*k/10.
		f.rod(Vector3(-cos(a)*w*.5,1.9+sin(a)*3.1,-.2),Vector3(-cos(a)*w*.5,1.9+sin(a)*3.1,-d+.2),.04,.04,5,false)
	f.paint(Color(.20,.17,.12),.7)
	f.box(Vector3(0,.55,-d+.2),Vector3(w,1.1,.16))
	for s in [-1.,1.]: f.box(Vector3(s*(w*.5-.1),.55,-d*.5),Vector3(.16,1.1,d))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	# benches of starts, taller growth at the back, vines on the ribs
	for row in 3:
		for s in [-1.,1.]:
			f.paint(Color(.40,.28,.17),.6)
			f.box(Vector3(s*3.2,.78,-1.9-row*2.4),Vector3(3.6,.08,1.1))
			for x in [-1.6,1.6]: f.box(Vector3(s*3.2+x,.4,-1.9-row*2.4),Vector3(.08,.76,1.))
			for i in 9:
				var q := Vector3(s*3.2-1.6+i*.4,.82,-1.9-row*2.4+rng.randf_range(-.3,.3))
				f.paint(Color(.45,.24,.15),.8)
				f.rod(q,q+Vector3(0,.16,0),.07,.09,8)
				f.paint(Color.from_hsv(rng.randf_range(.22,.38),.62,rng.randf_range(.28,.50)),.75)
				for m in 3: f.ball(q+Vector3(rng.randf_range(-.09,.09),.26+m*.09,rng.randf_range(-.09,.09)),Vector3(.11,.10,.11)*rng.randf_range(.7,1.3),7,5)
				if rng.randf()<.35:
					f.paint(Color.from_hsv([.0,.14,.80,.92][rng.randi()%4],.65,.85),.6)
					f.ball(q+Vector3(0,.50,0),Vector3.ONE*.055,6,4)
	for i in 14:
		var x := rng.randf_range(-4.8,4.8)
		f.paint(Color.from_hsv(rng.randf_range(.26,.40),.60,rng.randf_range(.20,.36)),.8,0.,0.,Forge.SWAY)
		for m in 4: f.ball(Vector3(x+rng.randf_range(-.3,.3),1.2+m*.55,-d+1.+rng.randf_range(-.4,.4)),Vector3(.42,.30,.38)*rng.randf_range(.7,1.2),8,5)
	for i in 10:
		var a := PI*(.15+.07*i)
		f.paint(Color(.16,.32,.14),.8,0.,0.,Forge.SWAY)
		for m in 3: f.ball(Vector3(-cos(a)*w*.47,1.8+sin(a)*2.9-m*.28,-1.-(i%5)*1.7),Vector3(.20,.24,.20),7,5)
	f.paint(Color(1.,.34,.74),.3,0.,2.4,Forge.LAMP)
	for s in [-1.,1.]: f.box(Vector3(s*3.2,3.1,-4.3),Vector3(.14,.06,6.4))
	f.paint(Color(.42,.29,.17),.5)
	f.box(Vector3(0,.55,-6.6),Vector3(1.8,1.1,.7))
	Crowd.still(f,Vector3(0,.08,-7.3),PI,0,Color(.30,.42,.26))
	Crowd.still(f,Vector3(.8,.08,-2.6),-PI*.5,1,Color(.50,.34,.22),2)
	sign_(f,SEEDS,Vector3(0,4.15,.05),Vector2(3.8,1.9),Basis.IDENTITY,1.2)
	f.paint(ribs,.4,.5)
	for x in [-1.8,1.8]: f.rod(Vector3(x,3.1,-.2),Vector3(x,4.,-.05),.04,.04,5)
	return [f.mesh(),[[Vector3(-3.2,3.,-2.4),8.,Color(1.,.42,.78),1.7],[Vector3(3.2,3.,-2.4),8.,Color(1.,.42,.78),1.7],[Vector3(-3.2,3.,-6.2),8.,Color(1.,.42,.78),1.7],[Vector3(3.2,3.,-6.2),8.,Color(1.,.42,.78),1.7],[Vector3(0,2.6,-4.5),9.,WARM,1.8]],Vector3(w,5.,d),Color(1.,.55,.80),[]]

## Wash 24. Eight drums that never stop.
static func wash() -> Array:
	var f := Forge.new()
	var w := 10.
	var d := 8.
	var h := 3.9
	shell(f,w,d,h,Color(.20,.34,.52),Color(.55,.57,.60))
	for lev in 2:
		for i in 5:
			var c := Vector3(-3.4+i*1.5,.75+lev*1.35,-d+.95)
			f.paint(Color(.84,.86,.88),.3,.1)
			f.box(c,Vector3(1.34,1.28,1.2))
			f.paint(Color(.55,.57,.60),.2,.9)
			f.ring(c+Vector3(0,-.04,.62),Vector3(0,0,1),.42,.05,22,6)
			f.paint(Color(.10,.16,.24),.1,.1)
			f.rod(c+Vector3(0,-.04,.60),c+Vector3(0,-.04,.61),.40,.40,18)
			f.pivot = Vector2(c.x,c.y-.04)
			for m in 5:
				f.paint(Color.from_hsv(fposmod(i*.23+m*.19+lev*.4,1.),.45,.62),.8,0.,3.2,Forge.SPIN_Z)
				var a := TAU*m/5.+i
				f.ball(c+Vector3(cos(a)*.20,-.04+sin(a)*.20,.625),Vector3(.17,.13,.02),8,5)
			f.pivot = Vector2.INF
			f.paint(Color(.3,.9,1.),.3,0.,2.4,Forge.LAMP)
			f.box(c+Vector3(.42,.50,.61),Vector3(.30,.06,.02))
	f.paint(Color(.60,.44,.28),.45)
	f.box(Vector3(.6,.46,-3.),Vector3(5.6,.08,.55))
	for x in [-1.8,3.]: f.box(Vector3(x,.24,-3.),Vector3(.08,.44,.5))
	Crowd.still(f,Vector3(-.6,.02,-3.),PI,2,Color(.44,.24,.30),1)
	Crowd.still(f,Vector3(2.2,.02,-3.),PI,1,Color(.26,.34,.30),1)
	Crowd.still(f,Vector3(-3.4,.08,-5.4),0.,0,Color(.44,.40,.30),2)
	f.paint(COOL,.3,0.,2.4,Forge.LAMP)
	for x in [-2.4,2.4]: f.box(Vector3(x,h-.05,-4.),Vector3(.16,.06,5.6))
	fascia(f,w,h,Color(.10,.26,.58),WASH,3.2,1.2)
	storeys(f,w,d,h+.3,3,Color(.30,.36,.40),41)
	roof(f,w,d,h+9.5,17)
	flank(f,w,d,h,7)
	blade_sign(f,WASH,Vector3(-w*.5+.4,h+1.9,1.6),Vector2(2.2,1.1),1.2)
	return [f.mesh(),[[Vector3(-2.4,3.4,-2.8),8.,COOL,2.],[Vector3(2.4,3.4,-2.8),8.,COOL,2.],[Vector3(-2.4,3.4,-6.),8.,COOL,2.],[Vector3(2.4,3.4,-6.),8.,COOL,2.]],Vector3(w,h,d),Color(.55,.80,1.),[Vector3(3.,h+10.,-5.)]]

## Velvet Orbit: a black box with a queue.
static func velvet() -> Array:
	var f := Forge.new()
	var w := 14.
	var d := 11.
	var h := 9.
	f.paint(Color(.055,.045,.065),.35,.3)
	f.box(Vector3(0,h*.5,-d*.5),Vector3(w,h,d))
	for i in 15: f.box(Vector3(-w*.5+.5+i*.93,h*.5+1.6,.10),Vector3(.30,h-3.4,.24))
	f.paint(Color(.02,.018,.026),.2,.2)
	f.box(Vector3(0,1.55,.02),Vector3(3.6,3.1,.10))
	f.paint(Color(1.,.14,.50),.3,0.,3.6,Forge.LAMP)
	for r in 3:
		var g := .9+r*.55
		f.box(Vector3(-1.8-r*.5,1.75+r*.25,.18+r*.05),Vector3(.05,3.5+r*.5,.05))
		f.box(Vector3(1.8+r*.5,1.75+r*.25,.18+r*.05),Vector3(.05,3.5+r*.5,.05))
		f.box(Vector3(0,3.5+r*.5,.18+r*.05),Vector3(3.6+r*1.,.05,.05))
	f.paint(Color(.30,.10,.42),.4,0.,1.5,Forge.PULSE)
	f.panel(Vector3(0,1.5,.08),Vector2(1.9,2.9))
	sign_(f,VELVET,Vector3(0,6.7,.42),Vector2(8.,4.),Basis.IDENTITY,2.)
	# rope, queue, and two people paid not to smile
	f.paint(Color(.70,.55,.24),.25,.9)
	for i in 5: f.rod(Vector3(2.6+i*1.1,0,1.6),Vector3(2.6+i*1.1,1.,1.6),.03,.03,8)
	f.paint(Color(.45,.05,.16),.7)
	for i in 4: f.pipe([Vector3(2.6+i*1.1,.92,1.6),Vector3(3.15+i*1.1,.72,1.6),Vector3(3.7+i*1.1,.92,1.6)],.025,6)
	for i in 6: Crowd.still(f,Vector3(2.9+i*.78,.0,.85+.12*sin(i*2.)),PI*.5+.3*sin(i*3.),i%3,Color.from_hsv(fposmod(.85+i*.13,1.),.45,.32))
	for s in [-1.,1.]: Crowd.still(f,Vector3(s*2.5,0,.7),PI,1,Color(.05,.05,.06))
	roof(f,w,d,h,21)
	flank(f,w,d,h,3,COLA)
	return [f.mesh(),[[Vector3(0,2.6,1.7),8.,Color(1.,.22,.58),2.6],[Vector3(4.6,3.,2.2),7.,Color(1.,.35,.62),1.4],[Vector3(0,7.,3.6),9.,Color(1.,.40,.75),1.1]],Vector3(w,h,d),Color(1.,.25,.60),[]]

## Kiln House: fourteen floors on a plot the size of a tram. Every one of them was added by somebody else.
static func tower() -> Array:
	var f := Forge.new()
	var w := 12.
	var d := 10.
	var h := 4.2
	shell(f,w,d,h,Color(.20,.22,.25),Color(.20,.19,.18))
	# a bar at the bottom that sells air
	f.paint(Color(.06,.20,.24),.3,.2)
	f.box(Vector3(1.,.55,-3.6),Vector3(7.,1.1,.7))
	f.paint(Color(.50,.90,1.),.2,0.,1.,Forge.LAMP)
	f.box(Vector3(1.,1.13,-3.5),Vector3(7.2,.05,.9))
	for i in 7:
		f.paint(Color(.35,.85,1.),.1,0.,1.2,Forge.PULSE)
		f.rod(Vector3(-1.8+i*.95,1.5,-d+.8),Vector3(-1.8+i*.95,3.1,-d+.8),.24,.24,14)
		f.paint(STEEL,.3,.8)
		for y in [1.46,3.1]: f.rod(Vector3(-1.8+i*.95,y,-d+.8),Vector3(-1.8+i*.95,y+.1,-d+.8),.28,.28,14)
	for i in 4: stool(f,Vector3(-1.4+i*1.6,.08,-2.5),Color(.10,.30,.36))
	Crowd.still(f,Vector3(.2,.20,-2.5),0.,2,Color(.32,.30,.44),1)
	Crowd.still(f,Vector3(3.4,.20,-2.5),0.,0,Color(.40,.28,.22),1)
	Crowd.still(f,Vector3(1.4,.08,-4.6),PI,1,Color(.10,.34,.40))
	fascia(f,w,h,Color(.07,.16,.20),OXYGEN,3.8,1.3)
	storeys(f,w,d,h+.3,5,Color(.34,.30,.27),71)
	storeys(f,w-1.2,d-1.,h+15.55,5,Color(.19,.27,.29),72,2)
	storeys(f,w-2.6,d-2.,h+30.8,4,Color(.44,.42,.38),73)
	# one lift for all of them, on the outside, where there was room
	f.paint(STEEL,.45,.55)
	for q in [[-.9,-.8],[.9,-.8],[-.9,.8],[.9,.8]]: f.rod(Vector3(w*.5+1.1+q[0],0,-4.+q[1]),Vector3(w*.5+1.1+q[0],h+44.,-4.+q[1]),.08,.08,6)
	for i in 15: f.box(Vector3(w*.5+1.1,1.+i*3.2,-4.),Vector3(2.,.10,1.8))
	f.pivot = Vector2(39.,58)
	f.paint(Color(1.,.80,.50),.3,0.,1.6,Forge.SLIDE_Y)
	f.box(Vector3(w*.5+1.1,1.5,-4.),Vector3(1.5,2.2,1.3))
	f.paint(DARK,.4,.5,0.,Forge.SLIDE_Y)
	for y in [.35,2.65]: f.box(Vector3(w*.5+1.1,y,-4.),Vector3(1.7,.14,1.5))
	f.pivot = Vector2.INF
	# signs all the way up
	blade_sign(f,OXYGEN,Vector3(-w*.5+.3,h+3.,1.8),Vector2(2.6,1.3),1.4)
	blade_sign(f,COLA,Vector3(-w*.5+.3,h+8.,2.2),Vector2(3.4,1.7),1.4)
	blade_sign(f,RACER,Vector3(w*.5-1.,h+13.,2.4),Vector2(3.8,1.9),1.5)
	sign_(f,VELVET,Vector3(0,h+24.,.8),Vector2(8.4,4.2),Basis.IDENTITY,1.6)
	roof(f,w-2.6,d-2.,h+43.1,33,OUTBOUND)
	f.paint(STEEL,.5,.6)
	f.truss(Vector3(2.,h+43.,-6.),Vector3(2.,h+58.,-6.),1.,1.,.06,16,Vector3(0,0,1))
	f.paint(Color(1.,.14,.08),.3,0.,12.,Forge.BLINK)
	f.ball(Vector3(2.,h+58.4,-6.),Vector3.ONE*.28,8,5)
	return [f.mesh(),[[Vector3(-2,3.6,-2.8),8.,Color(.45,.90,1.),2.],[Vector3(3,3.6,-2.8),8.,Color(.45,.90,1.),2.],[Vector3(0,h+9.,7.),17.,Color(1.,.55,.4),1.3],[Vector3(0,h+22.,8.),19.,Color(1.,.35,.7),1.3],[Vector3(0,h+38.,8.),18.,Color(.6,.75,1.),1.2],[Vector3(w*.5+4.,h+20.,-4.),22.,WARM,1.]],
		Vector3(w,h+20.,d),Color(.45,.88,1.),[Vector3(-2.,h+44.,-6.)]]

## Four stalls under one frame: fish, fruit, cloth and other people's belongings.
static func stalls() -> Array:
	var f := Forge.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var cloth := [Color(.16,.42,.54),Color(.70,.34,.10),Color(.46,.12,.28),Color(.44,.38,.25)]
	for k in 4:
		var x := -6.6+k*4.4
		f.paint(STEEL,.5,.5)
		for p in [[-2.,0.],[2.,0.],[-2.,-2.6],[2.,-2.6]]: f.rod(Vector3(x+p[0],0,p[1]),Vector3(x+p[0],2.9 if p[1]<0. else 2.55,p[1]),.04,.04,6)
		# awning in strips, sagging a little where the water sits
		for i in 8:
			f.paint(cloth[k] if i%2==0 else Color(.66,.62,.54),.8)
			f.box(Vector3(x-1.92+i*.55,2.72-.05*sin(PI*i/7.),-1.1),Vector3(.55,.03,3.6),Basis(Vector3.RIGHT,.12))
			f.paint((cloth[k] if i%2==0 else Color(.66,.62,.54))*.9,.8,0.,0.,Forge.SWAY)
			f.box(Vector3(x-1.92+i*.55,2.36,.69),Vector3(.53,.28,.02))
		f.paint(Color(.38,.26,.16),.6)
		f.box(Vector3(x,.45,-.5),Vector3(3.8,.9,1.2))
		f.box(Vector3(x,1.2,-2.4),Vector3(3.8,.06,.5))
		lantern(f,Vector3(x-1.1,2.1,-.3),.15,Color(1.,.74,.42),1.9)
		lantern(f,Vector3(x+1.1,2.1,-.3),.15,Color(1.,.74,.42),1.9)
		sign_(f,FISH+k,Vector3(x,3.45,.2),Vector2(2.4,1.2),Basis(Vector3.RIGHT,-.06),1.15)
		f.paint(STEEL,.5,.5)
		for s in [-1.,1.]: f.rod(Vector3(x+s*1.,2.6,.0),Vector3(x+s*1.,3.1,.1),.03,.03,5)
		match k:
			0:
				f.paint(Color(.30,.72,.86),.08,0.,.8,Forge.LAMP)
				f.box(Vector3(x-1.,1.35,-.6),Vector3(1.5,.8,.8))
				for i in 6:
					f.paint(Color(.75,.40,.25),.3)
					f.ball(Vector3(x-1.6+i*.24,1.15+.09*(i%4),-.19),Vector3(.14,.05,.02),8,5)
				f.paint(Color(.80,.84,.88),.35)
				f.box(Vector3(x+1.,.95,-.5),Vector3(1.6,.08,1.),Basis(Vector3.RIGHT,.12))
				for i in 9:
					f.paint(Color(.52,.58,.64) if i%3 else Color(.72,.38,.30),.2,.5)
					f.ball(Vector3(x+.36+(i%5)*.31,1.04,-.75+(i/5)*.45),Vector3(.10,.045,.26),9,5,Basis(Vector3.UP,.3))
			1:
				for i in 4:
					f.paint(Color(.45,.31,.18),.7)
					var c := Vector3(x-1.4+i*.94,1.,-.45)
					f.box(c,Vector3(.86,.18,1.),Basis(Vector3.RIGHT,.25))
					f.paint([Color(.86,.42,.06),Color(.72,.12,.08),Color(.44,.60,.12),Color(.80,.66,.12)][i],.45)
					for m in 20: f.ball(c+Basis(Vector3.RIGHT,.25)*Vector3(-.34+(m%5)*.17,.13+.05*(m%2),-.38+(m/5)*.25),Vector3.ONE*.085,7,5)
			2:
				for i in 11:
					f.paint(Color.from_hsv(fposmod(i*.17,1.),.55,.52),.85)
					f.rod(Vector3(x-1.75+i*.35,.95,-.9),Vector3(x-1.75+i*.35,.95,-.05),.13,.13,10)
				for i in 7:
					f.paint(Color.from_hsv(fposmod(i*.31+.1,1.),.50,.50),.85,0.,0.,Forge.SWAY)
					f.box(Vector3(x-1.7+i*.56,1.95,-2.3),Vector3(.50,1.3,.02))
			_:
				for i in 12:
					f.paint([Color(.5,.5,.5),Color(.44,.24,.12),Color(.20,.28,.34),Color(.62,.50,.22)][rng.randi()%4],.45,.5)
					var q := Vector3(x-1.7+(i%6)*.66,.95,-.8+(i/6)*.6)
					if i%3==0: f.rod(q,q+Vector3(0,.3,0),.14,.10,10)
					else: f.box(q+Vector3(0,.12,0),Vector3(.36,.24,.28),Basis(Vector3.UP,i))
				f.paint(Color(.35,1.,.6),.4,0.,1.5,Forge.SCREEN)
				f.panel(Vector3(x+1.1,1.45,-2.2),Vector2(.8,.5))
		Crowd.still(f,Vector3(x+.4,0,-1.7),PI,k,cloth[(k+1)%4]*1.1,2 if k%2==0 else 0)
		if k!=2: Crowd.still(f,Vector3(x-.5+k*.3,0,.95),.2,(k+1)%3,Color.from_hsv(fposmod(k*.37+.55,1.),.35,.40),2)
	f.paint(Color(1.,.80,.5),.3,0.,3.,Forge.LAMP)
	for i in 28: f.ball(Vector3(-8.7+i*.644,2.92+.10*cos(i*1.43),.86),Vector3.ONE*.035,6,4)
	return [f.mesh(),[[Vector3(-6.6,2.2,-.2),5.5,WARM,2.6],[Vector3(-2.2,2.2,-.2),5.5,WARM,2.6],[Vector3(2.2,2.2,-.2),5.5,WARM,2.6],[Vector3(6.6,2.2,-.2),5.5,WARM,2.6]],Vector3(17.6,2.6,2.6),Color(1.,.72,.42),[]]

## Vending bank: hot one side, cold the other, somebody always stuck in front of it.
static func vending() -> Array:
	var f := Forge.new()
	var body := [Color(.66,.10,.08),Color(.08,.28,.58),Color(.80,.80,.78),Color(.10,.36,.30),Color(.86,.56,.08)]
	for i in 5:
		var x := -2.5+i*1.24
		f.paint(body[i],.35,.2)
		f.box(Vector3(x,1.02,-.42),Vector3(1.16,2.04,.82))
		f.paint(WHITE_ if i%2==0 else COOL,.2,0.,2.1,Forge.GOODS)
		f.panel(Vector3(x-.12,1.32,.0),Vector2(.80,1.16))
		f.paint(Color(.03,.03,.04),.3)
		f.box(Vector3(x,.35,.0),Vector3(.86,.24,.03))
		f.paint([Color(.3,1.,.6),Color(1.,.6,.2)][i%2],.4,0.,2.,Forge.SCREEN)
		f.panel(Vector3(x+.43,1.45,.005),Vector2(.17,.40))
	sign_(f,HOTCOLD,Vector3(-1.9,2.42,-.1),Vector2(1.5,.7),Basis.IDENTITY,1.5)
	sign_(f,COLA,Vector3(1.3,2.60,-.1),Vector2(2.2,1.1),Basis.IDENTITY,1.5)
	f.paint(STEEL,.5,.4)
	f.box(Vector3(0,2.10,-.42),Vector3(6.5,.10,1.1))
	f.rod(Vector3(3.6,0,-.4),Vector3(3.6,.95,-.4),.26,.30,12)
	Crowd.still(f,Vector3(-1.1,0,.85),0.,2,Color(.30,.28,.42),2)
	return [f.mesh(),[[Vector3(-1.6,1.4,1.3),4.5,WHITE_,1.5],[Vector3(1.6,1.4,1.3),4.5,WHITE_,1.5]],Vector3(6.6,2.2,1.),Color(.95,.92,1.),[]]

## A street column: maps and lost-property notices round a drum, and the weather on top.
static func column() -> Array:
	var f := Forge.new()
	f.paint(Color(.12,.15,.17),.45,.4)
	f.turned(Vector3.ZERO,[Vector2(.95,0),Vector2(.95,.35),Vector2(.80,.45),Vector2(.80,3.5),Vector2(1.05,3.62),Vector2(1.05,3.85),Vector2(.3,4.2),Vector2(0,4.2)],24)
	var cells := [MAP,LOST,CISTERN,OXYGEN,OUTBOUND,WET]
	for i in 6:
		var t := Basis(Vector3.UP,TAU*i/6.)
		f.paint(Color.WHITE,.3,0.,1.2,Forge.ART)
		f.panel(Vector3(0,1.35,0)+t*Vector3(0,0,.835),Vector2(.80,.40),t,cells[i],CELLS)
		f.panel(Vector3(0,2.5,0)+t*Vector3(0,0,.835),Vector2(.80,.40),t,[RINSE,TODAY,MAP,COLA,LOST,RINSE][i],CELLS)
	f.paint(Color(.35,.85,1.),.3,0.,3.,Forge.LAMP)
	f.ring(Vector3(0,3.58,0),Vector3.UP,.98,.025,28,5)
	for s in [0.,PI*.5]: sign_(f,RINSE,Vector3(0,5.1,0)+Basis(Vector3.UP,s)*Vector3(0,0,.5 if s==0. else .5),Vector2(2.2,1.1),Basis(Vector3.UP,s),1.8)
	f.paint(STEEL,.5,.5)
	f.rod(Vector3(0,4.,0),Vector3(0,5.6,0),.06,.06,8)
	return [f.mesh(),[[Vector3(0,3.4,1.4),4.,COOL,1.2],[Vector3(1.2,3.4,-.7),4.,COOL,1.2],[Vector3(-1.2,3.4,-.7),4.,COOL,1.2]],Vector3(1.9,4.,1.9),Color(.5,.85,1.),[]]

## A place to sit out of the rain: a tree in a tub, a bench round it, whoever is waiting for whoever.
static func bench() -> Array:
	var f := Forge.new()
	f.paint(Color(.30,.32,.34),.5,.2)
	f.turned(Vector3.ZERO,[Vector2(1.02,0),Vector2(1.12,.12),Vector2(1.12,.58),Vector2(1.02,.66),Vector2(.9,.60)],28)
	f.paint(Color(.14,.10,.07),.9)
	f.rod(Vector3(0,.4,0),Vector3(0,.60,0),1.,1.,20)
	f.paint(Color(.44,.29,.17),.45)
	for i in 28:
		var a := TAU*i/28.
		if i%14 in [6,7]: continue
		f.box(Vector3(cos(a)*1.42,.44,sin(a)*1.42),Vector3(.46,.07,.29),Basis(Vector3.UP,-a))
	f.paint(STEEL,.4,.6)
	for i in 6:
		var a := TAU*i/6.+.3
		f.pipe([Vector3(cos(a)*1.1,.25,sin(a)*1.1),Vector3(cos(a)*1.5,.25,sin(a)*1.5),Vector3(cos(a)*1.5,.40,sin(a)*1.5)],.03,6)
	f.paint(Color(1.,.74,.42),.3,0.,2.6,Forge.LAMP)
	f.ring(Vector3(0,.14,0),Vector3.UP,1.15,.018,36,5)
	# the tree itself is one of the terrace's small oranges: see _small()
	Crowd.still(f,Vector3(1.38,-.06,.15),-PI*.5,0,Color(.42,.24,.22),1)
	Crowd.still(f,Vector3(1.30,-.06,-.65),-PI*.5-.4,2,Color(.24,.36,.42),1)
	Crowd.still(f,Vector3(-1.2,-.06,.75),PI*.5+.5,1,Color(.36,.34,.28),1)
	return [f.mesh(),[[Vector3(1.6,1.,.6),3.6,WARM,1.2],[Vector3(-1.6,1.,.4),3.6,WARM,1.2],[Vector3(0,3.,1.4),4.5,Color(.6,.8,1.),1.1]],Vector3(3.,1.2,3.),WARM,[]]

## Hot things on a stick, from a cart that floats when the wheels are up.
static func cart_food() -> Array:
	var f := Forge.new()
	f.paint(Color(.62,.16,.10),.42,.2)
	f.box(Vector3(0,.75,0),Vector3(2.3,.75,1.1))
	f.paint(Color(.72,.68,.60),.5)
	f.box(Vector3(0,.76,.56),Vector3(2.1,.55,.03))
	f.paint(Color(.60,.61,.62),.25,.9)
	f.box(Vector3(0,1.15,0),Vector3(2.4,.06,1.2))
	f.paint(Color(1.,.34,.08),.5,0.,2.6,Forge.PULSE)
	f.box(Vector3(-.5,1.19,0),Vector3(1.1,.02,.7))
	for i in 9:
		f.paint(Color(.45,.22,.10),.4)
		f.rod(Vector3(-.95+i*.11,1.26,-.35),Vector3(-.95+i*.11,1.26,.30),.035,.035,6)
	for p in [[-1.05,-.5],[1.05,-.5],[-1.05,.5],[1.05,.5]]:
		f.paint(STEEL,.4,.6)
		f.rod(Vector3(p[0],1.1,p[1]),Vector3(p[0],2.4,p[1]),.025,.025,6)
	for i in 6:
		f.paint(Color(.66,.62,.54) if i%2 else Color(.62,.16,.10),.8)
		f.box(Vector3(-1.05+i*.42,2.46,0),Vector3(.42,.04,1.5))
	lantern(f,Vector3(.8,2.1,.45),.14,Color(1.,.70,.36),1.9)
	lantern(f,Vector3(-.8,2.1,.45),.14,Color(1.,.70,.36),1.9)
	f.paint(Color(.05,.05,.06),.7)
	for s in [-1.,1.]: f.rod(Vector3(s*.95,.30,-.62),Vector3(s*.95,.30,.62),.30,.30,16)
	Crowd.still(f,Vector3(0,0,-1.0),PI,3,Color(.80,.76,.68),2)
	Crowd.still(f,Vector3(-.5,0,1.3),0.,2,Color(.28,.34,.46))
	Crowd.still(f,Vector3(.4,0,1.35),.3,1,Color(.46,.26,.30))
	return [f.mesh(),[[Vector3(0,2.,.3),4.5,WARM,2.6],[Vector3(-.5,1.5,.9),3.,Color(1.,.45,.15),1.2]],Vector3(2.5,2.4,1.4),Color(1.,.60,.30),[Vector3(-.4,1.3,0)]]

# ------------------------------------------------------------------ where everything stands
func _shops():
	for kind in PLAN:
		# Occupied shops now use a walk-in shell and moving leaves.
		if kind!="stalls":continue
		var got: Array = callv(kind,[])
		var at := []
		for i in PLAN[kind].size():
			var e: Array = PLAN[kind][i]
			var f := street(e[0],e[1],e[2])
			at.append(f)
			_solid(f,got[2])
			if i==0 or absf(e[0])<90.: _real_lamp(f*Vector3(0,2.6,2.6),got[3])
			for s in got[4]: steam.append([f*Transform3D(Basis.IDENTITY,s),1.])
		Forge.many(root,kind.capitalize(),got[0],art_mat(got[1]),at,[],620.)

func _solid(f: Transform3D, size: Vector3):
	arch.frame = f
	arch.block(Vector3(0,size.y*.5,-size.z*.5),size)
	arch.frame = Transform3D.IDENTITY

func _real_lamp(at: Vector3, tint: Color):
	# One real lamp per front, for the wet street and whoever walks past. They go out with distance.
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = tint
	l.light_energy = 2.2
	l.light_volumetric_fog_energy = .15
	l.omni_range = 12.
	l.omni_attenuation = 1.2
	l.light_specular = .12
	l.shadow_enabled = false
	l.light_cull_mask = RingCity.MASK
	l.distance_fade_enabled = true
	l.distance_fade_begin = 70.
	l.distance_fade_length = 25.
	root.add_child(l)

func _small():
	var spots := {"vending":[[8.6,379.5,-PI*.5],[-32.,412.,0.],[53.,414.,0.],[-96.,381.,BACK],[128.,410.,0.],[-160.,447.,BACK],[196.,381.,BACK]],
		"column":[[-9.5,381.,0.],[12.,477.,0.],[-70.,414.,0.],[90.,414.,0.],[-140.,381.,0.],[172.,410.,0.],[-250.,477.,0.]],
		"bench":[[-35.,352.,.4],[25.,364.,1.2],[-61.,357.,2.],[56.,349.,.2],[84.,378.,2.6],[-92.,352.,1.],[-128.,358.,.1],[122.,351.,2.2],[-24.,501.,.5],[22.,504.,1.8],[62.,499.,.9],[-70.,505.,2.4],[-112.,497.,.3],[108.,503.,1.4],[-170.,352.,.7],[178.,358.,2.],[32.,500.,.2],[-46.,474.,1.1],[84.,499.,2.7]],
		"cart_food":[[14.6,352.,-1.2],[-37.,377.,2.9],[68.,366.,3.3],[-88.,372.,2.8],[40.,484.,.3],[-12.,466.,.1],[150.,366.,3.]]}
	for kind in spots:
		var got: Array = callv(kind,[])
		var at := []
		for e in spots[kind]:
			if kind=="bench" and e[0]==25.:continue
			var f := street(e[0],e[1],e[2])
			at.append(f)
			for q in got[4]: steam.append([f*Transform3D(Basis.from_scale(Vector3.ONE*.6),q),.9])
			if kind in ["column","bench","cart_food"]:
				arch.frame = f
				arch.block(Vector3(0,got[2].y*.5,0),got[2])
				arch.frame = Transform3D.IDENTITY
			else: _solid(f,got[2])
		Forge.many(root,kind.capitalize(),got[0],art_mat(got[1]),at,[],260.)
		if kind!="bench": continue
		var tree: Array = Garden.tree(3,7)
		var stood := []
		for i in at.size(): stood.append(at[i]*Transform3D(Basis(Vector3.UP,i*1.9).scaled(Vector3.ONE*(1.02+.12*sin(i*2.))),Vector3(0,.55,0)))
		Forge.many(root,"BenchTrunks",tree[0],Mats.sm("relay_prop",{"wear":0.,"grime":.8,"air":1.}),stood,[],260.)
		Forge.many(root,"BenchLeaves",tree[1],Mats.sm("relay_leaf",{"fill":Color(.13,.12,.24)}),stood,[],260.)

# ------------------------------------------------------------------ the weather and where it comes from
## Cloudworks, Condenser 2. The deck's breath goes in at the top, the water it held comes down the outside.
func _cloudworks():
	var f := Forge.new()
	var pale := Color(.44,.50,.54)
	f.paint(Color(.20,.23,.25),.5,.3)
	f.turned(Vector3.ZERO,[Vector2(13.4,-.2),Vector2(13.4,.62),Vector2(12.9,.8),Vector2(12.3,.8),Vector2(12.1,.45)],48)
	f.paint(Color(.03,.09,.12),.06,.1)
	f.rod(Vector3(0,.30,0),Vector3(0,.46,0),12.2,12.2,48)
	f.paint(pale,.42,.35)
	f.turned(Vector3.ZERO,[Vector2(6.6,.4),Vector2(6.2,3.),Vector2(5.2,10.),Vector2(4.6,22.),Vector2(4.9,34.),Vector2(6.2,44.),Vector2(8.6,51.),Vector2(9.8,54.)],40)
	f.turned(Vector3.ZERO,[Vector2(9.8,58.),Vector2(10.6,59.),Vector2(10.4,72.),Vector2(8.6,84.),Vector2(7.6,92.),Vector2(8.2,97.),Vector2(8.,98.)],40)
	# the intake: a slot all round with louvres in it, and the fans behind
	f.paint(Color(.10,.12,.14),.5,.5)
	f.turned(Vector3.ZERO,[Vector2(7.6,54.),Vector2(7.6,58.)],32)
	for i in 36:
		var a := TAU*i/36.
		f.paint(Color(.34,.38,.41),.4,.6)
		f.box(Vector3(cos(a)*9.2,56.,sin(a)*9.2),Vector3(1.6,4.,.12),Basis(Vector3.UP,-a+.5))
	f.paint(Color(.40,.92,1.),.3,0.,3.,Forge.CHASE)
	f.ring(Vector3(0,53.8,0),Vector3.UP,9.95,.10,64,5)
	f.ring(Vector3(0,58.4,0),Vector3.UP,10.3,.10,64,5)
	# big fans on four faces, turning slowly
	for i in 4:
		var t := Basis(Vector3.UP,i*PI*.5)
		f.at = Transform3D(t,Vector3.ZERO)
		f.paint(Color(.22,.25,.28),.45,.5)
		f.turned(Vector3(0,66.,9.),[Vector2(3.5,0),Vector2(3.8,1.6),Vector2(3.6,2.1),Vector2(3.2,2.2)],30,Basis(Vector3.RIGHT,PI*.5))
	f.at = Transform3D.IDENTITY
	# cistern gauge up the front: lit as high as the water stands
	for i in 4:
		var t := Basis(Vector3.UP,PI*.25+i*PI*.5)
		f.paint(Color(.05,.07,.09),.4,.5)
		f.box(t*Vector3(0,24.,5.45),Vector3(1.5,27.,.5),t)
		f.paint(Color(.20,.80,1.),.3,0.,1.7,Forge.LAMP)
		f.box(t*Vector3(0,21.,5.72),Vector3(.9,19.,.1),t)
		f.paint(Color(.55,.95,1.),.3,0.,4.,Forge.LAMP)
		f.box(t*Vector3(0,30.6,5.74),Vector3(1.1,.18,.12),t)
	# ribs, a service stair and platforms, so you can see how big it is
	f.paint(Color(.30,.34,.37),.45,.5)
	for i in 12:
		var a := TAU*i/12.
		var d := Vector3(cos(a),0,sin(a))
		f.pipe([d*6.9+Vector3(0,.5,0),d*5.6+Vector3(0,10,0),d*4.95+Vector3(0,22,0),d*5.25+Vector3(0,34,0),d*6.6+Vector3(0,44,0),d*10.1+Vector3(0,54,0)],.16,6)
	for y in [10.5,34.5,60.,85.]:
		var r: float = {10.5:6.6,34.5:6.4,60.:12.,85.:10.}[y]
		f.paint(Color(.24,.26,.28),.5,.5)
		f.ring(Vector3(0,y,0),Vector3.UP,r,.5,40,6)
		f.paint(Color(.78,.48,.10),.5,.3)
		for q in [.55,1.1]: f.ring(Vector3(0,y+q+.3,0),Vector3.UP,r+.4,.035,40,4)
		f.paint(WARM,.3,0.,4.,Forge.LAMP)
		for i in 8: f.box(Vector3(cos(TAU*i/8.)*(r+.55),y-.1,sin(TAU*i/8.)*(r+.55)),Vector3(.3,.14,.3))
	Crowd.still(f,Vector3(6.55,10.95,0),PI*.5,3,Color(.75,.42,.10))
	Crowd.still(f,Vector3(5.9,34.95,2.6),2.2,3,Color(.75,.42,.10))
	# mains from the ceiling, thick as a tram, and the crown that pushes dry air back up
	f.paint(Color(.36,.41,.45),.42,.4)
	for i in 3:
		var a := TAU*i/3.+.5
		var d := Vector3(cos(a),0,sin(a))
		f.pipe([d*5.+Vector3(0,92,0),d*9.+Vector3(0,112,0),d*17.+Vector3(0,150,0),d*17.+Vector3(0,196,0)],1.5,12)
		for y in [118.,140.,165.,185.]: f.ring(d*(9.+8.*clampf((y-112.)/38.,0.,1.))+Vector3(0,y,0),Vector3.UP,1.75,.22,18,5)
	# the curtain
	f.paint(Color(.34,.82,1.),.1,0.,1.1,Forge.WATER)
	f.turned(Vector3.ZERO,[Vector2(9.9,.5),Vector2(9.8,20.),Vector2(9.75,40.),Vector2(9.9,53.4)],64)
	for s in 4:
		var t := Basis(Vector3.UP,s*PI*.5+PI*.25)
		sign_(f,CLOUD,t*Vector3(0,78.,11.4),Vector2(13.,6.5),t,1.6)
		sign_(f,[RINSE,CISTERN][s%2],t*Vector3(0,3.1,13.2),Vector2(3.6,1.8),t,1.4)
		f.paint(STEEL,.5,.5)
		for x in [-1.4,1.4]: f.rod(t*Vector3(x,.6,13.1),t*Vector3(x,2.2,13.1),.06,.06,6)
	var lamps := [[Vector3(0,3.,14.),26.,Color(.35,.85,1.),2.2],[Vector3(0,3.,-14.),26.,Color(.35,.85,1.),2.2],[Vector3(14.,3.,0),26.,Color(.35,.85,1.),2.2],[Vector3(-14.,3.,0),26.,Color(.35,.85,1.),2.2],
		[Vector3(0,62.,16.),34.,WARM,2.],[Vector3(0,62.,-16.),34.,WARM,2.],[Vector3(16.,86.,0),34.,Color(.5,.8,1.),2.],[Vector3(-16.,86.,0),34.,Color(.5,.8,1.),2.]]
	var here := street(-118.,466.)
	var mi := f.place(root,"Cloudworks",art_mat(lamps,{"lamp_soft":.012}))
	mi.transform = here
	# the fans themselves, apart so each turns on its own axle
	var fan := Forge.new()
	fan.pivot = Vector2(0,0)
	fan.paint(Color(.50,.54,.57),.4,.5,.6,Forge.SPIN_Z)
	for i in 7:
		var a := TAU*i/7.
		fan.box(Vector3(cos(a),sin(a),0)*1.8,Vector3(2.7,.85,.08),Basis(Vector3(0,0,1),a)*Basis(Vector3.RIGHT,.45))
	fan.rod(Vector3(0,0,-.4),Vector3(0,0,.5),.5,.4,14)
	var at := []
	for i in 4: at.append(here*Transform3D(Basis(Vector3.UP,i*PI*.5),Basis(Vector3.UP,i*PI*.5)*Vector3(0,66.,10.4)))
	Forge.many(root,"CloudworksFans",fan.mesh(),art_mat([[Vector3(0,0,-1.6),6.,Color(.4,.85,1.),2.]]),at)
	arch.frame = here
	arch.block(Vector3(0,30,0),Vector3(21,60,21))
	arch.block(Vector3(0,.4,0),Vector3(26,1.6,18))
	arch.block(Vector3(0,.4,0),Vector3(18,1.6,26))
	arch.frame = Transform3D.IDENTITY
	for i in 10:
		var a := TAU*i/10.
		steam.append([here*Transform3D(Basis.from_scale(Vector3.ONE*2.6),Vector3(cos(a)*11.,1.2,sin(a)*11.)),.8])
	_real_lamp(here*Vector3(0,3,-15),Color(.35,.85,1.))

## The rain is let out of six mains under the vault. Between rinses you can see the nozzles.
func _mist():
	var f := Forge.new()
	f.paint(Color(.26,.30,.34),.45,.5)
	f.rod(Vector3(-50.6,0,0),Vector3(50.6,0,0),.75,.75,12,false)
	for i in 10:
		var x := -45.+i*10.
		f.ring(Vector3(x,0,0),Vector3.RIGHT,.86,.14,14,5)
		f.rod(Vector3(x,0,0),Vector3(x,4.4,0),.14,.14,6,false)
	f.paint(Color(.55,.58,.60),.35,.7)
	for i in 20:
		var x := -47.5+i*5.
		f.rod(Vector3(x,-.6,0),Vector3(x,-1.5,0),.12,.12,6)
		f.box(Vector3(x,-1.55,0),Vector3(.5,.16,2.6))
	f.paint(Color(.45,.88,1.),.3,0.,5.,Forge.LAMP)
	for i in 10: f.box(Vector3(-45.+i*10.,-.95,0),Vector3(.4,.16,.4))
	var at := []
	for j in range(-8,9):
		for z in [352.,382.,412.,448.,478.,508.]: at.append(RingCity.Tf(j*RingCity.STEP,RingCity.TF-190.,z))
	Forge.many(root,"RainMains",f.mesh(),art_mat([]),at,[],700.)
	# Down each cliff the overflow runs in pipes to the kerb.
	var p := Forge.new()
	p.paint(Color(.30,.34,.37),.45,.5)
	for k in 3:
		p.rod(Vector3(-1.+k,0,0),Vector3(-1.+k,29.6,0),.26-.05*k,.26-.05*k,9,false)
		for y in [2.5,8.,14.,20.,26.]: p.box(Vector3(-1.+k,y,.1),Vector3(.72-.1*k,.16,.72))
	p.paint(Color(.14,.16,.18),.5,.5)
	p.box(Vector3(0,.35,0),Vector3(3.2,.7,1.))
	p.paint(Color(.30,.80,1.),.3,0.,2.4,Forge.CHASE)
	p.rod(Vector3(1.55,1.,.1),Vector3(1.55,28.,.1),.05,.05,6,false)
	at = []
	for i in range(-15,16):
		if i==0: continue
		at.append(street(i*50.+12.,330.9))
		at.append(street(i*50.-8.,529.1,PI))
	Forge.many(root,"Downpipes",p.mesh(),art_mat([]),at,[],420.)

# ------------------------------------------------------------------ on the cliffs
## What people have bolted to the cliffs. z 0 is the wall; everything hangs out over the walk.
static func balconies() -> Array:
	var f := Forge.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for lev in 5:
		var y := lev*3.3
		var out := 2.2+.8*((lev*7)%3)
		var w := 11.-2.*((lev*5)%3)
		var x0 := 1.4*sin(lev*2.3)
		f.paint([Color(.36,.22,.14),Color(.30,.33,.36),Color(.16,.26,.27)][lev%3],.6,.15)
		f.box(Vector3(x0,y,out*.5),Vector3(w,.18,out))
		f.paint(STEEL,.5,.5)
		Works.railing(f,Vector3(x0-w*.5,y+.1,out-.05),Vector3(x0+w*.5,y+.1,out-.05),1.05,1.3)
		for s in [-1.,1.]:
			f.rod(Vector3(x0+s*w*.42,y-1.7,0),Vector3(x0+s*w*.42,y-.1,out*.85),.06,.06,6)
			f.rod(Vector3(x0+s*w*.5,y,out-.08),Vector3(x0+s*w*.5,y+3.1,out-.08),.04,.04,5,false)
		# doors with people's lamps on behind them
		for i in int(w/2.6):
			var x := x0-w*.5+1.3+i*2.6
			f.paint([WARM,WARM,Color(.5,.72,1.),Color(1.,.45,.65)][rng.randi()%4],.3,0.,rng.randf_range(.8,2.2),Forge.PANE)
			f.panel(Vector3(x,y+1.3,.06),Vector2(1.7,2.2))
			var r := rng.randf()
			if r<.30: Crowd.still(f,Vector3(x+.5,y+.1,out-.55),rng.randf_range(2.6,3.7),rng.randi()%3,Color.from_hsv(rng.randf(),.35,.42))
			elif r<.55:
				for m in 4:
					f.paint(Color.from_hsv(rng.randf_range(.24,.38),.6,rng.randf_range(.18,.34)),.8,0.,0.,Forge.SWAY)
					f.ball(Vector3(x-.6+m*.42,y+.55+.2*(m%2),out-.35),Vector3(.28,.34,.26),8,5)
				f.paint(Color(.45,.25,.16),.8)
				f.box(Vector3(x,y+.28,out-.35),Vector3(1.8,.34,.34))
			elif r<.8:
				for m in 4:
					f.paint(Color.from_hsv(rng.randf(),.4,.5),.85,0.,0.,Forge.SWAY)
					f.box(Vector3(x-.8+m*.52,y+1.9,out-.2),Vector3(.42,.8,.015))
			else: fan_unit(f,Vector3(x,y+.55,.1),Basis.IDENTITY)
		if lev in [1,3]:
			for i in int(w/.6):
				f.paint([Color(.55,.20,.10),Color(.62,.58,.50)][i%2],.8)
				f.box(Vector3(x0-w*.5+.3+i*.6,y+3.0,out*.55),Vector3(.6,.03,out*1.15),Basis(Vector3.RIGHT,.16))
		lantern(f,Vector3(x0+w*.3,y+2.4,out-.5),.16,Color(1.,.66,.34),1.8)
	return [f.mesh(),[[Vector3(0,2.4,1.6),7.,WARM,1.6],[Vector3(0,9.,1.6),8.,WARM,1.6],[Vector3(0,15.6,1.6),8.,WARM,1.6]]]

static func ducts() -> Array:
	var f := Forge.new()
	f.paint(Color(.34,.37,.40),.45,.5)
	for i in 3: f.pipe([Vector3(-3.+i*1.5,-9.,.9),Vector3(-3.+i*1.5,14.-i*3.,.9),Vector3(2.+i*1.4,17.-i*3.,.9),Vector3(2.+i*1.4,24.,.9)],.52-.1*i,10)
	for y in range(-7,24,4):
		f.paint(Color(.18,.20,.22),.5,.5)
		f.box(Vector3(0,y,.45),Vector3(8.6,.24,.5))
	for k in 2:
		var c := Vector3(-3.4+k*5.,19.-k*17.,1.)
		f.paint(Color(.40,.43,.45),.5,.4)
		f.box(c,Vector3(3.4,3.4,1.8))
		f.paint(Color(.03,.035,.04),.5,.3)
		f.rod(c+Vector3(0,0,.92),c+Vector3(0,0,.95),1.45,1.45,24)
		f.pivot = Vector2(c.x,c.y)
		f.paint(Color(.55,.57,.58),.35,.7,1.4,Forge.SPIN_Z)
		for m in 5: f.box(c+Vector3(cos(TAU*m/5.),sin(TAU*m/5.),0)*.7+Vector3(0,0,1.02),Vector3(1.2,.42,.05),Basis(Vector3(0,0,1),TAU*m/5.)*Basis(Vector3.RIGHT,.4))
		f.pivot = Vector2.INF
		f.paint(STEEL,.4,.6)
		f.ring(c+Vector3(0,0,1.05),Vector3(0,0,1),1.5,.07,24,5)
		for m in 3: f.ring(c+Vector3(0,0,1.12),Vector3(0,0,1),.4+m*.38,.02,20,4)
	f.paint(Color(1.,.55,.12),.3,0.,6.,Forge.LAMP)
	f.box(Vector3(4.6,3.,.8),Vector3(.3,.5,.3))
	f.paint(Color(.3,1.,.6),.4,0.,1.6,Forge.SCREEN)
	f.panel(Vector3(4.6,1.6,.75),Vector2(.7,1.))
	return [f.mesh(),[[Vector3(4.6,3.,2.4),8.,Color(1.,.55,.15),1.8],[Vector3(-3.,19.,4.),9.,Color(.5,.75,1.),1.]]]

static func media_frame() -> Array:
	var f := Forge.new()
	f.paint(Color(.10,.11,.13),.45,.5)
	f.box(Vector3(0,0,.55),Vector3(22.8,12.8,.6))
	for i in 5: f.truss(Vector3(-9.+i*4.5,-6.2,.2),Vector3(-9.+i*4.5,-9.4,.0),.5,.5,.05,4,Vector3(0,0,1))
	f.paint(STEEL,.5,.5)
	f.box(Vector3(0,-6.9,1.5),Vector3(23.,.10,1.4))
	Works.railing(f,Vector3(-11.4,-6.9,2.1),Vector3(11.4,-6.9,2.1),1.05,2.)
	Crowd.still(f,Vector3(5.,-6.85,1.5),-1.2,3,Color(.8,.45,.10),2)
	f.paint(Color(1.,.90,.75),.3,0.,5.,Forge.LAMP)
	for i in 6: f.box(Vector3(-10.+i*4.,6.7,1.3),Vector3(.8,.14,.3))
	return [f.mesh(),[[Vector3(-6,-5.,2.6),9.,Color(.7,.8,1.),1.2],[Vector3(6,-5.,2.6),9.,Color(.7,.8,1.),1.2]]]

func _cliff_work():
	# [kind, x, which cliff, height]. The kinds take turns so that no stretch of cliff looks like the next.
	var at := {"balconies":[],"ducts":[],"media_frame":[]}
	var quads := []
	var custom := []
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for side in [-1.,1.]:
		var x := -345.
		var turn := 0 if side<0. else 1
		while x<345.:
			var kind: String = ["balconies","ducts","balconies","media_frame","balconies","ducts"][turn%6]
			turn += 1
			var wide := 24. if kind=="media_frame" else 12.
			if side<0. and absf(x)<16.+wide*.5:
				x += wide+6.
				continue
			var z := 335.2 if side<0. else RingCity.TZ1-5.2
			var up := {"balconies":10.8,"ducts":10.,"media_frame":17.8}[kind] as float
			var f := street(x,z,0. if side<0. else PI,up)
			at[kind].append(f)
			if kind=="media_frame":
				quads.append(f*Transform3D(Basis.IDENTITY,Vector3(0,0,.9)))
				custom.append(Color(rng.randf(),0,0,0))
			# and again on the next level up, out of step
			if rng.randf()<.55:
				var hi := "balconies" if kind!="balconies" else "ducts"
				at[hi].append(street(x+rng.randf_range(-5.,5.),324.8 if side<0. else RingCity.TZ1+5.2,0. if side<0. else PI,36.+{"balconies":6.,"ducts":10.}[hi]))
			x += wide+rng.randf_range(5.,13.)
	for kind in at:
		var got: Array = callv(kind,[])
		Forge.many(root,"Cliff"+kind.capitalize().replace(" ",""),got[0],art_mat(got[1]),at[kind],[],560.)
	var quad := QuadMesh.new()
	quad.size = Vector2(21.8,11.8)
	Forge.many(root,"MediaWalls",quad,Mats.sm("relay_media",{"art":load("res://assets/ui/signs/sheet_market.png")}),quads,custom,1200.)

func _haze(at: Transform3D, size: Vector3, density: float, tint: Color):
	# A pocket of damp air that the lamps inside it light up. Needs the volumetric fog of Medium and High.
	var v := FogVolume.new()
	v.size = size
	v.transform = at
	var m := FogMaterial.new()
	m.density = density
	m.albedo = tint
	m.edge_fade = .6
	m.height_falloff = .12
	v.material = m
	root.add_child(v)

func _steam():
	if detail>.5:
		_haze(street(-118.,466.,0.,5.),Vector3(52,14,52),.030,Color(.62,.80,.90))
		_haze(street(-42.,391.,0.,2.),Vector3(16,6,10),.018,Color(.95,.75,.60))
		_haze(street(44.,430.,0.,7.),Vector3(84,14,20),.012,Color(.70,.78,.95))
		_haze(street(-7.,446.,0.,2.2),Vector3(22,5,8),.016,Color(.95,.82,.66))
	var quad := QuadMesh.new()
	quad.size = Vector2(1.9,3.4)
	quad.center_offset = Vector3(0,1.6,0)
	var spots := steam.map(func(s): return s[0])
	var custom := []
	for i in steam.size(): custom.append(Color(fposmod(i*.618,1.),steam[i][1],0,0))
	Forge.many(root,"Steam",quad,Mats.sm("relay_steam"),spots,custom,160.,false,4.)
