extends RefCounted
## The pot, gravel, trunk and crown share an origin. Preserve their authored
## offsets and imported mesh LODs. The gravel has a vertex below the base,
## so only the ceramic foot determines the contact plane.
const SOURCE := "res://assets/botanical/potted_plant_01/potted_plant_01_1k.gltf"
const ATLAS := "res://assets/botanical/potted_plant_01/textures/potted_plant_01_leaves_"
const UP := Vector3.UP
const CHANNELS := ["diff","nor_gl","alpha","rough"]

static func ready()->bool:
	for channel in CHANNELS:
		if not ResourceLoader.exists(ATLAS+channel+"_1k.jpg"):return false
	return true

static func pot(kit,p:Vector3,h:float,region:int):
	if not Mats.cache.has(SOURCE):
		if not ResourceLoader.exists(SOURCE) or not ready():
			kit.contact(p,Vector2(.47,.47),.219,.61,1.)
			preload("res://scripts/relay_botany.gd").pot(kit.f,p,h,region)
			return
		var plant:Node3D=load(SOURCE).instantiate()
		var parts:=[]
		for part:MeshInstance3D in plant.find_children("*","MeshInstance3D",true,false):
			var mesh:Mesh=part.mesh
			if String(part.name).ends_with("_leaves"):
				mesh=mesh.duplicate()
				mesh.surface_set_material(0,foliage(false))
			parts.append([mesh,part.transform])
		Mats.cache[SOURCE]=parts
		plant.free()
	var factor:=h/1.33646
	var spin:=Basis(UP,region*1.93+p.x*.91-p.z*1.36)
	var base:=Vector3(p.x,maxf(p.y,.024),p.z)
	var frame:=Transform3D(spin.scaled(Vector3.ONE*factor),base)
	for piece in Mats.cache[SOURCE]:
		kit.fittings.append([piece[0],frame*piece[1],19.])
	# Narrow foot shadow on the floor, with a broader penumbra on the rug.
	var diameter:=.3854*factor
	kit.contact(base,Vector2.ONE*(diameter-.04),.078,.75,1.)
	kit.contact(base,Vector2.ONE*diameter,.246,.28,1.)

static func foliage(trailing:bool)->ShaderMaterial:
	var key:="trailing_pelargonium" if trailing else "potted_pelargonium"
	if not Mats.cache.has(key):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://shaders/relay_houseplant.gdshader")
		for channel in CHANNELS:
			mat.set_shader_parameter("leaf_"+channel,load(ATLAS+channel+"_1k.jpg"))
		mat.set_shader_parameter("trailing",trailing)
		Mats.cache[key]=mat
	return Mats.cache[key]
