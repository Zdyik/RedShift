extends RefCounted
## Scene-bound pockets. The parent owns the volume so chunk unloading
## and origin changes also move or remove its scattering medium.
const MIST=preload("res://shaders/local_scatter.gdshader")
const GROUP:=&"local_scatter"

static func resolution(quality:int)->void:
	# The froxel buffer belongs to the renderer. Set it when entering a
	# destination or switching quality, never when a bank streams in.
	if not RenderingServer.get_rendering_device():return
	if quality>=2:
		RenderingServer.environment_set_volumetric_fog_volume_size(144,112)
	else:
		RenderingServer.environment_set_volumetric_fog_volume_size(96,96)

static func restore_resolution()->void:
	if not RenderingServer.get_rendering_device():return
	const PREFIX:="rendering/environment/volumetric_fog/volume_"
	RenderingServer.environment_set_volumetric_fog_volume_size(
		ProjectSettings.get_setting_with_override(PREFIX+"size"),
		ProjectSettings.get_setting_with_override(PREFIX+"depth"))

static func pocket(parent:Node,center:Vector3,size:Vector3,density:float,tint:Color,region:float,seed_value:float=0.)->FogVolume:
	var node:=FogVolume.new()
	node.name="LocalScatter"
	node.position=center
	node.size=size
	node.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	var m:=ShaderMaterial.new()
	m.shader=MIST
	m.set_shader_parameter(&"aerosol",tint)
	m.set_shader_parameter(&"region",region)
	m.set_shader_parameter(&"concentration",maxf(.0,density))
	m.set_shader_parameter(&"seed_value",seed_value)
	node.material=m
	node.add_to_group(GROUP)
	parent.add_child(node)
	return node

static func set_density(node:FogVolume,amount:float)->void:
	var material:=node.material as ShaderMaterial
	if material and material.shader==MIST:
		material.set_shader_parameter(&"concentration",maxf(.0,amount))
		node.visible=amount>.00001
