extends "res://tests/brumere_views.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/brumere_forest_review.gd -- tag=before
## Sample landmarks from the persistent trunk and boulder colliders, independently
## of additions to the understory or distant scenery.

func run() -> void:
	var plants:=load("res://worlds/brumere/woodland.gd") as Script
	if not plants or not plants.can_instantiate() or not RenderingServer.get_rendering_device():
		push_error("Forest capture requires a loaded woodland script and a rendering device")
		lens.free()
		quit(1)
		return
	output_dir="res://../qa/evidence/nature/brumere_"+("before/" if "tag=before" in OS.get_cmdline_user_args() else "after/")
	if "botany" in OS.get_cmdline_user_args(): output_dir=output_dir.replace("/nature/","/botany/")
	if "allworlds" in OS.get_cmdline_user_args(): output_dir=output_dir.replace("/nature/","/maps/")
	if "micro" in OS.get_cmdline_user_args(): output_dir="res://../qa/evidence/micro/after/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.content_scale_size=Vector2i(1600,960)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	lens.far=4500.
	lens.near=.06
	root.add_child(lens)
	await start_fixture(6)
	if not valid_site():return
	var centre:Vector2=world.atlas.stops[6]
	var tree:=closest_plant(centre,false)
	var rock:=closest_plant(centre,true)
	await survey("wood",tree+Vector2(3.4,6.3),1.68,tree,2.9,62.)
	await survey("roots",tree+Vector2(.36,1.97),.95,tree,.38,53.)
	await survey("shale",rock+Vector2(2.,1.6),1.18,rock,.4,53.)
	await survey("meadow",centre+Vector2(-5.,13.),.85,centre+Vector2(3.,19.),.19,58.)
	if "details" in OS.get_cmdline_user_args():
		await survey("spikes",centre+Vector2(-5.,13.),.44,centre+Vector2(-4.,13.77),.15,49.)
	await start_fixture(7)
	if not valid_site():return
	centre=world.atlas.stops[7]
	tree=closest_plant(centre,false)
	await survey("alpine",tree+Vector2(-3.1,7.6),1.66,tree,3.15,60.)
	await survey("ridge",centre+Vector2(125.,167.),166.,centre,36.,52.)
	await survey("pass",centre+Vector2(36.,-42.),30.,centre,6.,60.)
	if "details" in OS.get_cmdline_user_args():
		tree=centre+Vector2(-22.86816,-7.342773)
		await survey("scots",tree+Vector2(.84,9.83),1.44,tree,4.8,62.)
		await start_fixture(8)
		if not valid_site(): return
		tree=world.atlas.stops[8]+Vector2(-18.86955,-23.11914)
		await survey("alder",tree+Vector2(1.8,9.85),1.52,tree,4.3,62.)
	# Drain the final view, including compositor and terrain resource releases.
	world.queue_free()
	lens.queue_free()
	for frame in 8:await process_frame
	print("FOREST REVIEW OK")
	quit()

func valid_site()->bool:
	if not world.arriving and world.ground.flora and not world.ground.tiles.is_empty():
		var vegetation := false
		for tile in world.ground.tiles.values():
			for draw in tile.get_children():
				if draw is MultiMeshInstance3D:
					if not draw.multimesh or not draw.multimesh.mesh:
						push_error("Forest capture aborted because a vegetation mesh failed to load")
						quit(1)
						return false
					vegetation = true
		if vegetation and world.ground.surface.shader and world.ground.surface.get_shader_parameter("meadow"):
			return true
	push_error("Forest capture aborted because vegetation or the ground material did not load")
	quit(1)
	return false

func closest_plant(where:Vector2,boulder:bool)->Vector2:
	var best:=INF
	var found:=where
	for key:Vector3i in world.ground.tiles:
		if key.z!=96:continue
		for body in world.ground.tiles[key].get_children():
			if not body is StaticBody3D:continue
			for col:CollisionShape3D in body.get_children():
				if not col.shape is CylinderShape3D:continue
				if (col.shape.radius>.46)!=boulder:continue
				var p:Vector2=world.offset+Vector2(col.global_position.x,col.global_position.z)
				var d:=p.distance_squared_to(where)
				if d<best:
					found=p
					best=d
	print("landmark ",found," from ",where)
	return found

func ground_point(p:Vector2,above:float)->Vector3:
	var h:float=world.atlas.sample(p).x
	return Vector3(p.x-world.offset.x,h+above,p.y-world.offset.y)

func survey(id:String,eye:Vector2,h:float,focus:Vector2,target:float,fov:float):
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	world.overlay.visible=false
	lens.position=ground_point(eye,h)
	lens.look_at(ground_point(focus,target))
	lens.fov=fov
	lens.current=true
	var times:=[]
	for i in 54:
		await RenderingServer.frame_post_draw
		if i>=14:times.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	times.sort()
	print("SURF ",id," ",times[20]," ",times[37]," ",int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))," ",int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	if root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path(output_dir+id+".jpg"),.97)!=OK:
		quit(1)
