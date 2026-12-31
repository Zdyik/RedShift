extends "res://tests/vesper_optics.gd"
## Production meshes, road shader and rain. Place one of each on the same street so
## lens and exposure stay consistent between variants. Do not run during play.
const Cars=preload("res://scripts/vesper/motor_body.gd")
func _run():
	var args:=OS.get_cmdline_user_args()
	slot="fleet" if args.is_empty() else args[-1].validate_filename()
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/"+slot+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_look(Vector3(5.3,.01,49.),0.,0.)
	await _settle()
	_key(KEY_H)
	city.hud.visible=false
	city.visits.get_parent().hide()
	p.actor.hide()
	var lens:=Camera3D.new()
	city.add_child(lens)
	lens.make_current()
	lens.near=.028
	city.set_process(false)
	var fleet=city.transit._fleet
	var here:=Vector3(1.45,0.,47.)
	for i in Cars.NAMES.size():
		var car:=Transform3D(Basis.IDENTITY,here)
		fleet.submit(i,car,4.,Cars.livery(i,[0,0,0,1,3,0,0][i]),1.)
		fleet.finish()
		var span:=Cars.size(i)
		var focus:=here+Vector3.UP*(span.y*.46)
		var scale_:float=span.z/4.6
		for side:int in [-1,1]:
			lens.fov=34.
			lens.look_at_from_position(here+Vector3(5.36*scale_,span.y*.84,side*4.68*scale_),focus)
			await _snap(("front" if side==-1 else "rear")+str(i))
	city.queue_free()
	for j in 10: await process_frame
	quit()
