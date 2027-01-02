extends "res://tests/jing_realms.gd"
## Native fixed 30 Hz frames. No fades, time ramps, weather overrides or
## treatment of the render. Camera offsets are relative to the stills.
const RIDE:=[
	["ridges",4,Vector3(-37,13,-17),Vector3(-89,3,2)],
	["pair",4,Vector3(37,24,-14),Vector3(4,11,-3)],
	["links",4,Vector3(-6,-2.4,3),Vector3(-6,-3.7,5.3)],
	["lip",4,Vector3(-3,6,3),Vector3(0,5.6,-3)],
	["ribbon",4,Vector3(6,-18,-3),Vector3(1,-26,4)],
	["portal",4,Vector3(-36,-9,-45),Vector3(0,-3,1)],
	["cavern",4,Vector3(5.4,0.3,-8),Vector3(-3,-2,0)],
	["hollow",4,Vector3(14,2.4,10),Vector3(-4,1,1)],
	["pools",4,Vector3(-22,1,-6),Vector3(1,1,0)],
	["surface",4,Vector3(-5,0.4,-1),Vector3(0,-0.3,0)],
	["opal",4,Vector3(-8,-5,7),Vector3(3,-2,1)],
	["orbit",4,Vector3(-26,-6,-24),Vector3(4,-1,0)],
	["glory",4,Vector3(-18,-4,-7),Vector3(-2,0,0)],
	["starlight",4,Vector3(6,3,5),Vector3(2,6,0)],
	["eclipse",4,Vector3(-21,8,9),Vector3(1,1,0)]]

func run()->void:
	_stage()
	var path:=ProjectSettings.globalize_path("res://../qa/evidence/jing_realms/flight.mjpeg")
	var film:=FileAccess.open(path,FileAccess.WRITE)
	if not film:
		quit(1)
		return
	var frames:=0
	for cut in RIDE:
		var row:Array=plates().filter(func(r):return r[0]==cut[0]).front()
		await shoot("flight",row)
		var start:=camera.position
		var target:Vector3=start+(row[3]-row[2])
		var count:int=cut[1]*30
		for i in count:
			var x:=float(i)/(count-1)
			var t:=lerpf(x,smoothstep(0.,1.,x),.38)
			camera.position=start+cut[2]*t
			camera.look_at(target+cut[3]*t)
			await RenderingServer.frame_post_draw
			film.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.958))
			frames+=1
		print("CUT ",cut[0]," end ",frames)
	film.close()
	world.queue_free()
	for i in 28:await process_frame
	print("VALES FLIGHT ",frames," frames / ",faults," faults")
	quit(int(frames!=1800 or faults>0))
