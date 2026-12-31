extends "res://tests/surface_travel.gd"
## Isolate the end of an interplanetary jump. Start in burn so we don't
## load a surface scene or change any saves. Tick real lights and cameras.
func _run() -> void:
	if Routes.launch(self,0,1)!=OK or not await _wait_for_scene(Routes.ORBIT):
		quit(1)
		return
	var f=current_scene
	f.set_process(false)
	var pane:ShaderMaterial=f.vessel.coatings.get("R7_Windowbody")
	if not _check(pane!=null,"exterior smoked canopy"):
		quit(1)
		return
	_check(pane.get_shader_parameter("orbital_destination")==0,"departure environment")
	for surface:GeometryInstance3D in f.vessel.pit.find_children("*","GeometryInstance3D",true,false):
		_check((surface.layers & f.canopy_bounce.light_cull_mask)!=0,"linked "+str(surface.name))
	var folder:=ProjectSettings.globalize_path("res://../qa/evidence/bc/flight/")
	DirAccess.make_dir_recursive_absolute(folder)
	f.phase=f.Phase.BURN
	f.charge=1.
	f.elapsed=1.6
	var sample:=0
	var last:=INF
	for step in 60:
		f.tick(1./30.,Vector2.ZERO)
		if f.phase==f.Phase.APPROACH:
			_check(f.dash.light_energy<=last,"steady exit decay")
			last=f.dash.light_energy
		await RenderingServer.frame_post_draw
		if step in [6,18,27,32,36,41,46,55]:
			var path:=folder+"arrival_%02d.jpg"%sample
			_check(root.get_texture().get_image().save_jpg(path,.94)==OK,"save arrival")
			print("ARRIVAL ",sample," phase ",f.phase," time ",f.elapsed," energy ",f.dash.light_energy)
			sample+=1
	_check(pane.get_shader_parameter("orbital_destination")==1,"arrival environment")
	_check(f.phase==f.Phase.APPROACH and not f.canopy_bounce.visible and last<.001,"cockpit returns to idle")
	for channel in f.sfx.get_children():
		if channel is AudioStreamPlayer:
			channel.stop()
			channel.stream=null
	unload_current_scene()
	for i in 15:
		OS.delay_msec(20)
		await process_frame
	print("BC ARRIVAL ","FAIL" if failed else "PASS")
	quit(1 if failed else 0)
