extends "res://tests/jing_celestial.gd"
## A fixed 30-Hz camera run. Wildlife is recorded on the actual atlas
## tracks, reading the instance transform from the game batch.
const CUTS:=[
	["islands",4,Vector3(-21.,-7.,-14.),Vector3(.2,1.,3.)],
	["formation",4,Vector3(26.,6.3,-2.),Vector3(19.,4.,-1.),4,19.,46.,0,Vector3(.0,0,5.)],
	["cranes",5,Vector3(3.7,-.39,-2.24),Vector3(3.81,.22,.21),4,23.,42.,0,Vector3.ZERO],
	["halo",4,Vector3(-14.5,2.7,-1.4),Vector3(-.62,0.,.03)],
	["scarlet",5,Vector3(4.1,.82,-1.98),Vector3(4.93,.47,-.1),0,48.,43.,0,Vector3(.0,.075,1.29)],
	["soar",5,Vector3(2.12,-1.19,-3.27),Vector3(2.76,.43,-1.98),1,59.,47.,0,Vector3.ZERO],
	["sword_gate",4,Vector3(16.,8.,-9.),Vector3(0.,6.,0.)],
	["stars",3,Vector3(-6.,6.,-9.),Vector3(-.61,7.,0.)],
	["wishes",4,Vector3(3.69,.91,-3.07),Vector3(-.13,-.27,.1)],
	["river",4,Vector3(-9.,4.,-6.),Vector3(2.,3.,-.6)]]

func _follow(cut:Array,t:float,step:float)->void:
	var sky=world.skylife
	var site:Dictionary=world.atlas.sites[SITES[0]]
	var h:float=world.atlas.site_y(site)
	sky._time=cut[5]+step
	for k in 12:sky._orbit(k,site.pos,h,true,1.)
	var i:int=cut[4]
	var flock:MultiMesh=sky._birds[i]
	var slot:int=sky._slots[i]
	var m:=flock.get_instance_transform(slot)
	var act:=flock.get_instance_custom_data(slot)
	# Tripod level with the horizon. Let the body move in the frame.
	var radius:=m.basis.x.length()
	var ahead:=-m.basis.z
	ahead.y=0.
	var axes:=Basis.looking_at(ahead.normalized(),Vector3.UP).scaled(Vector3.ONE*radius)
	var center:=m.origin
	center.y-=(.039 if i==1 else .064)*radius*act.g*sin(act.r-.57)
	camera.position=center+axes*cut[2].lerp(cut[3],t)
	camera.look_at(center+axes*cut[8])
	camera.fov=cut[6]

func run()->void:
	_stage()
	var scout:="scout" in OS.get_cmdline_user_args()
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_celestial/")
	DirAccess.make_dir_recursive_absolute(d+"scout")
	var film:FileAccess
	if not scout:
		film=FileAccess.open(d+"rushes.mjpeg",FileAccess.WRITE)
		if not film:
			quit(1)
			return
	var frames:=0
	for cut in CUTS:
		var track:bool=cut.size()>4
		if scout and not track:continue
		world.skylife.set_process(true)
		var row:Array=["tracking",0,Vector3(-78,SKY_DECK+45,377),Vector3(-112,SKY_DECK+24,308),48.,cut[7]] if track else landscapes().filter(func(r):return r[0]==cut[0]).front()
		await shoot("film",row)
		var start:=camera.position
		var target:Vector3=start+(row[3]-row[2])
		var count:int=cut[1]*30
		if track:
			world.skylife.set_process(false)
			_follow(cut,0.,0.)
			camera.reset_physics_interpolation()
			for j in 12:await RenderingServer.frame_post_draw
		for i in count:
			if scout and i not in [0,count>>1,count-1]:continue
			var x:=float(i)/(count-1)
			var t:=lerpf(x,smoothstep(0.,1.,x),.44)
			if track:
				_follow(cut,t,i/30.)
			else:
				camera.position=start+cut[2]*t
				camera.look_at(target+cut[3]*t)
			await RenderingServer.frame_post_draw
			if scout:
				for j in 10:await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(d+"scout/"+cut[0]+str(roundi(x*2.))+".png")
			else:
				film.store_buffer(root.get_texture().get_image().save_jpg_to_buffer(.964))
			frames+=1
		print("CUT ",cut[0]," end ",frames)
	if film:film.close()
	world.queue_free()
	for i in 7:await process_frame
	print("IMMORTALS ",frames," frames / ",faults," faults")
	quit(int(frames!=(12 if scout else 1260) or faults>0))
