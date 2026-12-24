extends Node3D
const C=preload("res://scripts/cargo_list.gd")
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GRIP:=Vector3(0,.113,0)
var c
var weapon:MeshInstance3D
var fitted:=[]
var viewport:SubViewport
var hand:Node3D
var sight:MeshInstance3D
var support:MeshInstance3D
var right:MeshInstance3D
var blaze:MeshInstance3D
var flash_t:=0.
var bob:=0.
var arc:=MeshInstance3D.new()
var points:=[]
var jet:=StandardMaterial3D.new()
var sparks:=StandardMaterial3D.new()
var scar:=StandardMaterial3D.new()
var hostile:=StandardMaterial3D.new()
var slug:=StandardMaterial3D.new()
var streak:=StandardMaterial3D.new()
var debris:=[]
var tube:=CylinderMesh.new()
var slug_mesh:=CylinderMesh.new()
var mark:=CylinderMesh.new()
var flash_mesh:Mesh
var marks:=[]

func setup(system):
	c=system
	for pair in [[jet,Color("ffd080")],[sparks,Color("fff3d5")],[hostile,Color("ff6650")]]:
		var mat:StandardMaterial3D=pair[0]
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=pair[1]
		mat.emission_enabled=true
		mat.emission=pair[1]
		mat.emission_energy_multiplier=3.4 if mat==sparks else 1.75
	slug.albedo_color=Color("d39957")
	slug.metallic=.62
	slug.roughness=.28
	scar.albedo_color=Color("1b1e20")
	scar.roughness=.82
	tube.radial_segments=5
	tube.top_radius=.5
	tube.bottom_radius=.5
	tube.height=1.
	slug_mesh.radial_segments=7
	slug_mesh.top_radius=.006
	slug_mesh.bottom_radius=.006
	slug_mesh.height=.036
	mark.radial_segments=9
	mark.top_radius=.031
	mark.bottom_radius=.043
	mark.height=.007
	var f:=F.new()
	f.paint(Color.WHITE,.4,.1,3.4)
	f.rod(Vector3.ZERO,X*.223,.042,.002,9)
	for i in 7:
		var d:=Y.rotated(X,i*TAU/7.)
		f.rod(X*.037,X*(.101+.03*(i%3))+d*(.056+i*.005),.015,.001,5)
	flash_mesh=f.mesh()
	add_child(arc)
	arc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	streak.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	streak.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	streak.vertex_color_use_as_albedo=true
	streak.cull_mode=BaseMaterial3D.CULL_DISABLED
	arc.material_override=streak

func _make_view():
	if viewport or DisplayServer.get_name()=="headless":return
	viewport=SubViewport.new()
	viewport.transparent_bg=true
	viewport.own_world_3d=true
	viewport.msaa_3d=Viewport.MSAA_2X
	viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(viewport)
	var cam:=Camera3D.new()
	viewport.add_child(cam)
	cam.near=.018
	cam.far=4.
	cam.fov=60.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("bbd6ec")
	env.ambient_light_energy=.59
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	cam.environment=env
	for item in [[Vector3(3.,5.,2.),Color("ffe1b9"),1.89],[Vector3(-4.,3.,-4.),Color("84c9ff"),3.7]]:
		var lamp:=DirectionalLight3D.new()
		viewport.add_child(lamp)
		lamp.position=item[0]
		lamp.look_at(Vector3.ZERO)
		lamp.light_color=item[1]
		lamp.light_energy=item[2]
	hand=Node3D.new()
	viewport.add_child(hand)
	sight=MeshInstance3D.new()
	sight.material_override=c.bag.material
	hand.add_child(sight)
	right=Kit.mi(hand,_glove(false),c.bag.material)
	support=Kit.mi(hand,_glove(true),c.bag.material)
	blaze=Kit.mi(hand,flash_mesh,sparks)
	blaze.hide()

func _glove(left:bool)->Mesh:
	# Local forearms and a segmented, padded grip, relative to the weapon.
	var f:=F.new()
	var side:float=-1. if left else 1.
	var start:=Vector3(-.38,-.18,side*.20)
	var wrist:=Vector3(-.065,-.036,side*.038)
	f.paint(Color("293e50"),.63,.09)
	f.rod(start,wrist,.087,.056,13)
	for j in 3:
		var a:=start.lerp(wrist,.62+j*.114)
		f.paint(Color("131f29") if j!=1 else Color("516172"),.49,.21)
		f.rod(a,a+(wrist-start)*.08,.075-j*.006,-1.,12)
	f.paint(Color("1c2832"),.57,.24)
	f.ball(wrist+X*.047,Vector3(.068,.071,.045),14,8)
	f.paint(Color("3b4b59"),.42,.26)
	f.box(wrist+X*.046+Z*side*.036,Vector3(.069,.086,.026))
	for i in 4:
		var pt:=Vector3(.027,.024-i*.022,side*.029)
		f.paint(Color("26333d"),.64,.13)
		f.rod(pt,pt-Z*side*.068,.013,.011,9)
		f.paint(Color("4e5a60"),.55,.19)
		f.rod(pt,pt-Z*side*.02,.014,-1.,9)
	f.paint(Color("283642"),.51,.09)
	f.rod(Vector3(-.047,-.011,-side*.027),Vector3(.012,.04,-side*.032),.022,.016,10)
	return f.mesh()

func rebind():
	fitted.clear()
	weapon=null
	if not is_instance_valid(c.p):return
	suit()
	change_weapon()

func _attach(parent:Node3D,id:int,at:Vector3,scale_factor:=1.):
	var part:=Kit.mi(parent,c.bag.models.get_mesh(id),c.bag.material)
	part.layers=int(c.p.get_meta("lyr",17))
	part.scale=Vector3.ONE*scale_factor
	part.position=at
	fitted.append(part)

func suit():
	for piece in fitted:
		if is_instance_valid(piece):piece.queue_free()
	fitted.clear()
	if not is_instance_valid(c.p):return
	var j:Dictionary=c.p.actor.J
	for id in c.slots.values():
		if id==C.HELMET:_attach(j.head,id,Vector3(0,-.084,-.013))
		elif id==C.BRACERS:
			for side in [-1.,1.]:
				var part:=Kit.mi(j.el_r if side>0 else j.el_l,_bracer(),c.bag.material)
				part.layers=int(c.p.get_meta("lyr",17))
				fitted.append(part)
		else:_attach(j.chest,id,Vector3(0,-.221,-.012),.96)

func _bracer()->Mesh:
	var f:=F.new()
	for j in 4:
		var from:=Y*(-.021-j*.052)
		f.paint(Color("364e5f") if j%2==0 else Color("1c2c39"),.32,.65)
		f.rod(from,from-Y*.046,.072-j*.004,.07-j*.004,12)
		f.paint(Color("68deff"),.3,.32,.85)
		f.box(from-Y*.022-Z*.066,Vector3(.062,.006,.01))
	return f.mesh()

func change_weapon():
	if is_instance_valid(weapon):
		weapon.hide()
		weapon.queue_free()
	weapon=null
	suspend()
	if c.weapon<0 or not is_instance_valid(c.p):return
	weapon=Kit.mi(c.p.actor,c.bag.models.get_mesh(c.weapon),c.bag.material)
	weapon.layers=int(c.p.get_meta("lyr",17))
	if c.gun():
		_make_view()
		if viewport:
			sight.mesh=weapon.mesh
			right.position=GRIP
			support.position=Vector3(.213 if c.weapon!=C.SMG else .164,.131,0)
			support.visible=c.weapon!=C.PISTOL
			blaze.position=Vector3(c.stats[8],.205,0)

func suspend():
	if is_instance_valid(weapon):weapon.hide()
	if viewport and viewport.render_target_update_mode!=SubViewport.UPDATE_DISABLED:
		viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
	points.clear()
	arc.hide()

func muzzle()->Vector3:
	var p:PlayerTP=c.p
	return p.global_position+p.up_direction*1.39+p.cam.global_basis.x*.159+c.focus.dir*(float(c.stats[8])+.36)

func _fp_pose(dt:float):
	var p:PlayerTP=c.p
	var ads:=p.optic
	var size:=get_viewport().get_visible_rect().size
	var dims:=Vector2i(size*minf(1.,1280./size.x))
	if viewport.size!=dims:viewport.size=dims
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var load_phase:=sin(p.actor.reload_phase*PI)
	var moving:=minf(1.,p.velocity.length()*.25)
	bob+=dt*(2.4+moving*6.)
	var lift:=.245 if c.weapon==C.PISTOL else (.302 if c.weapon==C.MARKSMAN else .286)
	var hip:=Vector3(.138,-.329,-.366) if c.weapon==C.PISTOL else Vector3(.195,-.383,-.417)
	var pos:=hip.lerp(Vector3(0.,-lift,-.376 if c.weapon!=C.PISTOL else -.421),ads)
	pos+=Vector3(sin(bob)*.009,cos(bob*2.)*.006,0)*(.28+moving)*(1.-ads)
	pos+=Vector3(.035,-.131,.114)*load_phase
	pos+=Vector3(0.,.008,.044)*p.actor.kick
	var turn:=Basis.from_euler(Vector3(p.actor.kick*.088-.29*load_phase,.113*(1.-ads)+load_phase*.46,-load_phase*.65))
	hand.transform=Transform3D(turn*Basis(Y,PI*.5),pos)
	support.position.y=.131-.279*load_phase
	blaze.visible=flash_t>0.

func update_pose(dt:float):
	flash_t=maxf(0.,flash_t-dt)
	if not is_instance_valid(weapon):return
	var p:PlayerTP=c.p
	var a:=p.actor
	var forward:Vector3=c.focus.dir
	var grip:=a.prop_r.global_position
	var up:=p.up_direction
	var turn:=Basis.looking_at(forward,up)*Basis(Y,PI*.5)
	if c.gun():
		var show_fp:bool=p.first_person>.72 and not (c.weapon==C.MARKSMAN and p.optic>.88)
		if viewport:
			if show_fp:_fp_pose(dt)
			else:viewport.render_target_update_mode=SubViewport.UPDATE_DISABLED
		turn=turn*Basis(Z,.13*a.kick+.49*sin(PI*a.reload_phase))
	else:
		var t:=a.slash
		var slash:=smoothstep(.09,.71,t)
		var move:=sin(t*PI)
		var yaw:=lerpf(-.79,(slash-.5)*3.14*a.swing_side,move)
		var lift:=lerpf(.31,.67-slash*1.15,move)
		if c.guard:
			yaw=1.04
			lift=.88
		turn=a.global_basis*Basis(Y,PI*.5+yaw)*Basis(Z,lift)
	weapon.global_transform=Transform3D(turn,grip-turn*GRIP)
	var tip:=weapon.global_transform*Vector3(c.stats[8],.16 if not c.gun() else .205,0.)
	var block:Dictionary=c.ray(grip,tip,[p.get_rid()])
	weapon.visible=p.first_person<.72 and (not block or c.who(block)!=null)
	if not c.gun():_ribbon(grip,tip,a.slash)

func _ribbon(base:Vector3,tip:Vector3,phase:float):
	if phase>.07 and phase<.86 and weapon.visible:
		points.append([to_local(base.lerp(tip,.29)),to_local(tip),c.tick_time])
	while points and c.tick_time-points[0][2]>.14:points.pop_front()
	arc.visible=points.size()>=2
	if not arc.visible:return
	var im:=ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for pair in points:
		var age:=clampf(1.-(c.tick_time-float(pair[2]))/.14,0.,1.)
		im.surface_set_color(Color(.29,.77,.99,.024*age))
		im.surface_add_vertex(pair[0])
		im.surface_set_color(Color(.67,.95,1.,.76*age))
		im.surface_add_vertex(pair[1])
	im.surface_end()
	arc.mesh=im

func _effect(mesh:Mesh,mat:Material,at:Vector3,life:float)->MeshInstance3D:
	var m:=Kit.mi(self,mesh,mat)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.global_position=at
	var tw:=m.create_tween()
	tw.tween_interval(life)
	tw.tween_callback(m.queue_free)
	return m

func tracer(a:Vector3,b:Vector3,enemy:bool):
	var d:=b-a
	if d.length()<.12:return
	var start:=a.lerp(b,.07)
	var m:=_effect(tube,hostile if enemy else jet,(start+b)*.5,.064)
	m.global_basis=Basis(Quaternion(Y,d.normalized())).scaled_local(Vector3(.009,d.length()*.93,.009))

func flash():
	flash_t=.055
	var p:PlayerTP=c.p
	var pos:=muzzle()
	if p.first_person<.72 and is_instance_valid(weapon) and weapon.visible:
		var m:=_effect(flash_mesh,sparks,pos,.057)
		m.global_transform=weapon.global_transform.translated_local(Vector3(c.stats[8],.205,0))
	var light:=Kit.omni(self,to_local(pos),Color("ffab5e"),1.72,2.65,false)
	var tween:=light.create_tween()
	tween.tween_property(light,"light_energy",0.,.084)
	tween.tween_callback(light.queue_free)
	var shell:=_effect(slug_mesh,slug,pos,.58)
	var v:=p.cam.global_basis
	shell.global_position=p.global_position+p.up_direction*1.47-v.z*.48+v.x*.24
	debris.append([shell,v.x*1.68+v.y*1.36+v.z*.66,p.up_direction])

func _process(dt:float):
	for i in range(debris.size()-1,-1,-1):
		var part:Array=debris[i]
		if not is_instance_valid(part[0]):
			debris.remove_at(i)
			continue
		part[1]-=part[2]*dt*9.8
		part[0].global_position+=part[1]*dt
		part[0].rotate_object_local(Z,dt*16.)

func impact(hit:Dictionary,actor:bool):
	var n:Vector3=hit.normal
	if n.length_squared()<.8:return
	var at:Vector3=hit.position+n*.007
	if not actor and hit.collider is StaticBody3D and not hit.collider.has_meta("liner_velocity"):
		var hole:=_effect(mark,scar,at,7.)
		hole.global_basis=Basis(Quaternion(Y,n))
		marks.append(weakref(hole))
		if marks.size()>48:
			var oldest=marks.pop_front().get_ref()
			if oldest:oldest.queue_free()
	for j in (4 if actor else 7):
		var d:Vector3=(n+Vector3(c.rng.randf_range(-1.,1.),c.rng.randf_range(-1.,1.),c.rng.randf_range(-1.,1.))).normalized()
		var spark:=_effect(tube,sparks if actor else jet,at,.146)
		spark.global_basis=Basis(Quaternion(Y,d)).scaled_local(Vector3(.009,.063,.009))
		spark.create_tween().tween_property(spark,"global_position",at+d*c.rng.randf_range(.14,.59),.137).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
