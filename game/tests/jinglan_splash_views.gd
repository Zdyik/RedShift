extends "res://tests/jinglan_wake_motion.gd"
## --resolution 1600x900 --fixed-fps 30 -s res://tests/jinglan_splash_views.gd -- wake pier brook

const VIEWS := [
	["wake", 1, Vector3(62,-4,656), Vector3.ZERO, 42.],
	["pier", 1, Vector3(-13,-2.67,673.6), Vector3(-7.9,-3.84,669.4), 41.],
	["brook", 0, Vector3(-130.3,SKY_DECK+2.8,333.9), Vector3(-125.6,SKY_DECK+0.4,327.8), 43.],
	["falls", 0, Vector3(-189.,SKY_DECK-44,427.),Vector3(-136.,SKY_DECK-43,341.),54.]]

func track_boat(frame: int) -> void:
	_follow()
	var pan := smoothstep(.23,.91,frame/119.)
	var eye := Vector3(-5.3,1.25,4.52).lerp(Vector3(7.39,2.76,5.3),pan)
	var target := Vector3(-2.3,.28,.85).lerp(Vector3(3.24,.15,0.),pan)
	camera.position = world.walker.position+eye
	camera.look_at(world.walker.position+target)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var revision := "before" if "before" in args else "after"
	var folder := ProjectSettings.globalize_path("res://../qa/liquids3/jing/"+revision+"/")
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	root.add_child(camera)
	camera.far = 5100.
	camera.near = .055
	for row in VIEWS:
		var shot: String = row[0]
		if shot not in args: continue
		var boat := shot=="wake"
		var base := "base" in args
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
		world.active_site = SITES[row[1]]
		var site: Dictionary = world.atlas.sites[world.active_site]
		var eye: Vector3 = row[2]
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
		camera.fov = row[4]
		await physics_frame
		if boat:
			world.mounts.toggle("boat")
			if world.mounts.mode!="boat" or world.arriving:
				printerr("FAIL boat launch")
				quit(1)
				return
			world.hero.show()
			for i in 116: _sail(0.,1.)
			track_boat(0)
		else:
			camera.position = anchor+eye
			camera.look_at(anchor+row[3])
			world.ground.centre_water(p)
		camera.reset_physics_interpolation()
		for i in 17: await RenderingServer.frame_post_draw
		for frame in (1 if "check" in args else 120):
			if boat:
				for tick in 2: _sail(.22*sin(frame*.051),1. if frame<95 else 0.)
				track_boat(frame)
			await RenderingServer.frame_post_draw
			var png := root.get_texture().get_image()
			var ok: bool = png.get_size()==Vector2i(1600,900) and camera.current and not world.arriving
			if not ok or png.save_jpg(dir+str(frame)+".jpg",.95)!=OK:
				printerr("FAIL ",shot," ",frame)
				faults += 1
				break
			if frame in [0,60,119]:
				print(shot," ",frame," drive ",world.mounts._drive," GPU ms ",RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		world.queue_free()
		for i in 6: await process_frame
	quit(faults)
