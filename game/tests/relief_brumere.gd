extends "res://tests/brumere_nature.gd"
## Normal streamed station, railway bridge and scanned outcrops.
func run()->void:
	seed(80641)
	lens.far=4500.
	lens.near=.044
	root.add_child(lens)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var current_id:=-1
	for row in [
		[0,"slate",Vector3(32.4,25.21,25.52),Vector3(29.3,24.9,21.4),49.],
		[0,"spire",Vector3(37.,28.6,33.2),Vector3(29.3,27.,20.),42.],
		[0,"gas",Vector3(9.96,5.92,78.34),Vector3(9.,6.36,76.),45.],
		[0,"brass",Vector3(-23.56,1.57,59.98),Vector3(-23.89,1.39,59.33),40.],
		[0,"rail",Vector3(28.48,1.62,86.37),Vector3(29.02,1.46,87.12),47.],
		[0,"bench",Vector3(26.26,1.09,50.87),Vector3(26.9,.79,49.88),36.],
		[5,"guard",Vector3(13.2,1.54,4.55),Vector3(15.53,1.01,5.67),47.],
		[5,"lamp",Vector3(14.36,3.03,4.78),Vector3(16.,3.07,5.67),35.],
		[5,"arch",Vector3(11.2,-4.83,17.6),Vector3(7.2,-3.38,4.42),46.],
		[5,"joint",Vector3(13.13,-2.26,8.82),Vector3(12.,-2.51,4.4),40.],
		[5,"span",Vector3(-5.7,-8.,34.),Vector3(5.,-4.,4.),51.],
		[6,"boulder",Vector2(2241.186,-26.61014),1.53,Vector2(-2.4,-2.9),-.23],
		[6,"rock_edge",Vector2(2240.156,-27.76014),.44,Vector2(-1.37,-1.75),-.24],
		[6,"stone",Vector2(2176.749,51.08651),.86,Vector2(1.68,-.91),-.31]]:
		if "pick" in args and row[1] not in args:continue
		if current_id!=row[0]:
			current_id=row[0]
			await site(current_id)
			if not world.sky.environment.sdfgi_enabled:
				printerr("FAIL high quality SDFGI required")
				quit(1)
				return
		if current_id==6:
			place(row[2]-station,row[3],row[4],row[5])
			lens.fov=62.
		else:
			var center:Vector2=Atlas.CITIES[0] if current_id==0 else station
			var d:Vector2=center-world.offset
			var pin:=Vector3(d.x,world.atlas.grade(center.y),d.y)
			if current_id==5:pin.z-=5.
			lens.position=pin+row[2]
			lens.look_at(pin+row[3])
			lens.fov=row[4]
		lens.reset_physics_interpolation()
		world.sky.track(world.offset,world.atlas,lens)
		failures+=await preload("relief_capture.gd").save(root,"brumere_"+row[1])
	world.queue_free()
	lens.queue_free()
	for i in 6:await process_frame
	quit(failures)
