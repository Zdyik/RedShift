extends "res://tests/brumere_views.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync -s res://tests/breaker_impact.gd -- before|after|preview|bench
const TAKES := {
	"bow":[240,Vector3(5.96,.74,33.93),Vector3(4.84,.36,32.36),49.],
	"side":[380,Vector3(6.9,.84,24.13),Vector3(4.7,.34,24.15),48.],
	"swash":[584,Vector3(10.21,.82,20.58),Vector3(12.85,.14,17.77),56.]
}

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var tag:=args[0] if not args.is_empty() else "preview"
	var bench:=tag=="bench"
	if bench: RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(lens)
	lens.far=4500.
	lens.near=.04
	await start_fixture(8)
	if not world or world.arriving:
		quit(1)
		return
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	world.overlay.visible=false
	var local: Vector2=Atlas.PIER-world.offset
	var origin:=Vector3(local.x,0.,local.y)
	lens.current=true
	for label: String in TAKES:
		var shot: Array=TAKES[label]
		var dir:=ProjectSettings.globalize_path("res://../qa/liquids9/brumere/"+tag+"/"+label+"/")
		if not bench: DirAccess.make_dir_recursive_absolute(dir)
		lens.position=origin+shot[1]
		lens.look_at(origin+shot[2])
		lens.fov=shot[3]
		var times:=PackedFloat32Array()
		if Engine.get_frames_drawn()>shot[0]:
			printerr("Missed crest interval")
			quit(1)
			return
		while Engine.get_frames_drawn()<shot[0]: await RenderingServer.frame_post_draw
		for i in 120:
			await RenderingServer.frame_post_draw
			if bench:
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
				continue
			if tag=="preview" and i%5!=0: continue
			var image:=root.get_texture().get_image()
			if image.get_size()!=Vector2i(1600,900) or image.save_jpg(dir+str(i)+".jpg",.97)!=OK:
				printerr("Capture failed ",label," frame ",i)
				quit(1)
				return
		if bench:
			times.sort()
			print("%s full scene GPU P50/P90 %.3f / %.3f ms"%[label,times[59],times[107]])
		print(label," end ",Engine.get_frames_drawn()," sources ",world.ground.surf._used)
	world.queue_free()
	for i in 8: await process_frame
	quit()
