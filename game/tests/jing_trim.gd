extends SceneTree
## --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/jing_trim.gd -- photo tag=after
## South avenue, capital. Fixed world-space lenses keep the before and
## after registered, even when objects in the window are replaced.
const Atlas := preload("res://worlds/jing/atlas.gd")
const SHOTS := [
	["joinery",Vector3(-9,5,389),Vector3(-17,4.1,390),53.,0],
	["planter",Vector3(-13.63,2.13,386.37),Vector3(-17.5,2.23,386.47),37.,0],
	["return",Vector3(-14.6,1.95,389.51),Vector3(-17.5,2.15,386.47),47.,0],
	["porcelain",Vector3(-13.31,6.36,391.49),Vector3(-17.72,6.29,393.27),34.,0],
	["rail",Vector3(-13.67,5.81,395.56),Vector3(-17.5,5.68,390.42),47.,0],
	["eaves",Vector3(-12.44,1.64,391.68),Vector3(-17.67,4.67,393.35),61.,0],
	["pagoda",Vector3(38.7,24.03,456.13),Vector3(29.2,23.48,450.5),42.,0],
	["gallery",Vector3(-1,8,409),Vector3(-17,5.5,378),39.,0],
	["night",Vector3(-11.1,3.19,388.81),Vector3(-17.5,3.43,390.04),57.,2],
	# The east lot at #20 and the west lot at #8 are single-storey houses.
	# Stay between the goods carts and the building line. The back lane
	# beside the east lot looks straight across the return of the plaster.
	["house",Vector3(12.85,2.56,347.27),Vector3(17.98,2.28,346.27),49.,0],
	["gable",Vector3(17.21,2.11,352.77),Vector3(21.66,2.26,349.72),45.,0],
	["court",Vector3(-12.96,1.73,162.97),Vector3(-17.6,2.19,161.53),41.,0],
]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	seed(9127)
	var tag:="before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	var edges:="edges" in OS.get_cmdline_user_args()
	var folder:=ProjectSettings.globalize_path("res://../qa/evidence/"+("relief2/" if "relief2" in OS.get_cmdline_user_args() else "edge_craft/" if edges else "jing_trim/")+tag+"/")
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_error("Cannot create "+folder)
		quit(1)
		return
	var lens:=Camera3D.new()
	root.add_child(lens)
	lens.far=5100.
	lens.near=.08
	var world=preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
	world.headless=true
	world.photo=true
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.set_process(false)
	world.walker.hide()
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	lens.current=true
	var site:Dictionary=world.atlas.sites[Atlas.CITIES[0]]
	var vp:=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	var shots:=SHOTS.duplicate()
	if edges:
		shots.append(["tiles",Vector3(-13.61,4.52,387.2),Vector3(-16.26,4.13,390.18),35.,0])
		shots.append(["wood",Vector3(-13.6,5.5,391.6),Vector3(-16.41,5.16,390.),38.,0])
	for row in shots:
		var eye:Vector3=row[1]
		var p:Vector2=site.pos+Vector2(eye.x,eye.z)
		world.active_site=Atlas.CITIES[0]
		world.arriving=true
		world._rebase(p)
		var shift:Vector2=site.pos-world.offset
		var origin:=Vector3(shift.x,world.atlas.site_y(site),shift.y)
		world.walker.position=origin+eye
		world._plan(p)
		world._advance(30000000)
		world.walker.process_mode=Node.PROCESS_MODE_DISABLED
		world.overlay.hide()
		if world.daylight.period!=row[4]:
			world.daylight.set_period(row[4])
			world.mist.set_period(row[4])
			world.district.set_period(row[4])
			world.realm.light_changed()
		lens.look_at_from_position(origin+eye,origin+row[2])
		lens.fov=row[3]
		lens.current=true
		lens.reset_physics_interpolation()
		var key:String=row[0]
		if world.arriving or lens.position.y-world.ground.height(p)<lens.near:
			printerr("Invalid camera ",key)
			quit(1)
			return
		var gpu:Array[float]=[]
		for i in 46:
			await RenderingServer.frame_post_draw
			if i>=22: gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		gpu.sort()
		var frame:=root.get_texture().get_image()
		if root.get_camera_3d()!=lens or frame.get_size()!=Vector2i(1600,900) or frame.save_png(folder+key+".png")!=OK:
			push_error("Cannot capture "+key+" at 1600x900")
			quit(1)
			return
		print("TRIM ",key," gpu_ms ",snappedf(gpu[12],.01)," draws ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," eye ",eye)
		if "track" in OS.get_cmdline_user_args() and key in ["porcelain","planter"]:
			await _track(lens,folder,key,origin+eye,origin+row[2])
		await process_frame
	RenderingServer.viewport_set_measure_render_time(vp,false)
	world.queue_free()
	lens.queue_free()
	for i in 8: await process_frame
	print("JING TRIM OK")
	quit()

# Keep the lens on one fixed point as the camera passes the open leaves.
# This exercises the real room ray, occlusion and shadow passes in motion.
func _track(lens:Camera3D,folder:String,key:String,eye:Vector3,at:Vector3) -> void:
	var path:=folder+"track/"
	DirAccess.make_dir_recursive_absolute(path)
	for i in range(-8,96):
		var u:=smoothstep(.0,95.,maxi(0,i))
		var offset:=lerpf(-2.47,2.69,u)
		var height:=lerpf(.22,-.076,u)
		var focus:=at+Vector3(.12,-.09,.0)
		var p:=Vector3(eye.x-.61,eye.y+height,at.z+offset)
		lens.look_at_from_position(p,focus)
		lens.reset_physics_interpolation()
		await RenderingServer.frame_post_draw
		if i>=0 and root.get_texture().get_image().save_jpg(path+key+"_%03d.jpg"%i,.98)!=OK:
			printerr("FAIL recording "+key)
			quit(1)
			return
