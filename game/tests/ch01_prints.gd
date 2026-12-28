extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_prints.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=prints_after
const PrintDistrict=preload("res://scripts/relay_district.gd")
const PrintLine=preload("res://scripts/relay_transit.gd")

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	# Last Light. Frame the three panels just inside the pendant row.
	var pub:=Vector3(-56.,-205.,162.)
	await place_on(st,Vector3(-42.,-205.,148.))
	await shoot("lounge",Vector3(-42.,-203.57,148.),Vector3(-46.,-203.88,146.),61.)
	for j in 3:
		var wall:=pub+Vector3(9.79+(j-1)*10.46,3.32,-25.026)
		await shoot("orbit"+str(j+1),wall+Vector3(.43,-.79,6.4),wall,52.)
	await shoot("booth",Vector3(-44.31,-203.37,146.59),Vector3(-46.,-204.13,146.),47.)
	await shoot("folio",pub+Vector3(11.05,1.356,-16.289),pub+Vector3(10.757,.853,-16.514),48.)
	await place_on(st,Vector3(-54.47,-205.,161.76))
	await shoot("glass",pub+Vector3(.52,1.451,.324),pub+Vector3(.1,1.357,0.),39.)
	await shoot("coffee_bar",Vector3(-54.28,-203.38,156.55),Vector3(-55.93,-203.56,156.28),53.)
	await shoot("valve",pub+Vector3(.476,1.497,-5.751),pub+Vector3(-.322,1.435,-5.945),32.)
	var d:Dictionary=street.landmarks[3]
	var plate=blocks._plate(d,0)
	# Preserve room identity across both captures, including the wall display.
	for row in [
		[2,"notes",Vector3(-.82,1.09,1.32),Vector3(-.5,.475,.724),52.],
		[2,"cover",Vector3(-.57,.864,.967),Vector3(-.631,.533,.826),47.],
		[2,"glaze",Vector3(-.231,.791,1.044),Vector3(-.246,.568,.673),34.],
		[2,"binding",Vector3(-.61,1.57,-1.27),Vector3(-1.11,1.35,-2.16),38.],
		[2,"spines",Vector3(-1.345,1.49,-1.727),Vector3(-1.17,1.446,-2.165),43.],
		[1,"pantry",Vector3(-2.14,1.218,-.987),Vector3(-2.218,1.016,-2.),39.],
		[1,"dining",Vector3(-1.57,1.53,1.78),Vector3(-.09,.953,.391),52.],
		[6,"drawing",Vector3(-2.41,1.37,.53),Vector3(-1.90,1.005,-.24),55.],
		[6,"artwork",Vector3(.53,1.82,.81),Vector3(3.13,1.947,0.),51.]]:
		var found:=false
		for j in plate.rooms.size():
			if row[0]==2 and j!=9:continue
			if row[0]==6 and j!=13:continue
			if blocks._suite_kind(d,0,j)!=row[0]:continue
			var t:Transform3D=plate.rooms[j][0]
			await visit(d,t*Vector3(0,0,2.1))
			var frame:Transform3D=d.frame*t
			await shoot(row[1],frame*row[2],frame*row[3],row[4])
			found=true
			break
		check(found,"Print target "+str(row[1]))
	# Paving and platforms use the station's ring transform, not world axes.
	await place_on(st,Vector3(-31.,-49.9,391.))
	await shoot("laneway",Vector3(-31.,-48.34,391.),Vector3(-35.64,-47.8,399.42),67.)
	var bays:=PrintDistrict.night_bays()
	# Fixed front pane carries pottery, third side bay carries cartons.
	for index in 2:
		var bay:Array=bays[0 if index==0 else 4]
		var face:=PrintDistrict.street(bay[0],bay[1],bay[2])
		await shoot("cabinet"+str(index+1),face*Vector3(.34,1.614,2.3),face*Vector3(.07,1.47,.22),58.)
	await place_on(st,Vector3(-4.,-49.9,432.))
	await shoot("night_row",Vector3(-4.,-48.12,432.),Vector3(-7.,-46.24,447.),61.)
	var market:=PrintDistrict.street(-7.,447.,PI)
	await shoot("stalls",market*Vector3(-1.,1.87,8.4),market*Vector3(1.24,2.49,.1),53.)
	var station:=PrintDistrict.street(PrintLine.STOPS[1],430.)
	var ad:=Vector3(4.5,PrintLine.DECK+1.85,-PrintLine.TRACK-1.62-4.4+.42)
	await place_on(st,station*Vector3(ad.x,PrintLine.DECK,ad.z+2.7))
	await shoot("platform",station*(ad+Vector3(-.28,-.09,3.56)),station*ad,39.)
	# Keep the original 24 samples in order. These additional photographs
	# have no matching baseline and are excluded from paired measurements.
	if game.targs.get("capture_set","")!="prints_after":return
	for poster in [["breathe",-13.5],["cola",22.5],["outbound",-22.5]]:
		ad.x=poster[1]
		var rear:bool=poster[0]=="outbound"
		ad.z=-PrintLine.TRACK-1.62-4.4+(.16 if rear else .42)
		await place_on(st,station*Vector3(ad.x,PrintLine.DECK,ad.z+2.7))
		var offset:=Vector3(.28,-.09,-3.56) if rear else Vector3(-.28,-.09,3.56)
		await shoot(poster[0],station*(ad+offset),station*ad,39.)
	await place_on(st,Vector3(-42.,-205.,174.))
	for j in 3:
		var opposite:=pub+Vector3(9.79-(j-1)*10.46,3.32,25.026)
		await shoot("orbit"+str(j+4),opposite+Vector3(-.43,-.79,-6.4),opposite,52.)
	var office:Transform3D=plate.rooms[13][0]
	await visit(d,office*Vector3(0.,0.,2.1))
	var desk:Transform3D=d.frame*office
	await shoot("drawing_right",desk*Vector3(1.345,1.492,1.18),desk*Vector3(1.62,1.38,-.244),40.)
	await place_on(st,Vector3(-31.,-49.9,391.))
	for detail in [["ceramics",0],["cartons",4]]:
		var pane:Array=bays[detail[1]]
		var window_pose:=PrintDistrict.street(pane[0],pane[1],pane[2])
		await shoot(detail[0],window_pose*Vector3(.112,1.376,1.216),window_pose*Vector3(0.,1.31,.315),40.)
	for sample in [["tide",0],["orchard",6],["dusk",4]]:
		var pane:Array=bays[sample[1]]
		var facade:=PrintDistrict.street(pane[0],pane[1],pane[2])
		await place_on(st,facade*Vector3(0.,0.,2.4))
		await shoot(sample[0],facade*Vector3(-.39,2.15,2.58),facade*Vector3(-.48,2.27,.23),38.)
	for fixture in [
		["Pell","seeds",Vector3(.03,1.64,1.58),Vector3(0.,1.38,.46)],
		["CafeMeridian","tiles",Vector3(-3.84,.91,-4.35),Vector3(-4.01,.65,-5.86)]]:
		var source:Node=ch.shore if fixture[0]=="Pell" else st
		var target:=source.find_child(fixture[0],true,false) as Node3D
		check(target!=null,"Print fixture "+fixture[0])
		if target==null:continue
		var tr:Transform3D=st.global_transform.affine_inverse()*target.global_transform
		await place_on(st,tr*Vector3(fixture[2].x,0.,fixture[2].z))
		await shoot(fixture[1],tr*fixture[2],tr*fixture[3],39.)
