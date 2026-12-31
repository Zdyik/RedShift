extends "res://tests/ch01_liquids.gd"
## --resolution 1600x900 --fixed-fps 30 -s res://tests/station_liquid.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1 pass=before
const Items=preload("res://scripts/cargo_list.gd")
const Carrier=preload("res://scripts/cargo_hold.gd")

func tour():
	var tag:String=game.targs.get("pass","preview")
	assert(tag in ["before","after","preview","trial"])
	var base_dir:=ProjectSettings.globalize_path("res://../qa/liquids10/station/"+tag+"/")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	var cargo=ch.shore.cargo
	cargo.hud.modulate.a=0.
	p.actor.hide()
	game.hud.visible=false
	var cam:Camera3D=ch.ext_cam
	cam.near=.024
	# Focus on the handheld vessel instead of the standard walking distance.
	var lens:CameraAttributesPractical=ch.world_env.camera_attributes.duplicate()
	lens.dof_blur_near_enabled=false
	cam.attributes=lens
	var tea:Transform3D=preload("res://scripts/relay_market.gd").shop_frame()
	var place:=Vector3(-1.9,1.135,-2.02)
	await place_on(st,tea*Vector3(-1.9,0.,-2.92))
	# Isolate the market's first cup from the stock batch and drive the
	# regular held-item mesh and integrator through repeatable tray motion.
	var found:=false
	for group:Dictionary in cargo.groups.values():
		for slot:Dictionary in group.slots:
			if slot.id==Items.TEA and slot.tr.origin.distance_to(place)<.001:
				slot.mm.set_instance_transform(slot.index,Transform3D(Basis.IDENTITY,Vector3(0,-28,0)))
				found=true
	check(found,"Kessari tea stock")
	var tray:=Node3D.new()
	st.add_child(tray)
	tray.transform=tea
	var items:Array[MeshInstance3D]=[]
	var motion:=[Carrier.Slosh.new(),Carrier.Slosh.new()]
	for item:int in [Items.TEA,Items.WATER]:
		var obj:=MeshInstance3D.new()
		obj.mesh=cargo.models.get_mesh(item)
		obj.material_override=cargo.material
		obj.position=place+(Vector3(.159,0.,.084) if item==Items.WATER else Vector3.ZERO)
		tray.add_child(obj)
		items.append(obj)
	for label in ["cup","canal"]:
		var out:String=base_dir+label+"/"
		DirAccess.make_dir_recursive_absolute(out)
		if label=="cup":
			cam.global_position=st.to_global(tea*(place+Vector3(-.062,.385,-.296)))
			cam.look_at(st.to_global(tea*(place+Vector3(.045,.152,.007))),st.global_basis.y)
			cam.fov=32.
		else:
			await place_on(st,Vector3(10.65,420.08,401.96))
			cam.global_position=st.to_global(Vector3(10.36,420.92,403.19))
			cam.look_at(st.to_global(Vector3(13.13,420.065,403.76)),st.global_basis.y)
			cam.fov=49.
		cam.make_current()
		for i in 28: await RenderingServer.frame_post_draw
		for i in 120:
			var t:=i/30.
			if label=="cup":
				var x:=smoothstep(.25,.56,t)-smoothstep(1.36,1.79,t)
				var z:=smoothstep(.63,.97,t)-smoothstep(2.03,2.44,t)
				var y:=smoothstep(.20,.49,t)-smoothstep(2.19,2.49,t)
				tray.transform=tea.translated_local(Vector3(-.043*x,.026*y,.037*z))
				for j in 2:
					var obj:=items[j]
					var radius:=0. if j==0 else obj.mesh.get_aabb().size.x*.47
					motion[j].apply_to(obj,1./30.,false,radius)
			elif i in [6,31,67,77]:
				st.city.waves.impact(Vector2(11.36+i*.012,403.48+.55*sin(i)),.089,-.036)
			await RenderingServer.frame_post_draw
			if tag in ["preview","trial"] and i not in [0,14,25,35,57,76,92,115]: continue
			var frame:=root.get_texture().get_image()
			if frame.get_size()!=Vector2i(1600,900) or frame.save_jpg(out+str(i)+".jpg",.96)!=OK:
				check(false,"Cannot save "+label)
				return
		print(label," last frame ",Engine.get_frames_drawn()," wake ",st.city.waves._domain)
