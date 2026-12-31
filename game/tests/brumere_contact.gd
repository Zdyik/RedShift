extends "res://tests/brumere_nature.gd"
## Actual streamed geometry at the regular lighting settings.
func run() -> void:
	if not RenderingServer.get_rendering_device():
		quit(1)
		return
	var folder := "before" if "baseline" in args else "after"
	for tier in ["low","medium"]:
		if "quality="+tier in args: folder = tier
	if "pads" in args: folder = "pads"
	output_dir = ARCHIVE+"contact/"+folder+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near = .041
	lens.far = 4500.
	root.add_child(lens)
	if "patina" in args:
		output_dir = "res://../qa/patina/brume/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
		await site(0)
		await photo("avenue",Vector3(39.5,2.1,88),Vector3(40,6,38),58.)
		await photo("crossroad",Vector3(48,1.62,113),Vector3(40,4,82),65.)
		await photo("wall",Vector3(47.31,1.25,101.19),Vector3(49.7,.46,102.2),52.)
		await photo("skirt",Vector3(47.61,.81,93.12),Vector3(49.80,.27,94.68),48.)
		await photo("teashop",Vector3(47.97,1.6,95.28),Vector3(49.78,1.36,94.81),49.)
		await photo("inserts",Vector3(48.56,.94,95.06),Vector3(49.86,.55,94.87),40.)
		await photo("parlour",Vector3(42.12,5.1,95.79),Vector3(50.,5.51,94.86),40.)
		await photo("apothecary",Vector3(59.48,1.55,32.37),Vector3(59.15,1.37,30.47),48.)
		await photo("cab",Vector3(-25.6,1.78,61.1),Vector3(-30,1.48,66),52.)
		await photo("brass",Vector3(-23.56,1.57,59.98),Vector3(-23.89,1.39,59.33),40.)
		await photo("plaza",Vector3(-25,5,51),Vector3(0,8,23),65.)
		quit(1 if failures else 0)
		return
	if "woods" not in args:
		await site(0)
		if "pads" in args:
			await pad_test()
			# Let the render thread retire the streamed world and its
			# material bindings before shutting down the standalone test.
			world.queue_free()
			for i in 12: await process_frame
			print("BRUMERE CONTACT PAD ",failures," failures")
			quit(1 if failures else 0)
			return
		await photo("skirt",Vector3(47.61,.81,93.12),Vector3(49.80,.27,94.68),48.)
		await photo("lamp_foot",Vector3(45.77,.94,81.13),Vector3(47.15,.31,80),49.)
		await photo("kerb",Vector3(47.04,.69,112.21),Vector3(48.,.22,113.54),50.)
		await photo("east",Vector3(48.31,.92,107.6),Vector3(49.89,.25,104.29),53.)
		await photo("fishplate",Vector3(15.82,.54,3.94),Vector3(16.32,.164,3.17),51.)
		await photo("chair",Vector3(10.08,.85,4.14),Vector3(10.29,.122,3.17),54.)
		await photo("corner",Vector3(44.43,.72,44.72),Vector3(46.27,.12,46.54),49.)
		await photo("curb",Vector3(44.64,.58,65.7),Vector3(46.05,.096,64.45),51.)
		await photo("wall",Vector3(47.31,1.25,101.19),Vector3(49.7,.46,102.2),52.)
		await photo("shop",Vector3(47.28,.71,98.23),Vector3(49.84,.37,96.6),49.)
		await photo("bench_foot",Vector3(26.5,.52,51.22),Vector3(26.98,.2,49.93),43.)
		await photo("tyre",Vector3(-28.72,.46,64.16),Vector3(-29.94,.19,64.87),44.)
		await photo("cab",Vector3(-25.6,1.78,61.1),Vector3(-30,1.48,66),52.)
		await photo("track",Vector3(15.59,.61,.7),Vector3(16.43,.125,1.78),47.)
		await photo("fastener",Vector3(15.33,.55,1.03),Vector3(15.98,.143,1.63),44.)
		await photo("ties",Vector3(17.14,1.45,3.93),Vector3(19.72,.065,2.4),52.)
		await photo("line",Vector3(12.25,1.54,.34),Vector3(19.53,.11,2.35),60.)
		await photo("plaza",Vector3(-25,5,51),Vector3(0,8,23),65.)
		await photo("apothecary",Vector3(59.48,1.55,32.37),Vector3(59.15,1.37,30.47),48.)
		await photo("books",Vector3(112.66,1.5,100.95),Vector3(111.,1.36,101.38),51.)
		await photo("teashop",Vector3(47.97,1.6,95.28),Vector3(49.78,1.36,94.81),49.)
		await photo("telegraph",Vector3(31.98,1.57,143.34),Vector3(30.22,1.32,143.78),50.)
		await photo("platen",Vector3(-23.07,1.71,59.98),Vector3(-23.48,1.65,59.19),43.)
		await photo("brass",Vector3(-23.56,1.57,59.98),Vector3(-23.89,1.39,59.33),40.)
		await photo("sill",Vector3(-22.15,1.54,60.21),Vector3(-23.12,1.27,59.47),41.)
		await photo("bench_end",Vector3(26.26,1.09,50.87),Vector3(26.9,.79,49.88),36.)
		await photo("axle",Vector3(-28.04,.72,64.08),Vector3(-29.7,.71,64.74),44.)
		await photo("rim",Vector3(48.62,1.55,97.13),Vector3(49.76,1.31,97.82),39.)
		if "baseline" not in args:
			await photo("wheel",Vector3(-16.8,.48,68.69),Vector3(-17.45,.159,67.79),37.)
			await photo("saddle",Vector3(-28.38,.36,63.81),Vector3(-29.101,.148,64.51),42.)
			await photo("trolley",Vector3(-17.85,1.52,69.88),Vector3(-18.2,.85,67.36),47.)
			await photo("lantern",Vector3(-17.12,1.404,68.12),Vector3(-17.61,1.172,67.28),39.)
			await photo("studs",Vector3(-18.58,.84,68.59),Vector3(-18.77,.747,67.528),36.)
		await photo("flank",Vector3(-16.26,1.35,68.96),Vector3(-17.98,.831,67.3),44.)
		if "full" in args:
			await site(2)
			await photo("tea_rim",Vector3(-22.85,1.91,95.12),Vector3(-23.04,1.34,95.73),45.)
	await site(6)
	# Use the original survey coordinates even when new gravel is closer.
	await look("roots",Vector2(2223.679, 20.25291)-station,1.14,Vector2(-1.16, -1.67),-.42)
	await look("scree",Vector2(2241.785, 17.20191)-station,1.2,Vector2(-0.46, -0.44),-1.73)
	await look("boulder",Vector2(2241.186, -26.61014)-station,1.53,Vector2(-2.4, -2.9),-.23)
	await look("deadwood",Vector2(2236.123, 31.42567)-station,1.22,Vector2(-1.3, -1.82),-.48)
	await look("stump",Vector2(2214.676, -33.96391)-station,.81,Vector2(0.68, -1.29),-.45)
	await look("root_edge",Vector2(2222.049, 19.83291)-station,.47,Vector2(0.47, -1.25),-.36)
	await look("rock_edge",Vector2(2240.156, -27.76014)-station,.44,Vector2(-1.37, -1.75),-.24)
	await look("stone",Vector2(2176.749, 51.08651)-station,.86,Vector2(1.68, -0.91),-.31)
	await look("windfall",Vector2(2233.513, 28.53568)-station,.56,Vector2(1.31, 1.07),-.24)
	await look("verge",Vector2(-26.,64.),.61,Vector2(1.,-.55),-.47)
	if "walk" in args: await walk(Vector2(0.,1.),Vector2(-1.,0.))
	if "probe" in args and world.ground.contacts.enabled:
		await check_contacts()
	print("BRUMERE CONTACT ",failures," failures")
	quit(1 if failures else 0)

func check_contacts() -> void:
	var field = world.ground.contacts
	var labels := {}
	var cells := 0
	for key: Vector3i in world.ground.tiles:
		if key.z!=96: continue
		var page: Image = field.pages.get_layer_data(field.slot(key))
		if not page: failures += 1; continue
		var here := page.get_pixel(63,0)
		if here.b!=1. or here.r!=key.x or here.g!=key.y: failures += 1; continue
		for j in 52:
			for i in 52:
				var list := page.get_pixel(i,j)
				if list.r==0.: continue
				cells += 1
				var id := int(list.r)-1
				var obj := page.get_pixel(3*(id%20),52+int(id/20))
				labels[int(obj.a)] = true
	print("Contact layers ",labels.size()," populated cells ",cells)
	if cells<100 or labels.size()<8: failures += 1
	var pos := Vector2(2223.679,20.25291)-station
	var view := Vector2(-1.16,-1.67)
	world.ground.surface.set_shader_parameter("fine_contacts",false)
	await look("unmasked",pos,1.14,view,-.42)
	world.ground.surface.set_shader_parameter("fine_contacts",true)
	await look("masked",pos,1.14,view,-.42)
	world._rebase(world.offset+Vector2(512.,0.))
	await look("rebased",pos,1.14,view,-.42)

# Read back identical views with and without the receiving-plane contact
# materials. Leave the lights, geometry and the regular SSAO untouched.
func pad_test() -> void:
	var draws := []
	for node in world.district.find_children("*","MultiMeshInstance3D",true,false):
		var mat = node.material_override
		if mat is ShaderMaterial and mat.shader and mat.shader.resource_path.get_file() in ["occlusion.gdshader","counter_contact.gdshader"]:
			draws.append(node)
	print("Pad batches ",draws.size())
	for enabled in [true,false]:
		for node in draws: node.visible = enabled
		var suffix := "_on" if enabled else "_off"
		await photo("wheel"+suffix,Vector3(-16.8,.48,68.69),Vector3(-17.45,.159,67.79),37.)
		await photo("saddle"+suffix,Vector3(-28.38,.36,63.81),Vector3(-29.101,.148,64.51),42.)
		await photo("bench"+suffix,Vector3(26.5,.52,51.22),Vector3(26.98,.2,49.93),43.)
		await photo("bell"+suffix,Vector3(-23.56,1.57,59.98),Vector3(-23.89,1.39,59.33),40.)
	for node in draws: node.visible = true
