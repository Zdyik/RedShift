extends "res://tests/vesper_meridian_drive.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_flights_photo.gd -- review clouds [video]
const Route = preload("res://scripts/vesper/airways.gd")
var district := 0
var recording := false
var errors := 0
var traffic
var filter: PackedStringArray

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.has("review") or args.size()<2:
		cam.free()
		quit(1)
		return
	seed(83041)
	recording = args.has("video")
	filter = args.slice(2)
	output = ProjectSettings.globalize_path("res://../qa/vesper/roads/"+args[1].validate_filename()+"/")
	DirAccess.make_dir_recursive_absolute(output)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	traffic=city.air_traffic
	await _settle()
	_key(KEY_H)
	city.visits.get_parent().hide()
	p.actor.hide()
	city.add_child(cam)
	cam.near=.04
	cam.far=1500.
	cam.make_current()
	if recording:
		await _film()
	else:
		for i in 6:
			if filter.size()>0 and not Array(filter).any(func(k):return k.ends_with(str(i))): continue
			await _stop(i)
			await _shots(i)
	city.queue_free()
	for i in 10:await process_frame
	print("SEQUENCE ",count," errors ",errors)
	quit(int(errors>0))

func _stop(id:int) -> void:
	district=id
	if city.origin!=Plan.STOPS[id]:
		city.arrive(Plan.STOPS[id])
		await _settle()
		cam.make_current()

func _picture(key:String,at:Vector3,aim:Vector3,fov:float,t:float) -> void:
	key+=str(district)
	if not filter.is_empty() and not key in filter:return
	cam.fov=fov
	cam.look_at_from_position(at,aim)
	traffic.elapsed=t-.4
	for j in 12:await RenderingServer.frame_post_draw
	if root.get_camera_3d()!=cam or root.get_texture().get_image().save_jpg(output+key+".jpg",.972)!=OK:errors+=1
	print(key," time ",traffic.elapsed)
	count+=1

func _shots(i:int) -> void:
	var gate:Vector2i = Plan.STOPS[i]
	var ship: Route = Route.circuit(gate+Vector2i.UP,i)
	var fly: Route = Route.corridor(Route.EW,gate.y)
	var pass_time := 6.+i*1.7
	var t := fposmod((PI*.5-ship.phase)/ship.speed,TAU/absf(ship.speed))
	var pos := ship.pose(t,gate,Vector3.ZERO).origin
	var copter := fly.pose(pass_time,gate,Vector3.ZERO).origin
	await _picture("vista",Vector3(7.,70.,0.),Vector3(90.,138.,-104.),72.,4.)
	await _picture("walk",Vector3(14.,1.72,-18.),Vector3(88.,133.,-106.),63.,t+23.)
	await _picture("floor",Vector3(12.,1.75,-52.),Vector3(91.,168.,-101.),72.,t+34.)
	await _picture("cloud",Vector3(161.,91.,-5.),Vector3(77.,137.,-108.),48.,pass_time+9.)
	await _picture("top",Vector3(4.,211.,-13.),Vector3(121.,142.,-115.),58.,t+11.)
	await _picture("side",Vector3(178.,152.,-129.),Vector3(57.,128.,-85.),49.,pass_time+2.)
	await _picture("stage",Vector3(0.,125.,-57.),Vector3(93.,125.,-91.),65.,pass_time+5.)
	await _picture("show",Vector3(171.,105.,-51.),Vector3(81.,137.,-93.),54.,pass_time+6.)
	await _picture("cruise",pos+Vector3(41.*ship.direction,14.,-105.),pos,34.,t)
	await _picture("cradle",pos+Vector3(-56.*ship.direction,-18.,-81.),pos,40.,t)
	await _picture("ship",Vector3(7.,ship.altitude+48.,-4.),pos,44.,t+19.)
	await _picture("rotor",copter+Vector3(15.*fly.direction,5.,-22.),copter,27.,pass_time)
	await _picture("skids",copter+Vector3(16.*fly.direction,-5.,-18.),copter,29.,pass_time)
	await _picture("rescue",copter+Vector3(9.*fly.direction,13.,-33.),copter,28.,pass_time)
	await _picture("pair",Vector3(4.,120.,-44.),copter+Vector3(0.,0.,-26.),44.,pass_time)
	await _picture("sky",Vector3(0.,164.,-193.),Vector3(118.,187.,-67.),56.,pass_time)
	var stage:Vector4=city.street.sky_media.shows.SHOWS[i]
	var hub:=Vector3(stage.x,stage.y,stage.z-192.)
	await _picture("issue",Vector3(11.,78.,-9.),hub-Vector3.UP*8.,49.,t+32.)
	await _picture("deck",Vector3(5.,115.,-30.),hub-Vector3.UP*9.,51.,t+19.)
	await _picture("angle",Vector3(30.,41.,-24.),hub-Vector3.UP*7.,50.,t+10.)
	await _picture("back",Vector3(155.,101.,-152.),hub-Vector3.UP*6.,56.,t+31.)
	var seat:Vector3=city.street.sky_media.shows.MOUNTS[i]-Vector3(0.,0.,192.)
	var swivel:=seat+Vector3.UP*.79
	var focus:=swivel+swivel.direction_to(hub)*.35
	await _picture("lamp",seat+Vector3(-1.22,2.36,1.77),swivel,46.,t)
	await _picture("lit",seat+Vector3(-2.92,2.19,2.52),focus+Vector3.UP*.75,58.,t)
	await _picture("throw",seat+Vector3(-5.1,1.66,6.1),swivel.lerp(hub,.124),94.,t)
	await _picture("abyss",Vector3(70.,280.,-31.),Vector3(98.,365.,-227.),68.,t+34.)

func _film() -> void:
	traffic.sound=true
	city.sfx.scene("vesper","","street","wind")
	# Each cut starts with a short preroll for temporal fog and the mixer.
	# Keep the in-engine frame numbers so that loading can be cut from AVI.
	if filter.has("optics"):
		await _optics()
		return
	await _pass("courier",Vector3(9.,9.,-13.),Vector3(26.,20.,-22.),
		Vector3(93.,123.,-98.),Vector3(94.,144.,-99.),61.,71.,111)
	await _escort("meridian",true,85)
	await _stop(1)
	await _pass("factory",Vector3(18.,41.,-17.),Vector3(41.,57.,-26.),
		Vector3(95.,132.,-99.),Vector3(96.,142.,-96.),54.,3.,125)
	await _pass("clouds",Vector3(70.,272.,-31.),Vector3(108.,309.,-46.),
		Vector3(112.,357.,-227.),Vector3(94.,360.,-226.),68.,28.,96)
	await _stop(2)
	await _pass("iris",Vector3(9.,34.,-17.),Vector3(24.,46.,-15.),
		Vector3(51.,125.,-65.),Vector3(48.,134.,-60.),53.,32.,111)
	await _stop(3)
	await _pass("music",Vector3(21.,31.,-21.),Vector3(47.,49.,-25.),
		Vector3(91.,117.,-83.),Vector3(89.,132.,-84.),58.,3.,121)
	await _stop(4)
	await _pass("scent",Vector3(9.,8.,-17.),Vector3(29.,47.,-20.),
		Vector3(99.,121.,-105.),Vector3(96.,129.,-98.),54.,8.,113)
	await _stop(5)
	await _pass("brass",Vector3(10.,39.,-32.),Vector3(29.,59.,-19.),
		Vector3(95.,105.,-107.),Vector3(95.,117.,-98.),53.,5.,133)

# Street sightlines, the emitter, and a lateral move to see the far gears.
func _optics() -> void:
	await _pass("market",Vector3(5.,54.,-13.),Vector3(31.,65.,-21.),
		Vector3(95.,121.,-96.),Vector3(95.,134.,-96.),49.,11.,111)
	await _stop(1)
	var head:Vector3=city.street.sky_media.shows.MOUNTS[1]-Vector3(0.,0.,192.)
	await _pass("lantern",head+Vector3(-1.11,2.53,1.54),head+Vector3(-2.42,2.21,2.27),
		head+Vector3.UP*.86,head+Vector3.UP*1.38,47.,6.,80)
	await _pass("fan",Vector3(32.,41.,-23.),Vector3(12.,88.,-14.),
		Vector3(95.,126.,-96.),Vector3(96.,140.,-96.),48.,3.,133)
	await _stop(2)
	await _pass("iris",Vector3(8.,28.,-17.),Vector3(27.,42.,-20.),
		Vector3(52.,120.,-65.),Vector3(48.,134.,-61.),55.,32.,111)
	await _stop(3)
	await _pass("lyra",Vector3(5.,8.,-21.),Vector3(32.,29.,-22.),
		Vector3(91.,117.,-83.),Vector3(89.,134.,-81.),54.,3.,121)
	await _stop(4)
	await _pass("flora",Vector3(10.,13.,-17.),Vector3(31.,48.,-23.),
		Vector3(98.,117.,-99.),Vector3(96.,128.,-97.),52.,8.,120)
	await _stop(5)
	await _pass("clock",Vector3(14.,5.,-14.),Vector3(34.,27.,-23.),
		Vector3(95.,104.,-98.),Vector3(95.,113.,-98.),52.,5.,104)
	await _pass("gears",Vector3(12.,88.,-18.),Vector3(3.,119.,-53.),
		Vector3(96.,115.,-96.),Vector3(96.,119.,-96.),48.,9.,130)

func _pass(label:String,from:Vector3,to:Vector3,first:Vector3,last:Vector3,lens:float,stamp:float,n:int) -> void:
	cam.fov=lens
	traffic.elapsed=stamp-16./30.
	for i in range(-16,n):
		await RenderingServer.frame_pre_draw
		var u:=clampf(float(i)/(n-1),0.,1.)
		cam.look_at_from_position(from.lerp(to,u),first.lerp(last,u))
		if i==0: print("CUT ",label," ",Engine.get_frames_drawn()," ",n)
		if i>=0:count+=1

func _escort(label:String,ship:bool,n:int) -> void:
	var gate:Vector2i=Plan.STOPS[district]
	var path:Route=Route.circuit(gate+Vector2i.UP,district) if ship else Route.corridor(Route.EW,gate.y)
	var t:=fposmod((PI*.5-path.phase)/path.speed,TAU/absf(path.speed)) if ship else 6.+district*1.7
	traffic.elapsed=t-(n*.5+16.)/30.
	cam.fov=38. if ship else (28. if district==0 else 32.)
	for i in range(-16,n):
		await RenderingServer.frame_pre_draw
		var u:=clampf(float(i)/(n-1),0.,1.)
		var pos:=path.pose(traffic.elapsed,gate,Vector3.ZERO).origin
		var off:=Vector3((18.-12.*u)*path.direction,6.-10.*u,-24.+2.*u)
		if district==1: off=Vector3((21.-7.*u)*path.direction,-6.+6.*u,-23.)
		if ship: off=Vector3((-51.+32.*u)*path.direction,-17.+25.*u,-94.)
		cam.look_at_from_position(pos+off,pos)
		if i==0: print("CUT ",label," ",Engine.get_frames_drawn()," ",n)
		if i>=0:count+=1
