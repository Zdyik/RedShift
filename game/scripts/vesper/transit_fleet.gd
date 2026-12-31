extends RefCounted
## One shell and one transparent batch per close model. Far meshes bake
## dark glazing into the shell, keeping the same silhouette and wheelbase.
const Models=preload("res://scripts/vesper/motor_body.gd")
const Wheels=preload("res://scripts/vesper/motor_wheels.gd")
const TYPES:=[0,1,2,3,4,5,6]
const CLOSE:=70.
var bodies:Array[MultiMesh]=[]
var glazing:Array[MultiMesh]=[]
var distant:Array[MultiMesh]=[]
var close_count:=PackedInt32Array()
var far_count:=PackedInt32Array()
var colours:Array[Color]=[]
var _spray:MultiMesh
var _lit:=0
var receivers:Array[ShaderMaterial]=[]

func _init(make_group:Callable,cars:=Models.new()):
	var spray:=ShaderMaterial.new()
	spray.shader=preload("res://shaders/vesper/traffic_spray.gdshader")
	spray.set_shader_parameter("grain",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	var f:=preload("res://scripts/relay_forge.gd").new()
	# Four optical centres and the two trailing tyre wakes. Actual offsets
	# and axle heights are supplied per vehicle, including the far models.
	for z:float in [-1.,1.,2.]:
		for s:float in [-1.,1.]:
			f.panel(Vector3(s,0.,z),Vector2(2.,2.))
	_spray=make_group.call("Wet traffic",preload("res://scripts/vesper/batch.gd").near_mesh(f),spray,512)
	close_count.resize(TYPES.size())
	far_count.resize(TYPES.size())
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://shaders/vesper/transit_glass.gdshader")
	receivers.append(glass)
	for kind:int in TYPES:
		var pair:=cars.build(kind,0)
		var style:=ShaderMaterial.new()
		style.shader=preload("res://shaders/vesper/transit_road.gdshader")
		receivers.append(style)
		style.set_shader_parameter("model",kind)
		var axles:=Models.running_gear(kind)
		style.set_shader_parameter("steering_axle",Vector2(axles.w,axles.y-axles.x))
		style.set_shader_parameter("base_scan",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		style.set_shader_parameter("coat_scan",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		style.set_shader_parameter("grit_scan",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		style.set_shader_parameter("badge_atlas",Wheels.badges())
		bodies.append(make_group.call("RoadBody%d"%kind,pair[0],style,64))
		glazing.append(make_group.call("RoadGlass%d"%kind,pair[1],glass,64))
		var far:=style.duplicate() as ShaderMaterial
		var tone:=Models.livery(kind,0)
		far.set_shader_parameter("factory",Vector3(tone.r,tone.g,tone.b))
		far.set_shader_parameter("distant",true)
		distant.append(make_group.call("RoadTraffic%d"%kind,cars.build(kind,0,true)[0],far,256))
		for variant in 6:colours.append(Models.livery(kind,variant))

func reflect_signs(atlas:Texture2D,cell:Vector2i):
	for material in receivers:
		material.set_shader_parameter("sign_map",atlas)
		material.set_shader_parameter("map_cell",Vector2(cell))

func submit(slot:int,pose:Transform3D,d2:float,tint:Color,travel:float,speed:float=0.):
	# Signed wheel travel in metres. Zero marks an unoccupied charging bay vehicle.
	tint.a=travel
	if d2<CLOSE*CLOSE and close_count[slot]<bodies[slot].instance_count:
		var index:=close_count[slot]
		bodies[slot].set_instance_transform(index,pose)
		bodies[slot].set_instance_custom_data(index,tint)
		glazing[slot].set_instance_transform(index,pose)
		glazing[slot].set_instance_custom_data(index,tint)
		close_count[slot]+=1
	elif far_count[slot]<distant[slot].instance_count:
		var index:=far_count[slot]
		distant[slot].set_instance_transform(index,pose)
		distant[slot].set_instance_custom_data(index,tint)
		far_count[slot]+=1
	if travel!=0. and _lit<_spray.instance_count:
		_spray.set_instance_transform(_lit,pose)
		_spray.set_instance_custom_data(_lit,Color(Models.BOUNDS[slot].z*.5,Models.NOSE[slot],Models.TAIL[slot],-(speed+.01) if travel<0. else speed))
		_lit+=1

func finish():
	_spray.visible_instance_count=_lit
	_lit=0
	for i in TYPES.size():
		bodies[i].visible_instance_count=close_count[i]
		glazing[i].visible_instance_count=close_count[i]
		distant[i].visible_instance_count=far_count[i]
	close_count.fill(0)
	far_count.fill(0)
