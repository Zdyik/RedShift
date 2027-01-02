extends SceneTree
## --headless --path game --script res://tests/rain_lights.gd
const Lights=preload("res://scripts/rain_lights.gd")
const Optics=preload("res://scripts/rain_optics.gd")
var failures:=0

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func run()->void:
	var world:=Node3D.new()
	root.add_child(world)
	var lights:=Lights.new(world)
	var lens:=Camera3D.new()
	world.add_child(lens)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/precipitation.gdshader")
	var outside:=OmniLight3D.new()
	root.add_child(outside)
	var block:=Node3D.new()
	world.add_child(block)
	var bulb:=OmniLight3D.new()
	bulb.position=Vector3(0,2,-4)
	bulb.light_color=Color("ffa060")
	bulb.light_energy=5.
	bulb.omni_range=8.
	block.add_child(bulb)
	var key:=OmniLight3D.new()
	key.light_cull_mask=4
	world.add_child(key)
	var dark:=OmniLight3D.new()
	dark.light_negative=true
	world.add_child(dark)
	lights.update(.2,lens,mat)
	check(mat.get_shader_parameter("rain_count")==1,"ignore other worlds, character fills and negative lights")
	var src:PackedVector4Array=mat.get_shader_parameter("rain_source")
	var rgb:PackedVector4Array=mat.get_shader_parameter("rain_light")
	check(src[0]==Vector4(0,2,-4,8) and rgb[0].w==0.,"omni in render space")
	check(is_equal_approx(rgb[0].y,bulb.light_color.srgb_to_linear().g*5.),"linear intensity")
	block.hide()
	var beam:=SpotLight3D.new()
	beam.spot_angle=60.
	beam.light_energy=8.
	beam.spot_range=12.
	beam.position=Vector3(1.,2.,0.)
	world.add_child(beam)
	lights.update(.2,lens,mat)
	var cone:PackedVector4Array=mat.get_shader_parameter("rain_cone")
	check(mat.get_shader_parameter("rain_count")==1 and cone[0].is_equal_approx(Vector4(0.,0.,-1.,.5)),"hidden parent and active beam")
	beam.position.x+=.165
	lights.update(.016,lens,mat)
	src=mat.get_shader_parameter("rain_source")
	check(is_equal_approx(src[0].x,beam.position.x),"motion between selection ticks")
	world.position=Vector3(512.,0.,-512.)
	lights.update(.016,lens,mat)
	src=mat.get_shader_parameter("rain_source")
	check(is_equal_approx(src[0].x,beam.global_position.x),"no lag on origin shift")
	beam.free()
	lights.update(.016,lens,mat)
	check(mat.get_shader_parameter("rain_count")==0,"retire streamed lights")
	for i in 18:
		var small:=OmniLight3D.new()
		small.position.z=-float(i)
		world.add_child(small)
	lights.update(.2,lens,mat)
	check(mat.get_shader_parameter("rain_count")==8,"bounded light budget")
	world.free()
	check(lights._lamps.is_empty() and not node_added.is_connected(lights._register),"disconnect at scene exit")
	outside.free()
	test_motion()
	print("RAIN LIGHTS ",failures," failures")
	quit(int(failures>0))

func test_motion()->void:
	var scene:=Node3D.new()
	root.add_child(scene)
	var lens:=Camera3D.new()
	scene.add_child(lens)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/precipitation.gdshader")
	var optics:=Optics.new(scene,mat)
	var bench:=Node3D.new()
	preload("res://scripts/rain_receivers.gd").register(bench,Transform3D(Basis.IDENTITY,Vector3(0.,.55,0.)),Vector2(1.62,.075))
	scene.add_child(bench)
	bench.position=Vector3(2.,3.,-3.)
	check(optics.spray(mat,.12)==0,"drizzle does not trigger impact sheets")
	check(optics.spray(mat,.95,false)==Optics.CONTACT_CELLS,"medium detail uses a single layer")
	check(optics.spray(mat,.95)==3*Optics.CONTACT_CELLS,"high detail uses two separate rebound trajectories")
	check(optics.spray(mat,0.)==0 and mat.get_shader_parameter("spray_count")==0,"clear the contact budget when it stops raining")
	var wind:=Vector2(-3.,4.)
	optics.update(.25,lens,mat,wind,true)
	check(mat.get_shader_parameter("receiver_count")==1,"near bench registered")
	var surfaces:PackedVector4Array=mat.get_shader_parameter("receiver_top")
	var axes:PackedVector4Array=mat.get_shader_parameter("receiver_axis")
	check(surfaces[0].is_equal_approx(Vector4(2.,3.55,-3.,.24)) and axes[0].is_equal_approx(Vector4(1.,0.,1.62,.075)),"seat board height and footprint")
	var flow:Vector2=mat.get_shader_parameter("rain_drift")
	check(flow.is_equal_approx(Vector2(47.25,1.)),"integrate negative crosswind across the seam")
	check(mat.get_shader_parameter("rain_eye_velocity")==Vector3.ZERO,"stationary camera")
	lens.position.x+=.3
	optics.update(.1,lens,mat,wind,true)
	var speed:Vector3=mat.get_shader_parameter("rain_eye_velocity")
	check(speed.x>2.5 and speed.x<3. and speed.y==0. and speed.z==0.,"filtered travel")
	lens.position.z+=512.
	optics.update(.016,lens,mat,wind,true)
	check(mat.get_shader_parameter("receiver_count")==0,"old landing surfaces retire after a warp")
	check(mat.get_shader_parameter("rain_eye_velocity")==Vector3.ZERO,"origin jump does not elongate the drops")
	var atlas:Texture2D=mat.get_shader_parameter("rain_grains")
	check(atlas.get_width()==4*Optics.TILE and atlas.get_height()==4*Optics.TILE,"filtered rain atlas")
	scene.free()
