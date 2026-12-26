extends Node3D
## The sword sanctuary occupies the ravine east of Yanhuiguan. Coordinates
## are in metres from its city datum, including all paths and collision.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("efa84c")
const ROPE := Color("ab8354")
const RED := Color("99271b")
const JADE := Color("317072")
const GLOW := Color("74fff4")
const IRON := Color("342f31")
const BEAM := Color("5c3228")
const SLATE := Color("73716a")
const ROCK := 6
const SILK := 7
const IVY := 8
const HEIGHTS := [0.,.31,.43,.499,.52,.565,.644,.67,.714,.743,.755,.818,.844,.869,.912,.932,.958,.981,1.]
var _geo := Forge.new()
var _collision := PackedVector3Array()
var _rng := RandomNumberGenerator.new()
var _district: Node3D
var _batches := {}
var _finish := ShaderMaterial.new()

func build(world: Node3D) -> void:
	_district = world.district
	_rng.seed = 76408
	_finish.shader = preload("precipice_finish.gdshader")
	_finish.set_shader_parameter("cliff",preload("materials/mossy_rock_diff_1k.jpg"))
	_finish.set_shader_parameter("relief",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	_finish.set_shader_parameter("grain",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	# Narrow outcrops rising from the floor of the ravine.
	for item: Vector4 in [
		Vector4(623,121,287,23),Vector4(586,74,327,16),Vector4(649,61,371,17),
		Vector4(752,58,407,16),Vector4(796,144,345,24),Vector4(825,74,394,13),
		Vector4(618,182,169,26),Vector4(568,93,208,21),Vector4(648,129,111,19),
		Vector4(708,188,89,28),Vector4(777,117,127,27),Vector4(828,191,87,16),
		Vector4(656,67,224,20),Vector4(787,71,280,17),Vector4(585,44,132,17)]:
		var p := Vector3(item.x,item.y,item.z)
		var pavilion := p.y>115 and p.x not in [648.,708.,828.]
		_peak(p,item.w,.46,pavilion)
		if pavilion:
			_place("pavilion",p,1.26)
			_place("pine",p+X*5.3,1.43)
		for i in 4:
			var angle := (i+_rng.randf()*.61)*PI*.5
			var rock := p+X.rotated(Y,angle)*item.w*_rng.randf_range(.57,1.18)
			rock.y -= _rng.randf_range(12.,p.y*.7)
			_peak(rock,item.w*_rng.randf_range(.22,.52),.18)
	_peak(Vector3(714,70.8,450),24,.92)
	_peak(Vector3(714,82.7,241),48,.81)
	_peak(Vector3(825,109,244),31,.82)
	_peak(Vector3(823,128.9,161),24,.78)
	_peak(Vector3(825,108,190),17,.87)
	_peak(Vector3(631,31.2,455),15,.83)
	_flush()
	_approach()
	_sanctuary()
	_flush()
	_chain(Vector3(623,119,287),Vector3(714,138,227),30.)
	_chain(Vector3(796,140,345),Vector3(714,138,227),33.)
	_chain(Vector3(623,107,287),Vector3(618,169,169),31.)
	_chain(Vector3(618,169,169),Vector3(708,172,89),25.)
	_chain(Vector3(708,172,89),Vector3(828,170,87),22.)
	_chain(Vector3(796,140,345),Vector3(825,105,244),27.)
	_sword(Vector3(714,84,227))
	_flush()
	for mesh in _batches:
		var spots: Array = _batches[mesh]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = spots.size()
		for i in spots.size(): mm.set_instance_transform(i,spots[i])
		var visual := MultiMeshInstance3D.new()
		visual.multimesh = mm
		add_child(visual)
	_batches.clear()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_collision)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.add_child(cs)
	add_child(body)
	_collision.clear()

func _flush() -> void:
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _geo._pos
	a[Mesh.ARRAY_NORMAL] = _geo._nor
	a[Mesh.ARRAY_INDEX] = _geo._idx
	a[Mesh.ARRAY_TEX_UV] = _geo._uv
	a[Mesh.ARRAY_COLOR] = _geo._col
	a[Mesh.ARRAY_CUSTOM0] = _geo._pay
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _finish
	mi.extra_cull_margin = 4.
	add_child(mi)
	_geo = Forge.new()

func _place(kind: String,p: Vector3,s := 1.,yaw := 0.) -> void:
	var mesh: Mesh
	if kind in ["pine","maple","rock","shrub"]:
		mesh = _district.garden.mesh(kind,2,1)
	elif kind.begins_with("s_"):
		mesh = _district.settlements.mesh(kind,2,0)
	else:
		mesh = _district.architecture.mesh(kind,2,0)
	var turn := Basis(Y,yaw)
	if not _batches.has(mesh): _batches[mesh]=[]
	_batches[mesh].append(Transform3D(turn.scaled(Vector3.ONE*s),p))
	if kind in ["pagoda","hall"]:
		var box := Vector3(10,36,10) if kind=="pagoda" else Vector3(22,12,14)
		_block(p+Y*(box.y*.5*s),box*s,turn)

func _solid(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	_collision.append_array(PackedVector3Array([a,c,b,a,d,c]))

func _block(p: Vector3,size: Vector3,turn := Basis.IDENTITY) -> void:
	for f in Forge.FACES:
		var c: Vector3 = p+turn*(f[0]*size*.5)
		var x: Vector3 = turn*(f[1]*size*.5)
		var y: Vector3 = turn*(f[2]*size*.5)
		_solid(c-x-y,c+x-y,c+x+y,c-x+y)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var n := (c-a).cross(d-b).normalized()
	var k := _geo._pos.size()
	for v: Vector3 in [a,b,c,d]: _geo._v(v,n,Vector2.ZERO,Vector2.ONE)
	_geo._idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))

# Keep rock and vegetation clear of the bridge approaches. The carved
# recess extends a few metres beyond each deck and its railings.
func _clearance(q: Vector3) -> float:
	if q.z > 443. and q.z<466. and q.x<701.:
		return minf(70.,maxf(0.,minf(32.,(q.x-546.)*.42))+maxf(0.,q.x-640.)*.7547)-2.
	if absf(q.x-714.)<11. and q.z>=270. and q.z<=438.:
		var t := clampf((430.-q.z)/148.,0.,1.)
		return 70.+12.*t-46.4*t*(1.-t)
	if absf(q.z-264.)<12. and q.x>742. and q.x<811.:
		var t := clampf((q.x-750.5)/51.,0.,1.)
		return 82.+26.*t-12.4*t*(1.-t)
	if absf(q.x-807.)<10. and q.z>164. and q.z<216.:
		return clampf(108.+(206.-q.z)*.625,108.,128.)
	return INF

# A fluted stalk through the bedrock, broad weathered shoulders, then a
# shorter crown. Joints follow the same direction at every height so that
# notches continue as deep vertical fissures instead of independent noise.
func _peak(p: Vector3,r: float,cap: float,pavilion := false) -> void:
	var rand := RandomNumberGenerator.new()
	rand.seed = hash(p)
	var shelf := cap>.7
	var spur := cap<.2
	var count := 11 if spur else 29
	var base_angle := rand.randf()*TAU
	var lean := X.rotated(Y,base_angle)*r*rand.randf_range(.17,.63)
	var warp := rand.randf_range(0.,TAU)
	var stretch := rand.randf_range(.64,1.1)
	var color := Color("586469").lerp(Color("968578"),rand.randf())
	var radial := PackedVector3Array()
	var crests := PackedFloat32Array()
	for j in count:
		var angle := j*TAU/count
		var radius := (.94+.085*sin(angle*5.+warp)+.125*cos(3.*angle+warp))
		if j%4==1: radius *= rand.randf_range(.63,.86)
		var axis := Vector3(cos(angle),0,-sin(angle)*(1. if shelf else stretch))
		radial.append(axis.rotated(Y,base_angle)*r*radius*rand.randf_range(.89,1.1))
		crests.append(rand.randf_range(.56,1.1)*(.42+.29*sin(3.*angle+warp)+.27*cos(angle)))
	var last := PackedVector3Array()
	for i in HEIGHTS.size():
		if spur and i%2==1 and i<14: continue
		var row := PackedVector3Array()
		var t: float = HEIGHTS[i]
		var crown := smoothstep(.81,1.,t)
		var bulk := 1.47-.79*smoothstep(.08,.93,t)+.084*sin(warp+t*(13.+warp*2.))
		if i in [4,7,10,13,16]: bulk += .047+.049*cos(i+warp)
		var extent := lerpf(bulk,cap,crown)
		var center := Vector3(p.x,lerpf(-56.,p.y,t),p.z)+lean*sin(PI*t)
		if not shelf: center += lean.cross(Y)*sin(t*9.+warp)*.29*(1.-crown)
		for j in count:
			var axis := radial[j]
			var q := center+axis*extent*(1.+.042*cos(t*23.+j)+.077*sin(t*13.+j*.57+warp))
			q.y += (2.1*sin(j*1.23+warp)+rand.randf_range(-.56,.56))*(1.-crown)
			if not shelf: q.y -= crests[j]*r*crown*(.46 if pavilion else .87)
			q.y = minf(q.y,_clearance(q))
			row.append(q)
		if i>0:
			for j in count:
				var k := (j+1)%count
				var tone := color.darkened(.03+.08*float(j%4==1)+.125*(1.-t))
				_geo.paint(tone,.86,0.,0.,ROCK)
				var a := last[j]
				var b := last[k]
				var c := row[k]
				var d := row[j]
				var normal := (c-a).cross(d-b).normalized()
				var idx := _geo._pos.size()
				for v: Vector3 in [a,b,c,d]:
					var slope := Vector3(v.x-center.x,0.,v.z-center.z).normalized()
					_geo._v(v,normal.lerp(slope,.26).normalized(),Vector2(maxf(0.,p.y-v.y),t),Vector2.ONE)
				_geo._idx.append_array(PackedInt32Array([idx,idx+2,idx+1,idx,idx+3,idx+2]))
				_solid(a,b,c,d)
				if i==HEIGHTS.size()-1:
					var inner1 := p+(radial[j].normalized()*5.85 if pavilion else Vector3.ZERO)
					var inner2 := p+(radial[k].normalized()*5.85 if pavilion else Vector3.ZERO)
					_face(d,c,inner2,inner1)
					_collision.append_array(PackedVector3Array([d,inner2,c]))
					if pavilion:
						_face(inner1,inner2,p,p)
						_collision.append_array(PackedVector3Array([d,inner1,inner2,inner1,p,inner2]))
				if i in [7,10,13,16,18] and d.y>1. and _clearance(d)==INF:
					var top := i==18
					if top and shelf: continue
					var chance := .29 if top and not spur else (.028 if spur else .081)
					if rand.randf()<chance:
						_ledge(d,radial[j].normalized(),rand,not spur,top)
		last = row

func _ledge(p: Vector3,out: Vector3,rand: RandomNumberGenerator,large: bool,top: bool) -> void:
	var side := out.cross(Y)
	var s := rand.randf_range(.82,1.5) if large else rand.randf_range(.35,.74)
	var anchor := p-out*.45
	_place("rock",anchor-Y*2.81*s,s,rand.randf()*TAU)
	_place("shrub",anchor-Y*.19,s*1.81,rand.randf()*TAU)
	if rand.randf()<(.47 if top else .28):
		_place("pine",anchor-Y*.28,s*rand.randf_range(.6,1.36),rand.randf()*TAU)
	if not large or rand.randf()<.34: return
	for j in rand.randi_range(4,8):
		var a := anchor+side*rand.randf_range(-1.23,1.23)*s
		var length := rand.randf_range(3.,13.)*s
		var col := Color("294532").lerp(Color("6a802e"),rand.randf())
		var tip := a+out*rand.randf_range(1.2,2.11)-Y*length
		_geo.paint(col,.85,0.,0.,IVY)
		for i in 5:
			var t := i*.2
			var b := a.lerp(tip,1./(5.-i))+side*rand.randf_range(-.36,.36)
			if i==0: b+=out*1.63
			var k := _geo._pos.size()
			for sign_x: float in [-1.,1.]:
				_geo._v(a+side*sign_x*(1.08-t)*.76,out,Vector2(sign_x,t),Vector2.ONE)
				_geo._v(b+side*sign_x*(.88-t)*.76,out,Vector2(sign_x,t+.2),Vector2.ONE)
			_geo._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
			a = b

func _deck(p: Vector3,w: float,d: float) -> void:
	var size := Vector3(w,1.36,d)
	_geo.paint(SLATE,.82,0.,0.,ROCK)
	_geo.box(p-Y*.71,size)
	_block(p-Y*.68,size)
	_geo.paint(Color("aea088"))
	_geo.box(p-Y*.13,Vector3(w+.21,.26,d+.21))
	_geo.paint(BEAM)
	for side: float in [-1.,1.]:
		_geo.box(p+Z*side*d*.5-Y*.65,Vector3(w+.5,.59,.4))
		_geo.box(p+X*side*w*.5-Y*.65,Vector3(.4,.59,d+.5))
		for j in 7:
			var a := p+Z*side*d*.5+X*((j/6.-.5)*(w-1.))
			_geo.rod(a-Y*.38,a-Z*side*6.-Y*9.,.28,.48)

func _approach() -> void:
	_deck(Vector3(631,32,455),19,15)
	_deck(Vector3(714,72,450),42,40)
	_walk(Vector3(546,.11,455),Vector3(622,32,455),5.,0.)
	_walk(Vector3(640,32,455),Vector3(693,72,455),5.,0.)
	_walk(Vector3(714,72,430),Vector3(714,84,282),5.6,11.6)
	_place("arch",Vector3(714,72,451),1.04)
	_place("pavilion",Vector3(727,72,450),1.21)
	_place("maple",Vector3(699,72,447),1.64)
	_place("pine",Vector3(730,72,435),1.7)
	for x in [707,721]:
		_place("s_urn",Vector3(x,72,436),1.43)
		_place("s_flag",Vector3(x,72,442),1.75)
		_banner(Vector3(x,72,431),13.,3.0)

func _walk(a: Vector3,b: Vector3,w: float,sag: float) -> void:
	# Tightly spaced planks above a continuous collider. The parallel
	# suspension ropes and their hangers follow different parabolas.
	var n := ceili(a.distance_to(b)/4.6)
	var x := (b-a).cross(Y).normalized()
	for i in n:
		var t := i/float(n)
		var u := (i+1.)/n
		var p := a.lerp(b,t)-Y*4.*sag*t*(1.-t)
		var q := a.lerp(b,u)-Y*4.*sag*u*(1.-u)
		var r := x*w*.5
		var dir := (q-p).normalized()
		var frame := Basis(x,x.cross(dir),-dir)
		var span := p.distance_to(q)
		_solid(p-r,p+r,q+r,q-r)
		for j in 10:
			_geo.paint(Color("916046").darkened(_rng.randf()*.29))
			_geo.box(p.lerp(q,(j+.5)/10.)-Y*.129,Vector3(w+.14,.238,span*.099),frame)
		for side: float in [-1.,1.]:
			var v := p+r*side
			var end := q+r*side
			_solid(v,end,end+Y*1.16,v+Y*1.16)
			_geo.paint(BEAM)
			_geo.rod(v-Y*.34,end-Y*.34,.21)
			_geo.rod(v-Y*.47,v+Y*1.36,.118)
			if sag>0:
				var high := v+Y*(1.34+5.8*pow(2.*t-1.,2))
				var next := end+Y*(1.34+5.8*pow(2.*u-1.,2))
				_geo.paint(ROPE)
				_geo.rod(v,high,.046)
				_geo.rod(high,next,.117)
				_geo.rod(v+Y*.53,end+Y*.53,.042)
				if i%6==0:
					_place("s_lamp",v,1.,PI*.5*side)
				if i==0 or i==n-1:
					var base := v if i==0 else end
					_geo.paint(RED)
					_geo.rod(base-Y*1.4,base+Y*7.4,.33,.26)
					_geo.paint(GOLD,.3,.75)
					_geo.rod(base+Y*7.25,base+Y*8.18,.37,.02)
			else:
				if p.x>800:
					_geo.rod(v-Y*.4,v+X*18.-Y*12.,.29,.46)
					_geo.rod(v-Y*.75,v+X*18.-Y*.75,.27)
				else:
					_geo.rod(v-Y*.4,Vector3(v.x,-15.,v.z),.206,.34)
				_geo.rod(v-Y*6.,end-Y*.4,.159)
			_geo.paint(ROPE)
			_geo.rod(v+Y*1.19,end+Y*1.19,.073)
			_geo.paint(RED)
			_geo.rod(v+Y*.92,v+Y*1.26,.14)
			_geo.paint(GOLD,.33,.64)
			_geo.rod(v+Y*1.26,v+Y*1.43,.145,.058)

func _sanctuary() -> void:
	_deck(Vector3(714,84,241),73,82)
	_deck(Vector3(825,110,244),47,76)
	_walk(Vector3(750.5,84,264),Vector3(801.5,110,264),4.45,3.1)
	_walk(Vector3(807,110,206),Vector3(807,130,174),4.2,0.)
	_deck(Vector3(816,130,161),45,26)
	_place("hall",Vector3(819,130,159),1.31)
	_place("hall",Vector3(831,110,228),1.54,-PI*.5)
	_place("pavilion",Vector3(833,110,270),1.5)
	_place("pagoda",Vector3(826,110,249),1.19)
	for x in [797,832]:
		_banner(Vector3(x,130,150),24.,5.)
	for side: float in [-1.,1.]:
		var x := 714.+side*27.
		_place("pagoda",Vector3(x,84,218),1.31)
		_place("hall",Vector3(x,84,245),1.08,-side*PI*.5)
		_place("pine",Vector3(x,84,263),1.6)
		_place("maple",Vector3(x+side*4.,84,276),1.42)
		_place("s_urn",Vector3(714+side*5.2,84,274),1.6)
		_banner(Vector3(714+side*15.,84,272),23.,4.2)
		_banner(Vector3(714+side*19.,84,211),30.,5.6)
		for i in 6:
			_place("s_lamp",Vector3(714+side*7.,84,235+7*i),1.13)
			_place("s_rail",Vector3(714+side*10.,84,235+8*i),1.,PI*.5)
	_place("arch",Vector3(714,84,278),.93)
	_place("pavilion",Vector3(714,84,204),1.18)

func _banner(p: Vector3,h: float,w: float) -> void:
	_geo.paint(RED)
	_geo.rod(p,p+Y*h,.21,.139)
	_geo.paint(GOLD,.3,.54)
	_geo.rod(p+Y*h,p+Y*(h+1.52),.36,.025)
	_geo.rod(p+Y*(h-.42),p+Y*(h-.42)+Z*.69,.137)
	p += Z*.69
	_geo.rod(p+Y*(h-.42)-X*w*.61,p+Y*(h-.42)+X*w*.61,.113)
	_geo.paint(Color("c82518"),.77,.0,.0,SILK)
	for j in 18:
		var a := p+Y*(h-.43-h*.041*j)
		var b := a-Y*h*.041
		var k := _geo._pos.size()
		for u in [0.,1.]:
			for v in [0.,1.]:
				var point: Vector3 = a.lerp(b,v)+X*(u-.5)*w
				_geo._v(point,Z,Vector2(u,(j+v)/18.),Vector2.ONE)
		_geo._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))

func _chain(a: Vector3,b: Vector3,sag: float) -> void:
	var n := ceili(a.distance_to(b)/2.6)
	_geo.paint(IRON,.51,.68)
	for i in n:
		var t := (i+.5)/n
		var p := a.lerp(b,t)-Y*4.*sag*t*(1.-t)
		var dir := (b-a-Y*4.*sag*(1.-2.*t)).normalized()
		var up := dir.cross(Y).normalized()
		if i%2==0: up = dir.cross(up)
		var k := _geo._pos.size()
		_geo.ring(p,up,.72,.209,10,5)
		for j in range(k,_geo._pos.size()):
			_geo._pos[j] += dir*(_geo._pos[j]-p).dot(dir)*1.46

func _sword(base: Vector3) -> void:
	# The blade is pinned into an octagonal stone seal. The alignment of the
	# two brass rings and their eight suns is visible from the entrance bridge.
	for i in 4:
		_geo.paint(SLATE if i%2==0 else IRON,.46,.22)
		_geo.rod(base+Y*(i*1.1),base+Y*((i+1)*1.1),11.-i,10.6-i,8)
		_geo.paint(GOLD,.28,.72)
		_geo.rod(base+Y*((i+1)*1.1-.14),base+Y*((i+1)*1.1),10.76-i,10.74-i,8)
	_block(base+Y*2.2,Vector3(17,4.4,17))
	_block(base+Y*64.,Vector3(10,128,4))
	var origin := base+Y*60.-Z*5.
	_geo.paint(GOLD,.29,.56,.55)
	_geo.ring(origin,Z,32.,.43,96,8)
	_geo.ring(origin,Z,35.,.25,96,8)
	_geo.paint(GLOW,.29,.3,2.)
	_geo.ring(origin,Z,31.,.139,96,5)
	for i in 32:
		var ray := X.rotated(Z,TAU*i/32.)
		_geo.paint(GOLD,.26,.62,.4)
		_geo.rod(origin+ray*32.,origin+ray*(39. if i%4==0 else 35.),.47,.13)
		if i%4==0:
			_geo.ring(origin+ray*38.,Z,2.6,.22,16,6)
			_geo.paint(GLOW,.22,.26,2.4)
			_geo.ball(origin+ray*38.,Vector3.ONE*1.24,10,6)
	for side: float in [-1.,1.]:
		for face: float in [-1.,1.]:
			var a := base+X*side*3.
			var b := base+X*side*7.+Y*87.
			var c := base+Z*face*2.6+Y*87.
			var d := base+Z*face*1.36
			_geo.paint(Color("84b4b9"),.29,.64,.24)
			_face(a,b,c,d)
			_geo.paint(GLOW,.22,.24,1.84)
			_geo.rod(a,b,.236,.363)
			_geo.rod(c,d,.44,.24)
			for j in 9:
				var p := d.lerp(c,.3+.064*j)
				_geo.paint(GOLD,.22,.7,.38)
				_geo.rod(p,p+X*side*3.2+Y*3.,.25)
		var guard := base+Y*88.
		_geo.paint(GOLD,.3,.64,.16)
		_geo.pipe([guard,guard+X*side*12.-Y*3.,guard+X*side*24.+Y*1.2],2.36,10)
		_geo.rod(guard+X*side*24.+Y*1.2,guard+X*side*29.+Y*10.,2.4,.05)
		_geo.paint(JADE,.33,.41)
		_geo.rod(guard+Y*3.,guard+X*side*26.,3.46,.34)
		_geo.paint(GOLD,.36,.72)
		_geo.rod(guard-X*side*2.-Y*1.,guard+X*side*13.-Y*9.,2.21,.01)
	_geo.paint(IRON,.46,.52)
	_geo.rod(base+Y*88.,base+Y*121.,3.78,2.28,12)
	_geo.paint(GOLD,.25,.71,.19)
	for i in 9: _geo.ring(base+Y*(92.+i*3.3),Y,3.79-i*.157,.53,16,6)
	_geo.ring(base+Y*126.,Z,6.2,1.36,28,8)
	_geo.ball(base+Y*88.,Vector3(8.,7.1,4.9),16,10)
	_geo.paint(GLOW,.19,.22,2.3)
	_geo.ball(base+Y*126.,Vector3.ONE*2.78)
	_geo.ball(base+Y*88.+Z*4.2,Vector3(3.7,3.7,1.58))
