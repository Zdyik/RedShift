extends RefCounted
## Forward mechanisms. In both assemblies the authored starboard coordinates
## are metres in ship space. Mirror the entire chain at the centreline.
const PALM := Vector3(19.,5.5,-46.5)
const UPPER := Vector3(19.,15.46,-50.55)
const LOWER := Vector3(19.,-3.52,-50.55)
const SHOULDER := Vector3(15.52,5.48,-18.57)
const ELBOW := Vector3(15.88,4.78,-31.)
const PORT := Transform3D(Basis.FLIP_X,Vector3.ZERO)

var grapple := false
var pairs: Array[Array] = []
var pose: Array[Transform3D] = []
var stroke := -1.
var previous := INF

func install(owner, meshes: Dictionary) -> void:
	grapple = owner.ship_index==2
	var parts := ["Slide","Palm","Upper","Lower"] if grapple else ["Slide","Link","Tine"]
	for piece in parts:
		var pair: Array[MeshInstance3D] = []
		var key: String = owner.spec.name+piece
		for suffix in ["Right","Left"]:
			pair.append(owner._outer(owner.model,meshes[key],key+suffix,"body"))
		pairs.append(pair)
		pose.append(Transform3D.IDENTITY)

static func around(pin: Vector3, axis: Vector3, degrees: float) -> Transform3D:
	var turn := Basis(axis,deg_to_rad(degrees))
	return Transform3D(turn,pin-turn*pin)

func from_travel(travel: float, clearance: bool) -> float:
	if clearance: return 0.
	var coast := .17 if grapple else .24
	return lerpf(coast,1.,-travel) if travel<0. else coast*(1.-travel)

func apply(amount: float) -> void:
	if previous == amount: return
	previous = amount
	stroke = amount
	if grapple:
		# First slide clear of the rack. The fingers come over the top and
		# under the keel independently, then close onto the drive stops.
		var reach := smoothstep(.0,.48,amount)
		var shoulder := smoothstep(.26,.64,amount)
		var top := smoothstep(.31,.89,amount)
		var bottom := smoothstep(.38,.94,amount)
		var catch := smoothstep(.88,1.,amount)
		pose[0] = Transform3D(Basis.IDENTITY,Vector3.FORWARD*12.9*reach)
		pose[1] = pose[0]*around(PALM,Vector3.UP,-17.*shoulder+3.*catch)
		pose[2] = pose[1]*around(UPPER,Vector3.RIGHT,-139.*top-20.*catch)
		pose[3] = pose[1]*around(LOWER,Vector3.RIGHT,139.*bottom+20.*catch)
	else:
		# Extend both optical baselines, then toe the distal probes back in.
		# The intermediate wrist correction keeps the tips out of the canopy.
		var slide := smoothstep(.0,.43,amount)
		var arm := smoothstep(.21,.86,amount)
		var wrist := smoothstep(.42,1.,amount)
		pose[0] = Transform3D(Basis.IDENTITY,Vector3.FORWARD*7.41*slide)
		pose[1] = pose[0]*around(SHOULDER,Vector3.UP,-64.*arm)
		pose[2] = pose[1]*around(ELBOW,Vector3.UP,29.*arm+35.*wrist)
	for i in pose.size():
		pairs[i][0].transform = pose[i]
		pairs[i][1].transform = PORT*pose[i]
