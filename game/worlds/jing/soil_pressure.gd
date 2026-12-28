extends RefCounted
## Short-lived footfalls in atlas metres. The 16 KiB lookup stores the four
## most recent sole candidates per cell. It is rebuilt on a footfall, never
## per terrain tile. Only the simulation clock changes while standing still.
const LIMIT := 64
const WIDTH := 64
const CELL := .3125
const LIFE := 36.
const STRIDE := .5/.62 # two contacts per PlayerTP gait cycle
var _materials: Array[ShaderMaterial] = []
var _lookup := Image.create(WIDTH,WIDTH,false,Image.FORMAT_RGBA8)
var _index: ImageTexture
var poses := PackedVector4Array()
var times := PackedVector4Array()
var now := 0.
var count := 0
var next := 0
var corner := Vector2.ZERO
var _last := Vector2.INF
var _travel := 0.
var _side := 1.
var _stance := Vector2.INF
var _planted: Array[int] = []
var _fall_speed := 0.
var _last_waves := Vector2i(-1,-1)

func setup(surface: ShaderMaterial, cover, litter) -> void:
	poses.resize(LIMIT)
	times.resize(LIMIT)
	_index = ImageTexture.create_from_image(_lookup)
	_materials.append(surface)
	for mesh: Mesh in [cover.tuft,cover.silhouette,litter.twigs,litter.gravel]:
		_materials.append(mesh.surface_get_material(0))
	for mat in _materials: mat.set_shader_parameter("print_cells",_index)
	clear()

func _sync() -> void:
	# The terrain already knows atlas positions. Grass and debris are
	# instanced in local metres and need the origin shift on the GPU.
	var frame := Vector4(corner.x,corner.y,now,1./LIFE if count else 0.)
	for mat in _materials: mat.set_shader_parameter("print_frame",frame)
	# Only the terrain sees ripples. Use at most the last four contacts
	# and remove the entire wave pass once their fronts have dissipated.
	var waves := 0
	for j in mini(4,count):
		var stamp := times[posmod(next-1-j,LIMIT)]
		if now-maxf(stamp.x,stamp.w)<1.1: waves = j+1
	var active := Vector2i(next,waves)
	if active!=_last_waves:
		_last_waves = active
		_materials[0].set_shader_parameter("print_waves",active)

func rebase(offset: Vector2) -> void:
	for mat in _materials: mat.set_shader_parameter("print_origin",offset)

func _release() -> void:
	if _planted.is_empty(): return
	for i in _planted:
		times[i].w = now
	_planted.clear()
	for mat in _materials: mat.set_shader_parameter("print_age",times)
	_sync()

func lift() -> void:
	_release()
	_last = Vector2.INF
	_travel = 0.
	_fall_speed = 0.

func clear() -> void:
	_planted.clear()
	lift()
	count = 0
	next = 0
	now = 0.
	_side = 1.
	_lookup.fill(Color(0.,0.,0.,0.))
	_index.update(_lookup)
	_sync()

func _publish(p: Vector2) -> void:
	corner = ((p/CELL).floor()-Vector2.ONE*(WIDTH*.5))*CELL
	_lookup.fill(Color(0.,0.,0.,0.))
	for j in count:
		var i := posmod(next-count+j,LIMIT)
		if times[i].w>=0. and now-times[i].w>=LIFE: continue
		var center := Vector2(poses[i].x,poses[i].y)-corner
		# Tight bounds around the rotated sole and the slightly longer
		# ellipse that bends the grass. Leave distant cells empty.
		var axis := Vector2(poses[i].z,poses[i].w).abs()
		var across := Vector2(axis.y,axis.x)
		var sole := axis*.20+across*.11
		var grass := axis*axis*(.234*.234)+across*across*(.132*.132)
		var extent := sole.max(Vector2(sqrt(grass.x),sqrt(grass.y)))
		var lo := Vector2i(((center-extent)/CELL).floor())
		var hi := Vector2i(((center+extent)/CELL).floor())
		for y in range(maxi(0,lo.y),mini(WIDTH,hi.y+1)):
			for x in range(maxi(0,lo.x),mini(WIDTH,hi.x+1)):
				var old := _lookup.get_pixel(x,y)
				_lookup.set_pixel(x,y,Color((i+1)/255.,old.r,old.g,old.b))
	_index.update(_lookup)
	for mat in _materials:
		mat.set_shader_parameter("print_pose",poses)
		mat.set_shader_parameter("print_age",times)
	_sync()

func strength(ground, p: Vector2, sole_y: float) -> float:
	var atlas = ground.atlas
	var site: Dictionary = atlas.sites[atlas.cell(p)]
	var q: Vector2 = p-site.pos
	var reach := maxf(absf(q.x),absf(q.y))
	if site.city>=0:
		if reach<492. or (reach<562. and minf(absf(q.x),absf(q.y))<8.7): return 0.
		if site.city<2 and absf(q.x)<7. and absf(q.y-atlas.RIVER_Z)<65.: return 0.
		if site.city==1 and Rect2(34.,534.,191.,116.).has_point(q): return 0.
		if site.city==2 and Rect2(540.,418.,204.,83.).has_point(q): return 0.
	elif reach<76. or (site.sacred and q.distance_to(atlas.TREE)<29.): return 0.
	var data: Vector3 = atlas.sample(p)
	if absf(data.z)>.001 or data.x<.15 or data.x>390.: return 0.
	if atlas.field(site,p,data.y)>.25: return 0.
	# Reject elevated decks, landings, cliff tops, deep water and stairs.
	if absf(ground.height(p)-sole_y)>.134: return 0.
	var dx: float = ground.height(p+Vector2(.18,0))-ground.height(p-Vector2(.18,0))
	var dz: float = ground.height(p+Vector2(0,.18))-ground.height(p-Vector2(0,.18))
	var flat := 1.-smoothstep(.108,.246,Vector2(dx,dz).length())
	var loam := 1.-smoothstep(1.5,4.1,data.y)
	return flat*lerpf(.67,1.,maxf(loam,1.-smoothstep(.6,3.2,data.x)))

func step_on(ground,p: Vector2,sole_y: float,forward: Vector2,side: float,weight := 1.,
		impulse := .48,planted := false) -> bool:
	var amount := strength(ground,p,sole_y)
	if amount<.12 or forward.length_squared()<.0001: return false
	var dir := forward.normalized()
	poses[next] = Vector4(p.x,p.y,dir.x,dir.y)
	# Contact time, handed load, initial impulse, actual toe-off time.
	# Standing still keeps the foot planted even through a long pause.
	if planted: _planted.append(next)
	times[next] = Vector4(now,signf(side)*amount*clampf(weight,.1,1.4),
		clampf(impulse,0.,1.),-1. if planted else now)
	next = (next+1)%LIMIT
	count = mini(count+1,LIMIT)
	_publish(p)
	return true

func advance(dt: float, ground, p: Vector2, sole_y: float, grounded: bool,
		vertical_speed := 0.,facing := 0.) -> void:
	if dt<=0.: return
	if count:
		now+=dt
		if not grounded or p.distance_squared_to(_stance)>.31*.31:
			_release()
		if _planted.is_empty() and now-times[posmod(next-1,LIMIT)].w>=LIFE:
			clear()
		elif (p-corner-Vector2.ONE*(WIDTH*CELL*.5)).length_squared()>16.:
			_publish(p)
		else: _sync()
	if not grounded:
		lift()
		# move_and_slide clears vertical speed on landing. Retain the last
		# descending tick, including when the player lands without walking.
		if vertical_speed< -2.2:
			_fall_speed = -vertical_speed
			_last = p
		return
	if not _last.is_finite() or _last.distance_to(p)>maxf(1.35,dt*11.):
		_last = p
		_travel = 0.
		_fall_speed = 0.
		return
	var v := p-_last
	var run := v.length()
	_last = p
	var speed := run/dt
	if _fall_speed>0.:
		var impact := smoothstep(2.2,10.,_fall_speed)
		var heading := v/run if speed>.15 else Vector2(-sin(facing),-cos(facing))
		var across := Vector2(-heading.y,heading.x)
		_stance = p
		# A stationary landing loads both heels, a running landing takes
		# weight on the leading foot and carries on to the next stride.
		for j in (2 if speed<2. else 1):
			var heel := p+across*_side*.113+heading*(.027 if j==0 else -.027)
			step_on(ground,heel,sole_y,heading.rotated(.095*_side),_side,
				(1.+.4*impact)*(1.-.11*j),.46+.54*impact,true)
			_side = -_side
		_fall_speed = 0.
		return
	if run<.001: return
	_travel+=run
	var direction := v/run
	var lateral := Vector2(-direction.y,direction.x)
	var sprint := smoothstep(1.,7.8,speed)
	while _travel>=STRIDE:
		_travel-=STRIDE
		_release()
		_stance = p-direction*_travel
		var center := _stance+lateral*_side*lerpf(.109,.081,sprint)
		step_on(ground,center,sole_y,direction.rotated(.069*_side),_side,
			.81+.4*sprint,.15+.68*sprint,true)
		_side = -_side
