extends RefCounted
## All routes are tied to the city's permanent 192 m grid. The camera
## chooses the visible section, never the phase of a flight.
const Plan = preload("res://scripts/vesper/plan.gd")
const PITCH := 13. * Plan.BLOCK
const REACH := 1190.
const EW := 0
const NS := 1
const SHIP := 2

var axis: int
var address: Vector2i
var variant: int
var phase: float
var direction: float
var speed: float
var station := -1
var altitude: float
var radius: Vector2

# Each stop has two crossing routes. Suppress redundant nearby lines, so
# flight frequency does not jump merely because a district boundary moved.
static func lane(which: int, line: int) -> bool:
	if absi(line) >= Plan.LIMIT: return false
	for stop: Vector2i in Plan.STOPS:
		var cross_street := stop.y if which == EW else stop.x
		if absi(line-cross_street) <= 2: return line == cross_street
	return posmod(line,4) == (1 if which==EW else 2)

static func corridor(which: int, line: int):
	var leg = new()
	leg.axis = which
	var key := hash(Vector3i(which, line, 9183))
	leg.address = Vector2i(0,line) if which == EW else Vector2i(line,0)
	leg.variant = (key>>6)&3
	leg.direction = -1. if key&16 else 1.
	leg.speed = (24. + (key%10)) * leg.direction
	leg.phase = PITCH * float((key>>9)&1023) / 1024.
	# The street grid passes beside cable masts. Keep the two routes
	# vertically separated even at the extrema of both climb cycles.
	leg.altitude = (143. if which==EW else 174.) + float((key>>5)%4)
	for i in Plan.STOPS.size():
		var stop: Vector2i = Plan.STOPS[i]
		if (stop.y if which==EW else stop.x) != line: continue
		leg.station = i
		leg.address = stop
		leg.variant = (i + which*2)%4
		leg.direction = 1. if (i+which)%2==0 else -1.
		leg.speed = (23. + 2.*((i+which)%4))*leg.direction
		# Arrivals from either end of the concourse pass in sequence.
		leg.phase = (96. if which==EW else -96.) - leg.speed*(6. + 14.*which + i*1.7)
		break
	return leg

# The gate has one open block. Freight junctions have two contiguous
# open blocks (exchange plus its western approach), allowing a longer run.
static func circuit(cell: Vector2i, gate: int):
	var leg = new()
	leg.axis = SHIP
	leg.address = cell
	leg.station = gate
	var key := hash(Vector3i(cell.y,4732,cell.x))
	leg.direction = -1. if key&16 else 1.
	leg.variant = (key>>7)%3 if gate<0 else gate%3
	leg.phase = TAU*float((key>>10)&1023)/1024. if gate<0 else -.94 + gate*1.92
	leg.radius = Vector2(139.,54.) if gate<0 else Vector2(57.,52.)
	leg.altitude = 214.+float((key>>8)%52) if gate<0 else [222.,204.,249.,211.,203.,208.][gate]
	leg.speed = leg.direction * TAU / (float(122 + key%24) if gate<0 else float(77 + key%20))
	return leg

func _dirigible(t: float, base: Vector3) -> Transform3D:
	var a := phase + speed*t
	var ca := cos(a)
	var sa := sin(a)
	var y := altitude + 3.1*sin(2.*a+.3) + .39*sin(7.*a)
	var pos := Vector3((0. if station<0 else Plan.MID) + radius.x*ca, y, Plan.MID + radius.y*sa)
	var course := Vector3(-radius.x*sa, 2.1*cos(2.*a+.3), radius.y*ca)*direction
	var roll := .018*direction + .012*sin(a*5. + phase)
	var frame := Basis.looking_at(course.normalized(),Vector3.UP)
	return Transform3D(frame * Basis(Vector3.BACK,roll), base+pos)

func pose(t: float, origin: Vector2i, eye: Vector3) -> Transform3D:
	var base := Plan.offset(address-origin)
	if axis == SHIP: return _dirigible(t,base)
	var along := Vector3.RIGHT if axis==EW else Vector3.BACK
	var across := Vector3.BACK if axis==EW else Vector3.RIGHT
	var ref := (eye-base).dot(along)
	var x := phase + speed*t
	var run := x - roundf((x-ref)/PITCH)*PITCH
	var wave := (x + phase)*.0098
	var lift := altitude + 4.3*sin(wave) + 1.1*sin(wave*.37)
	var pos := base + along*run + Vector3.UP*lift
	var slope := .04214*cos(wave) + .00399*cos(wave*.37)
	var heading := along + Vector3.UP*slope
	var bank := .018*sin(2.3*wave) + .008*sin(4.7*wave)
	# A cosine-squared excursion into the double-width open junction.
	# Value, tangent and curvature all return to zero at both edges.
	if axis==EW and Plan.express_z(address.y):
		var junction := floori(pos.x/Plan.BLOCK)
		if not Plan.express_x(origin.x+junction): junction += 1
		if Plan.express_x(origin.x+junction):
			var k := PI/float(Plan.BLOCK)
			var a := k*(pos.x-junction*Plan.BLOCK)
			var c := cos(a)
			var bend := 15.
			var offset := bend*.25*(1.+c)*(1.+c)
			var d := -.5*bend*k*(1.+c)*sin(a)
			var dd := -.5*bend*k*k*(2.*c*c+c-1.)
			pos += across*offset
			heading += across*d
			bank -= direction*atan2(speed*speed*dd,9.81*pow(1.+d*d,1.5))
	var frame := Basis.looking_at(heading.normalized()*direction, Vector3.UP)
	var pitch := -.068 + .009*sin(3.*wave)
	return Transform3D(frame * Basis(Vector3.BACK,bank) * Basis(Vector3.RIGHT,pitch),pos)
