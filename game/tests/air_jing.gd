extends "res://tests/jinglan_photo.gd"
const Check=preload("air_audit.gd")
func run()->void:
	seed(80641)
	world=preload("res://worlds/jing/jinglan.tscn").instantiate()
	world.headless=true
	world.photo=true
	root.add_child(world)
	world.set_process_input(false)
	world.set_physics_process(false)
	world.walker.hide()
	world.overlay.hide()
	world.set_process(false)
	root.add_child(camera)
	camera.far=5100.
	camera.near=.06
	camera.current=true
	timing=true
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	for item in [
		["setts",0,Vector3(-5,.51,409),Vector3(-5.6,.12,406.3),54.,0,false],
		["street",0,Vector3(-5,1.75,409),Vector3(-12,4.3,382),57.,0,false],
		["arch",0,Vector3(1.5,1.76,468.),Vector3(-3.,6.,451.),58.,1,false],
		["ridge",3,Vector3(-310,154,334),Vector3(0,0,-60),63.,0,false],
		["fig",0,Vector3(37.,1.67,903.),Vector3(48.,5.2,906.),58.,0,true],
		["fern",0,Vector3(36.,1.39,907.),Vector3(48.3,2.9,908.),48.,0,true],
		["grass",0,Vector3(29.,1.33,904.2),Vector3(30.,.2,902.),52.,0,true],
		["market",0,Vector3(1.5,1.76,478.),Vector3(-3.,6.,461.),58.,1,false],
		["bough",0,Vector3(12.9,1.46,527.3),Vector3(16.8,2.,531.6),58.,0,true],
		["port",1,Vector3(76.,-1.65,646.),Vector3(92.,-.7,658.),57.,1,false],
		["pennant",1,Vector3(132.38,4.43,579.18),Vector3(134.,4.16,573.),45.,0,true],
		["pendant",5,Vector3(-135.1,3.42,144.12),Vector3(-135.,3.16,141.93),41.,0,true],
		["wish",5,Vector3(-141.,2.3,151.),Vector3(-134.,5.9,138.),62.,0,true]]:
		var args:=OS.get_cmdline_user_args()
		if item[0]=="setts" and not "impacts" in args:continue
		if item[0] in ["street","ridge","arch"] and not "climate" in args:continue
		if "pick" in args and not item[0] in args:continue
		nature_folder="forest" if item[0] in ["fig","fern","grass","bough"] else ""
		await shoot("air",item)
		var sweep:=Vector3.INF
		if item[0]=="grass":
			sweep=camera.position-camera.basis.z*2.38
			sweep.y=world.ground.height(Vector2(sweep.x,sweep.z)+world.offset)
		faults+=await Check.capture(root,camera,"jing_"+item[0],item[6] and not "still" in args,sweep)
	world.queue_free()
	for i in 8:await process_frame
	print("JING AIR ",faults," failures")
	quit(int(faults>0))
