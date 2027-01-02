extends Node3D
## Jinglan and Brumere share a 24 m contact region and 48 m rain volume.
## A height ring per resolution is updated in strips over physics frames.
## The inner ring drives both roof rejection and near contacts.
const WIDTH:=24
const RADIUS:=WIDTH/2
const Optics=preload("rain_optics.gd")
const CONTACTS:=20*20*3
const OUTER:=16
const PITCH:=3
var _optics:Optics
var _outer:=Image.create(OUTER,OUTER,false,Image.FORMAT_RF)
var _coarse:ImageTexture
var _cursor:=0
var _outer_active:=false
const UNKNOWN:=-4096.
var _map:Node3D
var _sky:Node
var _brumere:=false
var _budget:=0
var _centre:=Vector2i.MAX
var _tiles:=Image.create(WIDTH,WIDTH,false,Image.FORMAT_RF)
var _heights:ImageTexture
var _query:=PhysicsRayQueryParameters3D.new()
var _walker:=RID()
var _next:=0
var _points:=PackedVector2Array()
var _drops:=MultiMeshInstance3D.new()
var _mat:=ShaderMaterial.new()
var _travel:=Vector2.ZERO
var _active:=false
var _square_bound:=false
var _probe_in:=0.
var roof:=0.

func configure(host:Node,brumere:bool)->void:
	_sky=host
	_map=host.get_parent()
	_brumere=brumere
	name="Precipitation"
	var quality:int=host.quality if brumere else (2 if host.photo else 1)
	_budget=[3800,7600,12600][quality]
	var particles:=MultiMesh.new()
	particles.transform_format=MultiMesh.TRANSFORM_3D
	particles.mesh=QuadMesh.new()
	particles.instance_count=CONTACTS+_budget+Optics.SPRAY_COUNT
	particles.custom_aabb=AABB(Vector3(-25.,-14.,-25.),Vector3(50.,28.,50.))
	_drops.multimesh=particles
	_drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_drops.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	_drops.ignore_occlusion_culling=true
	_drops.visible=false
	_mat.shader=preload("res://shaders/precipitation.gdshader")
	_optics=Optics.new(_map,_mat)
	_tiles.fill(Color(UNKNOWN,0.,0.))
	_outer.fill(Color(UNKNOWN,0.,0.))
	_coarse=ImageTexture.create_from_image(_outer)
	_mat.set_shader_parameter("outer_cover",_coarse)
	_heights=ImageTexture.create_from_image(_tiles)
	_mat.set_shader_parameter("elevation",_heights)
	_mat.set_shader_parameter("budget",float(_budget))
	_mat.set_shader_parameter(&"rain_region",1. if brumere else 0.)
	_drops.material_override=_mat
	add_child(_drops)
	_bind_paving.call_deferred()
	_query.collision_mask=1
	# Scan from the lens outward when a map loads or the player warps.
	for r in range(RADIUS+1):
		for y in range(-r,mini(r+1,RADIUS)):
			for x in range(-r,mini(r+1,RADIUS)):
				if maxi(absi(x),absi(y))==r:_points.append(Vector2(x,y))

func _bind_paving()->void:
	if not is_inside_tree():return
	_map.ground.surface.set_shader_parameter(&"rain_roofs",_heights)
	if _brumere:
		_map.district.palette.surface.set_shader_parameter(&"rain_roofs",_heights)
		_map.district.palette.flags.set_shader_parameter(&"rain_roofs",_heights)
		_map.district.palette.ballast.set_shader_parameter(&"rain_roofs",_heights)
	elif _sky.photo:
		_map.district.settlements._street._finish.set_shader_parameter(&"rain_roofs",_heights)

func _cast(space:PhysicsDirectSpaceState3D,cell:Vector2i,origin:Vector2,altitude:float,far:=false)->void:
	var p:=(Vector2(cell)+Vector2(.5,.5))*(PITCH if far else 1)
	var local:=p-origin
	_query.from=Vector3(local.x,altitude+88.,local.y)
	_query.to=Vector3(local.x,maxf(-1.,altitude-24.),local.y)
	var hit:=space.intersect_ray(_query)
	var h:=0.
	if hit and not hit.collider.is_in_group(&"brumere_wading_limit"):
		h=maxf(0.,hit.position.y)
	if _brumere:h=maxf(h,_sky.canopy_height(p))
	else:h=_sky.catchment_height(p,h)
	var buffer:=_outer if far else _tiles
	var span:=OUTER if far else WIDTH
	buffer.set_pixel(posmod(cell.x,span),posmod(cell.y,span),Color(h,0.,0.))

# The 48 m middle distance ring covers three times the area outside the
# near field. One probe per 3 m cell is sufficient for bundles of fine rain.
func _horizon(space:PhysicsDirectSpaceState3D,cell:Vector2i,origin:Vector2,y:float,warp:bool)->void:
	var c:=Vector2i((Vector2(cell)/PITCH).floor())
	if warp:
		_outer.fill(Color(UNKNOWN,0.,0.))
		_cursor=0
	else:
		var d:=c-Vector2i((Vector2(_centre)/PITCH).floor())
		if d!=Vector2i.ZERO:
			for i in range(-8,8):
				for k in absi(d.x):_cast(space,c+Vector2i(7-k if d.x>0 else k-8,i),origin,y,true)
				for k in absi(d.y):_cast(space,c+Vector2i(i,7-k if d.y>0 else k-8),origin,y,true)
	for i in (16 if warp else 5):
		var q:=Vector2i(_cursor%OUTER,floori(float(_cursor)/OUTER))-Vector2i(8,8)
		_cast(space,c+q,origin,y,true)
		_cursor=(_cursor+1)%(OUTER*OUTER)
	_coarse.update(_outer)

func _physics_process(dt:float)->void:
	# The gust and the delayed rumble still need shelter after a shower.
	_probe_in-=dt
	if not _active and _probe_in>0.:return
	var lens:=get_viewport().get_camera_3d()
	if not lens:return
	var eye:=lens.global_position
	var origin:Vector2=_map.offset
	# The terminal material is made later, when the first station streams
	# in. Bind from the running rain field even in a still-camera review.
	if _brumere and not _square_bound and _map.district.palette.has("meridian"):
		_map.district.palette.meridian.set_shader_parameter(&"rain_roofs",_heights)
		_map.district.palette.meridian.set_shader_parameter(&"origin",origin)
		_square_bound=true
	var cell:=Vector2i((Vector2(eye.x,eye.z)+origin).floor())
	var space:=lens.get_world_3d().direct_space_state
	if is_instance_valid(_map.walker) and _walker!=_map.walker.get_rid():
		_walker=_map.walker.get_rid()
		_query.exclude=[_walker]
	if not _active:
		_probe_in=.24
		_cast(space,cell,origin,eye.y)
		roof=float(_tiles.get_pixel(posmod(cell.x,WIDTH),posmod(cell.y,WIDTH)).r>eye.y+.12)
		return
	var warp:=_centre==Vector2i.MAX or (_centre-cell).length_squared()>16
	if warp:
		_tiles.fill(Color(UNKNOWN,0.,0.))
		_next=0
	elif cell!=_centre:
		# The texture is a ring in survey coordinates. A one-cell move
		# only invalidates the entering edge, even on a 512 m rebase.
		var d:=cell-_centre
		for i in range(-RADIUS,RADIUS):
			for x in absi(d.x):
				_cast(space,cell+Vector2i(RADIUS-1-x if d.x>0 else x-RADIUS,i),origin,eye.y)
			for y in absi(d.y):
				_cast(space,cell+Vector2i(i,RADIUS-1-y if d.y>0 else y-RADIUS),origin,eye.y)
	# A walk during snow or very light rain can leave the outer ring at
	# an unrelated location. Refill before the fine mist becomes visible.
	var distant:bool=_sky.weather_cycle.front.x>.08
	if distant:_horizon(space,cell,origin,eye.y,warp or not _outer_active)
	_outer_active=distant
	_centre=cell
	for i in (52 if warp else 12):
		_cast(space,cell+Vector2i(_points[_next]),origin,eye.y)
		_next=(_next+1)%_points.size()
	_heights.update(_tiles)
	var h:=_tiles.get_pixel(posmod(cell.x,WIDTH),posmod(cell.y,WIDTH)).r
	roof=float(h>eye.y+.12)

func update(dt:float,front:Vector4,wind:Vector4)->void:
	var lens:=get_viewport().get_camera_3d()
	var rate:=maxf(front.x,wind.z)
	_optics.update(dt,lens,_mat,Vector2(wind.x,wind.y)*.25,front.x>.001 and not _map.overhead)
	# Keep the local roof map scrolling while puddles drain, even when
	# no drops are drawn. Otherwise the road under a bridge floods on stop.
	var drying:bool=_sky.weather_cycle.forecast.runoff.w>.006 or front.y>.04
	if not lens or (rate<.001 and not drying) or lens.global_position.y<0. or _map.overhead:
		_drops.visible=false
		_centre=Vector2i.MAX
		_active=false
		if lens and lens.global_position.y<0.:roof=1.
		return
	_active=true
	_drops.visible=rate>=.001 and _centre!=Vector2i.MAX
	if rate<.001:return
	_drops.global_position=lens.global_position
	var origin:Vector2=_map.offset
	var density:=rate*(1.5-.5*rate)
	var count:=7900 if wind.z>0. else _budget
	var spray:=_optics.spray(_mat,front.x if _budget>=7600 else 0.,_budget>7600)
	_drops.multimesh.visible_instance_count=spray+CONTACTS+ceili(mini(count,_budget)*minf(1.,density/.952))
	if wind.z>0.:
		_travel=(_travel+Vector2(wind.x,wind.y)*dt*.61).posmod(24.)
		_mat.set_shader_parameter("snow_drift",_travel)
	_mat.set_shader_parameter("phase_origin",origin.posmod(192.))
	if not _brumere and _sky.photo:
		var eye:=Vector2(lens.global_position.x,lens.global_position.z)
		_mat.set_shader_parameter(&"jing_avenue",_sky.avenue_profile(eye,origin))
	var night:bool=not _brumere and _sky.period==2
	var tint:=Vector3(.33,.42,.51) if _brumere else (Vector3(.15,.22,.34) if night else Vector3(.56,.66,.71))
	_mat.set_shader_parameter("scatter",tint)
