extends SceneTree
## godot --path game --resolution 1280x720 --fixed-fps 60 -s res://tests/arsenal_fire_review.gd -- after
## Optional 'sequence' saves every 1/60 s. 'before' uses an external pre-edit QA snapshot.
## Add 'refraction' to isolate the wake on these same cameras, or 'refraction guard'
## to compare a foreground occluder and scene edges with / without refraction.
const FX=preload("res://scripts/arsenal_fx.gd")
const C=preload("res://scripts/cargo_list.gd")
const OUT="res://../qa/evidence/fire/combat/"
const AIR_OUT="res://../qa/evidence/refraction/combat/"
const KEY_FRAMES=[3,6,10,15,21,30,48]
const AIR_FRAMES=[15,24,30,36,42,48,54,60,72,84]
class Observer extends CharacterBody3D:
	var optic:=0.

var before:=OS.get_cmdline_user_args().has("before")
var sequence:=OS.get_cmdline_user_args().has("sequence")
var air:=OS.get_cmdline_user_args().has("refraction")
var guard:=air and OS.get_cmdline_user_args().has("guard")
var capture:=DisplayServer.get_name()!="headless"
var base:=ProjectSettings.globalize_path(AIR_OUT if air else OUT)
var errors:=0

func _initialize():
	run.call_deferred()

func check(ok:bool,detail:String):
	if not ok:
		errors+=1
		push_error(detail)

func surface(key:String,scale_uv:float)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=load("res://assets/surfaces/"+key+"_diff_1k.jpg")
	mat.normal_enabled=true
	mat.normal_texture=load("res://assets/surfaces/"+key+"_nor_gl_1k.jpg")
	mat.roughness_texture=load("res://assets/surfaces/"+key+"_rough_1k.jpg")
	mat.metallic=.63 if key.begins_with("metal") else .0
	mat.uv1_triplanar=true
	mat.uv1_world_triplanar=true
	mat.uv1_scale=Vector3.ONE*scale_uv
	return mat

func panel(at:Vector3,size:Vector3,mat:Material):
	var node:=MeshInstance3D.new()
	var mesh:=BoxMesh.new()
	mesh.size=size
	node.mesh=mesh
	node.position=at
	node.material_override=mat
	root.add_child(node)

func saved_shader(key:String)->Shader:
	var shader:=Shader.new()
	shader.code=FileAccess.get_file_as_string(base+"source/arsenal_"+key+".gdshader")
	return shader

func compare_guard(label:String,node:Node3D):
	await RenderingServer.frame_post_draw
	var hot:=root.get_texture().get_image()
	await process_frame
	node.hide()
	await RenderingServer.frame_post_draw
	var cold:=root.get_texture().get_image()
	await process_frame
	node.show()
	var w:=cold.get_width()
	var h:=cold.get_height()
	var outside:=0
	var foreground:=0
	var column:=0
	for y in range(0,h,2):
		for x in range(0,w,2):
			var delta:Color=(hot.get_pixel(x,y)-cold.get_pixel(x,y))
			if maxf(absf(delta.r),maxf(absf(delta.g),absf(delta.b)))<.016:continue
			if x<.11*w or x>.89*w:outside+=1
			elif absf(float(x)-.5*w)<.009*w:foreground+=1
			else:column+=1
	print(label," refracted samples ",column," foreground ",foreground," outside ",outside)
	check(outside==0 and foreground==0,label+" foreground and borders")
	check(column>100,label+" visible wake")

func run():
	var script:GDScript=FX
	if before and not air:
		script=GDScript.new()
		script.source_code=FileAccess.get_file_as_string(base+"source/arsenal_fx.gd")
		if script.source_code.is_empty() or script.reload()!=OK:
			push_error("Missing combat fire snapshot")
			quit(1)
			return
	var folder:=base+("before/" if before else "after/")
	if capture and not guard:check(DirAccess.make_dir_recursive_absolute(folder)==OK,"output folder")
	var observer:=Observer.new()
	root.add_child(observer)
	var camera:=Camera3D.new()
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("243547")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("aec2d4")
	e.ambient_light_energy=.37
	e.tonemap_mode=Environment.TONE_MAPPER_ACES
	e.glow_enabled=true
	e.glow_intensity=.7
	camera.environment=e
	camera.fov=42.
	root.add_child(camera)
	if guard:
		var post:=MeshInstance3D.new()
		var mesh:=BoxMesh.new()
		mesh.size=Vector3(.009,.5,.01)
		post.mesh=mesh
		post.position=Vector3(0.,0.,-.23)
		camera.add_child(post)
	var key:=DirectionalLight3D.new()
	key.rotation_degrees=Vector3(-38.,42.,0.)
	key.light_energy=.57
	root.add_child(key)
	var metal:=surface("metal_plate_02",.82)
	var floor_mat:=surface("concrete_floor",.43)
	var wall:=surface("concrete",.6)
	panel(Vector3(0,-.25,0),Vector3(20,.5,20),floor_mat)
	panel(Vector3(0,3,-.15),Vector3(20,6,.3),wall)
	for i in range(-9,10):
		panel(Vector3(i*1.1,2,.045),Vector3(.975,4,.09),metal)
		panel(Vector3(i*1.1+.53,2,.077),Vector3(.05,4,.154),metal)
	for label in ["impact","burst"]:
		var direct:bool=label=="impact"
		camera.position=Vector3(.29,1.25,.91) if direct else Vector3(2.15,2.23,6.25)
		camera.look_at(Vector3(0,1.112,.09) if direct else Vector3(0,.91,2.4))
		var fx=script.new()
		root.add_child(fx)
		fx.setup({"p":observer})
		fx.set_process(false)
		if before and not air:
			var flare:=saved_shader("sprite")
			for pool in [fx.sprites,fx.near]:
				var jet=pool.mat.get_shader_parameter("jet")
				var branches=pool.mat.get_shader_parameter("branches")
				pool.mat.shader=flare
				pool.mat.set_shader_parameter("jet",jet)
				pool.mat.set_shader_parameter("branches",branches)
			var scorch=fx.decals.mat.get_shader_parameter("scorch")
			fx.decals.mat.shader=saved_shader("decal")
			fx.decals.mat.set_shader_parameter("scorch",scorch)
			var wave:=saved_shader("shock")
			for slot in fx.shocks:slot[1].shader=wave
		for i in 4:await process_frame
		if direct:
			fx.strike(C.SHOTGUN,Vector3(0,1,.09),Vector3.BACK,"metal")
		else:
			fx.boom(C.LAUNCHER,Vector3(0,0,2.4),Vector3.UP,3.4,"stone")
		check(fx.decals.at==1,label+" mark count")
		check(fx.lamps.size()==5 and fx.shocks.size()==5,label+" fixed pools")
		var ignition:float=fx.lamps[0].light_energy
		var colour:Color=fx.lamps[0].light_color
		if air:
			check(fx.hot_air.at==1 and fx.hot_air.node.visible,label+" wake created")
			if before:fx.hot_air.node.hide()
		for frame in range(1,91 if air else 61):
			fx._process(1./60.)
			if not before and frame==6:
				check(fx.lamp_at==1 and fx.lamps[0].visible,label+" light active")
			if not before and frame==18:
				var lamp:OmniLight3D=fx.lamps[0]
				check(lamp.light_energy>0. and lamp.light_energy<ignition*.56,label+" cooling light")
				check(lamp.light_color.b<colour.b and lamp.light_color.g<colour.g,label+" cooling tint")
			if air and not before:
				if frame==(30 if direct else 48):
					check(fx.hot_air.node.visible,label+" heat survives flame")
					if guard and capture:await compare_guard(label,fx.hot_air.node)
				if frame==84:check(not fx.hot_air.node.visible,label+" wake ended")
			if capture and not guard and (sequence or frame in (AIR_FRAMES if air else KEY_FRAMES)):
				await RenderingServer.frame_post_draw
				var path:=folder+"%s_%03d.png"%[label,frame]
				check(root.get_texture().get_image().save_png(path)==OK,path)
				await process_frame
		for l in fx.lamps:check(not l.visible,label+" extinguished")
		for sh in fx.shocks:check(not sh[0].visible,label+" pressure ended")
		if not before and direct:
			fx.strike(C.SHOTGUN,Vector3(0,1,.09),Vector3.BACK,"metal",1)
			fx.strike(C.SHOTGUN,Vector3(0,1,.09),Vector3.BACK,"shield",0)
			check(fx.lamp_at==1 and fx.decals.at==2,"secondary pellets / shield")
			if air:check(fx.hot_air.at==1,"secondary pellets / shield do not emit heat")
			# The headless dummy rendering server never stores MultiMesh data.
			if capture:
				observer.up_direction=Vector3.RIGHT
				for n in [Vector3.UP,Vector3.LEFT]:
					var slot:int=fx.sprites.at
					fx.strike(C.SHOTGUN,Vector3.ZERO,n,"metal")
					var xf:Transform3D=fx.sprites.mm.get_instance_transform(slot)
					check(xf.origin.distance_to(.016*n)<.001,"flame anchored at contact")
					check(xf.basis.y.dot(n)>0.,"flame stays outside solid")
					if n==Vector3.UP:check(xf.basis.y.normalized().x>.97,"local gravity")
				observer.up_direction=Vector3.UP
		if not before and not direct:
			for i in 5:
				fx.shock(Vector3.ZERO,1.,.25,Color.WHITE)
				fx.lamp(Vector3.ZERO,Color.CYAN,1.,1.,.25)
			fx._process(.125)
			for l in fx.lamps:
				check(l.light_color==Color.CYAN and is_equal_approx(l.light_energy,.15),"recycled lamp")
			for sh in fx.shocks:
				check(sh[1].render_priority==0 and not sh[1].get_shader_parameter("heated"),"recycled pressure")
			if air:
				for j in 12:fx.strike(C.SHOTGUN,Vector3.ZERO,Vector3.UP,"metal")
				check(fx.hot_air.capacity==6 and fx.hot_air.at==1,"bounded wake pool")
				fx.clock=899.99
				fx._process(.02)
				check(not fx.hot_air.node.visible,"wake reset on clock wrap")
		fx.near.node.free()
		fx.near_smoke.node.free()
		fx.free()
	print("COMBAT FIRE ",folder," errors=",errors)
	quit(1 if errors else 0)
