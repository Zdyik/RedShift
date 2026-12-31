extends RefCounted
## The trade canyon at street level: the shops, stalls and hotels that stand in the middle of the deck, the
## people in them, and the works that make its weather. Each building is one mesh lit by its own lamps
## (relay_prop.gdshader), so a street of them costs a few dozen draws.
##
## Building frame: x along the shopfront, y up, front at z 0 facing +z, the building behind it.
## Street frame: metres from the lift along the ring, and station z. Rows stand at z 394 and z 447 with their
## fronts toward the lift. Kept open: the way from the lift to the trams, and the paths to both mission stalls.
const Forge = preload("res://scripts/relay_forge.gd")
const Campaign = preload("res://scripts/relay_campaign.gd")
const NightRow = preload("res://scripts/relay_night_row.gd")
const Task=preload("res://scripts/task_lighting.gd")
const SkyMarket = preload("res://scripts/relay_sky_market.gd")
const Works = preload("res://scripts/relay_works.gd")
const Crowd = preload("res://scripts/relay_crowd.gd")
const Garden = preload("res://scripts/relay_garden.gd")
const FACET := 99.75                      # the deck is flat for this many metres
const TEA_SITE := Vector3(-19.2,RingCity.PAVING,372)
const TEA_EAVE := Vector2(7.35,3.72)
const COLUMN_SPOTS := [[-9.5,381.,0.],[12.,477.,0.],[-70.,414.,0.],[90.,414.,0.],[-140.,381.,0.],[172.,410.,0.],[-250.,477.,0.]]
const COLUMN_EAVE := 2.05
const BACK := 3.14159265                          # turns a front to face the lift
const WARM := Color(1.,.70,.40)
const COOL := Color(.62,.84,1.)
const WHITE_ := Color(1.,.93,.84)
const STEEL := Color(.36,.38,.41)
const DARK := Color(.10,.11,.13)
const CELLS := Vector2(4,8)
const SHOP_PHOTOS := {
	"street_orbit":preload("res://assets/ui/prints/street_orbit.png"),
	"street_market":preload("res://assets/ui/prints/street_market.png"),
	"street_provisions":preload("res://assets/ui/prints/street_provisions.png"),
	"street_shops":preload("res://assets/ui/prints/street_shops.png")
}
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
var lamps
var arch                                  # relay_architecture: block() for collision
var detail := 1.
var steam := []                           # [Transform3D, colour]

static func street(x: float, z: float, yaw := 0., up := 0.) -> Transform3D:
	var j := roundf(x/FACET)
	return RingCity.Tf(j*RingCity.STEP,RingCity.TF-RingCity.PAVING,z)*Transform3D(Basis(Vector3.UP,yaw),Vector3(x-j*FACET,up,0))

func build(architecture, canyon: Node3D, detail_ := 1., loading = null):
	arch = architecture
	lamps = canyon.get_parent().lamps
	detail = detail_
	root = Node3D.new()
	root.name = "District"
	canyon.add_child(root)
	await _shops(loading)
	if loading: await loading.step()
	_small()
	if loading: await loading.step()
	_cliff_work()
	if loading: await loading.step()
	_cloudworks()
	_mist()
	_steam()

static func art_mat(lamps: Array, more := {}) -> ShaderMaterial:
	var settings:=SHOP_PHOTOS.merged({"art":load("res://assets/ui/signs/sheet_market.png"),"photo_signs":true,"air":1.,"wear":.35})
	return Works.lit(lamps,settings.merged(more))

# ------------------------------------------------------------------ kit of parts
static func sign_(f: Forge, cell: int, at: Vector3, size: Vector2, turn := Basis.IDENTITY, glow := 1.3):
	f.paint(DARK,.45,.5)
	f.box(at-turn.z*.065,Vector3(size.x+.14,size.y+.14,.13),turn)
	_sign_face(f,cell,at,size,turn,glow)

static func _sign_face(f: Forge, cell: int, at: Vector3, size: Vector2, turn: Basis, glow: float):
	# Metal returns seat the diffuser inside the case on both platform faces.
	if size.x>1. and size.y>.53:
		f.paint(STEEL,.32,.58)
		for side:float in [-1.,1.]:
			f.box(at+turn*Vector3(0,side*(size.y*.5+.031),.009),Vector3(size.x+.12,.046,.025),turn)
			f.box(at+turn*Vector3(side*(size.x*.5+.031),0,.009),Vector3(.046,size.y+.016,.025),turn)
	f.paint(Color.WHITE,.3,0.,glow,Forge.ART)
	f.panel(at+turn.z*.002,size,turn,cell,CELLS)

static func blade_sign(f: Forge, cell: int, at: Vector3, size: Vector2, glow := 1.3):
	# hangs out over the walk and reads from both ways
	f.paint(STEEL,.4,.6)
	for y in [-.35,.35]: f.rod(at+Vector3(0,size.y*y,-size.x*.5-.5),at+Vector3(0,size.y*y,-size.x*.5+.1),.03,.03,6)
	# One shared case between the two diffusers. Two 130 mm backs in a
	# 150 mm shell used to overlap along both end caps and the whole rim.
	f.paint(DARK,.45,.5)
	f.box(at,Vector3(size.x+.14,size.y+.14,.15),Basis(Vector3.UP,PI*.5))
	for side: float in [-1.,1.]:
		_sign_face(f,cell,at+Vector3(.075*side,0,0),size,Basis(Vector3.UP,side*PI*.5),glow)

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

const Exchange=preload("res://scripts/exchange_stalls.gd")
const Fittings=preload("res://scripts/market_fittings.gd")
static func lantern(f: Forge, at: Vector3, r := .24, c := Color(1.,.36,.16), glow := 1.3):
	Exchange.pendant(f,at,r,c,glow)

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
		f.drink(Vector3(x,1.42,-4.25),.3602,16,Forge.Drink.BROTH)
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
		f.drink(Vector3(e[0],1.265,-1.42),.1462,12,Forge.Drink.BROTH)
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
	var cloth := [Color(.16,.42,.54),Color(.70,.34,.10),Color(.46,.12,.28),Color(.44,.38,.25)]
	for k in 4:
		var x := -6.6+k*4.4
		Fittings.bay(f,x,k,FISH+k,CELLS)
		f.paint(Color(.38,.26,.16),.6,0.,0.,Forge.TIMBER)
		f.bevel(Vector3(x,.45,-.5),Vector3(3.8,.9,1.2))
		f.board(Vector3(x,1.2,-2.4),Vector3(3.8,.06,.5))
		for i in 18:
			f.paint(Color("815938").lightened(.027*(i%4)),.53,0.,0.,Forge.TIMBER)
			f.board(Vector3(x+(i-8.5)*.208,.426,.101),Vector3(.721,.193,.034),Basis(Vector3.BACK,PI*.5),.0045)
		f.paint(STEEL,.38,.54)
		for s in [-1.,1.]:
			f.rod(Vector3(x+s*1.816,0,-2.397),Vector3(x+s*1.816,2.664,-2.397),.038,-1.,8)
		f.box(Vector3(x,.852,.111),Vector3(3.791,.057,.046))
		lantern(f,Vector3(x-1.1,2.1,-.3),.15,Color(1.,.74,.42),1.9)
		lantern(f,Vector3(x+1.1,2.1,-.3),.15,Color(1.,.74,.42),1.9)
		sign_(f,FISH+k,Vector3(x,3.45,.2),Vector2(2.4,1.2),Basis(Vector3.RIGHT,-.06),1.15)
		f.paint(STEEL,.5,.5)
		for s in [-1.,1.]: f.rod(Vector3(x+s*1.,2.6,.0),Vector3(x+s*1.,3.1,.1),.03,.03,5)
		Exchange.stock(f,x,k)
		Crowd.still(f,Vector3(x+.4,0,-1.7),PI,k,cloth[(k+1)%4]*1.1,2 if k%2==0 else 0)
		if k!=2: Crowd.still(f,Vector3(x-.5+k*.3,0,.95),.2,(k+1)%3,Color.from_hsv(fposmod(k*.37+.55,1.),.35,.40),2)
	Fittings.rigging(f)
	return [f.mesh(),[[Vector3(-6.6,2.2,-.2),5.5,WARM,2.6],[Vector3(-2.2,2.2,-.2),5.5,WARM,2.6],[Vector3(2.2,2.2,-.2),5.5,WARM,2.6],[Vector3(6.6,2.2,-.2),5.5,WARM,2.6]],Vector3(17.6,2.6,2.99),Color(1.,.72,.42),[]]

## Vending bank: hot one side, cold the other, somebody always stuck in front of it.
static func vending() -> Array:
	var f := Forge.new()
	var body := [Color(.66,.10,.08),Color(.08,.28,.58),Color(.80,.80,.78),Color(.10,.36,.30),Color(.86,.56,.08)]
	for i in 5:
		var x := -2.5+i*1.24
		f.paint(body[i],.35,.2)
		f.bevel(Vector3(x,1.02,-.42),Vector3(1.16,2.04,.82),Basis.IDENTITY,.037)
		f.paint(DARK,.4,.44)
		f.bevel(Vector3(x-.12,1.212,-.004),Vector3(.843,1.438,.038),Basis.IDENTITY,.007)
		f.bevel(Vector3(x+.429,1.106,-.002),Vector3(.222,1.175,.033),Basis.IDENTITY,.006)
		# A lip holds each sample. Rear space and raking light leave an
		# outline between adjacent cans at an oblique viewing angle.
		for row in 4:
			var shelf:=Vector3(x-.12,.747+row*.287,.081)
			f.paint(STEEL,.36,.59)
			f.box(shelf,Vector3(.832,.027,.133))
			f.paint(COOL if i%2 else WARM,.48,0.,.76)
			f.box(shelf+Vector3(0,-.012,.054),Vector3(.792,.007,.018))
			for j in 5:
				var base:=shelf+Vector3((j-2)*.158,.014,.001)
				var h:=.201+.017*((i+row+j/3)%3)
				f.paint(body[(i+j/3+row)%5].darkened(.37),.37,.24)
				f.rod(base,base+Vector3.UP*h,.061,-1.,12)
				f.paint(STEEL,.31,.66)
				f.rod(base+Vector3.UP*h,base+Vector3.UP*(h+.009),.062,.055,12)
				preload("res://scripts/prop_print.gd").wrap(f,(i+row*2+j/3)%8,base+Vector3.UP*.018,.063,h-.033,2.36,-1.,7)
		for edge in [-1.,1.]:
			f.paint(DARK,.47,.22)
			f.bevel(Vector3(x-.12+.411*edge,1.318,.079),Vector3(.025,1.191,.138),Basis.IDENTITY,.004)
		f.bevel(Vector3(x-.12,1.912,.076),Vector3(.849,.045,.137))
		f.paint(Color(.03,.03,.04),.3)
		f.bevel(Vector3(x,.32,.005),Vector3(.86,.24,.052),Basis.IDENTITY,.008)
		f.paint(STEEL,.34,.69)
		f.bevel(Vector3(x,.358,.03),Vector3(.804,.118,.024),Basis(Vector3.RIGHT,-.19),.005)
		f.bevel(Vector3(x,.219,.052),Vector3(.832,.023,.109),Basis.IDENTITY,.004)
		f.box(Vector3(x-.12,.529,.047),Vector3(.821,.023,.104))
		f.paint([Color(.3,1.,.6),Color(1.,.6,.2)][i%2],.4,0.,2.,Forge.SCREEN)
		f.panel(Vector3(x+.43,1.45,.017),Vector2(.17,.40))
		# Real selectors, payment slot and a recessed pickup flap below.
		for j in 12:
			var key:=Vector3(x+.43+(j%3-1)*.055,1.18-floori(j/3.)*.055,.016)
			f.paint(STEEL if j<10 else (COOL if j==11 else WARM),.43,.46)
			f.rod(key,key+Vector3.BACK*.017,.021,.018,9)
			f.paint(DARK,.54,.2)
			f.panel(key+Vector3.BACK*.018,Vector2(.011,.004))
		f.paint(STEEL,.4,.58)
		f.bevel(Vector3(x+.43,.887,.026),Vector3(.178,.091,.048))
		f.paint(DARK,.5,.17)
		f.box(Vector3(x+.43,.883,.049),Vector3(.142,.016,.006))
		f.paint(COOL,.41,.1,1.25)
		f.box(Vector3(x+.43,.908,.051),Vector3(.117,.004,.003))
		f.ring(Vector3(x+.43,.687,.017),Vector3.BACK,.062,.005,16,4)
		for j in 6:
			var sample:=Vector3(x-.452+j*.133,.54,.059)
			f.paint(STEEL,.32,.74)
			f.rod(sample,sample+Vector3.UP*.144,.041,-1.,12)
			f.paint(body[(i+j+1)%5],.33,.21)
			f.rod(sample+Vector3.UP*.008,sample+Vector3.UP*.131,.045,-1.,12)
			preload("res://scripts/prop_print.gd").wrap(f,(i+j)%8,sample+Vector3.UP*.02,.047,.102,2.19,-1.,7)
		f.paint(STEEL,.33,.68)
		f.rod(Vector3(x-.532,.594,.11),Vector3(x+.295,.594,.11),.007,-1.,7)
		for s in [-1.,1.]:
			f.box(Vector3(x-.12+.408*s,.559,.062),Vector3(.016,.092,.111))
		f.paint(WHITE_,.43,.03,1.55)
		f.box(Vector3(x-.12,.724,.034),Vector3(.803,.012,.036))
		# Rear service doors also face the tram concourse.
		f.paint(DARK,.36,.48)
		f.box(Vector3(x,1.01,-.839),Vector3(1.02,1.84,.041))
		f.paint(STEEL,.42,.61)
		for j in 5:
			f.box(Vector3(x,.23+j*.081,-.88),Vector3(.85,.038,.085),Basis(Vector3.RIGHT,-.27))
		f.paint(body[i],.44,.37)
		f.box(Vector3(x,1.22,-.864),Vector3(.915,1.16,.03))
		f.paint(COOL,.36,0.,1.68)
		f.box(Vector3(x,1.88,-.868),Vector3(.76,.048,.034))
		if i%2==0: sign_(f,[HOTCOLD,COLA,CLEAR][i/2],Vector3(x,1.31,-.937),Vector2(.77,.39),Basis(Vector3.UP,PI),1.21)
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
	# Powder-coated drum, cast shoe and the rolled stainless edge each
	# age differently. Keep the enamel dielectric beneath the eaves.
	f.paint(Color(.27,.32,.33),.53,.045)
	f.turned(Vector3.ZERO,[Vector2(.945,0),Vector2(.945,.11),Vector2(.921,.135),Vector2(.921,.25),Vector2(.945,.31),Vector2(.928,.36),Vector2(.80,.45),Vector2(.80,3.5),Vector2(1.04,3.62),Vector2(1.05,3.85),Vector2(.3,4.2),Vector2(0,4.2)],36)
	f.paint(Color(.21,.23,.24),.65,.66)
	f.turned(Vector3.ZERO,[Vector2(.949,0),Vector2(.949,.089),Vector2(.934,.128)],36)
	f.paint(Color(.47,.49,.47),.28,.86)
	f.ring(Vector3(0,.095,0),Vector3.UP,.943,.012,36,4)
	# A flared standing-seam roof over the map readers. The rolled edge
	# feeds a pair of return pipes into the drum above head height.
	f.paint(Color(.23,.27,.283),.62,.14)
	f.turned(Vector3.ZERO,[Vector2(.78,3.46),Vector2(1.35,3.455),Vector2(1.92,3.355),Vector2(2.03,3.37)],36,Basis.IDENTITY,true)
	f.paint(Color(.32,.32,.296),.35,.78)
	f.turned(Vector3.ZERO,[Vector2(2.03,3.37),Vector2(COLUMN_EAVE,3.49),Vector2(2.01,3.53)],36)
	f.paint(Color(.16,.167,.145),.57,.39)
	f.turned(Vector3.ZERO,[Vector2(2.01,3.53),Vector2(1.98,3.445),Vector2(1.91,3.435)],36,Basis.IDENTITY,true)
	f.paint(Color(.17,.25,.262),.235,.19)
	f.turned(Vector3.ZERO,[Vector2(1.91,3.435),Vector2(1.20,3.83),Vector2(.57,4.12),Vector2(.28,4.24),Vector2(0,4.24)],36)
	f.paint(Color(.49,.37,.25),.27,.83)
	f.ring(Vector3(0,3.51,0),Vector3.UP,2.028,.037,36,5)
	f.ring(Vector3(0,3.365,0),Vector3.UP,1.975,.025,36,5)
	f.paint(Color(.10,.13,.15),.34,.56)
	f.rod(Vector3(0,4.11,0),Vector3(0,4.30,0),.60,.45,24)
	for i in 12:
		var t := Basis(Vector3.UP,TAU*i/12.)
		f.paint(Color(.44,.46,.45),.32,.59)
		f.rod(t*Vector3(0,3.455,1.925),t*Vector3(0,3.85,1.20),.022,.021,6,false)
		f.rod(t*Vector3(0,3.85,1.20),t*Vector3(0,4.16,.54),.021,.021,6,false)
		f.paint(Color(.16,.18,.20),.4,.6)
		f.rod(t*Vector3(0,3.16,.77),t*Vector3(0,3.375,1.82),.065,.032,7)
		if i==1 or i==7:
			f.paint(Color(.51,.33,.22),.43,.61)
			f.pipe([t*Vector3(0,3.42,1.94),t*Vector3(0,3.25,1.94),t*Vector3(0,3.07,.855),t*Vector3(0,.4,.855)],.054,8)
			for y in [.55,1.88,2.96]:
				f.rod(t*Vector3(0,y,.855),t*Vector3(0,y+.061,.855),.076,.076,8)
		if i%2==0:
			f.paint(DARK,.41,.58)
			f.bevel(t*Vector3(0,3.38,1.49),Vector3(.58,.103,.19),t)
			f.paint(Color(1.,.74,.47),.29,0.,2.)
			f.box(t*Vector3(0,3.326,1.49),Vector3(.48,.025,.137),t)
	f.paint(Color(.44,.35,.27),.38,.86)
	for y in [.34,.89,1.9,3.14]:
		f.ring(Vector3(0,y,0),Vector3.UP,.926 if y<.4 else .81,.039,24,6)
	var cells := [MAP,LOST,CISTERN,OXYGEN,OUTBOUND,WET]
	for i in 6:
		var t := Basis(Vector3.UP,TAU*i/6.)
		var brace := Basis(Vector3.UP,TAU*(i+.5)/6.)
		f.paint(Color(.48,.39,.29),.39+.07*sin(i*1.8),.82)
		f.bevel(brace.z*.808+Vector3.UP*1.95,Vector3(.083,3.1,.069),brace,.011)
		f.paint(Color(.35,.37,.38),.32,.88)
		for y in [.49,1.78,2.04,3.025]:
			var bolt: Vector3 = brace.z*.835+Vector3.UP*y
			f.rod(bolt,bolt+brace.z*.027,.021,.021,6)
		sign_(f,cells[i],t*Vector3(0,1.40,.865),Vector2(.79,.5),t,1.38)
		sign_(f,[RINSE,TODAY,MAP,COLA,LOST,RINSE][i],t*Vector3(0,2.52,.865),Vector2(.79,.54),t,1.45)
		f.paint(DARK,.42,.58)
		f.bevel(t*Vector3(0,.64,.785),Vector3(.545,.32,.073),t)
		f.paint(STEEL,.42,.61)
		for k in 4:
			f.box(t*Vector3(0,.533+k*.069,.835),Vector3(.49,.023,.045),t*Basis(Vector3.RIGHT,-.34))
		f.paint(WARM,.33,0.,1.76)
		f.box(t*Vector3(0,.807,.814),Vector3(.39,.037,.034),t)
	f.paint(Color(.35,.85,1.),.35,0.,1.88,Forge.LAMP)
	f.ring(Vector3(0,3.353,0),Vector3.UP,1.855,.023,36,5)
	f.ring(Vector3(0,.18,0),Vector3.UP,.92,.016,36,5)
	# One two-sided cabinet on a yoke, angled to face the lift approach.
	var turn := Basis(Vector3.UP,2.19)
	var cabinet := Vector3(0,5.1,0)
	f.paint(Color(.35,.38,.40),.36,.82)
	f.bevel(cabinet,Vector3(2.37,1.245,.27),turn,.042)
	for sign_side in [-1.,1.]:
		var arm: Vector3 = turn.x*(sign_side*.645)
		f.paint(Color(.30,.32,.33),.42,.74)
		f.rod(arm+Vector3.UP*4.045,arm+Vector3.UP*4.55,.052,.052,8)
		f.rod(arm+Vector3.UP*4.33,Vector3.UP*4.33,.053,.053,8)
		var face := turn if sign_side>0. else turn*Basis(Vector3.UP,PI)
		sign_(f,RINSE,cabinet+face.z*.152,Vector2(2.16,1.08),face,1.35)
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
	f.paint(Color(.44,.29,.17),.55,0.,0.,Forge.TIMBER)
	for i in 28:
		var a := TAU*i/28.
		if i%14 in [6,7]: continue
		var turn:=Basis(Vector3.UP,-a)
		var seat:=Vector3(cos(a)*1.42,.44,sin(a)*1.42)
		f.paint(Color(.44,.29,.17).lightened(.024*(i%4)),.55,0.,0.,Forge.TIMBER)
		f.bevel(seat,Vector3(.46,.07,.29),turn,.009)
		f.paint(STEEL,.39,.62)
		for s in [-1.,1.]:
			var pin:Vector3=seat+turn.x*.15*s+Vector3.UP*.032
			f.rod(pin,pin+Vector3.UP*.007,.012,.01,7)
	f.paint(STEEL,.4,.6)
	# Continuous bearers tie each individual slat to the six cantilevers.
	for r in [1.27,1.57]:
		f.ring(Vector3(0,.38,0),Vector3.UP,r,.027,40,6)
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
	f.bevel(Vector3(0,.75,0),Vector3(2.3,.75,1.1))
	f.paint(Color(.72,.68,.60),.5)
	f.box(Vector3(0,.76,.56),Vector3(2.1,.55,.03))
	f.paint(Color(.60,.61,.62),.25,.9)
	f.bevel(Vector3(0,1.15,0),Vector3(2.4,.06,1.2))
	f.pipe([Vector3(1.13,.94,-.37),Vector3(1.231,1.033,-.37),
		Vector3(1.231,1.033,.37),Vector3(1.13,.94,.37)],.024,8)
	f.paint(DARK,.51,.09)
	f.rod(Vector3(1.231,1.033,-.23),Vector3(1.231,1.033,.23),.032,-1.,12)
	for j in 12:
		f.box(Vector3(.538+j*.039,.723,.575),Vector3(.016,.201,.012))
	for j in 3:
		var knob:=Vector3(-.207+j*.178,.917,.575)
		f.paint(DARK,.37,.18)
		f.rod(knob,knob+Vector3.BACK*.037,.054,.044,12)
		f.paint(STEEL,.34,.74)
		f.rod(knob+Vector3.BACK*.037,knob+Vector3.BACK*.042,.037,-1.,12)
		f.paint(WARM,.46,.21,1.)
		f.box(knob+Vector3(0,.022,.044),Vector3(.005,.022,.004))
	f.paint(Color(.94,.26,.05),.5,0.,.48,Forge.PULSE)
	f.box(Vector3(-.5,1.19,0),Vector3(1.1,.02,.7))
	f.paint(DARK,.55,.56)
	for j in 18:
		var q:=Vector3(-.995+j*.058,1.208,0)
		f.rod(q-Vector3.BACK*.348,q+Vector3.BACK*.348,.011,-1.,7,false)
	for i in 9:
		var start:=Vector3(-.95+i*.11,1.262,-.314)
		f.paint(Color("d6ad6a"),.63,0.,0.,Forge.TIMBER)
		f.rod(start,start+Vector3.BACK*.761,.007,-1.,6)
		for j in 6:
			Exchange.S.grilled(f,start+Vector3.BACK*(.045+.099*j),Basis.IDENTITY,i*9+j,.843)
	f.paint(STEEL,.35,.76)
	for side in [-1.,1.]:
		f.box(Vector3(-.5,1.211,side*.328),Vector3(1.085,.061,.023))
	for p in [[-1.05,-.5],[1.05,-.5],[-1.05,.5],[1.05,.5]]:
		f.paint(STEEL,.4,.6)
		f.rod(Vector3(p[0],1.1,p[1]),Vector3(p[0],2.4,p[1]),.025,.025,6)
	for i in 6:
		f.paint(Color(.66,.62,.54) if i%2 else Color(.62,.16,.10),.8)
		f.box(Vector3(-1.05+i*.42,2.46,0),Vector3(.42,.04,1.5))
	lantern(f,Vector3(.8,2.1,.45),.14,Color(1.,.70,.36),1.9)
	lantern(f,Vector3(-.8,2.1,.45),.14,Color(1.,.70,.36),1.9)
	for s in [-1.,1.]:
		var axle:=Vector3(s*.95,.30,0)
		f.paint(STEEL,.34,.66)
		f.rod(axle-Vector3.BACK*.598,axle+Vector3.BACK*.598,.051,-1.,10)
		for side in [-1.,1.]:
			var hub:Vector3=axle+Vector3.BACK*.555*side
			f.paint(Color(.08,.08,.09),.74)
			f.ring(hub,Vector3.BACK,.241,.059,24,8)
			f.paint(STEEL,.34,.67)
			f.rod(hub-Vector3.BACK*.051,hub+Vector3.BACK*.051,.212,-1.,22)
			f.paint(DARK,.5,.25)
			f.rod(hub,hub+Vector3.BACK*side*.067,.155,.136,22)
			f.paint(STEEL,.31,.73)
			f.rod(hub,hub+Vector3.BACK*side*.082,.071,.053,12)
	Crowd.still(f,Vector3(0,0,-1.0),PI,3,Color(.80,.76,.68),2)
	Crowd.still(f,Vector3(-.5,0,1.3),0.,2,Color(.28,.34,.46))
	Crowd.still(f,Vector3(.4,0,1.35),.3,1,Color(.46,.26,.30))
	return [f.mesh(),[[Vector3(0,2.,.3),4.5,WARM,1.04],[Vector3(-.5,1.5,.9),3.,Color(1.,.45,.15),.37]],Vector3(2.5,2.4,1.4),Color(1.,.60,.30),[Vector3(-.4,1.3,0)]]

# ------------------------------------------------------------------ where everything stands
func _shops(loading = null):
	_market_fronts(loading)
	if loading: await loading.step()
	await _evening_market(loading)
	if loading: await loading.step()
	# Between the two back roof parapets, clear of the lane at z=410.
	SkyMarket.new().build(root,arch,street(-10.5,403.,BACK,16.4),art_mat([],{"wear":.21,"grime":.22}),loading)
	if loading: await loading.step()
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
			preload("res://scripts/relay_lighting.gd").strip(root,f*Vector3(0,2.68,.46),
				f*Vector3(0,.88,-.32),Vector2(15.3,.34),Color("ffebcf"),4.95,3.66)
			for x in [-6.6, -2.2, 2.2, 6.6]:
				# Pair the small food task light with a broader spill onto the customer.
				lamps.mount(2, f, Vector3(x+.69,2.15,.13), Vector3(x,.71,.89),
					Color("d2eaff") if x < -4. else Color("ffcb87"), 2.94, 5.45, 59., .093, .044)
			for s in got[4]: steam.append([f*Transform3D(Basis.IDENTITY,s),1.])
		for j in 4:
			got[1].append([Vector3(-6.6+j*4.4,2.376,-1.787),2.53,Fittings.BULBS[j],2.01])
		var stall_mat:=art_mat(got[1],{"print_sheet":preload("res://assets/ui/prints/market.png"),"street_stock":true})
		Forge.many(root,kind.capitalize(),got[0],stall_mat,at,[],620.,true,0.,68.,&"street_reflector")
		if loading: await loading.step()
		var tools:=Forge.new(loading,"exchange_fittings_v1")
		if not tools.is_cached(): Fittings.fittings(tools)
		Forge.many(root,"ExchangeFittings",tools.mesh(),stall_mat,at,[],51.,true,0.,48.)
		for pose:Transform3D in at:
			for j in 4:
				var x:=-6.6+j*4.4
				# Just under one of the two hanging lanterns. Ice and fruit
				# reflect different colours from the adjacent counter.
				var back:Color=[Color("8dd3fb"),Color("d58143"),Color("a66057"),Color("ac7959")][j]
				Task.mount(root,stall_mat,pose*Vector3(x-.96,1.948,-.176),
					pose*Vector3(x+.06,1.005,-.42),Color("ffdda9"),.91 if j<2 else 1.53,3.72,59.,.052,
					back,1.96,pose.basis.y)

# Windows that turn the corner towards the lift. Return the same centre
# and width to the geometry, the rain map and the reflections on the road.
static func night_bays() -> Array:
	var bays: Array = []
	for kind in ["noodle","arcade","seeds","wash","velvet","stack","parts"]:
		var e: Array = PLAN[kind][0]
		var half_w: float = SIZE[kind].x*.5
		var depth: float = SIZE[kind].y
		var style := 0 if kind in ["noodle","seeds"] else (1 if kind in ["arcade","wash","parts"] else 2)
		# Only the fixed panes outside the entry and the sliding window.
		for side:float in [-1.,1.]:
			var span := half_w-3.04
			bays.append([e[0]+side*(2.59+span*.5),e[1],BACK,span,style,false])
		if kind not in ["noodle","seeds","arcade","velvet"]:continue
		var outward:float = -signf(e[0])
		var run := (depth-.58)/4.
		for i in 4:
			var face := style
			if i==2:face=(style+2)%3
			bays.append([e[0]+outward*half_w,e[1]+.29+run*(i+.5),outward*PI*.5,run,face,true])
	return bays

func _evening_market(loading = null):
	var batches := [[],[],[]]
	var hoods := []
	for bay in night_bays():
		var pose:=street(bay[0],bay[1],bay[2]).scaled_local(Vector3(bay[3]/3.4,1.,1.))
		batches[bay[4]].append(pose)
		if bay[5]:hoods.append(pose)
	var lights:=[ [Vector3(-.81,2.28,.72),3.4,Color("ffbd76"),2.8],
			[Vector3(.84,1.54,.60),2.86,Color("ffdfae"),2.26] ]
	for i in 3:
		var lit:=art_mat(lights,{"wear":.22,"grime":.23,"display_case":i,
				"shop_print":preload("res://assets/ui/prints/counter.png")})
		if loading: await loading.step()
		var f:=Forge.new(loading,"night_window_%d"%i)
		if not f.is_cached():
			NightRow.window(f,i)
			sign_(f,[BOWLS,HOTCOLD,POURED][i],Vector3(.94,2.39,.265),Vector2(1.03,.515),Basis.IDENTITY,1.05)
		var fabrics:=[]
		for j in batches[i].size():
			fabrics.append(Color((j%4)/3.,0.,0.,0.))
		Forge.many(root,"NightWindow%d"%i,f.mesh(),lit,batches[i],fabrics,170.,true,0.,24.,&"street_reflector")
		for pose:Transform3D in batches[i]:
			# A warm downlight under the eave grazing the merchandise.
			# The lacquered backing is the main secondary reflector.
			Task.mount(root,lit,pose*Vector3(-1.14,2.237,.971),pose*Vector3(.03,1.242,.17),
				Color("ffd09b"),.73,3.86,56.,.042,Color("b86139"),1.86,pose.basis.z.normalized())
	var roof:=Forge.new()
	NightRow.hood(roof)
	Forge.many(root,"CopperHoods",roof.mesh(),art_mat([]),hoods,[],178.,true,0.,240.)
	var crest:=Forge.new()
	NightRow.gallery(crest)
	sign_(crest,CROSS,Vector3(0,5.34,.16),Vector2(4.22,2.11),Basis.IDENTITY,1.35)
	var stands:=[]
	for e in PLAN["stalls"]:
		if absf(e[0])<100.:stands.append(street(e[0],e[1],e[2]))
	Forge.many(root,"ExchangeHall",crest.mesh(),art_mat([]),stands,[],186.,true,0.,75.,&"street_reflector")

# Roof frames use the same local basis as the shops, with their backs and
# electrical boxes visible from the elevated line. The poster faces +Z.
func _roof_frame(f: Forge, front: Transform3D, width: float, angle: float) -> Transform3D:
	var height := width*.50
	var sill := 5.59
	var mount := front*Transform3D(Basis(Vector3.UP,angle),Vector3(0,0,-4.48))
	var face := Vector3(0,sill+height*.5,.0)
	f.at = mount
	f.paint(Color(.12,.15,.17),.49,.51)
	f.bevel(face-Vector3.BACK*.204,Vector3(width+.28,height+.28,.36),Basis.IDENTITY,.048)
	f.paint(Color(.38,.405,.426),.37,.64)
	for side in [-1.,1.]:
		f.box(face+Vector3(0,side*(height*.5+.085),-.04),Vector3(width+.38,.114,.19))
		# End the side rails at the inside edge of the top and bottom bars.
		f.box(face+Vector3(side*(width*.5+.087),0,-.04),Vector3(.115,height+.056,.19))
		var x:float=side*width*.298
		f.bevel(Vector3(x,3.91,-.25),Vector3(.85,.25,.79))
		f.bevel(Vector3(x,3.91,-2.22),Vector3(.85,.25,.79))
		f.box(Vector3(x,4.7,-.25),Vector3(.29,1.57,.30))
		f.box(Vector3(x,face.y,-.47),Vector3(.19,height+.14,.19))
		f.rod(Vector3(x,4.02,-2.22),Vector3(x,face.y+height*.34,-.48),.107,.107,8)
		f.rod(Vector3(x,4.02,-2.22),Vector3(x,5.43,-.31),.075,.075,7)
		f.box(face+Vector3(0,side*height*.32,-.426),Vector3(width,.11,.102))
	f.paint(Color(.21,.26,.29),.38,.42)
	f.bevel(face+Vector3(0,-height*.17,-.54),Vector3(1.14,.79,.42))
	f.paint(Color(.12,.10,.086),.55,.23)
	f.pipe([face+Vector3(.35,-height*.21,-.71),Vector3(.35,sill-.31,-.46),Vector3(width*.30,sill-.47,-.45),Vector3(width*.30,4.,-.45)],.044,6)
	return mount.translated_local(face)

# The walk-in shop shells have a 3.8 m roof. Keep all brackets above the
# moving doors and mount each blade on the corner facing the tram approach.
static func awning_depth(kind:String)->float:
	return 2.25 if kind in ["noodle","arcade","seeds"] else 1.68

# The near fittings follow the shop frame and the same gutter line used
# by the rain mask. The sliding window stays clear.
static func _noodle_canopy(width: float, lip: float) -> ArrayMesh:
	var f := Forge.new()
	var zinc := Color("424b55")
	var copper := Color("bc7544")
	var edge := width * .5 - .105
	# Recess the timber lining between the steel fascia and the window heads.
	f.paint(Color("6c3926"), .58, .04, 0., Forge.TIMBER)
	for i in 10:
		var z := .14 + (lip - .6) * (i + .5) / 10.
		var underside := 3.56 + (lip * .5 - .12 - z) * .121 - .109
		f.box(Vector3(0, underside, z), Vector3(width - .15, .044, (lip - .6) / 10. - .008), Basis(Vector3.RIGHT, .12))
	f.paint(zinc, .4, .62)
	f.box(Vector3(0, 3.203, lip), Vector3(width, .024, .22))
	f.paint(copper, .34, .68)
	f.box(Vector3(0, 3.488, lip + .104), Vector3(width, .049, .046))
	for side: float in [-1., 1.]:
		var x := side * edge
		# Two bolted outriggers carry the trough back to the corner posts.
		f.paint(zinc, .39, .58)
		f.bevel(Vector3(x, 3.03, .159), Vector3(.18, 1.03, .092))
		f.box(Vector3(x, 3.263, lip * .5), Vector3(.116, .12, lip))
		f.rod(Vector3(x, 2.65, .21), Vector3(x, 3.22, lip - .12), .049, .039, 8)
		for h in [2.59, 2.79, 3.13, 3.405]:
			f.rod(Vector3(x, h, .201), Vector3(x, h, .237), .028, .028, 6)
		# The return pipe runs beside the bracket and empties through the plinth.
		var drain := x + side * .145
		f.paint(copper, .37, .72)
		f.pipe([Vector3(drain, 3.26, lip), Vector3(drain, 3.11, lip - .06),
			Vector3(drain, 2.96, .36), Vector3(drain, 2.85, .26),
			Vector3(drain, .24, .26), Vector3(drain, .14, .14)], .049, 10)
		f.paint(zinc, .46, .48)
		for h in [.34, 1.54, 2.74]:
			f.rod(Vector3(drain, h - .033, .26), Vector3(drain, h + .033, .26), .062, -1., 10)
			f.box(Vector3(drain, h, .17), Vector3(.07, .045, .138))
		# Clamp the pendant cords to the underside of the lighting track.
		for j in 3:
			var socket := Vector3(side * (width * .5 - .85 - j * .81), 3.16, lip - .22)
			f.rod(socket, socket - Vector3.UP * .085, .056, .031, 10)
	# A short split curtain marks the entrance from either direction.
	# The fabric hangs above the 2.3 m clear opening, inside the drip edge.
	var centre := -1.1
	f.paint(DARK, .38, .52)
	f.rod(Vector3(centre - 1.1, 3.01, 1.22), Vector3(centre + 1.1, 3.01, 1.22), .025)
	for side: float in [-1., 1.]:
		var end := Vector3(centre + side * 1.045, 3.01, 1.22)
		f.rod(end, end + Vector3.UP * .50, .017)
	for j in 4:
		_curtain(f, centre + (j - 1.5) * .504, j)
	# The sill sits ahead of the moving door. Recess the nonslip
	# insert between thin steel edges without changing the walk plane.
	f.paint(zinc, .39, .65)
	f.bevel(Vector3(centre, .006, .366), Vector3(1.91, .022, .455), Basis.IDENTITY, .006)
	f.paint(DARK, .79, .06)
	f.box(Vector3(centre, .018, .369), Vector3(1.82, .006, .349))
	f.paint(Color("989496"), .38, .68)
	for rib in 7:
		f.box(Vector3(centre, .022, .224 + rib * .048), Vector3(1.75, .005, .009))
	for side: float in [-1., 1.]:
		var jamb := centre + side * 1.05
		f.paint(copper, .39, .63)
		f.bevel(Vector3(jamb, .193, .17), Vector3(.121, .37, .065), Basis.IDENTITY, .009)
		f.paint(zinc, .47, .59)
		f.rod(Vector3((edge + .145) * side, .14, .061), Vector3((edge + .145) * side, .14, .166), .096, .081, 10)
		f.paint(Color("ffbd77"), .42, .03, .88)
		f.box(Vector3(jamb, .312, .204), Vector3(.081, .021, .009))
	return f.mesh()

# Each tab hangs from a straight rail. The weave, hem and printed spot
# use the same curved surface so the print follows the folds obliquely.
static func _curtain(f: Forge, x: float, tab: int) -> void:
	var h := .52 + .017 * sin(tab * 4.)
	var red := Color("83281d") if tab in [1, 2] else Color("6f2019")
	var ivory := Color("ffdfa4")
	var columns := 20
	var cuts := [0., .16, .38, .61, .88, .914, 1.]
	for side: float in [1., -1.]:
		for row in cuts.size() - 1:
			var start := f._pos.size()
			f.paint(ivory if row == 4 else red, .88)
			for col in columns + 1:
				var u := float(col) / columns - .5
				for v: float in [cuts[row], cuts[row + 1]]:
					_cloth_vertex(f, x, u, v, h, tab, side, .0)
				if col == 0: continue
				var a := start + (col - 1) * 2
				_join_cloth(f, a, side)
		# The cream spot matches the short curtains above the bowl display.
		f.paint(ivory, .83)
		var first := f._pos.size()
		for i in 9:
			var u := (i - 4) * .05
			var dh := sqrt(maxf(.04 - u*u, 0.)) * .485 / h
			for v: float in [.433 - dh, .433 + dh]:
				_cloth_vertex(f, x, u, v, h, tab, side, .002)
			if i == 0: continue
			var k := first + 2 * (i - 1)
			_join_cloth(f, k, side, i > 1, i < 8)

static func _join_cloth(f: Forge, a: int, side: float, left := true, right := true) -> void:
	if left: f._idx.append_array(PackedInt32Array([a, a+2, a+1] if side > 0. else [a, a+1, a+2]))
	if right: f._idx.append_array(PackedInt32Array([a+1, a+2, a+3] if side > 0. else [a+1, a+3, a+2]))

static func _cloth_vertex(f: Forge, x: float, u: float, v: float, h: float, tab: int, side: float, lift: float) -> void:
	var phase := u * TAU * 2.5 + tab * 1.72
	var wave := .018 * sin(phase) + .009 * sin(phase * .4)
	var slope := .018 * TAU * 2.5 * cos(phase) + .009 * TAU * cos(phase * .4)
	var point := Vector3(x + u * .485, 3.018 - v * (h + wave * .43), 1.22 + v * (wave + .043 * v))
	var normal := Vector3(-v * slope / .485, (wave + .086 * v) / h, 1.).normalized() * side
	f._v(point + normal * lift, normal, Vector2(u * .485, -v * h), Exchange.TEXTILE)

func _market_fronts(loading = null):
	var f := Forge.new(loading,"market_awnings")
	var noodle_fronts := []
	var shop_art := {"noodle":[NOODLE,Color(1.,.43,.17)],"wash":[WASH,Color(.26,.85,1.)],"parts":[PARTS,Color(1.,.68,.25)],
		"seeds":[SEEDS,Color(.46,1.,.68)],"clinic":[CLINIC,COOL],"arcade":[ARCADE,Color(1.,.34,.53)],
		"stack":[STACK,WARM],"velvet":[VELVET,Color(1.,.43,.31)],"tower":[CLOUD,COOL]}
	for kind in shop_art:
		var tint: Color = shop_art[kind][1]
		var cell: int = shop_art[kind][0]
		var power := .84 if kind=="noodle" else 1.52
		for e in PLAN[kind]:
			if absf(e[0])>120.: continue
			var w: float = SIZE[kind].x-.52
			f.at = street(e[0],e[1],e[2])
			var corner := signf(e[0])*(w*.5-.84)
			var lip := awning_depth(kind)
			if kind == "noodle": noodle_fronts.append(f.at)
			f.paint(Color(.21,.24,.27),.35,.55)
			f.box(Vector3(0,3.56,lip*.5-.12),Vector3(w,.18,lip+.3),Basis(Vector3.RIGHT,.12))
			# A folded end cap sits outside the sloping roof's side face.
			f.box(Vector3(0,3.36,lip),Vector3(w+.04,.30,.19))
			for j in 5:
				var x := (w-.48)*(j*.25-.5)
				f.rod(Vector3(x,3.79,-.07),Vector3(x,3.43,lip),.062,.062,6,false)
			f.paint(tint,.37,0.,2.75)
			f.box(Vector3(0,3.34,lip+.1),Vector3(w-.12,.074,.035))
			for j in 4:
				var x := (j-1.5)*w*.25
				f.box(Vector3(x,3.265,lip-.3),Vector3(w*.21,.20,.16))
			# A larger projecting lightbox, readable obliquely from the street.
			f.paint(DARK,.38,.52)
			f.box(Vector3(corner,4.24,.015),Vector3(.18,1.61,.22))
			blade_sign(f,cell,Vector3(corner,4.43,1.82),Vector2(2.75,1.38),power)
			sign_(f,cell,Vector3(-corner*.34,4.42,.16),Vector2(3.64,1.65),Basis.IDENTITY,power)
			f.paint(STEEL,.32,.6)
			for s in [-1.,1.]:
				f.box(Vector3(-corner*.34+s*1.46,3.75,-.045),Vector3(.11,.68,.21))
			if kind in ["noodle","seeds","velvet"]:
				for s in [-1.,1.]:
					for j in 3:
						lantern(f,Vector3(s*(w*.5-.85-j*.81),2.63,lip-.22),.225,tint,2.)
			for side in [-1., 1.]:
				var x: float = side * w * .21
				var light := tint.lerp(Color.WHITE, .26)
				lamps.mount(2, f.at, Vector3(x,3.11,lip-.32), Vector3(x-side*.78,.46,.48),
					light, 4.38, 6.9, 57., .097, .072)
			# A broad reflection from the lightbox onto wet stone, clear of
			# the roof. The lamp over the door stays on the interior side.
			lamps.mount(2, f.at, Vector3(-corner*.34,4.13,lip+.26), Vector3(0,0,lip+2.22),
				tint.lerp(Color.WHITE,.13), 6.65, 9.4, 59., .139, .12)
	f.place(root,"MarketAwnings",art_mat([]),248.,true,loading).layers |= RingCity.StreetLights.MIRROR
	var trim := _noodle_canopy(SIZE.noodle.x - .52, awning_depth("noodle"))
	Forge.many(root, "NoodleEaves", trim, art_mat([], {"wear": .22}), noodle_fronts, [], 56., true, 0., 32.)
	# Each shop's first address is the flagship on the approach to the
	# station. Face the two near panels diagonally into the crossing.
	var frames := Forge.new(loading,"market_sign_frames")
	for item in [["noodle",10.45,-.77,0],["parts",12.8,-.95,1],["arcade",11.6,-.28,2],["velvet",10.2,.11,3]]:
		var address: Array = PLAN[item[0]][0]
		var front := street(address[0],address[1],address[2])
		var pose := _roof_frame(frames,front,item[1],item[2])
		Campaign.billboard(root,pose,item[1],item[1]*.5,item[3])
	# Keep the mechanical supports present until all four faces have faded.
	frames.place(root,"MarketSignFrames",art_mat([]),396.,false,loading)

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
	# Ground contact for the actual plinths, independent of the larger
	# collision boxes. Half-width, half-depth, corner radius and strength.
	const FOOTPRINTS := {
		"vending": Color(3.08,.41,.06,.51),
		"column": Color(.95,.95,.95,.56),
		"bench": Color(1.04,1.04,1.04,.43),
		"cart_food": Color(1.09,.52,.28,.31)
	}
	var contacts := []
	var outlines := []
	var spots := {"vending":[[8.6,379.5,-PI*.5],[-32.,412.,0.],[53.,414.,0.],[-96.,381.,BACK],[128.,410.,0.],[-160.,447.,BACK],[196.,381.,BACK]],
		"column":COLUMN_SPOTS,
		"bench":[[-35.,352.,.4],[25.,364.,1.2],[-61.,357.,2.],[56.,349.,.2],[84.,378.,2.6],[-92.,352.,1.],[-128.,358.,.1],[122.,351.,2.2],[-24.,501.,.5],[22.,504.,1.8],[62.,499.,.9],[-70.,505.,2.4],[-112.,497.,.3],[108.,503.,1.4],[-170.,352.,.7],[178.,358.,2.],[32.,500.,.2],[-46.,474.,1.1],[84.,499.,2.7]],
		"cart_food":[[14.6,352.,-1.2],[-37.,377.,2.9],[68.,366.,3.3],[-88.,372.,2.8],[40.,484.,.3],[-12.,466.,.1],[150.,366.,3.]]}
	for kind in spots:
		var got: Array = callv(kind,[])
		var at := []
		var shape: Color = FOOTPRINTS[kind]
		for e in spots[kind]:
			if kind=="bench" and e[0]==25.:continue
			var f := street(e[0],e[1],e[2])
			at.append(f)
			var foot := f.translated_local(Vector3(0,.006,-.42 if kind=="vending" else 0.))
			if kind=="column" and e[0]==-9.5: _real_lamp(f*Vector3(.9,2.86,-1.),WARM)
			contacts.append(foot.scaled_local(Vector3(shape.r+.84,1.,shape.g+.84)))
			outlines.append(shape)
			for q in got[4]: steam.append([f*Transform3D(Basis.from_scale(Vector3.ONE*.6),q),.9])
			if kind in ["column","bench","cart_food"]:
				arch.frame = f
				arch.block(Vector3(0,got[2].y*.5,0),got[2])
				arch.frame = Transform3D.IDENTITY
			else: _solid(f,got[2])
		var finish := art_mat(got[1])
		if kind=="column":
			finish.set_shader_parameter("wear",.60)
			finish.set_shader_parameter("grime",.61)
			finish.set_shader_parameter("lamp_soft",.18)
		Forge.many(root,kind.capitalize(),got[0],finish,at,[],260.,true)
		if kind!="bench": continue
		var tree: Array = Garden.tree(3,7)
		var stood := []
		for i in at.size(): stood.append(at[i]*Transform3D(Basis(Vector3.UP,i*1.9).scaled(Vector3.ONE*(1.02+.12*sin(i*2.))),Vector3(0,.55,0)))
		Forge.many(root,"BenchTrunks",tree[0],Mats.sm("relay_prop",{"wear":0.,"grime":.8,"air":1.}),stood,[],260.)
		Forge.many(root,"BenchLeaves",tree[1],Garden.Canopy.material({"fill":Color(.13,.12,.24)}),stood,[],260.)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2,2)
	Forge.many(root,"StreetContacts",plane,Mats.sm("relay_street_contact"),contacts,outlines)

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
	var cloud_lamps := [[Vector3(0,3.,14.),26.,Color(.35,.85,1.),2.2],[Vector3(0,3.,-14.),26.,Color(.35,.85,1.),2.2],[Vector3(14.,3.,0),26.,Color(.35,.85,1.),2.2],[Vector3(-14.,3.,0),26.,Color(.35,.85,1.),2.2],
		[Vector3(0,62.,16.),34.,WARM,2.],[Vector3(0,62.,-16.),34.,WARM,2.],[Vector3(16.,86.,0),34.,Color(.5,.8,1.),2.],[Vector3(-16.,86.,0),34.,Color(.5,.8,1.),2.]]
	var here := street(-118.,466.)
	var mi := f.place(root,"Cloudworks",art_mat(cloud_lamps,{"lamp_soft":.012}))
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
		# Keep the handrails and their open returns in the light pass.
		# Small batches let the shadow frustum reject distant balcony rows.
		Forge.many(root,"Cliff"+kind.capitalize().replace(" ",""),got[0],art_mat(got[1]),at[kind],[],560.,kind=="balconies",0.,96.)
	var quad := QuadMesh.new()
	quad.size = Vector2(21.8,11.8)
	Forge.many(root,"MediaWalls",quad,Mats.sm("relay_media",SHOP_PHOTOS),quads,custom,1200.)

func _haze(at: Transform3D, size: Vector3, density: float, tint: Color):
	# Local steam from the existing vents. Keep broad sources dilute so
	# the market remains legible through the railings across the street.
	var amount:=minf(density,.013 if size.x>34. else .021)
	var v:=preload("res://scripts/local_air.gd").pocket(root,Vector3.ZERO,size,amount,tint,2.,at.origin.z*.08)
	v.transform = at
	v.add_to_group(&"relay_medium_fog")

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
