extends Node3D
## Blue hour on Vesper. Only the nearby street lights need real light sources.
const PlanetEnvironment = preload("res://scripts/planet_environment.gd")
const Air = preload("res://scripts/local_air.gd")
const AirCycle=preload("res://scripts/air_cycle.gd")
var weather_cycle:AirCycle
const Plan = preload("res://scripts/vesper/plan.gd")
const Bridge = preload("res://scripts/vesper/motor_bridge.gd")
const Link = preload("res://scripts/vesper/motor_link.gd")
const Auto = preload("res://scripts/vesper/motor_trunk.gd")
const HighLine = preload("res://scripts/vesper/skyrail.gd")
const RAMP_RES := Plan.BLOCK*3
const LOCAL_RAMPS := 5
const UPPER_RAMPS := [15,16,17,18]
const BRAID_TILES := [Vector2i(-2,-1),Vector2i(-1,-1),Vector2i(0,-1),
	Vector2i(-1,0),Vector2i.ZERO,Vector2i(1,0)]
const BRAID_START := 9
static var _rain_atlas:ImageTexture
static var _collector_atlas:ImageTexture
var pavement:ShaderMaterial
const QuayLights = preload("res://scripts/vesper/quay_lights.gd")
const HAZE := [Color("297887"),Color("517483"),Color("456599"),Color("805477"),Color("417c71"),Color("576c7c")]
var target := HAZE[0] as Color
var env: Environment
var lamps: Array[Light3D] = []
var frontages:Image
var shadow_sources:Array[Light3D]=[]
var quality := 2
var shelter := 0.
var was_indoors := false
var plaza := 0.
var high := 0.
var viaduct := 0.
var rain := MultiMeshInstance3D.new()
const RainOptics=preload("res://scripts/rain_optics.gd")
var _rain_optics:RainOptics
var _impacts: MultiMeshInstance3D
var rebound: ShaderMaterial
var rain_center := Vector2i.MAX
var rain_origin := Vector2i.MAX
var water := preload("res://scripts/planet_water.gd").new()
var tide_origin := Vector2i.ZERO
var harbour_bed: Node3D
var quay_lights: QuayLights
var bed_origin := Vector2i.MAX
var breakers: Array[Node3D] = []
var _sea_lighting: Array[ShaderMaterial] = []
var last := Vector2i.MAX
var key := OmniLight3D.new()
var moon := DirectionalLight3D.new()
var _shadow_view:=Vector2.INF

func _ready() -> void:
	var world := PlanetEnvironment.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://shaders/vesper/sky.gdshader")
	sky_material.set_shader_parameter("night",preload("res://assets/vesper/modern_buildings_night_2k.hdr"))
	sky_material.set_shader_parameter("cloud_bank",preload("res://worlds/jing/materials/kloppenheim_03_puresky_2k.hdr"))
	sky_material.set_shader_parameter("dusk",preload("res://worlds/jing/materials/qwantani_dusk_2_puresky_2k.hdr"))
	env = world.build_profile(PlanetEnvironment.Profile.VESPER, quality, sky_material, moon)
	env.ambient_light_color = Color("a9bbcc")
	env.ambient_light_energy = .29
	env.tonemap_white = 7.5
	env.adjustment_saturation = 1.09
	env.adjustment_contrast = 1.065
	env.glow_intensity = .24
	env.glow_hdr_threshold = 1.14
	env.glow_hdr_scale = 1.93
	env.glow_hdr_luminance_cap = 6.4
	env.glow_bloom = 0.
	for i in 7: env.set_glow_level(i,[.62,.51,.33,.23,.117,.026,0.][i])
	env.fog_density = .00173
	env.fog_light_color = target
	env.fog_light_energy = .67
	env.fog_sky_affect = .15
	env.volumetric_fog_length = 64.
	env.volumetric_fog_albedo = Color("a7c8da")
	env.volumetric_fog_ambient_inject = .075
	# Start clear even on the first frame, before follow() knows the
	# district. The street-level shafts use the existing shadowed cones.
	env.volumetric_fog_density = .00064
	env.volumetric_fog_anisotropy = .39
	env.volumetric_fog_sky_affect = .04
	env.volumetric_fog_temporal_reprojection_amount = .71
	# Contacts which can disappear behind the camera are handled on the
	# receiver. Keep the screen-space term short; preserve direct highlights.
	env.ssao_intensity = 2.17
	env.ssao_light_affect = .29
	env.ssao_detail = .94
	env.ssao_sharpness = .85
	env.ssil_radius = 1.21
	env.ssil_intensity = 1.04
	world.environment = env
	add_child(world)
	weather_cycle=AirCycle.install(self,env,AirCycle.Climate.VESPER)
	moon.add_to_group(&"dive_light")
	moon.rotation_degrees = Vector3(-48.,-32.,0.)
	moon.light_color = Color("a9d6ff")
	moon.light_energy = .57
	if quality >= 2:
		PlanetEnvironment.MicroSun.direct(moon,105.)
		# Vesper stays at blue hour rather than receiving a midday sun.
		moon.light_angular_distance = .36
		moon.shadow_blur = .58
	else:
		moon.light_angular_distance = 1.3
	add_child(moon)
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/vesper/drizzle.gdshader")
	_rain_optics=RainOptics.new(get_parent(),material)
	# Downward road luminaires alternate with warm or coloured shop spill.
	for i in 36:
		var lamp: Light3D
		if i%2 == 0:
			var cone := SpotLight3D.new()
			cone.spot_angle = 61.
			cone.spot_angle_attenuation = .88
			cone.spot_range = 17.
			cone.spot_attenuation = 1.51
			cone.shadow_bias = .018
			cone.shadow_normal_bias = .32
			cone.shadow_blur = 1.25
			lamp = cone
		else:
			var spill := OmniLight3D.new()
			spill.omni_range = 11.
			spill.shadow_bias = .021
			spill.shadow_normal_bias = .39
			spill.shadow_blur = 1.18
			lamp = spill
		lamp.visible = false
		lamp.light_specular = .48 if i%2 == 0 else .37
		lamp.light_size = .21 if i%2 == 0 else .48
		lamp.light_volumetric_fog_energy = 1.02 if i%2 == 0 else .19
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 33.
		lamp.distance_fade_length = 14.
		lamp.distance_fade_shadow = 12.
		add_child(lamp)
		if quality>=2 and i%2==0:
			_attach_lamp_air(lamp)
		lamps.append(lamp)
	key.light_color = Color("95e9ff")
	key.light_energy = .74
	key.omni_range = 6.
	key.light_cull_mask = Actor.CHAR_LAYER
	key.light_volumetric_fog_energy = 0.
	add_child(key)
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.mesh = QuadMesh.new()
	var paired:=0 if quality==0 else (1792 if quality>1 else 1024)
	var airborne:int=[4100,8100,13300][quality]
	drops.instance_count = paired+airborne+RainOptics.SPRAY_COUNT
	drops.custom_aabb = AABB(Vector3(-25.,-14.,-25.),Vector3(50.,28.,50.))
	material.set_shader_parameter("budget",float(airborne))
	material.set_shader_parameter("rain_detail",quality)
	material.set_shader_parameter("boundary_m",float(Plan.HALF))
	rain.material_override = material
	rain.multimesh = drops
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(rain)
	if quality>1:
		# A denser, smaller grid at the camera. Only 9x9 cells can
		# generate a 3D rebound and they share one indexed surface.
		rebound=ShaderMaterial.new()
		rebound.shader=preload("res://shaders/vesper/impact.gdshader")
		rebound.set_shader_parameter("harbour_panorama",preload("res://assets/vesper/modern_buildings_night_2k.hdr"))
		var rims:=MultiMesh.new()
		rims.transform_format=MultiMesh.TRANSFORM_3D
		rims.mesh=preload("res://scripts/drop_impact.gd").rain()
		rims.instance_count=9*9
		rims.custom_aabb=drops.custom_aabb
		_impacts=MultiMeshInstance3D.new()
		_impacts.multimesh=rims
		_impacts.material_override=rebound
		_impacts.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rain.add_child(_impacts)
	var ocean := ShaderMaterial.new()
	ocean.shader = preload("res://shaders/vesper/sea.gdshader")
	ocean.render_priority = -20
	ocean.set_shader_parameter("harbour_panorama",preload("res://assets/vesper/modern_buildings_night_2k.hdr"))
	for layer in [&"cloud_bank",&"dusk"]:
		ocean.set_shader_parameter(layer,sky_material.get_shader_parameter(layer))
	ocean.set_shader_parameter("moon_direction",moon.basis.z.normalized())
	var tint:=moon.light_color.srgb_to_linear()
	ocean.set_shader_parameter("moon_colour",Vector3(tint.r,tint.g,tint.b)*moon.light_energy)
	_sea_lighting.append(ocean)
	preload("res://scripts/ripple_spectrum.gd").bind(ocean)
	if RenderingServer.get_rendering_device(): _foam_maps(ocean)
	ocean.set_shader_parameter("rain_detail",quality)
	ocean.set_shader_parameter("boundary_m",float(Plan.HALF))
	water.position.y = -3.
	water.material_override = ocean
	water.extra_cull_margin = 270.
	water.visible = false
	# Keep 14 intervals per nominal block. The immersion shader uses
	# the same 238 intervals when reconstructing the face at the lens.
	water.install(self, ocean, 17. * Plan.BLOCK, 17 * 14 - 1)
	preload("res://scripts/dive_view.gd").attach(water,ocean,preload("res://shaders/vesper/sea_medium.gdshader"),2.)

# A repeating lattice supplies all sizes of eddies, instead of hashing
# four corners at each scale in every fragment. Air cells use a different
# field: the distance between nearest and next-nearest sites vanishes at
# the film separating two bubbles. Both are generated once per ocean.
func _foam_maps(ocean:ShaderMaterial) -> void:
	var noise:=FastNoiseLite.new()
	noise.seed=91841
	noise.fractal_type=FastNoiseLite.FRACTAL_NONE
	noise.noise_type=FastNoiseLite.TYPE_VALUE
	noise.frequency=1.
	var lattice:=noise.get_image(192,192)
	lattice.generate_mipmaps()
	ocean.set_shader_parameter("foam_lattice",ImageTexture.create_from_image(lattice))
	noise.noise_type=FastNoiseLite.TYPE_CELLULAR
	noise.cellular_distance_function=FastNoiseLite.DISTANCE_EUCLIDEAN
	noise.cellular_return_type=FastNoiseLite.RETURN_DISTANCE2_SUB
	noise.frequency=.106
	var cells:=noise.get_seamless_image(256,256)
	cells.generate_mipmaps()
	ocean.set_shader_parameter("foam_cells",ImageTexture.create_from_image(cells))

# Only the seaward side of the quay needs a submerged floor. Both draws
# follow the view, snapping their geometry to fixed sites in the shader.
func _follow_bed(eye: Vector3, origin: Vector2i, indoor: bool) -> void:
	var at := Vector2(eye.x,eye.z)+Vector2(origin)*Plan.BLOCK
	var wet := not indoor and eye.y< -1.28 and maxf(absf(at.x),absf(at.y))>Plan.HALF-.55
	if not wet:
		if harbour_bed: harbour_bed.hide()
		return
	if not harbour_bed:
		harbour_bed=Node3D.new()
		harbour_bed.name="HarbourBed"
		add_child(harbour_bed)
		for rubble in [false,true]:
			var patch:GeometryInstance3D
			if rubble:
				var rock:=SphereMesh.new()
				rock.radius=1.
				rock.height=2.
				rock.radial_segments=15 if quality>0 else 10
				rock.rings=8 if quality>0 else 5
				var field:=MultiMesh.new()
				field.transform_format=MultiMesh.TRANSFORM_3D
				field.mesh=rock
				field.instance_count=2048 if quality>0 else 1024
				for i in field.instance_count:field.set_instance_transform(i,Transform3D.IDENTITY)
				var stones:=MultiMeshInstance3D.new()
				stones.multimesh=field
				patch=stones
			else:
				var shelf:=PlaneMesh.new()
				shelf.size=Vector2.ONE*24.
				shelf.subdivide_width=191
				shelf.subdivide_depth=191
				var floor_mesh:=MeshInstance3D.new()
				floor_mesh.mesh=shelf
				patch=floor_mesh
			var ground:=ShaderMaterial.new()
			ground.shader=preload("res://shaders/vesper/harbour_bed.gdshader")
			ground.set_shader_parameter("rubble",rubble)
			ground.set_shader_parameter("boundary_m",float(Plan.HALF))
			# Reuse the local Poly Haven aggregate and mineral scans.
			ground.set_shader_parameter("mineral",preload("res://assets/vesper/wear/concrete_layers_02_diff_2k.jpg"))
			ground.set_shader_parameter("grit",preload("res://assets/vesper/paving/asphalt_04_disp_2k.jpg"))
			patch.material_override=ground
			if not rubble or quality<2:patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			patch.custom_aabb=AABB(Vector3(-85.,-9.,-85.),Vector3(170.,15.,170.))
			harbour_bed.add_child(patch)
		quay_lights=QuayLights.new()
		harbour_bed.add_child(quay_lights)
	harbour_bed.position=Vector3(eye.x,-8.,eye.z)
	if bed_origin!=origin:
		bed_origin=origin
		for i in 2:
			var patch:=harbour_bed.get_child(i) as GeometryInstance3D
			patch.material_override.set_shader_parameter("origin_m",Vector2(origin)*Plan.BLOCK)
	quay_lights.follow(eye,origin,quality)
	harbour_bed.show()

# The grid wraps all the way around the core. An even interval count
# puts an actual edge on its apex, even on the medium preset.
func _body_material(wall:bool) -> ShaderMaterial:
	var body:=ShaderMaterial.new()
	body.shader=preload("res://shaders/vesper/breaker_body.gdshader")
	body.set_shader_parameter("at_wall",wall)
	for uniform_name in ["foam_lattice","foam_cells","moon_direction","moon_colour"]:
		body.set_shader_parameter(uniform_name,water.material_override.get_shader_parameter(uniform_name))
	_sea_lighting.append(body)
	body.render_priority=-19
	return body

# Only allocate sea spray on a visit to the breakwater. One bounded
# strip per visible wall means a corner can break on both sides.
func _breaker_strip() -> Node3D:
	var strip := Node3D.new()
	strip.name="Breakwater"
	add_child(strip)
	var count := 44 if quality>1 else 24
	var beads := 152 if quality>1 else 48
	for sheets in [true,false]:
		var mm := MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		if sheets:
			var tongue := PlaneMesh.new()
			tongue.subdivide_width=35 if quality>1 else 19
			tongue.subdivide_depth=19 if quality>1 else 11
			mm.mesh=tongue
		else:
			mm.mesh=QuadMesh.new()
		mm.instance_count=count*2 if sheets else count*beads
		for i in mm.instance_count: mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.custom_aabb=AABB(Vector3(-40.,-5.,-40.),Vector3(80.,12.,80.))
		var material := _body_material(true) if sheets else ShaderMaterial.new()
		if not sheets:
			material.shader=preload("res://shaders/vesper/shore_spray.gdshader")
			material.set_shader_parameter("beads",beads)
		material.set_shader_parameter("columns",count)
		var splash := MultiMeshInstance3D.new()
		splash.name="Sheets" if sheets else "Spray"
		splash.multimesh=mm
		splash.material_override=material
		splash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.add_child(splash)
	_build_whitewater(strip)
	return strip

# Four bounded batches per active coast. The closest 20 columns follow
# the same 1.5 m grid as the shore break and survive origin rebasing.
func _build_whitewater(strip:Node3D) -> void:
	var columns:=20 if quality>1 else 14
	var counts:=[1,26,152,56] if quality>1 else [1,10,56,16]
	var ocean:=water.material_override as ShaderMaterial
	for layer in 4:
		var field:=MultiMesh.new()
		field.transform_format=MultiMesh.TRANSFORM_3D
		if layer==0:
			var roll:=PlaneMesh.new()
			roll.subdivide_width=35 if quality>1 else 21
			roll.subdivide_depth=19 if quality>1 else 13
			field.mesh=roll
		elif layer==3:
			field.mesh=QuadMesh.new()
		else:
			var clot:=SphereMesh.new()
			clot.radial_segments=6
			clot.rings=3
			field.mesh=clot
		field.instance_count=columns*int(counts[layer])*(1 if layer==2 else 6)
		for i in field.instance_count:field.set_instance_transform(i,Transform3D.IDENTITY)
		field.custom_aabb=AABB(Vector3(-22.,-4.,-22.),Vector3(44.,11.,44.))
		var material:=_body_material(false) if layer==0 else ShaderMaterial.new()
		if layer!=0:
			material.shader=preload("res://shaders/vesper/spindrift.gdshader")
			material.set_shader_parameter("layer",layer)
			material.set_shader_parameter("count",int(counts[layer]))
			for key in ["foam_cells","foam_lattice"]:
				material.set_shader_parameter(key,ocean.get_shader_parameter(key))
			material.render_priority=[-19,-15,1,-12][layer]
		material.set_shader_parameter("columns",columns)
		var patch:=MultiMeshInstance3D.new()
		patch.multimesh=field
		patch.material_override=material
		patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.name=["Roll","Whitewater","Rebound","Spindrift"][layer]
		strip.add_child(patch)

func _follow_breakers(eye: Vector3, origin: Vector2i, indoor: bool) -> void:
	if quality==0: return
	var observer := Vector2(eye.x,eye.z)
	var block := Vector2(origin)*Plan.BLOCK
	var absolute := observer+block
	var active := 0
	if not indoor and eye.y<61. and eye.y>-4.62:
		for axis in [Vector2.RIGHT,Vector2.DOWN]:
			var across := absolute.dot(axis)
			if absf(absf(across)-Plan.HALF)>=57.: continue
			var outward: Vector2 = axis*signf(across)
			var tangent := Vector2(-outward.y,outward.x)
			var along := snappedf(observer.dot(tangent),1.5)
			var offset := block.dot(tangent)
			if active==breakers.size(): breakers.append(_breaker_strip())
			var strip := breakers[active]
			var anchor := outward*(Plan.HALF-block.dot(outward))+tangent*along
			strip.position=Vector3(anchor.x,-3.,anchor.y)
			for splash:MultiMeshInstance3D in strip.get_children():
				if splash.get_index()>=2:
					splash.visible=eye.y<14. and absf(across)-Plan.HALF>-17. and absf(across)-Plan.HALF<33.
				splash.material_override.set_shader_parameter("wall_axis",outward)
				splash.material_override.set_shader_parameter("wall_limits",Vector2(-Plan.HALF-offset,Plan.HALF-offset))
			strip.visible=true
			active+=1
	for i in range(active,breakers.size()): breakers[i].visible=false

# Traverse the local ramps uphill so the top winding wins where two
# pavements coincide. The final two rows hold the multi-block turns.
static func _ramp_heights()->Image:
	var img:=Image.create(RAMP_RES*3,RAMP_RES*5,false,Image.FORMAT_RH)
	for style in LOCAL_RAMPS:
		var path:Link=Link.path(style)
		var count:=path.points.size()
		var prev:=Vector3.ZERO
		var edge:=Vector3.ZERO
		for j in count:
			var i:=j if style==3 else count-1-j
			var a:=path.points[i]+path.rights[i]*path.inside(i)
			var b:=path.points[i]+path.rights[i]*Link.LIP
			if j>0:
				_ramp_span(img,style,[prev,edge,b,a])
			prev=a
			edge=b
	# The directional and level changes have their own block origins. Their
	# first and last metres share the through lane at the same level.
	for k in UPPER_RAMPS.size():
		var path:Auto=Auto.path(UPPER_RAMPS[k])
		for i in range(1,path.points.size()):
			var a:Vector3=path.points[i-1]
			var b:Vector3=path.points[i]
			var ra:=path.rights[i-1]
			var rb:=path.rights[i]
			_ramp_span(img,LOCAL_RAMPS+k,[a+ra*path.inside(i-1),a+ra*(Auto.LIP+path.flare(i-1)),b+rb*(Auto.LIP+path.flare(i)),b+rb*path.inside(i)])
	# Both directions share a hub origin. Clip each footprint against every
	# block it touches so a drop never has to query a distant owner block.
	for d in [19,20]:
		var path:Auto=Auto.path(d)
		for i in range(1,path.points.size()):
			var a:=path.points[i-1]
			var b:=path.points[i]
			var ra:=path.rights[i-1]
			var rb:=path.rights[i]
			var quad:Array[Vector3]=[a+ra*path.inside(i-1),a+ra*(Auto.CROSS_LIP+path.flare(i-1)),b+rb*(Auto.CROSS_LIP+path.flare(i)),b+rb*path.inside(i)]
			var lo:=quad[0]
			var hi:=lo
			for p in quad:
				lo=lo.min(p)
				hi=hi.max(p)
			var begin:=Plan.cell_at(lo,Vector2i.ZERO)
			var end:=Plan.cell_at(hi,Vector2i.ZERO)
			for z in range(begin.y,end.y+1):
				for x in range(begin.x,end.x+1):
					var cell:=Vector2i(x,z)
					var slot:=BRAID_TILES.find(cell)
					if slot<0:continue
					var q:=Plan.offset(cell)
					_ramp_span(img,BRAID_START+slot,[quad[0]-q,quad[1]-q,quad[2]-q,quad[3]-q])
	return img

# Bake the same 24 x 5 pairs of glass triangles as Gardens._petal once.
# Each 16.5 m square is local to the post, shared by all eight rotations.
func bind_rain_receiver(ground:ShaderMaterial,gardens)->void:
	pavement=ground
	if _collector_atlas:return
	var res:=192
	var img:=Image.create(res*3,res*2,false,Image.FORMAT_RH)
	var center:=Vector3(8.25,.12,8.25)
	for district in 6:
		for j in 24:
			var phi:=TAU*j/24.
			var a:Vector3=center+gardens._curve(phi,0.,district)
			var d:Vector3=center+gardens._curve(phi+TAU/24.,0.,district)
			for k in range(1,6):
				var b:Vector3=center+gardens._curve(phi,k*.2,district)
				var c:Vector3=center+gardens._curve(phi+TAU/24.,k*.2,district)
				_ramp_span(img,district,[a,b,c],res,16.5)
				_ramp_span(img,district,[a,c,d],res,16.5)
				a=b
				d=c
	_collector_atlas=ImageTexture.create_from_image(img)

static func _ramp_span(img:Image,style:int,quad:Array[Vector3],res:=RAMP_RES,span:=float(Plan.BLOCK))->void:
	var scale:=float(res)/span
	var tile:=Vector2i(style%3,style/3)*res
	var low:=res
	var high:=0
	for v in quad:
		var row:=ceili(v.z*scale-.5)
		low=mini(low,row)
		high=maxi(high,row)
	for iz in range(maxi(low,0),mini(high,res)):
		var z:=(iz+.5)/scale
		var left:=Vector3(INF,0.,0.)
		var right:=Vector3(-INF,0.,0.)
		for k in quad.size():
			var a:=quad[k-1]
			var b:=quad[k]
			if (a.z>z)==(b.z>z):continue
			var hit:=a.lerp(b,(z-a.z)/(b.z-a.z))
			if hit.x<left.x:left=hit
			if hit.x>right.x:right=hit
		if left.x>=right.x:continue
		var x0:=maxi(0,ceili(left.x*scale-.5))
		var x1:=mini(res,ceili(right.x*scale-.5))
		if x0>=x1:continue
		var row:=iz+tile.y
		if absf(right.y-left.y)<.028:
			img.fill_rect(Rect2i(tile.x+x0,row,x1-x0,1),Color((left.y+right.y)*.5,0.,0.))
		else:
			var slope:=(right.y-left.y)/(right.x-left.x)
			for x in range(x0,x1):
				img.set_pixel(tile.x+x,row,Color(left.y+slope*((x+.5)/scale-left.x),0.,0.))

# Each street edge belongs to its positive-side block. GPU lookups use
# that same owner even for drops just across the block boundary.
static func _rain_road(cell:Vector2i)->int:
	if not Plan.valid(cell):return 0
	var bits:=int(Plan.express_x(cell.x))
	if bits and Plan.refuge(cell):bits|=1<<14
	if Plan.express_z(cell.y):
		var kind:=HighLine.line(cell.y).kind[cell.x+Plan.LIMIT]
		var style:=Link.variant(cell) if bits!=0 else Plan.feeder(cell)
		bits|=2|((style+1)<<4)|((kind+1)<<8)
	# Bits 4..7 select the regular ramp, 8..10 the rail line, and 11..13
	# the extra overpass. A block can contain all three at different levels.
	var upper:=maxi(Plan.flyover(cell),Plan.transfer(cell))
	if upper>=0:bits|=(LOCAL_RAMPS+1+UPPER_RAMPS.find(upper))<<4
	for k in BRAID_TILES.size():
		if Plan.braid(cell-BRAID_TILES[k]):
			bits|=(k+1)<<11
			break
	if cell.y%4==0 and cell.y!=-Plan.LIMIT:bits|=4
	if Bridge.crossing(cell):bits|=8
	return bits

# The camera's rain volume straddles the road. Index actual roofs on both
# sides even if one cell is a square and the other is a shop frontage.
func _rain_blocks(center: Vector2i, origin: Vector2i) -> void:
	rain_center = center
	rain_origin = origin
	var roofs := PackedInt32Array()
	var roads := PackedInt32Array()
	if not _rain_atlas:_rain_atlas=ImageTexture.create_from_image(_ramp_heights())
	for z in range(-1,2):
		for x in range(-1,2):
			var cell := center + Vector2i(x,z)
			var layout := 0
			if not Plan.valid(cell):
				layout = -1
			elif Plan.STOPS.has(cell+Vector2i.DOWN):
				layout = 32 + (hash(cell)&15) + (Plan.district(cell)<<6)
			elif Plan.square(cell):
				# Exchange blocks and the two interchange courts replace the
				# usual concourse. All other local squares retain its handedness.
				var style:=Plan.flyover(cell)
				if Plan.exchange(cell):layout=1
				elif style>=0:layout=3 if style==15 else 2
				else:layout=16+(hash(cell)&15)
			roofs.append(layout)
			roads.append(_rain_road(cell))
	for material:ShaderMaterial in [rain.material_override,rebound,pavement]:
		if material:
			material.set_shader_parameter("road_cover",roads)
			material.set_shader_parameter("ramp_heights",_rain_atlas)
			material.set_shader_parameter("roofs",roofs)
			material.set_shader_parameter("rain_block",Vector2(center-origin))
			if _collector_atlas:material.set_shader_parameter("collector_heights",_collector_atlas)
	rain.material_override.set_shader_parameter("origin_m",Vector2(origin)*Plan.BLOCK)
	water.material_override.set_shader_parameter("origin_m",Vector2(origin)*Plan.BLOCK)
	var district := Plan.district(center)
	var light := Color("ffd399") if district in [1,5] else Color("d9f2ff")
	rain.material_override.set_shader_parameter("bulb_tint",light)
	if rebound:
		rebound.set_shader_parameter("origin_m",Vector2(origin)*Plan.BLOCK)
		rebound.set_shader_parameter("bulb_tint",light)

# Shop windows cast the colour of the fitted glass over a neutral source.
# Match shop_spill in the street and vehicle shaders. Closed shops only
# receive street light. No time or pool index enters the colour calculation.
func _set_shop(light:Light3D,x:int,y:int)->Color:
	var bay:=frontages.get_pixel(x,y) if frontages else Color.TRANSPARENT
	var fitted:=bay.b>.01
	light.visible=not fitted or bay.a>=0.
	if not light.visible:return bay
	var tint:=Color(.92,.796,.67)
	if fitted:
		var glazing:=frontages.get_pixel(x,y+1)
		tint=tint.lerp(Color(glazing.r,glazing.g,glazing.b),.82)
	light.light_color=tint.linear_to_srgb()
	light.light_energy=8.6 if fitted else 2.14
	light.light_specular=.37
	light.light_size=.48
	return bay

static func _attach_lamp_air(lamp:Light3D)->void:
	# The parent is an existing pool entry. Moving an entry or switching
	# it off also moves or hides its halo, without a per-block emitter list.
	# Cancel the constant lamp tilt so the moisture stays over the kerb.
	# Its furthest edge reaches 9.6 m from the centreline, before the doors.
	var aim:=Basis.looking_at((Vector3.DOWN+Vector3.BACK*.19).normalized(),Vector3.BACK)
	var mist:=Air.pocket(lamp,Vector3.ZERO,Vector3(9.4,7.75,6.46),.021,
		Color("c2cfe0"),3.)
	mist.name="LampRain"
	mist.transform=Transform3D(aim.inverse(),aim.inverse()*Vector3(0.,-3.28,.60))

func _shadow_weight(where:Vector3)->void:
	# Lose shadow contrast before a light leaves the shadow pool. The
	# unshadowed diffuse light has a longer, independent distance fade.
	for light in shadow_sources:
		var d:=where.distance_to(light.position)
		if light is SpotLight3D:
			light.shadow_opacity=.91*(1.-smoothstep(10.,18.,d))
			light.light_volumetric_fog_energy=1.02+.63*light.shadow_opacity
		else:light.shadow_opacity=.79*(1.-smoothstep(5.6,9.45,d))

# The first rows are fixed cells for near impacts. Cull only the unused
# tail of the outer rain volume. Drizzle fades each row before we retire it.
func _drive_rain(dt:float,camera:Camera3D) -> void:
	var rate:=weather_cycle.front.x
	var density:=rate*(1.5-.5*rate)
	var paired:=0 if quality==0 else (1792 if quality>1 else 1024)
	var drops:=rain.multimesh
	var airborne:=drops.instance_count-paired-RainOptics.SPRAY_COUNT
	var spray:=_rain_optics.spray(rain.material_override,rate if quality>0 else 0.,quality>1)
	var count:=spray+paired+ceili(airborne*minf(1.,density/.952)) if rate>.001 else 0
	if drops.visible_instance_count!=count:drops.visible_instance_count=count
	if _impacts:_impacts.visible=count>0
	var wind:=weather_cycle.wind
	_rain_optics.update(dt,camera,rain.material_override,Vector2(wind.x,wind.y)*.19,count>0 and rain.visible)

func follow(where: Vector3, camera: Camera3D, origin: Vector2i, dt: float, indoor: bool) -> void:
	rain.position = camera.global_position
	key.position = camera.global_position + Vector3.UP * 1.8 + camera.global_basis.x * .9
	var center := Plan.cell_at(where, origin)
	var shifted := rain_center != center or rain_origin != origin
	if shifted: _rain_blocks(center,origin)
	if not breakers.is_empty() or maxi(absi(center.x),absi(center.y))>=Plan.LIMIT-2:
		var view := get_viewport().get_camera_3d()
		var eye := view.global_position if view else camera.global_position
		_follow_breakers(eye,origin,indoor)
		_follow_bed(eye,origin,indoor)
		if eye.y<=-4.62: rain.visible=false
	elif harbour_bed:
		harbour_bed.hide()
	# Short adaptation when stepping through a doorway, longer across a square.
	# Keep a veil beyond the windows even when the nearby air is clear.
	var instant := last == Vector2i.MAX and not indoor
	shelter = lerpf(shelter,float(indoor),1.-exp(-dt*5.))
	plaza = lerpf(plaza,float(Plan.square(center)),1. if instant else 1.-exp(-dt*1.8))
	# Humid air under the expressway attenuates the window wall behind
	# the bridge. Crossfade in metres so crossing the kerb never pops.
	var humid:=0.
	for i in range(-1,2):
		for j in range(-1,2):
			var hub:=center+Vector2i(i,j)
			if not Plan.exchange(hub):continue
			var dist:=where-(Plan.offset(hub-origin)+Vector3(60.,0.,60.))
			humid=maxf(humid,1.-smoothstep(112.,223.,Vector2(dist.x,dist.z).length()))
	viaduct=humid*(1.-shelter)*(1.-smoothstep(15.,75.,camera.global_position.y))
	high = smoothstep(28.,155.,camera.global_position.y)
	if quality>=2 and not _shadow_view.is_equal_approx(Vector2(high,camera.fov)):
		_shadow_view=Vector2(high,camera.fov)
		PlanetEnvironment.MicroSun.horizon(moon,105.,camera.fov,high,camera.far)
		moon.light_angular_distance=.36
		moon.shadow_blur=.58
	_drive_rain(dt,camera)
	# Dim the key as the cloud thickens. A sheet flash briefly catches
	# roofs, raindrops and the sea without changing neon or shop exposure.
	var front:=weather_cycle.front
	moon.light_energy=.83-.32*front.z-.14*front.x+1.34*front.w
	if water.visible:
		var tint:=moon.light_color.srgb_to_linear()
		var colour:=Vector3(tint.r,tint.g,tint.b)*moon.light_energy
		for receiver in _sea_lighting:
			receiver.set_shader_parameter("moon_colour",colour)
	var sky_fill:=.333-.044*front.z-.019*front.x+.22*front.w
	env.tonemap_exposure = lerpf(1.32+.118*plaza-.104*high,1.32,shelter)
	env.ambient_light_color = Color("a6c5d2").lerp(Color("cfcbc3"),shelter)
	env.ambient_light_energy = lerpf(sky_fill-.048+.021*plaza-.051*viaduct-.024*high,.193,shelter)
	env.glow_intensity = lerpf(.56-.036*high+.052*viaduct,.177,shelter)
	env.adjustment_contrast=lerpf(1.115+.009*viaduct,1.065,shelter)
	env.adjustment_saturation=lerpf(1.075-.052*high,.96,shelter)
	env.ssao_radius = .58-.21*shelter+.135*plaza
	# Damp air gathers at street level. Looking across the high rises the
	# path crosses less spray, and the sky contributes less scattered light.
	# Retain the existing interior distance curve in sheltered galleries.
	var damp:=front.x*.64+front.y*.36
	var column:=lerpf(.00203-.00076*high+.00084*damp,.00219-.00117*high,shelter)+.00062*viaduct
	env.fog_light_energy = lerpf(.65-.056*high+.29*front.w,.83,shelter)
	var base_air:=.00083+.00049*viaduct+.00052*damp if quality>=2 else .00153+.00063*viaduct
	weather_cycle.baseline(column,lerpf(base_air,.000115,shelter)*(1.-.86*high),0.,shelter)
	var air:=target.lerp(HAZE[Plan.district(center)] as Color,.32*viaduct)
	if not env.fog_light_color.is_equal_approx(air):
		env.fog_light_color = env.fog_light_color.lerp(air,1.-exp(-dt*.45))
	var point := Vector2i(floori(where.x / 3.),floori(where.z / 3.))
	if not shifted and point == last and indoor == was_indoors:
		_shadow_weight(where)
		return
	was_indoors = indoor
	var at_sea := maxi(absi(center.x),absi(center.y)) >= Plan.LIMIT-9
	# Use a nearby phase origin for sub-metre ripples while the rain,
	# foam and seawall remain registered to the absolute city grid.
	if at_sea and not water.visible: tide_origin = origin
	water.visible = at_sea
	var world := where + Plan.offset(origin)
	var inland := Plan.HALF - maxf(absf(world.x),absf(world.z))
	env.fog_sky_affect = lerpf(.98,.15,smoothstep(120.,950.,inland))
	if water.visible:
		water.rebase(Vector2(origin - tide_origin) * Plan.BLOCK)
		water.centre_on(Vector2(center - tide_origin) * Plan.BLOCK + Vector2.ONE * Plan.MID)
	# Coloured light stays near the shop, not in a district-wide fog.
	target = Color("354965").lerp(HAZE[Plan.district(center)],.69)
	if last == Vector2i.MAX: env.fog_light_color = target
	last = point
	var slot := 0
	var nearest: Array[Light3D] = []
	var shop_key: Light3D
	var best := 10.5*10.5
	for x in range(-1,2):
		for z in range(-1,2):
			var c := center + Vector2i(x,z)
			if not Plan.valid(c) or Plan.square(c): continue
			var base := Plan.offset(c - origin) + Plan.CENTRE
			var district := Plan.district(c)
			for side in 4:
				var axes := Basis(Vector3.UP,side*PI*.5)
				for along: float in Plan.LAMPS:
					var top := base + axes * Vector3(along,6.88,Plan.MID-6.97)
					if top.distance_squared_to(where) > 3200.: continue
					if slot + 1 >= lamps.size(): break
					var street := lamps[slot]
					street.position = top
					street.basis = Basis.looking_at((Vector3.DOWN+axes.z*.19).normalized(),axes.z)
					street.light_color = Color("ffd399") if district in [1,5] else Color("d9f2ff")
					street.light_energy = 10.
					if quality==2 and not indoor and top.distance_squared_to(where)<484.: nearest.append(street)
					street.visible = true
					var shop := lamps[slot + 1]
					shop.position = base + axes * Vector3(along + 4.,3.35,Plan.MID-11.48)
					# Two rows per side, shared with the street reflection.
					var sample_y:=8*(x+1+3*(z+1))+2*side
					var sample_x:=clampi(floori((along+4.+96.)*2.),0,383)
					if absf(along)==52. and frontages:
						var portal:=roundi(192.+signf(along)*87.)
						if frontages.get_pixel(portal,sample_y).a>31.5:sample_x=portal
					var fitted:=_set_shop(shop,sample_x,sample_y)
					if fitted.b>.01 and fitted.a>=0.:
						# The spill originates at the actual fitted panel. Only
						# reposition the existing shadow pool; never add a light
						# for every letter in a streamed block.
						var entry:=fitted.a>31.5
						var centre_x:=fitted.r+(1.93 if entry else 0.)
						var source_y:=fitted.g+(.62 if entry else -.22)
						shop.position=base+axes*Vector3(centre_x,source_y,Plan.MID-(10.82 if entry else 11.25))
						if entry:
							# Exterior return from the inset sign is diffuse. Its
							# tiny emitting tubes already supply the specular core.
							shop.light_energy=1.38
							shop.light_specular=.013
							shop.light_size=.13
					var distance := shop.position.distance_squared_to(where)
					if shop.visible and quality==2 and not indoor and distance<best:
						best = distance
						shop_key = shop
					slot += 2
	for i in range(slot, lamps.size()): lamps[i].visible = false
	shadow_sources.clear()
	nearest.sort_custom(func(a,b): return a.position.distance_squared_to(where)<b.position.distance_squared_to(where))
	for i in range(0,lamps.size(),2):
		var index := nearest.find(lamps[i])
		lamps[i].shadow_enabled = index>=0 and index<2
		# Keep the broad unshadowed outer lights from bleaching the
		# silhouettes of the two nearest shadow casters.
		lamps[i].light_volumetric_fog_energy=1.02
		# Only the nearest coloured spill is allowed a cubemap.
		lamps[i+1].shadow_enabled = lamps[i+1]==shop_key
		if lamps[i].shadow_enabled:shadow_sources.append(lamps[i])
		if lamps[i+1].shadow_enabled:shadow_sources.append(lamps[i+1])
	_shadow_weight(where)
