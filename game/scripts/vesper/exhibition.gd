extends RefCounted
## An address books one exhibit. Geometry, wordmarks and emitters are shared
## by district, with their phase coming from the block rather than load order.
const Plan=preload("res://scripts/vesper/plan.gd")
const Type=preload("res://scripts/sign_fonts.gd")
const Forge=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Mech=preload("res://scripts/vesper/expo_mechanics.gd")
const Optics=preload("res://scripts/vesper/expo_optics.gd")
const Scent=preload("res://scripts/vesper/expo_flora.gd")
const COURIER=preload("res://assets/vesper/adverts/nacre07.res")
const TITLES:=["KESTREL   07","KILN WORKS","PRISM OPTICS","LYRA","FLORA","OLD BRASS"]
const FONTS:=[Type.WIDE,Type.STENCIL,Type.DIN,Type.SPEED,Type.ITALIC,Type.ROMAN]
const INKS:=[Color("62e5ff"),Color("ff9854"),Color("6bcfff"),Color("ff5599"),Color("55f4be"),Color("ffc06c")]
# Model centre and overall scale in metres. Zenith has a 168 m central
# mast, so its projection uses the open western side of the station.
const SHOWS:=[Vector4(95.,134.,95.,86.),Vector4(96.,142.,96.,61.),Vector4(48.,135.,131.,48.),
	Vector4(89.,136.,111.,62.),Vector4(96.,129.,96.,62.),Vector4(96.,119.,96.,68.)]
# Seats on the orrery, furnace cap, west halo, stage rim, collector and gate.
const MOUNTS:=[Vector3(96,42.92,96),Vector3(96,82.20,96),Vector3(78,96.2,96),
	Vector3(89,66.4,96),Vector3(96,65.,96),Vector3(96,49.88,96)]
# Initial bearing, oscillation, downward pitch and roll, relative to the gate.
const POSES:=[Vector4(2.08,.56,.61,-.36),Vector4(.41,.41,.49,.04),
	Vector4(-.22,.5,.53,-.12),Vector4(.37,.71,.47,.17),
	Vector4(0.,.69,.48,-.14),Vector4(.04,.50,.5,.02)]
const Y:=Vector3.UP
var products:Dictionary[int,Mesh]={}
var marks:Dictionary[int,TextMesh]={}
var films:Dictionary[int,ShaderMaterial]={}
var beams:Dictionary[int,ShaderMaterial]={}
var titles:Dictionary[int,ShaderMaterial]={}
var emitter:ArrayMesh
var cone:CylinderMesh

func _kit() -> void:
	var f:=Forge.new()
	f.paint(Color("384758"),.31,.8)
	f.bevel(Y*.07,Vector3(1.68,.19,1.68),Basis.IDENTITY,.044)
	f.rod(Y*.155,Y*.54,.77,.56,24)
	for i in 8:
		var axis:=Vector3.RIGHT.rotated(Y,TAU*i/8.)
		f.paint(Color("bcc5c2"),.29,.78)
		f.rod(axis*.718+Y*.15,axis*.724+Y*.211,.054,.051,6)
	f.paint(Color("161f2a"),.29,.67)
	f.rod(Y*.47,Y*.914,.65,.71,32)
	f.ring(Y*.95,Y,.682,.063,36,8)
	for i in 4:
		f.paint(Color("697e87"),.32,.71)
		f.ring(Y*(.536+.082*i),Y,.67,.029,32,6)
	f.paint(Color("adf3ff"),.13,.35,3.65)
	f.ball(Y*.92,Vector3(.602,.122,.602),32,7)
	emitter=Batch.near_mesh(f)
	emitter.surface_set_material(0,Mats.sm("relay_prop"))
	cone=CylinderMesh.new()
	cone.height=1.
	cone.bottom_radius=.014
	cone.top_radius=.5
	cone.radial_segments=48
	cone.cap_top=false
	cone.cap_bottom=false

func _glow(i:int, word:bool)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/vesper/exhibit_light.gdshader")
	mat.set_shader_parameter("ink",INKS[i])
	mat.set_shader_parameter("lettering",word)
	mat.render_priority=2 if word else -1
	return mat

func _prepare(i:int) -> void:
	if products.has(i):return
	if not emitter:_kit()
	match i:
		0:products[i]=COURIER
		1,5:products[i]=Mech.new().build(int(i==1))
		2,3:products[i]=Optics.new().build(int(i==2))
		4:products[i]=Scent.new().build()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/vesper/volume_exhibit.gdshader")
	mat.set_shader_parameter("panorama",preload("res://assets/vesper/modern_buildings_night_2k.hdr"))
	mat.set_shader_parameter("brushed",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	if i==0:mat.set_shader_parameter("courier",preload("res://assets/models/courier_masks.png"))
	mat.set_shader_parameter("ink",INKS[i])
	var pose:Vector4=POSES[i]
	mat.set_shader_parameter("bearing",pose.x)
	mat.set_shader_parameter("turn",pose.y)
	mat.set_shader_parameter("tilt",pose.z)
	mat.set_shader_parameter("roll",pose.w)
	mat.set_shader_parameter("channel",i)
	films[i]=mat
	beams[i]=_glow(i,false)
	titles[i]=_glow(i,true)
	var die:=TextMesh.new()
	die.font=FONTS[i]
	die.text=TITLES[i]
	die.font_size=80
	die.pixel_size=1./80.
	die.depth=0.
	die.curve_step=1.8
	marks[i]=die

func _draw(parent:Node3D,label:String,mesh:Mesh,material:Material,axes:Basis,at:Vector3,phase:float) -> MeshInstance3D:
	var node:=MeshInstance3D.new()
	node.name=label
	node.mesh=mesh
	node.material_override=material
	node.transform=Transform3D(axes,at)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	node.visibility_range_end=839.
	if material:node.set_instance_shader_parameter(&"delay",phase)
	parent.add_child(node)
	return node

func place(parent:Node3D,i:int,cell:Vector2i,main:bool) -> void:
	_prepare(i)
	var placement:Vector4=SHOWS[i]
	var at:=Vector3(placement.x,placement.y,placement.z)
	var length_m:=placement.w
	var seat:Vector3=MOUNTS[i]
	if not main:
		var code:=hash(Vector2i(cell.y,cell.x))
		var span:=12. if code%2 else 16.
		seat=Vector3(96.+span,7.+(code>>6)%15+(code%5)*1.8,96.+span)
		if code%3==1 and code%5==0:seat.y+=1.4
		at=Vector3(96.,93.,96.)
		length_m*=.63
	var group:=Node3D.new()
	group.name="Exhibit"
	group.set_meta("channel",i)
	parent.add_child(group)
	var phase:=float(hash(Vector3i(cell.x,1741,cell.y))%331)*.063
	var yaw:=atan2(-at.x,192.-at.z) if main else -.785398
	var axis:=Basis(Y,yaw)
	var hero:=_draw(group,"Hologram",products[i],films[i],axis.scaled(Vector3.ONE*length_m),at,phase)
	hero.custom_aabb=AABB(-Vector3.ONE*.94,Vector3.ONE*1.88)
	var drop:=.42 if i==0 else (.78 if i in [1,2] else .70)
	var rect:=marks[i].get_aabb()
	var s:=minf(.73/rect.size.x,.103/rect.size.y)*length_m
	var letters:=(axis*Basis(Vector3.RIGHT,.31)).scaled(Vector3.ONE*s)
	var foot:=at-Y*drop*length_m
	_draw(group,"Signature",marks[i],titles[i],letters,foot-letters*rect.get_center(),phase)
	_draw(group,"Lantern",emitter,null,Basis.IDENTITY,seat,phase)
	var start:=seat+Y*.995
	var ray:=at-start
	var width:=length_m*.67
	var lamp:=Basis(Quaternion(Y,ray.normalized())).scaled_local(Vector3(width,ray.length(),width))
	_draw(group,"Scatter",cone,beams[i],lamp,start+.5*ray,phase)
