extends "res://tests/brumere_views.gd"
const Shot=preload("fire_frames.gd")
func run()->void:
	seed(8522)
	output_dir=Shot.folder()
	lens.near=.035
	lens.far=4500.
	root.add_child(lens)
	var failures:=0
	for stop in [0,1]:
		await start_fixture(stop)
		world.walker.process_mode=Node.PROCESS_MODE_DISABLED
		world.walker.hide()
		if "refraction" in OS.get_cmdline_user_args():
			var amount:=0. if "before" in OS.get_cmdline_user_args() else 1.
			for key in ["oil_globe","chimney_bell","ashpan","kiln"]:
				var source:ShaderMaterial=world.district.palette.get(key)
				if source:source.set_shader_parameter("heat_refraction",amount)
		world.overlay.hide()
		lens.current=true
		var site:Vector2=Atlas.CITIES[stop]
		var pos:Vector2=site-world.offset
		var pin:=Vector3(pos.x,world.atlas.grade(site.y),pos.y)
		var rows:=[
			["lamp",Vector3(-17.12,1.404,68.12),Vector3(-17.61,1.172,67.28),39.],
			["wick",Vector3(-17.36,1.286,67.73),Vector3(-17.61,1.172,67.28),33.]] if stop==0 else [
			["mill",Vector3(8.5,38.6,-8.5),Vector3(4.2,38.2,-15.43),47.],
			["mill_side",Vector3(-5.3,37.8,-10.6),Vector3(-4.7,37.2,-15.43),52.],
			["kiln",Vector3(14,36,18),Vector3(0,36,-12),52.]]
		for row in rows:
			lens.look_at_from_position(pin+row[1],pin+row[2])
			lens.fov=row[3]
			world.sky.track(world.offset,world.atlas,lens)
			failures+=await Shot.shot(root,row[0],row[0] in ["wick","mill","kiln"])
		if stop==0:
			world.set_process(false)
			world.traffic.chainage[0]=world.atlas.closest(site).y
			world.traffic.advance(world.at(),0.)
			var loco:Transform3D=world.traffic.fleet[0].cars[0].global_transform
			lens.look_at_from_position(loco*Vector3(3.,1.54,2.6),loco*Vector3(.637,1.345,2.82))
			lens.fov=48.
			world.sky.track(world.offset,world.atlas,lens)
			failures+=await Shot.shot(root,"loco",true)
	world.queue_free()
	lens.queue_free()
	for i in 10:await process_frame
	print("RAIL FIRE ",failures," failures")
	quit(int(failures>0))
