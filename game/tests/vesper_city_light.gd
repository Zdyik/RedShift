extends "res://tests/vesper_optics.gd"
## --resolution 1600x900 --fixed-fps 30 --disable-vsync --script res://tests/vesper_city_light.gd -- review city_before
## Keep the road clock running. Weather, traffic and pedestrians are live.
const VIEWS:=[
	["avenue",0,Vector3(5.62,1.62,65.),Vector3(-2.,5.8,12.),55.],
	["lanterns",0,Vector3(8.07,1.57,55.),Vector3(12.81,2.34,38.),51.],
	["pressure",0,Vector3(19.94,1.64,98.49),Vector3(16.87,1.96,100.43),56.],
	["track",0,Vector3(1.4,1.52,19.),Vector3(14.,13.,-32.),54.],
	["wiring",0,Vector3(10.65,1.73,93.),Vector3(27.,3.,76.),58.],
	["summit",0,Vector3(15.,255.,0.),Vector3(112.,224.,-228.),55.],
	["stacks",0,Vector3(180.,54.,205.),Vector3(249.,21.,251.),59.],
	["underpass",1,Vector3(232.,1.72,297.),Vector3(197.,24.,192.),60.],
	["shipyard",1,Vector3(6.95,1.62,57.),Vector3(-2.9,7.,10.),54.],
	["motorway",1,Vector3(331.,64.,312.),Vector3(225.,44.,227.),53.],
	["zenith",2,Vector3(0.,155.,10.),Vector3(194.,112.,-262.),54.],
	["docks",2,Vector3(194.,38.1,348.),Vector3(212.,35.,268.),50.],
	["opera",3,Vector3(96.,2.2,-42.),Vector3(95.,28.,-145.),54.],
	["boulevard",3,Vector3(2.,1.62,54.),Vector3(-.1,9.8,10.),54.],
	["afterglow",3,Vector3(0.,78.,103.),Vector3(4.,105.,-310.),53.],
	["garden",4,Vector3(86.,1.76,-57.),Vector3(106.,8.,-88.),53.],
	["canopy",4,Vector3(8.83,1.72,67.),Vector3(12.5,3.,45.),59.],
	["brass",5,Vector3(9.33,1.72,44.),Vector3(13.3,3.,25.),59.],
	["service",5,Vector3(8.5,1.59,94.),Vector3(26.,3.,89.),55.],
	["junction",5,Vector3(21.96,1.64,93.12),Vector3(27.94,2.37,91.46),56.],
	["lattice",5,Vector3(3.,1.7,42.),Vector3(19.,49.,-38.),62.]]

# Pass "motion" after the output folder when using --write-movie.
# Each take moves the physical camera only, keeping the same live street.
const MOVES:={
	"avenue":[Vector3(-.22,.34,-5.06),Vector3(1.85,4.35,-1.)],
	"pressure":[Vector3(-.64,.09,-.38),Vector3(.71,.2,.12)],
	"underpass":[Vector3(3.35,.51,-2.6),Vector3(9.,18.,-3.)],
	"afterglow":[Vector3(3.87,4.6,-22.),Vector3(2.,7.,4.)],
	"garden":[Vector3(1.37,.36,-.69),Vector3(5.,3.,1.26)],
	"brass":[Vector3(.15,.08,-2.61),Vector3(-3.4,1.9,-1.86)],
	"junction":[Vector3(1.84,-.08,.37),Vector3(4.27,-.22,3.61)]}

func _review_moves()->Dictionary:
	return MOVES

func _dolly(lens:Camera3D,v:Array):
	var move:Array=_review_moves()[v[0]]
	for tick in 132:
		await RenderingServer.frame_pre_draw
		var t:=float(tick)/131.
		var ease:=lerpf(t,smoothstep(.0,1.,t),.46)
		lens.look_at_from_position(v[2]+move[0]*ease,v[3]+move[1]*ease)
		if tick==6:print("CUT ",v[0]," ",Engine.get_frames_drawn()," 120")

func _review_views()->Array:
	return VIEWS

func _run():
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0]!="review" or DisplayServer.get_name()=="headless":
		quit(1)
		return
	seed(81146)
	output=ProjectSettings.globalize_path("res://../qa/vesper/roads/"+args[1].validate_filename()+"/")
	DirAccess.make_dir_recursive_absolute(output)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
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
	lens.near=.036
	lens.far=1600.
	var district:=0
	var moving:=args.has("motion")
	for v in _review_views():
		if moving and not _review_moves().has(v[0]):continue
		if not moving and args.size()>2 and v[0] not in args:continue
		if district!=v[1]:
			district=v[1]
			city.arrive(Plan.STOPS[district])
			await _settle()
		var eye:Vector3=v[2]
		var anchor:=Vector3(eye.x,.142,eye.z)
		if eye.x>170.:anchor=Vector3(clampf(eye.x,211.,365.),.125,clampf(eye.z,212.,359.))
		elif eye.y>45.:anchor=Vector3(9.,.14,60.)
		_look(anchor,0.,0.)
		lens.fov=v[4]
		lens.look_at_from_position(eye,v[3])
		lens.make_current()
		await _settle()
		if moving:await _dolly(lens,v)
		else:await _snap(v[0])
	city.queue_free()
	for j in 12:await process_frame
	quit()
