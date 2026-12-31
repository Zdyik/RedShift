extends "res://tests/audit_vesper.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/eg_vesper.gd -- review
## Optional: before, rooms_only, transit_only. The chase rig uses a fixed
## distance/time on the production track and a single vehicle on the express.
var baseline:=false

func _visit(i:int):
	var key:String=AREAS[i]
	if city.origin!=Plan.STOPS[i]:
		city.arrive(Plan.STOPS[i])
		await _settle()
	await _walk_view(key+"_entrance",Vector3(10.61,.14,52.5),-90.,5.)
	if not city.visits.ready_door:
		_miss(key+"_door")
		return
	_key(KEY_F)
	for j in 25:await process_frame
	if not is_instance_valid(city.visits.storey):
		_miss(key+"_storey")
		return
	await _walk_view(key+"_lobby",Vector3(16.4,.14,52.5),-90.,3.)
	await _walk_view(key+"_lift",Vector3(33.8,.14,52.5),-90.,0.)
	if city.visits.ready_lift:
		_key(KEY_F)
		_key(KEY_END)
		_key(KEY_ENTER)
		for j in 43:await process_frame
	if city.visits.level>1 and city.visits.level==city.visits.top:
		await _walk_view(key+"_penthouse",city.visits.storey.to_global(Vector3(14.,.02,-45.)),-124.,-5.)
	else:_miss(key+"_top")
	city.visits.reset(city)
	_look(Plan.spawn_at(city.origin),9.,8.)
	await _settle()

func _train(x:float,eye:Vector3):
	city.transit._elapsed=(x-7.2+53.)/24.
	city.transit._trains(eye,Vector3.ZERO)

func _car(x:float,eye:Vector3,braking:bool):
	var fleet=city.transit._fleet
	var road=city.transit.rapid.roads[Vector3i(0,1,0)]
	var at:=Transform3D(road.facing,road.start-road.facing.z*x)
	fleet.submit(3,at,eye.distance_squared_to(at.origin),fleet.colours[20],-x if braking else x)
	fleet.finish()

func _roll(key:String):
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_jpg(output+key+".jpg",.95)!=OK:_miss(key)

func _transport():
	await _district(0)
	lens_block.near=.042
	for j in 3:await process_frame
	city.set_process(false)
	for row in [
		["market_train",Vector3(4.,1.76,43.),Vector3(16.,70.,-36.),63.],
		["market_rail",Vector3(2.,1.77,13.),Vector3(6.,4.,5.),68.],
		["train_near",Vector3(2.91,14.92,6.75),Vector3(0.,14.94,0.),46.],
		["train_mid",Vector3(5.,11.,36.),Vector3(0.,14.92,0.),28.],
		["train_far",Vector3(1.,22.,138.),Vector3(0.,14.76,0.),9.]]:
		_train(0.,row[1])
		await _view(row[0],row[1],row[2],row[3])
	if not baseline:
		lens_block.fov=43.
		for j in range(-12,30):
			var x:=j*.8-11.6
			var eye:=Vector3(4.+x*.37,13.49,9.)
			_train(x,eye)
			lens_block.look_at_from_position(eye,Vector3(x*.55,14.93,0.))
			if j<0:await RenderingServer.frame_post_draw
			else:await _roll("train_motion_%02d"%j)
	if not city.transit.rapid.roads.has(Vector3i(0,1,0)):
		_miss("express_road")
		return
	var center:Vector3=city.transit.rapid.roads[Vector3i(0,1,0)].start+Vector3.RIGHT*102.
	for row in [["near",4.13,1.16,.083,.85,45.],["mid",18.,2.12,.37,1.,21.],["far",78.,1.09,.74,1.,9.]]:
		var eye:=center+Vector3(-row[1],row[3],-row[2])
		_car(102.,eye,false)
		await _view("chassis_"+row[0],eye,center+Vector3.UP*row[4],row[5])
	if not baseline:
		lens_block.fov=37.
		for j in range(-12,30):
			var t:=j/30.
			var x:=t*15.-3.*maxf(0.,t-.35)**2
			var eye:=center+Vector3(x-5.,.22,-1.87)
			_car(102.+x,eye,j>10)
			lens_block.look_at_from_position(eye,center+Vector3(x,.84,0.))
			if j<0:await RenderingServer.frame_post_draw
			else:await _roll("chassis_motion_%02d"%j)
	city.set_process(true)
	city._aerial(false)

func _run() -> void:
	seed(83041)
	Engine.max_fps=0
	baseline="before" in OS.get_cmdline_user_args()
	output=ProjectSettings.globalize_path("res://../qa/evidence/eg/"+("before/" if baseline else "")+"vesper/")
	DirAccess.make_dir_recursive_absolute(output)
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	city.hud.hide_hud=true
	city.hud.queue_redraw()
	if "rooms_only" not in OS.get_cmdline_user_args():await _transport()
	if "transit_only" not in OS.get_cmdline_user_args():
		for i in AREAS.size():await _visit(i)
	city.queue_free()
	for j in 12:await process_frame
	print("VESPER EG ",captured.size()," JPG, ",missed," misses")
	quit(int(missed>0))
