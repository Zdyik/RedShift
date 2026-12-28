extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_joints.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=after
func _capture_dir()->String:
	return "res://../qa/evidence/joints/ch01_"+("before/" if "tag=before" in OS.get_cmdline_user_args() else "after/")

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	await place_on(st,Vector3(-42.,-205.,148.))
	await shoot("booth",Vector3(-45.32,-203.84,146.54),Vector3(-46.,-204.16,146.),46.)
	await shoot("support",Vector3(-44.97,-204.55,146.63),Vector3(-46.,-204.86,146.),51.)
	await shoot("espresso",Vector3(-54.80,-203.51,156.25),Vector3(-55.94,-203.79,156.03),45.)
	var d:Dictionary=street.landmarks[3]
	var plate=blocks._plate(d,0)
	for entry in [
		[6,"desk",Vector3(-2.622,1.071,.128),Vector3(-2.382,.952,-.246),43.],
		[2,"reading",Vector3(-2.36,1.68,3.08),Vector3(.24,1.37,-.44),72.],
		[2,"foot",Vector3(-1.29,.249,1.56),Vector3(-.54,.097,.78),45.],
		[2,"cup",Vector3(-.326,.632,1.026),Vector3(-.29,.499,.677),34.],
		[2,"book",Vector3(-.723,.641,1.17),Vector3(-.637,.493,.857),38.],
		[2,"chair",Vector3(1.11,.278,1.51),Vector3(1.91,.153,.67),46.],
		[2,"shelf",Vector3(-.926,1.39,-1.699),Vector3(-1.154,1.218,-2.168),39.],
		[2,"baseboard",Vector3(-1.731,.232,-1.202),Vector3(-2.338,.072,-2.094),48.],
		[1,"runners",Vector3(.152,.228,1.93),Vector3(.889,.086,1.09),47.],
		[1,"plates",Vector3(.114,1.073,1.296),Vector3(.777,.88,.82),41.],
		[1,"kitchen",Vector3(-2.395,1.105,-1.381),Vector3(-2.29,.926,-2.015),43.]]:
		var visited:=false
		for j in plate.rooms.size():
			if entry[0]==2 and j!=9:continue
			if blocks._suite_kind(d,0,j)!=entry[0]:continue
			var t:Transform3D=plate.rooms[j][0]
			await visit(d,t*Vector3(0,0,2.1))
			var frame:Transform3D=d.frame*t
			await shoot(entry[1],frame*entry[2],frame*entry[3],entry[4])
			visited=true
			break
		check(visited,"Room "+entry[1])
