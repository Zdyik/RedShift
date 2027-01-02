extends RefCounted
## Stacked distributor and cross-city express. All section offsets, road
## stripes and barriers are in metres along the same sampled route as cars.
const Plan=preload("res://scripts/vesper/plan.gd")
const Roses=preload("res://scripts/vesper/bridge_roses.gd")
const Trunk=preload("res://scripts/vesper/motor_trunk.gd")
const Signs=preload("res://scripts/vesper/motor_wayfinding.gd")
const BraidFrame=preload("res://scripts/vesper/motor_braid_frame.gd")
const Link=preload("res://scripts/vesper/motor_link.gd")
const F=preload("res://scripts/relay_forge.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
const Type=preload("res://scripts/vesper/typecase.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GRAPHITE:=Color("24303b")
const EDGE:=Color("83939b")
const STEEL:=Color("46586a")
const IRON:=Color("313e47")
const SHELL:=Color("aeafa5")
const GLAZE:=Color("405f6a")
const REDOX:=Color("ae5234")
const GOLD:=Color("ffb260")
const CONCRETE:=3
const CLADDING:=4
const BELLY:=5
const BARRIER:=6
const PYLON:=7
const STEELWORK:=8
const STRAIGHT_DEPTH:=2.78
const COIL_DEPTH:=1.298
const CURVE_DEPTH:=2.05
const PORTAL_WIDTH:=1.59
const PORTAL_RUN:=3.38
const CYAN:=Color("56f9ff")
const ORANGE:=Color("ffa345")
const PINK:=Color("ff517e")
const LIME:=Color("abed76")
const TINT:=[CYAN,ORANGE,PINK,LIME]
const ROW:=192.
static var _decks:Dictionary={}
static var _shapes:Dictionary={}
static var _material:ShaderMaterial
static var _water:ShaderMaterial
static var _pools:Dictionary={}

static func build(b:Batch,c:Vector2i,lod:int):
	var ns:=Plan.express_x(c.x)
	var ew:=Plan.express_z(c.y)
	if not (ns or ew):return
	if not _material:
		_material=ShaderMaterial.new()
		_material.shader=preload("res://shaders/vesper/motor_stack.gdshader")
		_material.set_shader_parameter("lane_section",Vector4(Trunk.N_PITCH,Trunk.E_PITCH,Trunk.LINE_OFFSET,Trunk.LINE_HALF))
		_material.set_shader_parameter("tar",preload("res://assets/vesper/paving/asphalt_04_diff_2k.jpg"))
		_material.set_shader_parameter("binder",preload("res://assets/vesper/paving/asphalt_04_rough_2k.jpg"))
		_material.set_shader_parameter("wear",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
		_material.set_shader_parameter("mill",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		_material.set_shader_parameter("rolled",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		_material.set_shader_parameter("grit",preload("res://assets/vesper/paving/asphalt_04_nor_gl_2k.jpg"))
		_material.set_shader_parameter("formwork",preload("res://assets/vesper/wear/concrete_layers_02_diff_2k.jpg"))
		_material.set_shader_parameter("pores",preload("res://assets/vesper/wear/concrete_layers_02_nor_gl_2k.jpg"))
		_material.set_shader_parameter("rust",preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg"))
		_water=ShaderMaterial.new()
		_water.shader=preload("res://shaders/vesper/motor_stack_film.gdshader")
		_water.render_priority=-12
		_water.set_shader_parameter("binder",_material.get_shader_parameter("binder"))
		_water.set_shader_parameter("grit",_material.get_shader_parameter("grit"))
	var style:=Link.variant(c) if ns and ew else Plan.feeder(c)
	if ns:_mount(b,0,style,lod)
	var access:=Plan.transfer(c)
	if ew:_mount(b,1,access if access>=17 else style,lod)
	if style>=0:_mount(b,2,style,lod)
	var turn:=Plan.flyover(c)
	if ns:
		var lane:=(116 if style==1 else 16) if ew else maxi(turn,0)
		if Plan.braid(c):lane+=2000
		elif Plan.braid(c+Vector2i.DOWN):lane+=1000
		if Plan.braid(c+2*Vector2i.DOWN):lane+=10000
		if Plan.braid(c+Vector2i.UP):lane+=20000
		if Plan.refuge(c):lane+=40000
		_mount(b,5,lane,lod)
	if ew:
		var lane:=(115 if style==1 else 15) if ns else maxi(maxi(turn,access),0)
		if Plan.braid(c+Vector2i.LEFT):lane+=1000
		elif Plan.braid(c+2*Vector2i.RIGHT):lane+=2000
		if Plan.flyover(c+Vector2i.RIGHT)==16 or Plan.transfer(c+Vector2i.RIGHT)==17:lane+=10000
		if Plan.exchange(c+Vector2i.LEFT):lane+=20000
		_mount(b,6,lane,lod)
	if Plan.braid(c):
		_mount(b,7,19,lod)
		_mount(b,7,20,lod)
	if turn>=0:_mount(b,7,turn,lod)
	if access>=17:_mount(b,7,access,lod)
	if ew and c.x==Plan.LIMIT-1:_mount(b,8,0,lod)
	if ns and c.y==Plan.LIMIT-1:_mount(b,8,1,lod)
	if ew and c.x==-Plan.LIMIT:_mount(b,8,2,lod)
	if ns and c.y==-Plan.LIMIT:_mount(b,8,3,lod)
	if lod!=0:return
	Roses.new(c).express(b.root,ns,ew,style,access)
	Signs.build(b,c,style,access)

# Near an interchange the first ordinary straight can lie outside the
# detailed ring. Prepare these two reusable spans during arrival as well.
static func warm_straights(c:Vector2i):
	for axis in [5,6]:
		var key:=Vector3i(axis,0,0)
		if _decks.has(key):continue
		var present:=Plan.express_x(c.x) if axis==5 else Plan.express_z(c.y)
		if present:_trunk(key)

static func _mount(b:Batch,axis:int,style:int,lod:int):
	var key:=Vector3i(axis,style,lod)
	if not _decks.has(key):
		if axis==8:_coast(key)
		elif axis>=5:_trunk(key)
		else:_bake(key)
	var item:=Kit.mi(b.root,_decks[key],_material)
	item.name=["Northline","Crosstown","Transfer"][axis] if axis<5 else ["Meridian","Crosslink","Skyway","Quay"][axis-5]
	if lod>0:
		item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return
	var film:=Kit.mi(b.root,_pools[key],_water)
	film.name="Rain film"
	film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Godot culls by the instance centre, not its nearest vertex. Allow
	# for the 192 m segment before the shader's per-fragment fade.
	film.visibility_range_end=264.
	var body:=StaticBody3D.new()
	body.name=item.name+" deck"
	b.root.add_child(body)
	var id:=body.create_shape_owner(body)
	body.shape_owner_add_shape(id,_shapes[key])
	if axis==7 and style>=19:
		BraidFrame.solids(b,Trunk.path(style))
		return
	if axis==7:
		var path:Trunk=Trunk.path(style)
		for u:float in SPANS:
			if style==15 and u>.24 and u<.76:continue
			var p:=path.sample(path.length*u)
			b.solid(Vector3(p.x,(p.y-2.)*.5,p.z),Vector3(2.15,p.y-2.,2.15))
	elif axis>=5:return
	elif axis!=2:
		for d:float in [55.,137.]:
			for s:float in [-1.,1.]:
				var at:=Vector3(s*9.,Link.HIGH*.5,d) if axis==0 else Vector3(d,Link.LOW*.5,s*9.)
				var w:=PORTAL_WIDTH if axis==0 else PORTAL_RUN
				var dpth:=PORTAL_RUN if axis==0 else PORTAL_WIDTH
				b.solid(at,Vector3(w,at.y*2.,dpth))
	else:
		var link:Link=Link.path(style)
		for station in _support_stations(link):
			var top:=link.sample(station)
			b.solid(Vector3(top.x,(top.y-1.25)*.5,top.z),Vector3(2.15,top.y-1.25,2.15))

static func _support_stations(link:Link)->Array[float]:
	var pillars:Array[float]=[]
	if link.turns==0:
		for t:float in [.31,.5,.69]:pillars.append(t*link.length)
	else:
		# Support the lowest complete turn. Higher turns rest on the
		# outriggers at the rim, leaving both directions below unobstructed.
		for j in 8:
			var a:=TAU*(.04+float(j)/8.)
			var end_turn:=roundi((.25+link.turns-a/TAU)*152.)
			var index:=end_turn+ceili((ROW-Link.CORE)/2.)
			if link.style>=3:
				# Street ramps climb from the first turn, express ramps descend.
				index=51+posmod(end_turn,152)
				if link.style==4:index=link.points.size()-1-index
				# Leave the throat open between the last two supports.
				var pt:=link.points[index]
				if minf(pt.x,ROW-pt.x)<16. and pt.z>60.:continue
			pillars.append(link.arc[index])
	return pillars

static func _bake(key:Vector3i):
	var axis:=key.x
	var style:=key.y
	var lod:=key.z
	var f:=F.new()
	var ramp:=axis==2
	var link:Link=Link.path(style) if style>=0 and style<=4 else null
	var hue:Color=TINT[axis if not ramp else (3 if style==1 else 2)]
	var depth:=STRAIGHT_DEPTH if not ramp else (COIL_DEPTH if style==2 or style>=3 else CURVE_DEPTH)
	var pos:=PackedVector3Array()
	var sides:=PackedVector3Array()
	var dist:=PackedFloat32Array()
	var left:=PackedFloat32Array()
	var half:=Link.LIP if ramp else Link.WIDTH
	if ramp:
		var stride:int=[1,3,7][lod]
		for i in link.points.size():
			if i%stride!=0 and i<link.points.size()-1:continue
			pos.append(link.points[i])
			sides.append(link.rights[i])
			dist.append(link.arc[i])
			left.append(link.inside(i))
	else:
		var stride:int=[4,8,16][lod]
		for i in range(0,193,stride):
			pos.append(Vector3(0.,Link.HIGH,ROW-i) if axis==0 else Vector3(i,Link.LOW,0.))
			sides.append(X if axis==0 else Z)
			dist.append(i)
			left.append(-half)
	# Always build the contiguous road sheet first. The same triangles
	# form the walkable collider, without including lights or rail details.
	# Pack the diverge direction and aperture into the two unused finish
	# channels on the road. Only the side where the barrier opens is hatched.
	var wedge:=.0 if ramp or style<0 else (.3 if axis==0 or style==4 or style==18 else .8)
	f.paint(Color.WHITE,wedge,.12 if style>=17 else (.4 if style==1 else .8),0.,25 if ramp else 26)
	for i in pos.size():
		var up:=sides[i].cross(pos[mini(i+1,pos.size()-1)]-pos[maxi(i-1,0)]).normalized()
		var w:=left[i]
		f._v(pos[i]+sides[i]*w,up,Vector2(w,dist[i]),Vector2(half,w))
		f._v(pos[i]+sides[i]*half,up,Vector2(half,dist[i]),Vector2(half,w))
		if i>0:
			var k:=2*i-2
			if left[i-1]<half-.001:f._idx.append_array([k,k+2,k+1])
			if w<half-.001:f._idx.append_array([k+1,k+2,k+3])
	var collision:=PackedVector3Array()
	if lod==0:
		for idx in f._idx:collision.append(f._pos[idx])
		# Snapshot only the two-vertex road strip for the optional reflection
		# pass. Structure, cables and vehicles keep their normal depth writes.
		_pools[key]=Batch.near_mesh(f)
	var rails:=[false,false]
	for i in range(1,pos.size()):
		var a:=pos[i-1]
		var b:=pos[i]
		var r:=(sides[i-1]+sides[i]).normalized()
		var run:=(b-a).normalized()
		var up:=r.cross(run).normalized()
		var frame:=Basis(r,up,-run)
		var len:=a.distance_to(b)
		var mid:=(a+b)*.5
		var l:=(left[i-1]+left[i])*.5
		var ds:=dist[i]
		if half-l>.001:
			_girder(f,a,b,sides[i-1],sides[i],left[i-1],left[i],half,dist[i-1],ds,depth,lod)
			# Expansion diaphragms and cable trays sit inside the available
			# depth. The two-storey helix cannot lose any more headroom.
			if lod<2 and l<=-half+.001:
				var bay:=floori((ds+2.)/8.)
				var station:=8.*bay-2.
				if station>dist[i-1]:
					var blend:=inverse_lerp(dist[i-1],ds,station)
					var cross:=sides[i-1].lerp(sides[i],blend).normalized()
					var normal:=cross.cross(run).normalized()
					_frame(f,a.lerp(b,blend),Basis(cross,normal,cross.cross(normal)),half,depth,bay,ramp,lod)
		for s:float in [-1.,1.]:
			var present:=not (s<0 and ramp and l>-half+.001)
			if not ramp and s>0 and style>=0:
				var gap:float=ds-.5*len if axis==0 or style==4 or style==18 else ROW-ds+.5*len
				present=gap>=(24. if style>=17 else (42. if style==1 else 78.))
			var outer:=s*(half-.143)
			var aa:=a+sides[i-1]*outer
			var bb:=b+sides[i]*outer
			if ramp and style>=3 and maxf(aa.z,bb.z)>(142. if s>0. else 112.):present=false
			var rail:=0 if s<0 else 1
			if i>1 and present!=rails[rail]:
				_guard_end(f,aa,sides[i-1],s,present,lod)
			rails[rail]=present
			if not present:continue
			_parapet(f,aa,bb,s,hue,lod,dist[i-1],ds,ramp,sides[i-1],sides[i])
			if lod==0:
				_guard_collision(collision,aa,bb,s,sides[i-1],sides[i])
				if (not ramp and i%6==3 and s<0.) or (ramp and i%14==3 and s>0 and style<3 and (link.turns==0 or mid.y>Link.LOW+(8. if link.turns==2 else 3.))):
					_lamp(f,mid+r*(s*(half-.16)),frame,s,hue)
	if lod==0:
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(collision)
		_shapes[key]=shape
	if not ramp:
		for d:float in [55.,137.]:
			var top:=Vector3(0,Link.HIGH,d) if axis==0 else Vector3(d,Link.LOW,0.)
			_portal(f,top,sides[0],hue,lod)
	else:
		for station in _support_stations(link):_pier(f,station,hue,lod,link,depth)
		if link.turns>0 and style<3:_stays(f,link,hue,lod)
	_decks[key]=Batch.near_mesh(f)

# Primary one-way structures. The two halves have separate girders, a
# daylight slot, different traffic signs and independent barrier apertures.
class Carriage:
	var pos:=PackedVector3Array()
	var side:=PackedVector3Array()
	var dist:=PackedFloat32Array()
	var left:=PackedFloat32Array()
	var half:float
	var gap:=0
	var throat:=.0
	var bay:=false
	var exit_lane:=false
	var shift:=.0
	var part:int

	func widen(i:int)->float:
		return Trunk.bay_width(dist[i]) if bay else .0

	# A parked vehicle sits on the same sloped surface that receives the
	# rain film. Crossfall starts outside the paint and eases to zero at
	# the block seams. At full width the paved strip falls 2% outwards.
	func drop(i:int)->float:
		var apron:=half-shift-Trunk.N_PITCH-Trunk.LINE_OFFSET-Trunk.LINE_HALF
		return widen(i)*(.02*(Trunk.BAY_EXTRA+apron)/Trunk.BAY_EXTRA)

	func _bay_surface(f:F,base:int):
		var border:=Trunk.N_PITCH+Trunk.LINE_OFFSET+Trunk.LINE_HALF-shift
		for i in pos.size():
			var add:=widen(i)
			var profile:=Vector2(half+add*.5,shift+add*.5)
			var slope:=drop(i)/(half+add-border)
			var normal:=(Y+side[i]*slope).normalized()
			for x:float in [-half,border,half+add]:
				var p:=pos[i]+side[i]*x-Y*(maxf(.0,x-border)*slope)
				f._v(p,Y if x<=border else normal,Vector2(x-add*.5,dist[i]),profile)
			if i==0:continue
			for j in 2:
				var k:=base+3*i-3+j
				f._idx.append_array([k,k+3,k+1,k+1,k+3,k+4])

	func pavement(f:F):
		var base:=f._pos.size()
		# 640 m keeps even the longest crossover inside the UNORM range.
		f.paint(Color.WHITE,.31*gap,dist[-1]/640. if part==29 else throat/64.,12. if exit_lane else 0.,part)
		if bay:
			_bay_surface(f,base)
			return
		for i in pos.size():
			var up:=side[i].cross(pos[mini(i+1,pos.size()-1)]-pos[maxi(i-1,0)]).normalized()
			var w:=left[i]
			# A full deck stores the difference between the asphalt and
			# traffic centres. Ramps use this channel for their trimmed edge.
			var profile:=Vector2(half,w if part==29 else shift)
			f._v(pos[i]+side[i]*w,up,Vector2(w,dist[i]),profile)
			f._v(pos[i]+side[i]*half,up,Vector2(half,dist[i]),profile)
			if i==0:continue
			var k:=base+i*2-2
			if left[i-1]<half-.001:f._idx.append_array([k,k+2,k+1])
			if w<half-.001:f._idx.append_array([k+1,k+2,k+3])

# End loops use a single continuous carriageway per level. Offsetting
# the shared centreline recovers every lane in both directions.
static func _coast(key:Vector3i):
	var heading:=key.y
	var ns:=heading%2==1
	var lod:=key.z
	var upper:Trunk=Trunk.path(21+[5,10,7,13][heading])
	var lower:Trunk=Trunk.path(21+heading)
	var f:=F.new()
	var lanes:Array[Carriage]=[]
	for path:Trunk in [lower,upper]:
		var local:=path==lower
		var road:=Carriage.new()
		road.half=Link.LIP if local else Trunk.half_deck(ns)
		road.part=29 if local else (27 if ns else 28)
		road.shift=.0 if local else Trunk.deck_shift(ns)
		var mid:=.0 if local else road.shift+(.0 if ns else Trunk.E_PITCH*.5)
		for i in range(0,161,[1,2,4][lod]):
			road.pos.append(path.points[i]+path.rights[i]*mid)
			road.side.append(path.rights[i])
			road.dist.append(path.arc[i])
			# The lower deck starts as one undivided road. Bring the
			# median rails in only after the opposing lanes have separated.
			var inner:=-road.half
			if local and (i<16 or i>144):
				inner=maxf(inner,-absf((path.points[i]-path.points[0]).dot(path.rights[0])+Link.DRIVE))
			road.left.append(inner)
		road.pavement(f)
		lanes.append(road)
	var collision:=PackedVector3Array()
	if lod==0:
		for idx in f._idx:collision.append(f._pos[idx])
		_pools[key]=Batch.near_mesh(f)
	_structure(f,lanes[0],1.91,lod,collision,ORANGE)
	_structure(f,lanes[1],2. if ns else 1.52,lod,collision,CYAN)
	for i in [23,46,66,94,114,137]:
		var cross:=lower.rights[i]
		var basis:=Basis(cross,Y,cross.cross(Y))
		var lo:=lower.points[i]-Y*1.91
		var hi:=upper.points[i]+cross*(Trunk.deck_shift(ns)+(.0 if ns else Trunk.E_PITCH*.5))-Y*(2. if ns else 1.52)
		var sill:=hi-Y*.84
		var cap:=lo-Y*1.11
		var foot:=Vector3(lo.x,-4.,lo.z)
		f.paint(SHELL,.69,.04,0.,PYLON)
		f.bevel((foot+cap)*.5,Vector3(3.75,cap.y+4.,4.31),basis,.482)
		f.bevel(foot+Y*2.2,Vector3(6.91,6.4,7.38),basis,.38)
		f.bevel(cap+cross*1.44,Vector3(12.88,1.82,3.39),basis,.195)
		f.paint(STEEL,.45,.58,0.,STEELWORK)
		f.bevel(sill,Vector3(12.57,1.20,2.56),basis,.121)
		Support.bearing(f,lo,basis,.24,lod)
		for s:float in [-1.,1.]:
			var pivot:=lo+cross*(s*5.12+1.44)
			var height:=sill.y-cap.y
			f.paint(IRON,.43,.56,0.,STEELWORK)
			f.bevel(pivot+Y*(height*.5-1.11),Vector3(1.34,height,2.64),basis,.157)
			Support.bearing(f,hi+cross*s*(2.83 if ns else 1.76),basis,.27,lod)
			f.paint(REDOX,.41,.43,0.,STEELWORK)
			f.rod(cap+cross*s*4.82,cap+cross*s*1.33-Y*5.,.77,.81,10)
			if lod==0:
				f.paint(EDGE,.44,.57,0.,STEELWORK)
				for z:float in [-1.,1.]:
					f.box(pivot+Y*(height*.5-1.11)+basis.z*z*1.33,Vector3(.48,height-.45,.12),basis)
				f.paint(GOLD,.31,.12,1.65)
				f.box(sill+cross*s*6.3,Vector3(.17,.22,1.38),basis)
	if lod==0:
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(collision)
		_shapes[key]=shape
	_decks[key]=Batch.near_mesh(f)

const SPANS:=[.23,.41,.59,.77]
static func _trunk(key:Vector3i):
	var ns:=key.x==5
	var turn:=key.x==7
	var lod:=key.z
	var crossing:=turn and key.y>=19
	var depth:=(1.76 if crossing else 2.06) if turn else (2. if ns else 1.52)
	var hue:=ORANGE if turn else (CYAN if ns else LIME)
	var f:=F.new()
	var link:Trunk=Trunk.path(key.y) if turn else null
	var spans:Array[Carriage]=[]
	if turn:
		var road:=Carriage.new()
		road.half=Trunk.CROSS_LIP if crossing else Trunk.LIP
		road.part=29
		for i in link.points.size():
			# Preserve the diverge and merge, including the last station
			# if the curve has a non-integral number of distant spans.
			if i%[1,3,6][lod]!=0 and minf(link.arc[i],link.length-link.arc[i])>38.:continue
			var flare:=link.flare(i)
			road.pos.append(link.points[i]+link.rights[i]*flare)
			road.side.append(link.rights[i])
			road.left.append(link.inside(i)-flare)
			road.dist.append(link.arc[i])
		spans.append(road)
	else:
		for s:float in [1.,-1.]:
			var road:=Carriage.new()
			var run:=(Z if ns else X)*s
			var side:=run.cross(Y)
			var width:=Trunk.N_WIDTH if ns else Trunk.E_WIDTH
			road.half=Trunk.half_deck(ns)
			road.shift=Trunk.deck_shift(ns)
			road.part=27 if ns else 28
			var connector:=0
			if (s>0. and key.y%100==16) or (s<0. and key.y%100==15):
				road.gap=2 if ns else 1
				connector=key.y%100
			var mode:=key.y%10000
			var flags:=floori(key.y/10000.)
			road.bay=ns and (flags&4)!=0
			road.exit_lane=(flags & (1 if s>0. else 2))!=0
			if s>0. and mode in [17,18]:
				road.gap=mode-16
				connector=mode
			if (s>0. and mode>=1000 and mode<2000) or (s<0. and mode>=2000):
				road.gap=1 if ns else 2
				connector=19 if s>0. else 20
			if connector:road.throat=Trunk.path(connector).throat(road.gap==1)
			var start:=Y*(Trunk.HIGH if ns else Trunk.LOW)+side*(width-road.half)
			if s<0.:start-=run*ROW
			var step:int=4 if road.bay else [8,16,32][lod]
			var samples:=PackedFloat32Array()
			for i in range(0,193,step):samples.append(i)
			if connector:
				var nose:=road.throat if road.gap==1 else ROW-road.throat
				var at:=samples.bsearch(nose)
				if nose-samples[at-1]<.05:samples[at-1]=nose
				elif samples[at]-nose<.05:samples[at]=nose
				else:samples.insert(at,nose)
			for i in samples:
				road.pos.append(start+run*i)
				road.side.append(side)
				road.dist.append(i)
				road.left.append(-road.half)
			spans.append(road)
	for road in spans:road.pavement(f)
	var collision:=PackedVector3Array()
	if lod==0:
		for idx in f._idx:collision.append(f._pos[idx])
		_pools[key]=Batch.near_mesh(f)
	for road in spans:_structure(f,road,depth,lod,collision,hue)
	if crossing:
		BraidFrame.build(f,link,lod)
	elif turn:
		if key.y==15:_basket(f,link,lod)
		for u:float in SPANS:
			if key.y==15 and u>.24 and u<.76:continue
			var distance:=link.length*u
			_pier_head(f,distance,hue,lod,link.sample,link.rights[link.arc.bsearch(distance)],0,0,depth)
	else:
		for d:float in [55.,137.]:
			_upper_portal(f,d,ns,depth,lod,hue,key.y%1000>100 and d>100.,spans[0].bay)
	if lod==0:
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(collision)
		_shapes[key]=shape
	_decks[key]=Batch.near_mesh(f)

const Support=preload("res://scripts/vesper/motor_support.gd")

# Twin steel ribs follow a curved plan above the transfer mall. The only
# river-span piers sit directly below the four thrust shoes.
static func _basket(f:F,link:Trunk,lod:int):
	var cuts:=40 if lod<2 else 20
	var chords:=[PackedVector3Array(),PackedVector3Array()]
	var braced:=false
	var previous:=PackedVector3Array()
	for i in cuts+1:
		var t:=float(i)/cuts
		var station:=link.length*lerpf(.23,.77,t)
		var mid:=link.sample(station)
		var r:=link.rights[link.arc.bsearch(station)]
		var frame:=Basis(r,Y,r.cross(Y))
		var crown:=4.*t*(1.-t)
		var high:=mid+Y*(crown*30.-.82)
		var band:=3.84-crown*1.18
		if i>0 and i<cuts and i%(4 if lod<2 else 2)==0:
			f.paint(Color("916859"),.42,.61,0.,STEELWORK)
			var ties:=PackedVector3Array([high-r*band,high+r*band])
			f.rod(ties[0],ties[1],.269,.269,10,false)
			if not previous.is_empty():
				var j:=int(braced)
				f.paint(Color("864c39"),.49,.54,0.,STEELWORK)
				f.rod(previous[j],ties[1-j],.189,.189,8,false)
				if lod==0:
					for s:float in [-1.,1.]:
						var knuckle:=high+r*(s*(band-.667))
						f.paint(IRON,.41,.51,0.,STEELWORK)
						f.rod(knuckle-r*.201,knuckle+r*.201,.391,.371,10)
				braced=not braced
			previous=ties
			if lod==0:
				f.paint(IRON,.42,.48,0.,STEELWORK)
				f.box(high-Y*.272,Vector3(1.63,.36,.53),frame)
				f.paint(GOLD,.29,.22,1.61)
				f.box(high-Y*.445,Vector3(1.38,.071,.33),frame)
		for k in 2:
			var s:=1. if k==1 else -1.
			var root:=mid+r*(3.84*s)-Y*.82
			var p:=high+r*(band*s)
			chords[k].append(p)
			if i>0 and lod<2:
				var a:Vector3=chords[k][i-1]
				var axis:=(p-a).normalized()
				f.paint(Color("85503b"),.47,.56,0.,STEELWORK)
				f.rod(p,p-Y*1.04,.211,.211,8,false)
				if i%2==0:
					f.paint(IRON,.44,.61,0.,STEELWORK)
					f.rod(p-axis*.173,p+axis*.175,.699,.699,14,false)
				if lod==0:
					if i%2==0:
						f.paint(Color("ad8164"),.47,.49,0.,STEELWORK)
						f.rod(p-axis*.064,p+axis*.056,.716,.716,14,false)
					f.paint(Color("864a3a"),.48,.51,0.,STEELWORK)
					if i%2==0:f.rod(a,p-Y*1.016,.123,.123,6,false)
					else:f.rod(a-Y*1.016,p,.123,.123,6,false)
			if i==0 or i==cuts:
				f.paint(IRON,.43,.61,0.,STEELWORK)
				f.bevel(root,Vector3(1.83,2.42,3.19),frame,.17)
				if k==0:
					f.paint(STEEL,.48,.56,0.,STEELWORK)
					f.bevel(mid-Y*1.48,Vector3(9.59,1.77,3.66),frame,.12)
				if lod==0:
					for side:float in [-1.,1.]:
						var cover:=root+r*(side*.917)
						f.paint(REDOX,.42,.54,0.,STEELWORK)
						f.bevel(cover,Vector3(.124,1.867,2.578),frame,.045)
						f.paint(EDGE,.46,.55,0.,STEELWORK)
						f.rod(cover+r*side*.043,cover+r*side*.238,.473,.421,14)
				continue
			if i%(2 if lod<2 else 1)!=0:continue
			# A pair of clevises brackets each transverse floor beam.
			var shoe:=mid+r*(2.89*s)-Y*1.04
			f.paint(Color("95a8ae"),.42,.55,0.,STEELWORK)
			var upper:=p-Y*.994
			var cable:=(upper-shoe).normalized()
			f.rod(shoe,upper,.081,.081,8,false)
			f.paint(STEEL,.42,.51,0.,STEELWORK)
			f.box(mid+r*1.59*s-Y*1.18,Vector3(3.25,.54,.56),frame)
			f.rod(shoe,shoe+cable*1.32,.207,.121,9)
			if lod>0:continue
			f.paint(GRAPHITE,.45,.43,0.,STEELWORK)
			f.bevel(shoe,Vector3(.72,.76,.91),frame,.081)
			f.paint(REDOX,.42,.51,0.,STEELWORK)
			f.rod(shoe+r*.431,shoe-r*.431,.212,.212,9)
			f.paint(EDGE,.39,.55,0.,STEELWORK)
			f.rod(upper-cable*.928,upper,.146,.223,9)
			f.paint(REDOX,.42,.52,0.,STEELWORK)
			f.rod(shoe+cable*.811,shoe+cable*1.058,.189,.17,9,false)
			f.paint(GRAPHITE,.43,.53,0.,STEELWORK)
			f.rod(upper-cable*.899,upper-cable*.781,.171,.171,9,false)
	for chord:PackedVector3Array in chords:
		f.paint(Color("b85c38"),.45,.52,0.,STEELWORK)
		Support.rib(f,chord,.65,16 if lod<2 else 8)
		if lod==2:continue
		var lower:=PackedVector3Array()
		for point in chord:lower.append(point-Y*1.02)
		f.paint(Color("9a644b"),.44,.56,0.,STEELWORK)
		Support.rib(f,lower,.274,10)

static func _structure(f:F,road:Carriage,depth:float,lod:int,collision:PackedVector3Array,hue:Color):
	var h:=road.half
	var turn:=road.part==29
	var rails:=[false,false]
	for i in range(1,road.pos.size()):
		var a:=road.pos[i-1]
		var b:=road.pos[i]
		var u:=road.dist[i-1]
		var v:=road.dist[i]
		var r:=road.side[i-1]
		var t:=road.side[i]
		var across:=(r+t).normalized()
		var run:=(b-a).normalized()
		var frame:=Basis(across,across.cross(run).normalized(),-run)
		var l:=(road.left[i-1]+road.left[i])*.5
		var ea:=road.widen(i-1)
		var eb:=road.widen(i)
		var ya:=road.drop(i-1) if road.bay else .0
		var yb:=road.drop(i) if road.bay else .0
		if h-l>.001:
			var da:=r-Y*(ya/(h*2.+ea))
			var db:=t-Y*(yb/(h*2.+eb))
			_girder(f,a-r*h+da*(h+ea),b-t*h+db*(h+eb),da,db,road.left[i-1]-ea,road.left[i]-eb,h,u,v,depth,lod)
			var bay:=floori((v+2.)/16.)
			var at:=16.*bay-2.
			if lod<2 and at>u and l<=-h+.001:
				var u0:=(at-u)/(v-u)
				var extra:=lerpf(ea,eb,u0)*.5
				_frame(f,a.lerp(b,u0)+across*extra-Y*lerpf(ya,yb,u0)*.5,frame,h+extra,depth,bay,turn,lod)
		for s:float in [-1.,1.]:
			var active:=l<=-h+.001 if s<0. else true
			if s>0. and road.gap>0:
				active=u>=road.throat-.001 if road.gap==1 else v<=ROW-road.throat+.001
			var k:=int(s>0.)
			var p:=a+r*(s*(h-.143))
			var q:=b+t*(s*(h-.143))
			if s>0. and road.bay:
				p+=r*ea-Y*ya
				q+=t*eb-Y*yb
			if i>1 and rails[k]!=active:_guard_end(f,p,r,s,active,lod)
			rails[k]=active
			if not active:continue
			_parapet(f,p,q,s,hue,mini(lod+1,2) if s<0. else lod,u,v,turn,r,t)
			if lod!=0:continue
			_guard_collision(collision,p,q,s,r,t)
			var lamp:=floorf((v-20.)/32.)*32.+20.
			if road.part==27 and road.gap==1 and lamp>=78. and lamp<=118.:continue
			if s>0. and lamp>u and (not turn or minf(lamp,road.dist[-1]-lamp)>36.) and (road.dist[-1]<400. or lamp>362.):
				_lamp(f,p.lerp(q,(lamp-u)/(v-u)),frame,s,hue)

# The extensions land precisely on the two existing legs. Steel caps clear
# the local carriageway and deliver each web load to a separate bearing.
static func _upper_portal(f:F,d:float,ns:bool,depth:float,lod:int,hue:Color,inset:bool,bay:=false):
	var cross:=X if ns else Z
	var frame:=Basis(cross,Y,cross.cross(Y))
	var datum:=(Z if ns else X)*d
	var bearing:=datum+Y*((Trunk.HIGH if ns else Trunk.LOW)-depth)
	var bottom:=datum+Y*((Link.HIGH if ns else Link.LOW)-STRAIGHT_DEPTH-1.)
	var sill:=bearing-Y*(.91 if ns else .57)
	var height:=1.24 if ns else .71
	# At the second cap the lower ramp is still alongside the through
	# road. The regular pier passes outside it, the short bypass inside.
	var second:=d>100.
	var extra:=Trunk.bay_width(d) if bay else .0
	var width:=21.62+2.*extra if ns else (21.78 if second else 19.09)
	var curb:=Trunk.N_WIDTH+extra if ns else Trunk.E_WIDTH
	var half:=Trunk.half_deck(ns)+extra*.5
	var rib:=(half-1.46)*.66
	f.paint(Color("56636b"),.47,.52,0.,STEELWORK)
	f.bevel(sill,Vector3(width,height,2.52),frame,.11)
	for s:float in [-1.,1.]:
		var side:=cross*s
		# Mirrored slip roads pass on opposite sides of the same
		# east-west support. Use a narrower steel box in the median.
		var slot:=not ns and s>0. and not inset
		var radius:=6.55 if inset and s>0. else (9.24 if slot else (9.76 if second else 8.85))
		var shaft:=(bottom+sill)*.5+side*radius
		var span:=sill.y-bottom.y
		if slot:f.paint(STEEL,.44,.58,0.,STEELWORK)
		else:f.paint(SHELL,.7,.035,0.,PYLON)
		f.bevel(shaft,Vector3(.714 if slot else 1.43,span,2.79),frame,.118 if slot else .18)
		f.paint(IRON,.49,.48,0.,STEELWORK)
		f.bevel(sill+side*radius-Y*.42,Vector3(.81 if slot else 1.53,1.48,2.94),frame,.09)
		Support.knee(f,sill,frame,s,radius,ns,lod)
		for k:float in [-1.,1.]:
			var pad:=bearing+side*(curb-half+rib*k)
			Support.bearing(f,pad,frame,bearing.y-sill.y-height*.5,lod)
		if lod==2:continue
		f.paint(STEEL,.45,.42,0.,STEELWORK)
		f.box(sill+Y*(height*.46*s),Vector3(width+.09,.114,2.77),frame)
		for signum:float in [-1.,1.]:
			var out:=frame.z*signum
			f.paint(STEEL,.45,.42,0.,STEELWORK)
			f.box(shaft+out*1.39,Vector3(.77,span,.13),frame)
			f.paint(REDOX,.46,.55,0.,STEELWORK)
			f.box(shaft+out*1.46,Vector3(.45,span-.72,.062),frame)
			for j in 10:
				var at:=sill+side*(.54+float(j)*.986)+out*1.282
				f.paint(EDGE if j%3==0 else IRON,.48,.56,0.,STEELWORK)
				f.box(at,Vector3(.081,height*.88,.189),frame)
			var nest:=sill+side*3.24+out*1.38
			f.paint(IRON,.42,.59,0.,STEELWORK)
			f.box(nest,Vector3(1.62,.29,.32),frame)
			f.paint(hue.lerp(Color.WHITE,.54),.27,.11,1.56)
			f.box(nest+out*.16-Y*.069,Vector3(1.43,.086,.058),frame)

static func _stays(f:F,link:Link,hue:Color,lod:int):
	# The mast's tie collars are inside the loop. Cables never run through
	# the traffic envelope, even on the second winding of the spiral.
	for j in 16:
		var i:=ceili((ROW-Link.CORE)/2.)+roundi(152.*(float(j)+.43)/16.)
		var p:=link.points[i]
		var n:=(p-Vector3(Link.CORE,p.y,Link.CORE)).normalized()
		var side:=n.cross(Y)
		var anchor:=Vector3(Link.CORE,71.,Link.CORE)+n*9.5
		var toe:=p-n*3.33-Y*.832
		var frame:=Basis(n,Y,side)
		# Cantilever box crosses the inboard web. The toe and the mast
		# both receive paired sockets, with the latter embedded in the
		# 71 m drum at the same radius even at the most distant LOD.
		f.paint(IRON,.43,.55,0.,STEELWORK)
		f.box(toe+n*1.498,Vector3(3.535,.64,1.326),frame)
		f.paint(Color("895344"),.44,.54,0.,STEELWORK)
		f.box(toe,Vector3(.931,.877,1.611),frame)
		if lod<2:
			f.paint(STEEL,.45,.57,0.,STEELWORK)
			f.box(anchor+n*.815,Vector3(.887,1.743,2.835),frame)
			f.box(toe+n*1.441-Y*.318,Vector3(3.697,.097,1.489),frame)
			f.paint(EDGE,.41,.57,0.,STEELWORK)
			f.rod(toe-side*.877,toe+side*.877,.227,.241,10)
		for s:float in [-1.,1.]:
			var cable:=toe+side*.367*s
			var peak:=anchor+side*.86*s
			var axis:=(peak-cable).normalized()
			f.paint(Color("afbdc2"),.33,.36,0.,STEELWORK)
			f.rod(cable,peak,.13,.119,9 if lod==0 else 6,false)
			if lod==2:continue
			f.paint(GRAPHITE,.46,.49,0.,STEELWORK)
			f.rod(cable,cable+axis*4.34,.314,.244,10,false)
			f.rod(peak-axis*3.52,peak-axis*.383,.211,.334,10,false)
			f.paint(REDOX,.44,.51,0.,STEELWORK)
			f.rod(cable+axis*1.066,cable+axis*3.743,.323,.281,10,false)
			f.rod(peak-axis*3.296,peak-axis*1.739,.247,.307,10,false)
			if lod>0:continue
			# Two-piece guide tube, stainless collars and a replaceable
			# elastomer boot, with a short passive vibration damper below.
			f.paint(EDGE,.39,.61,0.,STEELWORK)
			f.rod(cable+axis*.822,cable+axis*1.139,.359,.357,12)
			f.rod(cable+axis*3.665,cable+axis*3.869,.314,.294,12)
			f.rod(peak-axis*3.621,peak-axis*3.451,.251,.251,10)
			f.paint(GRAPHITE,.56,.14,0.,STEELWORK)
			f.rod(cable+axis*4.248,cable+axis*4.867,.269,.151,12,false)
			f.paint(hue.lerp(Color("ffd397"),.84),.33,.18,.63)
			f.rod(cable+axis*3.969,cable+axis*4.069,.265,.261,10,false)
			var shoe:=toe+n*.437+side*(s*.622)
			var clamp:=cable+axis*2.511+side*(s*.274)
			var piston:=(clamp-shoe).normalized()
			f.paint(STEEL,.41,.49,0.,STEELWORK)
			f.rod(shoe,shoe+piston*1.389,.106,.093,7)
			f.paint(EDGE,.36,.65,0.,STEELWORK)
			f.rod(shoe+piston*1.296,clamp,.054,.054,7,false)
			f.rod(clamp-side*(s*.113),clamp+side*(s*.116),.094,.092,8)

static func _lamp(f:F,p:Vector3,basis:Basis,s:float,hue:Color):
	var arm:=-basis.x*s
	var post:=p-arm*.12
	# A cast socket outside the crash beam carries the flared mast.
	f.paint(IRON,.51,.39,0.,STEELWORK)
	f.bevel(post+Y*.845,Vector3(.31,.67,.382),basis,.046)
	f.paint(Color("899393"),.43,.53,0.,STEELWORK)
	f.rod(post+Y*1.15,post+Y*1.38,.173,.118,9)
	f.paint(Color("63737d"),.42,.49,0.,STEELWORK)
	f.rod(post+Y*1.31,post+Y*3.72,.11,.079,10)
	f.paint(GRAPHITE,.31,.66)
	f.rod(post+Y*1.29,post+Y*1.73,.124,.112,9)
	f.rod(post+Y*3.39,post+Y*3.76,.102,.097,9)
	f.paint(hue.lerp(Color.WHITE,.18),.23,.19,1.42)
	f.rod(post+Y*3.48,post+Y*3.61,.105,.105,9,false)
	# Bent tubular steel sweeps outwards into a cast luminaire. Retain
	# the projection centre of the road light pool at 1.66 m inboard.
	var a:=post+Y*3.69
	var b:=post+Y*4.31
	var c:=p+arm*.49+Y*4.67
	var d:=p+arm*1.12+Y*4.67
	f.paint(EDGE,.37,.61,0.,STEELWORK)
	var previous:=a
	for i in 6:
		var next:=a.bezier_interpolate(b,c,d,(i+1)/6.)
		var forward:=(next-previous).normalized()
		f.rod(previous-forward*.025,next+forward*.025,.093-i*.004,.089-i*.004,8,false)
		previous=next
	var head:=d+arm*.54
	var turn:=Basis(arm,Y,arm.cross(Y))
	f.paint(GRAPHITE,.42,.55,0.,STEELWORK)
	f.bevel(head,Vector3(1.54,.204,.436),turn,.082)
	f.rod(d-arm*.328,d-arm*.126,.096,.123,8)
	f.paint(EDGE,.33,.56)
	f.bevel(head+Y*.068,Vector3(1.50,.128,.421),turn,.047)
	for j in 5:
		f.box(head+arm*(.19+.059*j)+Y*.134,Vector3(.025,.076,.33),turn)
	f.paint(IRON,.29,.61)
	f.box(head+arm*.074-Y*.096,Vector3(1.216,.065,.361),turn)
	# The black baffles remain legible when the three optical cells bloom.
	for j in 3:
		var optic:=head+arm*(.074+.378*(j-1))-Y*.131
		f.paint(Color("ffc886"),.26,.36,.46)
		f.box(optic,Vector3(.355,.028,.288),turn)
		f.paint(Color("fff0cb"),.24,.09,2.88-.34*absf(j-1))
		f.panel(optic-Y*.017,Vector2(.305,.231),Basis(arm,arm.cross(Y),-Y))

# Four continuous charts around the deck. Each edge is projected on the
# actual normal at the station, not a chain of overlapping tangent boxes.
# UV.x is chainage. UV.y is local height, or distance across the soffit.
static func _skin(f:F,a:Vector3,b:Vector3,c:Vector3,d:Vector3,na:Vector3,nb:Vector3,u:float,v:float,y:float,z:float,s:float,section:=Vector2.ZERO):
	var k:=f._pos.size()
	f._v(a,na,Vector2(u,y),section)
	f._v(b,nb,Vector2(v,y),section)
	f._v(c,na,Vector2(u,z),section)
	f._v(d,nb,Vector2(v,z),section)
	if s>0.:
		f._idx.append_array([k,k+1,k+2,k+2,k+1,k+3])
	else:
		f._idx.append_array([k,k+2,k+1,k+2,k+3,k+1])

# Folded sections follow the very same stations as the slab. Keep the
# inner flange flush with the original clearance plane, even on a helix.
static func _fold(f:F,a:Vector3,b:Vector3,n:Vector3,m:Vector3,u:float,v:float,s:float,profile:PackedVector2Array):
	var along:=.0
	var up:=((n+m).cross(b-a)*s).normalized()
	for i in range(1,profile.size()):
		var l:=profile[i-1]
		var h:=profile[i]
		var edge:=h-l
		var na:=(up*edge.x-n*edge.y).normalized()
		var nb:=(up*edge.x-m*edge.y).normalized()
		var step:=edge.length()
		_skin(f,a+n*l.x+Y*l.y,b+m*l.x+Y*l.y,a+n*h.x+Y*h.y,b+m*h.x+Y*h.y,na,nb,u,v,along,along+step,s)
		along+=step

static func _girder(f:F,a:Vector3,b:Vector3,r:Vector3,t:Vector3,left_a:float,left_b:float,h:float,u:float,v:float,depth:float,lod:int):
	var ca:=a+r*((h+left_a)*.5)
	var cb:=b+t*((h+left_b)*.5)
	var wa:=(h-left_a)*.5
	var wb:=(h-left_b)*.5
	var seat:=.62 if h>3. else .45
	var taper:=.84 if h>3. else .49
	var up:=((r+t).cross(b-a)).normalized()
	var barrel:=h-seat-taper
	var web:=depth-.14
	var full:=minf(wa,wb)>h-.001
	# Old two-way box sections have 8 m diaphragms. The directional
	# decks carry 16 m bays. Keep the pitch in the sign of the depth
	# and flag half-width merge webs without a transverse diaphragm.
	var local_box:=is_equal_approx(h,Link.WIDTH) or is_equal_approx(h,Link.LIP)
	var section:=Vector2(barrel if full else -barrel,depth if local_box else -depth)
	var under:=depth-.216
	for s:float in [-1.,1.]:
		var n:=r*s
		var m:=t*s
		var o:=ca+n*wa
		var p:=cb+m*wb
		var top_a:=o-Y*.37
		var top_b:=p-Y*.37
		var fa:=ca+n*maxf(0.,wa-seat-taper)
		var fb:=cb+m*maxf(0.,wb-seat-taper)
		f.paint(SHELL,.73,.04,0.,CONCRETE)
		_skin(f,o,p,top_a,top_b,n,m,u,v,0.,-.37,s)
		if lod<2:
			var x:=ca+n*maxf(0.,wa-seat)-Y*.37
			var y:=cb+m*maxf(0.,wb-seat)-Y*.37
			_skin(f,top_a,top_b,x,y,-up,-up,u,v,-.37,-.37-seat,s)
			top_a=x
			top_b=y
			if full:
				# A rolled drip and the collector below the concrete nosing.
				f.paint(IRON,.43,.51,0.,10)
				_fold(f,o,p,n,m,u,v,s,[Vector2(-.012,-.36),Vector2(-.012,-.422),Vector2(-.06,-.449),Vector2(-.095,-.37)])
				f.paint(Color("897c6a") if s>0. else EDGE,.46,.53,0.,STEELWORK)
				f.rod(o-n*.218-Y*.482,p-m*.218-Y*.482,.102,.102,8,false)
		var slope:=(taper+(seat if lod==2 else 0.))/(web-.37)
		var nn:=(n-up*slope).normalized()
		var mm:=(m-up*slope).normalized()
		f.paint(Color("687a80") if local_box else Color("788381"),.54,.36,0.,CLADDING)
		_skin(f,top_a,top_b,fa-Y*web,fb-Y*web,nn,mm,u,v,-.37,-web,s,section)
		if full and lod==0 and depth>1.4:
			# A field splice between the diaphragms. Build on the sloping
			# web itself instead of stacking upright blocks on a bend.
			var station:=floorf((u-2.)/16.+1.)*16.+2.
			if station<=v:
				var t0:=(station-u)/(v-u)
				var center:=top_a.lerp(top_b,t0).lerp(fa.lerp(fb,t0)-Y*web,.5)
				var out:=nn.lerp(mm,t0).normalized()
				var vertical:=out.cross((b-a)*s).normalized()
				_web_splice(f,center,Basis(vertical.cross(out),vertical,out),
						Vector2(taper,web-.37).length(),int(station/16.))
		f.paint(Color("717771"),.62,.32,0.,BELLY)
		_skin(f,fa-Y*under,fb-Y*under,ca-Y*under,cb-Y*under,-up,-up,u,v,barrel*s,.0,s,section)
		# Continuous return around the inner chamber, including the gore.
		f.paint(IRON,.5,.42,0.,10)
		if lod==2:
			_skin(f,fa-Y*web,fb-Y*web,fa-Y*depth,fb-Y*depth,n,m,u,v,-web,-depth,s)
			continue
		_fold(f,fa,fb,n,m,u,v,s,[Vector2(0.,-web),Vector2(.112,-web),Vector2(.112,.027-depth),Vector2(.084,-depth),Vector2(-.126,-depth),Vector2(-.126,-under+.008)])
		if not full:continue
		# Twin stiffeners land directly on the portal's bearing pads.
		var runner:=barrel*.66
		f.paint(Color("596167"),.46,.51,0.,10)
		_fold(f,ca+n*runner,cb+m*runner,n,m,u,v,s,[Vector2(.04,-under),Vector2(.04,.066-depth),Vector2(.124,.066-depth),Vector2(.124,.0-depth),Vector2(-.124,.0-depth),Vector2(-.124,.066-depth),Vector2(-.04,.066-depth),Vector2(-.04,-under)])
		if barrel>2. and lod==0:
			# Pressed hat channels run inside the original clearance depth.
			# Their flared returns cast a narrow contact line onto the sheet.
			var rib:=barrel*.181
			f.paint(Color("697b83"),.431,.517,0.,10)
			_fold(f,ca+n*rib,cb+m*rib,n,m,u,v,s,[
				Vector2(.174,-under),Vector2(.107,-under-.026),Vector2(.071,-under-.124),
				Vector2(-.071,-under-.124),Vector2(-.107,-under-.026),Vector2(-.174,-under)])
	if full and lod==0:
		for j in 2:
			var offset:=barrel*.38+.194*j
			f.paint(Color("a76b46") if j==0 else EDGE,.42,.58,0.,STEELWORK)
			f.rod(ca+r*offset-Y*(depth-.105),cb+t*offset-Y*(depth-.105),.085-.024*j,.085-.024*j,8,false)

static func _web_splice(f:F,center:Vector3,axis:Basis,length:float,number:int):
	# Double shear plates, retained hex heads and a zinc primer return.
	# The smaller fasteners are shaded on the metric face of each plate.
	var plate_h:=length-.213
	f.paint(GRAPHITE,.52,.43,0.,STEELWORK)
	f.box(center+axis.z*.009,Vector3(.812,plate_h+.047,.059),axis)
	f.paint(Color("aa7351") if number%3==1 else Color("899599"),.47,.54,0.,11)
	f.box(center+axis.z*.049,Vector3(.759,plate_h,.039),axis)
	var bearing:=Basis(axis.x,axis.z,-axis.y)
	f.paint(Color("bdafa0"),.38,.64,0.,STEELWORK)
	for sx:float in [-1.,1.]:
		for sy:float in [-1.,1.]:
			_guard_bolt(f,center+axis*Vector3(.295*sx,(plate_h*.5-.093)*sy,.068),bearing)

# A diaphragm at station pitch*k-2. The primary stacks use double
# the pitch of the lower carriers, including on their curved portions.
static func _frame(f:F,p:Vector3,frame:Basis,h:float,depth:float,bay:int,ramp:bool,lod:int):
	var span:=h-(.45 if ramp else .62)
	var taper:=.49 if ramp else .84
	var shallow:=depth<=COIL_DEPTH+.01
	var angle:=atan2(taper,depth-.51)
	var length:=Vector2(taper,depth-.51).length()
	var half:=span-taper
	var foot:=p-Y*depth
	for s:float in [-1.,1.]:
		var n:=frame.x*s
		var center:=p+n*(span-.5*taper)-Y*(.115+.5*depth)
		var turn:=frame*Basis(Z,-s*angle)
		var out:=turn.x*s
		f.paint(GRAPHITE,.56,.43,0.,STEELWORK)
		f.box(center+out*.049,Vector3(.19,length+.102,.137),turn)
		f.paint(Color("777b78"),.44,.5,0.,STEELWORK)
		f.box(center+out*.134,Vector3(.055,length+.08,.306),turn)
		var clamp:=p+n*(h-.218)-Y*.482
		f.paint(IRON,.53,.47,0.,STEELWORK)
		f.box(clamp+Y*.077,Vector3(.349,.14,.186),frame)
		if lod>0:continue
		f.paint(EDGE,.44,.57,0.,STEELWORK)
		f.rod(clamp-frame.z*.071,clamp+frame.z*.071,.128,.128,9)
		for end:float in [-1.,1.]:
			var plate:=center+out*.162+turn.y*(end*(length*.5-.124))
			f.paint(Color("744b38") if bay%4==2 else STEEL,.55,.45,0.,STEELWORK)
			f.box(plate,Vector3(.044,.288,.34),turn)
			f.paint(EDGE,.42,.61,0.,STEELWORK)
			for k:float in [-1.,1.]:
				f.rod(plate+turn.z*.097*k,plate+turn.z*.097*k+out*.056,.041,.039,6)
		if bay%3==1:
			f.paint(GRAPHITE,.41,.38,0.,STEELWORK)
			f.bevel(clamp-Y*.162,Vector3(.298,.14,.521),frame,.041)
			f.paint(GOLD,.29,.23,1.67)
			f.box(clamp-Y*.235,Vector3(.194,.027,.36),frame)
	var drop:=-.059 if shallow else .137
	f.paint(GRAPHITE,.51,.4,0.,STEELWORK)
	f.box(foot+Y*(.105-drop*.5),Vector3(2.*half+.144,.234+drop,.17),frame)
	f.paint(Color("626963"),.49,.49,0.,STEELWORK)
	f.box(foot+Y*(.048-drop),Vector3(2.*half+.387,.078,.329),frame)
	if lod>0:return
	for s:float in [-1.,1.]:
		var pad:=foot+frame.x*(s*half*.66)-Y*drop
		f.paint(IRON,.49,.49,0.,STEELWORK)
		f.box(pad+Y*.021,Vector3(.432,.064,.487),frame)
		f.paint(EDGE,.41,.55,0.,STEELWORK)
		for k:float in [-1.,1.]:
			var stud:=pad+frame.z*(k*.164)
			f.rod(stud,stud-Y*.053,.049,.049,6)
		if half>2. and bay%2==0:
			# Triangulated knee straps connect the diaphragm to the web
			# flange. Their lowest point stays inside the bearing plane.
			for k:float in [-1.,1.]:
				var a:=foot+frame.x*(s*half*.66)+frame.z*(k*.124)+Y*.046
				var b:=foot+frame.x*(s*(half-.071))+frame.z*(k*1.793)+Y*.089
				var along:=(b-a).normalized()
				var bar:=Basis(Y.cross(along).normalized(),Y,along).orthonormalized()
				f.paint(Color("71818a"),.424,.58,0.,STEELWORK)
				f.box((a+b)*.5,Vector3(.165,.093,a.distance_to(b)),bar)
				f.paint(IRON,.49,.51,0.,STEELWORK)
				f.box(b+Y*.017,Vector3(.265,.115,.326),frame)
				f.paint(EDGE,.44,.63,0.,STEELWORK)
				_guard_bolt(f,b-Y*.041,Basis(frame.x,-Y,-frame.z))
	if shallow:return
	if bay%2==1:
		_worklight(f,foot-Y*.181,frame)
	else:
		var hatch:=foot-frame.x*(half*.34)-frame.z*.84+Y*.185
		f.paint(GRAPHITE,.62,.28,0.,STEELWORK)
		f.box(hatch,Vector3(.87,.095,.954),frame)
		f.paint(Color("88847c"),.54,.48,0.,STEELWORK)
		f.bevel(hatch-Y*.063,Vector3(.771,.083,.886),frame,.031)
		f.paint(IRON,.57,.57,0.,STEELWORK)
		for j in 5:
			f.box(hatch-Y*.112+frame.z*(j*.089-.176),Vector3(.57,.037,.053),frame)

static func _worklight(f:F,center:Vector3,frame:Basis):
	f.paint(GRAPHITE,.43,.5,0.,STEELWORK)
	f.bevel(center,Vector3(1.72,.134,.385),frame,.045)
	f.paint(Color("ad8861"),.34,.53,0.,STEELWORK)
	f.box(center-Y*.061,Vector3(1.545,.043,.307),frame)
	for i in 3:
		var lens:=center-Y*.08+frame.x*(.491*(i-1))
		f.paint(Color("ff973d"),.3,.16,1.236)
		f.box(lens,Vector3(.465,.018,.224),frame)
		f.paint(Color("ffdda5"),.27,.09,4.26-.83*absf(i-1))
		f.box(lens-Y*.009,Vector3(.401,.009,.143),frame)
	# Bent wire guards straddle the diffuser without lowering the soffit.
	f.paint(Color("939994"),.31,.68,0.,STEELWORK)
	for dx:float in [-.731,-.246,.246,.731]:
		var strap:=center+frame.x*dx-Y*.095
		f.box(strap,Vector3(.018,.012,.337),frame)
	for dx:float in [-.792,.792]:
		var tab:=center+frame.x*dx-Y*.079
		f.paint(IRON,.49,.5,0.,STEELWORK)
		f.box(tab,Vector3(.107,.033,.289),frame)
		f.paint(EDGE,.36,.63,0.,STEELWORK)
		f.rod(tab-Y*.018,tab-Y*.032,.03,-1.,6)

static func _parapet(f:F,a:Vector3,b:Vector3,s:float,hue:Color,lod:int,u:float,v:float,ramp:bool,r0:Vector3,r1:Vector3):
	var back:=(a-b).normalized()
	var r:=Y.cross(back).normalized()
	var up:=back.cross(r)
	var n:=r*s
	var basis:=Basis(r,up,back)
	var from_side:=r0*s
	var to_side:=r1*s
	# Sweep the cast section in the deck's end planes. Adjacent spans
	# then share vertices on both the inside and outside of a bend.
	f.paint(SHELL,.71,.066,0.,BARRIER)
	if lod==2:
		_guard_fold(f,a,b,from_side,to_side,up,u,v,s,[
			Vector2(-.188,-.02),Vector2(-.083,.715),Vector2(.133,.715),Vector2(.143,-.05)])
		return
	_guard_fold(f,a,b,from_side,to_side,up,u,v,s,[
		Vector2(-.188,-.02),Vector2(-.174,.241),Vector2(-.121,.364),Vector2(-.094,.674),
		Vector2(-.063,.715),Vector2(.113,.715),Vector2(.149,.68),Vector2(.159,.04),Vector2(.133,-.063)])
	# Fold the runoff strip under the nose, returning into the fascia.
	f.paint(Color("657885"),.44,.52,0.,9)
	_guard_fold(f,a,b,from_side,to_side,up,u,v,s,[
		Vector2(.143,.112),Vector2(.223,.061),Vector2(.24,.023),Vector2(.24,-.143),
		Vector2(.198,-.216),Vector2(.139,-.226)])
	f.paint(Color("a5b2b6"),.335,.56,0.,9)
	_guard_tube(f,a,b,from_side,to_side,up,u,v,s,Vector2(.009,1.041),.081,10 if lod==0 else 6)
	if lod==0:
		f.paint(Color("6e7d85"),.41,.48,0.,9)
		_guard_tube(f,a,b,from_side,to_side,up,u,v,s,Vector2(.027,.846),.021,5)
		# Folded hem below the scupper. A shadow gap separates the zinc
		# sheet and the concrete face, even from the pavement below.
		f.paint(Color("8e9ca1"),.377,.6,0.,9)
		_guard_fold(f,a,b,from_side,to_side,up,u,v,s,[
			Vector2(.219,-.169),Vector2(.255,-.186),Vector2(.252,-.223),
			Vector2(.209,-.245),Vector2(.168,-.218)])
		for j in range(ceili((u-.48)/8.),ceili((v-.48)/8.)):
			var q:=a.lerp(b,(8.*j+.48-u)/(v-u))
			var clip:=q+n*.258-Y*.071
			f.paint(GRAPHITE,.47,.53,0.,STEELWORK)
			f.box(clip,Vector3(.057,.395,.269),basis)
			f.paint(Color("a17658") if j%4==2 else EDGE,.436,.581,0.,STEELWORK)
			f.box(clip+n*.033,Vector3(.039,.296,.151),basis)
			var bolt:=Basis(-back*s,n,-up)
			for dy:float in [-.092,.092]:_guard_bolt(f,clip+n*.052+up*dy,bolt)
	# Place support feet and optics by chainage, independent of tessellation.
	for i in range(ceili((u-2.)/4.),ceili((v-2.)/4.)):
		var p:=a.lerp(b,(4.*i+2.-u)/(v-u))
		var foot:=p+n*.023
		f.paint(STEEL,.45,.56,0.,STEELWORK)
		f.rod(foot+Y*.719,foot-n*.017+Y*1.033,.081,.056,7,false)
		if i%3==0:
			_guard_marker(f,p,basis,s,hue,lod)
		if lod!=0:continue
		# Cast foot, raised fixing bolts and a swaged sleeve at the joint.
		f.paint(IRON,.48,.53,0.,STEELWORK)
		f.box(foot+Y*.728,Vector3(.207,.048,.321),basis)
		f.paint(EDGE,.32,.58,0.,STEELWORK)
		for z:float in [-.119,.119]:
			_guard_bolt(f,foot+back*z+Y*.748,basis)
		if i%2==0:
			var collar:=p+n*.009+Y*1.041
			f.paint(Color("657079") if i%8 else Color("937460"),.41,.55,0.,STEELWORK)
			f.rod(collar-back*.088,collar+back*.088,.094,.094,9)
		# A peaked metal hood shields the three separate kerb lenses.
		var lamp:=p-n*.187+Y*.16
		var face:=Basis(back*s,up,-n)
		_guard_case(f,lamp,face,Vector3(.424,.136,.068))
		f.paint(EDGE,.39,.51,0.,STEELWORK)
		f.box(lamp+n*.019+up*.063,Vector3(.054,.019,.418),basis)
		for k in 3:
			f.paint(Color("ffe2ad"),.29,.15,1.85 if k==1 else 1.21)
			f.panel(lamp-n*.004+back*((k-1)*.117),Vector2(.101,.063),face)
		if ramp and s<0. and i%5==1:
			f.paint(GRAPHITE,.34,.35,0.,STEELWORK)
			f.bevel(p+Y*.924,Vector3(.184,.717,1.32),basis,.052)
			f.paint(GOLD,.29,.19,1.29)
			for dx:float in [-.26,.26]:
				var point:=p-n*.104+back*dx+Y*.906
				for dy:float in [-1.,1.]:f.rod(point-back*.133,point+back*.168+up*(dy*.237),.053,.053,5,false)

# Only close the exposed ends at a merge. Uninterrupted deck boundaries
# keep their shared cast face and tube silhouette.
static func _guard_collision(faces:PackedVector3Array,p:Vector3,q:Vector3,s:float,r:Vector3,t:Vector3):
	# Fit the collision plane to the inner toe of the cast base.
	var a:=p-r*(s*.187)
	var b:=q-t*(s*.187)
	var top:=Y*1.08
	faces.append_array([a,b,b+top,b+top,a+top,a])

static func _guard_end(f:F,p:Vector3,r:Vector3,s:float,starts:bool,lod:int):
	var face:=r if starts else -r
	var turn:=Basis(face,Y,face.cross(Y))
	var n:=r*s
	f.paint(STEEL,.46,.55,0.,STEELWORK)
	f.bevel(p+Y*.339,Vector3(.409,.811,.236),turn,.044)
	if lod==2:return
	f.paint(IRON,.45,.57,0.,STEELWORK)
	f.box(p+n*.192-Y*.074,Vector3(.127,.347,.165),turn)
	f.bevel(p+n*.012+Y*.873,Vector3(.181,.337,.221),turn,.026)
	var end:=p+n*.009+Y*1.041
	f.rod(end-turn.z*.133,end+turn.z*.099,.096,.093,10)
	f.paint(Color("e9a652"),.4,.16)
	for i in 3:
		f.panel(p+turn.z*.121+Y*(.148+i*.202),Vector2(.27,.091),turn*Basis(Z,-.36))

static func _guard_fold(f:F,a:Vector3,b:Vector3,n:Vector3,m:Vector3,up:Vector3,u:float,v:float,s:float,profile:Array):
	for j in range(1,profile.size()):
		var p:Vector2=profile[j-1]
		var q:Vector2=profile[j]
		var t:=(q-p).normalized()
		var top:=is_equal_approx(p.y,q.y)
		_skin(f,a+n*p.x+Y*p.y,b+m*p.x+Y*p.y,a+n*q.x+Y*q.y,b+m*q.x+Y*q.y,
			up*t.x-n*t.y,up*t.x-m*t.y,u,v,p.y+p.x if top else p.y,q.y+q.x if top else q.y,s)

static func _guard_tube(f:F,a:Vector3,b:Vector3,n:Vector3,m:Vector3,up:Vector3,u:float,v:float,s:float,axis:Vector2,radius:float,count:int):
	var start:=f._pos.size()
	for j in count:
		var direction:=Vector2.from_angle(-TAU*j/count)
		var point:=axis+radius*direction
		var vertical:=up*direction.y
		f._v(a+n*point.x+Y*point.y,n*direction.x+vertical,Vector2(u,point.y),Vector2.ZERO)
		f._v(b+m*point.x+Y*point.y,m*direction.x+vertical,Vector2(v,point.y),Vector2.ZERO)
	for j in count:
		var k:=start+j*2
		var l:=start+((j+1)%count)*2
		if s>0.:f._idx.append_array([k,k+1,l,l,k+1,l+1])
		else:f._idx.append_array([k,l,k+1,l,l+1,k+1])

# Common weatherproof castings for shoulder and exterior lamps. The
# tapered rear is embedded in the wall so only the lens side is capped.
static func _guard_case(f:F,p:Vector3,face:Basis,size:Vector3):
	var start:=f._pos.size()
	var h:=Vector2(size.x,size.y)*.5
	var cut:=h.y*.39
	var rim:=[Vector2(cut-h.x,-h.y),Vector2(h.x-cut,-h.y),Vector2(h.x,cut-h.y),Vector2(h.x,h.y-cut),
		Vector2(h.x-cut,h.y),Vector2(cut-h.x,h.y),Vector2(-h.x,h.y-cut),Vector2(-h.x,cut-h.y)]
	f.paint(STEEL,.43,.57,0.,STEELWORK)
	for j in 8:
		var v:Vector2=rim[j]
		var w:Vector2=v.sign()*(cut*.62)
		var normal:Vector2=(rim[(j+1)%8]-rim[j-1]).normalized()
		var n:=face*Vector3(normal.y,-normal.x,.34)
		f._v(p+face*Vector3(v.x+w.x,v.y+w.y,-size.z),n,v+w,h)
		f._v(p+face*Vector3(v.x,v.y,0.),n,v,h)
		var k:=start+j*2
		var l:=start+((j+1)%8)*2
		f._idx.append_array([k,k+1,l,l,k+1,l+1])
	f.paint(GRAPHITE,.45,.44,0.,STEELWORK)
	start=f._pos.size()
	for v:Vector2 in rim:f._v(p+face*Vector3(v.x,v.y,0.),face.z,v,h)
	for j in range(1,7):f._idx.append_array([start,start+j+1,start+j])

static func _guard_bolt(f:F,p:Vector3,basis:Basis):
	var start:=f._pos.size()
	for i in 6:
		var v:=Vector2.from_angle(TAU*i/6.)
		var n:=basis*Vector3(v.x,0.,-v.y)
		f._v(p+n*.024,n,Vector2(.024*i,0.),Vector2.ZERO)
		f._v(p+n*.024+basis.y*.029,n+basis.y*.23,Vector2(.024*i,.029),Vector2.ZERO)
		var k:=start+i*2
		var l:=start+((i+1)%6)*2
		f._idx.append_array([k,k+1,l,l,k+1,l+1])
	for i in range(1,5):f._idx.append_array([start+1,start+2*i+3,start+2*i+1])

static func _guard_marker(f:F,p:Vector3,basis:Basis,s:float,hue:Color,lod:int):
	var n:=basis.x*s
	var face:=Basis(-basis.z*s,basis.y,n)
	var lamp:=p+n*.356+Y*.34
	if lod==0:
		_guard_case(f,lamp+n*.022,face,Vector3(1.191,.236,.252))
		f.paint(EDGE,.37,.58,0.,STEELWORK)
		f.box(lamp-n*.019+basis.y*.111,Vector3(.162,.033,1.201),basis)
	else:
		f.paint(STEEL,.47,.49,0.,STEELWORK)
		f.box(lamp-n*.077,Vector3(.198,.27,1.214),basis)
	for k in 3:
		f.paint(hue.lerp(Color.WHITE,.29),.26,.21,1.94 if k==1 else 1.32)
		f.panel(lamp+n*.031+basis.z*((k-1)*.349),Vector2(.294,.1),face)

# Portal frame carried along the kerbs. The narrow dimension stays
# inside the original 2 m service strip. Depth runs along the traffic.
static func _portal(f:F,top:Vector3,across:Vector3,hue:Color,lod:int):
	var spin:=Basis(across,Y,across.cross(Y))
	var sill:=top-Y*(STRAIGHT_DEPTH+1.21)
	var slab:=Vector3(PORTAL_WIDTH,1.,PORTAL_RUN)
	f.paint(SHELL,.69,.07,0.,PYLON)
	# Widen the head only. The existing foot and its street collision
	# bounds stay clear of both ground lanes and the pavement.
	var second:=absf(top.dot(spin.z))>100.
	f.bevel(sill,Vector3(21.31 if second else 19.53,1.84,3.1),spin,.18)
	for s:float in [-1.,1.]:
		var side:=across*s
		# Set back the shaft and its jacket above the existing base shoe.
		var foot:=top+side*8.87-Y*top.y
		var neck:=foot+Y*sill.y
		var bearing:=sill+side*((Link.WIDTH-1.46)*.66)
		f.paint(SHELL,.67,.03,0.,PYLON)
		f.bevel((neck+foot)*.5,Vector3(1.49,neck.y,3.08),spin,.164)
		var base:=neck-Y*6.54
		var cap:=sill+side*3.88-Y*.35
		var angle:=spin*Basis(Z,s*atan2(8.87-3.88,6.19))
		f.bevel((base+cap)*.5,Vector3(1.32,base.distance_to(cap)+.41,2.46),angle,.12)
		Support.bearing(f,bearing+Y*1.21,spin,.29,lod)
		Support.portal_jackets(f,foot,neck,side,spin,lod)
		if lod==2:continue
		f.paint(IRON,.51,.41,0.,STEELWORK)
		f.bevel(foot+side*.13+Y*.823,slab*Vector3(1.,1.65,1.),spin,.124)
		f.box(neck-Y*1.76,Vector3(1.494,.686,3.18),spin)
		f.box(neck+Y*.031,Vector3(1.521,2.,3.31),spin)
		for d:float in [-1.,1.]:
			var p:=spin.z*d
			f.paint(REDOX,.48,.43,0.,STEELWORK)
			f.box((base+cap)*.5+p*1.229,Vector3(.69,base.distance_to(cap),.075),angle)
			f.paint(STEEL,.43,.63)
			f.box(foot+Y*(neck.y*.5)+p*1.53,Vector3(.54,neck.y,.115),spin)
			if lod>0:continue
			# Splice shoes and anchor heads on the inclined load path.
			for j:float in [.24,.72]:
				var strap:=base.lerp(cap,j)+p*1.273
				f.paint(Color("865342"),.56,.48,0.,STEELWORK)
				f.bevel(strap,Vector3(.784,.543,.107),angle,.037)
				f.paint(EDGE,.42,.63,0.,STEELWORK)
				for w:float in [-.254,.254]:
					for v:float in [-.143,.143]:
						var bolt:=strap+angle.x*w+angle.y*v+p*.045
						f.rod(bolt,bolt+p*.067,.062,.06,6)
			for h:float in [.63,1.24]:
				var marker:=foot+Y*h+p*1.771
				f.paint(GRAPHITE,.45,.51,0.,STEELWORK)
				f.box(marker,Vector3(1.206,.162,.053),spin)
				f.paint(GOLD,.4,.21,.47)
				for k in 3:
					f.box(marker+across*((k-1)*.38)+p*.029,Vector3(.329,.083,.018),spin)
			# A shadowed service recess and copper drain pipe run down the
			# street face of the shaft with a clamp at each casting joint.
			var recess:=foot-side*.759+p*.763
			f.paint(GRAPHITE,.61,.37)
			f.box(recess+Y*(neck.y*.5-3.36),Vector3(.083,neck.y-7.,.51),spin)
			var pipe:=recess-side*.14
			f.paint(Color("947b63"),.47,.54,0.,STEELWORK)
			f.rod(pipe+Y*1.16,pipe+Y*(neck.y-5.47),.123,.123,8)
			f.paint(IRON,.48,.49,0.,STEELWORK)
			f.rod(pipe+Y*1.27,pipe+Y*1.071,.142,.151,10)
			f.rod(pipe+Y*1.122,pipe+side*.236+Y*.921,.148,.135,10)
			f.paint(Color("8f694c"),.47,.48,0.,STEELWORK)
			f.rod(pipe+Y*1.203,pipe+Y*1.249,.158,.158,10)
			f.paint(EDGE,.39,.55)
			for h in range(2,int(neck.y-5.9),3):
				f.box(pipe+Y*h,Vector3(.298,.127,.349),spin)
			# Caged bearing access on the head beam. Keep the entire walk
			# below both decks even at a merge.
			var home:=sill+p*1.964
			f.paint(IRON,.53,.56,0.,STEELWORK)
			f.box(home+side*4.49-Y*.61,Vector3(9.,.119,.91),spin)
			f.paint(STEEL,.44,.56,0.,STEELWORK)
			f.box(home+side*4.49-Y*.582+p*.44,Vector3(9.,.21,.051),spin)
			f.paint(Color("b3936f"),.54,.56,0.,STEELWORK)
			var line:=home+side*.04-p*.297-Y*.28
			f.rod(line,line+side*8.96,.109,.109,8)
			for j in 6:
				var hanger:=home+side*(j*1.76+.08)+p*.411
				f.paint(IRON,.46,.53,0.,STEELWORK)
				f.rod(hanger-Y*.64,hanger+Y*.504,.05,.041,7,false)
				f.box(hanger-p*.405-Y*.722,Vector3(.136,.16,1.11),spin)
				f.box(hanger-p*.799-Y*.294,Vector3(.097,.77,.09),spin)
				f.paint(EDGE,.41,.56,0.,STEELWORK)
				f.rod(hanger-Y*.542,hanger-Y*.396,.083,.078,7)
				var loop:=hanger-p*.708-Y*.28
				f.rod(loop-side*.046,loop+side*.046,.138,.138,9)
			f.paint(Color("b5623d"),.46,.41,0.,STEELWORK)
			for h:float in [.49,-.03]:
				var start:=home+p*.422+Y*h
				f.rod(start,start+side*8.94,.057,.057,8)
				f.rod(start+side*8.94,start+side*8.94-p*.899,.057,.057,8)
			_worklight(f,home+side*4.625-Y*.728,spin)
		if lod>0:continue
		f.paint(hue.lerp(Color.WHITE,.27),.23,.12,1.36)
		f.box(foot-side*.769+Y*2.81,Vector3(.048,1.62,.18),spin)

static func _pier(f:F,station:float,hue:Color,lod:int,link:Link,depth:float):
	_pier_head(f,station,hue,lod,link.sample,link.rights[link.arc.bsearch(station)],link.style,link.turns,depth)

static func _pier_head(f:F,station:float,hue:Color,lod:int,sample_at:Callable,right:Vector3,style:int,turns:int,depth:float):
	var p:Vector3=sample_at.call(station)
	var core:=Vector3(137. if style==4 else 55.,p.y,55.)
	var rim:=(p-core).normalized()
	var run:=right.cross(-Y)
	if turns==0:rim=Y.cross(run)
	var tangent:=rim.cross(Y)
	var top:=p-Y*(depth-.063)
	var foot:=Vector3(p.x,.115,p.z)
	var plinth:=minf(1.14,top.y*.19)
	var seat:=Basis(rim,Y,tangent)
	var scale:=minf(1.,(top.y-.115)/6.)
	var flute:=minf((top.y-.115)*.69,2.55)
	var crown:=top-Y*(.53*scale)
	f.paint(SHELL,.72,.04,0.,PYLON)
	f.rod(foot,crown,1.088,1.006,18 if lod==0 else 12,false)
	# Bell-shaped flare supported by a steel hoop. The capital touches
	# a rectangular saddle, leaving both bearing shoes visible from below.
	if lod==2:
		f.rod(top-Y*flute,crown,1.04,1.59,12,false)
	else:
		f.turned(crown,[Vector2(1.014,-flute*.83),Vector2(1.128,-flute*.62),
				Vector2(1.279,-flute*.42),Vector2(1.648,-flute*.17),
				Vector2(1.704,-flute*.114),Vector2(1.704,0.),Vector2(.0,0.)],18,seat)
	Support.corbel(f,top,seat,depth,lod)
	Support.drum(f,foot,top,rim,plinth,lod)
	f.paint(GRAPHITE,.41,.4,0.,STEELWORK)
	f.rod(foot,foot+Y*plinth,1.159,1.162,18 if lod==0 else 12)
	if turns>0:
		# The next winding rests on the outside edge, with enough
		# clearance for the barrier, shoulders and both upper lanes.
		var bottom:=top+rim*3.48
		var cap:=Link.LOW if style>=3 else Link.HIGH
		var rise:=(cap-(4.636 if style>=3 else Link.LOW))/(float(turns)+.25)
		for i in turns:
			if p.y+rise*(i+1)>cap+.05:break
			var next:=bottom+Y*rise
			f.paint(IRON,.43,.62,0.,STEELWORK)
			f.box(bottom-rim*1.51,Vector3(3.94,.84,1.19),seat)
			f.box((bottom+next)*.5,Vector3(.91,rise,1.05),seat)
			f.box(next-rim*1.51+Y*.231,Vector3(3.94,.446,1.19),seat)
			if lod<2:
				f.paint(REDOX,.46,.46,0.,STEELWORK)
				f.box((bottom+next)*.5+rim*.455,Vector3(.126,rise-.69,.536),seat)
				f.paint(EDGE,.37,.55,0.,STEELWORK)
				f.box(bottom,Vector3(1.084,.3,1.287),seat)
				for signum:float in [-1.,1.]:
					f.box((bottom+next)*.5+tangent*(signum*.525),Vector3(1.029,rise,.084),seat)
					f.box(bottom-rim*1.49+Y*(signum*.39),Vector3(3.917,.092,1.328),seat)
				if lod==0:
					for j in 4:
						f.paint(STEEL,.46,.53,0.,STEELWORK)
						f.box(bottom.lerp(next,(j+.5)/4.),Vector3(1.023,.134,1.184),seat)
					f.paint(REDOX,.44,.52,0.,STEELWORK)
					f.box(next+rim*.474-Y*.357,Vector3(.166,.924,.728),seat)
					f.paint(EDGE,.38,.56,0.,STEELWORK)
					for step:float in [-.251,.251]:
						var lug:=next+rim*.511-Y*.357+tangent*step
						f.rod(lug,lug+rim*.136,.076,.069,6)
			bottom=next
	if lod==2:return
	# Hoop bolts seated against a continuous band around the capital.
	f.paint(GRAPHITE,.56,.19,0.,STEELWORK)
	f.rod(crown-Y*(.274*scale),crown,1.731,1.742,20,false)
	f.paint(Color("816854"),.43,.5,0.,STEELWORK)
	f.rod(crown-Y*(.277*scale),crown-Y*(.191*scale),1.756,1.764,20,false)
	if lod==0:
		f.paint(EDGE,.42,.52,0.,STEELWORK)
		for j in 12:
			var rad:=rim.rotated(Y,TAU*(j+.5)/12.)
			var lug:=crown+rad*1.697-Y*(.115*scale)
			f.rod(lug,lug+rad*.131,.069*scale,.066*scale,6)
	if top.y>9.:
		if lod==0:
			# Isolator cabinet and rain hood stand between the drain
			# risers, just outside the column's inspection band.
			var box:=foot+rim*1.089+Y*2.52
			var axes:=Basis(rim,Y,tangent)
			f.paint(IRON,.45,.66,0.,STEELWORK)
			f.bevel(box,Vector3(.367,1.203,.78),axes,.039)
			f.paint(EDGE,.44,.56,0.,STEELWORK)
			f.box(box+rim*.199,Vector3(.065,1.079,.704),axes)
			f.box(box+Y*.623+rim*.067,Vector3(.524,.089,.885),axes)
			f.paint(GRAPHITE,.45,.67)
			for h in 5:
				f.box(box+rim*.244+Y*(h*.061-.381),Vector3(.052,.031,.448),axes)
			f.box(box+rim*.24+Y*.295,Vector3(.048,.159,.451),axes)
			f.paint(GOLD,.26,.18,1.48)
			f.box(box+rim*.268+Y*.293-tangent*.081,Vector3(.021,.069,.198),axes)
			f.paint(Color("ffe6c8"),.29,.15,1.62)
			f.box(box+rim*.288+Y*.577,Vector3(.059,.033,.632),axes)
		var toe:=top-Y*4.32
		f.paint(IRON,.5,.49,0.,STEELWORK)
		f.rod(toe-Y*.298,toe+Y*.39,1.136,1.157,16)
		for s:float in [-1.,1.]:
			# Sample the real grade. Both struts used to terminate at the
			# same height, leaving a visible gap on the uphill side.
			var sign_along:=signf(run.dot(tangent))*s
			var joint:Vector3=sample_at.call(station+3.53*sign_along)-Y*depth
			var a:=toe+tangent*s*.963
			var b:=joint-Y*.192
			var axis:=(b-a).normalized()
			f.paint(STEEL,.48,.42,0.,STEELWORK)
			f.rod(a-axis*.14,b,.398,.279,12)
			f.paint(GRAPHITE,.52,.39,0.,STEELWORK)
			f.box(joint-Y*.063,Vector3(2.56,.219,.88),seat)
			f.paint(EDGE,.46,.57,0.,STEELWORK)
			f.box(joint-Y*.179,Vector3(2.67,.085,.947),seat)
			if lod==0:
				f.paint(Color("86614c"),.45,.53,0.,STEELWORK)
				f.rod(a+axis*.43,a+axis*.733,.438,.403,12)
				f.rod(b-axis*.542,b-axis*.238,.348,.391,12)
				f.paint(EDGE,.32,.64,0.,STEELWORK)
				f.rod(a+axis*.41,a+axis*.495,.457,.459,12)
				f.rod(b-axis*.265,b-axis*.168,.41,.407,12)
				f.rod(a+rim*.378,b+rim*.262,.055,.046,6)
				var pipe:=rim*.932+tangent*s*.648
				f.paint(Color("87706a"),.42,.46,0.,STEELWORK)
				f.rod(foot+pipe,top+pipe-Y*1.83,.112,.132,8)
				for h in range(2,int(top.y-2.),4):
					f.paint(GRAPHITE,.46,.55)
					f.rod(foot+pipe+Y*h,foot+pipe+Y*(h+.148),.171,.171,8)
	for h:float in [plinth,top.y-2.5]:
		if h<plinth+.8 and h!=plinth:continue
		f.paint(GRAPHITE,.33,.56)
		f.rod(foot+Y*(h-.24),foot+Y*(h+.225),1.185,1.164,14)
		f.paint(REDOX,.46,.36)
		f.rod(foot+Y*(h-.19),foot+Y*(h+.081),1.192,1.19,14)
		if lod==0:
			f.paint(hue.lerp(Color.WHITE,.31),.21,.28,.87)
			f.rod(foot+Y*(h+.089),foot+Y*(h+.134),1.186,1.182,14)
