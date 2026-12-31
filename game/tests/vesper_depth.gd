extends "res://tests/vesper_panorama.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_depth.gd -- review tag=after motion
## Keep the same window in the centre as the eye moves parallel to the glass.
const DEPTH_VIEWS := [
	# Family, label, district, side of centre, perpendicular distance, travel each way.
	[1,"ocean",0,-1.,5.5,4.4],
	[5,"atrium",0,1.,8.4,6.4],
	[2,"orchid",3,1.,5.5,4.4],
	[3,"glasshouse",4,1.,5.5,4.4],
	[0,"traditional",0,1.,3.6,2.7],
]
const FRAME_COUNT := 45

func _slide(lens: Camera3D,aim: Vector3,front: Vector3,travel: Vector3) -> bool:
	# The first view was held still by _record. Keep temporal history for
	# the subsequent frames, one viewport read per rendered image.
	for i in FRAME_COUNT:
		var t := float(i)/float(FRAME_COUNT-1)
		lens.look_at_from_position(front+travel*(2.*t-1.),aim)
		await RenderingServer.frame_post_draw
		var path := output+"ocean_%03d.png"%i
		if root.get_camera_3d()!=lens or root.get_texture().get_image().save_png(path)!=OK:
			push_error("Cannot capture "+path)
			return false
		await process_frame
	return true

func _window(row: Array,lot: Array,film: bool) -> bool:
	var cell: Vector2i = lot[1]
	var corner: int = lot[2]
	var plot: Architecture.Plot = lot[3]
	var aim := Plan.offset(cell-city.origin)+Access.centre(corner)
	var face := Vector3.RIGHT if corner&1 else Vector3.LEFT
	var setback := plot.width*.5
	var span := plot.depth
	var height := 14.
	# Actual dimensions of the first exposed slab in Architecture._skyline.
	if plot.kind==2:
		face = Vector3.BACK if corner&2 else Vector3.FORWARD
		setback = plot.depth*.5
		span = plot.width*.67
	elif plot.kind==4:
		var style := floori(plot.width*23.)%3
		var facing := signf(plot.side.x+plot.side.z)
		span -= 2. if style==0 else 7.
		setback -= 1. if style==0 else 3.5
		if style==1: aim.x += facing*3.7
		if style==2:
			aim += Vector3(2.9,0.,4.1)*facing
			face = Vector3.RIGHT*facing
		var steps := mini(6,2+floori(plot.stories*.11))
		height = minf(height,4.*floorf(float(plot.stories)/steps)-2.)
	elif plot.kind==5:
		height = minf(height,4.*floorf(plot.stories*.5)-2.)
	if row[0]==5:
		var weather: float = Architecture.EXPOSURE[Plan.district(cell)]+.42*float(hash(Vector3i(cell.x,cell.y,231+corner)) & 255)/255.
		height = 4.+8.*posmod(-floori(weather*123.),4)
	var pitch: float = [3.76,5.3,2.97,3.76,3.76,3.26][plot.kind] if row[0]==0 else 16.8
	var count := maxi(1,roundi(span/pitch))
	var right := Vector3.UP.cross(face)
	# Pick the middle bay, or one of the inner pair on an even elevation.
	var across: float = row[3]*span*.5/count if count%2==0 else 0.
	aim += face*setback+Vector3.UP*(plot.deck+height)+right*across
	var front: Vector3 = aim+face*row[4]
	var travel: Vector3 = right*row[5]
	city._aerial(true)
	var lens: Camera3D = city.overlook
	lens.fov = 55.
	print("DEPTH ",row[1]," ",Access.address(cell,corner)," kind=",plot.kind," aim=",aim)
	for angle in ["left","center","right","low"]:
		var eye := front
		match angle:
			"left": eye -= travel
			"right": eye += travel
			"low": eye -= Vector3.UP*row[4]*.68
		lens.look_at_from_position(eye,aim)
		await _record(row[1]+"_"+angle,lens)
		if film and row[0]==1 and angle=="left":
			if not await _slide(lens,aim,front,travel): return false
	return true

func _run() -> void:
	seed(83041)
	Engine.max_fps = 0
	var args := OS.get_cmdline_user_args()
	slot = "before" if "tag=before" in args else "after"
	output = ProjectSettings.globalize_path("res://../qa/evidence/town_facades/vesper_"+slot+"/")
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		push_error("Cannot create "+output)
		quit(1)
		return
	vp = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city = load("res://scenes/vesper.tscn").instantiate()
	city.review_quality = 2
	root.add_child(city)
	p = city.player
	await _settle()
	_key(KEY_H)
	for row in DEPTH_VIEWS:
		var lot := _locate(row[0],row[2])
		if lot.is_empty():
			push_error("Missing private tower for "+row[1])
			quit(1)
			return
		if city.origin!=lot[0]:
			city.arrive(lot[0])
			await _settle()
		if not await _window(row,lot,"motion" in args):
			quit(1)
			return
	RenderingServer.viewport_set_measure_render_time(vp,false)
	city.queue_free()
	for i in 12: await process_frame
	print("VESPER DEPTH OK")
	quit()
