extends SceneTree
## Same scene, same materials and TAA. Alternate only the reflection path.
func _initialize():
	measure.call_deferred()

func measure():
	seed(77601)
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	for i in 35: await RenderingServer.frame_post_draw
	var ch = game.chapter
	var bay = ch.bay
	var cam: Camera3D = ch.ext_cam
	if not root.use_taa or not bay or bay.camera != cam:
		quit(1)
		return
	var hybrid: Compositor = cam.compositor
	var mirror: SubViewport = bay.mirror
	for vp in [root,mirror]:
		RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(),true)
	print("DEVICE ",RenderingServer.get_video_adapter_name()," ",root.size," mirror=",mirror.size)
	for view in ["strut","parked"]:
		if view == "strut": ch.shots.gear(1.5)
		else: ch.shots.parked(.5)
		for enabled in [false,true,true,false]:
			cam.compositor = hybrid if enabled else bay.saved
			ch.env.ssr_enabled = not enabled
			# Keep the regular quality policy active. Detach the mirror reference
			# from the tick while measuring the native path, without freeing its RID.
			bay.mirror = mirror if enabled else null
			if not enabled: mirror.render_target_update_mode = SubViewport.UPDATE_DISABLED
			bay.effect.reset_history()
			var samples := []
			for frame in 50:
				await RenderingServer.frame_post_draw
				if frame < 18: continue
				var main := RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid())
				var extra := RenderingServer.viewport_get_measured_render_time_gpu(mirror.get_viewport_rid()) if enabled else 0.0
				if main <= 0. or (enabled and extra <= 0.) or bay.effect._failed or ch.env.ssr_enabled == enabled or cam.compositor != (hybrid if enabled else bay.saved):
					printerr("Invalid sample ",main," ",extra)
					quit(1)
					return
				samples.append([main,extra])
			print("GPU ",JSON.stringify([view,enabled,samples]))
	bay.mirror = mirror
	cam.compositor = hybrid
	game.queue_free()
	await process_frame
	await process_frame
	quit()
