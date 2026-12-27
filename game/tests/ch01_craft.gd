extends "res://tests/ch01_surfaces.gd"
## Matched close-ups. --fixed-fps 60 --script res://tests/ch01_craft.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=craft
func tour():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	for v in [
		["release",Vector3(.36,5.69,7.84),Vector3(1.102,5.79,8.005),39.],
		["jamb",Vector3(-.67,5.59,7.78),Vector3(1.083,5.66,9.17),64.],
		["cabin",Vector3(0,5.66,14),Vector3(0,5.52,-2),69.]]:
		await shoot(v[0],st.to_local(ch.vessel.to_global(v[1])),st.to_local(ch.vessel.to_global(v[2])),v[3])
	await place_on(st,Vector3(-42.,-205.,148.))
	for v in [
		["lounge",Vector3(-42.,-203.57,148.),Vector3(-46.,-203.88,146.),61.],
		["booth",Vector3(-44.31,-203.37,146.59),Vector3(-46.,-204.13,146.),47.],
		["coffee_bar",Vector3(-54.28,-203.38,156.55),Vector3(-55.93,-203.56,156.28),53.],
		["supper",Vector3(-35.24,-203.41,172.6),Vector3(-37.,-204.12,172.),48.],
		["bar",Vector3(-51.4,-203.47,150.),Vector3(-56.,-203.34,157.),67.]]:
		await shoot(v[0],v[1],v[2],v[3])
	var d:Dictionary=street.landmarks[3]
	var plate=blocks._plate(d,0)
	for entry in [
		[2,"room9",Vector3(-2.36,1.68,3.08),Vector3(.24,1.37,-.44),72.],
		[2,"notes",Vector3(-.82,1.09,1.32),Vector3(-.5,.475,.724),52.],
		[2,"porcelain",Vector3(-.94,.895,1.43),Vector3(-.446,.563,.74),39.],
		[2,"binding",Vector3(-.61,1.57,-1.27),Vector3(-1.11,1.35,-2.16),38.],
		[5,"optics",Vector3(1.32,1.31,-1.19),Vector3(1.775,.961,-1.813),43.],
		[6,"room13",Vector3(-2.36,1.68,3.08),Vector3(.24,1.37,-.44),72.],
		[6,"drawing",Vector3(-2.41,1.37,.53),Vector3(-1.90,1.005,-.24),55.],
		[6,"camera",Vector3(.785,1.196,.439),Vector3(.973,1.01,-.286),42.],
		[6,"pull",Vector3(-2.43,.747,.561),Vector3(-2.24,.64,.043),41.],
		[7,"tea",Vector3(-1.16,1.29,.36),Vector3(-1.62,.838,-.416),59.],
		[1,"dining",Vector3(-1.57,1.53,1.78),Vector3(-.09,.953,.391),52.],
		[6,"desk_detail",Vector3(-2.622,1.071,.128),Vector3(-2.382,.961,-.246),43.],
		[0,"luggage",Vector3(-.754,1.27,.892),Vector3(.278,.872,-.756),49.],
		[0,"sleep",Vector3(-2.24,1.48,2.16),Vector3(.41,.694,-.677),58.]]:
		for j in plate.rooms.size():
			if entry[1]=="room9" and j!=9:continue
			if entry[1]=="room13" and j!=13:continue
			if blocks._suite_kind(d,0,j)!=entry[0]:continue
			var t:Transform3D=plate.rooms[j][0]
			await visit(d,t*Vector3(0,0,2.1))
			var frame:Transform3D=d.frame*t
			await shoot(entry[1],frame*entry[2],frame*entry[3],entry[4])
			break
	for plot in blocks.plots:
		if plot.deck!=3 or plot.z!=882. or plot.x<=0. or plot.x>=40.:continue
		await visit(plot,Vector3(1.,0.,17.))
		var view:Transform3D=plot.frame
		await shoot("blocks",view*Vector3(-3.,47.,32.),view*Vector3(-68.,34.,5.),71.)
		await shoot("crowns",view*Vector3(-7.,67.,29.),view*Vector3(-87.,47.,-16.),62.)
		await shoot("roofscape",view*Vector3(6.,73.,26.),view*Vector3(-11.,37.,-17.),64.)
		break
