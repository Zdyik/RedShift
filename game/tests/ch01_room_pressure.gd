extends "res://tests/ch01_surfaces.gd"
## Inspect the room via the inventory and production shader parameters.
const Goods=preload("res://scripts/cargo_list.gd")
var OUT_PATH:="res://../qa/evidence/live/legacy/" if "tag=live" in OS.get_cmdline_user_args() else "res://../qa/evidence/response/action/"
func photograph(id:String,delay:int):
	for i in delay:await RenderingServer.frame_post_draw
	var file:=ProjectSettings.globalize_path(OUT_PATH+id+".jpg")
	var img:=root.get_texture().get_image()
	check(img.save_jpg(file,.98)==OK,"PHOTO "+id)
	return img

func _lens(unit:Node3D,from:Vector3,to:Vector3,fov:float):
	var cam:Camera3D=ch.ext_cam
	cam.attributes=null
	cam.near=.036
	cam.fov=fov
	cam.make_current()
	cam.global_position=unit.to_global(from)
	cam.look_at(unit.to_global(to),unit.global_basis.y)

func tour():
	root.content_scale_size=Vector2i(1600,960)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps=0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_PATH))
	var bag=ch.shore.cargo
	bag.hud.modulate.a=0.
	p.actor.hide()
	game.hud.visible=false
	var d:Dictionary=street.landmarks[3]
	var plate=blocks._plate(d,0)
	for j in plate.rooms.size():
		if blocks._suite_kind(d,0,j)!=0:continue
		var t:Transform3D=plate.rooms[j][0]
		await visit(d,t*Vector3(0,0,2.1))
		var unit:Node3D=room().suites[j]
		await place_on(unit,Vector3(.51,.76,-.59))
		var g:Dictionary=bag.groups[str(unit.name)]
		var r=g.response
		_lens(unit,Vector3(.976,.977,-1.143),Vector3(.51,.65,-1.73),50.)
		await photograph("rest",32)
		check(r.pressure==Vector2.ONE,"both pads loaded")
		var slot:Dictionary
		for s in g.slots:
			if s.id==Goods.PILLOW and s.pt.x>0.:slot=s
		bag.stock.clear()
		p.cam.global_position=unit.to_global(Vector3(.51,1.62,-.51))
		p.cam.look_at(unit.to_global(slot.pt),unit.global_basis.y)
		bag._collect(false,slot.token)
		check(bag.consumed.has(slot.token),"pickup by line of sight")
		bag._update_shadows()
		await photograph("uncover",6)
		check(r.occupied==Vector2(1,0) and r.pressure.y>.1 and r.pressure.y<1.,"independent elastic recovery")
		await photograph("relaxed",84)
		check(r.pressure==Vector2(1,0),"settled with no residual load")
		p.cam.global_basis=unit.global_basis*Basis(Vector3.RIGHT,-.41)
		bag._place(Goods.PILLOW)
		await photograph("return",35)
		check(not bag.stock.has(Goods.PILLOW) and r.occupied==Vector2.ONE and r.pressure==Vector2.ONE,"placed onto lower fitted sheet")
		break
	var t:Transform3D=plate.rooms[9][0]
	await visit(d,t*Vector3(0,0,2.1))
	var unit:Node3D=room().suites[9]
	var g:Dictionary=bag.groups[str(unit.name)]
	var r=g.response
	# The mug is beyond the right edge. Observe its lit neighbour at
	# constant direct light, then disable only the local reflection.
	_lens(unit,Vector3(-.402,.646,.871),Vector3(-.405,.47,.662),20.)
	var image_a:Image=await photograph("spill",45)
	var packet:PackedVector4Array=r.packets.duplicate()
	var origin:Vector3=unit.to_global(Vector3(-.27,.527,.67))
	check(not ch.ext_cam.is_position_in_frustum(origin) and packet.size()>=3,"offscreen contributor")
	if packet.size()<3:return
	var selected:=-1
	for i in int(packet[-1].w):
		var pos:=packet[2*i]
		if Vector2(pos.x,pos.z).distance_to(Vector2(-.27,.67))<.06:selected=i
	check(selected>=0,"cup in the light budget")
	if selected<0:return
	var flux:="flux_%d"%selected
	r.fabric.set_shader_parameter(flux,Vector4.ZERO)
	var image_b:Image=await photograph("mask",32)
	var change:=0.
	var count:=0
	for y in range(240,910,5):
		for x in range(700,1580,5):
			var a:=image_a.get_pixel(x,y)
			var b:=image_b.get_pixel(x,y)
			change+=a.get_luminance()-b.get_luminance()
			count+=1
	print("SPILL delta luma/255 ",255.*change/count)
	check(change>0.,"diffuse light reaches adjacent support")
	r.fabric.set_shader_parameter(flux,packet[2*selected+1])
	ch.ext_cam.rotate_y(PI)
	bag._update_shadows()
	check(r.packets==packet,"turning away preserves local return")
	var tint:Color=r.wash.light_color
	var energy:float=r.wash.light_energy
	r.wash.light_color=Color(.15,.2,1.)
	bag._update_shadows()
	check(r.packets[1].x<packet[1].x*.1,"reflector follows lamp colour")
	r.wash.light_energy=0.
	bag._update_shadows()
	check(r.packets.size()==1 and r.fabric.get_shader_parameter("return_key")==Vector4.ZERO,"no residual spill on power off")
	r.wash.light_color=tint
	r.wash.light_energy=energy
	await place_on(unit,Vector3(-.22,.027,1.74))
	_lens(unit,Vector3(-.22,.859,.958),Vector3(-.27,.51,.67),33.)
	await photograph("tea",32)
	var mug:Dictionary
	for s in g.slots:
		if s.id==Goods.TEA:mug=s
	p.cam.global_position=unit.to_global(Vector3(-.21,1.236,1.522))
	p.cam.look_at(unit.to_global(mug.pt),unit.global_basis.y)
	bag._collect(false,mug.token)
	check(bag.consumed.has(mug.token),"tea lifted")
	await photograph("ring",24)
	var ring:Vector4=r.fabric.get_shader_parameter("cup_ring")
	check(ring.w>.96 and ring.w<1. and r.packets.size()<packet.size(),"return clears and water stays")
	if r.drying:r.drying.custom_step(43.)
	await photograph("dry",12)
	var residue:Vector4=r.fabric.get_shader_parameter("cup_ring")
	check(residue.w==0. and residue.z>0.,"only mineral deposit remains")
	p.cam.make_current()
	game.hud.visible=true
