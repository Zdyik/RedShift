extends "res://tests/ch01_districts.gd"
## Render test, --resolution 1440x864 --fixed-fps 60 --script res://tests/ch01_light_response.gd
## -- test=districts ch=1 q=2 docked=1 manual_dialog=1
## Pause the flight and the moving GI probes. Only the lamp input changes.
var SHOTS:="res://../qa/evidence/optics/props/lighting/lab/"

func _sample(image:Image,x:int,y:int)->Vector3:
	var total:=Vector3.ZERO
	for i in range(x,x+24):
		for j in range(y,y+40):
			var c:=image.get_pixel(i,j)
			total+=Vector3(c.r,c.g,c.b)
	return (total*255./960.).round()

func tour():
	if "emitter_review" in OS.get_cmdline_user_args():
		SHOTS="res://../qa/emitters/response/"
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
	ch.shore.cargo.hud.modulate.a=0.
	p.actor.hide()
	game.hud.visible=false
	var cam:Camera3D=ch.ext_cam
	cam.make_current()
	cam.attributes=null
	cam.near=.032
	cam.fov=49.
	var deck_frame:Node3D=ch.vessel.model
	cam.global_position=deck_frame.to_global(Vector3(3.97,5.24,-16.57))
	cam.look_at(deck_frame.to_global(Vector3(4.71,4.865,-16.26)),deck_frame.global_basis.y)
	for j in 112:await process_frame
	var keys=ch.task_lights
	var light
	for lamp in get_nodes_in_group("task_light"):
		if lamp.is_in_group("gi_source"):check(false,"second GI source")
		if lamp.cabin and lamp.visible and lamp.throw_m<.45:light=lamp
	check(light!=null,"shadowed desk lamp")
	if not light:return
	var back:Color=light.back
	var hue:Color=light.tint
	# Project the current captain's mug instead of sampling pixels from
	# the retired cabin layout. Probe the side away from the reading light.
	var mug:=cam.unproject_position(deck_frame.to_global(Vector3(4.726,4.849,-16.27)))
	var stem:=Vector2i((mug*Vector2(1440,864)/root.get_visible_rect().size).round())-Vector2i(12,12)
	paused=true
	var readings:={}
	for state in ["direct","warm","ice","cool","repeat"]:
		light.tint=Color("86c9ff") if state=="cool" else hue
		light.back=back
		if state=="direct":light.back=Color.BLACK
		if state=="ice":light.back=Color("8dd3fb").srgb_to_linear()
		keys.tick(ch,cam,1./60.)
		for i in 20:await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		if shot.get_size()!=Vector2i(1440,864):
			check(false,"requires a 1440 by 864 viewport")
			paused=false
			return
		var right:=_sample(shot,stem.x+18,stem.y)
		var left:=_sample(shot,stem.x-18,stem.y)
		readings[state]=right
		readings[state+"_lit"]=left
		print("CUP ",state," at ",stem,"  left ",left,"  right ",right)
		if state!="repeat":
			check(shot.save_jpg(ProjectSettings.globalize_path(SHOTS+state+".jpg"),.975)==OK,"save "+state)
	paused=false
	check(readings.warm.x>readings.direct.x+5.,"wood warms shadow side")
	check(readings.ice.z>readings.warm.z+5.,"ice cools shadow side")
	check(readings.cool_lit.z>readings.warm_lit.z+5.,"cool lamp response on illuminated side")
	check(readings.warm.distance_to(readings.repeat)<5.,"repeatability")
	p.cam.make_current()
