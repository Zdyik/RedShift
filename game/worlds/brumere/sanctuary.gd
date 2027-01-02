extends Node3D
## The congregation floor shares world space with the exterior, including
## collision while the doors are shut. Only interior draw calls can sleep.
const Batch:=preload("batch.gd")
const Cut:=preload("sanctuary_carvings.gd")
const Glass:=preload("minster_lights.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FRONT:=Basis(-X,Y,-Z)
const BOTH:=[-1.,1.]
const FLOOR:=1.92
const LAYER:=512
const AMBER:=Color("ffb353")
const DAY:=Color("b6ceff")
const CHASUBLE:=[Color("742523"),Color("683927"),Color("24574c"),Color("393e72"),Color("623654")]
var doors:Node3D
var detail:Batch
var exterior:Batch
var cloth:Color
var candles:=preload("candle.gd").new()

static func install(b:Batch,city:int,door:Node3D)->void:
	var church:=new()
	church.name=&"Sanctuary"
	church.doors=door
	church.exterior=b
	church.detail=Batch.new(b.palette)
	church.cloth=CHASUBLE[city]
	church._stock()
	church._structure()
	church._furnish(city)
	church.candles.install(church,b.palette,LAYER,85.)
	church.candles=null
	var room:=church.detail.finish()
	for child in room.get_children():
		if child is GeometryInstance3D:child.layers=LAYER
		if child is MultiMeshInstance3D and child.material_override==b.palette.choir and child.multimesh.mesh==b.palette.meshes.box:
			door.bind_floor(child)
	church.add_child(room)
	church.visible=false
	b.root.add_child(church)
	church.exterior=null
	church.detail=null

func _process(_dt:float)->void:
	var eye:=get_viewport().get_camera_3d()
	if not eye:return
	var p:=to_local(eye.global_position)
	# Open leaves reveal the entire nave even from the bottom step.
	visible=(absf(p.x)<20.4 and p.y<29.5 and p.z> -19.35 and p.z<22.) or (doors.fraction>.0 and p.length_squared()<116.*116.)

func _stock()->void:
	var lib:=detail.palette
	if lib.has("choir"):return
	var mat:=ShaderMaterial.new()
	mat.shader=preload("sanctuary.gdshader")
	mat.set_shader_parameter("marble",preload("res://assets/surfaces/marble_01_diff_1k.jpg"))
	mat.set_shader_parameter("marble_n",preload("res://assets/surfaces/marble_01_nor_gl_1k.jpg"))
	mat.set_shader_parameter("stone",preload("res://assets/botanical/sandstone_blocks_05_diff_1k.jpg"))
	for key in ["stone_n","grit","scraped","oxide_n","deposits","wood","wood_n"]:
		mat.set_shader_parameter(key,lib.surface.get_shader_parameter(key))
	lib.choir=mat
	lib.inner_glass=lib.minster_lights.duplicate()
	lib.inner_glass.set_shader_parameter("inside_glass",true)
	lib.stall=ShaderMaterial.new()
	lib.stall.shader=preload("choir_stall.gdshader")
	for key in ["grit","scraped","oxide_n","deposits","wood","wood_n"]:
		lib.stall.set_shader_parameter(key,mat.get_shader_parameter(key))
	lib.meshes.choir_settle=preload("choir_stall.gd").new().settle()
	lib.candle_sockets={}
	for name_id in ["support","arcade","vault","aisles","shrine","table","organ","candelabrum","chandelier","votive"]:
		var tool:=Cut.new()
		lib.meshes["choir_"+name_id]=tool.call(name_id)
		if not tool.sockets.is_empty():lib.candle_sockets[name_id]=tool.sockets

func _place(key:String,pos:Vector3,frame:=Basis.IDENTITY,size:=Vector3.ONE)->void:
	detail.part("choir_"+key,pos,size,cloth,"stall" if key=="settle" else "choir",frame)
	if not detail.palette.candle_sockets.has(key):return
	for cup:Vector4 in detail.palette.candle_sockets[key]:
		var centre:=pos+frame*(Vector3(cup.x,cup.y,cup.z)*size)
		candles.add(centre,(.04 if key=="votive" else .035)*size.x,absf(cup.w)*size.y,cup.w>0.)

func _block(pos:Vector3,size:Vector3,material:int=1,frame:=Basis.IDENTITY)->void:
	detail.part("box",pos,size,cloth,"choir",frame,material)

func _window(pos:Vector3,face:Basis,w:float,h:=0.)->void:
	var scale:=Vector3(w/3.45,h/9.8,1.) if h>0. else Vector3(w/11.5,w/11.5,1.)
	detail.part("minster_pair_0" if h>0. else "minster_rose_0",pos,scale,Color.WHITE,"inner_glass",face)

func _lamp(pos:Vector3,dye:Color,energy:float,radius:float,size:=.26)->void:
	var lamp:=OmniLight3D.new()
	lamp.position=pos
	lamp.light_color=dye
	lamp.light_energy=energy
	lamp.light_size=size
	lamp.light_specular=.126 if dye==DAY else .477
	lamp.light_volumetric_fog_energy=.083
	lamp.omni_range=radius
	lamp.omni_attenuation=1.67
	lamp.light_cull_mask=LAYER
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=45.
	lamp.distance_fade_length=12.
	add_child(lamp)

func _structure()->void:
	_block(Y*1.808,Vector3(13.24,.224,38.),8)
	_block(Vector3(0,1.902,-18.994),Vector3(5.39,.048,.273),1)
	for side:float in BOTH:
		_block(Vector3(0,1.923,-18.994+side*.103),Vector3(5.381,.012,.022),3)
	_block(Vector3(0,1.805,19.79),Vector3(13.24,.23,1.58),12)
	var base:=-17.43
	_place("aisles",Y*3.42,Basis.IDENTITY,Vector3(1.,.3,1.))
	for j in 6:
		var z:=base+(j+.5)*6.3
		_place("vault",Z*z)
		if j%2==0:
			_place("chandelier",Y*8.48+Z*z)
			_lamp(Y*8.807+Z*z,AMBER,17.,10.8,.883)
		for s:float in BOTH:
			var frame:=Basis(Z*s,Y,-X*s)
			_place("arcade",X*s*6.48+Y*7.872+Z*z,frame,Vector3(1.,.951,1.))
			_window(X*s*6.772+Y*13.46+Z*z,frame,4.47,9.74)
			_block(X*s*6.553+Y*13.207+Z*z,Vector3(.543,.31,6.3))
			for k in 7:
				var p:=Vector3(s*6.39,12.754,z+(k-3)*.83)
				_block(p,Vector3(.46,.168,.47))
			if j%2==1:_lamp(X*s*3.216+Y*16.27+Z*z,DAY,21.,13.6,1.68)
			if j in [1,2,3]:
				_lamp(Vector3(s*4.634,5.649,z),DAY,6.78,7.74,1.175)
	for s:float in BOTH:
		var frame:=Basis(Z*s,Y,-X*s)
		for j in 7:
			var z:=base+j*6.3
			var foot:=Vector3(s*6.48,FLOOR,z)
			_place("support",foot,Basis.IDENTITY,Vector3(1.,.849,1.))
			exterior.solid(foot+Y*3.,Vector3(1.517,6.,1.517))
			exterior.footprint(foot,2.38,2.38,.79,.87,0.,Vector2.ONE*1.62)
			_block(Vector3(s*6.32,14.812,z),Vector3(.82,.224,.951))
			for k in range(-1,2):
				var p:=Vector3(s*(6.05+.123*absi(k)),7.92,z+.24*k)
				detail.part("turned",p+Y*3.597,Vector3(.218,7.39,.218),cloth,"choir")
				for h:float in [.118,4.72,5.17,6.94]:
					detail.part("turned",p+Y*h,Vector3(.297,.145,.297),cloth,"choir",Basis.IDENTITY,3)
		# Narrow western vestibule and two side aisles meet the cross.
		_block(Vector3(s*8.21,1.799,-13.79),Vector3(3.18,.242,8.42),12)
		_block(Vector3(s*9.84,1.797,5.47),Vector3(6.44,.246,30.18),12)
		_block(Vector3(s*16.323,1.8,5.93),Vector3(6.526,.24,11.55),12)
		for z:float in [-6.78,-1.79,13.997,18.384]:
			_window(Vector3(s*12.535,2.75,z),frame,3.26,7.692)
		for k in 4:
			_window(Vector3(s*19.602,2.72,5.93+2.82*(k-1.5)),frame,2.26,7.86)
		for z:float in [-4.77,6.08,15.33]:
			_lamp(X*s*10.533+Y*6.4+Z*z,DAY,12.,8.48,1.06)
		_lamp(X*s*16.329+Y*5.121+Z*5.94,DAY,18.,8.4,.88)
		# Timber dado shields the lower wall from passing coats.
		for z:float in [-5.01,16.12]:
			for y:float in [2.117,2.431,2.54]:
				_block(Vector3(s*12.431,y,z),Vector3(.248,.186,8.79),5)
		_block(Vector3(s*19.543,2.394,5.93),Vector3(.213,.948,11.26),5)
		for z:float in [.186,11.677]:
			_block(Vector3(s*16.43,2.351,z),Vector3(6.54,.862,.215),5)
		# Inside face of jambs and a high transom over the actual doors.
		_block(Vector3(s*2.847,4.26,-18.368),Vector3(.297,4.68,1.02),9)
		_block(Vector3(s*2.985,4.36,-17.683),Vector3(.476,4.89,.321),1)
		for k in 3:
			var mould:=Vector3(s*(2.83+.196*k),FLOOR,-17.59+.089*k)
			detail.part("turned",mould+Y*2.46,Vector3(.223,4.92,.223),cloth,"choir")
			for band:float in [.143,.313,.45,4.44,4.606,4.784]:
				detail.part("turned",mould+Y*band,Vector3(.325,.125,.325),cloth,"choir",Basis.IDENTITY,3 if band==.45 else 1)
		_window(Vector3(s*4.712,3.02,-17.816),Basis.IDENTITY,2.541,8.513)
	_block(Vector3(0,6.821,-17.681),Vector3(6.7,.448,.51),1)
	for j in 3:
		_block(Vector3(0,6.699+j*.167,-17.415),Vector3(6.77+j*.15,.085,.159+j*.048),1)
	for j in 21:
		_block(Vector3(.304*(j-10),6.957,-17.298),Vector3(.168,.177,.158),1)
	_window(Vector3(0,17.52,-17.81),Basis.IDENTITY,10.22)
	_window(Vector3(0,17.518,20.481),FRONT,10.492)
	_lamp(Vector3(0,17.09,16.461),DAY,21.,12.5,1.788)
	_lamp(Vector3(0,15.91,-14.6),DAY,19.,11.3,1.288)
	_block(Vector3(0,13.83,20.507),Vector3(13.63,24.,.044),1)
	_block(Vector3(0,16.74,-17.84),Vector3(13.66,20.22,.036),1)
	for s:float in BOTH:
		_block(Vector3(s*10.941,6.6,-8.863),Vector3(3.344,9.46,.098))
		_block(Vector3(s*9.299,6.6,-9.354),Vector3(.091,9.46,1.035))
		exterior.solid(Vector3(s*10.941,5.23,-9.406),Vector3(3.36,6.94,1.176))
		_block(Vector3(s*9.773,6.6,-13.741),Vector3(.043,9.46,8.261))
		_block(Vector3(s*9.837,6.72,20.5),Vector3(6.42,9.54,.05))
		_block(Vector3(s*19.637,6.614,5.93),Vector3(.054,9.48,11.63))
		for z:float in [-4.723,15.994]:
			_block(Vector3(s*12.566,6.64,z),Vector3(.046,9.43,9.14))
			exterior.solid(Vector3(s*12.793,5.64,z),Vector3(.56,7.43,9.14))
		for z:float in [.19,11.668]:
			_block(Vector3(s*16.31,6.64,z),Vector3(6.679,9.43,.043))
			_window(Vector3(s*16.31,2.85,z+.041*signf(5.-z)),Basis.IDENTITY if z<1. else FRONT,3.426,7.62)
		_block(Vector3(s*9.886,11.326,5.47),Vector3(6.81,.05,30.4))
		_block(Vector3(s*16.417,11.326,5.93),Vector3(6.456,.05,11.63))
		# Half-piers against the returns and a single free pier between
		# the two entrances to the side chapel.
		for j in Cut.RETURNS.size():
			var xs:=[9.68] if j==0 else ([9.68,12.5] if j==1 else [12.5])
			if j in [3,4,5]:xs.append(19.61)
			for x:float in xs:
				var p:=Vector3(s*x,FLOOR,Cut.RETURNS[j])
				_place("support",p,Basis.IDENTITY,Vector3(.62,.859,.62))
				exterior.solid(p+Y*2.97,Vector3(.81,5.94,.81))
				exterior.footprint(p,1.54,1.54,.76,.58,0.,Vector2.ONE*.94)
		_window(Vector3(s*10.177,2.871,20.428),FRONT,3.615,7.694)
		_window(Vector3(s*10.942,2.871,-8.803),Basis.IDENTITY,3.091,7.694)
		_block(Vector3(s*4.833,4.379,-17.84),Vector3(4.24,4.84,.04))
		_lamp(Vector3(s*3.19,4.71,-11.78),DAY,3.62,8.41,.897)
		_lamp(Vector3(s*2.14,4.31,-6.44),AMBER,1.88,6.72,.49)
		_lamp(Vector3(s*3.19,5.39,1.26),DAY,5.44,8.7,.886)

func _furnish(city:int)->void:
	for s:float in BOTH:
		for j in 13:
			if j==7:continue # passage through to the side aisles
			var foot:=Vector3(s*3.49,FLOOR,-12.25+1.52*j)
			_place("settle",foot)
			exterior.solid(foot+Y*.53,Vector3(3.731,1.06,.667))
			exterior.footprint(foot,4.07,1.077,.62,.23,0.,Vector2(3.57,.62))
			for dx:float in [-1.78,0.,1.78]:
				exterior.footprint(foot+X*dx,.41,.866,.82,.25,0.,Vector2(.164,.68))
		# Pipe chests on oak brackets at the entrance to the choir.
		var orient:=Basis(Z*s,Y,-X*s)
		for z:float in [-3.862,15.631]:
			var stand:=Vector3(s*11.85,FLOOR,z)
			_place("votive",stand,orient)
			exterior.solid(stand+Y*.61,Vector3(.74,1.22,1.617))
			exterior.footprint(stand,1.24,2.18,.786,.067,0.,Vector2(.663,1.582))
			_lamp(stand+Y*1.773-X*s*.424,AMBER,.78,3.19,.274)
		_place("organ",Vector3(6.02*s,5.06,10.989),orient)
		_block(Vector3(6.115*s,4.923,10.989),Vector3(1.614,.334,4.387),9)
		for z:float in [9.321,10.989,12.657]:
			_block(Vector3(6.112*s,3.41,z),Vector3(.634,3.024,.416),5)
			_block(Vector3(5.871*s,4.39,z),Vector3(.244,1.17,.291),9,Basis(Z,.67*s))
		exterior.solid(Vector3(6.1*s,3.421,10.989),Vector3(.784,3.028,4.06))
		# Small side altars, each visible from the central crossing.
		var side:=Vector3(s*17.974,FLOOR,5.93)
		_place("table",side,orient,Vector3(.789,.824,.763))
		exterior.solid(side+Y*.557,Vector3(1.26,1.114,3.861))
		for t:float in BOTH:
			_stand(side+Z*t*2.283-X*s*.338)
		_lamp(side+Y*2.54-X*s*1.32,AMBER,6.2,5.6)
		for z:float in [-15.46,-6.19,3.272,12.741,17.391]:
			var x:=8.492 if z< -10. else 11.416
			_stand(Vector3(s*x,FLOOR,z))
		for z:float in [-16.22,8.137,11.897,14.32]:
			_stand(Vector3(s*(3.688 if z<0. else 3.293),FLOOR,z))
		_lamp(Vector3(s*3.39,5.01,-16.49),AMBER,3.73,6.38,.887)
		_lamp(Vector3(s*4.564,7.48,10.8),AMBER,8.73,6.42)
		_lamp(Vector3(s*3.254,5.71,15.44),AMBER,10.,7.43)
	# The visible chancel steps rise over a single inclined walking plane.
	for i in 5:
		var top:=FLOOR+.144*(i+1)
		var z:=12.64+i*.381
		_block(Vector3(0,top-.081,z),Vector3(5.72,.162,.392))
		_block(Vector3(0,top-.021,z-.213),Vector3(5.724,.049,.069),3)
	var incline:=Basis(X,-atan2(.72,1.905))
	exterior.solid_basis(Vector3(0,FLOOR+.36,13.407)-incline.y*.131,
		Vector3(5.72,.262,2.039),incline)
	_block(Vector3(0,2.269,17.423),Vector3(5.72,.742,6.121),1)
	exterior.solid(Vector3(0,2.269,17.423),Vector3(5.72,.742,6.121))
	for s:float in BOTH:
		_block(Vector3(s*2.883,2.332,17.433),Vector3(.124,.727,6.14),3)
		_block(Vector3(s*2.946,2.205,13.46),Vector3(.167,.684,2.039),1,incline)
	var altar:=Vector3(0,2.64,16.084)
	_place("table",altar,FRONT)
	exterior.solid(altar+Y*.637,Vector3(4.85,1.274,1.537))
	for j in range(-3,4):
		var scale:=1.246-.132*absi(j)+.055*sin(j*j+city)
		var p:=Vector3(1.443*j,1.92,19.387-.134*j*j)
		_place("shrine",p,FRONT,Vector3(1.,scale,1.))
		exterior.solid(p+Y*2.878,Vector3(1.453,5.83,1.16))
	_lamp(Vector3(0,6.849,16.131),Color("ffce90"),10.8,7.83,.691)

func _stand(p:Vector3)->void:
	_place("candelabrum",p)
	exterior.solid(p+Y*.986,Vector3(.549,1.972,.549))
	exterior.footprint(p,.952,.952,.778,1.,0.,Vector2.ONE*.625)
