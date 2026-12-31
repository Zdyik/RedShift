extends "res://tests/brumere_forest_review.gd"
## Match the railway tree and examine the same boughs from several distances.
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	output_dir="res://../qa/evidence/reach/"+("before/" if "old" in args else "after/")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	lens.far=4500.
	lens.near=.06
	root.add_child(lens)
	await start_fixture(6)
	if not valid_site():return
	var tree:=Vector2(2207.117,9.375337)
	print("LENS ",root.size," base ",tree," actual ",closest_plant(world.atlas.stops[6],false))
	for row in [
		["wood",3.4,6.3,1.68,0.,0.,2.9,62.],
		["leaflight",3.4,6.3,1.68,-1.,.46,5.35,26.],
		["bough",2.2,4.1,4.,-1.,.46,5.35,27.],
		["silk",-.23,2.96,2.82,.6,0.,5.8,47.],
		["spray",-3.,2.3,4.2,-1.1,1.,5.6,37.],
		["drape",4.9,.7,4.6,1.,0.,5.3,30.],
		["sunward",-3.,-4.,4.,0.,0.,5.8,43.],
		["rays",5.,3.,2.,.3,1.,6.6,34.],
		["leaves",3.4,6.3,1.68,2.,-.8,5.1,25.],
		["gold",6.,12.,2.3,0.,0.,5.8,40.],
		["crown18",10.,15.,4.,0.,0.,6.6,25.],
		["crown32",17.,27.,5.4,0.,0.,6.9,16.],
		["crown57",29.,49.,6.,0.,0.,7.,10.],
		["across",3.4,6.3,1.68,-5.,-28.,7.2,21.],
		["stands",3.4,6.3,1.68,-7.,-37.,6.2,36.],
		["lowview",1.,3.5,1.8,1.,.5,5.9,41.],
	]:
		if "pick" in args and row[0] not in args: continue
		await survey(row[0],tree+Vector2(row[1],row[2]),row[3],tree+Vector2(row[4],row[5]),row[6],row[7])
	world.queue_free()
	lens.queue_free()
	for f in 8:await process_frame
	print("RAIL CANOPY REVIEW OK")
	quit()
