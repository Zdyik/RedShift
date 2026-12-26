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
	return Vector3(6.2,.003,65.) if stop == STOPS[0] else Vector3(6.,.003,4.)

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

static func square(c: Vector2i) -> bool:
	# Six main concourses, with smaller public squares breaking up the skyline.
	for stop: Vector2i in STOPS:
		if c == stop + Vector2i(0,-1): return true
		if (c - stop).length_squared() < 9: return false
	return posmod(hash(c), 19) == 4

static func lod(delta: Vector2i) -> int:
	var radius := maxi(absi(delta.x), absi(delta.y))
	return 0 if radius <= 2 else (1 if radius <= 5 else 2)
