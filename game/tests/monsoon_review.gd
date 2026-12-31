extends "res://tests/jinglan_photo.gd"
## Live vegetation, using the same terrain heights and streaming as the player.
const MONSOON := [
	["gate",0,Vector3(6.1,1.68,524.5),Vector3(20.,2.1,536.),55.,0],
	["bank",0,Vector3(83.,1.72,927.),Vector3(45.,7.,902.),60.,0],
	["approach",0,Vector3(15.,1.7,897.),Vector3(38.,3.,905.),58.,0],
	["grove",0,Vector3(30.,1.7,900.),Vector3(39.,2.6,905.),61.,0],
	["branch",0,Vector3(36.,1.75,902.),Vector3(43.,7.,907.),64.,0],
	["trunk",0,Vector3(40.,1.7,905.),Vector3(43.,3.,907.),56.,0],
	["shade",0,Vector3(36,.41,903.35),Vector3(37,.25,904.3),49.,0],
	["stream",0,Vector3(67.,1.5,926.),Vector3(51.,3.2,913.),61.,0],
	["valley",0,Vector3(40.1,13.,942.),Vector3(58.,7.2,888.),61.,0],
	["road",0,Vector3(17.,1.7,911.),Vector3(4.,2.1,847.),56.,0],
	["shoot",0,Vector3(-46.37,7.12,807.18),Vector3(-49.8,6.51,805.9),43.,0],
	["hardwood",0,Vector3(-42.23,2.31,806.98),Vector3(-49.83,5.66,805.87),61.,0]
]
const LAMINA := [
	["shield",0,Vector3(36.05,1.62,903.21),Vector3(37.5,1.33,904.73),50.,0],
	["rib",0,Vector3(36.41,2.41,904.21),Vector3(37.5,1.22,904.86),43.,0],
	["sail",0,Vector3(35.18,2.51,904.76),Vector3(35.,1.48,904.6),63.,0],
	["calathea",0,Vector3(37.82,1.41,903.34),Vector3(37.92,.54,903.93),50.,0],
	["bracts",0,Vector3(38.46,1.11,903.28),Vector3(38.96,.73,904.63),53.,0],
	["slope",0,Vector3(46.,1.74,914.6),Vector3(35.2,1.97,903.),56.,0],
	["mist",0,Vector3(24.,1.74,901.2),Vector3(40.5,3.56,906.2),58.,3],
	["trail",0,Vector3(32.1,1.68,910.3),Vector3(43.,2.64,904.),54.,0],
	["glade",0,Vector3(30.5,1.81,905.),Vector3(34.9,1.58,904.6),57.,0],
	["leaf",0,Vector3(38.03,1.42,903.28),Vector3(37.81,.57,903.92),35.,0],
	["ribs",0,Vector3(24.30,2.26,901.34),Vector3(24.24,1.67,901.63),44.,3],
	["low",0,Vector3(33.,.56,903.3),Vector3(36.,.63,905.),52.,0],
	["hanging",0,Vector3(46.5,1.74,913.5),Vector3(42.95,5.6,907.),55.,0],
	["backlit",0,Vector3(40.5,1.54,912.3),Vector3(41.7,2.4,912.),62.,0],
	["fronds",0,Vector3(29.8,1.6,900.3),Vector3(31.,1.32,898.),53.,0],
	["cathedral",0,Vector3(33.1,1.64,897.),Vector3(43.,5.82,907.),60.,0],
	["riverbank",0,Vector3(73.3,2.95,931.),Vector3(48.,5.,915.),56.,0],
]

# The large plants grow only in sheltered depressions now. Keep the old
# comparisons, then examine the surviving specimens at their new scale.
const STAND := [
	["petiole",0,Vector3(36.63,.70,904.41),Vector3(37.43,.6,904.89),48.,0],
	["pulvinus",0,Vector3(37.6,.89,903.14),Vector3(38.,1.12,904.15),43.,0],
	["shield_top",0,Vector3(37.87,1.54,903.42),Vector3(37.69,1.01,904.43),47.,0],
	["bank_lily",0,Vector3(62.11,1.62,923.01),Vector3(67.,1.62,927.03),59.,0],
	["sheath",0,Vector3(57.42,1.14,934.18),Vector3(58.,1.04,935.),49.,0],
	["paddle",0,Vector3(60.41,1.62,932.38),Vector3(58.,2.3,935.),57.,0],
	["ford",0,Vector3(87.,2.3,937.),Vector3(66.,3.1,918.),59.,0],
	["fern_path",0,Vector3(39.,1.4,910.5),Vector3(49.1,1.84,917.),54.,0],
	["lit",0,Vector3(45.3,1.5,910.),Vector3(43.,4.8,907.),56.,0],
	["pale",0,Vector3(29.,1.7,904.),Vector3(43.,3.62,906.),58.,3],
	["wood",0,Vector3(44.06,1.55,906.32),Vector3(42.87,2.34,907.13),50.,0],
	["seam",0,Vector3(37.26,.31,904.41),Vector3(37.47,.32,904.9),52.,0],
	["sleeve",0,Vector3(58.7,1.1,935.64),Vector3(58.,1.39,935.),50.,0],
	["twig",0,Vector3(45.2,2.71,909.17),Vector3(42.2,5.7,906.5),56.,0],
	["arch",0,Vector3(45.2,1.7,905.0),Vector3(42.9,8.7,907.7),71.,0],
	["filigree",0,Vector3(38.25,1.26,903.54),Vector3(37.85,.83,904.1),39.,0],
	["nightwatch",0,Vector3(31.,1.7,902.),Vector3(43.,3.37,907.),59.,2],
]
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var entry := preload("res://worlds/jing/jinglan.tscn")
	if "fp" in args: entry=preload("res://worlds/jing/jinglan_photo.tscn")
	world=entry.instantiate()
	world.headless=true
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	world.overlay.hide()
	world.set_process(false)
	root.add_child(camera)
	camera.far=5100.
	camera.near=.06
	camera.current=true
	timing=true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	var tag := "before" if "tag=before" in args else "after"
	var folder := "canopy" if "canopy" in args else "monsoon"
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/"+folder+"/"+tag+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	nature_folder="monsoon"
	var frames := MONSOON.duplicate()
	if "details" in args: frames+=LAMINA
	if "details" in args and "canopy" in args: frames+=STAND
	if "specimens" in args: frames=LAMINA
	if "timing" in args: frames.append_array(MONSOON)
	for view in frames:
		if "pick" in args and view[0] not in args: continue
		await shoot(tag,view)
		if "timing" in args: continue
		var err:=root.get_texture().get_image().save_jpg(dir+view[0]+".jpg",.97)
		if err: faults+=1
	world.queue_free()
	await process_frame
	await process_frame
	quit(faults)
