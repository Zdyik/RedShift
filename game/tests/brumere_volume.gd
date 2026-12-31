extends "res://tests/brumere_views.gd"
## --path game --resolution 1600x900 --fixed-fps 60 -s res://tests/brumere_volume.gd -- before|after|bench|preview
const VIEWS := {
	"pile":[Vector3(6.37,.57,32.85),Vector3(4.97,.37,32.29),46.],
	"shore":[Vector3(11.98,.38,18.67),Vector3(13.04,.185,17.42),35.]
}

func capture_archive() -> String:
	return "res://../qa/liquids13/brumere/"

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var tag:=args[0] if not args.is_empty() else "preview"
	assert(tag in ["before","after","bench","preview"])
	output_dir=capture_archive()+tag+"/"
	var vp:=root.get_viewport_rid()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(vp,true)
	lens.far=4500.
	lens.near=.027
	root.add_child(lens)
	await start_fixture(8)
	if not world or not world.get("walker") or world.arriving or Engine.get_frames_drawn()>512:
		printerr("FAIL Invalid pre-roll at ",Engine.get_frames_drawn())
		quit(1)
		return
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	world.overlay.visible=false
	var local:Vector2=Atlas.PIER-world.offset
	var origin:=Vector3(local.x,0.,local.y)
	var surf:MultiMeshInstance3D=world.ground.surf
	if surf.material_override.shader.get_shader_uniform_list().is_empty():
		printerr("FAIL Invalid surf shader")
		quit(1)
		return
	lens.current=true
	while Engine.get_frames_drawn()<512: await RenderingServer.frame_post_draw
	for label:String in VIEWS:
		var view:Array=VIEWS[label]
		var dir:=ProjectSettings.globalize_path(output_dir+label+"/")
		if tag!="bench" and DirAccess.make_dir_recursive_absolute(dir)!=OK:
			quit(1)
			return
		lens.look_at_from_position(origin+view[0],origin+view[1])
		lens.fov=view[2]
		lens.reset_physics_interpolation()
		for i in 12: await RenderingServer.frame_post_draw
		var samples:=PackedFloat32Array()
		for i in 120:
			await RenderingServer.frame_post_draw
			if not lens.current or not surf.visible or surf.multimesh.visible_instance_count<1:
				printerr("FAIL Missing shoreline sources ",label," ",i)
				quit(1)
				return
			if tag=="bench":
				samples.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
				continue
			if tag=="preview" and i%5!=0: continue
			var frame:=root.get_texture().get_image()
			if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(dir+str(i)+".jpg",.96)!=OK:
				printerr("FAIL Saving ",label," ",i)
				quit(1)
				return
		if tag=="bench":
			samples.sort()
			print(label," GPU ms p50/p90 ",snappedf(samples[59],.01)," / ",snappedf(samples[107],.01))
		else: print(label," end ",Engine.get_frames_drawn()," sources ",surf.multimesh.visible_instance_count)
	world.queue_free()
	for i in 8: await process_frame
	quit()
