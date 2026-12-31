extends "res://tests/brumere_forest_review.gd"

func run()->void:
	seed(80641)
	lens.far=4500.
	lens.near=.06
	root.add_child(lens)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	await start_fixture(6)
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.walker.visible=false
	world.overlay.hide()
	lens.current=true
	var tree:=Vector2(2207.117,9.375337)
	var picks:=OS.get_cmdline_user_args()
	var failures:=0
	for row in [
		["sunward",-3.,-4.,4.,0.,0.,5.8,43.],
		["pair",12.,4.6,7.9,12.25,10.,10.65,48.],
		["gap",10.4,8.25,10.12,14.18,10.43,10.35,36.],
		["grove",8.,-1.,5.,12.,10.3,10.5,35.],
		["stands",3.4,6.3,1.68,-7.,-37.,6.2,36.],
		["foot",1.5,1.18,.64,0.,0.,.18,52.],
		["roots",16.562,10.878,1.14,15.402,9.208,.2,54.],
		["edge",14.932,10.458,.47,15.402,9.208,.11,54.]]:
		if "pick" in picks and row[0] not in picks:continue
		lens.position=ground_point(tree+Vector2(row[1],row[2]),row[3])
		lens.look_at(ground_point(tree+Vector2(row[4],row[5]),row[6]))
		lens.fov=row[7]
		world.sky.track(world.offset,world.atlas,lens)
		failures+=await preload("grove_compare.gd").pair(root,world,false,"brumere_"+row[0],row[0] in ["foot","roots","edge"])
	world.queue_free()
	lens.queue_free()
	for i in 8:await process_frame
	quit(failures)
