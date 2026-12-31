extends RefCounted

# Separate lateral pass. Its moving optical centre must never be used by
# the yaw-only temporal metric below. Warm up the temporal history once.
static func slide(view: Window,lens: Camera3D,city: String,aim: Vector3,travel: Vector3) -> void:
	var folder:=ProjectSettings.globalize_path("res://../qa/evidence/town_facades/slide/")
	DirAccess.make_dir_recursive_absolute(folder)
	var centre:=lens.position
	for i in range(-32,80):
		var fraction := clampf(float(i)/79.,0.,1.)
		lens.look_at_from_position(centre-travel*cos(fraction*PI),aim)
		await RenderingServer.frame_post_draw
		if i<0: continue
		if view.get_camera_3d()!=lens or view.get_texture().get_image().save_png(folder+"%s_%03d.png"%[city,i])!=OK:
			push_error("Could not save "+city+" lateral move")
			view.get_tree().quit(1)
			return
	print("SLIDE ",city," 80 frames")

## Fixed optical centre: yaw by a third of a pixel per frame. This makes
## registration independent of depth. Save the lossless centre for analysis.
static func take(view:Window,lens:Camera3D,world:String,id:String,motion:=true):
	var args:=OS.get_cmdline_user_args()
	var tag:="before" if "tag=before" in args else "after"
	if "q=1" in args:tag+="_q1"
	var folder:=ProjectSettings.globalize_path("res://../qa/evidence/skyline/%s_%s/"%[world,tag])
	var survey:="horizon" in args
	if survey:
		if "scaled" in args:tag="scaled"
		if "perf" in args:tag="perf"
		# Keep prior horizon measurements available for direct comparison.
		if "refine" in args:tag="revised_scaled" if "scaled" in args else "revised"
		# Window manager rounding can alter the client height by a pixel.
		# Fix the render target before warm-up, never resize captured pixels.
		if "refine" in args and view.get_visible_rect().size!=Vector2(1600,900):
			view.content_scale_size=Vector2i(1600,900)
			view.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
			view.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
		folder=ProjectSettings.globalize_path("res://../qa/evidence/horizon/%s_%s/"%[world,tag])
		print("HORIZON ",id," fov ",lens.fov," mode ",view.scaling_3d_mode," scale ",view.scaling_3d_scale," lod ",view.mesh_lod_threshold)
	DirAccess.make_dir_recursive_absolute(folder)
	var rid:=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	var gpu:=[]
	for i in (80 if survey else 46):
		await RenderingServer.frame_post_draw
		if i>=(56 if survey else 22):gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
	gpu.sort()
	if survey:
		print("READY ",id," mode ",view.scaling_3d_mode," scale ",view.scaling_3d_scale," primitives ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	var saved:=lens.global_transform
	var img:=view.get_texture().get_image()
	var dims:=img.get_size()
	if "refine" in args and dims!=Vector2i(1600,900):
		push_error("Unexpected horizon resolution %s for %s"%[dims,id])
		view.get_tree().quit(1)
		return
	var focus:=.5*(dims.y if lens.keep_aspect==Camera3D.KEEP_HEIGHT else dims.x)/tan(deg_to_rad(lens.fov)*.5)
	if view.get_camera_3d()!=lens or img.save_png(folder+id+".png")!=OK:
		push_error("Skyline camera or capture failed: "+id)
		view.get_tree().quit(1)
		return
	print("SKY ",id," ",snappedf(gpu[12],.01)," ",view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," ",focus," ",dims," TAA ",view.use_taa)
	if not motion or "stills" in args or (survey and "scaled" in args):return
	if dims!=Vector2i(1600,900):
		push_error("Use --resolution 1600x900 for skyline motion measurements")
		view.get_tree().quit(1)
		return
	var rect:=Rect2i((dims-Vector2i(768,432))/2,Vector2i(768,432))
	var file:=FileAccess.open(folder+id+".rgb",FileAccess.WRITE)
	if file==null:
		push_error("Unable to save skyline frames for "+id)
		view.get_tree().quit(1)
		return
	for i in 19:
		if i>0:
			lens.global_transform=Transform3D(saved.basis*Basis(Vector3.UP,-float(i)/(3.*focus)),saved.origin)
			await RenderingServer.frame_post_draw
			img=view.get_texture().get_image()
		var roi:=img.get_region(rect)
		roi.convert(Image.FORMAT_RGB8)
		file.store_buffer(roi.get_data())
	file.close()
	lens.global_transform=saved
