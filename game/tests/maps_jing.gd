extends "res://tests/jinglan_photo.gd"
## Allworlds camera set. Reuses the live planet entry and its real streamed districts.
const LOCAL := [
	["canes",0,Vector3(49.8,3.35,911.3),Vector3(45.25,6.9,909.15),54.,0],
	["caneleaf",0,Vector3(46.4,7.85,907.1),Vector3(45.25,8.25,909.15),54.,0],
	["node",0,Vector3(46.5,2.95,909.65),Vector3(45.27,3.4,909.1),39.,0],
	["wish",5,Vector3(-141,2.3,151),Vector3(-134,5.9,138),66.,0],
	["pink",5,Vector3(-163,19.2,168),Vector3(-134,17.,138),48.,0],
	["branch",5,Vector3(-155,15.1,152),Vector3(-138,16.8,139),36.,0],
	["clearing",5,Vector3(-142,.74,144),Vector3(-139,.57,139),55.,0],
	["gatewalk",5,Vector3(-116,1.5,124),Vector3(-130,2.17,132),59.,0],
	["spring",0,Vector3(-115,SKY_DECK+3.15,323),Vector3(-124.4,SKY_DECK+0.2,325.46),54.,0],
	["isle",0,Vector3(-110,SKY_DECK+1.53,323.8),Vector3(-103,SKY_DECK+1.2,326.35),58.,0],
	["wing",0,Vector3(-43,SKY_DECK+1.4,317),Vector3(-53,SKY_DECK+1.1,318),62.,0],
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
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/maps/jing_"+tag+"/")
	DirAccess.make_dir_recursive_absolute(dir)
	for view in LOCAL:
		await shoot(tag,view)
		var err:=root.get_texture().get_image().save_jpg(dir+view[0]+".jpg",.97)
		if err: faults+=1
	world.queue_free()
	await process_frame
	await process_frame
	quit(faults)
