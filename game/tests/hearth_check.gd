extends SceneTree
## Run on Forward+ at 1280x720. Also checks cache and light envelopes headless.
const Fire=preload("res://scripts/hearth_fire.gd")
var errors:=0

func check(ok:bool,why:String):
	if not ok:
		push_error(why)
		errors+=1

func _initialize():
	run.call_deferred()

func plane(at:Vector3,size:Vector2,tint:Color)->void:
	var q:=QuadMesh.new()
	q.size=size
	var m:=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color=tint
	q.material=m
	var mesh:=MeshInstance3D.new()
	mesh.mesh=q
	mesh.position=at
	root.add_child(mesh)

func shot()->Image:
	for i in 8:await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func run():
	var scene:=Node3D.new()
	root.add_child(scene)
	var fire=Fire.attach(scene,Vector3.ZERO,Vector3(.94,.92,.94),764.3,false)
	fire.set_process(false)
	var clock:=0.
	check(fire.flux.size()==64,"missing flux curve")
	var last:float=fire.lamp.light_energy
	var lo:=last
	var hi:=last
	var jump:=0.
	for i in 1200:
		fire._process(1./60.)
		var current:float=fire.lamp.light_energy
		lo=minf(current,lo)
		hi=maxf(current,hi)
		jump=maxf(jump,absf(current-last))
		last=current
		clock+=1./60.
	check(hi>lo*1.35 and lo>1. and hi<3.6,"light envelope")
	check(jump<.47,"light discontinuity")
	check(absf(clock-fire.clock)<.001,"clock drift")
	print("HEARTH 60Hz min ",lo," max ",hi," max_step ",jump)
	if DisplayServer.get_name()!="headless":
		check(Fire.CACHE.get_width()==256 and Fire.CACHE.get_depth()==256 and Fire.CACHE.get_height()==320,"empty 3D cache")
		root.use_taa=false
		root.msaa_3d=Viewport.MSAA_DISABLED
		root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
		root.scaling_3d_mode=Viewport.SCALING_3D_MODE_BILINEAR
		root.scaling_3d_scale=1.
		var camera:=Camera3D.new()
		camera.position=Vector3(0,.87,2.65)
		camera.fov=46.
		root.add_child(camera)
		camera.current=true
		# Opaque foreground upright and a striped wall at known depths.
		plane(Vector3(0,1.,-1.),Vector2(8.,4.),Color("273d56"))
		for i in range(-48,49):
			plane(Vector3(.07*i,1.,-.99),Vector2(.018,4.),Color("afb784"))
		plane(Vector3(.0,.87,1.),Vector2(.17,3.),Color("b03331"))
		fire.get_node("LuminousGas").hide()
		fire.get_node("Firebrands").hide()
		fire.lamp.hide()
		var hot:=fire.get_node("HotAir")
		hot.hide()
		var cold:=await shot()
		hot.show()
		var warm:=await shot()
		fire._process(.11)
		var next:=await shot()
		var drift:=0
		var changed:=0
		var leak:=0
		var beyond:=0
		var w:=cold.get_width()
		var h:=cold.get_height()
		for y in h:
			for x in w:
				var reference:=cold.get_pixel(x,y).r
				var sample:=warm.get_pixel(x,y).r
				if absf(next.get_pixel(x,y).r-sample)>.024:drift+=1
				if absf(sample-reference)>.024:
					changed+=1
					if absf(float(x)-w*.5)<h*.053:leak+=1
					if absf(float(x)-w*.5)>h*.59:beyond+=1
		print("HEARTH pixels ",changed," motion ",drift," foreground ",leak," outside ",beyond)
		check(changed>w*h*.003 and drift>w*h*.002,"missing shimmer")
		check(leak==0 and beyond==0,"warped opaque foreground or empty air")
		if "save" in OS.get_cmdline_user_args():
			var folder:=preload("fire_frames.gd").folder()
			cold.save_png(folder+"depth_cold.png")
			warm.save_png(folder+"depth_warm.png")
	scene.queue_free()
	for i in 4:await process_frame
	print("HEARTH CHECK ",errors," failures")
	quit(int(errors!=0))
