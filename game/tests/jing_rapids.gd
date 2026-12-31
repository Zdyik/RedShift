extends "res://tests/jinglan_wake_motion.gd"
## --resolution 1600x900 --fixed-fps 30 -s res://tests/jing_rapids.gd -- after pier wake river
## A fixed view up the cutwater, a tracking view astern, then a stationary
## view across the two streams meeting again downstream of the bridge.
const VIEWS := [
	["pier", Vector3(-12.88,-2.92,672.64), Vector3(-7.8,-3.89,669.73), 43.],
	["wake", Vector3(85,-4,656), Vector3.ZERO, 48.],
	["river", Vector3(20.6,-.82,673.9), Vector3(12.7,-4.,669.3), 46.]]

func track_boat(frame: int) -> void:
	_follow()
	var axis: Vector3 = world.mounts.boat.basis.z
	axis.y = 0.
	axis = axis.normalized()
	var pan := smoothstep(.0,1.,frame/119.)
	var offset := Vector3.UP.cross(axis)*lerpf(5.3,2.14,pan)
	camera.position = world.walker.position-axis*(8.6+2.63*pan)+offset+Vector3.UP*(1.73+1.54*pan)
	camera.look_at(world.walker.position-axis*(3.8+1.15*pan))

func check_current(site: Dictionary) -> void:
	var current = world.ground.current
	var centre: Vector2 = site.pos+Vector2(0.,Atlas.RIVER_Z)
	var main: Vector2 = current.velocity(centre)
	var left: Vector2 = current.velocity(centre+Vector2(-8.,11.5))
	var right: Vector2 = current.velocity(centre+Vector2(-8.,15.5))
	var lee: Vector2 = current.velocity(centre+Vector2(9.15,13.5))
	print("m/s channel ",main," sides ",left," ",right," lee ",lee)
	if not main.is_equal_approx(Vector2(1.45,0.)) or left.y>=-.5 or right.y<=.5 or left.x<=main.x or lee.x>=0.:
		printerr("FAIL pier current")
		faults += 1

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var revision := "before" if "before" in args else "after"
	var folder := ProjectSettings.globalize_path("res://../qa/liquids5/jing/"+revision+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .055
	for row in VIEWS:
		var shot: String = row[0]
		if shot not in args: continue
		var boat := shot=="wake"
		var base := "base" in args
		if "check" in args: shot += "_check"
		if base: shot += "_base"
		var dir := folder+shot+"/"
		DirAccess.make_dir_recursive_absolute(dir)
		world = preload("res://worlds/jing/jinglan.tscn").instantiate() if base else preload("res://worlds/jing/jinglan_photo.tscn").instantiate()
		world.headless = true
		root.add_child(world)
		world.sfx.streams["jing_splash"] = null
		world.set_process_input(false)
		world.set_physics_process(false)
		world.set_process(false)
		world.active_site = SITES[1]
		var site: Dictionary = world.atlas.sites[world.active_site]
		if shot=="pier" and revision=="after": check_current(site)
		var eye: Vector3 = row[1]
		var p: Vector2 = site.pos + Vector2(eye.x,eye.z)
		world.arriving = true
		world._rebase(p)
		var delta: Vector2 = site.pos-world.offset
		var anchor := Vector3(delta.x,world.atlas.site_y(site),delta.y)
		world.walker.position = anchor+eye
		world.walker.yaw = 90.
		world._plan(p)
		world._advance(30000000)
		world.walker.process_mode = Node.PROCESS_MODE_DISABLED
		world.walker.hide()
		world.overlay.hide()
		world.overhead = false
		camera.current = true
		camera.fov = row[3]
		await physics_frame
		if boat:
			world.mounts.toggle("boat")
			if world.mounts.mode!="boat" or world.arriving:
				printerr("FAIL boat launch")
				quit(1)
				return
			world.hero.show()
			for i in 151: _sail(0.,1.)
			track_boat(0)
		else:
			camera.position = anchor+eye
			camera.look_at(anchor+row[2])
			world.ground.centre_water(p)
		camera.reset_physics_interpolation()
		for i in 17: await RenderingServer.frame_post_draw
		for frame in (1 if "check" in args else 120):
			if boat:
				for tick in 2: _sail(.21*sin(frame*.056),1.)
				track_boat(frame)
			await RenderingServer.frame_post_draw
			var png := root.get_texture().get_image()
			var ok: bool = png.get_size()==Vector2i(1600,900) and camera.current and not world.arriving
			if not ok or png.save_jpg(dir+str(frame)+".jpg",.95)!=OK:
				printerr("FAIL ",shot," ",frame)
				faults += 1
				break
			if boat and absf(world.mounts._drive)<11.:
				printerr("FAIL slowed launch")
				faults += 1
				break
			if frame in [0,60,119]:
				print(shot," ",frame," drive ",world.mounts._drive," GPU ms ",RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		world.queue_free()
		for i in 6: await process_frame
	quit(faults)
