extends RefCounted
## All dimensions in metres. The socket, wax and fire share the same
## origin even on a non-uniformly scaled altar or a mirrored drawing room.
const Forge:=preload("res://scripts/relay_forge.gd")
const Mason:=preload("street_elevations.gd")
const Burner:=preload("burner_light.gd")
const Y:=Vector3.UP
var _bodies:Array[Transform3D]=[]
var _fires:Array[Transform3D]=[]
var _wax_data:Array[Color]=[]
var _fire_data:Array[Color]=[]
var _pools:Array[Vector4]=[]
var _angles:Array[float]=[]

func add(base:Vector3,r:float,h:float,lit:=true)->void:
	var phase:=Burner.phase_for(base)
	var scale_w:=r/.04
	var angle:=Basis(Y,phase*3.81)
	_bodies.append(Transform3D(angle.scaled(Vector3(scale_w,h/.16,scale_w)),base))
	var data:=Color(phase,scale_w,h,float(lit))
	_wax_data.append(data)
	if not lit:return
	var tip:=base+Y*h
	_fires.append(Transform3D(angle,tip))
	_fire_data.append(data)
	# Only a few lights are needed for a bank of wicks. Accumulate the
	# centre of radiance, not one light node per flame.
	tip+=Y*.066
	for i in _pools.size():
		var group:=_pools[i]
		var centre:=Vector3(group.x,group.y,group.z)
		if centre.distance_squared_to(tip)>.95:continue
		centre=centre.lerp(tip,1./(group.w+1.))
		_pools[i]=Vector4(centre.x,centre.y,centre.z,group.w+1.)
		return
	_pools.append(Vector4(tip.x,tip.y,tip.z,1.))
	_angles.append(phase)

func install(root:Node3D,palette:Dictionary,layer:int,reach:float)->void:
	if _bodies.is_empty():return
	if not palette.has("beeswax"):
		palette.beeswax=_body()
		palette.beeswax.surface_get_material(0).set_shader_parameter("deposits",palette.surface.get_shader_parameter("deposits"))
		palette.wicks=_plume()
	_batch(root,palette.beeswax,layer,reach,_bodies,_wax_data,"Beeswax")
	if _fires.is_empty():return
	_batch(root,palette.wicks,layer,reach,_fires,_fire_data,"Flames")
	for i in _pools.size():
		var pool:=_pools[i]
		var p:=Vector3(pool.x,pool.y,pool.z)
		if p.y>7.:continue # Hanging fixtures have their own broad pool.
		var lamp:=Burner.new(p,.167*pow(pool.w,.52))
		lamp._phase=_angles[i]
		lamp.position=p+Y*(.09+.045*sqrt(pool.w))
		lamp.light_color=Color("ffac55")
		lamp.light_size=.052*sqrt(pool.w)
		lamp.light_specular=.065
		lamp.light_volumetric_fog_energy=.038
		lamp.light_cull_mask=layer
		lamp.omni_range=1.33+.37*sqrt(pool.w)
		lamp.omni_attenuation=.81
		lamp.distance_fade_enabled=true
		lamp.distance_fade_begin=8.
		lamp.distance_fade_length=5.
		root.add_child(lamp)

static func _batch(parent:Node3D,mesh:ArrayMesh,layer:int,reach:float,poses:Array[Transform3D],data:Array[Color],label:String)->void:
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.layers=layer
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=mesh
	mm.instance_count=poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		mm.set_instance_custom_data(i,data[i])
	node.multimesh=mm
	node.visibility_range_end=reach
	node.visibility_range_end_margin=1.
	node.extra_cull_margin=.12
	parent.add_child(node)

static func _body()->ArrayMesh:
	var g:=Forge.new()
	# Cup sinks into the wick, with a rolled and scalloped rim.
	g.pivot=Vector2.ZERO
	g.turned(Vector3.ZERO,[Vector2(.039,-.002),Vector2(.041,.003),Vector2(.04,.009),
		Vector2(.0396,.12),Vector2(.0403,.155),Vector2(.0402,.161),Vector2(.039,.164),
		Vector2(.037,.165),Vector2(.034,.164),Vector2(.033,.161),Vector2(.031,.157),
		Vector2(.026,.155),Vector2(.001,.155)],24)
	for i in g._pos.size():
		var v:=g._pos[i]
		var a:=atan2(v.z,v.x)
		var ripple:=sin(a*3.+.21)+.7*cos(a*7.+.72)+.59*sin(a*11.)
		v.y+=.0023*ripple*smoothstep(.141,.16,v.y)*smoothstep(.026,.036,Vector2(v.x,v.z).length())
		v+=Vector3(v.x,0,v.z)*.009*ripple
		g._pos[i]=v
	# Accumulated runs have a thin neck and a rounded drop at the foot.
	g.pivot=Vector2(1.,0.)
	for i in 8:
		var n:=Vector3.RIGHT.rotated(Y,i*2.4)
		var r:=.0028+.0022*(.5+.5*sin(i*27.19))
		var length:=.032+.092*pow(.5+.5*cos(i*5.16+.47),1.35)
		var tip:=n*.0397+Y*(.158-length)
		g.pivot=Vector2(1.,float(i+1))
		g.turned(tip,[Vector2(r*.17,-r),Vector2(.78*r,-.72*r),Vector2(1.06*r,-.21*r),
			Vector2(1.14*r,.38*r),Vector2(.83*r,r*1.67),Vector2(.84*r,length*.52),
			Vector2(1.13*r,length*.83),Vector2(1.59*r,length),Vector2(.51*r,length+.003)],10)
		if i%3==0:g.ball(n*.041+Y*.002,Vector3(.011,.006,.009),9,4)
	g.pivot=Vector2(2.,0.)
	var a:=Y*.154
	var b:=Vector3(.0014,.17,0.)
	var c:=Vector3(.0076,.178,.001)
	g.rod(a,b,.0025,.0022,8)
	g.rod(b,c,.0023,.0017,8)
	g.pivot=Vector2(3.,0.)
	g.ball(c,Vector3.ONE*.00195,7,4)
	var mesh:=Mason._seal(g)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("beeswax.gdshader")
	mesh.surface_set_material(0,mat)
	return mesh

static func _plume()->ArrayMesh:
	var g:=Forge.new()
	g.pivot=Vector2.ZERO
	g.turned(Vector3.ZERO,[Vector2(.001,.002),Vector2(.006,.005),Vector2(.01,.012),
		Vector2(.0118,.019),Vector2(.0119,.026),Vector2(.0107,.034),Vector2(.0082,.043),
		Vector2(.0056,.052),Vector2(.0034,.061),Vector2(.0016,.071),Vector2(.0001,.082)],12)
	g.pivot=Vector2(1.,0.)
	g.ball(Y*.033,Vector3(.102,.123,.102),12,8)
	var mesh:=Mason._seal(g)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("wick_flame.gdshader")
	mesh.surface_set_material(0,mat)
	return mesh
