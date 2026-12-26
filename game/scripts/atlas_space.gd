extends Node3D
## A separate world keeps the ship, its camera and post-processing out of the atlas.
const POINTS := [Vector3(-4.75,0,3.9),Vector3(4.72,0,5.25),Vector3(-7.3,0,-8.8),Vector3(8.6,0,-8.6)]
const RADII := [1.46,1.53,1.06,1.69]
const TINT := [Color("80eaff"),Color("4cbeff"),Color("ff873f"),Color("91d8ff")]
const PITCH := .52
const RANGE := 23.
const FOCAL := 1172.27 # 900 design pixels, 42 degree vertical field of view
var eye := Camera3D.new()
var objects: Array[Node3D] = []
var paths: Array[ShaderMaterial] = []
var route: MeshInstance3D
var yaw := 0.
var pitch := PITCH
var pan := Vector2.ZERO
var zoom := 1.
var focus := Vector3.ZERO
var target := Vector3.ZERO
var distance := RANGE
var angle := Vector2(0.,PITCH)
var offset := Vector2.ZERO
var last_pin := -2

func setup(quality:int) -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = Mats.sm("chart")
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_64
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("768da5")
	environment.ambient_light_energy = .42
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = quality>0
	environment.glow_intensity = .79
	environment.glow_bloom = .06
	environment.glow_hdr_threshold = .88
	eye.environment = environment
	eye.fov = 42.
	eye.far = 1700.
	add_child(eye)
	eye.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-41.,48.,-25.)
	key.light_color = Color("ffedd4")
	key.light_energy = 2.9
	add_child(key)
	_cluster(quality)
	var flare := QuadMesh.new()
	flare.size = Vector2.ONE*9.2
	Kit.mi(self,flare,Mats.sm("atlas_light"))
	for i in 4:
		var body := Node3D.new()
		body.position = POINTS[i]
		add_child(body)
		objects.append(body)
		if i==0: _relay(body)
		else: planet(body,i)
		var points := PackedVector3Array()
		for j in 257:
			points.append(POINTS[i].rotated(Vector3.UP,TAU*j/256.))
		var orbit := _line(points,false)
		paths.append(orbit.material_override)
	step(0.,0,-1)

static func planet(body:Node3D,i:int) -> void:
	var r: float = RADII[i]
	var sun := Vector3(-signf(body.position.x),.58,.22).normalized()
	var globe := Kit.mi(body,Geo.sphere(r,112),Mats.sm("atlas_world",{"kind":i,"light_dir":sun,"limb":TINT[i]}))
	globe.rotation.z = -.32 if i==3 else .16
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE*2.68*r
	Kit.mi(body,halo,Mats.sm("atlas_light",{"mode":1,"tint":TINT[i],"light_dir":sun}))
	if i==3:
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE*4.54*r
		var ring := Kit.mi(body,disc,Mats.sm("atlas_rings",{"light_dir":sun}))
		ring.rotation.z = globe.rotation.z

func _relay(body:Node3D) -> void:
	# A miniature relay with rotating habitat sections, docking spokes and the core.
	var ceramic := Mats.solid(Color("d6d5c8"),.33,.38)
	var metal := Mats.solid(Color("292f3d"),.28,.64)
	var gold := Mats.solid(Color("d07c3d"),.32,.4)
	var lights := Mats.std(Color("54bdd4"),.4,.1,Color("60e2ff"),3.5)
	body.rotation_degrees = Vector3(-4.,-12.,-18.)
	var wheel := Node3D.new()
	body.add_child(wheel)
	wheel.rotation.x = PI*.5
	for r in [1.01,1.26]:
		Kit.mi(wheel,Geo.torus(r,.082,96,8),metal)
		Kit.mi(wheel,Geo.torus(r,.019,96,8),lights,Vector3.UP*.083)
	for j in 32:
		var sector := Node3D.new()
		wheel.add_child(sector)
		sector.rotation.y=TAU*j/32.
		Kit.box(sector,Vector3(.28,.21,.215),gold if j%8==0 else ceramic,Vector3(1.15,0,0))
		Kit.box(sector,Vector3(.14,.028,.12),metal,Vector3(1.16,.11,0),Vector3.ZERO,.005)
		if j%4==0:
			Kit.box(sector,Vector3(.91,.11,.074),ceramic,Vector3(.65,0,0))
			Kit.box(sector,Vector3(.61,.035,.026),lights,Vector3(.66,.06,0),Vector3.ZERO,.004)
			Kit.box(sector,Vector3(.18,.29,.17),metal,Vector3(1.31,0,0))
			Kit.box(sector,Vector3(.035,.28,.05),lights,Vector3(1.4,0,0))
	Kit.cyl(wheel,.345,.86,metal)
	Kit.cyl(wheel,.29,.95,ceramic)
	Kit.cyl(wheel,.21,1.04,lights)
	Kit.cyl(wheel,.13,1.09,metal)
	for j in [-1.,1.]:
		Kit.mi(wheel,Geo.torus(.38,.04,48),gold,Vector3.UP*j*.26)

func _cluster(quality:int) -> void:
	# Nearby suns have real parallax. All other stars belong to the sky.
	var rng := RandomNumberGenerator.new()
	rng.seed=33197
	var geometry := QuadMesh.new()
	geometry.material = Mats.sm("atlas_light",{"mode":2})
	var stars := MultiMesh.new()
	stars.transform_format=MultiMesh.TRANSFORM_3D
	stars.use_colors=true
	stars.mesh=geometry
	stars.instance_count=4600 if quality>0 else 2200
	for i in stars.instance_count:
		var d := rng.randf_range(46.,470.)
		var ray := Vector3.FORWARD.rotated(Vector3.RIGHT,rng.randf_range(-1.21,.83)).rotated(Vector3.UP,rng.randf_range(-PI,PI))
		var r := d*rng.randf_range(.003,.014)
		if i%19==0: r*=2.3
		var tint := Color("69dfff").lerp(Color("ffb374"),rng.randf())
		if i%4==0: tint=Color.WHITE
		stars.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),d*ray))
		stars.set_instance_color(i,tint)
	var field := MultiMeshInstance3D.new()
	field.multimesh=stars
	field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(field)

func _line(points:PackedVector3Array,is_route:bool) -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var end := points.size()-1
	for j in points.size():
		var tangent := (points[mini(end,j+1)]-points[maxi(j-1,0)]).normalized()
		for side in [-1.,1.]:
			mesh.surface_set_normal(tangent)
			mesh.surface_set_uv(Vector2(float(j)/end,side))
			mesh.surface_add_vertex(points[j])
	mesh.surface_end()
	var track := Kit.mi(self,mesh,Mats.sm("atlas_track",{"route":is_route}))
	track.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return track

func _set_route(pin:int) -> void:
	last_pin = pin
	if route:
		route.queue_free()
		route = null
	if pin<=0: return
	var points := PackedVector3Array()
	for i in 65:
		var t := i/64.
		points.append(POINTS[0].lerp(POINTS[pin],t)+Vector3.UP*(1.85*sin(t*PI)))
	route = _line(points,true)

func reset() -> void:
	zoom = 1.
	target = Vector3.ZERO
	pan = Vector2.ZERO
	angle.x = wrapf(angle.x,-PI,PI)
	yaw = 0.
	pitch = PITCH

func visit(i:int,scale:float) -> void:
	target = POINTS[i]
	pan = Vector2.ZERO
	zoom = clampf(scale,1.,4.15)

func step(dt:float,selected:int,pin:int) -> void:
	if pin!=last_pin: _set_route(pin)
	var ease := 1.-exp(-dt*6.1)
	var steer := 1.-exp(-dt*15.)
	angle = angle.lerp(Vector2(yaw,pitch),steer)
	offset = offset.lerp(pan,steer)
	focus = focus.lerp(target,ease)
	distance = lerpf(distance,RANGE/zoom,ease)
	var basis_cam := Basis(Vector3.UP,angle.x)*Basis(Vector3.RIGHT,-angle.y)
	var shift := Vector3(151.-offset.x,offset.y-36.,FOCAL)*distance/FOCAL
	eye.transform = Transform3D(basis_cam,focus+basis_cam*shift)
	for i in 4:
		paths[i].set_shader_parameter("selected",i==selected)
		var body := objects[i]
		body.visible = eye.position.distance_to(body.position)>RADII[i]*1.18
		if i==0: body.get_child(0).rotate_y(.056*dt)
		else: body.get_child(0).rotate_y(dt*.029)

func project(i:int) -> Vector2:
	var v := eye.to_local(POINTS[i])
	if v.z>=-.1: return Vector2(-9999,-9999)
	return Vector2(800,450)+Vector2(v.x,-v.y)*FOCAL/(-v.z)

func radius(i:int) -> float:
	return RADII[i]*FOCAL/maxf(.1,-eye.to_local(POINTS[i]).z)
