extends SubViewport
## Isolated close-up of the pilot's left hand. Motion and finger articulation
## are evaluated at the same phase on the way up and on the way down.
const Hand = preload("res://scripts/arsenal_hand.gd")
const Panels = preload("res://scripts/cargo_glove_panels.gd")
const AREA := Rect2(-352,200,1392,736)
const PIXELS_PER_METER := 3260.
const EYE := .54
const SOCKET := Vector3(.057,-.015,-.001)
const LENS := Vector3(0.,-.011,0.)
const PRESENT := [[-19.,12.,9.,4.],[3.,15.,9.,1.],[6.,19.,12.,0.],[10.,20.,14.,-2.],[14.,23.,16.,-3.]]

var hand: Hand
var camera: Camera3D
var lens: MeshInstance3D
var iris: ShaderMaterial
var spill: OmniLight3D
var source := Vector2.ZERO

func setup(quality: int):
	size = Vector2i(AREA.size if quality > 0 else AREA.size*.75)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X if quality >= 2 else Viewport.MSAA_2X
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	camera = Camera3D.new()
	camera.position.z = EYE
	camera.fov = rad_to_deg(2.*atan(AREA.size.y/(2.*EYE*PIXELS_PER_METER)))
	camera.near = .016
	camera.far = 1.8
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9d7ee")
	env.ambient_light_energy = .45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	camera.environment = env
	add_child(camera)
	_light(Vector3(-.6,1.,.55),Color("ffe0bf"),1.32)
	_light(Vector3(.15,.6,-1.),Color("a1dfff"),.92)
	_light(Vector3(.84,.3,.9),Color("e3f4ff"),.45)
	hand = Hand.new(true,Mats.sm("cargo_glove"))
	add_child(hand.root)
	Panels.new().fit(hand.root)
	_mount_projector()
	pose(0.,0.,Vector2.ZERO,0.)

func _light(at: Vector3,tint: Color,strength: float):
	var sun := DirectionalLight3D.new()
	sun.light_color = tint
	sun.light_energy = strength
	sun.light_specular = .53
	add_child(sun)
	sun.look_at(-at)

func _mount_projector():
	# Radius and rise from the palm in millimetres. The underside sinks into
	# the leather. Bevels on either side of the iris catch the rim light.
	const RINGS := [[19.,-3.],[19.,3.],[18.,5.7],[16.4,6.],[16.4,8.],
		[15.5,9.],[13.6,9.],[13.,8.4],[12.,8.4],[11.5,9.3],[10.,9.3],
		[9.4,9.],[8.8,10.],[7.6,10.],[6.5,10.5],[4.,10.9],[0.,11.]]
	const STEPS := 64
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in RINGS.size()-1:
		var lower := Vector2(RINGS[j][0],RINGS[j][1])
		var upper := Vector2(RINGS[j+1][0],RINGS[j+1][1])
		var tangent := (upper-lower).normalized()
		for i in STEPS+1:
			var angle := TAU*i/STEPS
			var radial := Vector3(cos(angle),0.,sin(angle))
			tool.set_normal(radial*tangent.y+Vector3.UP*tangent.x)
			for p in [lower,upper]:
				tool.add_vertex((radial*p.x-Vector3.UP*p.y)*.001)
			if i == STEPS: continue
			var k := (j*(STEPS+1)+i)*2
			for index in [k,k+1,k+2,k+2,k+1,k+3]: tool.add_index(index)
	lens = MeshInstance3D.new()
	lens.mesh = tool.commit()
	lens.layers = 2
	lens.position = SOCKET
	iris = Mats.sm("cargo_emitter")
	lens.material_override = iris
	hand.root.add_child(lens)
	spill = OmniLight3D.new()
	spill.position = Vector3(0.,-.03,0.)
	spill.light_color = Color("56e8ff")
	spill.omni_range = .12
	spill.omni_attenuation = 1.65
	spill.light_cull_mask = 1
	spill.light_specular = .32
	lens.add_child(spill)

func pose(progress: float,time: float,drift: Vector2,power: float):
	var lift := smoothstep(.0,.86,progress)
	var roll := smoothstep(.09,.95,progress)
	var settle := sin(progress*PI)
	var breath := sin(time*1.8)
	var angles := Vector3(-2.77+1.04*(1.-roll)+.025*breath,.40+.55*(1.-lift)+drift.x*.08,
		.149-.68*(1.-lift)+.18*settle+.013*sin(time*1.45)-drift.y*.07)
	var basis := Basis(Vector3.BACK,angles.z)*Basis(Vector3.UP,angles.y)*Basis(Vector3.RIGHT,angles.x)
	var target := Vector2(538.,578.)+Vector2(-312.,542.)*(1.-lift)
	target.y += 136.*pow(1.-lift,4.)
	target += Vector2(-32.,-13.)*settle+Vector2(2.*cos(time*1.2),breath*3.)+drift*11.
	var center := (target-AREA.get_center())/PIXELS_PER_METER
	var at := Vector3(center.x,-center.y,0.)-basis*(SOCKET+LENS)
	hand.root.transform = Transform3D(basis,at)
	hand.reach(at+Vector3(-.316,-.045-.17*(1.-roll),.09))
	for finger in 5:
		var delay := .21+.054*finger
		var amount := smoothstep(delay,.79+.048*finger,progress)
		for joint in 4:
			var start: float = Hand.GRIPS.cradle[finger][joint]
			var goal: float = PRESENT[finger][joint]
			if joint < 3: goal += .86*sin(time*1.8-.65*finger)
			hand.now[finger][joint] = lerpf(start,goal,amount)
	hand.step(0.)
	iris.set_shader_parameter("power",power)
	spill.light_energy = power*.0095
	source = AREA.position+camera.unproject_position(lens.to_global(LENS))*AREA.size/Vector2(size)
