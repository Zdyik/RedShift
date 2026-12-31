extends RefCounted
## Fixed wind, same SDFGI and shadow maps. The third exposure measures drift.
static func switch(world,jing:bool,foot:bool,on:bool)->void:
	if not foot:
		var grove=world.district.grove if jing else world.ground.grove
		grove.set_enabled(on)
	elif jing:
		world.district.woodland.root_contacts.set_enabled(on)
	else:
		var g=world.ground
		for mat in [g.surface,g.flora.materials,g.outcrops.mesh("roots",0,0).surface_get_material(0),g.outcrops.mesh("roots",1,0).surface_get_material(0)]:
			mat.set_shader_parameter("root_contact",on)

static func pair(root:Window,world,jing:bool,key:String,foot:bool)->int:
	var grove=world.district.grove if jing else world.ground.grove
	var env:Environment=world.daylight.environment if jing else world.sky.environment
	if not grove or not env.sdfgi_enabled or grove.count==0:
		push_error("Missing active forest lighting in "+key)
		return 1
	print("GROVE ",key," stems=",grove.count," receivers=",grove.pairs," materials=",grove.materials.size()," build_us=",grove.elapsed_us)
	if jing and foot:
		var contacts=world.district.woodland.root_contacts
		print("ROOTS ",contacts.sites," reused=",contacts.reused," total_us=",contacts.reuse_us)
		if contacts.sites.is_empty():return 1
		if not contacts.baking and contacts.reused!=contacts.sites.size():
			printerr("FAIL stale or missing riverbank root cache")
			return 1
	var quick:="quick" in OS.get_cmdline_user_args()
	for i in 16:await RenderingServer.frame_post_draw
	var rate:=Engine.time_scale
	Engine.time_scale=0.
	var faults:=0
	for state in ["before","after","repeat"]:
		if quick and state=="repeat":break
		switch(world,jing,foot,state=="after")
		var folder:=ProjectSettings.globalize_path("res://../qa/evidence/grove/"+("quick/" if quick else "")+state+"/")
		DirAccess.make_dir_recursive_absolute(folder)
		var timings:=[]
		var frames:=32 if quick else 96
		for i in frames:
			await RenderingServer.frame_post_draw
			if i>=frames-24:timings.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
		timings.sort()
		print("FRAME ",key," ",state," GPU ",snappedf(timings[12],.01)," ms")
		if root.get_texture().get_image().save_png(folder+key+".png")!=OK:faults+=1
	switch(world,jing,foot,true)
	Engine.time_scale=rate
	return faults
