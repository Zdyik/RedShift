extends RefCounted
## Depth-clipped clouds bound to landmarks. No changes to the world's fog
## or sky exposure. Shared closures follow the same local clock as the lights.
const U:=Vector3.UP
enum { SPILL, VALLEY, AURA, SHOAL, RAYS }
var haze:=ShaderMaterial.new()
var garlands:=preload("shrine_blossoms.gd").new()
var embers:=ShaderMaterial.new()
var period:=0
var jade:OmniLight3D
static var weather_map:ImageTexture

# A small seamless field gives consistent world-space noise, without a
# per-pixel fractal for every step in a cloud. Reused across streamed sites.
static func _field() -> ImageTexture:
	if not weather_map:
		var n:=FastNoiseLite.new()
		n.seed=669
		n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency=.036
		n.fractal_octaves=5
		n.fractal_gain=.54
		var im:=n.get_seamless_image(256,256,false,false,.23)
		im.generate_mipmaps()
		weather_map=ImageTexture.create_from_image(im)
	return weather_map

func _init() -> void:
	haze.shader=preload("sacred_air.gdshader")
	embers.shader=preload("shrine_fireflies.gdshader")

func set_period(value:int) -> void:
	period=value
	if is_instance_valid(jade):
		jade.light_color=Color(["d7e7ff","ffd1a5","86c6ff","e8d6ff"][period])
		jade.light_energy=[.45,.81,1.47,.69][period]
	for m:ShaderMaterial in [haze,garlands.mat,embers]:
		m.set_shader_parameter("hour",value)

func _pocket(parent:Node3D, label:String, center:Vector3, radii:Vector3, kind:int, strength:float, distance:float) -> void:
	var m:=BoxMesh.new()
	m.size=radii*2.
	m.material=haze
	var draw:=MeshInstance3D.new()
	draw.name=label
	draw.mesh=m
	draw.position=center
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	draw.set_instance_shader_parameter("cloud",Vector4(radii.x,radii.y,radii.z,kind))
	draw.set_instance_shader_parameter("bank",Vector3(strength,distance,center.x*.178+center.z*.732))
	draw.visibility_range_end=distance
	parent.add_child(draw)

func ravine(parent:Node3D, center:Vector3, photo:bool) -> void:
	haze.set_shader_parameter("weather_map",_field())
	haze.set_shader_parameter("fine",photo)
	# Two cold-air falls below the outcrop lips rise through the next
	# layer as the sword's double plume. Keep the axis of the stairs clear.
	_pocket(parent,"WestCloudfall",center+Vector3(-91.,-8.,59.),Vector3(51.,50.,41.),SPILL,.571,840.)
	_pocket(parent,"EastCloudfall",center+Vector3(81.,2.,89.),Vector3(41.,61.,64.),SPILL,.59,840.)
	_pocket(parent,"CloudStrait",center+Vector3(9.,29.,-76.),Vector3(198.,39.,89.),VALLEY,.81,930.)
	_pocket(parent,"GorgeCloudSea",center+Vector3(0.,-28.,13.),Vector3(228.,41.,183.),VALLEY,.63,930.)
	_pocket(parent,"TwinSwords",center+Vector3(.0,88.,-23.),Vector3(52.,115.,17.),AURA,.82,1360.)
	# A large, diffuse source carries a little of the plume's colour
	# onto the recessed dragon heads and jade at night.
	jade=OmniLight3D.new()
	jade.name="JadeReturn"
	jade.position=center+Vector3(-3.,78.,13.)
	jade.omni_range=37.
	jade.omni_attenuation=.58
	jade.light_specular=.41
	jade.light_volumetric_fog_energy=.0
	jade.light_size=3.2
	jade.distance_fade_enabled=true
	jade.distance_fade_begin=274.
	jade.distance_fade_length=159.
	parent.add_child(jade)
	set_period(period)

func grove(parent:Node3D, photo:bool) -> void:
	haze.set_shader_parameter("weather_map",_field())
	haze.set_shader_parameter("fine",photo)
	_pocket(parent,"RootSpring",U*1.16,Vector3(23.,1.86,19.),SHOAL,.72,143.)
	_pocket(parent,"Dapple",Vector3(-1.,6.79,-.64),Vector3(17.,10.,13.),RAYS,.74,204.)
	garlands.place(parent,photo)
	var dots:=MultiMesh.new()
	dots.mesh=QuadMesh.new()
	dots.mesh.material=embers
	dots.transform_format=MultiMesh.TRANSFORM_3D
	dots.use_custom_data=true
	dots.instance_count=144 if photo else 71
	var rng:=RandomNumberGenerator.new()
	rng.seed=8362
	for i in dots.instance_count:
		var theta:=i*2.399963+.04*rng.randfn()
		var reach:=rng.randf_range(5.94,15.3)
		var height:=rng.randf_range(.33,1.34) if i%3 else rng.randf_range(1.56,5.48)
		var stem:=Vector3(cos(theta)*reach,height,sin(theta)*reach)
		dots.set_instance_transform(i,Transform3D(Basis.IDENTITY,stem))
		dots.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	dots.custom_aabb=AABB(Vector3(-20,-1,-20),Vector3(40,10,40))
	var draw:=MultiMeshInstance3D.new()
	draw.name="RootFireflies"
	draw.multimesh=dots
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	draw.visibility_range_end=106.
	parent.add_child(draw)
	set_period(period)
