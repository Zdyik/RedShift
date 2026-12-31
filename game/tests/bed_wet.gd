extends "res://tests/brumere_views.gd"
## --resolution 1600x900 --fixed-fps 30 -s res://tests/bed_wet.gd -- before|after|preview|bench
## The first take starts at the end of the 60 Hz reel.
const TAKES := {
	"stone":[Vector3(12.84,-.57,21.29),Vector3(13.58,-.63,20.84),
		Vector3(15.16,-1.24,19.1),Vector3(15.43,-1.24,19.13),63.],
	"shingle":[Vector3(12.63,-.66,20.58),Vector3(13.28,-.69,20.72),
		Vector3(13.34,-1.48,20.26),Vector3(13.88,-1.44,20.22),55.]
}

func _pose(origin: Vector3, shot: Array, i: int) -> void:
	var u:=smoothstep(0.,89.,i)
	lens.position=origin+shot[0].lerp(shot[1],u)
	lens.look_at(origin+shot[2].lerp(shot[3],u))
	lens.fov=shot[4]

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var tag:=args[0] if not args.is_empty() else "preview"
	var bench:=tag=="bench"
	if bench: RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	output_dir="res://../qa/liquids8/bed/"+tag+"/"
	root.add_child(lens)
	lens.far=4500.
	lens.near=.036
	await start_fixture(8)
	if not world or world.arriving or Engine.get_frames_drawn()>162:
		quit(1)
		return
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	world.overlay.visible=false
	var local: Vector2=Atlas.PIER-world.offset
	var origin:=Vector3(local.x,0.,local.y)
	lens.current=true
	while Engine.get_frames_drawn()<162: await RenderingServer.frame_post_draw
	for label: String in TAKES:
		var shot: Array=TAKES[label]
		var dir:=ProjectSettings.globalize_path(output_dir+label+"/")
		if not bench: DirAccess.make_dir_recursive_absolute(dir)
		var samples:=PackedFloat32Array()
		_pose(origin,shot,0)
		for i in 16: await RenderingServer.frame_post_draw
		for i in 90:
			_pose(origin,shot,i)
			await RenderingServer.frame_post_draw
			if bench:
				samples.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
				continue
			if tag=="preview" and i not in [0,45,89]: continue
			var frame:=root.get_texture().get_image()
			if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(dir+str(i)+".jpg",.975)!=OK:
				printerr("Failed to write ",label," frame ",i)
				quit(1)
				return
		if bench:
			samples.sort()
			print("%s GPU P50/P90 %.3f / %.3f ms" % [label,samples[44],samples[80]])
		print(label," frame ",Engine.get_frames_drawn()," draws ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	world.queue_free()
	for i in 10: await process_frame
	quit()
