extends "res://tests/brumere_views.gd"
## --path game --resolution 1600x900 --fixed-fps 60 -s res://tests/brumere_breakup.gd -- before|after|preview
## The pressure maximum reaches the east pile at 9.8 s and the strand at 11.25 s.
const VIEWS := {
	"pile":[Vector3(6.05,.62,33.27),Vector3(4.97,.38,32.32),52.],
	"lip":[Vector3(11.78,.435,18.58),Vector3(13.04,.18,17.47),34.]
}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var pass_name := args[0] if not args.is_empty() else "preview"
	assert(pass_name in ["before","after","preview","trial"])
	output_dir="res://../qa/liquids11/brumere/"+pass_name+"/"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	lens.far=4500.
	lens.near=.031
	root.add_child(lens)
	await start_fixture(8)
	if not world or not world.get("walker") or world.arriving or Engine.get_frames_drawn()>512:
		printerr("Invalid pre-roll at ",Engine.get_frames_drawn())
		quit(1)
		return
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	world.overlay.visible=false
	var local:Vector2=Atlas.PIER-world.offset
	var origin:=Vector3(local.x,0.,local.y)
	var surf:MultiMeshInstance3D=world.ground.surf
	if surf.material_override.shader.get_shader_uniform_list().is_empty():
		printerr("Cannot compile surf shader")
		quit(1)
		return
	lens.current=true
	while Engine.get_frames_drawn()<512: await RenderingServer.frame_post_draw
	# Revisit both viewpoints without any readback for GPU timing.
	for bench in [false,true]:
		if bench and pass_name in ["preview","trial"]: break
		for label:String in VIEWS:
			var view:Array=VIEWS[label]
			var dir:=ProjectSettings.globalize_path(output_dir+label+"/")
			DirAccess.make_dir_recursive_absolute(dir)
			lens.position=origin+view[0]
			lens.look_at(origin+view[1])
			lens.fov=view[2]
			for i in 12: await RenderingServer.frame_post_draw
			assert(surf.visible and surf.multimesh.visible_instance_count>0)
			var samples:=PackedFloat32Array()
			for i in 120:
				await RenderingServer.frame_post_draw
				if bench:
					samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
					continue
				if pass_name in ["preview","trial"] and i%5!=0: continue
				var frame:=root.get_texture().get_image()
				if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(dir+str(i)+".jpg",.96)!=OK:
					printerr("Failed to save ",label," ",i)
					quit(1)
					return
			if bench:
				samples.sort()
				print(label," GPU ms p50/p90 ",snappedf(samples[59],.01)," / ",snappedf(samples[107],.01))
			else: print(label," last frame ",Engine.get_frames_drawn()," sources ",surf.multimesh.visible_instance_count)
	world.queue_free()
	for i in 8: await process_frame
	quit()
