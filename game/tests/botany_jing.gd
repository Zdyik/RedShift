extends "res://tests/jinglan_photo.gd"
## Live vegetation, using the same terrain heights and streaming as the player.
const BOTANY := [
	["blade",0,Vector3(-75,.36,808),Vector3(-74.2,.18,808.94),46.,0],
	["straw",0,Vector3(-69,.51,814),Vector3(-68.12,.26,813.16),52.,0],
	["flowers",0,Vector3(41.8,.46,918.6),Vector3(42.2,.21,917.6),52.,0],
	["leaves",0,Vector3(39.1,.64,920.93),Vector3(38.01,.28,920.8),48.,0],
	["shade",0,Vector3(36,.41,903.35),Vector3(37,.25,904.3),49.,0],
	["meadow",0,Vector3(-75,1.41,808),Vector3(-62,1.09,822),60.,0],
	["needle",0,Vector3(46.4,7.85,907.1),Vector3(45.25,8.25,909.15),54.,0],
	["valley",0,Vector3(40.1,13.,942.),Vector3(58.,7.2,888.),61.,0],
	["wetland",0,Vector3(97,1.48,820),Vector3(110,1.24,800),57.,0],
	["edge",0,Vector3(124,.51,831),Vector3(122.77,.35,831.2),52.,0],
	["fern",0,Vector3(13.4,.67,535.2),Vector3(14.2,.35,537.3),49.,0],
	["ridgeview",0,Vector3(103,61.,964.),Vector3(94.,20.,1113.),45.,0],
]
# Supplemental frames use measured root positions from jinglan_botanical.gd.
const SPECIMENS := [
	["nettles",0,Vector3(-32.77,.86,772.52),Vector3(-33.05,.54,771.61),47.,0],
	["nettle_tip",0,Vector3(-12.24,.79,775.59),Vector3(-12.74,.52,775.26),38.,0],
	["dandelion",0,Vector3(95.9,.82,796.03),Vector3(96.17,.21,796.28),37.,0],
	["seedhead",0,Vector3(46.34,.96,786.95),Vector3(45.98,.64,786.12),41.,0],
	["hardwood",0,Vector3(-42.23,2.31,806.98),Vector3(-49.83,5.66,805.87),61.,0],
	["shoot",0,Vector3(-46.37,7.12,807.18),Vector3(-49.8,6.51,805.9),43.,0],
	["spire",0,Vector3(-16.46,1.92,783.22),Vector3(-20.77,6.38,793.68),64.,0],
	["cedar",0,Vector3(-384.14,2.16,1040.45),Vector3(-391.45,2.86,1042.63),62.,0],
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
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/botany/jing_"+tag+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	nature_folder="botany"
	var frames := BOTANY+WOODLAND
	if "details" in args: frames+=SPECIMENS
	if "specimens" in args: frames=SPECIMENS
	for view in frames:
		await shoot(tag,view)
		var err:=root.get_texture().get_image().save_jpg(dir+view[0]+".jpg",.97)
		if err: faults+=1
	world.queue_free()
	await process_frame
	await process_frame
	quit(faults)
