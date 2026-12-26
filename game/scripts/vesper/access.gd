extends RefCounted
## One byte per block, 0 for a plaza or a private block, otherwise 1 + lot.
## The street mesh, prompts and walkable rooms all use this same allocation.
const Plan = preload("res://scripts/vesper/plan.gd")
const ROW := 2*Plan.LIMIT
const WIDTH := Plan.LOT
const DEPTH := WIDTH*.5
const DOOR := 1.6
const HEIGHT := 3.25
const BASE := .12
const TITLES := ["Ion Exchange", "Kiln Works", "Northstar", "Lucid House", "Iris Court", "Brass Arcade"]
const DISTRICT_WORDS := [
	["Argon","Prism","Cobalt","Quartz","Ionic","Helix","Radial","Lumen","Faraday"],
	["Anvil","Coal","Relay","Anchor","Cinder","Jetty","Iron","Barge","Steam"],
	["Apex","Solar","Vertex","Crown","Zenith","Orbital","Astra","Nimbus","Ice"],
	["Echo","Pulse","Dusk","Lilac","Ultrav","Plasma","Mirage","Haze","Velvet"],
	["Reed","Canopy","Bloom","Aster","Moss","Cedar","Willow","Fern","Laurel"],
	["Copper","Ninth","Ochre","Silk","Jade","Amber","Bell","Opal","Gold"],
]
const BUILDINGS := ["Hall","Tower","House","Centre","Point","Court","Gate","Place","Plaza"]
static var _permits := PackedByteArray()

static func _index(c: Vector2i) -> int:
	return (c.y+Plan.LIMIT)*ROW+c.x+Plan.LIMIT

static func _allocate() -> void:
	# Five developed blocks contain twenty towers. Give four of those
	# blocks a public entrance, reserving the first corner at every stop.
	_permits.resize(ROW*ROW)
	var group: Array[Vector2i] = []
	for y in range(-Plan.LIMIT,Plan.LIMIT):
		for x in range(-Plan.LIMIT,Plan.LIMIT):
			var cell := Vector2i(x,y)
			if Plan.square(cell): continue
			group.append(cell)
			_permits[_index(cell)] = 1 if Plan.STOPS.has(cell) else 1+posmod(hash(cell),4)
			if group.size() == 5:
				_skip_one(group)
				group.clear()
	if group.size() >= 3: _skip_one(group)

static func _skip_one(group: Array[Vector2i]) -> void:
	var skip := posmod(hash(Vector2i(group[0].y,group[0].x)),group.size())
	if Plan.STOPS.has(group[skip]): skip = (skip+1)%group.size()
	_permits[_index(group[skip])] = 0

static func public_corner(cell: Vector2i) -> int:
	if not Plan.valid(cell): return -1
	if _permits.is_empty(): _allocate()
	return _permits[_index(cell)]-1

static func is_open(cell: Vector2i, corner: int) -> bool:
	return corner >= 0 and public_corner(cell) == corner

static func side(cell: Vector2i, corner: int) -> int:
	if Plan.STOPS.has(cell) or hash(Vector3i(cell.x,cell.y,corner+27))%2 == 0:
		return 1 if corner&1 else 3
	return 0 if corner&2 else 2

static func address(cell: Vector2i, corner: int) -> String:
	return "%03d-%03d %s" % [cell.x+Plan.LIMIT,cell.y+Plan.LIMIT,"ABCD"[corner]]

static func title(cell: Vector2i) -> String:
	var district := Plan.district(cell)
	if cell == Plan.STOPS[district]: return TITLES[district]
	# Different stems for all nine blocks in the nearby entrance index.
	var i := posmod(cell.x+3*cell.y,9)
	return DISTRICT_WORDS[district][i]+" "+BUILDINGS[posmod(hash(cell),BUILDINGS.size())]

static func centre(corner: int) -> Vector3:
	return Vector3(139.5 if corner&1 else 52.5,0.,139.5 if corner&2 else 52.5)

static func entry(cell: Vector2i, corner: int) -> Transform3D:
	var axes := Basis(Vector3.UP,side(cell,corner)*PI*.5)
	return Transform3D(axes,centre(corner)+axes.z*DEPTH+Vector3.UP*BASE)

static func level_y(level: int) -> float:
	return 0. if level == 1 else 9.+4.*(level-2)
