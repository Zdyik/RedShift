extends RefCounted
## Per-sector instance streams. Standard finishes share one draw per primitive.
const Task = preload("res://scripts/task_lighting.gd")
const Joinery = preload("joinery.gd")
# Contact zones in part space. Keep zero for anonymous distant stock.
enum Wear { GENERAL, HAND, SEAT, COUNTER, DRAWER, FOUNDRY, GREASE, RAIL, MENDED }
const FINISH := {"base":0,"iron":1,"brass":2,"brick":3,"stone":4,"wood":5,"slate":6,"glass":7,"glow":8,
	"leather":9,"paper":10,"ceramic":11,"cloth":12,"bottle":13,"enamel":14,"wax":15,"rope":16,"sash":17,
	"raised_type":18,"printing_ink":19,"tea":20}
var root := Node3D.new()
var palette: Dictionary
var buffers := {}
var shift := Vector3.ZERO
var district_key := 0
var collision := true
var light_shell := false
var body: StaticBody3D
var details := []
var limit := 0.
var substitute: MultiMeshInstance3D
# Open houses keep the same surveyed wall transforms at every tier.
# One ordinary envelope can have a real opening in the near batch.
var open_facade: ArrayMesh
var facade_offset: int

static func make_palette() -> Dictionary:
	var surface := ShaderMaterial.new()
	surface.shader = preload("patina.gdshader")
	preload("res://scripts/finish_detail.gd").bind(surface)
	surface.set_shader_parameter("freestone",preload("res://assets/finishes/brume_1.png"))
	surface.set_shader_parameter("coach_paint",preload("res://assets/finishes/brume_2.png"))
	surface.set_shader_parameter("saddle",preload("res://assets/finishes/brume_3.png"))
	surface.set_shader_parameter("grit",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	surface.set_shader_parameter("rust",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	surface.set_shader_parameter("bump",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	surface.set_shader_parameter("oxide_n",preload("res://assets/surfaces/rusty_metal_sheet_nor_gl_1k.jpg"))
	surface.set_shader_parameter("oxide_r",preload("res://assets/surfaces/rusty_metal_sheet_rough_1k.jpg"))
	surface.set_shader_parameter("wood",preload("res://assets/surfaces/wood_cabinet_worn_long_diff_1k.jpg"))
	surface.set_shader_parameter("wood_n",preload("res://assets/surfaces/wood_cabinet_worn_long_nor_gl_1k.jpg"))
	surface.set_shader_parameter("stone_n",preload("res://assets/surfaces/sandstone_blocks_05_nor_gl_1k.jpg"))
	surface.set_shader_parameter("leather_d",preload("res://assets/surfaces/fabric_leather_01_diff_1k.jpg"))
	surface.set_shader_parameter("leather_n",preload("res://assets/surfaces/fabric_leather_01_nor_gl_1k.jpg"))
	surface.set_shader_parameter("leather_r",preload("res://assets/surfaces/fabric_leather_01_rough_1k.jpg"))
	surface.set_shader_parameter("linen_d",preload("res://assets/surfaces/rough_linen_diff_1k.jpg"))
	surface.set_shader_parameter("linen_n",preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
	surface.set_shader_parameter("linen_r",preload("res://assets/surfaces/rough_linen_rough_1k.jpg"))
	surface.set_shader_parameter("scraped",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
	surface.set_shader_parameter("shop_floor",preload("res://assets/surfaces/concrete_floor_diff_1k.jpg"))
	surface.set_shader_parameter("wood_r",preload("res://assets/surfaces/wood_cabinet_worn_long_rough_1k.jpg"))
	surface.set_shader_parameter("sawn",preload("res://assets/surfaces/weathered_brown_planks_diff_1k.jpg"))
	surface.set_shader_parameter("sawn_n",preload("res://assets/surfaces/weathered_brown_planks_nor_gl_1k.jpg"))
	surface.set_shader_parameter("scratches",preload("wear/Scratches001_1K-JPG_Opacity.jpg"))
	surface.set_shader_parameter("deposits",preload("wear/SurfaceImperfections001_1K-JPG_Opacity.jpg"))
	surface.set_shader_parameter("touch",preload("wear/Fingerprints001_1K-JPG_Opacity.jpg"))
	surface.set_shader_parameter("flaking",preload("wear/rusty_metal_06_diff_1k.jpg"))
	surface.set_shader_parameter("flaking_n",preload("wear/rusty_metal_06_nor_gl_1k.jpg"))
	surface.set_shader_parameter("flaking_arm",preload("wear/rusty_metal_06_arm_1k.jpg"))
	var ballast := ShaderMaterial.new()
	var chimney := ShaderMaterial.new()
	chimney.shader = preload("gas_sleeve.gdshader")
	for scan in ["deposits","scratches","shop_floor"]:
		chimney.set_shader_parameter(scan,surface.get_shader_parameter(scan))
	var flags := ShaderMaterial.new()
	flags.shader = preload("flags.gdshader")
	flags.set_shader_parameter("stone_beds",preload("res://assets/patina/brume_2.png"))
	flags.set_shader_parameter("paver",preload("res://assets/vesper/paving/concrete_pavement_02_diff_2k.jpg"))
	flags.set_shader_parameter("facet",preload("res://assets/vesper/paving/concrete_pavement_02_nor_gl_2k.jpg"))
	flags.set_shader_parameter("relief",preload("res://assets/vesper/paving/concrete_pavement_02_disp_2k.jpg"))
	flags.set_shader_parameter("dry",preload("res://assets/vesper/paving/concrete_pavement_02_rough_2k.jpg"))
	flags.set_shader_parameter("chalk",surface.get_shader_parameter("shop_floor"))
	flags.set_shader_parameter("grit",surface.get_shader_parameter("grit"))
	ballast.shader = preload("ballast.gdshader")
	ballast.set_shader_parameter("grit",preload("res://assets/surfaces/asphalt_01_diff_1k.jpg"))
	ballast.set_shader_parameter("stone",preload("res://assets/surfaces/asphalt_01_nor_gl_1k.jpg"))
	var drum := CylinderMesh.new()
	drum.radial_segments = 12
	drum.rings = 0
	drum.height = 1
	var pipe := drum.duplicate() as CylinderMesh
	pipe.radial_segments = 40
	var turned := drum.duplicate() as CylinderMesh
	turned.radial_segments = 24
	var shaft := drum.duplicate() as CylinderMesh
	shaft.radial_segments = 8
	var cone := drum.duplicate() as CylinderMesh
	cone.top_radius = 0
	var hood := cone.duplicate() as CylinderMesh
	hood.top_radius = .078
	hood.radial_segments = 32
	var ball := SphereMesh.new()
	ball.radial_segments = 16
	ball.rings = 8
	var bell := SphereMesh.new()
	bell.radial_segments = 36
	bell.rings = 18
	ball.height = 1
	var stud := ball.duplicate() as SphereMesh
	stud.radial_segments = 8
	stud.rings = 3
	var torus := TorusMesh.new()
	torus.inner_radius = .4
	torus.outer_radius = .5
	torus.rings = 28
	torus.ring_segments = 6
	return {"surface":surface, "chimney":chimney, "ballast":ballast, "flags":flags, "shapes":{}, "meshes":{"box":BoxMesh.new(), "cylinder":drum, "pipe":pipe,
		"cone":cone, "lamp_hood":hood, "sphere":ball, "lamp_glass":bell, "torus":torus, "stud":stud, "turned":turned, "shaft":shaft,
		"formed":Joinery.casting(), "rolled":Joinery.collar()}}

func _init(shared: Dictionary) -> void:
	palette = shared

# A separate culling unit for each counter, workbench, etc. Coordinates passed
# to part() remain in the parent's frame. Fine decoration never blocks travel.
func detail(anchor: Vector3, radius := 36.):
	var child = new(palette)
	child.limit = radius
	child.collision = false
	child.shift = -anchor
	child.root.position = anchor+shift
	root.add_child(child.root)
	details.append(child)
	return child

# One low-poly assembly takes over all the detailed parts in this batch.
# Visibility parenting keeps the change atomic on both sides of the threshold.
func distant(mesh: Mesh, basis: Basis, tint: Color, material: String) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = 1
	mm.set_instance_transform(0,Transform3D(basis,Vector3.ZERO))
	mm.set_instance_color(0,tint.srgb_to_linear())
	mm.set_instance_custom_data(0,Color(FINISH[material],0.,.5,0.))
	substitute = MultiMeshInstance3D.new()
	substitute.name = "Distant"
	substitute.multimesh = mm
	substitute.material_override = palette.surface
	substitute.visibility_range_begin = limit
	substitute.visibility_range_begin_margin = 1.5
	root.add_child(substitute)

func task(source: Vector3, target: Vector3, colour: Color, power: float, reach: float,
		angle: float, radius: float, bounce: Color, extent: float, plane := Vector3.UP):
	return Task.mount(root,palette.surface,source+shift,target+shift,colour,power,reach,angle,radius,bounce,extent,plane)

func box(center: Vector3, size: Vector3, color: Color, mat: String = "base", yaw: float = 0.) -> void:
	part("box",center,size,color,mat,Basis(Vector3.UP,yaw) if yaw else Basis.IDENTITY)

# Stable even when streaming order, render tier or floating origin changes.
func gas_line(p:Vector3)->int:
	return hash(Vector2i(district_key,hash((p*100.).round()))) & 255

func globe(center:Vector3,size:Vector3,color:Color,line:int,tube:=false)->void:
	part("cylinder" if tube else "sphere",center,size,color,"glow",Basis.IDENTITY,Wear.GENERAL,line)

func part(kind: String, center: Vector3, size: Vector3, color: Color, mat: String = "base", basis: Basis = Basis.IDENTITY, wear := Wear.GENERAL, line:=-1) -> void:
	var form := 0.
	var close_work := (limit>0. or wear!=Wear.GENERAL) and mat in ["iron","brass","wood","leather","enamel"]
	if kind=="box":
		if close_work and size[size.min_axis_index()]>=.007 and size[size.max_axis_index()]>.048:
			kind = "formed"
		else:
			form = 1.
	if kind=="formed": form = 2.
	elif kind.begins_with("hewn_"): form = 3.
	if kind=="cylinder":
		if close_work and size.y>.009 and size.x>=(.085 if wear==Wear.GENERAL else .06) and size.x<.61 and is_equal_approx(size.x,size.z):
			kind = "rolled"
			form = 4.
		# Large chimneys, cisterns and domes retain their curved profiles
		# on a zoom lens even after their physics district is gone.
		elif minf(size.x,size.z)>=2.5 or (collision and minf(size.x,size.z)>.7): kind = "pipe"
		elif limit>0. and size.x>.065 and size.z>.065: kind = "turned"
		elif not collision and limit==0.: kind = "shaft"
	elif kind=="sphere" and ((not collision and limit==0. and size[size.max_axis_index()]<2.5) or size[size.max_axis_index()]<.104):
		kind = "stud"
	# Negative form codes describe blown glass and rolled chimneys.
	# Keep the existing finish and service channels for non-luminous parts.
	if mat=="glow":
		if kind in ["sphere","stud"]:
			form = -1.
			if collision and (size.x>.238 or line>=0): kind = "lamp_glass"
		elif kind in ["cylinder","shaft","turned","pipe"]:
			form = -2.
			if kind=="cylinder" and size.x>.1: kind = "turned"
	var key := kind if FINISH.has(mat) else kind + "/" + mat
	# Split the large opaque station shells from their mixed surface
	# batch. Only the shell is stable enough for the irradiance field.
	if light_shell and kind=="box" and mat in ["brick","stone","wood","slate"]:
		# Do not seal recessed serving windows with a shelf or thin trim.
		# Their local shading is already handled by direct shadows and SSIL.
		var thickness:=1.4 if mat=="wood" else .18
		if size[size.max_axis_index()]>=2. and size[size.min_axis_index()]>=thickness:
			key="box/surface"
	if line>=0 or (form<0. and size.y>1.16*size.x and is_equal_approx(size.x,size.z) and size.x>.238 and size.x<.95):
		key = kind+"/chimney"
	if not buffers.has(key): buffers[key] = PackedFloat32Array()
	var data: PackedFloat32Array = buffers[key]
	var c := color.srgb_to_linear()
	var x := basis.x * size.x
	var y := basis.y * size.y
	var z := basis.z * size.z
	var p := center + shift
	# Independent of stream order, LOD, train motion and floating origin shifts.
	var cut := float(hash(center) & 65535)/65536.
	var extra:float=c.a if mat=="abbey" else wear
	if line>=0:extra=-1.-line
	data.append_array(PackedFloat32Array([x.x,y.x,z.x,p.x, x.y,y.y,z.y,p.y, x.z,y.z,z.z,p.z,
		c.r,c.g,c.b,c.a, FINISH.get(mat,0),form,cut,extra]))

# Row houses may share a masonry edition while retaining individual window
# grids. Low bits suppress fittings buried inside party walls (+Z,+X,-Z,-X).
const VAULT:=16
const OVERHANG:=32
const STOREFRONT:=64
func elevation(center:Vector3,size:Vector3,color:Color,address:float,mask:=0,service:=0)->void:
	part("box",center,size,color,"facade")
	var walls:PackedFloat32Array=buffers["box/facade"]
	walls[-4]=service
	if address>=0.:walls[-2]=address
	walls[-1]=mask

func beam(a: Vector3, end: Vector3, width: float, depth: float, color: Color, mat: String = "base") -> void:
	var v := end-a
	if v.is_zero_approx(): return
	var u := v.normalized()
	var s := u.cross(Vector3.UP if absf(u.y) < .99 else Vector3.BACK).normalized()
	part("box",(a+end)*.5,Vector3(width,v.length(),depth),color,mat,Basis(s,u,s.cross(u)))

func rod(a: Vector3, end: Vector3, radius: float, color: Color, mat: String = "base", wear := Wear.GENERAL) -> void:
	var v := end-a
	if not v.is_zero_approx():
		part("cylinder",(a+end)*.5,Vector3(radius*2,v.length(),radius*2),color,mat,Basis(Quaternion(Vector3.UP,v.normalized())),wear)

func footprint(base: Vector3, width: float, length: float, opacity: float, roundness := 1.,
		yaw := 0., support := Vector2.ZERO) -> void:
	if not palette.has("occlusion"):
		var floor_mesh := PlaneMesh.new()
		floor_mesh.size = Vector2.ONE
		palette.meshes.foot = floor_mesh
		var mat := ShaderMaterial.new()
		mat.shader = preload("occlusion.gdshader")
		mat.set_shader_parameter("grit",palette.surface.get_shader_parameter("grit"))
		palette.occlusion = mat
	# MultiMesh colour is converted from sRGB by part(). These components
	# are linear dimensions and must arrive at the shader unchanged.
	var data := Color(roundness,support.x/width,support.y/length,opacity).linear_to_srgb()
	# Only stone street receivers at the raised footway datum collect
	# weather deposits. Workshop benches and carriage floors stay clean.
	var street:=is_equal_approx(base.y,.12) and minf(support.x,support.y)>.115
	part("foot",base+Vector3.UP*.0015,Vector3(width,1.,length),data,"occlusion",Basis(Vector3.UP,yaw),int(street))

func solid(center: Vector3, size: Vector3, yaw: float = 0.) -> void:
	solid_basis(center,size,Basis(Vector3.UP,yaw))

func solid_basis(center: Vector3, size: Vector3, basis: Basis) -> void:
	if not collision: return
	if body == null:
		body = StaticBody3D.new()
		root.add_child(body)
	var shape: BoxShape3D = palette.shapes.get(size)
	if not shape:
		shape = BoxShape3D.new()
		shape.size = size
		if palette.shapes.size() < 512: palette.shapes[size] = shape
	var owner := body.create_shape_owner(body)
	body.shape_owner_set_transform(owner,Transform3D(basis,center+shift))
	body.shape_owner_add_shape(owner,shape)

func finish(shadows: bool = true) -> Node3D:
	for child in details: child.finish(shadows)
	details.clear()
	for key: String in buffers:
		var kind := key.get_slice("/",0)
		var mat := key.get_slice("/",1) if "/" in key else "surface"
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = palette.meshes[kind]
		var data:PackedFloat32Array=buffers[key]
		if key=="box/facade" and open_facade:
			# Submit the cut shell separately. Its shadows and depth follow
			# the jambs without fragment discard on every other facade.
			var single:=MultiMesh.new()
			single.transform_format=MultiMesh.TRANSFORM_3D
			single.use_colors=true
			single.use_custom_data=true
			single.mesh=open_facade
			single.instance_count=1
			single.buffer=data.slice(facade_offset,facade_offset+20)
			_draw(single,key,mat,shadows)
			var rest:=data.slice(0,facade_offset)
			rest.append_array(data.slice(facade_offset+20))
			if rest.is_empty():continue
			data=rest
		mm.instance_count = int(data.size()/20.0)
		mm.buffer = data
		_draw(mm,key,mat,shadows)
	return root

func _draw(mm:MultiMesh,key:String,mat:String,shadows:bool)->void:
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = palette[mat]
	if light_shell and (key=="box/surface" or mat in ["facade","masonry","abbey","stock"]):
		inst.add_to_group(preload("res://scripts/surface_bounce.gd").SOURCE)
	if substitute:
		inst.visibility_parent = ^"../Distant"
	elif limit>0.:
		inst.visibility_range_end = limit
		inst.visibility_range_end_margin = minf(2.,limit*.1)
	# The culling distance uses the centre of the whole batch. At
	# corners its nearest foot can be almost a full block closer.
	# Each individual footprint still fades out at 43 m in the shader.
	if mat=="occlusion": inst.visibility_range_end = 43.+57.
	if mat=="watchglass": inst.visibility_range_end = 76.
	if not shadows or mat in ["occlusion","contact","watchglass","chimney"]: inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(inst)
