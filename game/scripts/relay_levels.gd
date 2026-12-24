extends RefCounted
## Single source of station addresses. The four residential streets share
## the same arc length and have separate origins for their local gravity.
const IDS:=["conc","gal","trade","home","tide","mesa","aurora"]
const DECK:=["D0","D1","M2","R3","R4","R5","R6"]
const TITLES:=["CONCOURSE","DOCK CONTROL","TRADE CANYON","CEDAR RISE","TIDEGLASS","EMBER MESA","AURORA VALE"]
const HUE:=[Color("ffa55e"),Color("7edaff"),Color("ff8ca1"),Color("79edb9"),Color("69e3ef"),Color("ffac72"),Color("b8baff")]
const PITCH:=230.
const GATE_X:=109.3
const LANDINGS:=[-205.,-155.,-48.26,191.64,421.64,651.64,881.64]

static func label(deck:int)->String:
	return DECK[deck]+"   /   "+TITLES[deck]

static func shift(deck:int)->Vector3:
	return Vector3.UP*maxi(deck-3,0)*PITCH

static func nearest(y:float)->int:
	var best:=0
	for j in LANDINGS.size():
		if absf(y-LANDINGS[j])<absf(y-LANDINGS[best]):best=j
	return best

static func entrance(deck:int)->Vector3:
	if deck==0:return Vector3(61.,-205.,199.)
	if deck==1:return Vector3(93.,-155.,199.)
	return Vector3(GATE_X,LANDINGS[deck],333. if deck==2 else 304.)

# The two rows of residential entrances are offset by half an alley.
# Route through both gaps, then keep the marker inside the link to the landing.
static func to_atrium(deck:int,p:Vector3)->Vector3:
	var y:float=LANDINGS[deck]
	if deck<2:
		if p.x<entrance(deck).x-2. or absf(p.z-199.)>3.5:return entrance(deck)
	elif deck==2:
		if p.z>349. or absf(p.x-GATE_X)>3.5:return Vector3(GATE_X,y,346.)
	else:
		if p.z>369. or (p.z>347. and absf(p.x-102.46)>2.):return Vector3(102.46,y,367.)
		if p.z>344.5:return Vector3(102.46,y,343.)
		if p.z>339. and absf(p.x-GATE_X)>1.4:return Vector3(GATE_X,y,343.)
		if p.z>=307.:return entrance(deck)
	return Vector3(GATE_X,y,199.)

static func atrium(p:Vector3)->bool:
	if p.y< -209. or p.y>908.:return false
	if p.z>103. and p.z<208. and p.x>103. and p.x<328.:return true
	if p.y< -180. and p.x>64. and p.x<105. and absf(p.z-199.)<4.:return true
	if p.y> -60. and absf(p.x-GATE_X)<6. and p.z>=207. and p.z<(330. if p.y<0. else 300.):return true
	return false

# West entrances share the transfer promenade's alignment on D0 and D1.
static func west(p:Vector3)->int:
	if p.z<99. or p.z>212. or p.x< -511.:return -1
	if p.x> -124. and absf(p.z-199.)>4.5:return -1
	if p.x< -64. and p.y>= -209. and p.y< -157.:return 0
	if p.x< -100. and p.y>= -157. and p.y< -108.:return 1
	return -1
