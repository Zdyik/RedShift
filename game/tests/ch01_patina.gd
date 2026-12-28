extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_patina.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1

func _capture_dir()->String:
	return "res://../qa/patina/relay/"

# Recover the centres from the assembled liner, so a missing or duplicated
# diagram fails the test even when the camera would still see another door.
func _drawings():
	var liner:=ch.vessel.find_child("Deck02Liners",true,false) as MeshInstance3D
	check(liner!=null,"Kestrel service liner installed")
	if not liner:return
	var data:=liner.mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var count:=PackedInt32Array()
	var centres:=PackedVector3Array()
	count.resize(9)
	centres.resize(9)
	for j in tags.size():
		if absf(tags[j].x-982.)>.125:continue
		var cell:=roundi(tags[j].y)
		if cell<0 or cell>8:continue
		centres[cell]+=positions[j]
		count[cell]+=1
	for cell in 9:
		check(count[cell]==4,"Service plate %d has one face"%cell)
		if count[cell]==0:continue
		var target:=centres[cell]/float(count[cell])
		var eye:=target+Vector3(-.645*signf(target.x),.043,.175)
		await shoot("manual_%02d"%cell,st.to_local(liner.to_global(eye)),st.to_local(liner.to_global(target)),39.)

func _market():
	var building:Dictionary={}
	var bay:=Transform3D.IDENTITY
	var score:=INF
	for plot in blocks.plots:
		if plot.deck!=3 or plot.z<720. or not blocks.streetscape.modules.has(plot.id):continue
		for pair in blocks.streetscape.modules[plot.id][1]:
			if pair[1]!=0:continue
			var tr:Transform3D=pair[0]
			var cost:=absf(plot.x)+absf(plot.z-882.)+143.*absf(tr.basis.x.length()-1.)
			if cost<score:
				building=plot
				bay=tr
				score=cost
	check(not building.is_empty(),"Pantry on the outer promenade")
	if building.is_empty():return
	await visit(building,bay*Vector3(1.637,0.,4.2))
	var frame:Transform3D=building.frame*bay
	var width:=maxf(1.,bay.basis.x.length())
	await shoot("pantry",frame*Vector3(1.706,1.18,.46+2.*width),frame*Vector3(1.637,1.08,.44),48.)
	await shoot("wrappers",frame*Vector3(1.773,1.075,.46+.735*width),frame*Vector3(1.905,1.012,.455),39.)
	await shoot("stonework",frame*Vector3(4.88,1.62,9.8),frame*Vector3(-1.78,2.46,.9),45.)

func _suites():
	var d:Dictionary=street.landmarks[3]
	var plate=blocks._plate(d,0)
	for entry in [
		[0,"linen",Vector3(-2.24,1.48,2.16),Vector3(.41,.694,-.677),58.],
		[1,"runner",Vector3(.152,.374,1.93),Vector3(.889,.086,1.09),53.],
		[2,"reading",Vector3(-2.36,1.68,3.08),Vector3(.24,.77,-.44),72.],
		[2,"marbling",Vector3(-.61,1.57,-1.27),Vector3(-1.11,1.35,-2.16),38.]]:
		var found:=false
		for j in plate.rooms.size():
			if entry[0]==2 and j!=9:continue
			if blocks._suite_kind(d,0,j)!=entry[0]:continue
			var t:Transform3D=plate.rooms[j][0]
			await visit(d,t*Vector3(0,0,2.1))
			var frame:Transform3D=d.frame*t
			await shoot(entry[1],frame*entry[2],frame*entry[3],entry[4])
			found=true
			break
		check(found,"Suite "+entry[1])

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	await _drawings()
	await place_on(st,Vector3(4,-205.,187))
	await shoot("paving",Vector3(4.,-203.61,187.),Vector3(1.45,-204.96,182.77),58.)
	await place_on(st,Vector3(-53.,-205.,157.8))
	await shoot("hide",Vector3(-53.55,-203.54,158.21),Vector3(-54.3,-204.2,157.8),42.)
	await _market()
	await _suites()
