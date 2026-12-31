extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_facade_skin.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=after

func _capture_dir()->String:
	if "relief2" in OS.get_cmdline_user_args():
		return "res://../qa/evidence/relief2/fronts/"
	return "res://../qa/evidence/skins/facade_"+("before/" if "tag=before" in OS.get_cmdline_user_args() else "after/")

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	await place_on(st,Vector3(-6.,-49.9,376.3))
	await shoot("market",Vector3(-6.,-48.49,376.3),Vector3(-10.,-46.65,381.2),61.)
	var h:Dictionary=street.hubs[3]
	await visit(h,Vector3(-1.,0.,2.2))
	await shoot("jamb",h.frame*Vector3(-3.51,1.64,2.38),h.frame*Vector3(-.8,1.68,0.),57.)
	await shoot("row",h.frame*Vector3(-14.,1.8,13.),h.frame*Vector3(19.,5.,.3),65.)
	for plot in blocks.plots:
		if plot.deck!=3 or plot.z!=882. or plot.x<=0. or plot.x>=40.:continue
		var view:Transform3D=plot.frame
		await visit(plot,Vector3(1.,0.,9.))
		await shoot("lobby",view*Vector3(-7.48,1.78,5.1),view*Vector3(5.78,4.15,-.3),58.)
		await shoot("avenue",view*Vector3(-4.,1.79,29.),view*Vector3(-43.,7.11,2.),69.)
		await shoot("levels",view*Vector3(11.,23.,15.),view*Vector3(-9.,29.,-.4),48.)
		await shoot("blocks",view*Vector3(-3.,47.,32.),view*Vector3(-68.,34.,5.),71.)
		break
	var d:Dictionary=street.landmarks[4]
	await visit(d,Vector3(0.,0.,38.))
	await shoot("tower",d.frame*Vector3(30.,5.,75.),d.frame*Vector3(0.,d.n*1.4,0.),79.)
