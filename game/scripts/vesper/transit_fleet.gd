extends RefCounted
## Grounded and flying vehicles share each set of body panels. Separate
## pools keep a nearby parked car from forcing full geometry on the horizon.
const Models = preload("res://scripts/traffic_models.gd")
const F = preload("res://scripts/relay_forge.gd")
const TYPES := [1,6,2] # Wren taxi, Sable sports coupe, Keel delivery van
const CLOSE := 58.0
var bodies: Array[MultiMesh] = []
var glazing: Array[MultiMesh] = []
var distant: Array[MultiMesh] = []
var thrusters: MultiMesh
var close_count := PackedInt32Array([0,0,0])
var far_count := PackedInt32Array([0,0,0])
var jets := 0

func _init(make_group: Callable, signal_material: ShaderMaterial) -> void:
	var cars := Models.new()
	var glass := ShaderMaterial.new()
	glass.shader = preload("res://shaders/vesper/transit_glass.gdshader")
	for kind: int in TYPES:
		var pair := cars.build(kind,0)
		var style := ShaderMaterial.new()
		style.shader = preload("res://shaders/vesper/transit_road.gdshader")
		style.set_shader_parameter("model",kind)
		style.set_shader_parameter("base_scan",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		style.set_shader_parameter("coat_scan",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		style.set_shader_parameter("grit_scan",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		bodies.append(make_group.call("Airframe%d"%kind,pair[0],style,48))
		glazing.append(make_group.call("Glazing%d"%kind,pair[1],glass,48))
		var far := style.duplicate() as ShaderMaterial
		var tone := Models.livery(kind,0)
		far.set_shader_parameter("factory",Vector3(tone.r,tone.g,tone.b))
		far.set_shader_parameter("distant",true)
		distant.append(make_group.call("AirLanes%d"%kind,cars.build(kind,0,true)[0],far,256))
	# Small apertures underneath the fan casings and paired red light trails
	# disappear when a taxi is on its induction mat.
	var f := F.new()
	for side: float in [-1.,1.]:
		for z: float in [-1.362,1.382]:
			var hub := Vector3(side*1.025,-.593,z)
			f.paint(Color("8eebff"),.15,.21,2.79)
			f.rod(hub,hub-Vector3.UP*.104,.143,.091,10)
		f.paint(Color("ff3021"),.24,.08,2.48)
		f.rod(Vector3(side*.624,-.119,2.14),Vector3(side*.624,-.119,3.58),.027,.002,5,false)
	thrusters = make_group.call("LiftJets",f.mesh(),signal_material,64)

func submit(slot: int, pose: Transform3D, d2: float, tint: Color, flying: bool) -> void:
	tint.a = 1. if flying else 0.
	if d2 < CLOSE*CLOSE:
		var index := close_count[slot]
		bodies[slot].set_instance_transform(index,pose)
		bodies[slot].set_instance_custom_data(index,tint)
		glazing[slot].set_instance_transform(index,pose)
		glazing[slot].set_instance_custom_data(index,tint)
		close_count[slot] += 1
		if flying:
			thrusters.set_instance_transform(jets,pose)
			jets += 1
	else:
		var index := far_count[slot]
		distant[slot].set_instance_transform(index,pose)
		distant[slot].set_instance_custom_data(index,tint)
		far_count[slot] += 1

func finish() -> void:
	for i in TYPES.size():
		bodies[i].visible_instance_count = close_count[i]
		glazing[i].visible_instance_count = close_count[i]
		distant[i].visible_instance_count = far_count[i]
	close_count.fill(0)
	far_count.fill(0)
	thrusters.visible_instance_count = jets
	jets = 0
