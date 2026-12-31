extends Node3D
## Isolated, orthographic atlas. Distances are in chart units and projection is
## expressed in the overlay's 1600 x 900 design space, independent of resolution.
const POINTS := [Vector3(-3.29773,0,1.85854),Vector3(.80710,0,5.58985),Vector3(-1.24404,0,-4.09944),Vector3(6.02348,0,1.43311)]
const SIZES := [1.,1.18,.54,1.98]
const SURFACES := ["", "nereid", "cinder", "vesper"]
const PITCH := .58956
const SYSTEM_SCALE := 78.125
const SYSTEM_CENTRE := Vector2(419,395)
const DETAIL_CENTRE := Vector2(570,447)
const RADII := [1.46,1.53,1.06,1.69] # Physical planet display in the relay
const TINT := [Color("80eaff"),Color("4cbeff"),Color("ff873f"),Color("91d8ff")]

var eye := Camera3D.new()
var objects: Array[Node3D] = []
var sky: ShaderMaterial
var orbit_ink := Mats.sm("atlas_track")
var belt := MultiMeshInstance3D.new()
var sun: MeshInstance3D
var moon: MeshInstance3D
var yaw := 0.
var pitch := PITCH
var pan := Vector2.ZERO
var angle := Vector2(0.,PITCH)
var offset := Vector2.ZERO
var zoom := 1.
var detail := 0.
var units := SYSTEM_SCALE
var focus := Vector3.ZERO
var clock := 0.
var current := 3
var previous := -1
var transfer := 1.
var from_focus := Vector3.ZERO
var from_units := SYSTEM_SCALE

func _view(a:Vector2) -> Basis:
	return Basis(Vector3.UP,a.x)*Basis(Vector3.RIGHT,-a.y)*Basis(Vector3.BACK,-.204)

func setup(quality:int) -> void:
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9db4cb")
	env.ambient_light_energy = .37
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = quality > 0
	env.glow_intensity = .47
	env.glow_bloom = .006
	env.glow_hdr_threshold = 1.08
	Mats.lens_response(env)
	eye.environment = env
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.far = 100.
	add_child(eye)
	eye.current = true
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-41.,48.,-25.)
	key.light_color = Color("ffedd4")
	key.light_energy = 1.32
	add_child(key)
	sky = Mats.sm("atlas_sky",{"sky_map":preload("res://assets/ui/atlas/sky.png")})
	var background := QuadMesh.new()
	background.size = Vector2.ONE*2.
	Kit.mi(self,background,sky).extra_cull_margin = 100.
	var flare := QuadMesh.new()
	flare.size = Vector2.ONE*5.68
	sun = Kit.mi(self,flare,Mats.sm("atlas_sprite",{"sun_map":preload("res://assets/ui/atlas/sun.png")}))
	_belt(quality)
	for i in POINTS.size():
		var body := Node3D.new()
		body.position = POINTS[i]
		add_child(body)
		objects.append(body)
		if i==0: _relay(body)
		else: _world(body,i)
		_orbit(POINTS[i])
	step(0.,3)

func _world(body:Node3D,i:int) -> void:
	var r:float = SIZES[i]
	var rest := _view(Vector2(0.,PITCH))
	var local := rest.inverse()*body.position
	var ray := -Vector2(local.x,local.y).normalized()*.91
	var light := rest*Vector3(ray.x,ray.y,.409).normalized()
	var surface := Mats.sm("atlas_surface",{
		"surface_map":load("res://assets/ui/atlas/%s.png"%SURFACES[i]),
		"light_dir":light, "limb":TINT[i], "giant":i==3, "spin":.006 if i==3 else .003
	})
	body.basis = rest*Basis(Vector3.BACK,-.23 if i==1 else .298)
	if i==3: body.basis *= Basis(Vector3.RIGHT,asin(.302))
	Kit.mi(body,Geo.sphere(r,144),surface)
	var halo := QuadMesh.new()
	halo.size = Vector2.ONE*2.7*r
	var atmosphere := Mats.sm("atlas_sprite",{"halo":true,"tint":TINT[i]})
	atmosphere.render_priority = -1
	Kit.mi(body,halo,atmosphere)
	if i==3:
		var disc := PlaneMesh.new()
		disc.size = Vector2.ONE*4.8*r
		Kit.mi(body,disc,Mats.sm("atlas_veil",{"light_dir":light}))
		moon = Kit.mi(body,Geo.sphere(.149,36),Mats.sm("atlas_surface",{
			"surface_map":preload("res://assets/ui/atlas/cinder.png"),
			"light_dir":light, "limb":Color("92846f"), "satellite":true
		}))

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
	var ceramic := Mats.std(Color("adb9c8"),.46,.27)
	var panel := Mats.std(Color("455464"),.35,.48)
	var metal := Mats.std(Color("182333"),.28,.45)
	var foil := Mats.std(Color("c18343"),.36,.38)
	var lights := Mats.fixture(Color("54bdd4"),.4,.1,Color("60c5ff"),1.22)
	var windows := Mats.std(Color("bf7953"),.5,.1,Color("ffaf6e"),1.7)
	body.basis = _view(Vector2(0.,PITCH))*Basis(Vector3.BACK,.81)*Basis(Vector3.RIGHT,-.94)
	body.scale = Vector3.ONE*.726
	var wheel := Node3D.new()
	body.add_child(wheel)
	wheel.rotation.x = PI*.5
	for r in [1.01,1.27]:
		Kit.mi(wheel,Geo.torus(r,.08,128,10),metal)
		for side in [-1.,1.]:
			Kit.mi(wheel,Geo.torus(r,.016,128,6),panel,Vector3.UP*.083*side)
			Kit.mi(wheel,Geo.torus(r,.008,128,6),lights,Vector3.UP*.099*side)
	# Batch the concentric rows of habitat ribs and illuminated berths by finish.
	var rows := {ceramic:[],metal:[],foil:[],lights:[],windows:[],panel:[]}
	var part := func(j:int,mat:Material,p:Vector3,d:Vector3):
		var radial := Basis(Vector3.UP,TAU*j/96.)
		rows[mat].append(Transform3D(radial.scaled_local(d),radial*p))
	for j in 96:
		part.call(j,panel,Vector3(1.15,0,0),Vector3(.28,.17,.071))
		part.call(j,ceramic if j%3 else metal,Vector3(1.15,.094,0),Vector3(.24,.034,.057))
		part.call(j,metal,Vector3(1.155,.119,0),Vector3(.134,.022,.055))
		part.call(j,foil if j%6==0 else panel,Vector3(1.13,.134,0),Vector3(.061,.014,.048))
		part.call(j,windows if j%4 else lights,Vector3(1.19,.134,0),Vector3(.025,.012,.039))
		part.call(j,ceramic,Vector3(1.344,0,0),Vector3(.024,.146,.024))
		if j%12==0:
			for z in [-.034,.034]:
				part.call(j,panel,Vector3(.59,0,z),Vector3(.93,.05,.025))
				part.call(j,ceramic,Vector3(.59,.034,z),Vector3(.81,.017,.023))
			part.call(j,metal,Vector3(1.31,0,0),Vector3(.18,.3,.119))
			part.call(j,ceramic,Vector3(1.31,.151,0),Vector3(.145,.025,.125))
			part.call(j,lights,Vector3(1.41,0,0),Vector3(.024,.23,.037))
		if j%3==0:
			part.call(j,ceramic,Vector3(.195,0,0),Vector3(.044,.59,.023))
	for mat in rows:
		Kit.multi(wheel,BoxMesh.new(),mat,rows[mat],false)
	Kit.cyl(wheel,.199,.96,metal,Vector3.ZERO,Vector3.ZERO,48)
	for side in [-1.,1.]:
		for j in 7:
			var y:float = side*(.074+j*.064)
			Kit.mi(wheel,Geo.torus(.23-.01*j,.022,56,8),foil if j==2 else panel,Vector3.UP*y)
		Kit.cyl(wheel,.17,.12,ceramic,Vector3.UP*.52*side,Vector3.ZERO,36,.104)
		Kit.mi(wheel,Geo.torus(.204,.014,48,6),lights,Vector3.UP*.322*side)
	Kit.cyl(wheel,.064,1.34,panel)
	Kit.cyl(wheel,.018,1.62,ceramic)
	Kit.mi(wheel,Geo.sphere(.043,16),windows,Vector3.UP*.81)

func _belt(quality:int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 33197
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.use_colors = true
	rocks.mesh = Geo.sphere(1.,6)
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	stone.roughness = .96
	stone.albedo_color = Color("63656b")
	rocks.mesh.material = stone
	rocks.instance_count = 2100 if quality>0 else 840
	for i in rocks.instance_count:
		var p := Vector3(rng.randf_range(4.59,5.29),rng.randfn(0.,.087),0.)
		var r := rng.randf_range(.004,.017)
		p = p.rotated(Vector3.UP,rng.randf()*TAU)
		rocks.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*r),p))
		rocks.set_instance_color(i,Color("607180").lerp(Color("c3a589"),rng.randf()))
	belt.multimesh = rocks
	belt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(belt)

func _orbit(start:Vector3) -> void:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for j in 257:
		var point := start.rotated(Vector3.UP,TAU*j/256.)
		for side in [-1.,1.]:
			mesh.surface_set_normal(Vector3.UP.cross(point).normalized())
			mesh.surface_set_uv(Vector2(j/256.,side))
			mesh.surface_add_vertex(point)
	mesh.surface_end()
	Kit.mi(self,mesh,orbit_ink).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func reset() -> void:
	zoom = 1.
	pan = Vector2.ZERO
	angle.x = wrapf(angle.x,-PI,PI)
	yaw = 0.
	pitch = PITCH

func visit(scale:float) -> void:
	pan = Vector2.ZERO
	zoom = clampf(scale,1.,2.12)

func step(dt:float,selected:int) -> void:
	clock += dt
	var ease := 1.-exp(-dt*7.8)
	var steer := 1.-exp(-dt*15.)
	angle = angle.lerp(Vector2(yaw,pitch),steer)
	offset = offset.lerp(pan,steer)
	var view := _view(angle)
	var close := smoothstep(1.,1.32,zoom)
	detail = lerpf(detail,close,ease)
	var scale_to:float = (260. if selected==3 else 275.)*zoom/(1.38*SIZES[selected])
	# Widen the lens between two inspections, so both bodies stay in view
	# during the handoff. Repeated changes start at the current camera pose.
	if current!=selected and detail>.5:
		previous = current
		transfer = 0.
		from_focus = focus
		from_units = units
	current = selected
	transfer = minf(1.,transfer+dt/.62) if close>.5 else 1.
	if transfer<1.:
		var t := smoothstep(0.,1.,transfer)
		var wide := minf(108.,835./maxf(from_focus.distance_to(POINTS[selected]),.1))
		units = lerpf(lerpf(from_units,scale_to,t),wide,4.*t*(1.-t))
		focus = from_focus.lerp(POINTS[selected],t)
	else:
		var desired := lerpf(SYSTEM_SCALE,scale_to,close)
		units = lerpf(units,desired,ease)
		# Weight by magnification to keep the selected centre on screen.
		focus = focus.lerp(POINTS[selected]*close,ease*desired/units)
	var anchor := SYSTEM_CENTRE.lerp(DETAIL_CENTRE,detail) + offset
	eye.size = 900./units
	eye.transform = Transform3D(view,focus+view*Vector3((800.-anchor.x)/units,(anchor.y-450.)/units,32.))
	var drift := Vector2(sin(angle.x),sin(angle.y-PITCH))*.016-offset*.00003
	sky.set_shader_parameter("drift",drift+Vector2(.003*sin(clock*.08),.002*cos(clock*.11)))
	orbit_ink.set_shader_parameter("strength",1.-detail*.81)
	sun.visible = detail<.7
	belt.visible = detail<.7
	belt.rotation.y = .0018*clock
	for i in objects.size():
		objects[i].visible = i==selected or detail<.55 or (i==previous and transfer<1.)
	objects[0].get_child(0).rotate_y(.056*dt)
	var phase := 2.39+.014*clock
	moon.position = Vector3(cos(phase),.4,sin(phase)) * 2.13*SIZES[3]

func project_point(point:Vector3) -> Vector2:
	var v := eye.to_local(point)
	return Vector2(800,450)+Vector2(v.x,-v.y)*units

func project(i:int) -> Vector2:
	return project_point(POINTS[i])

func radius(i:int) -> float:
	return SIZES[i]*units
