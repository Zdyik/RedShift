extends "res://tests/ch01_surfaces.gd"
func tour():
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	await routes()

func routes():
	var roads=ch.shore.traffic
	var h:Dictionary=street.hubs[3]
	var show_images:=DisplayServer.get_name()!="headless"
	ch.shore.cargo.hud.modulate.a=0.
	await visit(h,Vector3(5.11,0,10.84))
	var v=roads.first_car[3]
	if show_images:
		p.actor.hide()
		var frame:Transform3D=st.global_transform.affine_inverse()*v.global_transform
		await shoot("taxi",frame*Vector3(3.11,.94,-4.08),frame*Vector3(0.,.014,-.061),54.)
		await shoot("pods",frame*Vector3(2.36,.53,-2.32),frame*Vector3(.96,-.22,-1.26),56.)
		p.actor.show()
	var d:Vector3=v.position-point()
	p.face(rad_to_deg(st.global_basis.get_euler().y+atan2(-d.x,-d.z)))
	p.pitch=-8.
	await create_timer(.27).timeout
	await key(KEY_F)
	await create_timer(.55).timeout
	check(roads.pilot==v and p.passenger==roads,"Board from pavement")
	if not roads.pilot:return
	await key(KEY_V)
	await create_timer(.31).timeout
	check(roads.interior and roads.cabin_rig.visible and not v.driver.visible and roads.camera.current,"Interior and driver visibility")
	if show_images:
		await snap("drive")
		roads.panel.hide()
		roads.cabin_rig.look=Vector2(-.945,-.16)
		Input.action_press("aim")
		Input.parse_input_event(_alt(true))
		await create_timer(.21).timeout
		await snap("passenger")
		Input.parse_input_event(_alt(false))
		Input.action_release("aim")
		roads.panel.show()
	await key(KEY_V)
	await create_timer(.25).timeout
	check(not roads.interior and not roads.cabin_rig.visible and v.driver.visible,"Revert to chase")
	await key(KEY_V)
	Input.action_press("jump")
	await create_timer(.77).timeout
	Input.action_release("jump")
	print("INSTRUMENT ",v.position," velocity=",v.velocity," display=",roads.cabin_rig.display.get_shader_parameter("speed")," inside=",roads.interior," air=",v.air)
	check(roads.cabin_rig.display.get_shader_parameter("speed")>1.,"Live instrument speed")
	Input.action_press("aim")
	await create_timer(.78).timeout
	Input.action_release("aim")
	if show_images:await snap("airborne")
	check(roads.interior and roads.camera.global_position.distance_to(v.global_position)<.9,"Eye stays inside")
	await key(KEY_V)
	await create_timer(.16).timeout
	check(not roads.interior and roads.camera.current,"Flight view restored")

func _alt(down:bool)->InputEventKey:
	var e:=InputEventKey.new()
	e.keycode=KEY_ALT
	e.pressed=down
	return e
