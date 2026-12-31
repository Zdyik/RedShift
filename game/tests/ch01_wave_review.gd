extends "res://tests/ch01_liquids.gd"
## Fixed 30 fps. A repeatable two-stone test in the real station canal,
## followed by actual walking input. The paired sources are test-only.

func _capture_dir() -> String:
	return "res://../qa/liquids2/"+("prior/" if game.targs.has("prior") else "new/")

func tour():
	if game.targs.has("cadence"):
		await super.tour()
		return
	var base_dir := ProjectSettings.globalize_path(_capture_dir())
	DirAccess.make_dir_recursive_absolute(base_dir)
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid,true)
	ch.shore.cargo.hud.modulate.a = 0.
	p.actor.hide()
	if game.targs.has("market"):
		for view in [
			["night",Vector3(-4.,-48.12,432.),Vector3(-7.,-46.24,447.),61.],
			["pool",Vector3(-4.,-48.72,432.),Vector3(-6.,-49.93,434.2),62.],
			["drain",Vector3(1.36,-48.92,377.15),Vector3(.18,-49.9,375.55),55.]]:
			await place_on(st,Vector3(view[1].x,-49.9,view[1].z))
			await shoot(view[0],view[1],view[2],view[3])
		return
	for v in [
		["bank",Vector3(-28,190.98,442),Vector3(-38,190.14,444),62.],
		["rill",Vector3(-36,191.34,444),Vector3(-38,190.16,447.4),54.],
		["canal",Vector3(9.5,421.22,404.3),Vector3(15,420.08,398.),59.],
		["surface",Vector3(9.5,420.29,400.7),Vector3(13.3,420.18,399.),48.]]:
		await place_on(st,Vector3(v[1].x,190. if v[1].y<400. else 420.,v[1].z))
		await shoot(v[0],v[1],v[2],v[3])
	for test in ["pair","step"]:
		var pair: bool = test=="pair"
		var out: String = base_dir+test+"/"
		DirAccess.make_dir_recursive_absolute(out)
		await place_on(st,Vector3(11.74 if pair else 9.5,420.08,399.))
		var cam: Camera3D = ch.ext_cam
		cam.make_current()
		game.hud.visible = false
		p.actor.visible = not pair
		cam.global_position = st.to_global(Vector3(11.74,421.48,400.78) if pair else Vector3(11.74,420.89,401.31))
		cam.look_at(st.to_global(Vector3(11.74,420.065,399.1)),st.global_basis.y)
		cam.fov = 48. if pair else 52.
		for i in 24: await RenderingServer.frame_post_draw
		var field = st.city.waves
		field.clear()
		var gpu: Array[float] = []
		for i in 120:
			if pair and i in [3,55]:
				field.move_to(Vector2(11.74,399.1))
				for side in [-1.,1.]:
					field.impact(Vector2(11.74+side*.53,399.1),.265,-.039)
			if not pair and i==5: Input.action_press("r")
			if not pair and i==32: Input.action_release("r")
			await RenderingServer.frame_post_draw
			if i>10: gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			if i==18: check(field._domain.z>0.,"Wave activity in "+test)
			if game.targs.has("movie") or i in [0,8,17,26,39,53,75,98,119]:
				if root.get_texture().get_image().save_jpg(out+str(i)+".jpg",.97)!=OK:
					check(false,"Save "+test)
					break
		Input.action_release("r")
		gpu.sort()
		print("Wave test ",test," GPU median ",gpu[gpu.size()/2]," ms")
	if not game.targs.has("prior"):
		p.cam.make_current()
		await place_on(st,Vector3(12.,420.11,406.5))
		await walk_to(st,Vector3(12.,419.89,399.),"f","Enter Tideglass")
		check(point().y<419.94 and point().y>419.86,"Feet submerged in the basin")
		await walk_to(st,Vector3(12.,420.04,391.5),"f","Leave Tideglass")
		await place_on(st,Vector3(.0,420.25,399.))
		for i in 6: await process_frame
		check(point().y>420.15 and st.city.waves._dry,"Crossing stays dry")
