extends RefCounted
## A site's clouds and lantern light move with the same local root as the
## stonework. Clock and cloud textures are shared, no CPU particle updates.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const Forge=preload("res://scripts/relay_forge.gd")
enum { SEA, WREATH, WISP, SMOKE }
enum { FILAMENT, POLLEN, COAL, STAR, ORBIT, BLADE }
var cloud:=ShaderMaterial.new()
var glints:=ShaderMaterial.new()
var fine:=false
const Sockets=preload("jian_sockets.gd")
var steel:=ShaderMaterial.new()
var hour:=0

func setup(world)->void:
	fine=world.photo
	cloud.shader=preload("summit_weather.gdshader")
	cloud.set_shader_parameter("fine",fine)
	cloud.set_shader_parameter("billows",preload("cloud_banks.gd").billows())
	cloud.set_shader_parameter("vapour",world.realm.art.cloud.get_shader_parameter("vapour"))
	glints.shader=preload("summit_glints.gdshader")
	steel.shader=preload("sacred_jian.gdshader")
	steel.set_shader_parameter("wear",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	steel.set_shader_parameter("casting",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	steel.set_shader_parameter("bronze_face",preload("res://assets/finishes/jing_3.png"))
	steel.set_shader_parameter("mould",ImageTexture.create_from_image(preload("materials/bronze_relief.res")))
	set_period(world.daylight.period)

func set_period(period:int)->void:
	hour=period
	for mat in [cloud,glints,steel]:mat.set_shader_parameter("hour",hour)
	var solar:=preload("daylight.gd").sun_vector(hour)
	if not fine:
		solar=-[Vector3(.69,-.48,-.55),Vector3(.68,-.22,.84),Vector3(-.655,-.412,1),Vector3(-.81,-.29,.6)][hour].normalized()
	cloud.set_shader_parameter("sun_dir",solar)

func light(site:Node3D)->void:
	for lamp:OmniLight3D in site.get_node("ShrineLight").get_children():
		lamp.light_energy=lamp.get_meta("intensity")[hour]
		lamp.visible=lamp.light_energy>.01

func _glow(parent:Node3D,position:Vector3,hue:Color,radius:float,intensity:Array)->void:
	var lamp:=OmniLight3D.new()
	lamp.position=position
	lamp.light_color=hue
	lamp.omni_range=radius
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=103.
	lamp.distance_fade_length=41.
	lamp.light_indirect_energy=0.
	lamp.omni_attenuation=.89
	lamp.set_meta("intensity",intensity)
	parent.add_child(lamp)

func _bank(at:Node3D,label:String,center:Vector3,radii:Vector3,kind:int,strength:float,extinction:float,max_range:float)->void:
	var body:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=radii*2.
	mesh.material=cloud
	body.mesh=mesh
	body.name=label
	body.position=center
	body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	body.sorting_offset=[214.,63.,13.,0.][kind]
	body.visibility_range_end=max_range
	body.set_instance_shader_parameter("size_kind",Vector4(radii.x,radii.y,radii.z,kind))
	var phase:=fposmod(.33*center.x-.17*center.z,13.2)
	body.set_instance_shader_parameter("scatter_data",Vector4(strength,max_range,phase,extinction))
	at.add_child(body)

func _valley(site:Node3D,order:int)->void:
	var veil:=Node3D.new()
	veil.name="PassClouds"
	site.add_child(veil)
	var h:float=[0.,22.,-11.][order]
	_bank(veil,"Basin",Vector3(18,-132+h,26),Vector3(342,125,267),SEA,.89,.017,1940.)
	_bank(veil,"WesternPines",Vector3(-108,-46+h*.42,55),Vector3(145,72,131),WREATH,.78,.031,1480.)
	_bank(veil,"EastRift",Vector3(123,-73+h,71),Vector3(134,84,143),WREATH,.79,.035,1480.)
	# Banks spill over the saddle behind the halls. Keep a window around
	# the central axis so the arch, bridge deck and altar read in silhouette.
	_bank(veil,"Saddle",Vector3(4,8,-94),Vector3(152,61,82),WREATH,.39 if order==1 else .59,.028,1190.)
	_bank(veil,"BeneathBridge",Vector3(8,-25,77),Vector3(75,19,46),WISP,.59,.073,550.)
	if fine:
		_bank(veil,"WestLedge",Vector3(-53,-3,4),Vector3(41,17,62),WISP,.47,.068,470.)
		_bank(veil,"HighPines",Vector3(73,7,-38),Vector3(48,27,58),WISP,.43,.069,470.)
		_bank(veil,"GateCurrent",Vector3(-8,-14.51,106),Vector3(15,1.93,8),WISP,.28,.087,125.)

func _jewel(batch:Array,kind:int,position:Vector3,seed:float,phase:float,size:float,turn:=Basis.IDENTITY)->void:
	batch.append([Transform3D(turn,position),Color(float(kind),seed,phase,size)])

func _batch(site:Node3D,batch:Array)->void:
	var instances:=MultiMesh.new()
	var quad:=QuadMesh.new()
	quad.size=Vector2.ONE
	quad.material=glints
	instances.mesh=quad
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.use_custom_data=true
	instances.instance_count=batch.size()
	for n in batch.size():
		instances.set_instance_transform(n,batch[n][0])
		instances.set_instance_custom_data(n,batch[n][1])
	var draw:=MultiMeshInstance3D.new()
	draw.name="Glimmers"
	draw.multimesh=instances
	draw.extra_cull_margin=19.
	draw.visibility_range_end=522.
	draw.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	draw.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	site.add_child(draw)

func mount(site:Node3D,order:int,mesh:ArrayMesh,craft:ShaderMaterial)->void:
	_valley(site,order)
	var lamps:=Node3D.new()
	lamps.name="ShrineLight"
	site.add_child(lamps)
	var batch:Array=[]
	var rng:=RandomNumberGenerator.new()
	rng.seed=2243+order*167
	var focus:Vector3=mesh.get_meta("focus")
	match order:
		0:
			_glow(lamps,Vector3(0,3.1,0),Color("accdda"),8.,[.18,1.04,1.95,.87])
			var relic:=MeshInstance3D.new()
			var blades:Array=mesh.get_meta("blades")
			relic.mesh=blades[0]
			relic.scale=Vector3.ONE*.52
			relic.name="SwordSpirit"
			relic.material_override=steel
			relic.set_instance_shader_parameter("suspended",true)
			relic.position=Y*2.69
			relic.extra_cull_margin=.63
			site.add_child(relic)
			_bank(site,"BasinBreath",Y*.93,Vector3(9.,1.43,8.),WISP,.29,.21,196.)
			for j in (91 if fine else 47):
				_jewel(batch,FILAMENT,Vector3.ZERO,rng.randf(),rng.randf(),rng.randf_range(.046,.178))
			Sockets.mount(site,craft,fine)
			var peaks:=[]
			var gates:=[]
			for entry in Sockets.SITES:
				var transform:=Transform3D(Basis(Y,entry[2]),entry[0]).scaled_local(Vector3.ONE*entry[1])
				if entry[1]>4.:
					peaks.append(transform)
					for j in (42 if fine else 23):
						_jewel(batch,BLADE,entry[0],rng.randf(),rng.randf(),entry[1]*10.)
				else:gates.append(transform)
			Forge.many(site,"PeakSwords",blades[1],steel,peaks,[],0.,true)
			Forge.many(site,"GateSwords",blades[2],steel,gates,[],0.,true)
		1:
			_glow(lamps,focus+Y*5.28,Color("ffad55"),9.,[1.13,3.5,5.69,2.59])
			_bank(site,"Incense",focus+Y*9.84,Vector3(4.86,5.51,4.86),SMOKE,.85,1.59,290.)
			for j in (74 if fine else 32):
				var root:=focus+Y*4.62+Basis(Y,rng.randf()*TAU).z*rng.randf_range(.18,1.7)
				_jewel(batch,COAL,root,rng.randf(),rng.randf(),rng.randf_range(.116,.38))
			for plant:Transform3D in mesh.get_meta("beds"):
				if rng.randf()>(.71 if fine else .36):continue
				_jewel(batch,POLLEN,plant.origin+Y*1.24,rng.randf(),rng.randf(),rng.randf_range(.14,.43))
			for side:int in [-1,1]:
				_bank(site,"Dew"+str(side),Vector3(side*22.,2.,10.),Vector3(7.8,2.84,14.),WISP,.29,.174,171.)
		2:
			_glow(lamps,focus,Color("ffe0a1"),19.,[.57,3.34,6.87,2.68])
			_glow(lamps,Vector3(-12.4,1.65,8.),Color("ffb262"),13.,[0.,2.67,4.3,1.77])
			_glow(lamps,Vector3(12.4,1.65,8.),Color("ffbd80"),13.,[0.,2.67,4.3,1.77])
			var n:=0
			for p:Vector3 in [Vector3(-6,2,1),Vector3(-4,4,1),Vector3(-2,4.67,-1),Vector3(.3,3.8,-1),Vector3(3,3.8,.1),Vector3(3.9,.75,0),Vector3(1,-.81,-.43)]:
				_jewel(batch,STAR,focus+p,float(n)/7.,rng.randf(),4.7)
				n+=1
			for normal:Vector3 in [Z,Vector3(.6,.67,-.13),Vector3(-.5,.63,.24),Vector3(.17,1.,.155)]:
				var basis:=Basis(Quaternion(Y,normal.normalized()))
				var r:=11.17-.83*absf(normal.y)
				var count:=96 if fine else 52
				for j in count:
					_jewel(batch,ORBIT,focus,j/float(count),normal.y,r,basis)
	_batch(site,batch)
	light(site)
