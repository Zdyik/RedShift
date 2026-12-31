extends "res://tests/vesper_blocks.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_trim.gd -- review tag=after
func _run() -> void:
	seed(83041)
	Engine.max_fps=0
	slot="before" if "tag=before" in OS.get_cmdline_user_args() else "after"
	var edges:="edges" in OS.get_cmdline_user_args()
	output=ProjectSettings.globalize_path("res://../qa/evidence/"+("relief2/" if "relief2" in OS.get_cmdline_user_args() else "edge_craft/" if edges else "facade_trim/")+slot+"/")
	if "ad" in OS.get_cmdline_user_args():output=ProjectSettings.globalize_path("res://../qa/evidence/ad/vesper/")
	if "bc" in OS.get_cmdline_user_args():output=ProjectSettings.globalize_path("res://../qa/evidence/bc/vesper/")
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	await _district(1)
	var cell:=Vector2i(-117,81)
	var plot=city.street.towers._design(cell,Plan.district(cell),0)
	await _inspect(VIEWS[2],[city.origin,cell,0,plot])
	var aim:Vector3=Plan.offset(cell-city.origin)+Access.centre(0)+Vector3.LEFT*(plot.width*.5)
	aim.y=plot.deck+12.55
	var pitch:float=plot.depth/roundf(plot.depth/5.3)
	if roundi(plot.depth/5.3)%2:aim.z+=pitch*.5
	await _view("kiln",aim+Vector3(-3.1,1.54,4.3),aim,58.)
	if edges:
		var site:=Plan.offset(cell-city.origin)+Access.centre(0)
		aim=site+Vector3(-plot.width*.5,plot.deck+12.55,-plot.depth*.5)
		await _view("vesper_corner",aim+Vector3(-3.1,1.54,-4.3),aim,58.)
		aim=site+Vector3(-Architecture.PODIUM*.5,17.,-Architecture.PODIUM*.5)
		await _view("vesper_base",aim+Vector3(-6.,-2.,-2.),aim,55.)
	await _district(3)
	var wall:=_wall(5)
	var front: Vector3=wall[1]
	aim=wall[0]
	await _view("terraces",aim+front*8.-front.cross(Vector3.UP)*9.+Vector3.UP*1.3,aim,51.)
	await _district(2)
	await _view("glazing",Vector3(0.,108.,0.),Vector3(-455.,109.,-134.),59.)
	await _frame_views()
	RenderingServer.viewport_set_measure_render_time(vp,false)
	city.queue_free()
	for i in 12:await process_frame
	print("VESPER TRIM OK")
	quit()
