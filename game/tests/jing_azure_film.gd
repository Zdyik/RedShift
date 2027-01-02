extends "res://tests/jing_azure.gd"
## Native fixed 30 Hz frames. No fades, time ramps, weather overrides or
## treatment of the render. Camera offsets are relative to the stills.
const RIDE:=[
	["arch",4,Vector3(17.,3.,-1.),Vector3(52.,25.,32.)],
	["city",4,Vector3(7.,34.,-65.),Vector3(1.,48.,0.)],
	["veil",7,Vector3(-61.,115.,-57.),Vector3(-19.,-2.,-8.)],
	["stream",4,Vector3(-5.,4.,-1.),Vector3(-1.,2.,0.)],
	["cliff",5,Vector3(52.,13.,-23.),Vector3(17.,10.,0.)],
	["sword_sun",4,Vector3(-21.,8.,-4.),Vector3(1.,5.,0.)],
	["needle",3,Vector3(-2.6,.38,-.75),Vector3(.0,-1.,3.)],
	["herb_side",4,Vector3(15.,-3.,-3.),Vector3(1.,.0,0.)],
	["aroma",4,Vector3(-1.7,.61,1.58),Vector3(.12,.62,.1)],
	["riversun",4,Vector3(-11.,3.8,.0),Vector3(-14.,-.78,0.)],
	["sword_light",4,Vector3(25.,-6.,-13.),Vector3(1.,0.,0.)],
	["midnight",5,Vector3(16.,3.6,-3.),Vector3(0.,2.,-2.)],
	["moon",4,Vector3(-16.,5.,-5.),Vector3(-1.,14.,-5.)]]

func run()->void:
	_stage()
	var path:=ProjectSettings.globalize_path("res://../qa/evidence/jing_azure/flight.mjpeg")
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
	print("SKY FLIGHT ",frames," frames / ",faults," faults")
	quit(int(frames!=1680 or faults>0))
