extends RefCounted
## Per-sector instance streams. Standard finishes share one draw per primitive.
const Task = preload("res://scripts/task_lighting.gd")
const FINISH := {"base":0,"iron":1,"brass":2,"brick":3,"stone":4,"wood":5,"slate":6,"glass":7,"glow":8,
	"leather":9,"paper":10,"ceramic":11,"cloth":12,"bottle":13,"enamel":14,"wax":15,"rope":16}
var root := Node3D.new()
var palette: Dictionary
var buffers := {}
var shift := Vector3.ZERO
var collision := true
var body: StaticBody3D
var details := []
var limit := 0.

static func make_palette() -> Dictionary:
	var surface := ShaderMaterial.new()
	surface.shader = preload("patina.gdshader")
	surface.set_shader_parameter("grit",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	surface.set_shader_parameter("rust",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	surface.set_shader_parameter("bump",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	surface.set_shader_parameter("oxide_n",preload("res://assets/surfaces/rusty_metal_sheet_nor_gl_1k.jpg"))
	surface.set_shader_parameter("oxide_r",preload("res://assets/surfaces/rusty_metal_sheet_rough_1k.jpg"))
	surface.set_shader_parameter("wood",preload("res://assets/botanical/wood_table_001_diff_1k.jpg"))
	surface.set_shader_parameter("wood_n",preload("res://assets/surfaces/wood_table_001_nor_gl_1k.jpg"))
	surface.set_shader_parameter("stone_n",preload("res://assets/surfaces/sandstone_blocks_05_nor_gl_1k.jpg"))
	surface.set_shader_parameter("leather_d",preload("res://assets/surfaces/fabric_leather_01_diff_1k.jpg"))
	surface.set_shader_parameter("leather_n",preload("res://assets/surfaces/fabric_leather_01_nor_gl_1k.jpg"))
	surface.set_shader_parameter("leather_r",preload("res://assets/surfaces/fabric_leather_01_rough_1k.jpg"))
	surface.set_shader_parameter("linen_d",preload("res://assets/surfaces/rough_linen_diff_1k.jpg"))
	surface.set_shader_parameter("linen_n",preload("res://assets/surfaces/rough_linen_nor_gl_1k.jpg"))
	surface.set_shader_parameter("linen_r",preload("res://assets/surfaces/rough_linen_rough_1k.jpg"))
	var ballast := ShaderMaterial.new()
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
	var ball := SphereMesh.new()
	ball.radial_segments = 16
	ball.rings = 8
	ball.height = 1
	var stud := ball.duplicate() as SphereMesh
	stud.radial_segments = 8
	stud.rings = 3
	var torus := TorusMesh.new()
	torus.inner_radius = .4
	torus.outer_radius = .5
	torus.rings = 28
	torus.ring_segments = 6
	return {"surface":surface, "ballast":ballast, "shapes":{}, "meshes":{"box":BoxMesh.new(), "cylinder":drum, "pipe":pipe,
		"cone":cone, "sphere":ball, "torus":torus, "stud":stud, "turned":turned, "shaft":shaft}}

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

func task(source: Vector3, target: Vector3, colour: Color, power: float, reach: float,
		angle: float, radius: float, bounce: Color, extent: float, plane := Vector3.UP):
	return Task.mount(root,palette.surface,source+shift,target+shift,colour,power,reach,angle,radius,bounce,extent,plane)

func box(center: Vector3, size: Vector3, color: Color, mat: String = "base", yaw: float = 0.) -> void:
	part("box",center,size,color,mat,Basis(Vector3.UP,yaw) if yaw else Basis.IDENTITY)

func part(kind: String, center: Vector3, size: Vector3, color: Color, mat: String = "base", basis: Basis = Basis.IDENTITY) -> void:
	if kind=="cylinder":
		if collision and size.x>.7 and size.z>.7: kind = "pipe"
		elif limit>0. and size.x>.065 and size.z>.065: kind = "turned"
		elif not collision and limit==0.: kind = "shaft"
	elif kind=="sphere" and ((not collision and limit==0.) or size[size.max_axis_index()]<.104):
		kind = "stud"
	var key := kind if FINISH.has(mat) else kind + "/" + mat
	if not buffers.has(key): buffers[key] = PackedFloat32Array()
	var data: PackedFloat32Array = buffers[key]
	var c := color.srgb_to_linear()
	var x := basis.x * size.x
	var y := basis.y * size.y
	var z := basis.z * size.z
	var p := center + shift
	data.append_array(PackedFloat32Array([x.x,y.x,z.x,p.x, x.y,y.y,z.y,p.y, x.z,y.z,z.z,p.z,
		c.r,c.g,c.b,c.a, FINISH.get(mat,0),1. if kind=="box" else 0.,0,0]))

func beam(a: Vector3, end: Vector3, width: float, depth: float, color: Color, mat: String = "base") -> void:
	var v := end-a
	if v.is_zero_approx(): return
	var u := v.normalized()
	var s := u.cross(Vector3.UP if absf(u.y) < .99 else Vector3.BACK).normalized()
	part("box",(a+end)*.5,Vector3(width,v.length(),depth),color,mat,Basis(s,u,s.cross(u)))

func rod(a: Vector3, end: Vector3, radius: float, color: Color, mat: String = "base") -> void:
	var v := end-a
	if not v.is_zero_approx():
		part("cylinder",(a+end)*.5,Vector3(radius*2,v.length(),radius*2),color,mat,Basis(Quaternion(Vector3.UP,v.normalized())))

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
		mm.instance_count = int(buffers[key].size()/20.0)
		mm.buffer = buffers[key]
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = palette[mat]
		if limit>0.:
			inst.visibility_range_end = limit
			inst.visibility_range_end_margin = minf(2.,limit*.1)
		if not shadows: inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(inst)
	return root
