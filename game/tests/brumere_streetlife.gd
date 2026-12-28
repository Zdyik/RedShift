extends "res://tests/brumere_views.gd"
## New prop closeups, then a walk from the forecourt onto the high street.
var errors := 0

func require(test: bool, detail: String) -> void:
	if test: return
	errors += 1
	printerr("FAIL ",detail)

func run() -> void:
	if not audit_forms and "craft" not in OS.get_cmdline_user_args():
		output_dir = ARCHIVE+"streetlife/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	if not RenderingServer.get_rendering_device():
		quit(1)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.far = 4500.
	lens.near = .05
	root.add_child(lens)
	if "coast" in OS.get_cmdline_user_args():
		await coast()
		quit(1 if errors else 0)
		return
	await start_fixture(0)
	var goods: Dictionary = world.district.palette
	for kind in ["case","trunk","chest","basket"]:
		var mesh: Mesh = goods.meshes.get(kind)
		require(mesh!=null and mesh.get_surface_count()==1 and mesh.get_aabb().size.x>.35,kind)
		require(goods.get(kind) is BaseMaterial3D,kind+" PBR")
	require(world.find_children("Travellers","Node3D",true,false).size()==1,"Forecourt passenger placeholders")
	require(goods.meridian.get_shader_parameter("parallax")==bool(world.sky.quality==2),"Paving quality")
	await grab("arrival")
	await photo("parcels",Vector3(-16.82,1.33,69.78),Vector3(-18.24,.88,67.3),43.)
	await photo("baggage",Vector3(-17.19,1.79,68.01),Vector3(-17.82,1.19,67.24),39.)
	await photo("forecourt",Vector3(-21.45,1.59,70.41),Vector3(-15.17,2.1,61.3),51.)
	await photo("paving",Vector3(2.4,1.67,69.7),Vector3(-.1,.06,65.5),53.)
	await photo("cobbles",Vector3(40.5,1.15,92.63),Vector3(40.64,.3,89.5),51.)
	await photo("ironwork",Vector3(40.35,1.04,89.65),Vector3(40.5,.01,88.6),48.)
	await photo("midstreet",Vector3(36.72,1.64,72.),Vector3(39.,7.32,33.),47.)
	await photo("avenue",Vector3(39.5,2.1,88),Vector3(39.5,7,38),58.)
	await photo("corner",Vector3(-35.3,1.66,98.3),Vector3(7.,10.9,22.),39.)
	await photo("waiting",Vector3(-26.52,1.36,60.86),Vector3(-29.68,1.67,66.),42.)
	await photo("driver_wide",Vector3(-28.83,2.08,65.03),Vector3(-29.92,1.66,64.19),48.)
	await photo("teashop",Vector3(47.97,1.6,95.28),Vector3(49.78,1.36,94.81),49.)
	await photo("display",Vector3(48.08,1.59,92.98),Vector3(49.69,1.34,94.9),52.)
	await photo("glazier",Vector3(47.55,1.58,99.70),Vector3(49.93,1.26,101.34),53.)
	await photo("roofs",Vector3(46,41,93),Vector3(80,13,25),55.)
	if not "short" in OS.get_cmdline_user_args():
		for id in 5:
			if id!=0: await start_fixture(id)
			await photo("houses_%d"%id,Vector3(-40.,2.,98.),Vector3(-54.,11,61.),59.)
			# The streaming centre follows the traveller, not the test camera.
			world.walker.position += Vector3(38.,0.,-143.)
			world._plan(world.at())
			for step in 300:
				if world.district.pending.is_empty() and world.ground.pending.is_empty(): break
				world._stream(24000)
				await process_frame
			var block: Node3D = world.district.active.get(Vector4i(1,id,0,-1))
			require(block and block.get_meta("lod")==0,"Approach detail missing in city %d"%id)
			await photo("walk_%d"%id,Vector3(38.,1.62,-58.),Vector3(42,7.3,-98.),54.)
		await coast()
	print("BRUMERE STREETLIFE ",errors," failures")
	quit(1 if errors else 0)

func coast() -> void:
	await start_fixture(8)
	require(world.find_children("Travellers","Node3D",true,false).is_empty(),"Station crowd remained on coast")
	await photo("dockside",Vector3(2.24,1.96,69.65),Vector3(3.72,1.56,71.56),49.)
	lens.near = .12
	await photo("beacon",Vector3(-48,12,58),Vector3(0,17,113),57.)
	await photo("wild_8",Vector3(138,124,195),Vector3(0,2,-12),56.)
