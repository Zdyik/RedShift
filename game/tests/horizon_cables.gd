extends SceneTree
## Compare the same solid conductor with and without subpixel compensation.
## Moving vertically at 1/3 output pixel per frame reveals broken spans.
const W=preload("res://scripts/vesper/rail_wires.gd")
const FOCAL:=2700.
const Z:=216.
const SAMPLE_X:=480
const T:=32

func _initialize()->void:
	run.call_deferred()

func run()->void:
	root.use_taa=false
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2
	root.scaling_3d_scale=.67 if "scaled" in OS.get_cmdline_user_args() else 1.
	root.fsr_sharpness=.68
	var scene:=Node3D.new()
	root.add_child(scene)
	var lens:=Camera3D.new()
	scene.add_child(lens)
	lens.fov=rad_to_deg(2.*atan(270./FOCAL))
	lens.far=2500.
	lens.near=.08
	lens.compositor=Compositor.new()
	lens.compositor.compositor_effects=[preload("res://scripts/micro_response.gd").new()]
	var rear:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(280.,220.,1.)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(.73,.73,.74)
	mesh.material=mat
	rear.mesh=mesh
	rear.position.z=-315.
	scene.add_child(rear)
	var fails:=0
	var initial:=0
	for enabled in [false,true]:
		var f:=W.F.new()
		f.paint(W.COPPER,.29,.68,0.,3)
		for i in range(-6,7):
			var y:=float(i)*2.36+.09
			W._cable(f,[Vector3(-34.,y-.37,-Z),Vector3(34.,y+.37,-Z)],W.WIRE,W.Y,8,enabled)
		var key:=Vector3i(-11,int(enabled),0)
		W._stock[key]=W.Batch.near_mesh(f)
		W._mount(scene,key,"Wire",0.)
		var wire:MeshInstance3D=scene.get_node("Wire")
		var misses:=0
		var total:=0
		var sum:=.0
		for frame in range(-40,T):
			lens.position.y=Z/FOCAL*maxi(frame,0)/3.
			await RenderingServer.frame_post_draw
			if frame<0:continue
			var img:=root.get_texture().get_image()
			if img.get_size()!=Vector2i(960,540):
				printerr("Expected 960x540 output")
				quit(1)
				return
			var ref:=img.get_pixel(SAMPLE_X,38).r8
			if ref<120:fails+=1
			for i in range(-6,7):
				for x in range(110,850,3):
					var y:=270.+float(frame)/3.-(float(i)*2.36+.09)*FOCAL/Z-(float(x)+.5-SAMPLE_X)*.74/68.
					var peak:=0
					for j in range(-1,2):
						peak=maxi(peak,ref-img.get_pixel(x,floori(y)+j).r8)
					sum+=peak
					if peak<24:misses+=1
					total+=1
		print("CABLE ",enabled," scale ",root.scaling_3d_scale," weak ",misses," / ",total," mean contrast ",snappedf(sum/total,.01))
		if not enabled:initial=misses
		elif misses>initial or sum/total<36.:fails+=1
		wire.free()
		W._stock.erase(key)
	scene.queue_free()
	for i in 5:await process_frame
	print("CABLE CHECK ",fails," failures")
	quit(int(fails>0))
