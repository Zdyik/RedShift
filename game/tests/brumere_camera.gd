extends "res://tests/brumere_views.gd"
## Godot --path game --resolution 1600x900 -s res://tests/brumere_camera.gd
## Check real GPU focus and reflections. These extra angles have no older pair.
var faults := 0

func expect(ok: bool, why: String) -> void:
	if ok: return
	faults += 1
	printerr("FAIL ",why)

func run() -> void:
	if output_dir==ARCHIVE: output_dir = ARCHIVE+"camera/"
	if not RenderingServer.get_rendering_device():
		printerr("A rendering device is required.")
		quit(1)
		return
	var old := root.screen_space_aa
	var taa := root.use_taa
	var aa := root.msaa_3d
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near = .05
	root.add_child(lens)
	await start_fixture(0)
	var high: bool = world.sky.quality==2
	var suffix := ["_low","_medium",""][world.sky.quality] as String
	expect(world.sky.environment.tonemap_mode==Environment.TONE_MAPPER_AGX,"Tone mapping")
	expect((world.sky.camera_attributes!=null)==high,"Camera quality tier")
	await photo("approach"+suffix,Vector3(39.4,1.62,97.4),Vector3(3.4,16.6,19.3),42.)
	expect(not world.sky.lens.dof_blur_far_enabled,"Street unexpectedly defocused")
	var reflection: Array = world.find_children("StationApproach","ReflectionProbe",true,false)
	expect(reflection.size()==int(high),"Plaza probe count")
	await photo("regulator"+suffix,Vector3(-29.16,2.09,64.72),Vector3(-29.86,1.59,64.16),37.)
	if high: print("Near focus ",world.sky.focus," m, strength ",world.sky.lens.dof_blur_amount)
	expect(world.sky.lens.dof_blur_far_enabled==high,"No near subject separation")
	if high:
		await photo("press",Vector3(-22.61,1.75,60.54),Vector3(-23.42,1.55,59.13),33.)
		await photo("clock",Vector3(9.,34.,18.),Vector3(0,40.,-14.),35.)
		await photo("corner",Vector3(-35.3,1.66,98.3),Vector3(7.,10.9,22.),39.)
		await photo("waiting",Vector3(-26.52,1.36,60.86),Vector3(-29.68,1.67,66.),42.)
		await photo("midstreet",Vector3(36.72,1.64,72.),Vector3(39.,7.32,33.),47.)
		await photo("station",Vector3(3.6,1.68,78.1),Vector3(-1.9,15.68,15.6),48.)
		await photo("ironworks",Vector3(17.71,1.63,7.8),Vector3(2.,3.2,-5.),41.)
		await photo("survey_test",Vector3(91.,299.,136.),Vector3(0.,1.,30.),52.)
		expect(not world.sky.lens.dof_blur_far_enabled,"Survey unexpectedly defocused")
		expect(lens.far>4000.,"Survey clipped")
		await start_fixture(7)
		await photo("sleepers",Vector3(-1.48,1.08,1.17),Vector3(.36,.13,-1.),54.)
		await start_fixture(8)
		await photo("quayside",Vector3(-3.6,1.68,21.),Vector3(.3,13.,107.),38.)
		await photo("timber",Vector3(-3.43,1.51,25.),Vector3(-2.84,.04,26.33),50.)
	world.free()
	await process_frame
	expect(root.screen_space_aa==old and root.msaa_3d==aa and root.use_taa==taa,"Viewport settings leaked")
	print("BRUMERE CAMERA ",faults," failures")
	quit(1 if faults else 0)
