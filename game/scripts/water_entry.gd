extends MultiMeshInstance3D
## One instanced draw for boots, deep wading and hooves. Closed splash
## shells, torn rims and wet foam use metres in the frame of the current.
## A few representative clumps return momentum to the shared wave solver.
const Field = preload("water_field.gd")
const CAP := 20
const GRAVITY := 9.81

class Strike:
	var at: Vector2
	var forward: Vector2
	var flow: Vector2
	var lift: float
	var carry: float
	var width: float
	var lateral: float
	var seed: float
	var age := 0.
	var landed := 0
	var wall := Vector4.ZERO # normal and hit point in the strike's x,z frame
	var bed := Vector3(0.,0.,1.) # gradient of depth and water column at the source

var _field: Field
var _events: Array[Strike] = []
var _prior := Vector2.INF
var _fall := 0.
var _dry := true
var _stride := 0.
var _shed := 0.
var _side := -1.
var _serial := 0
var _mat := ShaderMaterial.new()
var _walls := PackedVector4Array()
var _beds := PackedVector3Array()
var _body := Vector4.ZERO
var _upstream := Vector2.ZERO
var _body_depth := 0.
var _origin := Vector2.ZERO

func setup(field: Field, cell: float, jetty := Vector2.INF, full := true) -> void:
	_field = field
	hide()
	if RenderingServer.get_rendering_device()==null: return
	_mat.shader = preload("res://shaders/water_entry.gdshader")
	_mat.set_shader_parameter("froth_map",ImageTexture.create_from_image(preload("res://worlds/brumere/froth.res")))
	_walls.resize(CAP+1)
	_beds.resize(CAP+1)
	if jetty.is_finite():
		_mat.set_shader_parameter("estuary",true)
		_mat.set_shader_parameter("jetty",jetty)
	field.bind(_mat,cell)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = _mesh(144 if full else 72,384 if full else 112,1152 if full else 192)
	# One extra instance for the bow wave of a body in a current. It
	# carries no footfall timer and cannot consume the solver hit budget.
	multimesh.instance_count = CAP+1
	multimesh.visible_instance_count = 0

func _process(_delta:float) -> void:
	if not visible: return
	# The solver still steps at 60 Hz. Interpolate the same interval
	# for high-refresh cameras without injecting another impulse.
	var fraction:=Engine.get_physics_interpolation_fraction()
	_mat.set_shader_parameter("substep",(fraction-1.)*Engine.time_scale/Engine.physics_ticks_per_second)

func _mesh(n: int, drops: int, spray: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	# A closed meridian runs up one face, around the rolled rim and
	# back down the other. Weld both seams, including the submerged foot.
	# Normal.xy carries the radial/vertical section of the rounded lip.
	for layer:int in [0,3]:
		var steps:=n*3/2 if layer==0 else maxi(12,n*2/3)
		var rows:=7 if layer==0 else 4
		var arc:=4 if n>=100 else 2
		var stride:=2*rows+arc+1
		var start:=verts.size()
		for j in stride:
			var bend:=PI*clampf(float(j-rows)/arc,0.,1.)
			var h:=minf(1.,float(mini(j,stride-1-j))/rows)
			for i in steps:
				verts.append(Vector3(TAU*i/steps,h,layer))
				normals.append(Vector3(cos(bend),sin(bend),0.))
				var k:=start+j*steps+i
				var right:=start+j*steps+(i+1)%steps
				var down:=((j+1)%stride-j)*steps
				indices.append_array(PackedInt32Array([k,right,k+down,k+down,right,right+down]))
	# A thin surface wake remains between the raised foam clusters.
	for j in 6:
		for i in n:
			var k:=verts.size()
			verts.append(Vector3(TAU*i/n,j*.2,1.))
			normals.append(Vector3.UP)
			if j<5:
				var b:=k+1 if i+1<n else k+1-n
				indices.append_array(PackedInt32Array([k,b,k+n,k+n,b,b+n]))
	# Small nearly round drops. The shader stretches the longest axis
	# into the direction of flight and compresses it again near the apex.
	var ring := PackedVector3Array([Vector3.UP,Vector3.DOWN])
	for j in 10:
		var a := j*TAU/10.
		ring.append(Vector3(cos(a),.5 if j%2==0 else -.5,sin(a)).normalized())
	# Three joined lobes share a release point and part company in flight.
	# A second family forms low, continually draining clumps in the wake.
	var groups:=maxi(4,n/3)
	for i in drops+groups*6:
		var k := verts.size()
		var member:=i-drops
		var kind:=2 if member<0 else (-1 if member<groups*3 else -2)
		var id:=i if member<0 else member%(groups*3)
		for d in ring:
			verts.append(Vector3(id,0.,kind))
			normals.append(d)
		for j in 10:
			var a := k+2+j
			var b := k+2+(j+1)%10
			var c := k+2+(j+2)%10
			indices.append_array(PackedInt32Array([k+j%2,a,c,a,b,c]))
	# Finite round threads connect the rolled edge to the escaping bead.
	# Offset the angular seam by half a segment for each successive bundle.
	var sides:=6 if n>=100 else 4
	for bundle in groups:
		for row in 6:
			for j in sides:
				var k:=verts.size()
				var a:=TAU*(j+.5*(bundle%2))/sides
				verts.append(Vector3(3*bundle+1,.2*row,-3.))
				normals.append(Vector3(cos(a),sin(a),0.))
				if row<5:
					var b:=k+1 if j+1<sides else k+1-sides
					indices.append_array(PackedInt32Array([k,b,k+sides,k+sides,b,b+sides]))
	# Satellite droplets in correlated bundles. Store the corner in the
	# normal, since all vertices of the same bundle share a trajectory.
	for i in spray:
		var k := verts.size()
		for p in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(-1.,1.),Vector2(1.,1.)]:
			verts.append(Vector3(i,0.,4.))
			normals.append(Vector3(p.x,p.y,0.).normalized())
		indices.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))
	# Each of the solver's three heavy returns has its own crown,
	# recoiling column, tip and rim droplets. No per-frame mesh updates.
	for j in 3:
		preload("res://scripts/drop_impact.gd").append(verts,normals,indices,5+12*j,false)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,_mat)
	mesh.custom_aabb = AABB(Vector3(-4.,-1.,-4.),Vector3(8.,4.,8.))
	return mesh

func reset() -> void:
	_body=Vector4.ZERO
	_upstream=Vector2.ZERO
	_prior = Vector2.INF
	_fall = 0.
	_dry = true
	_stride = 0.
	_shed = 0.
	_events.clear()
	if multimesh: multimesh.visible_instance_count = 0
	hide()

func _strike(p: Vector2, axis: Vector2, speed: float, depth: float, fall: float, horse: bool, lateral := 0.) -> void:
	if _events.size()>=CAP: return
	var e := Strike.new()
	e.at = p
	e.forward = axis
	e.flow = _field.flow
	var plunge := smoothstep(1.2,9.,fall)
	var run := smoothstep(.5,8.,speed)
	var deep := smoothstep(.05,.65,depth)
	e.lift = (.98+1.64*run+.41*deep+(.45 if horse else 0.))*(1.-.27*plunge)+2.03*plunge
	e.carry = minf(speed*(.39+.16*deep),3.62)*(1.-.43*plunge)
	e.width = .072+.063*run+.038*deep+.119*plunge+(.04 if horse else 0.)
	e.lateral = lateral
	_serial += 1
	e.seed = fmod(_serial*.61803399,1.)
	if multimesh and Engine.is_in_physics_frame() and is_inside_tree():
		if depth<.55:
			e.bed=_bed_contact(p-_origin,axis)
			if e.bed.z<=0.: return
			# Little water is available to be thrown from the bank. Permit
			# a low forward skid even in the first few cm of immersion.
			var volume:=smoothstep(.0,.32,e.bed.z+.12*Vector2(e.bed.x,e.bed.y).length())
			e.lift*=.62+.38*volume
			e.carry+=.33*minf(4.,speed)*(1.-volume)
			e.width*=.63+.37*volume
		e.wall = _wall_contact(p-_origin,axis,minf(1.45,e.width+.37*e.lift+.17*e.carry))
	_events.append(e)
	var radius := .207+e.width*1.12
	_field.impact(p,radius,-minf(.67*e.bed.z,.027+.032*run+.048*plunge))

# The same static terrain that supports a foot, sampled once per strike.
# Transform the gradient into emitter space so it survives map rebases.
func _bed_contact(p:Vector2,axis:Vector2) -> Vector3:
	var start:=Vector3(p.x,.28,p.y)
	var query:=PhysicsRayQueryParameters3D.create(start,start-Vector3.UP*1.18,1)
	var hit:=get_world_3d().direct_space_state.intersect_ray(query)
	if not hit or not hit.collider is StaticBody3D or hit.normal.y<.34:
		return Vector3(0.,0.,1.)
	var slope:=Vector2(hit.normal.x,hit.normal.z).rotated(-axis.angle())/float(hit.normal.y)
	return Vector3(slope.x,slope.y,-hit.position.y)

static func over_water(bed:Vector3,local:Vector2) -> bool:
	return bed.z+bed.x*local.x+bed.y*local.y>0.

# A short horizontal fan once at launch, never a query per particle.
# Remember the nearest steep solid in local metres, stable across rebases.
func _wall_contact(p:Vector2, axis:Vector2, reach:float) -> Vector4:
	var from:=Vector3(p.x,.105,p.y)
	var space:=get_world_3d().direct_space_state
	var query:=PhysicsRayQueryParameters3D.create(from,from+Vector3.RIGHT,1)
	var wall:=Vector4.ZERO
	for i in 8:
		var d:=axis.rotated(TAU*i/8.)
		query.to=from+Vector3(d.x,0.,d.y)*reach
		var hit:=space.intersect_ray(query)
		if not hit or not hit.collider is StaticBody3D or absf(hit.normal.y)>.53: continue
		var normal:=Vector2(hit.normal.x,hit.normal.z).normalized()
		if normal.dot(d)>-.3: continue
		reach=from.distance_to(hit.position)
		var point:Vector2=d.rotated(-axis.angle())*reach
		normal=normal.rotated(-axis.angle())
		wall=Vector4(normal.x,normal.y,point.x,point.y)
	return wall

# Same normal restitution and finite lateral extent as the vertex pass.
static func rebound(x:Vector2,wall:Vector4) -> Vector2:
	var n:=Vector2(wall.x,wall.y)
	var q:=x-Vector2(wall.z,wall.w)
	var weight:=1.-smoothstep(.36,.79,absf(q.cross(n)))
	return x+n*maxf(0.,-q.dot(n))*1.24*weight

func advance(dt: float, at: Vector2, origin: Vector2, depth: float, vertical_speed: float,
		wet: bool, horse: bool, current: Vector2) -> void:
	if dt<=0.: return
	# The wider contact tolerance in the world controllers is also used
	# for sound. Preserve the falling speed until a foot crosses the water.
	wet=wet and depth>0.
	_origin=origin
	var delta := at-_prior
	if _prior.is_finite() and delta.length_squared()>4.:
		reset()
	var relative := Vector2.ZERO
	if wet:
		_field.flow = current
		_field.move_to(at)
		if _prior.is_finite():
			var speed := delta.length()/dt
			relative = delta/dt-current
			var axis := relative.normalized() if relative.length_squared()>.001 else Vector2.RIGHT
			var deep := smoothstep(.08,.68,depth)
			if _dry:
				if _fall>1. or speed>.36:
					_strike(at,axis,relative.length(),depth,_fall,horse)
				_stride = 0.
			elif speed>.17:
				_stride += delta.length()
				# In deeper water the torso displaces water continuously.
				# Hooves strike ahead of and behind the saddle in alternation.
				var pace := .94 if horse else lerpf(.78,.54,deep)
				if _stride>=pace:
					_stride = fmod(_stride,pace)
					_side = -_side
					var stride_axis := delta.normalized()
					var foot := at+stride_axis.orthogonal()*_side*(.26 if horse else .115+.087*deep)
					var along := (.62 if _serial%4<2 else -.63) if horse else .075+.064*deep
					var side := -_side*stride_axis.dot(axis)
					_strike(foot+stride_axis*(along-_stride),axis,relative.length(),depth,0.,horse,side)
		_fall = 0.
	else:
		_fall = maxf(0.,maxf(-vertical_speed,_fall-42.*dt))
	_prior = at
	_dry = not wet
	_upstream=relative
	_body_depth=smoothstep(.015,.51,depth) if wet else 0.
	var centre:=at-origin
	_body=Vector4(centre.x,centre.y,(.32 if horse else .14+.074*_body_depth) if wet else 0.,relative.length())
	# Return impulses have precedence over continuous pressure if
	# multiple drops land within the same fixed solver step.
	_advance_spray(dt,origin)
	if wet and depth>.08 and relative.length_squared()>.29:
		_pressure(dt,at,relative,relative.normalized(),delta.length()/dt,smoothstep(.08,.68,depth))

func _pressure(dt: float, at: Vector2, relative: Vector2, axis: Vector2, speed: float, deep: float) -> void:
	# In a stream even a stationary body parts the current. Shed
	# alternating disturbances downstream while leaving a still lake
	# entirely at rest once the last airborne drops have returned.
	var push := minf(1.,relative.length()*.16)*deep*dt
	_field.impact(at+axis*.31,.49,push*.86)
	_field.impact(at-axis*.21,.44,-push*.69)
	if speed>.5:
		# Split the bow pressure around a submerged torso instead
		# of emitting one centred bump behind every footstep.
		var shoulder:=axis.orthogonal()*(.25+.11*deep)
		var front:=at+axis*.17
		var thrust:=push*.57*smoothstep(.5,3.,speed)
		_field.impact(front-shoulder,.36,thrust)
		_field.impact(front+shoulder,.36,thrust)
	if speed<.5:
		_shed = fmod(_shed+relative.length()*dt*2.76,TAU)
		var lee := at-axis*.26+axis.orthogonal()*.22*sin(_shed)
		_field.impact(lee,.28,push*.64*cos(_shed))

func _advance_spray(dt: float, origin: Vector2) -> void:
	var bow:=_body_depth>.001 and _upstream.length_squared()>.36
	if _events.is_empty() and not bow and not visible: return
	for i in range(_events.size()-1,-1,-1):
		var e := _events[i]
		e.age += dt
		if e.age>maxf(1.12,2.*e.lift*1.04/GRAVITY+.4):
			_events.remove_at(i)
			continue
		# The three heaviest tips in the vertex shader follow these paths.
		# Use a single crossing test so lowering FPS cannot add more energy.
		while e.landed<3:
			var j := e.landed
			var t := 2.*e.lift*(.78+.13*j)/GRAVITY
			if t>e.age: break
			var ray := e.forward.rotated((1.14+.17*j)*(1. if j==1 else -1.)+e.seed*.67-.33)
			var target := e.at+ray*(e.width+(.52+.06*j)*e.lift*t)+(e.flow+e.forward*e.carry)*t
			if e.wall!=Vector4.ZERO:
				var angle:=e.forward.angle()
				target=e.at+rebound((target-e.at).rotated(-angle),e.wall).rotated(angle)
			if over_water(e.bed,(target-e.at).rotated(-e.forward.angle())):
				_field.impact(target,.17+.026*e.lift,-.0049*e.lift,true)
			e.landed += 1
		if multimesh:
			_walls[i]=e.wall
			_beds[i]=e.bed
			var pos := e.at-origin
			var basis := Basis(Vector3.UP,-e.forward.angle())
			var drift := e.flow.rotated(-e.forward.angle())
			multimesh.set_instance_transform(i,Transform3D(basis,Vector3(pos.x,0.,pos.y)))
			multimesh.set_instance_custom_data(i,Color(e.age,e.lift,e.carry,e.width))
			multimesh.set_instance_color(i,Color(drift.x,drift.y,e.seed,.5+.5*e.lateral))
	if multimesh:
		var count:=_events.size()
		if bow:
			var place:=Vector3(_body.x,0.,_body.y)
			multimesh.set_instance_transform(count,Transform3D(Basis(Vector3.UP,-_upstream.angle()),place))
			multimesh.set_instance_custom_data(count,Color(0.,_body_depth,_body.w,-_body.z))
			multimesh.set_instance_color(count,Color(0.,0.,.46,.5))
			_walls[count]=Vector4.ZERO
			_beds[count]=Vector3(0.,0.,1.)
			count+=1
		_mat.set_shader_parameter("origin",origin)
		_mat.set_shader_parameter("body_contact",_body)
		_mat.set_shader_parameter("walls",_walls)
		_mat.set_shader_parameter("beds",_beds)
		multimesh.visible_instance_count = count
		visible = count>0
