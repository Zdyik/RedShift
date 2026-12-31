extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_nature.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=after
const Park = preload("res://scripts/relay_garden.gd")

func _capture_dir() -> String:
	if "botany" in OS.get_cmdline_user_args(): return "res://../qa/evidence/botany/park_"+("before/" if "tag=before" in OS.get_cmdline_user_args() else "after/")
	if "allworlds" in OS.get_cmdline_user_args(): return "res://../qa/evidence/maps/park_"+("before/" if "tag=before" in OS.get_cmdline_user_args() else "after/")
	return "res://../qa/evidence/nature/park_"+("before/" if "tag=before" in OS.get_cmdline_user_args() else "after/")

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	await place_on(st,Park.spot(-21.,442.).origin)
	var garden:Node=st.find_child("Garden",true,false)
	check(garden!=null,"Ring garden")
	if not garden:return
	for kind in ["Oak","Birch"]:
		var near_point:=Park.spot(-32.,451.).origin
		var best:=INF
		var base:=Vector3.ZERO
		for item:MultiMeshInstance3D in garden.find_children(kind+"*Wood*","MultiMeshInstance3D",true,false):
			var mm:=item.multimesh
			for i in mm.instance_count:
				var pt:Vector3=st.to_local(item.to_global(mm.get_instance_transform(i).origin))
				if near_point.distance_squared_to(pt)<best:
					best=near_point.distance_squared_to(pt)
					base=pt
		check(is_finite(best),kind+" group")
		if not is_finite(best):continue
		print("TREE ",kind," ",base)
		await place_on(st,base+Vector3(1.8,0,1.5))
		await shoot(kind.to_lower(),base+Vector3(3.3,1.41,4.56),base+Vector3(0,3.64,0),66.)
		if kind=="Oak":
			await shoot("foot",base+Vector3(.91,.62,1.28),base+Vector3(.25,.22,.41),54.)
			await shoot("leaves",base+Vector3(1.24,1.37,1.54),base+Vector3(-1.4,5.95,-2.3),60.)
	if "details" in OS.get_cmdline_user_args():
		var near_bank := Park.spot(-29.,Park.stream_z(-29.)-Park.stream_half(-29.)-1.4,0.,.59).origin
		await place_on(st,near_bank)
		await shoot("rush",near_bank,Park.spot(-30.4,Park.stream_z(-30.4)-Park.stream_half(-30.4)+.19,0.,.47).origin,49.)
	for row in [
		["creek",-21.,442.,1.65,-47.,467.,1.71,62.],
		["bank",-28.,Park.stream_z(-28.)-Park.stream_half(-28.)-1.72,.93,-36.,Park.stream_z(-36.)-2.,.37,53.],
		["lawn",19.,383.,.38,18.,385.,.09,51.],
		["avenue",33.,428.,1.59,100.,419.,3.58,56.],
		["orchard",26.,420.7,1.57,31.,422.,2.4,55.],
		["vista",4.,373.,1.75,52.,444.,11.,72.]]:
		var eye:=Park.spot(row[1],row[2],0.,row[3]).origin
		await place_on(st,Park.spot(row[1],row[2]).origin)
		await shoot(row[0],eye,Park.spot(row[4],row[5],0.,row[6]).origin,row[7])
