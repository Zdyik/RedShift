extends "res://tests/vesper_optics.gd"
## Seven live traffic views. No test vehicles or changes to the simulation.
const Express=preload("res://scripts/vesper/motor_express.gd")
var cam:=Camera3D.new()
var count:=0
func _run():
	if not OS.get_cmdline_user_args().has("review"):
		cam.free()
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/take2/")
	DirAccess.make_dir_recursive_absolute(output)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	city.visits.get_parent().hide()
	p.actor.hide()
	city.add_child(cam)
	cam.near=.04
	cam.far=1500.
	cam.make_current()
	_look(Vector3(210.,.123,212.),0.,0.)
	await _settle()
	await _crane(Vector3(190.3,2.8,228.),Vector3(194.,3.3,215.),Vector3(193.,9.8,192.),62.,108)
	await _crane(Vector3(292.,62.,316.),Vector3(337.,54.,279.),Vector3(230.,23.,222.),56.,126)
	await _ride(-1,156)
	await _crane(Vector3(207.,2.1,209.),Vector3(215.,2.9,209.),Vector3(247.,25.,247.),69.,96)
	await _ride(1,144)
	await _crane(Vector3(285.,46.,191.),Vector3(289.,48.,223.),Vector3(215.,22.,220.),51.,108)
	city.arrive(Plan.STOPS[2])
	await _settle()
	_look(Vector3(266.,.125,263.),0.,0.)
	cam.make_current()
	await _settle()
	await _crane(Vector3(340.,34.,298.),Vector3(299.,53.,340.),Vector3(239.,25.,235.),48.,132)
	city.queue_free()
	for j in 10:await process_frame
	print("SEQUENCE ",count)
	quit()

func _crane(a:Vector3,b:Vector3,subject:Vector3,fov:float,n:int):
	cam.fov=fov
	cam.look_at_from_position(a,subject)
	for j in 7:await process_frame
	for i in n:
		cam.look_at_from_position(a.lerp(b,float(i)/n),subject)
		await _frame()

func _ride(side:int,n:int):
	var sim:Express=city.transit.rapid
	var road:Express.Road=sim.roads[Vector3i(1,1,Express.RAMP)]
	var hero:Express.Flow.Driver
	var best:=-INF
	for car in road.traffic:
		if car.s<129. or car.s>377.:continue
		var score:float=(7. if car.kind in [1,4,9,10,15,16] else 3.)-.005*absf(car.s-241.)
		if score>best:
			hero=car
			best=score
	if not hero:
		printerr("Missing subject")
		quit(1)
		return
	print("PACING ",hero.kind," from ",hero.s)
	cam.fov=37.
	for j in range(-7,n):
		await RenderingServer.frame_pre_draw
		var f=city.transit.flow
		var s:float=hero.s-hero.last_move*(1.-f.accumulator/Express.DT)
		var t:=smoothstep(0.,1.,float(j)/n)
		var pose:=Express.pose(road,s,f.axles[hero.kind])
		var pivot:=Express.pose(road,s-6.95*side,f.axles[hero.kind])
		var eye:=pivot*Vector3(-1.48+t*2.86,1.32+t*.78,0.)
		cam.look_at_from_position(eye,pose*Vector3(0.,.88,.31*side))
		if j>=0:await _frame()

func _frame():
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(output+"%04d.jpg"%count,.947)!=OK:
		quit(1)
		return
	count+=1
