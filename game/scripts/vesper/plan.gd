extends RefCounted
## Coordinates in this file are persistent block addresses, never render positions.
const BLOCK := 192
const LIMIT := 192
const MID := BLOCK * .5
const CENTRE := Vector3(MID,0.,MID)
const LOT := MID-19.
const LAMPS := [-76.,-52.,-24.,24.,52.,76.]
const HALF := BLOCK * LIMIT
const NAMES := ["Glass Market", "Kiln Harbour", "Zenith", "Afterglow", "Rain Gardens", "Old Brass"]
const INK := [Color("42efff"), Color("ff8135"), Color("a3c8ff"), Color("fd61c2"), Color("3df7ae"), Color("ffca6b")]
const STOPS := [Vector2i(0,0), Vector2i(-117,80), Vector2i(59,-116),
	Vector2i(117,60), Vector2i(-109,-96), Vector2i(4,144)]

static func spawn_at(stop: Vector2i) -> Vector3:
	# Both arrivals are on asphalt, below the raised pavements.
	return Vector3(6.2,.003,65.) if stop == STOPS[0] else Vector3(7.54,.003,16.)

static func landmark(i: int) -> Vector2:
	# Main sculpture in the plaza one block north of the district gate.
	return Vector2(STOPS[i]) * BLOCK + Vector2(MID,-MID)

static func valid(c: Vector2i) -> bool:
	return c.x >= -LIMIT and c.x < LIMIT and c.y >= -LIMIT and c.y < LIMIT

static func cell_at(local: Vector3, origin: Vector2i) -> Vector2i:
	return origin + Vector2i(floori(local.x / BLOCK), floori(local.z / BLOCK))

static func offset(c: Vector2i) -> Vector3:
	return Vector3(c.x * BLOCK, 0.0, c.y * BLOCK)

static func district(c: Vector2i) -> int:
	var p := Vector2(c) + Vector2(0.5, 0.5)
	# Displace the catchment boundaries to give neighbourhoods irregular edges.
	p += Vector2(sin(p.y * .062) * 10.0 + sin(p.x * .027) * 17.0,
		cos(p.x * .071) * 12.0 + sin(p.y * .043) * 8.0)
	var closest := INF
	var id := 0
	for i in STOPS.size():
		var distance := p.distance_squared_to(Vector2(STOPS[i]))
		if distance < closest:
			closest = distance
			id = i
	return id

static func arterial(c:Vector2i,d:int)->bool:
	# East-west boulevards and alternating north-south avenues take four
	# lanes. Even columns keep access to the kerbside charging stands.
	return d%2==0 or posmod(c.x,2)==1

static func express_x(x:int)->bool:
	if absi(x)>=LIMIT-1:return false
	for stop:Vector2i in STOPS:
		if absi(x-stop.x-1)<4:return x==stop.x+1
	return posmod(x,8)==1

static func express_z(z:int)->bool:
	if absi(z)>=LIMIT-1:return false
	for stop:Vector2i in STOPS:
		if absi(z-stop.y-1)<4:return z==stop.y+1
	return posmod(z,8)==1

static func exchange(c:Vector2i)->bool:
	return express_z(c.y) and express_x(c.x)

# A complete straight span, clear of both the upstream decision gantry
# and the downstream merge. Never flare a shoulder across a junction.
static func refuge(c:Vector2i)->bool:
	if not express_x(c.x) or c.y%2!=0 or absi(c.y)>=LIMIT-2:return false
	for offset_z in range(-1,3):
		if express_z(c.y+offset_z):return false
	return true

# Leave a full downstream block beyond each merge. A level-changing
# distributor and an express flyover cannot take the same outside shoulder.
static func braid(c:Vector2i)->bool:
	if not exchange(c) or c.x<3-LIMIT or c.x>LIMIT-3 or c.y<2-LIMIT or c.y>LIMIT-2:return false
	return transfer(c+Vector2i.RIGHT)<0 and transfer(c+2*Vector2i.LEFT)<0

static func feeder(c:Vector2i)->int:
	# A second pair of blocks beside the interchange takes local traffic
	# onto and off the express, always at the kerbside of an arterial.
	if not express_z(c.y):return -1
	var x:=c.x if posmod(c.x,2)==1 else c.x-1
	if absi(x)>LIMIT-5 or express_x(x) or express_x(x+1) or express_x(x+2):return -1
	if not (express_x(x-2) or express_x(x-1)):return -1
	return 3 if c.x==x else 4

static func flyover(c:Vector2i)->int:
	if exchange(c+Vector2i.DOWN):return 15
	if exchange(c+Vector2i.RIGHT):return 16
	return -1

# The local distributor loses and gains a lane in successive blocks.
# Reserve both windows as a pair, never across a spiral or another junction.
static func transfer(c:Vector2i)->int:
	if not express_z(c.y):return -1
	var first:=c if express_x(c.x+4) else c+Vector2i.LEFT
	if not express_x(first.x+4) or not valid(first):return -1
	for x in [first,first+Vector2i.RIGHT]:
		if exchange(x) or flyover(x)>=0 or feeder(x)>=0:return -1
	return 17 if c==first else 18

static func square(c: Vector2i) -> bool:
	if exchange(c) or feeder(c)>=0 or flyover(c)>=0 or transfer(c)>=0:return true
	# Six main concourses, with smaller public squares breaking up the skyline.
	for stop: Vector2i in STOPS:
		if c == stop + Vector2i(0,-1): return true
		if (c - stop).length_squared() < 9: return false
	return posmod(hash(c), 19) == 4

static func lod(delta: Vector2i) -> int:
	var radius := maxi(absi(delta.x), absi(delta.y))
	return 0 if radius <= 2 else (1 if radius <= 5 else 2)
