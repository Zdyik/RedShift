extends Node3D
## Hand-placed districts share the atlas origin but stream independently of terrain tiles.
const Atlas = preload("atlas.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const SHRINE := Vector3(-112,91,308)
const LANDINGS := [SHRINE+Vector3(0,.05,19), Vector3(126,.18,618), Vector3(714,72.15,441)]
var world: Node3D
var kit := preload("relics.gd").new()
var tree_kit := preload("vow_tree.gd").new()
const ShrinePlants = preload("shrine_understory.gd")
var sanctuary_beds: ShrinePlants
var sites := {}
const Tablet = preload("materials/lettering/tablet.gd")
var rubbing := Tablet.new()
var mist := ShaderMaterial.new()
var cascades: RefCounted

func setup(host: Node3D) -> void:
	world = host
	mist.shader = preload("mistfall.gdshader")
	if world.bounce.enabled():
		mist.shader = preload("indirect/mistfall.gdshader")
	if world.photo:
		kit.mat.set_shader_parameter("photo",true)
		sanctuary_beds = ShrinePlants.new()
		kit.mat.set_shader_parameter("moss_bed",preload("materials/forest/forrest_ground_01_diff_2k.jpg"))
		kit.mat.set_shader_parameter("moss_relief",preload("materials/forest/forrest_ground_01_nor_gl_2k.jpg"))
		kit.mat.set_shader_parameter("moss_arm",preload("materials/forest/forrest_ground_01_arm_2k.jpg"))
		kit.mat.set_shader_parameter("cliff",load("res://worlds/jing/materials/rock_face_diff_2k.jpg"))
		kit.mat.set_shader_parameter("crevice",preload("materials/rock_face_nor_gl_2k.jpg"))
		kit.mat.set_shader_parameter("loam",preload("materials/scans/mud_forest_diff_2k.jpg"))
		mist.set_shader_parameter("photo",true)
		cascades = preload("spring_falls.gd").new(mist)

func _anchor(site: Dictionary) -> Vector3:
	var p: Vector2 = site.pos - world.offset
	return Vector3(p.x, world.atlas.site_y(site),p.y)

func rebase() -> void:
	for key in sites: sites[key].position = _anchor(world.atlas.sites[key])

func refresh(at: Vector2, resume := Signal()) -> void:
	for key in sites.keys():
		var site: Dictionary = world.atlas.sites[key]
		if at.distance_to(site.pos) > (2450. if site.city >= 0 else 950.):
			sites[key].queue_free()
			sites.erase(key)
	var nearby := Atlas.CITIES.duplicate()
	var home: Vector2i = world.atlas.cell(at)
	if not home in nearby: nearby.append(home)
	for key in nearby:
		if sites.has(key): continue
		var site: Dictionary = world.atlas.sites[key]
		if at.distance_to(site.pos) > (2210. if site.city >= 0 else 880.): continue
		var group := Node3D.new()
		group.name = site.title
		add_child(group)
		group.position = _anchor(site)
		sites[key] = group
		match site.city:
			0: await _shrine(group,resume)
			1:
				var docks := preload("quay.gd").new()
				group.add_child(docks)
				docks.build(world)
			2:
				var path := preload("precipice.gd").new()
				group.add_child(path)
				path.build(world)
			_:
				if site.sacred: _vow_tree(group)
				_add(group,"tablet",Vector3(-8,0,62),site.title)
				_add(group,"censer",Vector3(-6,0,61))
				for i in 4:
					_add(group,"grown" if i!=2 else "bed",Vector3(10+i*2.7,0,63))
				continue
		_add(group,"tablet",Vector3(-9.5,0,516),site.title)
		for side in [-1,1]:
			_add(group,"censer",Vector3(side*9.5,0,484))
			_add(group,"censer",Vector3(side*10.5,0,415))
		_lanterns(group,site.city)

func _vow_tree(group: Node3D) -> void:
	var grove := Node3D.new()
	group.add_child(grove)
	grove.position = Vector3(Atlas.TREE.x,0,Atlas.TREE.y)
	tree_kit.place(grove,world.photo)
	_add(grove,"tablet",Vector3(-4,0,22),Tablet.SACRED)
	_add(grove,"censer",Vector3(4,0,22))
	_add(grove,"circle",Vector3(0,0,15))
	var seeds := PackedVector2Array()
	for i in 22:
		var theta := .42+i*(TAU-.84)/21.
		var p := Basis(Vector3.UP,theta).z*(22.+sin(i*7.1)*2.)
		var tree := MeshInstance3D.new()
		tree.mesh = world.district.garden.mesh("pine" if i%2 else "blossom",i%3,0)
		tree.position = p
		tree.rotation.y = theta
		grove.add_child(tree)
		seeds.append(Vector2(p.x,p.z))
		if world.photo:
			if i%3==1: continue
			var herb_base := p*(.43+.31*absf(sin(i*2.7)))
			for j in (2+i%4):
				var spot := herb_base+Basis(Vector3.UP,j*2.4+i).x*(.82+.33*j)
				if not sanctuary_beds.open_soil(Vector2(spot.x,spot.z),0.): continue
				var bloom := _add(grove,"herb",spot)
				bloom.rotation.y=theta*3.+j*2.53
				bloom.scale *= .42+.56*absf(sin(i*3.1+j*2.53))
			continue
		for j in 4:
			var petal := _add(grove,"herb",p*(.43+.079*j)+Vector3(cos(j),0,sin(j)))
			petal.scale *= .64+.78*absf(sin(i*5.+j))
	if world.photo: sanctuary_beds.dress(grove,0.,seeds)

func _lanterns(parent: Node3D, style: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1136+style
	var lanterns := Node3D.new()
	lanterns.name = "Lanterns"
	parent.add_child(lanterns)
	for i in 86:
		var t := rng.randf_range(-1.,1.)
		var h := rng.randf_range(0.,1.)
		var p := Vector3(t*204.-h*64.,24.+h*h*106.,rng.randf_range(224.,487.))
		if style == 1: p.z += 149.
		_add(lanterns,"wish",p)
	lanterns.visible = world.daylight.period in [1,2]

func light_changed() -> void:
	mist.set_shader_parameter("energy",[1.,.72,.11,.87][world.daylight.period])
	kit.mat.set_shader_parameter("court_night",[.0,.65,1.,.17][world.daylight.period])
	if world.photo:
		cascades.time_of_day(world.daylight.period)
	for group in sites.values():
		var lamps: Node3D = group.get_node_or_null("Lanterns")
		if lamps: lamps.visible = world.daylight.period in [1,2]
		if group.has_meta("court_lamps"): group.get_meta("court_lamps").visible=world.daylight.period in [1,2]
		if group.has_meta("lamps"): group.get_meta("lamps").visible = world.district.lamps_on

func _add(group: Node3D, kind: String, p: Vector3, inscription := "") -> MeshInstance3D:
	var obj := kit.make(kind)
	group.add_child(obj)
	obj.position = p
	if not inscription.is_empty():
		# Glyphs change per instance. Geometry and material stay shared.
		obj.set_instance_shader_parameter("title_code",rubbing.indices(inscription))
	if kind == "censer":
		var light := OmniLight3D.new()
		light.light_color = Color("ff972f")
		light.light_energy = 2.1
		light.omni_range = 4.8
		light.position = Vector3.UP*1.41
		light.distance_fade_enabled = true
		light.distance_fade_begin = 25
		obj.add_child(light)
	if kind in ["censer","tablet","chest"]:
		var size: Vector3 = {"censer":Vector3(1.39,1.16,1.39),"tablet":Vector3(1.12,2.5,.59),"chest":Vector3(1.28,.94,.8)}[kind]
		_block(group,p+Vector3.UP*size.y*.5,size)
	return obj

func _block(parent: Node3D, p: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = size
	body.add_child(cs)
	body.position = p
	parent.add_child(body)

func _island(parent: Node3D, at: Vector3, scale_factor: float) -> Node3D:
	var group := Node3D.new()
	parent.add_child(group)
	group.position = at
	var form := 0 if scale_factor>=1. else (1 if at.x<0. else 2)
	var isle := _add(group,("bench%d"%form) if world.photo else "island",Vector3.ZERO)
	if world.photo: isle.rotation.y = at.x*.071
	isle.scale = Vector3.ONE*scale_factor
	if world.photo: world.district.geology.crags(group,scale_factor,at)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = CylinderShape3D.new()
	cs.shape.radius = 23.92*scale_factor
	cs.shape.height = 5.
	body.add_child(cs)
	body.position.y = -2.5
	group.add_child(body)
	return group

func _shrine(district: Node3D, resume: Signal) -> void:
	var style := 0
	var sanctuary := _island(district,SHRINE,1.)
	_add(sanctuary,"court",Vector3.ZERO)
	var lights:=Node3D.new()
	sanctuary.add_child(lights)
	district.set_meta("court_lamps",lights)
	lights.visible=world.daylight.period in [1,2]
	for z:float in kit.COURT_ROWS:
		for side:float in [-1.,1.]:
			var spill:=OmniLight3D.new()
			spill.position=Vector3(side*kit.COURT_SIDE,kit.COURT_WICK,z)
			spill.light_color=Color("8ce7ce")
			spill.omni_range=3.42
			spill.light_energy=1.37
			# Paper scatters the source across the whole side of the
			# diffuser. A pin-sized reflection would burn the metal rims.
			spill.light_specular=.087
			spill.light_size=.17
			spill.light_volumetric_fog_energy=.18
			spill.distance_fade_enabled=true
			spill.distance_fade_begin=19.
			spill.distance_fade_length=9.
			lights.add_child(spill)
	if not resume.is_null(): await resume
	for row in [["pagoda",0,-12],["pavilion",15,1],["pavilion",-15,1],["arch",0,10]]:
		var m := MeshInstance3D.new()
		m.mesh = world.district.architecture.projected(row[0],style)
		m.position = Vector3(row[1],0,row[2])
		sanctuary.add_child(m)
		preload("casements.gd").submit(m,m.mesh,[Transform3D.IDENTITY])
		if row[0] == "pagoda": _block(sanctuary,m.position+Vector3.UP*19.5,Vector3(10,39,10))
		elif row[0] == "arch":
			_block(sanctuary,m.position+Vector3.UP*8.6,Vector3(15,3.6,3))
			for x in [-6.35,6.35,-10.45,10.45]: _block(sanctuary,m.position+Vector3(x,3,0),Vector3(.75,6,.75))
		else:
			_block(sanctuary,m.position+Vector3.UP*5,Vector3(7,2,7))
			for x in [-2.75,2.75]:
				for z in [-2.75,2.75]: _block(sanctuary,m.position+Vector3(x,2,z),Vector3(.45,4,.45))
	if not resume.is_null(): await resume
	_copse(sanctuary,1.,20)
	if not resume.is_null(): await resume
	var halo := kit.make("halo")
	halo.rotation.x=PI*.5
	halo.scale=Vector3.ONE*7.8
	halo.position=Vector3(0,20,-19)
	sanctuary.add_child(halo)
	_add(sanctuary,"tablet",Vector3(-5,0,5),Tablet.TEMPLE)
	for a in [["circle",0,0],["censer",5,5],["chest",12,-7],["herb",-9,-6],["ore",9,5],["herb",-8,-6.7]]:
		_add(sanctuary,a[0],Vector3(a[1],.02,a[2]))
	for side in [-1,1]:
		if not resume.is_null(): await resume
		_fall(sanctuary,Vector3(side*14.,0,19.6),82.)
		var wing := _island(sanctuary,Vector3(side*68.,0,0),.72)
		var hall := MeshInstance3D.new()
		wing.add_child(hall)
		hall.mesh = world.district.architecture.projected("hall",1 if side>0 else 0)
		preload("casements.gd").submit(hall,hall.mesh,[Transform3D.IDENTITY])
		hall.position.z = -3.
		_block(wing,Vector3(0,7,-3),Vector3(22,14,14))
		if not resume.is_null(): await resume
		_copse(wing,.72,13)
		if not resume.is_null(): await resume
		_bridge(sanctuary,side)
		_fall(wing,Vector3(5,0,16.2),66.)
		for i in 8:
			var a := float(i)*2.38
			var p := Vector3(side*(49.+sin(a)*16.),sin(a*2.7)*11.-14.,cos(a)*23.-3.)
			if world.photo:
				var pebble := MeshInstance3D.new()
				pebble.mesh = world.district.geology.meshes[world.district.geology.ROCK]
				pebble.position = p
				pebble.rotation = Vector3(i*2.64,side*1.74,i*.92)
				pebble.scale = Vector3(1.4,2.9,1.8)*(.55+.13*i)
				pebble.lod_bias = .24
				sanctuary.add_child(pebble)
			else:
				var chip := _add(sanctuary,"island",p)
				chip.scale = Vector3.ONE*(.033+.009*i)
	for data in [[-64,43,-104,.64],[10,70,-148,1.13],[78,25,-86,.59]]:
		var crag := _island(sanctuary,Vector3(data[0],data[1],data[2]),data[3])
		var temple := MeshInstance3D.new()
		crag.add_child(temple)
		var back: bool = data[1] == 70
		temple.mesh = world.district.architecture.projected("hall" if back else "pagoda",1)
		preload("casements.gd").submit(temple,temple.mesh,[Transform3D.IDENTITY])
		if back:
			temple.scale *= 1.55
			_block(crag,Vector3.UP*11,Vector3(34,22,22))
			var wreath := _add(crag,"aura",Vector3(0,10,-12))
			wreath.rotation.x = PI*.5
			wreath.scale *= 12.
		else:
			_block(crag,Vector3.UP*19.,Vector3(10,38,10))
		_copse(crag,data[3],14)
		_fall(crag,Vector3(-6,0,23.6)*data[3],104.)

func _copse(group: Node3D, radius: float, count: int) -> void:
	var seeds := PackedVector2Array()
	for i in count:
		var a := .56+(TAU-1.12)*i/(count-1.)
		if absf(cos(a)) < .23: continue
		if world.photo:
			# Leave the spring runs through the orchard open on either bank.
			var mouth := .62025 if radius==1. else (.2994 if radius==.72 else -.249)
			if absf(wrapf(a-mouth,-PI,PI))<.17: continue
			if radius==1. and absf(wrapf(a+mouth,-PI,PI))<.17: continue
		var tree := MeshInstance3D.new()
		var reach := 20.6+1.94*sin(i*4.26+radius) if world.photo else 21.4
		tree.position = Vector3(sin(a)*reach,0,cos(a)*reach)*radius
		tree.rotation.y = a
		tree.mesh = world.district.garden.mesh("pine" if i%3 else "blossom",i%3,0)
		tree.scale *= .76+.34*absf(cos(2.31*i))
		if world.photo: tree.scale *= .96+.32*cos(i*4.75+group.position.x)
		group.add_child(tree)
		seeds.append(Vector2(tree.position.x,tree.position.z))
		var pos := tree.position*(.89+.062*sin(i*4.) if world.photo else .92)
		if world.photo and (i%4==1 or not sanctuary_beds.open_soil(Vector2(pos.x,pos.z),radius)): continue
		var flower := _add(group,"herb",pos)
		if world.photo: flower.rotation.y=a*2.78
		flower.scale *= .69+.56*cos(i*7.9) if world.photo else 1.65
	if world.photo: sanctuary_beds.dress(group,radius,seeds)

func _fall(group: Node3D, pos: Vector3, drop: float) -> void:
	if world.photo:
		var rocks = world.district.geology
		cascades.place(group,pos,drop,rocks.meshes[rocks.ROCK],rocks.meshes.fern_02_b)
		return
	var stream := MeshInstance3D.new()
	stream.mesh = CylinderMesh.new()
	stream.mesh.top_radius = 1.28
	stream.mesh.bottom_radius = 5.4
	stream.mesh.height = 1.
	stream.scale.y = drop
	stream.mesh.rings = 26
	stream.mesh.cap_top = false
	stream.mesh.cap_bottom = false
	stream.material_override = mist
	stream.set_instance_shader_parameter("stream",Vector4(drop,1.,0.,pos.x))
	stream.position = pos - Vector3.UP*drop*.499
	stream.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(stream)

func _bridge(group: Node3D, side: int) -> void:
	var builder := Forge.new()
	var origin := Vector3(37.4*side,0,0)
	for i in 63:
		builder.paint(Color("954e31").lightened(sin(i*8.)*.054),.61)
		builder.box(Vector3((i-31)*.451,-.025,0),Vector3(.44,.12,3.56))
	_block(group,origin-Vector3.UP*.16,Vector3(28.45,.38,3.5))
	for z in [-1.64,1.64]:
		builder.paint(Color("7b2422"),.52)
		for h in [.43,.98,-.31]:
			builder.box(Vector3(0,h,z),Vector3(28.37,.114 if h>0 else .48,.14))
		for i in 15:
			var foot := Vector3((i-7)*2.,0,z)
			builder.paint(Color("842921"),.4)
			builder.box(foot+Vector3.UP*.48,Vector3(.19,1.46,.19))
			builder.paint(Color("e0a959"),.33,.74,.51)
			builder.rod(foot+Vector3.UP*1.19,foot+Vector3.UP*1.45,.195,.01,6)
		_block(group,origin+Vector3(0,.52,z),Vector3(28.,1.12,.22))
	var mesh := MeshInstance3D.new()
	mesh.mesh = builder.mesh()
	mesh.mesh.surface_set_material(0,kit.mat)
	mesh.position = origin
	group.add_child(mesh)
