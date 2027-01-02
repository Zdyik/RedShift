extends "res://tests/brumere_machinery.gd"
## Matched perspectives in survey coordinates, with no capture-time grading.
func collection()->String:
	return "minster"

func details()->void:
	pass

func towers(_city_name:String)->void:
	pass

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var tag := "before" if "baseline" in args else ("low" if "quality=low" in args else "after")
	output_dir=ARCHIVE+collection()+"/"+tag+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output_dir))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	lens.near=.035
	lens.far=4500.
	root.add_child(lens)
	await start_fixture(0)
	await photo("procession",Vector3(-3,1.72,71),Vector3(0,30,145),58.)
	await photo("west",Vector3(-31,1.78,83),Vector3(2,30,146),59.)
	await photo("crossing",Vector3(37,1.76,114),Vector3(0,24,149),65.)
	await photo("close",Vector3(-4,1.76,121),Vector3(0,14,141),64.)
	await photo("rose",Vector3(8,20,124),Vector3(0,21,141),49.)
	await photo("elevation",Vector3(47,36,103),Vector3(0,32,165),67.)
	await photo("spire",Vector3(38,55,119),Vector3(8,52,151),51.)
	await photo("avenue",Vector3(36.9,1.81,168),Vector3(47,12,84),51.)
	await photo("street",Vector3(39,1.77,132),Vector3(54,14,87),51.)
	await photo("gable",Vector3(23,21,139),Vector3(65,26,83),39.)
	await photo("tiles",Vector3(33,37,121),Vector3(68,29,84),43.)
	await photo("skyline",Vector3(6,43,65),Vector3(104,28,247),44.)
	await photo("steam",Vector3(41,26,153),Vector3(5,40,-28),47.)
	await photo("walk",Vector3(35,1.7,66),Vector3(33.1,1.36,84),51.)
	await photo("square",Vector3(-8,1.8,86),Vector3(1,22,-9),53.)
	if "quick" not in args: await sample_frames()
	await photo("front",Vector3(28,1.52,124),Vector3(12,1.57,129.9),47.)
	await photo("posts",Vector3(18,1.39,125.6),Vector3(17.1,1.31,129),43.)
	await photo("openwork",Vector3(19.7,1.4,127.56),Vector3(19.18,1.29,129),44.)
	await photo("pavement",Vector3(33,1.73,132.5),Vector3(30.42,1.69,149),48.)
	await photo("flying",Vector3(39,1.67,167),Vector3(5,23,159),59.)
	await photo("apse",Vector3(30,1.78,199),Vector3(2,21,168),63.)
	await photo("lantern",Vector3(42,1.6,189),Vector3(36.5,4,140),48.)
	await photo("east",Vector3(-42,2,129),Vector3(-30,8,179),51.)
	await photo("ridge",Vector3(-40,32,127),Vector3(-69,33,165),48.)
	await photo("bell",Vector3(-7,1.6,52),Vector3(3,27,154),47.)
	if tag!="before":
		await photo("doors",Vector3(0,3.58,134),Vector3(0,5.37,141),49.)
		await photo("hinges",Vector3(1.35,3.6,138),Vector3(.2,3.97,141),51.)
		await photo("choir",Vector3(42,22,184),Vector3(8,18,161),58.)
		await photo("carillon",Vector3(28,46,124),Vector3(13,44,145),46.)
		await photo("attics",Vector3(32,43,155),Vector3(57,32,81),44.)
		await photo("panorama",Vector3(79,48,215),Vector3(-32,16,-23),51.)
		await photo("haymarket",Vector3(47,12,126),Vector3(73,28,116),57.)
		await photo("approach",Vector3(18,1.78,68),Vector3(0,31,147),54.)
		await photo("twin",Vector3(4,1.78,63),Vector3(0,31,147),52.)
		await photo("facade",Vector3(-40,28,89),Vector3(2,37,152),62.)
		await photo("railings",Vector3(31.9,1.56,148),Vector3(30.71,1.49,136),45.)
		await photo("scroll",Vector3(45.42,1.4,58.16),Vector3(47.1,1.42,63),52.)
		await photo("westgate",Vector3(-6,1.8,61),Vector3(0,32,146),53.)
		await photo("portico",Vector3(4.8,1.83,127),Vector3(0,8.2,141),59.)
		await photo("garden",Vector3(25.9,1.61,126.87),Vector3(21.28,1.52,129.6),48.)
		await photo("mansards",Vector3(-36,35,138),Vector3(-58,30,183),44.)
		await photo("bays",Vector3(-34,38,101),Vector3(-61,32,35),46.)
		await photo("belford",Vector3(25,2.14,75),Vector3(-1,31,148),58.)
	await details()
	if "quick" not in args:
		for city in range(1,5):
			await start_fixture(city)
			var name:=str(Atlas.NAMES[city]).to_lower()
			await photo(name,Vector3(-22,1.78,74),Vector3(2,30,148),58.)
			await photo(name+"_street",Vector3(39,1.76,136),Vector3(53,14,85),51.)
			await towers(name)
	world.queue_free()
	for i in 3: await process_frame
	quit()
