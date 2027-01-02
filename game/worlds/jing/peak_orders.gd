extends Node3D
## Three permanent mountain complexes. Coordinates remain local to each
## summit. Recentring the world translates the common visual/physics root.
const Sites=preload("peak_sites.gd")
const Windows=preload("casements.gd")
const Plants=preload("wilds_plants.gd")
const Rites=preload("summit_rites.gd")
const Vales=preload("hidden_vales.gd")
var world
var active:Dictionary={}
var stone:=preload("outcrop_mesh.gd").finish()
var rites:=Rites.new()

func setup(owner_world)->void:
	world=owner_world
	stone.set_shader_parameter("mountain",true)
	rites.setup(world)
	world.daylight.period_changed.connect(_lighting)

func _origin(i:int)->Vector3:
	var site:Dictionary=world.atlas.sites[world.atlas.CITIES[i]]
	var p:Vector2=site.pos-world.offset
	return Vector3(p.x,world.atlas.site_y(site),p.y)+Sites.THRONES[i]

func rebase()->void:
	for i:int in active:active[i].position=_origin(i)

func plan(at:Vector2)->void:
	for i in Sites.NAMES.size():
		var q:=_origin(i)
		var distance:=at.distance_to(Vector2(q.x,q.z)+world.offset)
		if active.has(i):
			if distance>2650.:
				active[i].queue_free()
				active.erase(i)
		elif distance<2450.:
			var site:=Node3D.new()
			site.name=Sites.NAMES[i]
			site.position=q
			active[i]=site
			add_child(site)
			_build(site,i)
			_light(site,world.daylight.period)

func _lighting(hour:int)->void:
	rites.set_period(hour)
	for i:int in active:_light(active[i],hour)

func _light(site:Node3D,hour:int)->void:
	rites.light(site)
	Vales.light(site.get_node("HiddenVale"),hour)
	site.get_node("Craft").material_override.set_shader_parameter("illumination",[0.,.65,1.,.17][hour])
	for lamp:OmniLight3D in site.get_node("Lanterns").get_children():
		lamp.light_energy=[0.,.95,2.2,.25][hour]
		lamp.visible=hour!=0

func _craft(i:int)->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=preload("peak_craft.gdshader")
	m.set_shader_parameter("stone",preload("materials/scans/stone_pathway_diff_2k.jpg"))
	m.set_shader_parameter("stone_normal",preload("materials/scans/stone_pathway_nor_gl_2k.jpg"))
	m.set_shader_parameter("wall",preload("materials/mossy_rock_diff_1k.jpg"))
	m.set_shader_parameter("plank",preload("materials/weathered_planks_diff_2k.jpg"))
	m.set_shader_parameter("copper",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
	m.set_shader_parameter("silk",preload("materials/artisan/silk.png"))
	m.set_shader_parameter("stone_arm",preload("materials/scans/stone_pathway_arm_2k.jpg"))
	m.set_shader_parameter("blocks",preload("materials/scans/stone_wall_diff_1k.jpg"))
	m.set_shader_parameter("block_normal",preload("materials/scans/stone_wall_nor_gl_1k.jpg"))
	m.set_shader_parameter("plank_normal",preload("materials/weathered_planks_nor_gl_2k.jpg"))
	m.set_shader_parameter("loam",preload("materials/forest/forrest_ground_01_diff_2k.jpg"))
	m.set_shader_parameter("school",i)
	return m

func _batch(parent:Node3D,mesh:Mesh,poses:Array)->void:
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for n in poses.size():mm.set_instance_transform(n,poses[n])
	var trees:=MultiMeshInstance3D.new()
	trees.multimesh=mm
	trees.extra_cull_margin=1.
	parent.add_child(trees)

func _groves(site:Node3D,body:StaticBody3D,i:int,poses:Array)->void:
	var grouped:Dictionary={}
	for n in poses.size():
		var t:Transform3D=poses[n]
		var garden:=t.origin.y> -18. and absf(t.origin.x)<42. and absf(t.origin.z)<132.
		var kind:="pine"
		if i==1 and n%3!=1:kind="blossom" if n%3==0 else "maple"
		elif world.photo and n%4==1:kind="juniper"
		var age:=(n/5)%3
		var tag:=[kind,age,1 if garden else 2]
		if not grouped.has(tag):grouped[tag]=[]
		grouped[tag].append(t)
		if garden or t.origin.y> -8.:
			world.district.trunks.fit(body,kind,age,t,world.photo)
	for key:Array in grouped:
		_batch(site,world.district.garden.mesh(key[0],key[1],key[2]),grouped[key])

# Dew collects on the shaded coursing and in the ledges beneath the
# parapets. Use the same local roots as the crags when the world shifts.
func _understory(site:Node3D,points:PackedVector4Array)->void:
	var plants:Plants=world.realm.sanctuary_beds.plants
	var clumps:Dictionary={}
	var rng:=RandomNumberGenerator.new()
	rng.seed=31339
	for point:Vector4 in points:
		var herb:=point.w<1.
		var kind:int=([Plants.SEDGE,Plants.FERN,Plants.HERBS] if herb else [Plants.BRUSH,Plants.FERN,Plants.ROSETTE])[rng.randi_range(0,2)]
		if not clumps.has(kind):clumps[kind]=[]
		var size:=point.w*(1.34 if herb else 1.07)
		var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(size,size*rng.randf_range(.78,1.14),size))
		var ink:=Color(.74,.91,.65,-3.-rng.randf())
		clumps[kind].append([Transform3D(basis,Vector3(point.x,point.y,point.z)),ink])
	for kind:int in clumps:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=plants.mesh(kind,0 if kind==Plants.HERBS else 1)
		mm.instance_count=clumps[kind].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,clumps[kind][j][0])
			mm.set_instance_custom_data(j,clumps[kind][j][1])
		var growth:=MultiMeshInstance3D.new()
		growth.multimesh=mm
		# A distant pier still reads through the silhouette of its ferns.
		# Keep the forest-floor distance unchanged everywhere else.
		var mat:=mm.mesh.surface_get_material(0).duplicate() as ShaderMaterial
		var reach:=59. if kind==Plants.HERBS or kind==Plants.SEDGE else 214.
		mat.set_shader_parameter("colony_reach",reach)
		growth.material_override=mat
		growth.visibility_range_end=reach+2.
		growth.visibility_range_end_margin=15.
		site.add_child(growth)

func _build(site:Node3D,i:int)->void:
	var mesh:ArrayMesh=load("res://worlds/jing/materials/sect%d.res"%i)
	var crags:=MeshInstance3D.new()
	crags.mesh=mesh
	crags.material_override=stone
	site.add_child(crags)
	var build:=MeshInstance3D.new()
	build.name="Craft"
	build.mesh=mesh.get_meta("stonework")
	build.lod_bias=1.36
	build.material_override=_craft(i)
	site.add_child(build)
	if world.photo:
		var trim:=MeshInstance3D.new()
		trim.name="Carving"
		trim.mesh=mesh.get_meta("trim")
		trim.material_override=build.material_override
		trim.visibility_range_end=169.
		trim.visibility_range_end_margin=10.
		site.add_child(trim)
		_understory(site,mesh.get_meta("shoots"))
	var body:=StaticBody3D.new()
	body.name="Landings"
	var hull:=ConcavePolygonShape3D.new()
	hull.backface_collision=true
	hull.set_faces(mesh.get_meta("collision"))
	var shape:=CollisionShape3D.new()
	shape.shape=hull
	body.add_child(shape)
	site.add_child(body)
	for item:Array in mesh.get_meta("scapes"):
		var shell:=MeshInstance3D.new()
		shell.mesh=world.district.architecture.projected(item[0],i)
		shell.transform=item[1]
		site.add_child(shell)
		Windows.submit(shell,shell.mesh,[Transform3D.IDENTITY])
		world.district._append({},body,item[0],i,shell.transform)
	_groves(site,body,i,mesh.get_meta("trees"))
	if i==1:
		var pot:MeshInstance3D=world.realm.kit.make("censer")
		pot.position=mesh.get_meta("focus")
		pot.scale=Vector3.ONE*4.
		site.add_child(pot)
		world.district.street_solids.fit(body,"censer",pot.transform)
		var beds:Array=[[],[],[]]
		for sprig:Transform3D in mesh.get_meta("beds"):
			var rank:=roundi((absf(sprig.origin.x)-17.9)/3.8)
			beds[posmod(rank+floori(sprig.origin.z/7.),3)].append(sprig)
		for n in 3:
			var herb:MeshInstance3D=world.realm.kit.make(["herb","peony","saffron"][n])
			_batch(site,herb.mesh,beds[n])
			herb.free()
		for p:Vector3 in mesh.get_meta("falls"):
			var spring:=Node3D.new()
			spring.position=p-Vector3(0,0,22)
			site.add_child(spring)
			world.realm._fall(spring,Vector3(0,0,22),156.+p.y)
	var lights:=Node3D.new()
	lights.name="Lanterns"
	site.add_child(lights)
	for anchor:Vector3 in mesh.get_meta("lamps"):
		var lamp:=OmniLight3D.new()
		lamp.position=anchor
		lamp.omni_range=6.
		lamp.light_color=Color("ffb86a")
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=80.
		lights.add_child(lamp)
	rites.mount(site,i,mesh,build.material_override)
	Vales.mount(self,site,i)
