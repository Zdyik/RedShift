extends "res://tests/brumere_forest_review.gd"
const Check=preload("air_audit.gd")
func run()->void:
	seed(82116)
	output_dir=Check.DIR
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	lens.far=4500.
	lens.near=.06
	root.add_child(lens)
	var failures:=0
	var args:=OS.get_cmdline_user_args()
	for stop in [6,0,8]:
		if "pick" in args and not str(stop) in args:continue
		await start_fixture(stop)
		world.walker.process_mode=Node.PROCESS_MODE_DISABLED
		world.walker.visible=false
		world.overlay.hide()
		var centre:Vector2=world.atlas.stops[stop]
		var tree:=Vector2(2207.117,9.375337)
		var anchor:=Vector3(-world.offset.x,world.atlas.grade(0.),-world.offset.y)
		var pier:=Vector3(Atlas.PIER.x-world.offset.x,0.,Atlas.PIER.y-world.offset.y)
		var poses:={
			6:[
			["wood",ground_point(tree+Vector2(5.,6.),1.72),ground_point(tree,5.2),58.,true],
			["canopy",ground_point(tree+Vector2(-3.,-4.),4.),ground_point(tree,5.8),43.,true],
			["meadow",ground_point(centre+Vector2(-5.,13.),.44),ground_point(centre+Vector2(-4.,13.77),.15),49.,true]],
			0:[
			["arrival",anchor+Vector3(12,2,62),anchor+Vector3(0,10,0),58.,false],
			["shed",anchor+Vector3(21,2,15),anchor+Vector3(17,6,0),58.,true]],
			8:[["pier",pier+Vector3(8.12,1.96,27.35),pier+Vector3(4.75,.06,23.36),58.,false]]
		}
		for item in poses[stop]:
			if "front" in args and "pick" in args and not item[0] in args:continue
			lens.current=true
			lens.look_at_from_position(item[1],item[2])
			lens.fov=item[3]
			world.sky.track(world.offset,world.atlas,lens)
			failures+=await Check.capture(root,lens,"brumere_"+item[0],item[4] and not "still" in args)
	world.queue_free()
	lens.queue_free()
	for frame in 8:await process_frame
	print("BRUMERE AIR ",failures," failures")
	quit(int(failures>0))
