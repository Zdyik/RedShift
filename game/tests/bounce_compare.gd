extends RefCounted
## Keep all existing SSIL, AO, sun, sky, tone mapping and camera settings
## in both shots. Freeze animation, flush history and warm the GI cascades.
const DIR:="res://../qa/evidence/bounce/"
static func pair(root:Window,env:Environment,key:String)->int:
	for i in 12:await RenderingServer.frame_post_draw
	var timescale:=Engine.time_scale
	Engine.time_scale=0.
	var faults:=0
	for state in ["before","after"]:
		env.sdfgi_enabled=state=="after"
		var folder:=ProjectSettings.globalize_path(DIR+state+"/")
		DirAccess.make_dir_recursive_absolute(folder)
		var timings:=[]
		for i in (96 if state=="after" else 56):
			await RenderingServer.frame_post_draw
			if i>=24 and (i>=64 or state=="before"):timings.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		timings.sort()
		print("FRAME ",key," ",state," GPU ",snappedf(timings[16],.01)," ms VRAM ",int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.))
		if root.get_texture().get_image().save_png(folder+key+".png")!=OK:faults+=1
	Engine.time_scale=timescale
	return faults
