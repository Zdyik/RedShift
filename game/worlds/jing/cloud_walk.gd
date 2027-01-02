extends RefCounted
## One finish per realm, shared by every approach to the two hanging halls.
var mat := ShaderMaterial.new()
var veil := ShaderMaterial.new()
var wisps := MultiMesh.new()
var cords := preload("taixu_cords.gd").new()
const U := Vector3.UP
const WALK = preload("materials/cloud_walk.res")
const HALL = preload("materials/cloud_hall.res")
const LEDGE = preload("materials/cloud_ledge.res")
const Heights = preload("taixu_heights.gd")
const REAR := Heights.REAR

func _init() -> void:
	mat.shader=preload("cloud_walk.gdshader")
	mat.set_shader_parameter("oak",preload("materials/weathered_planks_diff_2k.jpg"))
	mat.set_shader_parameter("oak_n",preload("materials/weathered_planks_nor_gl_2k.jpg"))
	mat.set_shader_parameter("oak_r",preload("materials/weathered_planks_rough_2k.jpg"))
	mat.set_shader_parameter("chips",preload("materials/wear/wood_peeling_paint_weathered_mask_1k.jpg"))
	mat.set_shader_parameter("rock",preload("materials/mossy_rock_diff_1k.jpg"))
	mat.set_shader_parameter("rock_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	mat.set_shader_parameter("oxide",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	mat.set_shader_parameter("mould",ImageTexture.create_from_image(preload("materials/bronze_relief.res")))
	mat.set_shader_parameter("beams",preload("materials/artisan/beams.png"))
	mat.set_shader_parameter("silk",preload("materials/artisan/silk.png"))
	veil.shader=preload("cloud_veil.gdshader")
	wisps.mesh=QuadMesh.new()
	wisps.mesh.material=veil
	wisps.transform_format=MultiMesh.TRANSFORM_3D
	wisps.use_custom_data=true
	wisps.instance_count=32*7
	# The seven spring lips share a single batch. Its frame follows the
	# original outward direction even when the whole district rebases.
	for i in 2:
		var side:=i*2.-1.
		_plume(i*2,Vector3.ZERO,Heights.MAIN_LIP*Vector3(side,1,1),Heights.MAIN_DROP,1.)
		_plume(i*2+1,Vector3(side*68.,0,0),Heights.WING_LIP,Heights.WING_DROP,.72)
	for i in REAR.size():
		var data:Vector4=REAR[i]
		_plume(i+4,Vector3(data.x,data.y,data.z),Heights.REAR_LIP*data.w,Heights.REAR_DROP[i],data.w)
	wisps.custom_aabb=AABB(Vector3(-207,-144,-202),Vector3(418,293,305))

func _plume(slot: int, center: Vector3, lip: Vector3, drop: float, radius: float) -> void:
	var out:=lip.normalized()
	var pose:=Transform3D(Basis(U.cross(out),U,out),center+lip)
	for i in 32:
		wisps.set_instance_transform(slot*32+i,pose)
		wisps.set_instance_custom_data(slot*32+i,Color(drop,radius,slot,.0))

func set_night(amount: float) -> void:
	mat.set_shader_parameter("night",amount)
	veil.set_shader_parameter("night",amount)

func _part(parent: Node3D, label: String, mesh: ArrayMesh, at: Vector3) -> void:
	var obj:=MeshInstance3D.new()
	obj.name=label
	obj.mesh=mesh
	obj.material_override=mat
	obj.position=at
	obj.extra_cull_margin=1.62
	parent.add_child(obj)

func _solid(body: StaticBody3D, p: Vector3, radius: float, height: float) -> void:
	var shape:=CylinderShape3D.new()
	shape.radius=radius
	shape.height=height
	var solid:=CollisionShape3D.new()
	solid.position=p+U*height*.5
	solid.shape=shape
	body.add_child(solid)

func place(group: Node3D, side: int, origin: Vector3) -> void:
	var wing:=Vector3(side*68.,0,0)
	var hall:=Node3D.new()
	hall.name="EastApproach" if side==1 else "WestApproach"
	hall.position=wing
	group.add_child(hall)
	_part(hall,"HangingBridge",WALK,origin-wing)
	_part(hall,"IncenseCourt",HALL,Vector3.ZERO)
	var body:=StaticBody3D.new()
	hall.add_child(body)
	_solid(body,Vector3(10.1,0,10.56),.133,8.91)
	for s: float in [-1.,1.]:
		var foot:=Vector3(s*4.57,.04,8.24)
		_solid(body,foot,.86,.22)
		_solid(body,foot+U*.22,.688,1.47)
		_solid(body,foot+U*1.68,.25,.51)
		_solid(body,origin-wing+Vector3(-s*12.,0,s*2.02),.126,8.57)
	# Ledges flank each cascade without sealing off the water. Break up
	# the two rims at different intervals. The rear islands are added once.
	var poses: Array[Transform3D]=[]
	var centre:=-wing
	var mouth:=side*.62025
	for offset: float in [-.196,.196,.337]:
		_grow(poses,centre,23.92,mouth+offset,.97)
	_grow(poses,centre,23.92,side*1.197,.81)
	_grow(poses,centre,23.92,side*1.919,1.06)
	for angle: float in [.059,.527,.697,-.667,-1.115,1.924]:
		_grow(poses,Vector3.ZERO,17.22,angle,.78)
	_rim(hall,poses)
	if side==1:
		cords.mount(group,mat)
		var mist:=MultiMeshInstance3D.new()
		mist.multimesh=wisps
		mist.name="SprayDrift"
		mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mist.visibility_range_end=1230.
		group.add_child(mist)
		for data in REAR:
			var rear:=Node3D.new()
			group.add_child(rear)
			rear.position=Vector3(data[0],data[1],data[2])
			var reach: float=data[3]
			poses=[]
			for angle: float in [-1.19,-.461,-.061,.59,1.42]:
				_grow(poses,Vector3.ZERO,23.92*reach,angle,reach)
			_rim(rear,poses)

func _grow(poses: Array[Transform3D], center: Vector3, radius: float, angle: float, scale_m: float) -> void:
	var turn:=Basis(U,angle)
	var seed:=angle*13.15+radius
	var size:=Vector3(scale_m*(1.+.31*cos(seed)),1.06+.61*sin(seed),scale_m)
	var p:=center+turn.z*(radius-.31*scale_m)+U*.026
	var cant:=Basis(Vector3.BACK,.124*sin(seed*.37))*Basis(Vector3.RIGHT,-.073*cos(seed*.45))
	poses.append(Transform3D((turn*cant).scaled_local(size),p))

func _rim(parent: Node3D, poses: Array[Transform3D]) -> void:
	var batches:=MultiMesh.new()
	batches.mesh=LEDGE
	batches.transform_format=MultiMesh.TRANSFORM_3D
	batches.instance_count=poses.size()
	for i in poses.size():batches.set_instance_transform(i,poses[i])
	var draw:=MultiMeshInstance3D.new()
	draw.name="CliffRunners"
	draw.multimesh=batches
	draw.lod_bias=.29
	draw.material_override=mat
	parent.add_child(draw)
