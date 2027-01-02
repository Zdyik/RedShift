extends "res://tests/vesper_optics.gd"
## --fixed-fps 30 --write-movie street.avi --script res://tests/vesper_fleet_drive.gd -- review
## Track existing drivers. No replacements or changes to the traffic clock.
const Cars=preload("res://scripts/vesper/motor_body.gd")
const Flow=preload("res://scripts/vesper/motor_flow.gd")
var lens:=Camera3D.new()
var seen:Dictionary={}
var shots:=0

func _run():
	if not OS.get_cmdline_user_args().has("review"):
		lens.free()
		quit(1)
		return
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	p.actor.hide()
	city.hud.hide_hud=true
	city.hud.queue_redraw()
	city.visits.hide()
	city.add_child(lens)
	lens.near=.044
	lens.far=1150.
	lens.make_current()
	_look(Vector3(7.67,.02,76.),0.,0.)
	await _settle()
	lens.make_current()
	await _street()
	for i in 8:
		await _follow(i)
	print("FLEET TRACKS ",shots," distinct ",seen.size())
	city.queue_free()
	for j in 8:await process_frame
	quit(int(shots<4))

func _street():
	lens.fov=40.
	for i in 122:
		await RenderingServer.frame_pre_draw
		lens.look_at_from_position(Vector3(6.64,.85+.007*i,28.8-.031*i),Vector3(.43,1.22,7.))
		if i==8:print("CUT street ",Engine.get_frames_drawn()," 110")

func _follow(take:int):
	var traffic:Flow=city.transit.flow
	var road:Flow.Lane
	var hero:Flow.Driver
	for attempt in 5:
		var best:=-INF
		for lane:Flow.Lane in traffic.lanes.values():
			if lane.grade or lane.lateral!=Flow.OFFSET:continue
			for car in lane.cars:
				if car.s<21. or car.s>124. or car.speed<5. or car.hold>0.:continue
				var pose:=traffic.pose(lane,car)
				if pose.origin.distance_squared_to(p.position)>140.*140.:continue
				var score:=(9. if car.kind>=7 else .0)-.037*absf(car.s-62.)-.024*pose.origin.distance_to(p.position)
				if car.kind in [9,10,13,14,15,16]:score+=2.5
				if seen.has(car.kind):score-=30.
				if score>best:
					best=score
					road=lane
					hero=car
		if best> -15.:break
		for j in 15:await process_frame
	if not hero:return
	var span:=Cars.size(hero.kind)
	var ahead:=take%3!=1
	var sign_z:=-1. if ahead else 1.
	lens.fov=34.
	var r:=clampf(maxf(6.52*span.z/4.62,span.y*3.21),5.34,8.9)
	seen[hero.kind]=true
	shots+=1
	for i in 112:
		await RenderingServer.frame_pre_draw
		if not hero in road.cars:break
		var pose:=traffic.pose(road,hero)
		var t:=smoothstep(.0,1.,i/111.)
		if take%4>=2:t=1.-t
		var side:=lerpf(1.77,4.42,t)
		var z:=sign_z*sqrt(r*r-side*side)
		var y:=lerpf(maxf(.67,span.y*.52),span.y+.45,t)
		lens.look_at_from_position(pose*Vector3(side,y,z),pose*Vector3(.0,span.y*.456,sign_z*.23))
		if i==6:print("CUT ",Cars.NAMES[hero.kind].get_slice(" ",0)," ",Engine.get_frames_drawn()," 102")
