extends SceneTree
## Render at 960x540. Pixel units are converted into metres at each depth.
## Three rail widths, two depths and an independently moving foreground.
const Response=preload("res://scripts/micro_response.gd")
const F:=2700.
var failures:=0
var stage:=Node3D.new()
var eye:=Camera3D.new()

func _initialize()->void:
	run.call_deferred()

func panel(distance:float,x:float,y:float,w:float,h:float,tint:float)->MeshInstance3D:
	var wall:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=Vector3(w*distance/F,h*distance/F,.01)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color(tint,tint,tint)
	mesh.material=mat
	wall.mesh=mesh
	wall.position=Vector3(x*distance/F,y*distance/F,-distance)
	stage.add_child(wall)
	return wall

func run()->void:
	root.add_child(stage)
	stage.add_child(eye)
	root.use_taa=false
	root.msaa_3d=Viewport.MSAA_DISABLED
	root.screen_space_aa=Viewport.SCREEN_SPACE_AA_DISABLED
	root.scaling_3d_mode=Viewport.SCALING_3D_MODE_FSR2
	root.scaling_3d_scale=.67 if "scaled" in OS.get_cmdline_user_args() else 1.
	root.fsr_sharpness=.68
	var scaled:=root.scaling_3d_scale<.9
	# Keep a minimum contrast at every width. A blurred image can otherwise
	# reduce the drift score without resolving any individual bars.
	var edge_min:=[8.,16.,28.] if scaled else [8.,20.,33.]
	var drift_max:=[5.,5.3,5.] if scaled else [6.,5.7,6.5]
	eye.fov=rad_to_deg(2.*atan(270./F))
	eye.far=3000.
	eye.near=.08
	var effect:=Response.new()
	eye.compositor=Compositor.new()
	eye.compositor.compositor_effects=[effect]
	var back:=panel(320.,0.,0.,1440.,620.,.77)
	for band in 3:
		for i in range(-65,66):
			var x:=i*7.37
			panel(240.,x,170.-band*128.,[.65,1.25,2.4][band],110.,.09)
	var mover:=panel(105.,0.,-220.,25.,55.,.10)
	for phase in ["still","pan"]:
		var frames:Array[Image]=[]
		for i in range(-32,25):
			var px:float=maxi(0,i)/3. if phase=="pan" else 0.
			eye.position.x=px*240./F
			mover.position.x=eye.position.x+(float(i)*6.-65.)*105./F
			await RenderingServer.frame_post_draw
			if i>=0:frames.append(root.get_texture().get_image())
		if frames[0].get_size()!=Vector2i(960,540):
			printerr("Use --resolution 960x540")
			quit(1)
			return
		var step:=1 if phase=="pan" else 0
		for band in 3:
			var drift:=0.
			var contrast:=0.
			var count:=0
			for i in range(3,frames.size()):
				for x in range(130,830):
					var y:=100+128*band
					var now:=frames[i].get_pixel(x,y).r8
					drift+=absi(now-frames[i-3].get_pixel(x+step,y).r8)
					contrast+=absi(now-frames[i].get_pixel(x+1,y).r8)
					count+=1
			drift/=count
			contrast/=count
			print("RAIL ",phase," band ",band," drift ",snappedf(drift,.001)," edge ",snappedf(contrast,.001))
			if contrast<edge_min[band] or drift>(drift_max[band] if phase=="pan" else 2.):
				failures+=1
		var ghost:=0.
		for i in range(3,frames.size()):
			var x:=415+i*6
			ghost+=absf(frames[i].get_pixel(x-17,490).r8-frames[i].get_pixel(x+55,490).r8)
		ghost/=frames.size()-3
		print("REVEAL ",phase," error ",snappedf(ghost,.001))
		if ghost>15.:failures+=1
	# A cut and a simultaneous FOV change reveal the plain backdrop.
	# The new view must not carry any of the previous screen-space grating.
	eye.position.x=40.
	eye.fov=25.
	back.position.x=40.
	for n in stage.get_children():
		if n is MeshInstance3D and n!=back:n.hide()
	for i in 3:
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		var peak:=0
		var reference:=image.get_pixel(480,30).r8
		for x in range(130,830):
			peak=maxi(peak,absi(reference-image.get_pixel(x,100).r8))
		print("CUT frame ",i," peak ",peak)
		if i==2 and peak>4:failures+=1
	if effect.get("_last")<1 or effect.get("_stable").is_empty():failures+=1
	stage.queue_free()
	for i in 5:await process_frame
	print("TEMPORAL ",failures," failures")
	quit(1 if failures else 0)
