extends RefCounted
## Civic tree stock. Reuse the three-dimensional Jing meshes at their
## actual split points, with a separate Vesper wet finish and wind field.
const F = preload("res://scripts/relay_forge.gd")
const Flora = preload("res://worlds/jing/flora.gd")
const Cultivars = preload("rain_cultivars.gd")
static var nursery := Cultivars.new()
const Plan = preload("plan.gd")
const SPECIES := ["blossom","pine","pine","blossom","willow","maple"]
const SHAPE := [Vector2(.91,.82),Vector2(.58,.98),Vector2(.62,1.07),
	Vector2(.87,.86),Vector2(1.06,.99),Vector2(.53,.53)]
static var garden: Flora
static var material: ShaderMaterial

static func _init_library() -> void:
	if garden: return
	garden = Flora.new()
	garden.set_photo(true)
	# Rebind the original textures without modifying the shared material.
	var original: ShaderMaterial = preload("res://worlds/jing/trees/crown_material.res")
	material = ShaderMaterial.new()
	material.shader = preload("res://shaders/vesper/rain_arbor.gdshader")
	for param in ["bark","bark_n","bark_r","pine_bark","pine_n","pine_arm",
			"needles","needles_a","needles_n","leaflet","leaflet_a","leaflet_n","single","single_a","single_n"]:
		material.set_shader_parameter(param,original.get_shader_parameter(param))
	material.set_shader_parameter("tufts",preload("res://worlds/jing/trees/bough_atlas.res"))

# Mix species by stand and age. Street-tree pits in the rain district
# carry a palm standard, the larger groves keep their weeping willows.
static func stock(id:int,age:int,outer:bool,seed_value:int) -> String:
	match id:
		0: return "ginkgo" if age!=1 else "blossom"
		1: return "windmill" if age!=2 else "pine"
		2: return "ginkgo" if age==2 else "pine"
		3: return "windmill" if age==1 else "blossom"
		4:
			if (outer and age==2) or (not outer and age==posmod(seed_value+1,3)): return "windmill"
		5: return "ginkgo" if age==1 else "maple"
	return SPECIES[id]

static func stand(parent: Node3D,id:int,poses:Array,seed_value:int,outer:=false,distant:=false) -> void:
	_init_library()
	var batches := {}
	var shape: Vector2 = SHAPE[id]
	for i in poses.size():
		var pose: Transform3D = poses[i]
		var style := posmod(seed_value+i*7,3)
		# Keep the old height and spread envelopes, especially next to
		# rain collectors and overhead terminals. Plant the collar in soil.
		var kind := stock(id,style,outer,seed_value)
		var size := shape
		if kind=="windmill": size=Vector2(maxf(.82,shape.x),maxf(.91,shape.y))
		elif kind=="ginkgo": size=Vector2(maxf(.74,shape.x),maxf(.85,shape.y))
		pose.basis = pose.basis.scaled_local(Vector3(size.x,size.y,size.x))
		pose.origin.y += (.04 if outer else .008)
		if not batches.has(style): batches[style]=[]
		batches[style].append(pose)
	for age: int in batches:
		var group: Array = batches[age]
		var climate := []
		var bounds := AABB()
		var species := stock(id,age,outer,seed_value)
		var custom := species in ["windmill","ginkgo"]
		var far: Mesh = nursery.mesh(species,age,2) if custom else garden.mesh(species,age,2)
		for i in group.size():
			var pose: Transform3D = group[i]
			var box: AABB = pose*far.get_aabb()
			bounds=box if i==0 else bounds.merge(box)
			var ink: Color = Plan.INK[id]
			climate.append(Color(ink,fposmod(.12+pose.origin.x*.236+pose.origin.z*.141,1.)))
		# Use the same bounds for all levels. The raised station camera sees
		# several beds through a single view, so split by tree age as well.
		var first := 2 if distant else 0
		for lod in range(first,3):
			var m: Mesh = nursery.mesh(species,age,lod) if custom else garden.mesh(species,age,lod)
			var tag := ["Civic trees","Windblown crowns","Distant crowns"][lod] as String
			var draw := F.many(parent,tag,m,material,group,climate,0.,lod<2,1.2,1000.)
			draw.custom_aabb = bounds.grow(1.8)
			draw.visibility_range_begin = 0. if distant else [0.,102.,241.][lod]
			draw.visibility_range_end = [102.,241.,(684. if outer else 342.)][lod]
			draw.visibility_range_begin_margin = 0.
			draw.visibility_range_end_margin = 0.
			draw.lod_bias = .86
