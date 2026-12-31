extends "res://tests/liquid_response.gd"
## --resolution 1600x900 --fixed-fps 60 -s res://tests/lake_material.gd -- before|after|preview|bench
const LENSES:={
	"lake":[Vector3(1.7,1.57,3.14),Vector3(-3.8,.24,13.7),61.],
	"shallows":[Vector3(.32,.81,5.84),Vector3(-.31,.0,4.21),51.],
	"pier":[Vector3(10.77,1.37,22.96),Vector3(5.8,.06,27.3),56.],
	"dive":[Vector3(12.75,-.56,21.34),Vector3(14.92,-.94,19.34),63.]
}

func run() -> void:
	tag=args[0] if not args.is_empty() else "preview"
	assert(tag in ["before","after","bench","preview"])
	output="res://../qa/liquids12/brumere/"+tag+"/"
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	lens.near=.032
	lens.far=4500.
	root.add_child(lens)
	var base:=Vector3.ZERO
	for id:String in LENSES:
		if id in ["lake","pier"]:
			base=spawn(RIM if id=="lake" else world_pier())
			world.walker.process_mode=Node.PROCESS_MODE_DISABLED
			world.walker.visible=false
		var shot:Array=LENSES[id]
		lens.look_at_from_position(base+shot[0],base+shot[1])
		lens.fov=shot[2]
		lens.reset_physics_interpolation()
		for i in (92 if id in ["lake","pier"] else 18):await RenderingServer.frame_post_draw
		for i in 120:
			var u:=smoothstep(0.,119.,i)
			var slide:=Vector3(.42,.0,.25) if id!="dive" else Vector3(.55,-.043,-.39)
			lens.position=base+shot[0]+slide*u
			lens.look_at(base+shot[1]+slide*u*.59)
			if id=="shallows" and i in [3,46]:
				var c:=RIM+Vector2(-.34 if i==3 else .19,4.38)
				world.ground.waves.move_to(c)
				world.ground.waves.impact(c,.27,-.049)
			if not lens.current or world.arriving:
				printerr("FAIL lost lens ",id)
				quit(1)
				return
			await capture(id,i)
		if id in ["shallows","dive"]:
			world.queue_free()
			for i in 8:await RenderingServer.frame_post_draw
	quit()
