extends "res://tests/jing_sanctums.gd"
## In-engine, clean cuts, 30 Hz deterministic simulation. Keep the active
## district resident and the same time of day throughout each camera move.
func run() -> void:
	_stage()
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_sanctums/")
	DirAccess.make_dir_recursive_absolute(d)
	var film:=FileAccess.open(d+"rushes.mjpeg",FileAccess.WRITE)
	if not film:
		quit(1)
		return
	var frames:=0
	for move in [
		["sunset",4,Vector3(-28.,-8.,-13.),Vector3(.4,1.,5.)],
		["gate",4,Vector3(-1.5,0.,-3.),Vector3(.7,1.26,-1.2)],
		["lamp",3,Vector3(-.84,.31,.16),Vector3(.071,.084,.24)],
		["span",4,Vector3(6.9,-.5,-.53),Vector3(.68,.37,-.44)],
		["sword_gate",4,Vector3(15.,9.,-7.),Vector3(1.,5.4,0.)],
		["guard",3,Vector3(-9.8,1.6,-1.2),Vector3(-.66,.57,0.)],
		["wishes",4,Vector3(2.36,.26,-2.72),Vector3(-.5,-.25,.18)],
		["rope",4,Vector3(.92,.44,.07),Vector3(.32,-.08,-.31)],
	]:
		var row:=SHOTS_ART.filter(func(r): return r[0]==move[0]).front() as Array
		await shoot("film",row)
		var start:=camera.position
		var target: Vector3=start+(row[3]-row[2])
		var count:int=move[1]*30
		for i in count:
			var blend:=float(i)/(count-1)
			var t:=lerpf(blend,smoothstep(0.,1.,blend),.44)
			camera.position=start+move[2]*t
			camera.look_at(target+move[3]*t)
			await RenderingServer.frame_post_draw
			film.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.965))
			frames+=1
	film.close()
	world.queue_free()
	for i in 6:await process_frame
	print("Sanctuaries ",frames," frames / ",faults," faults")
	quit(int(frames!=900 or faults>0))
