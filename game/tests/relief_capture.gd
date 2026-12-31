extends RefCounted
const Finish = preload("res://scripts/finish_detail.gd")
const Meter = preload("brumere_depth.gd")
## Shared fixed-time exposures. Keep archived reference frames separate.
static func save(root:Window,key:String)->int:
	var args:=OS.get_cmdline_user_args()
	var state:="review"
	for tag in ["before","after","repeat","preview","finish","check"]:
		if tag in args:state=tag
	var scale:=Engine.time_scale
	Engine.time_scale=0.
	var faults:=0
	var compare:="compare_finish" in args and state=="after"
	var cam:=root.get_camera_3d()
	var meter:Meter
	if compare and "measure" in args:
		meter=Meter.new()
		meter.needs_normal_roughness=true
		cam.compositor=Compositor.new()
		cam.compositor.compositor_effects=[meter]
	for mode in (["after","finish","repeat"] if compare else [state]):
		if compare:Finish.set_enabled(mode!="finish")
		faults+=await expose(root,key,mode,meter)
	if meter:cam.compositor=null
	Engine.time_scale=scale
	return faults

static func expose(root:Window,key:String,state:String,meter:Meter)->int:
	var dest:=ProjectSettings.globalize_path("res://../qa/evidence/relief/"+state+"/")
	DirAccess.make_dir_recursive_absolute(dest)
	var gpu:=[]
	var frames:=32 if state in ["preview","check"] else 80
	for i in frames:
		if meter and i==frames-4:
			meter.result=null
			meter.clip=Vector2.ONE
		await RenderingServer.frame_post_draw
		if i>=frames-20:gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	gpu.sort()
	print("RELIEF ",key," ",state," gpu_ms=",snappedf(gpu[10],.01)," primitives=",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))," draws=",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var result:=root.get_texture().get_image().save_png(dest+key+".png")
	if meter:
		var out:=ProjectSettings.globalize_path("res://../qa/evidence/relief/rough_"+state+"/")
		DirAccess.make_dir_recursive_absolute(out)
		if not meter.result or meter.result.save_png(out+key+".png")!=OK:
			printerr("FAIL no roughness buffer for ",key)
			return 1
	return 0 if result==OK else 1
