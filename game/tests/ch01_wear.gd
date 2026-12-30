extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_wear.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 capture_set=wear_after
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
	for v in [
		["release",Vector3(.36,5.69,7.84),Vector3(1.102,5.79,8.005),39.],
		["jamb",Vector3(-.67,5.59,7.78),Vector3(1.083,5.66,9.17),64.],
		["cabin",Vector3(0,5.66,14),Vector3(0,5.52,-2),69.],
		["latch",Vector3(.745,5.86,7.799),Vector3(1.1,5.79,8.005),44.]]:
		await shoot(v[0],st.to_local(ch.vessel.to_global(v[1])),st.to_local(ch.vessel.to_global(v[2])),v[3])
	await place_on(st,Vector3(36.3,190.,857.6))
	await shoot("cycle",Vector3(36.3,191.28,857.6),Vector3(38.46,190.64,860.18),57.)
	await shoot("bench",Vector3(40.27,191.06,858.46),Vector3(40.84,190.68,859.95),49.)
	await place_on(st,Vector3(-42.,-205.,148.))
	for v in [
		["booth",Vector3(-44.31,-203.37,146.59),Vector3(-46.,-204.13,146.),47.],
		["coffee_bar",Vector3(-54.28,-203.38,156.55),Vector3(-55.93,-203.56,156.28),53.],
		["bar_edge",Vector3(-54.71,-203.89,156.85),Vector3(-55.88,-203.97,156.21),49.],
		["supper",Vector3(-35.24,-203.41,172.6),Vector3(-37.,-204.12,172.),48.],
		["bar",Vector3(-51.4,-203.47,150.),Vector3(-56.,-203.34,157.),67.]]:
		await shoot(v[0],v[1],v[2],v[3])
	var d:Dictionary=street.landmarks[3]
	var plate=blocks._plate(d,0)
	for entry in [
		[6,"pull",Vector3(-2.43,.747,.561),Vector3(-2.24,.64,.043),41.],
		[6,"veneers",Vector3(-2.83,.65,1.14),Vector3(-1.92,.513,.023),55.],
		[6,"finger",Vector3(-2.458,.68,.274),Vector3(-2.26,.64,.046),38.],
		[6,"drawing",Vector3(-2.41,1.37,.53),Vector3(-1.90,1.005,-.24),55.],
		[6,"desk_detail",Vector3(-2.622,1.071,.128),Vector3(-2.382,.961,-.246),43.],
		[2,"room9",Vector3(-2.36,1.68,3.08),Vector3(.24,1.37,-.44),72.],
		[2,"notes",Vector3(-.82,1.09,1.32),Vector3(-.5,.475,.724),52.],
		[2,"bullnose",Vector3(-.97,.596,1.694),Vector3(-.79,.468,1.191),39.],
		[2,"binding",Vector3(-.61,1.57,-1.27),Vector3(-1.11,1.35,-2.16),38.],
		[2,"spines",Vector3(-1.345,1.49,-1.727),Vector3(-1.17,1.446,-2.165),43.],
		[7,"tea",Vector3(-1.16,1.29,.36),Vector3(-1.62,.838,-.416),59.],
		[0,"sleep",Vector3(-2.24,1.48,2.16),Vector3(.41,.694,-.677),58.]]:
		for j in plate.rooms.size():
			if entry[1]=="room9" and j!=9:continue
			if blocks._suite_kind(d,0,j)!=entry[0]:continue
			var t:Transform3D=plate.rooms[j][0]
			await visit(d,t*Vector3(0,0,2.1))
			var frame:Transform3D=d.frame*t
			await shoot(entry[1],frame*entry[2],frame*entry[3],entry[4])
			break
	# Supplementary current-only inspections come after the paired timing
	# sequence so they never change its path or the state of visible objects.
	if game.targs.get("capture_set","")!="wear_after" and not game.targs.has("inspect_wear"):return
	var frame_reading:Transform3D=d.frame*plate.rooms[9][0]
	await visit(d,plate.rooms[9][0]*Vector3(0.,0.,2.1))
	await shoot("glaze",frame_reading*Vector3(-.231,.791,1.044),frame_reading*Vector3(-.246,.568,.673),34.)
	await shoot("cover",frame_reading*Vector3(-.405,.628,1.11),frame_reading*Vector3(-.626,.5,.843),32.)
	await place_on(st,Vector3(-54.47,-205.,161.76))
	var counter:=Vector3(-56.,-205.,162.)
	await shoot("glass",counter+Vector3(.52,1.451,.324),counter+Vector3(.1,1.357,0.),39.)
	await shoot("valve",counter+Vector3(.476,1.497,-5.751),counter+Vector3(-.322,1.435,-5.945),32.)
