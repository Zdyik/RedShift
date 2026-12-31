extends "res://tests/vesper_blocks.gd"
## --path game --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/audit_vesper.gd -- review
## One live city, one active camera. Preserve the game lighting and weather.
const SuiteKit = preload("res://scripts/relay_suite.gd")
const AREAS := ["market","kiln","zenith","afterglow","gardens","brass"]
var captured := {}
var missed := 0
var private_sites := {}
var walls_seen := {}

func _miss(id:String) -> void:
	missed+=1
	printerr("VESPER MISSED ",id," at ",city.origin)

func _record(id:String,lens:Camera3D) -> void:
	lens.reset_physics_interpolation()
	# Discard temporal history after a camera cut, then read back once.
	for i in 14: await RenderingServer.frame_post_draw
	if captured.has(id) or root.get_camera_3d()!=lens:
		_miss(id)
		return
	var frame:=root.get_texture().get_image()
	if frame==null or frame.is_empty() or frame.save_jpg(output+id+".jpg",.95)!=OK:
		_miss(id)
		return
	captured[id]=true
	print("VESPER SHOT ",captured.size()," ",id," origin=",city.origin," eye=",lens.global_position)
	await process_frame

func _walk_view(id:String,pos:Vector3,yaw:float,pitch:float) -> void:
	_look(pos,yaw,pitch)
	# Crossing a block boundary schedules new streets on the physics tick.
	await physics_frame
	await process_frame
	if city.loading or not city.jobs.is_empty(): await _settle()
	await _record(id,p.cam)
	if "bc" in OS.get_cmdline_user_args():
		if id=="shore_rail":
			for frame in 48:
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_jpg(output+"rain_%02d.jpg"%frame,.94)!=OK:_miss("rain_"+str(frame))
		if id in ["market_entrance","shore_rail","gardens_rain_walk"]:
			var right:=p.cam.global_basis.x
			for side in [-1,1]:
				_look(pos+right*float(side)*.87,yaw,pitch)
				await _record(id+"_shift"+str(side),p.cam)
			_look(pos,yaw,pitch)

func _market_walk() -> void:
	await _walk_view("market_gate",Vector3(6.2,.003,65.),9.,8.)
	var reader:Transform3D=city.port.beacon.global_transform
	await _walk_view("market_skyport",reader*Vector3(0.,.02,3.1),rad_to_deg(reader.basis.get_euler().y),-4.)
	await _walk_view("market_alley",Vector3(11.,.14,92.),-31.,4.)
	await _walk_view("market_counter",Vector3(10.65,.14,140.),-84.,1.)
	await _walk_view("market_worktop",Vector3(11.47,.14,139.38),-107.,-24.)
	await _walk_view("market_substation",Vector3(97.92,.14,66.62),-73.,-22.)
	await _walk_view("market_posters",Vector3(97.8,.14,58.3),-91.,-3.)
	await _walk_view("market_rail",Vector3(2.,.01,13.),-31.,14.)
	await _walk_view("market_crossing",Vector3(1.2,.01,17.),-112.,-4.)
	await _walk_view("market_gutter",Vector3(7.07,.01,20.38),-52.,-52.)
	await _walk_view("market_wet_street",Vector3(-4.6,.01,30.),-6.,-13.)
	await _walk_view("market_taxi",Vector3(-3.,.01,41.6),38.,-12.)

func _plaza(i:int,key:String) -> void:
	await _walk_view(key+"_square",Vector3(96.,.15,-40.),0.,14.)
	await _walk_view(key+"_landmark",Vector3(96.,.15,-58.),1.,-2.)
	if i==0:
		await _walk_view("market_bed",Vector3(59.,.15,-25.77),0.,-16.)
		await _walk_view("market_bench",Vector3(54.99,.15,-33.45),-144.,-27.)
		await _walk_view("market_stockpot",Vector3(86.36,.15,-61.82),-32.,-22.)
		await _walk_view("market_vendor",Vector3(89.44,.15,-61.17),41.,-24.)
	elif i==2:
		await _walk_view("zenith_terminal",Vector3(105.2,.15,-55.6),7.,0.)
	elif i==4:
		await _walk_view("gardens_understory",Vector3(55.08,.15,-26.05),-28.,-22.)
		await _walk_view("gardens_canopy",Vector3(101.6,.15,-54.75),-32.,24.)
		await _walk_view("gardens_rain_walk",Vector3(51.3,.15,-25.6),-67.,-2.)
		var side:=-1. if hash(Plan.STOPS[4]+Vector2i.UP)&1 else 1.
		await _walk_view("gardens_terrace",Vector3(96.-side*14.,.15,-51.2),side*17.,8.)

func _rooms(key:String,all_kinds:bool) -> void:
	var s=city.visits.storey
	var seen:={}
	for j in s.suites.rooms.size():
		var kind:int=s.suites.kinds[j]
		if seen.has(kind):continue
		var room:Transform3D=s.global_transform*s.suites.rooms[j]
		var label:String=SuiteKit.NAMES[kind].to_lower().replace(" ","_")
		# Enter from the clear central strip so the real furnishing streamer
		# mounts this room before its contents are photographed.
		await _walk_view(key+"_suite_"+label,room*Vector3(0.,.025,3.23),rad_to_deg(room.basis.get_euler().y),-7.)
		if not s.suites.active.has(j):_miss(label+"_furnishings")
		seen[kind]=true
		if not all_kinds or seen.size()==SuiteKit.NAMES.size():break
	if all_kinds and seen.size()!=SuiteKit.NAMES.size():_miss(key+"_suite_set")

func _interior(i:int,key:String) -> void:
	# Every district stop has a west entrance on its first lot.
	await _walk_view(key+"_entrance",Vector3(10.61,.14,52.5),-90.,5.)
	if not city.visits.ready_door:
		_miss(key+"_door")
		return
	_key(KEY_F)
	for k in 25:await process_frame
	if not is_instance_valid(city.visits.storey):
		_miss(key+"_storey")
		return
	await _walk_view(key+"_lobby",Vector3(16.4,.14,52.5),-90.,3.)
	if i==0:
		await _walk_view("market_gallery",Vector3(25.,.14,64.5),-180.,1.)
		await _walk_view("market_library",Vector3(22.,.14,68.),90.,-7.)
	await _rooms(key,i==0)
	if i in [0,2,4]:
		await _walk_view(key+"_lift_hall",Vector3(30.7,.14,51.7),-99.,2.)
		await _walk_view(key+"_lift",Vector3(33.8,.14,52.5),-90.,0.)
		if city.visits.ready_lift:
			_key(KEY_F)
			_key(KEY_END)
			_key(KEY_ENTER)
			for k in 43:await process_frame
		if city.visits.level>1 and city.visits.level==city.visits.top:
			await _record(key+"_upper_gallery",p.cam)
			await _rooms(key+"_upper",false)
			await _walk_view(key+"_penthouse",city.visits.storey.to_global(Vector3(14.,.02,-45.)),-124.,-5.)
		else:_miss(key+"_top_floor")
	city.visits.reset(city)
	_look(Plan.spawn_at(city.origin),9.,8.)
	await _settle()

func _sky(i:int,key:String) -> void:
	await _district(i)
	lens_block.near=.05
	var h:float=[175.,107.,220.,145.,126.,96.][i]
	await _view(key+"_cluster",Vector3(0.,h,0.),Vector3(100.,h*.8,-330.),67.)
	if i==0:
		await _view("market_avenue",Vector3(0.,162.,0.),Vector3(86.,83.,-647.),44.)
		await _view("market_high",Vector3(0.,385.,0.),Vector3(410.,127.,-519.),63.)
		await _view("market_train",Vector3(4.,1.76,43.),Vector3(16.,70.,-36.),63.)
		await _view("market_lantern",Vector3(6.09,6.58,35.91),Vector3(7.63,7.1,34.),45.)
	elif i==2:
		await _view("zenith_glazing",Vector3(0.,108.,0.),Vector3(-455.,109.,-134.),59.)
		await _view("zenith_high",Vector3(0.,244.,0.),Vector3(308.,101.,-714.),49.)
	elif i==4:
		await _view("gardens_catwalk",Vector3(15.59,83.52,49.11),Vector3(17.03,82.98,46.67),49.)
		await _view("gardens_roof",Vector3(24.96,95.2,22.27),Vector3(23.39,94.5,24.75),49.)
	for kind in WALLS.size():
		if walls_seen.has(kind):continue
		var wall:=_wall(kind)
		if wall.is_empty():continue
		var aim:Vector3=wall[0]
		var n:Vector3=wall[1]
		var shot:Array=WALLS[kind]
		await _view("wall_"+shot[0],aim+n*shot[1]+n.cross(Vector3.UP)*shot[2]+Vector3.UP*1.3,aim,shot[4])
		walls_seen[kind]=true
	for shot in [[1,2,"jamb",2.55,-5.2,.4],[3,5,"arch",2.8,-5.8,.3],[3,4,"ledge",3.9,4.8,1.9],[3,3,"soffit",3.3,2.65,-3.3]]:
		if shot[0]!=i:continue
		var wall:=_wall(shot[1])
		if wall.is_empty():
			_miss(shot[2])
			continue
		var n:Vector3=wall[1]
		var aim:Vector3=wall[0]
		await _view("close_"+shot[2],aim+n*shot[3]+n.cross(Vector3.UP)*shot[4]+Vector3.UP*shot[5],aim,62.)

func _private_views(cell:Vector2i) -> void:
	if not private_sites.has(cell):return
	if city.origin!=cell:
		city.arrive(cell)
		await _settle()
	for pair in private_sites[cell]:
		await _inspect(pair[0],pair[1])
	private_sites.erase(cell)

func _coast() -> void:
	city.arrive(Vector2i(Plan.LIMIT-1,4))
	await _settle()
	await _walk_view("shore_promenade",Vector3(189.2,.01,12.),90.,-18.)
	await _walk_view("shore_backstreet",Vector3(186.,.01,28.),-14.,1.)
	await _walk_view("shore_return",Vector3(186.,.01,28.),163.,1.)
	await _walk_view("shore_rail",Vector3(189.2,.01,28.),90.,-18.)
	if not city.weather.water.visible:_miss("shore_water")
	# Survey-only positions beyond the playable parapet.
	city._aerial(true)
	lens_block=city.overlook
	lens_block.near=.032
	await _view("shore_wall",Vector3(176.,13.,68.),Vector3(193.,.2,26.),64.)
	await _view("shore_harbour",Vector3(196.22,-1.39,31.79),Vector3(192.44,-2.53,26.99),56.)
	await _view("shore_breakwater",Vector3(194.63,1.37,35.45),Vector3(194.68,-2.87,26.88),56.)
	await _view("shore_waterline",Vector3(197.35,-.84,15.85),Vector3(191.9,-2.71,8.52),59.)
	await _view("shore_seabed",Vector3(196.59,-5.47,14.09),Vector3(193.7,-8.21,10.68),61.)
	await _view("shore_underwater",Vector3(198.08,-5.98,4.47),Vector3(193.03,2.5,-.3),66.)

func _run() -> void:
	seed(83041)
	Engine.max_fps=0
	output=ProjectSettings.globalize_path("res://../qa/evidence/sweep/vesper/")
	if "ad" in OS.get_cmdline_user_args():output=output.replace("/sweep/","/ad/")
	if "bc" in OS.get_cmdline_user_args():output=output.replace("/sweep/","/bc/")
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		printerr("Cannot create ",output)
		quit(1)
		return
	var start:=Time.get_ticks_msec()
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	city.hud.hide_hud=true
	city.hud.queue_redraw()
	# Locate real private facades once. Visit their addresses alongside
	# the district route to avoid rebuilding the same neighbourhood.
	for shot in VIEWS:
		var lot:=_locate(shot[0],shot[2])
		if lot.is_empty():
			_miss(shot[1])
			continue
		if not private_sites.has(lot[0]):private_sites[lot[0]]=[]
		private_sites[lot[0]].append([shot,lot])
	for i in Plan.STOPS.size():
		if city.origin!=Plan.STOPS[i]:
			city.arrive(Plan.STOPS[i])
			await _settle()
		var key:String=AREAS[i]
		if i==0:await _market_walk()
		await _walk_view(key+"_street",Vector3(1.,.01,62.),5.,11.)
		await _walk_view(key+"_screen",Vector3(4.,.01,38.),20.,36.)
		await _plaza(i,key)
		await _interior(i,key)
		await _sky(i,key)
		await _private_views(Plan.STOPS[i])
	if walls_seen.size()!=WALLS.size():_miss("wall_set")
	for cell in private_sites.keys():await _private_views(cell)
	await _coast()
	city.queue_free()
	for i in 12:await process_frame
	print("VESPER SWEEP ",captured.size()," JPG, ",missed," misses, ",(Time.get_ticks_msec()-start)*.001," s")
	quit(int(missed>0))
