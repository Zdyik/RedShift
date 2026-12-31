extends RefCounted
## The small insert on a public entrance is independent of the large title.
## All dimensions are measured from the insert, in the plane of the door.
const F=preload("res://scripts/relay_forge.gd")
const Bender=preload("res://scripts/sign_bender.gd")
const Type=preload("res://scripts/vesper/typecase.gd")
const Ballast=preload("res://scripts/sign_ballast.gd")
const NEON=0
const DOTS=1
const PROJECTION=2
const BENDS:=[
	[Vector2(-.29,-.23),Vector2(-.29,.36),Vector2(-.16,.54),Vector2(.16,.54),Vector2(.29,.36),Vector2(.29,-.36),Vector2(.16,-.54),Vector2(-.16,-.54),Vector2(-.29,-.38)],
	[Vector2(-.28,-.54),Vector2(-.28,.54),Vector2(.13,.54),Vector2(.28,.40),Vector2(.28,.13),Vector2(.12,-.01),Vector2(-.15,-.01)],
	[Vector2(.27,-.54),Vector2(-.27,-.54),Vector2(-.27,.54),Vector2(.27,.54)],
	[Vector2(-.14,.0),Vector2(.19,.0)],
	[Vector2(-.29,-.54),Vector2(-.29,.54),Vector2(.29,-.54),Vector2(.29,.54)],
]
static var gas: ArrayMesh
static var clips: ArrayMesh
static var projector: QuadMesh

static func _bend()->void:
	var stock:=F.new()
	var glass:=SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in BENDS.size():
		var x:float=[-1.41,-.47,.47,.47,1.41][i]
		Bender.bend(glass,stock,x,BENDS[i],float(i))
	# Supply and return sit behind the glass on the painted plate.
	stock.paint(Color("272a2b"),.5,.58)
	for y in [-.415,.425]:
		stock.box(Vector3(0.,y,-.045),Vector3(3.87,.077,.052))
	var frame:=preload("res://scripts/relay_works.gd").lit([])
	clips=stock.mesh()
	clips.surface_set_material(0,frame)
	var charge:=ShaderMaterial.new()
	charge.shader=preload("res://shaders/vesper/entry_gas.gdshader")
	var tube:=StandardMaterial3D.new()
	tube.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	tube.grow=true
	tube.grow_amount=.009
	tube.roughness=.145
	tube.clearcoat_enabled=true
	tube.clearcoat=.9
	tube.clearcoat_roughness=.11
	tube.albedo_color=Color(.61,.88,.91,.14)
	charge.next_pass=tube
	glass.index()
	gas=glass.commit()
	gas.surface_set_material(0,charge)

static func fit(parent:Node3D,pose:Transform3D,kind:int,seed_id:int,tint:Color)->void:
	if kind==DOTS:return
	var face:=MeshInstance3D.new()
	face.name="GlassOPEN" if kind==NEON else "ProjectedOPEN"
	face.visibility_range_end=78.
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if kind==NEON:
		if not gas:_bend()
		face.mesh=gas
		face.transform=pose.translated_local(Vector3.BACK*.023).scaled_local(Vector3.ONE*.349)
		var mounts:=MeshInstance3D.new()
		mounts.name="Electrodes"
		mounts.mesh=clips
		mounts.visibility_range_end=48.
		face.add_child(mounts)
		if seed_id%3!=1:
			Ballast.mount(face,Vector3(.47,0.,.11),seed_id,face)
	else:
		if not projector:
			var diffraction:=ShaderMaterial.new()
			diffraction.shader=preload("res://shaders/vesper/entry_projection.gdshader")
			diffraction.set_shader_parameter("sorts",Type.sorts())
			projector=QuadMesh.new()
			projector.size=Vector2(1.52,.57)
			projector.material=diffraction
		face.mesh=projector
		face.transform=pose.translated_local(Vector3(.043,.037,.112))
	face.set_instance_shader_parameter("gas_colour",Vector3(tint.r,tint.g,tint.b))
	parent.add_child(face)
