extends "res://tests/jing_relief.gd"
## Native fixed 30 Hz frames. No fades, time ramps, weather overrides or
## treatment of the render. Camera offsets are relative to the stills.
const RIDE:=[
	["shear",5,Vector3(45,17,-15),Vector3(21,5,-10)],
	["keel",4,Vector3(38,13,-15),Vector3(-2,5,0)],
	["buttress",4,Vector3(-7,6,5),Vector3(-2,3,-4)],
	["tiers",4,Vector3(19,2,-8),Vector3(0,1,0)],
	["rafters",4,Vector3(3,4,-6),Vector3(0,3,-1)],
	["blacktile",4,Vector3(-11,2,12),Vector3(-12,0,-4)],
	["range",4,Vector3(14,-6,5),Vector3(115,3,-24)],
	["swordbase",4,Vector3(-25,7,-22),Vector3(-15,45,0)],
	["ramp",4,Vector3(-10,3,-1),Vector3(1,1,-4)],
	["beds",4,Vector3(2.1,0.61,-1.3),Vector3(1,0.52,-2)],
	["stair",4,Vector3(-0.4,1.1,-5),Vector3(0,3,0)],
	["copper",3,Vector3(-1,0.05,-1),Vector3(-0.2,4,1)]]

func run()->void:
	_stage()
	var path:=ProjectSettings.globalize_path("res://../qa/evidence/jing_relief/flight.mjpeg")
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
	print("SUMMIT FLIGHT ",frames," frames / ",faults," faults")
	quit(int(frames!=1440 or faults>0))
