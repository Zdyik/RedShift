extends "res://tests/brumere_views.gd"
## The source sits behind the lens. Desaturate ONLY the source material
## at constant linear luminance, leaving sky, sun, geometry and receiver fixed.
const DIR:="res://../qa/evidence/bounce/"
var failures:=0
var sphere:=MeshInstance3D.new()

func run()->void:
	seed(80641)
	lens.near=.06
	lens.far=4500.
	lens.fov=38.
	root.add_child(lens)
	await start_fixture(6)
	world.overlay.hide()
	world.walker.hide()
	world.walker.process_mode=Node.PROCESS_MODE_DISABLED
	lens.current=true
	var env:Environment=world.sky.environment
	if not env.sdfgi_enabled:
		printerr("FAIL need Forward+ and surface bounce")
		quit(1)
		return
	env.ssil_enabled=false
	env.ssr_enabled=false
	env.glow_enabled=false
	var ball:=SphereMesh.new()
	ball.radius=.33
	ball.height=.66
	ball.radial_segments=96
	ball.rings=48
	var surface:=StandardMaterial3D.new()
	surface.albedo_color=Color(.87,.87,.87)
	surface.roughness=1.
	surface.metallic_specular=0.
	ball.material=surface
	sphere.mesh=ball
	sphere.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(sphere)
	var site_local:Vector2=Atlas.SWITCH-world.offset
	var wall:=Vector3(site_local.x+2.24,world.atlas.grade(0.)+2.,site_local.y+11.3)
	var patch:=Vector2(2207.117,9.375337)+Vector2(2.5,4.)
	var meadow:=Vector3(patch.x-world.offset.x,world.atlas.sample(patch).x,patch.y-world.offset.y)
	await measure("clay",wall-Vector3.BACK*.21,wall-Vector3.BACK*1.64,world.district.palette.surface,"ALBEDO = c;","id==3")
	await measure("meadow",meadow+Vector3.UP*.57,meadow+Vector3(.34,2.,.03),world.ground.bounce_ground,"ALBEDO = mixed;","total>.001")
	world.queue_free()
	lens.queue_free()
	for i in 6:await process_frame
	print("OFFSCREEN RECEIVERS ",failures," failures")
	quit(failures)

func measure(key:String,eye:Vector3,focus:Vector3,mat:ShaderMaterial,token:String,condition:String)->void:
	var env:Environment=world.sky.environment
	lens.position=eye
	sphere.position=focus
	lens.look_at(focus)
	world.sky.track(world.offset,world.atlas,lens)
	var original:=mat.shader
	var qa:=Shader.new()
	var code:=original.code
	for line in code.split("\n"):
		if line.begins_with("#include \"") and not "res://" in line:
			code=code.replace(line,line.replace("#include \"","#include \""+original.resource_path.get_base_dir()+"/"))
	if not token in code:
		failures+=1
		return
	qa.code=code.replace("void fragment()","uniform bool neutral_source;\nvoid fragment()").replace(token,token+"\n if(neutral_source && "+condition+") ALBEDO=vec3(dot(ALBEDO,vec3(.2126,.7152,.0722)));")
	mat.shader=qa
	for i in 14:await RenderingServer.frame_post_draw
	Engine.time_scale=0.
	var samples:={}
	var sun:DirectionalLight3D=world.sky.key
	var feedback:=env.sdfgi_bounce_feedback
	var solar:=sun.light_indirect_energy
	var prior:Vector2=world.offset
	var peak_change:=0.
	for variant in ["neutral","color","repeat","single","sky_only","restored","shifted"]:
		if variant=="shifted":
			# Trigger the gameplay origin shift, keeping the same world-space
			# camera and receiver. Leave the probes running through the jump.
			world._rebase(prior+Vector2(512.,0.))
			lens.position.x-=512.
			sphere.position.x-=512.
			world.sky.track(world.offset,world.atlas,lens)
		else:
			env.sdfgi_enabled=false
		env.sdfgi_bounce_feedback=0. if variant=="single" else feedback
		sun.light_indirect_energy=0. if variant=="sky_only" else solar
		mat.set_shader_parameter("neutral_source",variant in ["neutral","repeat"])
		for i in 4:await RenderingServer.frame_post_draw
		env.sdfgi_enabled=true
		for i in 120:
			await RenderingServer.frame_post_draw
			if variant=="shifted" and i<12:
				var change:Vector3=center_rgb(root.get_texture().get_image())-samples.restored
				peak_change=maxf(peak_change,change.abs()[change.abs().max_axis_index()])
		var folder:=ProjectSettings.globalize_path(DIR+variant+"/")
		DirAccess.make_dir_recursive_absolute(folder)
		var photo:=root.get_texture().get_image()
		if photo.save_png(folder+key+".png")!=OK:failures+=1
		samples[variant]=center_rgb(photo)
		print("PROBE ",key," ",variant," ",samples[variant])
	world._rebase(prior)
	lens.position=eye
	sphere.position=focus
	world.sky.track(world.offset,world.atlas,lens)
	mat.shader=original
	env.sdfgi_bounce_feedback=feedback
	sun.light_indirect_energy=solar
	Engine.time_scale=1.
	var delta:Vector3=samples.color-(samples.neutral+samples.repeat)*.5
	var drift:Vector3=samples.repeat-samples.neutral
	print("DELTA ",key," ",delta," drift ",drift)
	var tint:=delta.x-delta.y if key=="clay" else delta.y-delta.x
	var sunlight:Vector3=samples.color-samples.sky_only
	var feedback_gain:Vector3=samples.color-samples.single
	print("SUN ",key," ",sunlight," feedback ",feedback_gain)
	var shift:Vector3=samples.shifted-samples.restored
	print("ORIGIN ",key," ",shift," peak 12 frames ",peak_change)
	if peak_change>3. or shift.length()>2. or (samples.restored-samples.color).length()>1.5:
		printerr("FAIL receiver changed after origin shift ",key)
		failures+=1
	if drift.length()>1.5 or tint<3. or delta.y-delta.z<2. or sunlight.length()<2. or feedback_gain.length()<.3:
		printerr("FAIL weak or unstable colour response ",key)
		failures+=1

func center_rgb(photo:Image)->Vector3:
	var sum:=Vector3.ZERO
	var center:=photo.get_size()/2
	for y in range(-32,32):
		for x in range(-32,32):
			var c:=photo.get_pixel(center.x+x,center.y+y)
			sum+=Vector3(c.r8,c.g8,c.b8)
	return sum/4096.
