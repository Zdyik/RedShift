extends RefCounted
## Vesper contacts. Ground-plane coordinates are world X,Z, with positive
## spin pointing down. All distances in metres, times in seconds, masses kg.
const Models=preload("res://scripts/vesper/motor_body.gd")
# Fictional laden masses in Models.NAMES order. Include passengers for
# the shuttle, insulated cargo on the chiller and tools on the service rig.
const MASS:=[1740.,1430.,2910.,2350.,2010.,1110.,3180.,1810.,1280.,
	1780.,1370.,1980.,2520.,3620.,3290.,1340.,2580.,905.]
const HUMAN:=78.
const SKIN:=.004

static func flat(v:Vector3)->Vector2:
	return Vector2(v.x,v.z)

static func space(v:Vector2,y:=0.)->Vector3:
	return Vector3(v.x,y,v.y)

class Hull:
	var kind:int
	var pos:Vector2
	var old:Vector2
	var right:Vector2
	var forward:Vector2
	var vel:Vector2
	var spin:=0.
	var inv_mass:float
	var inv_inertia:float
	var half:Vector2
	var height:float
	var hood:float
	var cab:Vector2
	var cab_height:float
	var freight:Vector4
	var base:float
	var slope:float

	func _init(model:int):
		kind=model
		var die:Vector4=Models.DIE[kind]
		half=Vector2(die.x,Models.size(kind).z*.5-.025)
		cab_height=die.w
		freight=Models.freight(kind)
		height=maxf(cab_height,freight.y)
		hood=die.z
		var glass:Vector4=Models.CAB[kind]
		cab=Vector2(-glass.w,-glass.x)
		inv_mass=1./MASS[kind]
		inv_inertia=3.*inv_mass/half.length_squared()

	func place(t:Transform3D,velocity:Vector2,omega:=0.):
		pos=Vector2(t.origin.x,t.origin.z)
		old=pos
		right=Vector2(t.basis.x.x,t.basis.x.z).normalized()
		forward=Vector2(right.y,-right.x)
		vel=velocity
		spin=omega
		base=t.origin.y
		slope=-t.basis.z.y

	func deck(p:Vector2)->float:
		return base+slope*(p-pos).dot(forward)

	func radius(n:Vector2)->float:
		return half.x*absf(n.dot(right))+half.y*absf(n.dot(forward))

	func point_velocity(at:Vector2)->Vector2:
		var r:=at-pos
		return vel+Vector2(-r.y,r.x)*spin

	func response(at:Vector2,n:Vector2)->float:
		var arm:=(at-pos).cross(n)
		return inv_mass+arm*arm*inv_inertia

	func push(at:Vector2,j:Vector2):
		vel+=j*inv_mass
		spin+=(at-pos).cross(j)*inv_inertia

	func kinetic()->float:
		return .5*(vel.length_squared()/inv_mass+spin*spin/inv_inertia)

class Contact:
	var n:Vector2
	var at:Vector2
	var depth:=0.
	var closing:=0.
	var joules:=0.
	var delta_v:=Vector3.ZERO
	var severity:=0.

# Swept SAT over one physics interval. The latest entering slab determines
# the contact normal. Resting pairs instead take the shallowest penetration.
static func overlap(a:Hull,b:Hull)->Contact:
	if b.pos.distance_squared_to(a.pos)>64. and b.old.distance_squared_to(a.old)>64.:return null
	var middle:=(a.pos+b.pos)*.5
	var dh:=b.deck(middle)-a.deck(middle)
	if dh>a.height-.09 or dh<.09-b.height:return null
	var d:=b.pos-a.pos
	var start:=b.old-a.old
	var enter:=0.
	var leave:=1.
	var depth:=INF
	var normal:=Vector2.ZERO
	var entry:=Vector2.ZERO
	for axis:Vector2 in [a.right,a.forward,b.right,b.forward]:
		var extent:=a.radius(axis)+b.radius(axis)
		var end:=d.dot(axis)
		var from:=start.dot(axis)
		var travel:=end-from
		var gap:=extent-absf(end)
		if gap<depth:
			depth=gap
			normal=axis if end>=0. else -axis
		if absf(travel)<.00001:
			if gap<0.:return null
			continue
		var first:=(-extent-from)/travel
		var last:=(extent-from)/travel
		if minf(first,last)>enter:
			enter=minf(first,last)
			entry=-axis if travel>0. else axis
		leave=minf(leave,maxf(first,last))
		if leave<enter:return null
	if enter>0.:
		normal=entry
		depth=a.radius(normal)+b.radius(normal)-d.dot(normal)
	var result:=Contact.new()
	result.depth=maxf(depth,0.)
	result.n=normal
	# Centre of the overlapping bumper intervals. An eccentric contact
	# produces a yaw impulse, a centred head-on contact produces none.
	var tangent:=Vector2(-normal.y,normal.x)
	var lo:=maxf(-a.radius(tangent),d.dot(tangent)-b.radius(tangent))
	var hi:=minf(a.radius(tangent),d.dot(tangent)+b.radius(tangent))
	result.at=a.pos+normal*(a.radius(normal)-.5*result.depth)+tangent*(lo+hi)*.5
	return result

static func restitution(speed:float)->float:
	# Suppress resting jitter. Above parking speeds more of the energy
	# is dissipated by permanent deformation rather than rebound.
	return smoothstep(.32,1.,speed)*lerpf(.36,.085,smoothstep(1.,10.,speed))

static func resolve(a:Hull,b:Hull,c:Contact):
	var n:=c.n
	var at:=c.at
	c.closing=(a.point_velocity(at)-b.point_velocity(at)).dot(n)
	if c.closing<=.001:return
	var before:=a.kinetic()+b.kinetic()
	var force:=(1.+restitution(c.closing))*c.closing/(a.response(at,n)+b.response(at,n))
	a.push(at,-n*force)
	b.push(at,n*force)
	var tangent:=Vector2(-n.y,n.x)
	var slip:=(a.point_velocity(at)-b.point_velocity(at)).dot(tangent)
	var drag:=clampf(slip/(a.response(at,tangent)+b.response(at,tangent)),-.31*force,.31*force)
	a.push(at,-tangent*drag)
	b.push(at,tangent*drag)
	c.joules=maxf(0.,before-a.kinetic()-b.kinetic())

# Sweep a round pedestrian footprint past the vehicle. The narrow cabin
# remains solid when a jump clears the hood. Test along relative travel,
# independent of camera culling and the 20 Hz route planner.
static func person(a:Hull,feet:Vector3,velocity:Vector3,dt:float,radius:=.32)->Contact:
	var start:=flat(feet)-a.old
	var travel:=flat(velocity)*dt-(a.pos-a.old)
	var count:=maxi(1,ceili(travel.length()/.14))
	var rel:=Vector2(start.dot(a.right),start.dot(a.forward))
	var step:=Vector2(travel.dot(a.right),travel.dot(a.forward))/count
	for k in count+1:
		var q:=rel+step*k
		var h:=feet.y+velocity.y*dt*k/count-a.base-q.y*a.slope
		if h>a.height-.025 or h< -1.55:continue
		var w:=a.half.x
		var span:=Vector2(-a.half.y,a.half.y)
		if h>a.hood-.025:
			w-=.13
			span=a.cab
			# The chiller body is taller than the cab, the service tool
			# lockers much lower. Use the nearest *occupied* upper volume.
			if h<=a.freight.y-.025:
				var box:=Vector2(-a.freight.w,-a.freight.z)
				var side:=a.freight.x
				var bay:=q.clamp(Vector2(-side,box.x),Vector2(side,box.y))
				var cabin:=q.clamp(Vector2(-w,span.x),Vector2(w,span.y))
				if h>a.cab_height-.025 or q.distance_squared_to(bay)<q.distance_squared_to(cabin):
					w=side
					span=box
		var foot:=q.clamp(Vector2(-w,span.x),Vector2(w,span.y))
		var sep:=q-foot
		var length:=sep.length()
		if length>radius+SKIN:continue
		var result:=Contact.new()
		if length>.0001:
			result.n=(a.right*sep.x+a.forward*sep.y)/length
		elif w-absf(q.x)<minf(q.y-span.x,span.y-q.y):
			result.n=a.right if q.x>=0. else -a.right
		else:result.n=a.forward if q.y>=(span.x+span.y)*.5 else -a.forward
		result.at=a.pos+a.right*foot.x+a.forward*foot.y
		result.depth=maxf(0.,radius-length)
		return result
	return null

static func strike(a:Hull,v:Vector3,c:Contact,mass:=HUMAN):
	var relative:=a.point_velocity(c.at)-flat(v)
	c.closing=relative.dot(c.n)
	var approach:=a.point_velocity(c.at).dot(c.n)
	# The character controller handles walking into a stopped vehicle.
	if approach<.35 or c.closing<=.25:return
	var front:=clampf(a.forward.dot(c.n),0.,1.)
	var blunt:=smoothstep(.75,1.12,a.hood)
	# A low front rotates a standing pedestrian over the bonnet. Model
	# that with an inclined effective normal; a flat van pushes forward.
	var lift:=front*lerpf(.40,.17,blunt)*smoothstep(1.8,9.,c.closing)
	var along:=sqrt(1.-lift*lift)
	var normal_speed:=maxf(0.,c.closing*along-v.y*lift)
	var inv:=1./mass+a.response(c.at,c.n)*along*along
	var j:=normal_speed*1.065/inv
	var before:=a.kinetic()+.5*mass*v.length_squared()
	a.push(c.at,-c.n*(j*along))
	var tangent:=Vector2(-c.n.y,c.n.x)
	var slip:=(a.point_velocity(c.at)-flat(v)).dot(tangent)
	var drag:=clampf(slip/(1./mass+a.response(c.at,tangent)),-.19*j,.19*j)
	a.push(c.at,-tangent*drag)
	c.delta_v=space(c.n*(j*along)+tangent*drag,j*lift)/mass
	c.severity=c.delta_v.length()*lerpf(1.,1.16,front*blunt)
	c.joules=maxf(0.,before-a.kinetic()-.5*mass*(v+c.delta_v).length_squared())
