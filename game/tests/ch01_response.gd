extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_response.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=after
func _capture_dir()->String:
	return "res://../qa/evidence/response/ch01_"+("before/" if "tag=before" in OS.get_cmdline_user_args() else "after/")

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	var d:Dictionary=street.landmarks[3]
	var plate=blocks._plate(d,0)
	for entry in [
		[2,"sofa",Vector3(.58,1.13,.515),Vector3(.69,.603,-.73),47.],
		[2,"throw",Vector3(-1.298,.816,.108),Vector3(-.742,.565,-.73),41.],
		[2,"seat",Vector3(.1,.875,.14),Vector3(.17,.512,-.625),46.],
		[0,"pillow",Vector3(.682,1.122,-.833),Vector3(.521,.708,-1.714),45.],
		[0,"sleep",Vector3(-2.24,1.48,2.16),Vector3(.41,.694,-.677),58.],
		[2,"reading",Vector3(-2.36,1.68,3.08),Vector3(.24,1.37,-.44),72.],
		[2,"cup",Vector3(-.326,.632,1.026),Vector3(-.29,.499,.677),34.],
		[2,"book",Vector3(-.723,.641,1.17),Vector3(-.637,.493,.857),38.],
		[2,"chair",Vector3(1.11,.278,1.51),Vector3(1.91,.153,.67),46.],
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

