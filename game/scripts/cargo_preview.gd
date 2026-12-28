extends Control
## Shared lighting, model scale and inspection details for the pack and terminal.
const C=preload("res://scripts/cargo_list.gd")
var bag
var studio:SubViewport
var stage:Node3D
var spin:Node3D
var display_mat:ShaderMaterial

func _turntable(dim: Vector2i, span: float) -> void:
	display_mat = Mats.sm("cargo_finish", {"studio":true})
	studio = _studio(dim, span, false)
	stage = Node3D.new()
	studio.add_child(stage)
	spin = Node3D.new()
	stage.add_child(spin)

func _pitch(id:int)->float:
	if id in range(C.ROTOR,C.RELAY) or id in range(C.FIBRE,C.LETTER) or id in [C.PLATE,C.MEAL,C.TIN]:return .75
	if id in range(C.LETTER,C.WATCH) or id==C.WATCH:return .14
	if C.ARMS.has(id):return .16
	return .31

func _studio(dim:Vector2i,span:float,once:bool)->SubViewport:
	var v:=SubViewport.new()
	v.size=dim
	v.own_world_3d=true
	v.transparent_bg=true
	v.msaa_3d=Viewport.MSAA_4X
	# Only the turntable has an isolated shadow caster. A spotlight
	# captures its silhouette in one tile, independent of the main atlas.
	var cast:bool=not once and bag.game.quality>0 and not bag.game.targs.has("noshadow")
	if cast:
		v.positional_shadow_atlas_size=2048 if bag.game.quality>=2 else 1024
		v.positional_shadow_atlas_quad_0=Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	v.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(v)
	var camera:=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=span
	camera.position.z=6.
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("cad9ee")
	env.ambient_light_energy=.31
	env.tonemap_exposure=.88
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	camera.environment=env
	v.add_child(camera)
	var rig:=[[Vector3(-3.,4.,3.5),Color("fff3e7"),1.62],[Vector3(3.,1.,-2.),Color("afd7ff"),1.78],[Vector3(3.,-.4,2.),Color("ccdeff"),.38]]
	for i in rig.size():
		var setup:Array=rig[i]
		var key:Light3D
		if cast and i==0:
			var softbox:=SpotLight3D.new()
			softbox.spot_range=15.
			softbox.spot_angle=23.
			softbox.spot_angle_attenuation=.37
			softbox.spot_attenuation=0.
			softbox.shadow_enabled=true
			softbox.shadow_bias=.013
			softbox.shadow_normal_bias=.52
			softbox.shadow_blur=1.34
			softbox.light_size=.13 if bag.game.quality>=2 else 0.
			softbox.light_specular=.57
			key=softbox
		else:
			key=DirectionalLight3D.new()
		v.add_child(key)
		key.position=setup[0]
		key.look_at(Vector3.ZERO)
		key.light_color=setup[1]
		key.light_energy=setup[2]
	return v

func _mesh(parent:Node3D,id:int,span:float):
	var mesh:Mesh=bag.models.get_mesh(id)
	var bounds:=mesh.get_aabb()
	var scale_factor:=span/bounds.size.length()
	var node:=Kit.mi(parent,mesh,bag.Models.finish(id,display_mat,true))
	node.scale=Vector3.ONE*scale_factor
	node.position=-bounds.get_center()*scale_factor
	if parent==spin:_decals(node,id)
	return node

# Small-print decals only resolve at inspection scale. Attach them to the
# model before it spins so they stay on the correct face during rotation.
func _mark(node:Node3D,txt:String,x:float,y:float,z:float,width:float,col:Color,side:=0.):
	var label:=Kit.label(node,txt,Vector3(x,y,z)*.001,56,col,1.,Vector3(0,side,0),Ui.head)
	label.pixel_size=width*.001/Ui.head.get_string_size(txt,0,-1,56).x

func _decals(node:Node3D,id:int):
	var bone:=Color("e4dfcc")
	var brass:=Color("d3ac75")
	var dark:=Color("111722")
	match id:
		C.SCAN:
			_mark(node,"ARC    /    01",-84,168,87,80,bone)
			_mark(node,"SURVEY   SYSTEMS",166,122,0,85,bone,90.)
			_mark(node,"RX     09",85,147,116,32,dark)
		C.WATCH:
			_mark(node,"MERIDIAN",0,108,20.5,20,brass)
			_mark(node,"12",0,114,20.6,5,bone)
			_mark(node,"24",0,75,21,4,dark)

		C.ARRAY,C.MESH,C.STABILIZER:_mark(node,C.code(id),0,136,34,38,bone)

		C.RADIO:_mark(node,"VHF   /   05",0,71,31,47,dark)
		C.BADGE:_mark(node,"S E R V I C E",0,43,8,45,bone)
