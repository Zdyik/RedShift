extends "res://tests/ch01_districts.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/ch01_skyline.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=after
const Audit=preload("res://tests/skyline_audit.gd")
func snap(id:String):
	await Audit.take(root,ch.ext_cam,"station",id,id!="close")

func tour():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	for plot in blocks.plots:
		if plot.deck!=3 or plot.z!=882. or plot.x<=0. or plot.x>=40.:continue
		var f:Transform3D=plot.frame
		await visit(plot,Vector3(1.,0.,9.))
		await shoot("close",f*Vector3(11.,23.,15.),f*Vector3(-9.,29.,-.4),48.)
		await shoot("avenue",f*Vector3(-4.,1.79,29.),f*Vector3(-132.,18.,12.),57.)
		await shoot("canyon",f*Vector3(-3.,47.,32.),f*Vector3(-214.,38.,5.),55.)
		await shoot("distant",f*Vector3(-3.,55.,35.),f*Vector3(-275.,49.,18.),30.)
		if "horizon" in OS.get_cmdline_user_args():
			await shoot("optic",f*Vector3(-3.,55.,35.),f*Vector3(-275.,49.,18.),11.)
		break
	for deck in [4,5,6]:
		var d:Dictionary=street.landmarks[deck]
		await visit(d,Vector3(0.,0.,38.))
		await shoot("tower%d"%deck,d.frame*Vector3(28.,5.,71.),d.frame*Vector3(0.,d.n*1.4,0.),67.)
