extends "res://tests/jing_peaks.gd"
const VIEWS:=[
	["drake",0,Vector3(-4.12,.58,1.04),Vector3(0,.04,1.55),47.,1.62,0],
	["antlers",0,Vector3(-1.,.23,-1.45),Vector3(0,.125,-.57),42.,2.17,0],
	["cloud",0,Vector3(4.25,1.28,-.32),Vector3(0,0,1.83),46.,4.28,1],
	["eagle",1,Vector3(3.2,-.98,-1.93),Vector3(0,.03,.03),38.,3.15,0],
	["feathers",1,Vector3(-2.3,1.09,-1.84),Vector3(0,0,0),44.,1.54,0],
	["bluebird",2,Vector3(4.7,.25,-.42),Vector3(0,.035,.925),38.,1.88,0],
	["train",2,Vector3(-3.54,.49,-1.25),Vector3(0,.025,.88),44.,.71,0]]
func run()->void:
	_stage()
	var args:=OS.get_cmdline_user_args()
	var label:="after" if world.photo else "base"
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_peaks/"+label+"/")
	DirAccess.make_dir_recursive_absolute(d)
	var birds=world.auspices
	birds.set_process(false)
	for row in VIEWS:
		if "pick" in args and row[0] not in args:continue
		var p:=Vector3(-107,375,427)
		await shoot("pose",[row[0],0,p,p+Vector3.FORWARD,41.,row[6]])
		for k in 3:
			for j in birds.batches[k].instance_count:birds.hide_slot(k,j)
		var site:Dictionary=world.atlas.sites[SITES[0]]
		var point:=Vector3(site.pos.x,world.atlas.site_y(site),site.pos.y)+p
		var center:=point-Vector3(world.offset.x,0,world.offset.y)
		var size:float=[4.7,1.22,.95][row[1]]
		var forward:=Vector3(.91,.08,-.51).normalized()
		var local:=Basis.looking_at(forward,Vector3.UP).scaled(Vector3.ONE*size)
		birds.pose(row[1],0,point,forward,.105,size,Color(row[5],.93,.25,1.))
		camera.position=center+local*row[2]
		camera.look_at(center+local*row[3])
		camera.fov=row[4]
		camera.reset_physics_interpolation()
		for j in 23:await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(d+row[0]+".png")!=OK:faults+=1
		print("Captured ",row[0])
	world.queue_free()
	for i in 7:await process_frame
	print("BEASTS ",faults," failures")
	quit(int(faults>0))
