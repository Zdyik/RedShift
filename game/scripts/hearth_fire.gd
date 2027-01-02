extends Node3D
## Shared by a wood brazier, a bakery oven and a small charcoal grill.
## Unit of size is metres. The origin lies on the surface of the fuel.
const CACHE:Texture3D=preload("res://assets/fire/hearth.res")
var flux:PackedFloat32Array=CACHE.get_meta("flux")
var materials:Array[ShaderMaterial]=[]
var lamp:OmniLight3D
var air:ShaderMaterial
var heat_lag:=0.
var clock:=0.
var phase:=0.
var rate:=1.
var strength:=1.
var height:=1.
var light_lift:=.31
var grill:=false
var limit:=0.

static func attach(parent:Node3D,base:Vector3,size:Vector3,seed_value:float,enclosed:bool,hot_bed:=Vector3.ZERO)->Node3D:
	var fire:=new()
	fire.name="HearthFire"
	fire.position=base
	fire._setup(size,seed_value,enclosed,hot_bed)
	parent.add_child(fire)
	return fire

func _setup(size:Vector3,seed_value:float,enclosed:bool,hot_bed:Vector3)->void:
	grill=hot_bed!=Vector3.ZERO
	light_lift=.43 if enclosed and not grill else .31
	phase=fposmod(seed_value*1.513,64.)
	rate=(37. if grill else 26.)+.97*sin(phase*2.7)
	strength=.19 if grill else (.68 if enclosed else 2.29)
	limit=36. if grill else (95. if enclosed else 155.)
	height=size.y
	var body:=_box("LuminousGas",size*Vector3(1.33,1.,1.33),size,enclosed,
			preload("res://shaders/hearth_fire.gdshader"),-5,limit)
	body.material_override.set_shader_parameter("fuel",CACHE)
	# Even when the drippings flare only under one skewer, the entire bed heats the air.
	var heated:=size
	var bounds:=size*Vector3(1.92,2.17,1.92)
	heat_lag=.46
	if grill:
		heated=hot_bed*Vector3(1.,1.15,1.)
		bounds=heated*Vector3(1.15,1.11,1.31)
		heat_lag=.34
	elif enclosed:
		# The vaulted oven is deeper than the burning logs. Hot exhaust
		# spreads under the crown, then curls towards the mouth.
		heated=size*Vector3(1.26,1.20,1.55)
		bounds=heated*Vector3(1.23,1.03,1.34)
		heat_lag=.31
	var plume:=_box("HotAir",bounds,heated,enclosed,
			preload("res://shaders/hearth_heat.gdshader"),-35,10. if grill else 28.)
	air=plume.material_override
	if grill:
		plume.position.x=-position.x
		plume.position.z=-position.z
	elif enclosed:
		plume.position.z=.044
	plume.add_to_group("hearth_heat")
	if not enclosed:
		var sparks:=MultiMeshInstance3D.new()
		sparks.name="Firebrands"
		var batch:=MultiMesh.new()
		batch.transform_format=MultiMesh.TRANSFORM_3D
		batch.mesh=QuadMesh.new()
		batch.instance_count=32
		for i in batch.instance_count:batch.set_instance_transform(i,Transform3D.IDENTITY)
		batch.custom_aabb=AABB(Vector3(-1,0,-1),Vector3(2.,2.1,2.))
		sparks.multimesh=batch
		sparks.material_override=_material(preload("res://shaders/hearth_sparks.gdshader"),size,false,1)
		sparks.visibility_range_end=32.
		sparks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sparks.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
		add_child(sparks)
	lamp=OmniLight3D.new()
	lamp.name="Firelight"
	lamp.omni_range=1.04 if grill else (2.22 if enclosed else 4.85)
	lamp.light_specular=.54
	lamp.light_volumetric_fog_energy=.16
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=6. if grill else (16. if enclosed else 26.)
	lamp.distance_fade_length=lamp.distance_fade_begin*.48
	add_child(lamp)
	_update_fire()

func _material(shader:Shader,size:Vector3,enclosed:bool,priority:int)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	mat.render_priority=priority
	mat.set_shader_parameter("span",size)
	mat.set_shader_parameter("phase",phase)
	mat.set_shader_parameter("enclosed",enclosed)
	materials.append(mat)
	return mat

func _box(label:String,dims:Vector3,size:Vector3,enclosed:bool,shader:Shader,priority:int,reach:float)->MeshInstance3D:
	var box:=MeshInstance3D.new()
	box.name=label
	var mesh:=BoxMesh.new()
	mesh.size=dims
	box.mesh=mesh
	box.position.y=dims.y*.5
	box.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	box.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	box.visibility_range_end=reach
	var mat:=_material(shader,size,enclosed,priority)
	mat.set_shader_parameter("bounds",dims)
	mat.set_shader_parameter("eddies",Kit._gas_noise())
	mat.set_shader_parameter("grill",grill)
	box.material_override=mat
	add_child(box)
	return box

func _process(delta:float)->void:
	clock+=delta
	if not is_visible_in_tree():return
	var cam:=get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(global_position)>limit*limit:return
	_update_fire()

func _power(frame:float)->float:
	var i:=floori(frame)
	return lerpf(flux[i&63],flux[(i+1)&63],frame-i)

func _update_fire()->void:
	var frame:=fposmod(clock*rate+phase,64.)
	var output:=_power(frame)
	# Older emission reaches successively higher layers. Sampling the cyclic
	# power curve directly survives streaming, pauses and variable frame rates.
	var lag:=heat_lag*rate
	air.set_shader_parameter("convection",Vector4(output,_power(frame-lag),
			_power(frame-2.*lag),_power(frame-3.*lag)))
	var pulse:=clampf(1.+.83*(output-1.)+.051*sin(clock*17.+phase)+.034*sin(clock*29.-phase),.62,1.38)
	for mat in materials:
		mat.set_shader_parameter("burn",Vector3(clock,frame,pulse))
	var flare:=smoothstep(.23,.93,sin(clock*3.6+phase)*.63+sin(clock*5.9)*.37) if grill else 1.
	lamp.light_energy=strength*pulse*(.16+.84*flare)
	lamp.light_color=Color("ff7928").lerp(Color("ffb657"),pulse-.51)
	lamp.position=Vector3(.044*sin(clock*5.+phase),light_lift+.076*(pulse-1.),.024*cos(clock*7.+phase))*height
