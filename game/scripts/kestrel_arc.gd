extends RefCounted
## One side of the vector drive. The nacelle and the two exhaust elbows have
## independent transverse axles. All distances are local to the starboard
## assembly in art/kestrel_frame.py. The port parent mirrors the entire rig.
const SEATED := .81
const CATCH := .956
const EXIT := 5.8
const SPACING := 3.03
const ELBOW := Vector3(1.55,-1.65,19.8)
const ROOT := Vector3(16.8,6.55,11.)
const CRUISE := Vector3(23.32,5.04,29.1)
const HOVER := Vector3(22.,8.25,21.25)
const COMBAT := Vector3(21.55,10.85,22.65)
const COMBAT_PITCH := -21.
const RACK_BASE := Vector3(.71,5.35,1.37)
const RACK_RISE := 4.29
const ROD_END := Vector3(-5.2,0.,-3.39)
const ROD_OFFSET := 1.37
const YOKE_START := Vector3(10.15,7.35,12.6)
const YOKE_END := Vector3(-7.18,0.,0.)
const MAX_PITCH := 39.
const TAXI_PITCH := 11.
const MASK := 0xFFFFF & ~4

var side: float
var rotor: Node3D
var cradle: MeshInstance3D
var pod: MeshInstance3D
var elevator: MeshInstance3D
var hardpoint: MeshInstance3D
var elbow: Node3D
var yoke: MeshInstance3D
var tongue: MeshInstance3D
var bells: Array[MeshInstance3D] = []
var rods: Array[MeshInstance3D] = []
var barrels: Array[MeshInstance3D] = []
var dogs: Array[MeshInstance3D] = []
var jets: Array[Node3D] = []
var wash: SpotLight3D
var last_travel := INF
var last_legs := -1.
var cruise_pivot := CRUISE
var cruise_pitch := 7.
var latched := false

func _init(parent: Node3D, handedness: float, kit: Dictionary, coat: Callable):
	side = handedness
	var suffix := "L" if side < 0. else "R"
	rotor = Node3D.new()
	rotor.name = "VectorDrive_" + suffix
	rotor.scale = Vector3(side,1,1)
	parent.add_child(rotor)
	cradle = Kit.mi(rotor,kit.Cradle,null)
	cradle.name = "Trunnion"
	pod = Kit.mi(cradle,kit.Pod,null)
	pod.name = "Nacelle"
	elevator = Kit.mi(pod,kit.Elevator,null)
	elevator.name = "RackLift"
	hardpoint = Kit.mi(elevator,kit.Hardpoint,null)
	hardpoint.name = "EquipmentRail"
	coat.call(elevator)
	coat.call(hardpoint)
	yoke = Kit.mi(rotor,kit.Yoke,null)
	tongue = Kit.mi(rotor,kit.Tongue,null)
	coat.call(yoke)
	coat.call(tongue)
	coat.call(cradle)
	coat.call(pod)
	elbow = Node3D.new()
	elbow.name = "Elbow"
	elbow.position = ELBOW
	pod.add_child(elbow)
	var nav := parent.find_child("NAVW_" + suffix,true,false) as Node3D
	nav.owner = null
	nav.reparent(pod,false)
	nav.position = Vector3(7.38,-.31,13.91)
	for d: float in [-1.,1.]:
		# The FX volume and iris need a right-handed frame on both sides.
		bells.append(Kit.mi(elbow,kit.Bell,null,Vector3(d*SPACING,0,0),
				Vector3.ZERO,Vector3(side,1.,1.)))
		barrels.append(Kit.mi(rotor,kit.Barrel,null))
		rods.append(Kit.mi(rotor,kit.Piston,null))
		dogs.append(Kit.mi(cradle,kit.Dog,null))
		var jet := Kit.engine(rotor,Vector3(15.,-.67 if d < 0. else 12.84,6.),
				.39,Color(.55,.83,1.),4.2,Vector3.UP*d,2.,true)
		jet.scale.x = side
		jet.add_to_group("roll_jet")
		(jet.get_meta("light") as OmniLight3D).light_cull_mask = MASK
		jet.visible = false
		jets.append(jet)
	for pair in [bells,barrels,rods,dogs]:
		for part in pair: coat.call(part)
	wash = SpotLight3D.new()
	wash.name = "JointLight"
	wash.position = Vector3(31.,15.,14.)
	wash.light_color = Color(.82,.88,1.)
	wash.spot_angle = 30.
	wash.spot_range = 26.
	wash.light_specular = .56
	wash.light_volumetric_fog_energy = 0.
	wash.light_cull_mask = MASK
	rotor.add_child(wash)
	wash.transform = wash.transform.looking_at(Vector3(17.,6.,17.))
	pose(0.)

# The centre detent is cruise. Negative travel is combat, positive is lift.
# Passing through neutral stows the rails before the nozzles turn toward the bay.
func pose(travel: float, legs := 0.) -> void:
	if travel == last_travel and legs == last_legs: return
	last_travel = travel
	last_legs = legs
	var progress := absf(travel)
	var stroke := smoothstep(.065,.66,progress)
	var tilt := smoothstep(.184,SEATED,progress)
	var release := smoothstep(.0,.116,progress) - smoothstep(SEATED,CATCH,progress)
	var terminal := COMBAT_PITCH if travel < 0. else lerpf(MAX_PITCH,TAXI_PITCH,smoothstep(.0,.78,legs))
	var pitch := deg_to_rad(lerpf(cruise_pitch,terminal,tilt))
	cradle.position = cruise_pivot.lerp(COMBAT if travel < 0. else HOVER,stroke)
	var end := cradle.position+YOKE_END
	var spine := Basis.looking_at(YOKE_START-end,Vector3.UP)
	yoke.transform = Transform3D(spine,YOKE_START)
	tongue.transform = Transform3D(spine,end)
	pod.rotation.x = pitch
	# Raise the cooling grill clear of the armour before levelling the sockets.
	var raised := smoothstep(.39,.86,-travel)
	elevator.position = RACK_BASE + Vector3.UP*(RACK_RISE*raised)
	hardpoint.rotation.x = lerpf(.06,-pitch,smoothstep(.612,.94,-travel))
	# Lift the nacelle off the floor on final approach. The pitch lost to
	# the gear interlock goes straight to the nozzle so thrust stays vertical.
	elbow.rotation.x = PI*.5*smoothstep(.24,SEATED,travel) - pitch
	latched = travel >= 1.
	wash.visible = progress > .001
	wash.light_energy = 1.9*progress+1.3*release
	for i in 2:
		var d := float(i*2-1)
		var a := ROOT + Vector3.UP*d*ROD_OFFSET
		var b := cradle.position + ROD_END + Vector3.UP*d*ROD_OFFSET
		var axis := Basis.looking_at(a-b,Vector3.UP)
		barrels[i].transform = Transform3D(axis,a)
		rods[i].transform = Transform3D(axis,b)
		dogs[i].position = Vector3(7.68,d*(4.12+release*.87),-.4)
		dogs[i].rotation.x = -d*release*.31

func energize(power: float) -> void:
	pod.set_instance_shader_parameter("drive",power)
	for dog in dogs: dog.set_instance_shader_parameter("drive",power)

func fire(accel: float) -> void:
	for i in 2:
		var jet := jets[i]
		var thrust := (1. if i==0 else -1.) * side * accel
		jet.visible = thrust > .055
		if jet.visible:
			for key in ["plume","core"]:
				(jet.get_meta(key) as ShaderMaterial).set_shader_parameter("throttle",clampf(thrust,.1,1.))
