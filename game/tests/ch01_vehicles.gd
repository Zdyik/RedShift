extends "res://tests/ch01_trim.gd"
## Matched lenses on production rolling stock and the parked street car.
## The catalogue swaps the two shared meshes and the production paint.
const Transit=preload("res://scripts/relay_transit.gd")

func tour():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	await place_on(st,Vector3(32.,-49.9,392.))
	var city=st.city
	var line=city.transit
	var train:Array=line.trains[0]
	city.t=line.legs[3][0]-train[3]+2.25+line.round_time
	for i in 4:await process_frame
	var lead:Transform3D=st.global_transform.affine_inverse()*train[0][0].global_transform
	var second:Transform3D=st.global_transform.affine_inverse()*train[0][1].global_transform
	print("RAIL ",lead.origin," ",second.origin)
	await shoot("line",lead*Vector3(15.8,2.1,-4.55),lead*Vector3(5.7,.94,-.04),41.)
	await shoot("cab",lead*Vector3(11.93,1.55,-3.08),lead*Vector3(7.61,.96,-.42),46.)
	await shoot("rail_side",lead*Vector3(9.93,2.39,-9.91),lead*Vector3(1.3,.89,0),49.)
	await shoot("doors",second*Vector3(-1.81,1.44,-4.54),second*Vector3(-4.14,1.31,-1.36),53.)
	await shoot("saloon",second*Vector3(-4.138,1.52,.06),second*Vector3(2.24,1.29,.04),79.)
	await shoot("roof",lead*Vector3(13.6,7.31,4.1),lead*Vector3(2.64,1.69,0),50.)
	await shoot("tail",lead*Vector3(-62.2,1.69,-3.7),lead*Vector3(-58.01,.93,0),51.)
	city.t=line.legs[3][0]-train[3]+2.25+line.round_time
	await shoot("hero",lead*Vector3(16.4,2.76,-2.95),lead*Vector3(5.18,1.1,0),38.)
	await shoot("express",lead*Vector3(13.8,2.2,3.12),lead*Vector3(4.21,.96,0.),42.)
	var roads=ch.shore.traffic
	var h:Dictionary=street.hubs[3]
	await visit(h,Vector3(5.11,0,10.84))
	var v=roads.first_car[3]
	var pose:Transform3D=st.global_transform.affine_inverse()*v.global_transform
	print("CAR ",v.kind," ",v.paint_id," ",pose.origin)
	await shoot("aft",pose*Vector3(-3.33,1.04,4.08),pose*Vector3(0.,-.017,.04),51.)
	await shoot("flank",pose*Vector3(4.67,.34,.58),pose*Vector3(0.,.013,0),43.)
	await shoot("optics",pose*Vector3(1.09,.31,-3.34),pose*Vector3(.44,-.083,-1.963),54.)
	var glass:=v.lid.get_child(1) as MeshInstance3D
	var old:Mesh=v.chassis.mesh
	var clear:Mesh=glass.mesh
	var fleet:={}
	for car in roads.traffic:
		if car.air!=roads.models.flies(car.kind):continue
		if not fleet.has(car.kind):fleet[car.kind]={}
		fleet[car.kind][car.paint_id]=true
	check(fleet.size()==roads.models.NAMES.size(),"Every class appears in live traffic")
	for model in fleet:check(fleet[model].size()==4,"Four liveries in live traffic "+str(model))
	for kind in roads.models.NAMES.size():
		var near_model:Array=roads.models.build(kind,3)
		var far_model:Mesh=roads.models.build(kind,3,true)[0]
		v.chassis.mesh=near_model[0]
		v.chassis.set_instance_shader_parameter("fleet_paint",roads.models.livery(kind,3))
		v.chassis.set_instance_shader_parameter("design",kind)
		var air:bool=roads.models.flies(kind)
		v.contact.texture_albedo=roads.models.footprint(air)
		v.lid.position.y=0. if air else -.137
		glass.mesh=near_model[1]
		var box:AABB=v.chassis.mesh.get_aabb().merge(glass.mesh.get_aabb())
		var count:=int((v.chassis.mesh.get_faces().size()+glass.mesh.get_faces().size())/3)
		var lod:=int(far_model.get_faces().size()/3)
		print("MODEL ",kind," ",count," ",lod," ",box)
		check(box.size.z<4.47 and count>lod and box.size.x<2.91 and box.size.y<1.92,"Car envelope "+str(kind))
		await shoot("type"+str(kind),pose*Vector3(3.81,1.11,-3.71),pose*Vector3(0.,.061,0),49.)
		if kind in [0,6,8,9]:
			await shoot("street"+str(kind),pose*Vector3(4.27,.179,-6.119),pose*Vector3(0.,-.036,0),24.)
		if kind==9:
			await shoot("wheel",pose*Vector3(2.34,-.301,-2.046),pose*Vector3(.963,-.511,-1.312),49.)
		if kind in [0,4,6,7,8,9]:
			v.chassis.set_instance_shader_parameter("fleet_paint",roads.models.livery(kind,[0,0,0,0,2,0,1,0,2,2][kind]))
			await shoot("paint"+str(kind),pose*Vector3(-4.25,.557,-5.092),pose*Vector3(0.,-.069,0),28.)
	v.contact.texture_albedo=roads.models.footprint(v.air)
	v.lid.position.y=0.
	v.chassis.mesh=old
	v.chassis.set_instance_shader_parameter("fleet_paint",roads.models.livery(v.kind,v.paint_id))
	v.chassis.set_instance_shader_parameter("design",v.kind)
	glass.mesh=clear
	p.actor.show()
	await routes()
