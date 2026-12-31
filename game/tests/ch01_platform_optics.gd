extends "res://tests/ch01_bench.gd"
## --fixed-fps 60 --resolution 1600x960 --script res://tests/ch01_platform_optics.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 tag=before
## Freeze Line 3 on the same scheduled stop for each exposure. Camera poses
## are relative to the platform edge, in metres. Only the last two share a lens.
const District=preload("res://scripts/relay_district.gd")
var _line
var _phase:=0.

func _hold_train():
	_line.tick(_phase)

# Reproducible display-referred comparison. Follow the slanted yellow
# band and tread in front of the door, avoiding glass and moving panels.
# This is Y' from the saved JPG, not relative scene radiance or lux.
func _threshold_readback(path:String):
	var shot:=Image.load_from_file(path)
	if not shot or shot.get_size()!=Vector2i(1600,960):return
	var luma:=0.
	var count:=0
	for x in range(580,820,2):
		for dy in range(0,17,2):
			var c:=shot.get_pixel(x,roundi(.32*x+578.)+dy)
			luma+=.2126*c.r+.7152*c.g+.0722*c.b
			count+=1
	print("THRESHOLD ",path.get_file()," samples=",count," Y'=",snappedf(luma*255./count,.1))

# A shared platform material must not accidentally open the light under
# every door across the entire line. Check both directions, including
# a partially open leaf when the inner contact shadow is narrowest.
func _check_berths()->int:
	if _line.get("sill_light")==null:return 0 # allow capture against baseline builds
	if _line.sill_light.size()!=_line.STOPS.size()*2:return 1
	var failures:=0
	var checked:=0
	for i in _line.sill_light.size():
		var receiver:Array=_line.sill_light[i]
		var way:int=receiver[1]
		var station:int=_line.STOPS.find(receiver[2])
		var train:Array=_line.trains[0 if way>0 else _line.SERVICE]
		var due:float=_line.legs[station*2+1][0] if way>0 else _line._mirror_due(station)
		for seconds:float in [.32,1.5,5.,10.3,12.64]:
			_line.tick(due-train[3]+seconds)
			var state:Vector2=receiver[0].get_shader_parameter("berth")
			var position:Vector2=_line._place(way,due+seconds)
			if absf(state.x)>.001 or absf(state.y-position.y)>.001:
				printerr("Wrong platform illumination ",station," ",way," ",seconds," ",state)
				failures+=1
			checked+=1
	print("BERTHS checked=",checked," failures=",failures)
	return failures

func run():
	seed(77601)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	game=load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	ch=game.chapter
	game.hud.visible=false
	var args:Dictionary=game.targs
	var dir:=ProjectSettings.globalize_path("res://../qa/evidence/lighting/")
	DirAccess.make_dir_recursive_absolute(dir)
	var tag:=str(args.get("tag","before")).validate_filename()
	var only:=str(args.get("only","")).split(",",false)
	var cam:Camera3D=ch.ext_cam
	await create_timer(1.55).timeout
	if ch.shore and ch.shore.cargo:ch.shore.cargo.hud.modulate.a=0.
	_line=ch.station.city.transit
	var frame:Transform3D=District.street(_line.STOPS[1],430.)*Transform3D(Basis.IDENTITY,Vector3(0,_line.DECK,-_line.TRACK-1.62))
	var stop:float=_line.legs[3][0]-_line.trains[0][3]
	var door:float=_line.DOOR
	var views:={
		"spinward":[Vector3(-33.45,1.52,-1.29),Vector3(-31.5,1.8,-3.98),43.],
		"tail":[Vector3(-36.9,1.07,-1.37),Vector3(-34.,1.12,1.26),48.],
		"saloon":[Vector3(3.55,1.42,1.37),Vector3(12.82,1.58,1.8),69.],
		"cross":[Vector3(-19.,-9.38,-12.),Vector3(-25.,-2.66,-4.6),42.],
		"closed":[Vector3(door-1.59,1.36,-2.64),Vector3(door,1.01,.07),54.],
		"boarding":[Vector3(door-1.59,1.36,-2.64),Vector3(door,1.01,.07),54.]}
	var headless:=DisplayServer.get_name()=="headless"
	if not headless:RenderingServer.frame_pre_draw.connect(_hold_train)
	var failures:=_check_berths() if headless else 0
	for key in views:
		if not only.is_empty() and not key in only:continue
		var v:Array=views[key]
		_phase=stop+(.42 if key=="closed" else 5.)
		_hold_train()
		var state:Vector2=_line.where(_phase+_line.trains[0][3])
		if state.x!=_line.STOPS[1] or state.y!=(0. if key=="closed" else 1.):failures+=1
		if _line.get("sill_light")!=null:
			if _line.sill_light.size()!=6:failures+=1
			var receive:Vector2=_line.sill_light[1][0].get_shader_parameter("berth")
			if not receive.is_equal_approx(Vector2(0.,state.y)):failures+=1
		ch.pl.global_position=ch.vessel.to_global(ch.vessel.spawn_bridge)
		cam.current=true
		cam.attributes=null
		cam.near=.06
		cam.fov=v[2]
		cam.global_position=_line.root.to_global(frame*v[0])
		cam.look_at(_line.root.to_global(frame*v[1]),Vector3.UP)
		ch.shots.name=key
		if not headless:
			for i in 48:await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_jpg(dir+tag+"_"+key+".jpg",.98)!=OK:failures+=1
		if key in ["closed","boarding"] and (not headless or args.has("readback")):
			_threshold_readback(dir+tag+"_"+key+".jpg")
		print("PLATFORM ",key," train=",state," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	if not headless:RenderingServer.frame_pre_draw.disconnect(_hold_train)
	for player in game.sfx.get_children():
		if player is AudioStreamPlayer:
			player.stop()
			player.stream=null
	game.queue_free()
	_line=null
	for i in 10:await process_frame
	print("PLATFORM OK" if failures==0 else "PLATFORM FAIL")
	quit(0 if failures==0 else 1)
