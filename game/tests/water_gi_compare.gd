extends RefCounted
static func archive()->String:
	# Keep the published water A/B intact during subsequent lighting tests.
	if "front_recheck" in OS.get_cmdline_user_args():return "res://../qa/evidence/air/front/water/"
	if "air_recheck" in OS.get_cmdline_user_args():return "res://../qa/evidence/air/water/"
	if "refine" in OS.get_cmdline_user_args():return "res://../qa/evidence/horizon/water_revised/"
	return "res://../qa/evidence/water_gi/" if "recheck" not in OS.get_cmdline_user_args() else "res://../qa/evidence/water_recheck/"

static func capture(root:Window,env:Environment,water:ShaderMaterial,key:String)->int:
	var scale:=Engine.time_scale
	var faults:=0
	var fixed:=water.shader
	var legacy:Shader=load(fixed.resource_path.replace("/indirect/","/"))
	if not env.sdfgi_enabled or legacy==fixed or fixed.get_shader_uniform_list().is_empty():
		printerr("FAIL need indirect water shader ",fixed.resource_path)
		return 1
	Engine.time_scale=0.
	var sky_key:=&"storm" if "brumere" in fixed.resource_path else &"day"
	var sky_map:Variant=water.get_shader_parameter(sky_key)
	var states:=["before","regression","after"]
	if key in ["quay","river","pier","prow","near","foot","posts"]: states=["before","regression","open","after","repeat"]
	for state in states:
		env.sdfgi_enabled=state!="before"
		var corrected:bool=state in ["after","open","repeat"]
		water.shader=fixed if corrected else legacy
		if corrected:water.set_shader_parameter("water_contacts",1. if state=="after" else 0.)
		if corrected and (not sky_map or water.get_shader_parameter(sky_key)!=sky_map):
			printerr("FAIL sky binding changed ",key)
			faults+=1
		var folder:=ProjectSettings.globalize_path(archive()+state+"/")
		DirAccess.make_dir_recursive_absolute(folder)
		# Keep the same native FSR2 jitter phase across all captures.
		for i in 96: await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png(folder+key+".png")!=OK:faults+=1
		print("CAPTURE ",key," ",state," ",water.shader.resource_path," GI ",env.sdfgi_enabled)
	water.set_shader_parameter("water_contacts",1.)
	Engine.time_scale=scale
	return faults
