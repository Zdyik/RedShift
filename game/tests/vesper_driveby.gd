extends "res://tests/vesper_optics.gd"
## Fixed 30 fps, scene frames only. No staging, spawned vehicles or replay.
func _run():
	if not OS.get_cmdline_user_args().has("review"):
		quit(1)
		return
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/driveby/")
	DirAccess.make_dir_recursive_absolute(output)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_key(KEY_H)
	city.visits.get_parent().hide()
	p.actor.hide()
	var lens:=Camera3D.new()
	city.add_child(lens)
	lens.near=.035
	lens.far=1500.
	lens.make_current()
	var index:=0
	for shot in [
		[Vector3(6.2,.01,15.),Vector3(-5.7,1.17,6.2),Vector3(12.,2.4,.3),52.,150],
		[Vector3(185.6,.01,211.),Vector3(186.,18.,224.),Vector3(199.,5.,187.),52.,144],
		[Vector3(308.,.01,198.6),Vector3(326.,1.78,190.),Vector3(275.,5.22,190.),35.,132],
		[Vector3(6.2,.01,28.),Vector3(6.52,1.1,38.),Vector3(1.2,1.23,15.),34.,84],
		[Vector3(6.2,.01,13.),Vector3(6.93,1.51,14.4),Vector3(-2.,1.3,-1.),45.,174],
	]:
		_look(shot[0],0.,0.)
		lens.fov=shot[3]
		lens.look_at_from_position(shot[1],shot[2])
		lens.make_current()
		await _settle()
		print("SHOT ",index," traffic clock ",city.transit.flow.clock)
		for i in shot[4]:
			await RenderingServer.frame_post_draw
			var err:=root.get_texture().get_image().save_jpg(output+"%04d.jpg"%index,.951)
			if err!=OK:
				printerr(error_string(err))
				quit(1)
				return
			index+=1
	# Track an actual car on the approach. Only the camera moves.
	_look(Vector3(198.4,.01,210.),0.,0.)
	await _settle()
	var flow=city.transit.flow
	var hero
	var best:=-INF
	for wait in 1500:
		for lane in flow.lanes.values():
			if not lane.grade or not lane.split or lane.cell.y!=1:continue
			for car in lane.cars:
				if car.speed<6. or car.s<142. or car.s>180.:continue
				var score:float=(48. if car.kind in [1,9,10,15] else 23.)-absf(car.s-154.)
				if score>best:
					best=score
					hero=car
		if hero:break
		await process_frame
	if not hero:
		printerr("No vehicle available for tracking")
		quit(1)
		return
	print("TRACK ",hero.kind," at ",hero.s)
	lens.fov=32.
	for j in 147:
		await RenderingServer.frame_pre_draw
		for lane in flow.lanes.values():
			if not hero in lane.cars:continue
			var pose:Transform3D=flow.pose(lane,hero)
			var t:=smoothstep(0.,1.,j/144.)
			lens.look_at_from_position(pose*Vector3(-1.28-2.16*t,1.23+.65*t,-6.72+t),pose*Vector3(0.,.84,-.4))
			break
		await RenderingServer.frame_post_draw
		if j<3:continue
		if root.get_texture().get_image().save_jpg(output+"%04d.jpg"%index,.951)!=OK:
			quit(1)
			return
		index+=1
	city.queue_free()
	for i in 10:await process_frame
	print("FRAMES ",index)
	quit()
