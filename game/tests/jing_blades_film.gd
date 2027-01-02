extends "res://tests/jing_blades.gd"
## Native fixed 30 Hz frames. No fades, time ramps, weather overrides or
## treatment of the render. Camera offsets are relative to the stills.
const RIDE:=[
	["trinity",4,Vector3(-40,7,-21),Vector3(-2,0,0)],
	["crown",4,Vector3(-14,1.4,.8),Vector3(0,-1,0)],
	["portico",4,Vector3(7,1.9,-4.),Vector3(0,1,-1)],
	["court",4,Vector3(-3.8,1.,-.53),Vector3.ZERO],
	["guard",4,Vector3(-1.79,-.26,-.61),Vector3(0,.02,0)],
	["edge",4,Vector3(.825,1.73,.2),Vector3(0,1.54,0)],
	["moon",4,Vector3(-2.51,-1.45,-.48),Vector3(0,-.12,0)],
	["seal",4,Vector3(49,9,-17),Vector3(0,2,0)],
	["lock",4,Vector3(26,-5,-8),Vector3(0,-1,0)],
	["ride",4,Vector3(.63,-.93,-2.43),Vector3.ZERO],
	["trail",4,Vector3(1.22,-1.3,-2.2),Vector3(0,0,-.96)],
	["gold",4,Vector3(-31,17,22),Vector3(0,3,0)]]

func run()->void:
	_stage()
	var path:=ProjectSettings.globalize_path("res://../qa/evidence/jing_blades/flight.mjpeg")
	var film:=FileAccess.open(path,FileAccess.WRITE)
	if not film:
		quit(1)
		return
	var frames:=0
	for cut in RIDE:
		var row:Array=plates().filter(func(r):return r[0]==cut[0]).front()
		await shoot("flight",row)
		pose(row)
		for j in 8:await RenderingServer.frame_post_draw
		var start:=camera.position
		var target:Vector3=start+(row[3]-row[2])
		var count:int=cut[1]*30
		for i in count:
			var x:=float(i)/(count-1)
			var t:=lerpf(x,smoothstep(0.,1.,x),.38)
			var follow:=Vector3.ZERO
			if cut[0]=="trail":
				follow=Vector3.FORWARD*(i*.72)
				world.mounts.effects.flight(Transform3D(Basis.IDENTITY,fly_point+follow),21.6,(33+i)/30.,1./30.)
			camera.position=start+cut[2]*t+follow
			camera.look_at(target+cut[3]*t+follow)
			await RenderingServer.frame_post_draw
			film.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.958))
			frames+=1
		print("CUT ",cut[0]," end ",frames)
	film.close()
	world.queue_free()
	for i in 28:await process_frame
	print("JIAN FLIGHT ",frames," frames / ",faults," faults")
	quit(int(frames!=1440 or faults>0))
