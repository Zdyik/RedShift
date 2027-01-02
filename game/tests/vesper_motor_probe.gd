extends "res://tests/vesper_optics.gd"
## Offline bake, 768x768 --fixed-fps 30 --disable-vsync --script res://tests/vesper_motor_probe.gd -- review
## Extra 2 degrees on every edge protect the lower mips from adjacent faces.
func _run():
	var upper:=OS.get_cmdline_user_args().has("upper")
	if not OS.get_cmdline_user_args().has("review") or DisplayServer.get_name()=="headless":
		quit(1)
		return
	city=load("res://scenes/vesper.tscn").instantiate()
	city.review_quality=2
	root.add_child(city)
	p=city.player
	await _settle()
	_look(Vector3(192.,36.61,344.) if upper else Vector3(5.3,.01,49.),0.,0.)
	await _settle()
	_key(KEY_H)
	city.set_process(false)
	city.set_physics_process(false)
	city.contacts.clear()
	p.set_physics_process(false)
	city.hud.hide()
	city.visits.get_parent().hide()
	p.actor.hide()
	city.crowd.hide()
	city.transit.hide()
	city.weather.rain.hide()
	var lens:=Camera3D.new()
	city.add_child(lens)
	lens.make_current()
	lens.fov=94.
	lens.far=1300.
	var dirs:=[Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.UP,Vector3.DOWN]
	var sheet:Image
	for i in 6:
		var pos:=Vector3(195.6,37.97,344.) if upper else Vector3(.0,1.37,47.)
		var up:=Vector3.UP if i<4 else (Vector3.BACK if i==4 else Vector3.FORWARD)
		lens.look_at_from_position(pos,pos+dirs[i],up)
		for j in 12:await process_frame
		await RenderingServer.frame_post_draw
		var face:=root.get_texture().get_image()
		var size:=face.get_width()
		if size!=face.get_height():
			printerr("Require a square viewport for the street capture.")
			quit(1)
			return
		if i==0:sheet=Image.create_empty(size*3,size*2,false,face.get_format())
		sheet.blit_rect(face,Rect2i(Vector2i.ZERO,face.get_size()),Vector2i(i%3,i/3)*size)
	var path:="res://assets/vesper/motor_upper.webp" if upper else "res://assets/vesper/motor_market.webp"
	var err:=sheet.save_webp(path,false,.975)
	print(path," ",sheet.get_size()," ",error_string(err))
	city.queue_free()
	for j in 10:await process_frame
	quit(err)
