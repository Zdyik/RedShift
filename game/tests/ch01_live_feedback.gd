extends "res://tests/ch01_surfaces.gd"
## --resolution 1600x960 --fixed-fps 60 --script res://tests/ch01_live_feedback.gd -- test=districts ch=1 q=2 docked=1 manual_dialog=1
const Goods=preload("res://scripts/cargo_list.gd")
const DIR:="res://../qa/evidence/live/room/"
var bag
var cam:Camera3D

func _capture_dir()->String:return DIR

func _lens(unit:Node3D,from:Vector3,to:Vector3,angle:float):
	cam.make_current()
	cam.fov=angle
	cam.global_position=unit.to_global(from)
	cam.look_at(unit.to_global(to),unit.global_basis.y)

func _frame(label:String,n:int):
	for j in n:await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path(DIR+label+".jpg")
	check(root.get_texture().get_image().save_jpg(path,.98)==OK,"PHOTO "+label)

func _seat(unit:Node3D,r):
	await place_on(unit,Vector3(.343,.027,.154))
	_lens(unit,Vector3(1.04,.798,.72),Vector3(.326,.56,-.512),45.)
	p.face(rad_to_deg(unit.global_basis.get_euler().y))
	await _frame("sofa",24)
	check(not bag.offer_seat.is_empty() and r.foam.sofa!=null,"available near seat")
	if bag.offer_seat.is_empty():return
	await key(KEY_J)
	await _frame("loading",10)
	print("SEAT first ",r.foam.load_now," blend ",p.rest_blend)
	p.actor.show()
	await _frame("seated",35)
	check(p.actor.state=="sit" and r.foam.load_now>.95,"actual sit action")
	p.actor.hide()
	await _frame("sink",8)
	check(r.foam.sofa.get_blend_shape_value(1)>.95 and r.foam.sofa.get_blend_shape_value(0)<.01,"independent right seat")
	await key(KEY_J)
	await _frame("release",6)
	print("SEAT release ",r.foam.load_now)
	check(r.foam.load_now<1. and r.foam.load_now>.01,"delayed foam recovery")
	await _frame("recovered",90)
	check(r.foam.load_now<.001 and not p.rest_target,"seat released")
	p.face(rad_to_deg(unit.global_basis.get_euler().y)+45.)
	await create_timer(.14).timeout
	await key(KEY_J)
	await create_timer(.48).timeout
	await _frame("left",5)
	check(r.foam.sofa.get_blend_shape_value(0)>.95 and r.foam.sofa.get_blend_shape_value(1)<.01,"aim across table to use left cushion")
	Input.action_press("jump")
	for j in 5:await physics_frame
	Input.action_release("jump")
	check(not is_instance_valid(p.rest_target),"jump exits seat")
	await create_timer(1.12).timeout

func _flash(unit:Node3D,r):
	await place_on(unit,Vector3(.575,.027,.07))
	_lens(unit,Vector3(-.828,1.06,1.651),Vector3(-.46,.502,.557),50.)
	var torch:SpotLight3D=bag.lamp
	# Hold the actual player lamp in a known fixture; keep the external
	# observation camera fixed to decouple the beam from the screenshot.
	torch.top_level=true
	torch.global_position=unit.to_global(Vector3(.08,1.34,1.57))
	torch.look_at(unit.to_global(Vector3(-.31,.47,.67)),unit.global_basis.y)
	bag.enabled.erase(Goods.LAMP)
	await _frame("ambient",24)
	var base:PackedVector4Array=r.packets.duplicate()
	print("SECOND ",r.secondary)
	check(r.secondary>0.,"inter-object light transfer")
	var fb=bag.beam_feedback
	fb.adaptive=false
	bag.enabled[Goods.LAMP]=true
	await _frame("full",28)
	fb.adaptive=true
	await _frame("beam",33)
	print("DIM ",fb.requested," -> ",torch.light_energy)
	check(torch.light_energy<4.9 and torch.light_energy>1.,"near output reduces glare")
	print("PATCHES ",fb.active," rays ",fb.queries," + ",r.queries)
	check(fb.active>0 and fb.queries==5 and r.queries<=8 and base!=r.packets,"bounded beam and object response")
	var lit:PackedVector4Array=r.packets.duplicate()
	torch.light_color=Color("ff723e")
	await _frame("warm",2)
	check(lit!=r.packets,"colour change before old 125 ms update")
	torch.look_at(unit.to_global(Vector3(.37,.57,-.51)),unit.global_basis.y)
	await _frame("sweep",14)
	check(fb.active>0 and lit!=r.packets,"lamp sweep")
	var reduced:float=torch.light_energy
	torch.look_at(unit.to_global(Vector3(-2.53,2.76,-2.41)),unit.global_basis.y)
	await _frame("far",38)
	check(torch.light_energy>reduced+.2,"distance restores beam")
	bag.enabled.erase(Goods.LAMP)
	await _frame("off",2)
	check(fb.active==0 and fb.queries==0 and r.packets==base and is_equal_approx(torch.light_energy,6.),"immediate switch off")
	torch.top_level=false
	torch.transform=Transform3D(Basis.IDENTITY,Vector3(.22,.07,-.15))
	torch.light_color=Color("cce6ff")
	var before:PackedVector4Array=r.packets.duplicate()
	r.wash.light_energy=1.4
	bag.shadow_tick=.121
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	check(r.packets!=before and bag.shadow_tick>.05,"live ceiling wash between scans")

func _quilt(unit:Node3D,r):
	_lens(unit,Vector3(-.71,1.14,.664),Vector3(-.406,.724,-.37),47.)
	await _frame("bed",22)
	await place_on(unit,Vector3(-.411,.76,-.426))
	await _frame("standing",20)
	check(r.foam.in_contact and r.foam.load_now>.95 and p.soft_depth>.04,"quilt carries both feet")
	var a:Vector2=r.foam.bed_left
	var b:Vector2=r.foam.bed_right
	print("FEET ",a," ",b)
	check(a.distance_to(b)>.10,"actual ankle positions")
	Input.action_press("jump")
	for j in 5:await physics_frame
	Input.action_release("jump")
	await _frame("lifting",6)
	check(not r.foam.in_contact and r.foam.load_now<1.,"unload at lift")
	for i in 120:
		await physics_frame
		if r.foam.in_contact:break
	await _frame("land",9)
	check(r.foam.in_contact and r.foam.load_now>.50,"landing impulse")
	await place_on(unit,Vector3(0.,.028,1.29))
	await _frame("clear",77)
	check(r.foam.load_now<.001 and p.soft_depth==0.,"quilt recovery")

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(),true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	bag=ch.shore.cargo
	bag.hud.modulate.a=0.
	p.actor.hide()
	game.hud.visible=false
	cam=ch.ext_cam
	cam.near=.041
	cam.attributes=null
	var d:Dictionary=street.landmarks[3]
	var plate=blocks._plate(d,0)
	for kind in [2,0]:
		for j in plate.rooms.size():
			if kind==2 and j!=9:continue
			if blocks._suite_kind(d,0,j)!=kind:continue
			var t:Transform3D=plate.rooms[j][0]
			await visit(d,t*Vector3(0,0,2.1))
			var unit:Node3D=room().suites[j]
			var r=bag.groups[str(unit.name)].response
			if kind==2:
				await _seat(unit,r)
				await _flash(unit,r)
			else:await _quilt(unit,r)
			break
	p.cam.make_current()
	game.hud.visible=true
