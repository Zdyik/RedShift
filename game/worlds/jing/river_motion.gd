extends RefCounted
## Sources for the short-wave simulation and a separate history of entrained
## air. Nothing here is in camera space. Even a turn across a rebasing seam
## leaves the older white water in the channel where it formed.
const Waves = preload("res://scripts/water_field.gd")
const Ferry = preload("mounts_sampan.gd")
const SAMPLES := 12
const SPACING := .175
const LIFETIME := 1.72

var waves := Waves.new()
var _surface: ShaderMaterial
var _crest:=ShaderMaterial.new()
var _patch: MultiMeshInstance3D
var _track := PackedVector4Array()
var _count := 0
var _previous := Vector2.INF
var _stride := 0.
var _side := 1.
var _fall := 0.
var _a: Vector2
var _b: Vector2

func bind(mat: ShaderMaterial, water: MeshInstance3D=null) -> void:
	_surface = mat
	var anchors: Vector4 = mat.get_shader_parameter("bridge_anchors")
	_a = Vector2(anchors.x,anchors.y)
	_b = Vector2(anchors.z,anchors.w)
	_track.resize(SAMPLES)
	waves.open_water = true
	waves.bind(mat,.125)
	if water:
		const Parcels=preload("crest_parcels.gd")
		var swarm:=Parcels.make(_crest,590,AABB(Vector3(-25.,-1.,-25.),Vector3(50.,3.,50.)))
		_crest.set_shader_parameter("bridge_anchors",anchors)
		waves.bind(_crest,.125)
		_patch=Parcels.attach(water,swarm,43.)
		_patch.visible=false

func vessel(value: Vector4) -> void:
	_surface.set_shader_parameter("vessel",value)
	if _patch: _crest.set_shader_parameter("vessel",value)


# Mirrors atlas_current in river_surface.gdshaderinc. The finite difference
# solver advects with the local current. Each foam parcel follows its own
# streamline so the two sides of a turn separate naturally.
func velocity(p: Vector2) -> Vector2:
	var d := p-_a if p.distance_squared_to(_a)<p.distance_squared_to(_b) else p-_b
	var x := absf(d.x)
	if x<995. and absf(d.y)<355.:
		var u := clampf((x-40.)/760.,0.,1.)
		var blend := u*u*(3.-2.*u)
		var arc := sin(d.x*.008)*96.+65.
		var rise := cos(d.x*.008)*.768*blend+arc*(6./760.)*u*(1.-u)*signf(d.x)
		var bank := absf(d.y-blend*arc)
		var width := 47.+smoothstep(32.,448.,x)*41.
		var strength := (1.-smoothstep(.44*width,width+5.,bank))*(1.-smoothstep(805.,995.,x))
		var axial := 1.
		if d.x> -13. and d.x<17.:
			var lane := d.y-(-1. if d.y<0. else 1.)*(13.5 if absf(d.y)<24.5 else 35.5)
			var reach := 1.-smoothstep(1.42,5.8,absf(lane))
			var turn := 1.-smoothstep(.94,4.28,absf(x-7.62))
			var jet := smoothstep(.25,1.48,absf(lane))*(1.-smoothstep(6.5,12.,x))
			var dead := (1.-smoothstep(.08,1.23,absf(lane)))*smoothstep(-11.,-8.8,d.x)*(1.-smoothstep(9.1,14.,d.x))
			axial += reach*(.38*jet-1.14*dead)
			rise -= .62*signf(d.x*lane)*reach*turn*smoothstep(.016,.43,absf(lane))
		return Vector2(axial,rise)*1.45*strength
	var bank := absf(wrapf(p.x+490.*sin(p.y*.0015)+165.*sin(p.y*.0041)+1660.,-2490.,2490.))
	var rise := -.735*cos(p.y*.0015)-.6765*cos(p.y*.0041)
	return Vector2(rise,1.)*1.18*(1.-smoothstep(18.,70.,bank))

func clear() -> void:
	_previous = Vector2.INF
	_stride = 0.
	_fall = 0.
	_count = 0
	_surface.set_shader_parameter("foam_count",0)
	if _patch: _patch.visible=false
	waves.clear()

func _age(dt: float) -> void:
	if not _count: return
	for i in _count:
		var parcel := _track[i]
		var drift := velocity(Vector2(parcel.x,parcel.y))*dt
		_track[i] += Vector4(drift.x,drift.y,dt,0.)
	while _count and _track[_count-1].z>LIFETIME:
		_count -= 1
		_surface.set_shader_parameter("foam_count",_count)

func _publish(dt: float) -> void:
	if _count: _surface.set_shader_parameter("foam_path",_track)
	if _patch:
		_patch.visible=_count>0
		if _count:
			_crest.set_shader_parameter("foam_count",_count)
			_crest.set_shader_parameter("foam_path",_track)
			_crest.set_shader_parameter("origin",_surface.get_shader_parameter("origin"))
	waves.tick(dt)

func wade(dt: float, p: Vector2, wet: bool, horse: bool, vertical_speed: float, paddy := false) -> void:
	_age(dt)
	if wet:
		waves.flow = Vector2.ZERO if paddy else velocity(p)
		waves.move_to(p)
		var delta := p-_previous
		if not _previous.is_finite() or delta.length_squared()>4.:
			waves.impact(p,.46 if horse else .36,-.033-.052*smoothstep(1.,9.,_fall))
			_stride = 0.
		else:
			_stride += delta.length()
			var pace := .94 if horse else .68
			if _stride>=pace:
				_stride -= pace
				_side = -_side
				var axis := delta.normalized()
				var foot := p-axis*_stride+axis.orthogonal()*_side*(.26 if horse else .115)
				var load := smoothstep(0.,6.,delta.length()/dt)
				waves.impact(foot,.36 if horse else .28,-.022-.038*load)
		_fall = 0.
		_previous = p
	else:
		_fall = maxf(0.,-vertical_speed)
		_previous = Vector2.INF
	_publish(dt)

func oar_rotation(age: float, speed: float) -> Vector3:
	var stroke := age*4.12
	return Vector3(.14*cos(stroke),.32*sin(stroke)*signf(speed),.06*cos(stroke))*smoothstep(0.,3.,absf(speed))

func sail(dt: float, p: Vector2, heading: Vector2, drive: float, age: float, bank := 0.) -> void:
	_previous = Vector2.INF
	_age(dt)
	waves.flow = velocity(p)
	waves.move_to(p)
	var speed := absf(drive)
	if speed>.2:
		var along := heading*signf(drive)
		var across := along.orthogonal()
		var encounter := (along*speed-waves.flow).length()
		var push := minf(.027,encounter*dt*.121)
		# Paired bow shoulders and a pressure deficit under the stern.
		var nose := p+along*2.71
		for side in [-.66,.66]:
			waves.impact(nose+across*side,.49,push)
		waves.impact(p-along*2.52,.77,-push*.84)
		# The two stern returns converge on a low-pressure trench.
		# Keep the sixth impulse available for the steering oar.
		if encounter>4.:
			for s: float in [-1.,1.]:
				var phase := sin(age*9.4+2.18*s)
				var hit: Vector2 = p-along*(4.48+.25*phase)+across*s*(.93+.17*phase)
				waves.impact(hit,.34,push*(.78+.38*phase))
		# The boat mesh faces local +Z. Use the same pivot and arc as the
		# visible sweep, with a short impulse on each change of direction.
		var reversal := age*(4.12/PI)+.5
		if floori(reversal)>floori(reversal-dt*(4.12/PI)):
			# Intersect the actual pitched blade with mean water level instead
			# of placing the splash at its projected, often submerged tip.
			var flip := Basis(Vector3.UP,PI)
			var roll := flip*Basis(Vector3.BACK,bank)*Ferry.sway(age)*flip
			var pin := roll*Ferry.PIVOT+Vector3.UP*Ferry.heave(age)
			var reach := roll*Basis.from_euler(oar_rotation(age,drive))*(Ferry.TIP-Ferry.PIVOT)
			if pin.y+reach.y<.0:
				var hit := pin+reach*clampf(-pin.y/reach.y,0.,1.)
				var blade := p+heading*hit.z+heading.orthogonal()*hit.x
				waves.impact(blade,.34,-.061*smoothstep(.2,3.,speed))
		# Sample the hull centre at a fixed cadence. The shader adds a live
		# segment from the hull to sample zero between samples.
		if _count==0 or _track[0].z>=SPACING:
			for i in range(mini(_count,SAMPLES-1),0,-1): _track[i] = _track[i-1]
			_count = mini(_count+1,SAMPLES)
			_surface.set_shader_parameter("foam_count",_count)
			_track[0] = Vector4(p.x,p.y,0.,speed)
	_publish(dt)
