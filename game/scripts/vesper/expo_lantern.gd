extends RefCounted
## One shared draw for the fixed foot and the moving optical assembly.
const Forge=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const AirCycle=preload("res://scripts/air_cycle.gd")
const Y:=Vector3.UP
const PIVOT:=.79
const FOCUS:=.35
const HEAD:=1
const GLASS:=2
static var assembly:ArrayMesh

class Spill extends OmniLight3D:
	var phase:float

	func _process(_delta:float) -> void:
		# Only the small amount of light scattered back by the moist air.
		var clock:=instance_from_id(AirCycle.owner_id) as AirCycle if AirCycle.owner_id else null
		var seconds:=clock.elapsed if clock else Time.get_ticks_msec()*.001
		var t:=fposmod(seconds+phase+3.,6.)-3.
		light_energy=2.65+.68*(1.-smoothstep(.0,.74,absf(t)))

func _foot(f:Forge) -> void:
	f.paint(Color("19232a"),.67,.25)
	f.rod(-Y*.027,Y*.037,.614,.609,32)
	f.paint(Color("5d696b"),.42,.72)
	f.rod(Y*.035,Y*.124,.636,.616,32)
	for i in 8:
		var p:=Vector3.RIGHT.rotated(Y,TAU*(i+.5)/8.)*.51
		f.paint(Color("212a30"),.45,.55)
		f.rod(p+Y*.121,p+Y*.14,.066,.064,12)
		f.paint(Color("afbab7"),.29,.78)
		f.rod(p+Y*.137,p+Y*.185,.045,.041,6)
	f.paint(Color("35414a"),.39,.77)
	f.turned(Vector3.ZERO,[Vector2(.41,.118),Vector2(.41,.208),Vector2(.383,.24),
		Vector2(.189,.344),Vector2(.139,.382),Vector2(.107,.65)],32)
	f.paint(Color("141e28"),.52,.48)
	f.rod(Y*.38,Y*.515,.158,.145,24)
	for i in 3:
		f.paint(Color("819193"),.28,.82)
		f.rod(Y*(.391+i*.048),Y*(.407+i*.048),.175,.174,24)
	f.paint(Color("202731"),.27,.86)
	f.ball(Y*PIVOT,Vector3.ONE*.25,24,12)

func _head(f:Forge) -> void:
	# Offset the annular heat sink from the ball so even the steepest west
	# halo sightline clears the pedestal. Local +Y is the optical axis.
	f.at=Transform3D(Basis.IDENTITY,Y*PIVOT)
	f.paint(Color("252d37"),.48,.7,0.,HEAD)
	f.rod(-Y*.026,Y*.067,.28,.483,32)
	f.rod(Y*.064,Y*.273,.482,.497,40)
	for i in 36:
		var b:=Basis(Y,TAU*i/36.)
		if i%6==0:
			f.paint(Color("a08260"),.37,.63,0.,HEAD)
			f.bevel(b*Vector3(.503,.162,0),Vector3(.076,.197,.069),b,.011)
		else:
			f.paint(Color("53636a"),.38,.76,0.,HEAD)
			f.box(b*Vector3(.5,.164,0),Vector3(.067,.166,.019),b)
	f.paint(Color("748389"),.32,.81,0.,HEAD)
	f.rod(Y*.254,Y*.28,.54,.544,48)
	f.paint(Color("131c26"),.34,.48,0.,HEAD)
	f.rod(Y*.278,Y*.29,.529,.528,48)
	f.paint(Color("4b5861"),.39,.71,0.,HEAD)
	f.ring(Y*.29,Y,.512,.021,48,6)
	# Hexagonal packing, with an independently driven central guide.
	for u in range(-2,3):
		for v in range(-2,3):
			if absi(u+v)>2:continue
			var p:=Vector3(u+.5*v,0,v*sqrt(.75))*.193
			f.paint(Color("747f86"),.26,.81,0.,HEAD)
			f.rod(p+Y*.288,p+Y*.308,.094,.089,16)
			f.paint(Color("08101b"),.21,.29,0.,HEAD)
			f.rod(p+Y*.306,p+Y*.321,.084,.083,16)
			var power:=6.8 if p==Vector3.ZERO else 4.6-p.length()*2.6
			f.paint(Color("597181"),.13,.34,power,GLASS)
			f.ball(p+Y*.318,Vector3(.078,FOCUS-.318,.078),16,6)

func _build() -> ArrayMesh:
	var f:=Forge.new()
	_foot(f)
	_head(f)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/vesper/projector_head.gdshader")
	mat.set_shader_parameter(&"brushed",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	var mesh:=Batch.near_mesh(f)
	mesh.surface_set_material(0,mat)
	return mesh

func place(group:Node3D,seat:Vector3,at:Vector3,ink:Color,phase:float) -> Vector3:
	if not assembly:assembly=_build()
	var swivel:=seat+Y*PIVOT
	var axis:=swivel.direction_to(at)
	var source:=swivel+axis*FOCUS
	var node:=MeshInstance3D.new()
	node.name="Lantern"
	node.mesh=assembly
	node.position=seat
	node.custom_aabb=AABB(Vector3(-.68,-.04,-.68),Vector3(1.36,1.53,1.36))
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end=839.
	node.set_instance_shader_parameter(&"aim",Vector4(axis.x,axis.y,axis.z,PIVOT))
	var hue:=ink.srgb_to_linear()
	node.set_instance_shader_parameter(&"pulse",Vector4(hue.r,hue.g,hue.b,phase))
	group.add_child(node)
	var light:=Spill.new()
	light.name="Spill"
	light.position=source-seat+axis*.98
	light.phase=phase
	light.light_color=ink.lerp(Color.WHITE,.09)
	light.light_size=.59
	light.light_energy=2.65
	light.light_specular=.21
	light.light_volumetric_fog_energy=.17
	light.omni_range=8.
	light.distance_fade_enabled=true
	light.distance_fade_begin=152.
	light.distance_fade_length=66.
	node.add_child(light)
	return source
