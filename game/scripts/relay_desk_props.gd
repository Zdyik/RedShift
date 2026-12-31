extends RefCounted
## Tabletop props in metres. Each imported scene is unpacked just once.
## Keep the interactive tablet, optics and book slots unobstructed.
const PENS := "res://assets/furniture/stationery_supplies/stationery_supplies_1k.gltf"
const RANGEFINDER := "res://assets/furniture/Camera_01/Camera_01_1k.gltf"
const FIELD_GLASSES := "res://assets/furniture/binoculars/binoculars_1k.gltf"
const UP := Vector3.UP

static func place(kit,kind:int,deck:int,work:=0):
	var variation:=sin(deck*2.09)
	if kind==6:
		# The journal occupies the front left corner. Keep the eraser and
		# loose pen within reach beside it, below the edge of the display.
		var left:=Vector3(-2.492,.9,-.345+.052*work)
		var right:=Vector3(.777,.9,-.24)
		_scatter(kit,PENS,left,-.64+.266*work+.083*variation)
		_scatter(kit,FIELD_GLASSES if work==1 else RANGEFINDER,right,-.31+.17*variation+.307*work)
	elif kind==5:
		_scatter(kit,FIELD_GLASSES,Vector3(1.742,.9,-1.788),.27+.16*variation)

static func _scatter(kit,path:String,pt:Vector3,yaw:float):
	if not Mats.cache.has(path):
		var scene:Node3D=load(path).instantiate()
		var parts:=scene.find_children("*","MeshInstance3D",true,false)
		if scene is MeshInstance3D:parts.append(scene)
		Mats.cache[path]=_pencils(parts) if path==PENS else _camera_parts(parts,path)
		scene.free()
	var orientation:=Basis(UP,yaw)
	var frame:=Transform3D(orientation,pt)
	for piece in Mats.cache[path]:
		kit.fittings.append([piece[0],frame*piece[1],15.])
	# Reuse the room's batched contact mesh. Shadows below the flat
	# straps are kept separate from the denser mark under each body.
	var bottom:=pt.y+.0012
	if path==PENS:
		kit.contact(pt,Vector2(.078,.078),.039,.68,1.,orientation,bottom)
		kit.contact(frame*Vector3(.09,0,.075),Vector2(.043,.017),.012,.52,.19,orientation*Basis(UP,-.29),bottom)
		kit.contact(frame*Vector3(.053,0,.12),Vector2(.136,.008),.009,.5,.48,orientation*Basis(UP,.08),bottom)
	elif path==RANGEFINDER:
		kit.contact(pt,Vector2(.142,.046),.047,.77,.45,orientation,bottom)
		kit.contact(frame*Vector3(0,0,.039),Vector2(.061,.054),.04,.37,.83,orientation,bottom)
	else:
		kit.contact(frame*Vector3(0,0,-.008),Vector2(.137,.096),.053,.68,.7,orientation,bottom)

# The camera and binoculars consist of several meshes with a common
# origin. Keep their original transforms and LODs, seat them as a unit.
static func _camera_parts(parts:Array,path:String)->Array:
	var finishes:={}
	var assembled:=[]
	var floor_y:=INF
	for part:MeshInstance3D in parts:
		var t:=part.transform
		for i in part.mesh.get_surface_count():
			var verts:PackedVector3Array=part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for v in verts:floor_y=minf(floor_y,(t*v).y)
		# Keep imported geometry, skin names and LOD data, using our
		# coated glass in place of unsupported glTF transmission.
		var model:Mesh=part.mesh.duplicate()
		for j in model.get_surface_count():
			var name:=model.surface_get_material(j).resource_name
			if not finishes.has(name):
				var mat:=ShaderMaterial.new()
				mat.shader=preload("res://shaders/relay_optics.gdshader")
				var glass:=name in ["Camera_01_lens","binoculars_glass"]
				mat.set_shader_parameter("glass",glass)
				mat.set_shader_parameter("rangefinder",path==RANGEFINDER)
				if not glass:
					var stem:=path.get_base_dir()+"/textures/"+name
					mat.set_shader_parameter("pigment",load(stem+"_diff_1k.jpg"))
					mat.set_shader_parameter("packed_arm",load(stem+"_arm_1k.jpg"))
					mat.set_shader_parameter("surface_n",load(stem+"_nor_gl_1k.jpg"))
				finishes[name]=mat
			model.surface_set_material(j,finishes[name])
		assembled.append([model,t])
	for item in assembled:
		var t:Transform3D=item[1]
		t.origin.y-=floor_y
		item[1]=t
	return assembled

# The source file lays out nine individual objects for inspection.
# Splay the pencils from the bottom of the cup. All nine share an atlas.
static func _pencils(parts:Array)->Array:
	var batch:=SurfaceTool.new()
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material:Material
	var index:=0
	for part:MeshInstance3D in parts:
		var key:=String(part.name).trim_prefix("stationery_supplies_")
		var bounds:=part.mesh.get_aabb()
		var rot:=Basis.IDENTITY
		var foot:=Vector3.ZERO
		match key:
			"pencilcup":pass
			"eraser":
				foot=Vector3(.09,0,.075)
				rot=Basis(UP,-.29)
			"pen_fancy":
				foot=Vector3(.053,0,.12)
				rot=Basis(UP,.08)
			_:
				var sweep:=Basis(UP,index*TAU/6.)
				rot=sweep*Basis(Vector3.BACK,PI*.5-.17-.09*sin(index*2.42))
				foot=sweep.x*.012+UP*.006
				index+=1
		var bottom:=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
		if key not in ["eraser","pencilcup","pen_fancy"]:
			bottom=Vector3(bounds.position.x,0,0)
		batch.append_from(part.mesh,0,Transform3D(rot,foot-rot*bottom))
		material=part.mesh.surface_get_material(0)
	batch.set_material(material)
	return [[batch.commit(),Transform3D.IDENTITY]]
