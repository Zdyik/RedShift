extends RefCounted
## Cross-sections for the opaque perimeter of one window. XY are fractions
## of a bay, depth is in metres from the backing glass. Exposed edges are
## folded or chamfered. The hidden back of each prism is omitted.
const SILL_TRAY:=5
const BRICK:=6
const STONE:=7
const PANEL:=8
const CAP:=9
const IRON:=10
const KEY:=11
const PIPE:=12
const CLIP:=13
const CAST_SILL:=14
const FLASHING:=15
const PRESSURE_CAP:=16

static func _quad(f,a:Vector3,b:Vector3,c:Vector3,d:Vector3,stock:int,variant:float) -> void:
	var n:=(b-a).cross(c-a).normalized()
	var k:int=f._pos.size()
	var cap:=stock==PRESSURE_CAP and n.z>.99
	var mid:=(a+d)*.5
	for p:Vector3 in [a,b,c,d]:
		f._pos.append(p)
		f._nor.append(n)
		# Centre the fastener on the folded face. All other faces keep
		# the original bay coordinates for the cladding atlas.
		f._uv.append(Vector2(p.x-mid.x,p.y-mid.y) if cap else Vector2(p.x+.5,.5-p.y))
		f._uv2.append(Vector2(stock,variant))
	f._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))

# The two top or bottom endpoints can be at different heights on the arch.
static func _block(f,stock:int,x0:float,x1:float,top:float,end_top:float,bottom:float,end_bottom:float,
		back:float,front:float,cut:float,variant:=0.) -> void:
	# Widen each arch stone at the extrados. The joints fan out towards
	# the springing instead of cutting vertically through the arch.
	var voussoir:=stock==STONE and absf(bottom-end_bottom)>.00001
	var key:=stock==KEY and bottom-top>.12
	var s:=.046 if voussoir or key else 0.
	var corners:=[Vector2(x0-.5,.5-bottom),Vector2(x1-.5,.5-end_bottom),
			Vector2((x1-.5)*(1.+s),.5-end_top),Vector2((x0-.5)*(1.+s),.5-top)]
	var inset:=[Vector2(cut,cut),Vector2(-cut,cut),Vector2(-cut,-cut),Vector2(cut,-cut)]
	if stock==BRICK:
		if x0==0.:
			inset[0].x=0.
			inset[3].x=0.
		if x1==1.:
			inset[1].x=0.
			inset[2].x=0.
	var a:=PackedVector3Array()
	var b:=PackedVector3Array()
	var c:=PackedVector3Array()
	for i in 4:
		var p:Vector2=corners[i]
		a.append(Vector3(p.x,p.y,back))
		b.append(Vector3(p.x,p.y,front-cut*3.5))
		c.append(Vector3(p.x+inset[i].x,p.y+inset[i].y,front))
	for i in 4:
		var j:=(i+1)%4
		if stock==BRICK and ((i==1 and x1==1.) or (i==3 and x0==0.)): continue
		_quad(f,a[i],a[j],b[i],b[j],stock,variant)
		_quad(f,b[i],b[j],c[i],c[j],stock,variant)
	_quad(f,c[0],c[1],c[3],c[2],stock,variant)

static func _slab(f,stock:int,x0:float,x1:float,y0:float,y1:float,z:float,relief:float,
		chamfer:=.002,variant:=0.) -> void:
	_block(f,stock,x0,x1,y0,y0,y1,y1,z-.008,z+relief,chamfer,variant)

# Follow water from the sloping bed down the nose, then back into a
# recessed drip groove. A vertical section is in storeys and metres.
const SECTION := [
	Vector2(-.001,-.066),Vector2(-.009,-.021),Vector2(-.014,.0),
	Vector2(-.032,.0),Vector2(-.037,-.014),Vector2(-.037,-.044),
	Vector2(-.027,-.054),Vector2(-.027,-.075),Vector2(-.034,-.089),
	Vector2(-.034,-.015),
]
const NORMALS := [Vector3(0.,1.,.03),Vector3(0.,1.,.09),Vector3.BACK,Vector3.BACK,
	Vector3.DOWN,Vector3(0.,-1.,-.36),Vector3(0.,-1.,-.18),Vector3(0.,-1.,.18),
	Vector3(0.,-1.,.32),Vector3.DOWN]
const EXPOSURE := [.0,.85,1.,.68,.3,.0,-.95,-.95,-.51,-.23]

static func _sill_piece(f,stock:int,a:float,b:float,y:float,z:float,throw_m:float,index:int) -> void:
	var n:=SECTION.size()
	var first:int=f._pos.size()
	var path:=PackedVector2Array()
	for i in n:
		var pt:Vector2=SECTION[i]
		if i!=0 and i!=n-1:pt.y+=throw_m
		if stock==FLASHING:pt.x*=.79
		path.append(pt)
	var shoulder:=lerpf(a,b,.36+.197*sin(1.32*index))
	var taper:=.0033 if stock==CAST_SILL else .0021
	# A small loss of material along a single portion of the upper arris.
	# The profile stays straight at the bed and in the gutter.
	var cuts:=[a,a+taper,shoulder-.028,shoulder,shoulder+.016,b-taper,b]
	for station in cuts.size():
		var end:=station==0 or station==cuts.size()-1
		var x:float=cuts[station]
		for i in n:
			var p:=path[i]
			var normal:Vector3=NORMALS[i]
			if end:
				p.x=lerpf(p.x,-.018,.13)
				p.y-=.012
				normal.x=signf(x-(a+b)*.5)*.64
			if station==3 and i in [1,2]:
				var bite:=.011 if stock==CAST_SILL else .0037
				p.x-=bite*.19
				p.y-=bite
				normal.x=.18
			f._pos.append(Vector3(x-.5,.5-y+p.x,z+p.y))
			f._nor.append(normal.normalized())
			f._uv.append(Vector2(minf(x-a,b-x),EXPOSURE[i]))
			f._uv2.append(Vector2(stock,index))
		if station==0:continue
		for i in n-1:
			var k:=first+n*(station-1)+i
			f._idx.append_array([k,k+n,k+1,k+1,k+n,k+n+1])
	# Cap both cut ends separately so a raking view sees a solid return.
	var cap:=Geometry2D.triangulate_polygon(path)
	for side in 2:
		var offset:int=f._pos.size()
		var start:=first+side*(cuts.size()-1)*n
		for i in n:
			f._pos.append(f._pos[start+i])
			f._nor.append(Vector3.RIGHT if side else Vector3.LEFT)
			f._uv.append(Vector2(.0,-.23))
			f._uv2.append(Vector2(stock,index))
		for j in range(0,cap.size(),3):
			f._idx.append_array([offset+cap[j],offset+cap[j+1+side],offset+cap[j+2-side]])

static func _sill(f,kit:int,r:Vector4,z:float) -> void:
	var stone:=kit in [1,3,4,5]
	var wide:=kit==6
	var side:=.007 if wide else (.013 if kit==1 else .023)
	var left:=r.x-side
	var right:=r.y+side
	var length:=right-left
	var throw_m:float=[.109,.155,.105,.134,.127,.151,.102][kit]
	var pieces:=1 if wide else (3 if kit==1 else 2)
	for i in pieces:
		var a:=left+length*i/pieces+.0018
		var b:=left+length*(i+1)/pieces-.0018
		var step:=.006*sin(2.1*i+.77*kit)
		_sill_piece(f,CAST_SILL if stone else FLASHING,a,b,r.w,z,throw_m+step,i)
	# Raised side dams stop just outside the opening. Span the shadow
	# gap between stones with a setback continuous metal tray.
	_slab(f,SILL_TRAY,left,right,r.w+.019,r.w+.043,z,throw_m*.58,.0011)
	# Only a small upstand on stone. Sheet ends fold behind the jamb.
	if stone:
		for x in [left,right]:
			_slab(f,CAP,x-.004,x+.004,r.w+.001,r.w+.029,z,throw_m-.009,.0014)
	else:
		_slab(f,CAP,left,right,r.w+.03,r.w+.037,z,throw_m-.03,.0012)

# Independent lintel stones or folded sheet cassettes with recessed ends.
static func _course(f,stock:int,a:float,b:float,top:float,bottom:float,z:float,depth:float,count:int) -> void:
	var cast:=stock==STONE
	for i in count:
		var left:=lerpf(a,b,float(i)/count)+.0018
		var right:=lerpf(a,b,float(i+1)/count)-.0018
		var key:=i+floori(top*23.)
		var proud:=depth+(.012 if cast else .006)*cos(key*3.16+.37)
		var bevel:=(.0046 if cast else .0022)*(.92+.18*sin(key*4.5))
		_slab(f,stock,left,right,top,bottom,z,proud,bevel,key)

# Saddle over a butt joint. The foot wraps the seam before the narrower
# pressure plate, with a short free end to catch light below the screw.
static func _saddle(f,x:float,w:float,y:float,z:float) -> void:
	_slab(f,IRON,x-w,x+w,y-.021,y+.021,z,.082,.0021)
	_slab(f,PRESSURE_CAP,x-w*.87,x+w*.87,y-.019,y+.013,z+.06,.049,.0029)

static func _arch(f,r:Vector4,z:float) -> void:
	# Stone voussoirs sit immediately above the arched glazing rebate.
	# Vary their projection slightly, leave a deeper central keystone.
	var span:=r.y-r.x
	for i in 17:
		var x0:=r.x-.02+(span+.04)*float(i)/17.+.00095
		var x1:=r.x-.02+(span+.04)*float(i+1)/17.-.00095
		var y0:=r.z-.014+.132*pow(absf(2.*(x0-r.x)/span-1.),2.35)
		var y1:=r.z-.014+.132*pow(absf(2.*(x1-r.x)/span-1.),2.35)
		var height:=.081 if i==8 else .069
		var proud:=.089 if i==8 else .061+.006*sin(PI*i/16.)+.004*cos(i*1.47)
		_block(f,KEY if i==8 else STONE,x0,x1,y0-height,y1-height,y0,y1,z-.007,z+proud,.002,i)

static func _drain(f,z:float) -> void:
	# Reserve the same shaft on all storeys. Clamps reach the masonry.
	var at:=Vector3(-.452,0.,z+.137)
	f.pivot=Vector2(PIPE,0.)
	var restore:Transform3D=f.at
	f.at=Transform3D(Basis.from_scale(Vector3(1./5.3,1.,1.)),at)
	f.rod(Vector3.DOWN*.5,Vector3.UP*.5,.064,.064,12,false)
	f.pivot=Vector2(CLIP,0.)
	for y in [-.27,.315]:
		f.rod(Vector3.UP*(y-.009),Vector3.UP*(y+.009),.079,.079,12)
		f.box(Vector3(0.,y,-.048),Vector3(.18,.014,.147))
		f.box(Vector3(0.,y,-.081),Vector3(.253,.046,.054))
	f.at=restore
	f.pivot=Vector2.ZERO

static func _masonry(f,kit:int,r:Vector4,z:float) -> void:
	var arch:=kit==5
	# Half piers meet at the shared seam. The brick coordinates continue
	# through the seam, unlike the independent window photographs.
	for x in [0.,1.]:
		var a:float=.0 if x==0. else r.y+.02
		var b:float=r.x-.02 if x==0. else 1.
		_slab(f,BRICK,a,b,0.,1.,z,.043)
		var jamb:float=b-.011 if x==0. else a+.011
		_slab(f,IRON,jamb-.004,jamb+.004,.285 if arch else r.z,r.w-.002,z+.039,.026,.0013)
	var left:=r.x-.016
	var right:=r.y+.016
	if arch:
		_arch(f,r,z)
	else:
		_course(f,STONE,left,right,.001,r.z-.019,z,.052,3)
		_drain(f,z)
	_course(f,STONE,left,right,r.w+.027,.999,z,.046,3 if kit==1 else 2)

static func _hotel(f,r:Vector4,z:float) -> void:
	# Narrow bronze reveals in a continuous stone pier. No projecting
	# capitals or corbels at every storey.
	for x in [.062,.938]:
		for i in 4:
			_slab(f,STONE,x-.055,x+.055,i*.25+.002,(i+1)*.25-.002,z,.048+.004*sin(i*2.1),.003,i)
		_slab(f,IRON,x-.011,x+.011,.0,1.,z+.041,.017)
		_slab(f,CAP,x-.004,x+.004,.003,.997,z+.054,.011,.0012)
	_course(f,STONE,.109,.891,.016,r.z-.019,z,.048,3)
	_course(f,STONE,.108,.892,.914,.999,z,.047,3)
	_slab(f,KEY,.464,.536,.924,.962,z+.041,.022,.002)

static func _curtain(f,kit:int,r:Vector4,z:float) -> void:
	var concrete:=kit==4
	var wall:=STONE if concrete else PANEL
	var bar:=.013 if kit==6 else .019
	var a:=bar+.002
	var b:=1.-a
	var pieces:=1 if kit==6 else (3 if concrete else 2)
	_course(f,wall,a,b,.001,r.z-.018,z,.036,pieces)
	_course(f,wall,a,b,r.w+.025,.998,z,.041,pieces)
	# A pressure plate runs through the stack. The backing and cap sit
	# inside the sill nose, with a single connector at the slab joint.
	for x:float in [0.,1.-bar]:
		_slab(f,IRON,x+.0006,x+bar-.0006,.0,1.,z,.048,.0015)
		var axis:=x+bar*.5
		_slab(f,CAP,axis-.004,axis+.004,.003,.997,z+.042,.019,.0012)
		if kit!=6:_saddle(f,axis,.008,r.w+.053,z-.018)

static func build(f,kit:int,opening:Vector4,z:float) -> void:
	if kit==1 or kit==5:_masonry(f,kit,opening,z)
	elif kit==3:_hotel(f,opening,z)
	else:_curtain(f,kit,opening,z)
	_sill(f,kit,opening,z)
