extends Node3D
## Sealed inspection lamps on the submerged side of the steel piles.
## The street's light probes stop at the pavement, four metres above.
const Plan=preload("res://scripts/vesper/plan.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const N:=5
var banks:Array[Node3D]=[]
var housing:Mesh
var lens:Mesh
var lens_material:ShaderMaterial
var enamel:StandardMaterial3D

func _ready() -> void:
	var f:=Forge.new()
	f.paint(Color("404d59"))
	f.bevel(Vector3(0.,0.,.059),Vector3(.97,.36,.14),Basis.IDENTITY,.024)
	f.bevel(Vector3(0.,.131,.173),Vector3(1.01,.06,.27),Basis.IDENTITY,.012)
	for sign_x:float in [-1.,1.]:
		f.bevel(Vector3(.417*sign_x,0.,.155),Vector3(.115,.29,.24))
		f.rod(Vector3(.36*sign_x,0.,.174),Vector3(.31*sign_x,0.,.174),.11)
	for i in 6:
		var x:float=(i-2.5)*.117
		f.rod(Vector3(x,.121,.279),Vector3(x,-.094,.258),.009,.009,6)
		f.rod(Vector3(x,-.094,.258),Vector3(x,-.146,.113),.009,.009,6)
	housing=Batch.near_mesh(f)
	enamel=StandardMaterial3D.new()
	enamel.vertex_color_use_as_albedo=true
	enamel.metallic=.53
	enamel.roughness=.54
	f=Forge.new()
	f.rod(Vector3(-.31,0.,.174),Vector3(.31,0.,.174),.079,.079,18)
	lens=Batch.near_mesh(f)
	lens_material=Mats.fixture(Color("718892"),.27,.07,Color("b5ecff"),1.9)

func _bank(quality:int) -> Node3D:
	var group:=Node3D.new()
	add_child(group)
	for i in N:
		var fixture:=MeshInstance3D.new()
		fixture.mesh=housing
		fixture.material_override=enamel
		group.add_child(fixture)
		var pane:=MeshInstance3D.new()
		pane.mesh=lens
		pane.material_override=lens_material
		fixture.add_child(pane)
		var light:=SpotLight3D.new()
		light.light_color=Color("c8edff")
		light.light_energy=9.4
		light.light_specular=.47
		light.spot_range=8.65
		light.spot_angle=59.
		light.spot_angle_attenuation=1.18
		light.position=Vector3(0.,-.08,.322)
		light.rotation_degrees=Vector3(-47.,180.,0.)
		light.light_volumetric_fog_energy=0.
		light.shadow_enabled=quality>1 and absi(i-N/2)<=1
		light.shadow_bias=.034
		light.light_size=.22
		fixture.add_child(light)
	banks.append(group)
	return group

func follow(eye:Vector3,origin:Vector2i,quality:int) -> void:
	var block:=Vector2(origin)*Plan.BLOCK
	var local:=Vector2(eye.x,eye.z)
	var absolute:=local+block
	var active:=0
	for axis in [Vector2.RIGHT,Vector2.DOWN]:
		var distance:=absolute.dot(axis)
		if absf(absf(distance)-Plan.HALF)>22.: continue
		var normal:Vector2=axis*signf(distance)
		var tangent:=Vector2(normal.y,-normal.x)
		var start:=floorf(local.dot(tangent)/8.)*8.+4.
		var group:=banks[active] if active<banks.size() else _bank(quality)
		var at:=normal*(Plan.HALF-block.dot(normal))+tangent*start
		group.global_position=Vector3(at.x,-4.94,at.y)
		group.rotation.y=atan2(normal.x,normal.y)
		group.show()
		for i in N:
			var fixture:=group.get_child(i) as Node3D
			fixture.position.x=(i-N/2)*8.
			fixture.visible=absf(start+fixture.position.x+block.dot(tangent))<Plan.HALF
		active+=1
	for i in range(active,banks.size()):banks[i].hide()
