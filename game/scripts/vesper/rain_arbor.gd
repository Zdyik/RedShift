extends RefCounted
## Civic tree stock. Reuse the three-dimensional Jing meshes at their
## actual split points, with a separate Vesper wet finish and wind field.
const F = preload("res://scripts/relay_forge.gd")
const Flora = preload("res://worlds/jing/flora.gd")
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

static func stand(parent: Node3D,id:int,poses:Array,seed_value:int,outer:=false,distant:=false) -> void:
	_init_library()
	var batches := {}
	var species: String = SPECIES[id]
	var shape: Vector2 = SHAPE[id]
	for i in poses.size():
		var pose: Transform3D = poses[i]
		var style := posmod(seed_value+i*7,3)
		# Keep the old height and spread envelopes, especially next to
		# rain collectors and overhead terminals. Plant the collar in soil.
		pose.basis = pose.basis.scaled_local(Vector3(shape.x,shape.y,shape.x))
		pose.origin.y += (.04 if outer else .008)
		if not batches.has(style): batches[style]=[]
		batches[style].append(pose)
	for age: int in batches:
		var group: Array = batches[age]
		var climate := []
		var bounds := AABB()
		var far: Mesh = garden.mesh(species,age,2)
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
			var m := garden.mesh(species,age,lod)
			var tag := ["Civic trees","Windblown crowns","Distant crowns"][lod] as String
			var draw := F.many(parent,tag,m,material,group,climate,0.,lod<2,1.2,1000.)
			draw.custom_aabb = bounds.grow(1.8)
			draw.visibility_range_begin = 0. if distant else [0.,102.,241.][lod]
			draw.visibility_range_end = [102.,241.,(684. if outer else 342.)][lod]
			draw.visibility_range_begin_margin = 0.
			draw.visibility_range_end_margin = 0.
			draw.lod_bias = .86
