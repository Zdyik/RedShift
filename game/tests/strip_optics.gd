extends SceneTree
## --resolution 1200x720 --script res://tests/strip_optics.gd
## Isolate a single strip on a production timber receiver. Reference and
## active views differ only by the source position and colour.
const W:=Vector2i(1200,720)
var wood:ShaderMaterial

func _initialize():
	run.call_deferred()

func exposure(z:float)->Image:
	var strips:=[]
	if z!=0.:
		strips.append([Vector3(-.92,0,z),Vector3(.92,0,z),.032,.95,Color("ffc07b"),2.25])
	Mats.tubes(wood,strips)
	for i in 4:await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func sample_box(a:Image,b:Image,x:float,y:float)->Vector3:
	var total:=Vector3.ZERO
	var center:=W/2+Vector2i(roundi(300.*x),roundi(-300.*y))
	for j in range(-9,9):
		for i in range(-9,9):
			var c:=a.get_pixelv(center+Vector2i(i,j))-b.get_pixelv(center+Vector2i(i,j))
			total+=Vector3(c.r,c.g,c.b).abs()
	return total*(255./324.)

func run():
	root.content_scale_size=W
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=2.4
	cam.position=Vector3(0,0,2.8)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	cam.environment=env
	root.add_child(cam)
	wood=Mats.sm("relay_joinery",{"grain_axis":1,"tint":Color("896c53"),"rough":.49})
	var board:=MeshInstance3D.new()
	var surface:=QuadMesh.new()
	surface.size=Vector2(4.,2.4)
	board.mesh=surface
	board.material_override=wood
	root.add_child(board)
	var off:=await exposure(0.)
	var on:=await exposure(.12)
	var back:=await exposure(-.12)
	var near:=sample_box(on,off,0.,0.)
	var outer:=sample_box(on,off,.68,.0)
	var far:=sample_box(on,off,0.,.57)
	var outside:=sample_box(on,off,1.4,0.)
	var leak:=sample_box(back,off,0.,0.)
	print("STRIP 8-bit RGB difference near ",near," along ",outer," far ",far," beyond end ",outside," behind ",leak)
	var success:=near.x>20. and near.x>near.z and outer.x>far.x*2. and near.x>outside.x*2. and leak.length()<1.
	print("STRIP PASS" if success else "STRIP FAIL")
	quit(0 if success else 1)
