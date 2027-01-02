extends "res://tests/jing_peaks.gd"
## 30 Hz game rendering. Wildlife cameras follow the actual patrols by
## reading their instance transforms, without moving animals to camera.
const CUTS:=[
	["roof",4,Vector3(-39.,12.,-27.),Vector3(4.,29.,1.)],
	["cliff",4,Vector3(36.,-13.,-12.),Vector3(-1.,9.,.5)],
	["drake",5,Vector3(-4.88,.55,.46),Vector3(-4.63,.19,-.85),0,7.,45.,0,Vector3(0.,.04,1.64)],
	["sword_light",4,Vector3(25.,-6.,-13.),Vector3(1.,0.,0.)],
	["sword_approach",4,Vector3(-1.,.62,-12.),Vector3(0.,2.,-9.)],
	["eagle",4,Vector3(-2.63,.5,-2.17),Vector3(-2.87,-.43,-1.58),1,24.,46.,0,Vector3(0.,.04,.02)],
	["herb_side",4,Vector3(12.,-5.,-3.),Vector3(.4,-2.,-1.)],
	["bluebird",4,Vector3(-3.73,.64,-1.2),Vector3(-3.41,.16,-1.76),2,2.,42.,0,Vector3(.0,.0,.92)],
	["pine",4,Vector3(-44.,11.,-14.),Vector3(6.,7.,0.)],
	["stars_view",4,Vector3(16.,3.6,-3.),Vector3(0.,2.,-2.)],
	["stars_night",4,Vector3(-18.,4.,-11.),Vector3(.7,3.,0.)]]

func _follow(cut:Array,t:float,step:float)->void:
	var sky=world.auspices
	var site:Dictionary=world.atlas.sites[SITES[0]]
	var q:=Vector3(site.pos.x,world.atlas.site_y(site),site.pos.y)
	sky.clock=cut[5]+step
	for k in 3:
		for j in (sky.batches[k].instance_count>>1):
			sky._track(k,j,q,false,0,1.)
	var i:int=cut[4]
	var flock:MultiMesh=sky.batches[i]
	var m:=flock.get_instance_transform(0)
	var radius:=m.basis.x.length()
	var ahead:=-m.basis.z
	ahead.y=0.
	var axes:=Basis.looking_at(ahead.normalized(),Vector3.UP).scaled(Vector3.ONE*radius)
	camera.position=m.origin+axes*cut[2].lerp(cut[3],t)
	camera.look_at(m.origin+axes*cut[8])
	camera.fov=cut[6]

func run()->void:
	_stage()
	var scout:="scout" in OS.get_cmdline_user_args()
	var d:=ProjectSettings.globalize_path("res://../qa/evidence/jing_peaks/")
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
		world.auspices.set_process(true)
		var row:Array=["tracking",0,Vector3(0,81,591),Vector3(-112,345,308),48.,cut[7]] if track else locations().filter(func(r):return r[0]==cut[0]).front()
		await shoot("film",row)
		var start:=camera.position
		var target:Vector3=start+(row[3]-row[2])
		var count:int=cut[1]*30
		if track:
			world.auspices.set_process(false)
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
	print("HEIGHTS ",frames," frames / ",faults," faults")
	quit(int(frames!=(9 if scout else 1350) or faults>0))
