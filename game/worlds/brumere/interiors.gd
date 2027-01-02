extends RefCounted
## Door-local fit-out. The shell and exterior are cut in streets.gd.
## One shared interior mesh per shop/house. Keep local light off the street.
const Batch:=preload("batch.gd")
const Burner:=preload("burner_light.gd")
const Joiner:=preload("room_joinery.gd")
const ROOM_LAYER:=1<<14

static func furnish(b:Batch,door:Vector3,frame:Basis,width:float,depth:float,height:float,seed:int,shop:bool)->void:
	var key:="instrument_room" if shop else "drawing_room"
	if not b.palette.has(key):
		b.palette[key]=Joiner.new().build(shop,width,depth,height)
	var design:Dictionary=b.palette[key]
	var reflected:=bool((seed>>7)&1)
	var pose:=frame*Basis(Vector3(-1. if reflected else 1.,0,0),Vector3.UP,Vector3.BACK)
	var room:=MeshInstance3D.new()
	room.name="InstrumentRoom" if shop else "DrawingRoom"
	room.mesh=design.mesh
	room.material_override=_material(b)
	room.layers=ROOM_LAYER
	room.transform=Transform3D(pose,door+b.shift)
	room.set_instance_shader_parameter("dye",float((seed>>11)&255)/255.)
	room.visibility_range_end=39.
	room.visibility_range_end_margin=3.
	b.root.add_child(room)
	var shadow:Batch=b.detail(door-pose.z*4.,21.)
	for seat in design.seats:
		var size:Vector3=seat.size
		var p:Vector3=door+pose*seat.p
		var facing:Basis=pose*seat.basis
		# Keep a proper rotation on physics bodies in mirrored rooms.
		if reflected:facing.x=-facing.x
		b.solid_basis(p+Vector3.UP*size.y*.5,size,facing)
		var yaw:=atan2(facing.z.x,facing.z.z)
		shadow.footprint(p+Vector3.UP*.008,size.x+.405,size.z+.397,.78,seat.roundness,yaw,Vector2(size.x,size.z)*.954)
		if not shop and seat.roundness>0.:
			# A chair straddles the rug binding. Only the receiver at the
			# correct depth takes either shadow, including the four feet.
			shadow.footprint(p+Vector3.UP*.019,size.x+.58,size.z+.58,.69,.39,yaw,Vector2(size.x,size.z)*.787)
			if seat.roundness<1.:
				for s:float in [-1.,1.]:
					for t:float in [-1.,1.]:
						var leg:=p+facing*(Joiner.FOOT*Vector3(s,0.,t))
						for level:float in [.008,.019]:
							shadow.footprint(leg+Vector3.UP*level,.299,.342,.88,.78,yaw,Vector2(.119,.153))
							var toe:=leg+facing.z*t*.042+Vector3.UP*level
							shadow.footprint(toe,.166,.126,.91,.91,yaw,Vector2(.094,.049))
	for lamp in design.lights:
		var p:Vector3=door+pose*lamp.p
		var light:=Burner.new(p,lamp.energy,lamp.coal)
		light.light_cull_mask=ROOM_LAYER
		light.light_color=lamp.tint
		light.light_size=.094
		# A broad cloudy sky has no point-shaped reflection on the sash.
		light.light_specular=.0 if lamp.tint.b>lamp.tint.r else .44
		light.light_volumetric_fog_energy=.08
		light.omni_range=lamp.reach
		light.omni_attenuation=1.43
		light.distance_fade_enabled=true
		light.distance_fade_begin=14.
		light.distance_fade_length=6.
		light.position=p+b.shift
		b.root.add_child(light)
	if not shop:
		var candles:=preload("candle.gd").new()
		for socket:Vector3 in design.candles:
			candles.add(door+b.shift+pose*socket,.028,.172)
			var base:=door+pose*(socket-Vector3.UP*.23)
			shadow.footprint(base,.294,.294,.87,1.,0.,Vector2.ONE*.161)
		candles.install(b.root,b.palette,ROOM_LAYER,39.)
		var p:Vector3=door+pose*design.fire
		b.detail(p,22.).part("pipe",p,Vector3(.743,.024,.693),Color.WHITE,Burner.grate(b.palette),Basis(Quaternion(Vector3.UP,-pose.x)))

static func _material(b:Batch)->ShaderMaterial:
	if not b.palette.has("room_finish"):
		var mat:=ShaderMaterial.new()
		mat.shader=preload("room_finish.gdshader")
		for k in ["wood","wood_n","wood_r","deposits","grit","scraped","scratches","linen_n","leather_n"]:
			mat.set_shader_parameter(k,b.palette.surface.get_shader_parameter(k))
		mat.set_shader_parameter("parquet",preload("res://assets/surfaces/herringbone_parquet_diff_1k.jpg"))
		mat.set_shader_parameter("parquet_n",preload("res://assets/surfaces/herringbone_parquet_nor_gl_1k.jpg"))
		mat.set_shader_parameter("marble",preload("res://assets/surfaces/marble_01_diff_1k.jpg"))
		mat.set_shader_parameter("bindings",preload("prints/stock_bindings.png"))
		mat.set_shader_parameter("clock",preload("prints/br_clock.png"))
		mat.set_shader_parameter("prints",preload("prints/room_quarters.png"))
		b.palette.room_finish=mat
	return b.palette.room_finish
