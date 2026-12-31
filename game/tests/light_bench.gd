extends SceneTree
## Deterministic exposure check. Real gameplay effect pools, no hits or damage.
## --resolution 1600x960 --fixed-fps 60 --script res://tests/light_bench.gd -- after
const Arsenal = preload("res://scripts/arsenal_fx.gd")
const C = preload("res://scripts/cargo_list.gd")
var out: String
var cam: Camera3D
var scene := Node3D.new()

func _initialize():
	run.call_deferred()

func shoot(id:String, eye:Vector3, target:Vector3):
	cam.look_at_from_position(eye,target)
	for i in 6: await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	var result:=img.save_png(out+id+".png")
	print(id," ",error_string(result)," ",img.get_size())
	if result!=OK:quit(1)

func run():
	var args:=OS.get_cmdline_user_args()
	if args.is_empty() or not args[-1] in ["before","after","fine"]:
		quit(1)
		return
	out=ProjectSettings.globalize_path("res://../qa/emitters/bench_"+args[-1]+"/")
	DirAccess.make_dir_recursive_absolute(out)
	root.add_child(scene)
	cam=Camera3D.new()
	cam.fov=50.
	cam.near=.025
	scene.add_child(cam)
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("10191e")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("91abba")
	e.ambient_light_energy=.45
	e.tonemap_mode=Environment.TONE_MAPPER_AGX
	e.glow_enabled=true
	e.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
	e.glow_intensity=.32
	cam.environment=e
	var enclosure:=Mats.get_m("bulkhead_light")
	Kit.box(scene,Vector3(9.,4.,.1),enclosure,Vector3(0,1.7,-1.7))
	Kit.box(scene,Vector3(9.,.12,7.),Mats.get_m("deck_light"),Vector3(0,-.06,0))
	Kit.box(scene,Vector3(.18,2.8,.17),enclosure,Vector3(-.65,1.4,.55))
	var key:=OmniLight3D.new()
	key.omni_range=7.
	key.position=Vector3(1,2.4,1.)
	key.light_color=Color("a8ceff")
	scene.add_child(key)
	var fx:=Arsenal.new()
	fx.setup({"p":null})
	scene.add_child(fx)
	scene.add_child(fx.near.node)
	scene.add_child(fx.near_smoke.node)
	fx.set_process(false)
	var a:=Vector3(-2.6,1.12,.38)
	var b:=Vector3(1.68,1.12,-1.64)
	fx.clock=.82
	fx.ray(C.BEAM,a,b,.93)
	fx.strike(C.BEAM,b,Vector3.BACK,"metal",1)
	fx.streak(Arsenal.RAILRAY,a+Vector3.UP*.46,b+Vector3.UP*.46,.080,.48,fx.ink(C.RAIL,3.2),.001)
	fx.streak(Arsenal.BOLT,a+Vector3.UP*.97,b+Vector3.UP*.97,.031,.2,fx.ink(C.BEAM,3.),.001,.26)
	for pool in [fx.streaks,fx.sprites,fx.sparks,fx.decals]:
		pool.mat.set_shader_parameter("now",.858)
	Fx.tracer(scene,a-Vector3.UP*.46,b-Vector3.UP*.46,Color("ffa34d"),.032,1.)
	await shoot("beams",Vector3(.48,1.28,2.43),Vector3(0,1.28,-.52))
	await shoot("end_on",Vector3(-2.45,1.19,.54),Vector3(1.6,1.22,-1.6))
	await shoot("impact",Vector3(1.07,1.28,-.79),Vector3(1.61,1.28,-1.65))
	fx.streaks.begin_frame(.90)
	assert(fx.streaks.held==0)
	quit()
