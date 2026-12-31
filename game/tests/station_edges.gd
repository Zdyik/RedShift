extends "res://tests/ch01_liquids.gd"
## --fixed-fps 30 --resolution 1600x900 -- test=districts ch=1 q=2 docked=1 manual_dialog=1 before=1
## Keep the contact study separate from earlier rain and wake reviews.

func run():
	if DisplayServer.get_name()!="headless":
		await super.run()
		return
	for id in ["bank_stone","station_lotus","station_edge_echo","relay_water","relay_waterway","relay_habitat"]:
		var material:Shader=load("res://shaders/"+id+".gdshader")
		check(material!=null and not material.get_shader_uniform_list().is_empty(),"Shader "+id)
	var bank=preload("res://scripts/station_bank.gd")
	var mesh:=preload("res://scripts/relay_forge.gd").new()
	mesh.ball(Vector3(.0,.0,-.30),Vector3(.31,.31,.31),12,7)
	var cut=bank.new(true)
	cut.stone(mesh._pos,0,12,7,Transform3D.IDENTITY,Color.WHITE,.28)
	check(absf(cut.data.get_pixel(384,0).r*1.6-.342)<.012,"Canal stone cut at 25 mm")
	check(cut.data.get_pixel(1,0).r==0.,"No wet silhouette away from the stone")
	var garden=preload("res://scripts/relay_garden.gd")
	for x in [-705.,-234.1,-46.76,.0,46.71,553.7,704.]:
		var tr:Transform3D=garden.spot(x,452.,.39,.1).scaled_local(Vector3(.62,.41,.23))
		var placed:Color=bank.coordinates(tr,3760.)
		check(absf(placed.r-x)<.001 and absf(placed.g-452.)<.001 and absf(placed.a-sin(.39))<.0001,"Stone coordinates at "+str(x))
	quit(int(errors>0))

func _capture_dir() -> String:
	return "res://../qa/liquids4/station/"+("before/" if game.targs.has("before") else "after/")

func tour():
	var base_dir := ProjectSettings.globalize_path(_capture_dir())
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	game.hud.visible=false
	var views := [
		["canal",Vector3(10.36,420.79,403.36),Vector3(13.31,420.107,405.01),54.],
		["pond",Vector3(-36.54,190.84,448.14),Vector3(-38.66,190.19,446.7),54.],
		["reed",Vector3(-34.12,190.61,449.13),Vector3(-36.41,190.18,447.55),50.],
		["crossing",Vector3(5.11,420.69,400.03),Vector3(2.8,420.057,402.5),52.]]
	for v in views:
		var out: String=base_dir+v[0]+"/"
		DirAccess.make_dir_recursive_absolute(out)
		await place_on(st,Vector3(v[1].x,190. if v[1].y<400. else 420.,v[1].z))
		var cam:Camera3D=ch.ext_cam
		cam.make_current()
		cam.global_position=st.to_global(v[1])
		cam.look_at(st.to_global(v[2]),st.global_basis.y)
		cam.fov=v[3]
		for i in 26: await process_frame
		var gpu: Array[float]=[]
		for i in 45:
			await process_frame
			gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		gpu.sort()
		print("EDGE ",v[0]," p50 ",snappedf(gpu[22],.01)," p95 ",snappedf(gpu[42],.01),
			" calls ",root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
		for i in (1 if game.targs.has("probe") else 120):
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(out+str(i)+".jpg",.96)!=OK:
				check(false,"Cannot save "+v[0])
				break
