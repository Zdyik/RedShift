extends "res://tests/ch01_surfaces.gd"
## -- test=districts ch=1 q=2 docked=1 manual_dialog=1 [before=1]

func _capture_dir() -> String:
	return "res://../qa/liquids/"+("before/" if game.targs.has("before") else "after/")

func tour():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_capture_dir()))
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	ch.shore.cargo.hud.modulate.a = 0.
	if game.targs.has("cadence"):
		await place_on(st,Vector3(9.5,420.08,399.))
		for i in 12: await physics_frame
		Input.action_press("r")
		var steps := 0
		var last_phase: float = p.step_t
		var deepest := 0.
		for i in 56:
			await physics_frame
			if p.step_t < last_phase: steps += 1
			last_phase = p.step_t
			if st.city.waves._domain.z>0.:
				var water: Image = st.city.waves._output.get_image()
				if water:
					for x in range(112,144,2):
						for y in range(112,144,2):
							deepest = minf(deepest,water.get_pixel(x,y).r)
		Input.action_release("r")
		print("Walking ",point()," steps ",steps," wave min ",deepest)
		check(steps>=2 and deepest<-.001 and deepest>-.15,"Footfalls move the water at high frame rates")
		return
	p.actor.hide()
	for v in [
		["night",Vector3(-4.,-48.12,432.),Vector3(-7.,-46.24,447.),61.],
		["pool",Vector3(-4.,-48.72,432.),Vector3(-6.,-49.93,434.2),62.],
		["drain",Vector3(1.36,-48.92,377.15),Vector3(.18,-49.9,375.55),55.],
		["bank",Vector3(-28,190.98,442),Vector3(-38,190.14,444),62.],
		["rill",Vector3(-36,191.34,444),Vector3(-38,190.16,447.4),54.],
		["canal",Vector3(9.5,421.22,404.3),Vector3(15,420.08,398.),59.]]:
		var floor_y := -49.9 if v[1].y<0. else (190. if v[1].y<400. else 420.)
		await place_on(st,Vector3(v[1].x,floor_y,v[1].z))
		await shoot(v[0],v[1],v[2],v[3])
	var tea:Transform3D = preload("res://scripts/relay_market.gd").shop_frame()
	await place_on(st,tea*Vector3(-1.9,0.,-2.92))
	await shoot("tea",tea*Vector3(-2.002,1.503,-2.265),tea*Vector3(-1.9,1.264,-2.02),38.)
	await shoot("brew",tea*Vector3(0.,1.72,-2.68),tea*Vector3(0.,1.89,.97),59.)
	await place_on(st,Vector3(9.5,420.08,399.))
	var lens: Camera3D = ch.ext_cam
	lens.make_current()
	lens.global_position = st.to_global(Vector3(11.74,421.22,400.84))
	lens.look_at(st.to_global(Vector3(11.74,420.065,399.16)),st.global_basis.y)
	lens.fov = 55.
	game.hud.visible = false
	p.actor.show()
	for i in 12: await process_frame
	var film := ProjectSettings.globalize_path("res://../qa/liquids/motion/wade/")
	if game.targs.has("movie"): DirAccess.make_dir_recursive_absolute(film)
	Input.action_press("r")
	for i in 28:
		await RenderingServer.frame_post_draw
		if game.targs.has("movie"):
			root.get_texture().get_image().save_jpg(film+str(i)+".jpg",.93)
	Input.action_release("r")
	print("Tideglass walking ",point()," step ",p.step_t," wave ",st.city.waves._domain)
	check(st.city.waves._domain.z>0.,"Walking through a channel produces displacement")
	for i in range(28,90):
		await RenderingServer.frame_post_draw
		if game.targs.has("movie"):
			root.get_texture().get_image().save_jpg(film+str(i)+".jpg",.93)
		if i==31:
			root.get_texture().get_image().save_jpg(ProjectSettings.globalize_path(_capture_dir()+"stride.jpg"),.97)
	p.actor.hide()
	await shoot("wade",point()+Vector3(-.35,1.32,.15),point()+Vector3(-1.,0.,-.38),59.)
