extends RefCounted
## Four road wheels baked into the same draw as the body shell. UV2 is
## the spindle in car (y,z) for rolling surfaces, in metres. Calipers
## remain fixed to the upright. The contact prints use the glazing pass.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const TREAD:=9
const RIM:=10
const ROTOR:=11
const PRINT:=12
const SPILL:=13
const CALIPER:=21 # Steers with the front upright, never spins with the disc.
# Each die has its own rolling gear. Wheel-to-tyre radius ratio, openings,
# centre web, angular sweep, face metal, construction and wheel nuts.
# Zero nuts denotes the central lock. Covers conceal their fixings.
enum {CAST, SPLIT, PRESSED, AERO, DISH, TURBINE}
const STOCK:=[
	[.705,16,  .0,   .0,Color("a79991"),PRESSED,5], # Mica
	[.779, 5,.163, .178,Color("555e67"),SPLIT,0],   # Lancet
	[.615, 8,  .0,   .0,Color("808993"),PRESSED,6], # Packet
	[.560, 6,.172,   .0,Color("b08855"),SPLIT,6],   # Karst
	[.745,11,.137,-.217,Color("a0a8ad"),CAST,5],    # Vigil
	[.677, 4,.243, .141,Color("b7b0a5"),SPLIT,4],   # Pebble
	[.596, 6,.302,   .0,Color("676d71"),CAST,6],    # Trestle
	[.698, 7,.118,-.068,Color("919ba5"),SPLIT,5],   # Arden
	[.648,10,  .0,   .0,Color("b9b3a1"),PRESSED,4], # Nest
	[.685, 5,.438,   .0,Color("beb5ae"),DISH,5],    # Hatchet
	[.797, 5,.186, .421,Color("646a76"),SPLIT,0],   # Cirrus
	[.688, 5,.319,-.246,Color("636b71"),AERO,5],    # Brant
	[.708,12,.155, .192,Color("a3a9ac"),TURBINE,5], # Oriel
	[.591, 6,  .0,   .0,Color("94989b"),PRESSED,8], # Rime
	[.594, 7,  .0,   .0,Color("636261"),PRESSED,6], # Gantry
	[.718,14,.099,   .0,Color("d1cbba"),CAST,5],    # Fen
	[.739,16,.107,-.224,Color("b7b4ac"),TURBINE,5], # Regent
	[.645, 3,.427, .357,Color("b9b5aa"),AERO,4]]    # Pip
const BLACK:=Color("12181e")
const FONT=preload("res://assets/fonts/world/Rajdhani.ttf")
static var _badge:ImageTexture

## Letters are taken from the same stock as Vesper's transit lettering.
## A single atlas gives the roof lamps, registration plates and couriers
## their lettering, including vehicles that switch districts in motion.
static func badges()->ImageTexture:
	if _badge:return _badge
	const LETTERS:="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-"
	const SIZE:=Vector2i(88,0)
	var sheet:=Image.create_empty(512,480,false,Image.FORMAT_LA8)
	var server:=TextServerManager.get_primary_interface()
	var rid:RID=FONT.get_rids()[0]
	for i in LETTERS.length():
		var glyph:=server.font_get_glyph_index(rid,SIZE.x,LETTERS.unicode_at(i),0)
		FONT.render_glyph(0,SIZE,glyph)
		var page:=FONT.get_glyph_texture_idx(0,SIZE,glyph)
		var rect:=Rect2i(FONT.get_glyph_uv_rect(0,SIZE,glyph))
		var image:=FONT.get_texture_image(0,SIZE,page).get_region(rect)
		if image.get_width()>58:image.resize(58,image.get_height())
		image.convert(Image.FORMAT_LA8)
		var centre:=Vector2i(i%8,i/8)*Vector2i(64,96)+Vector2i(32,48)
		sheet.blit_rect(image,Rect2i(Vector2i.ZERO,image.get_size()),centre-image.get_size()/2)
	sheet.generate_mipmaps()
	_badge=ImageTexture.create_from_image(sheet)
	return _badge

static func add(f:F,glass:F,kind:int,front_z:float,rear_z:float,track_x:float,
		radius:float,width:float,distant:bool,length_m:=4.6,lamps:=Vector4(.6,.55,.6,.7))->void:
	var keep:=f.at
	var chart:=f.pivot
	for side:float in [-1.,1.]:
		for axle:float in [front_z,rear_z]:
			# Local +Y is always the outside of the rim.
			f.at=Transform3D(Basis(Y,X*side,-Z*side),Vector3(track_x*side,radius,axle))
			f.pivot=Vector2(radius,axle)
			_wheel(f,kind,radius,width*.5,distant,side,axle==front_z)
	f.at=keep
	f.pivot=chart
	if distant or not glass:return
	var saved:=glass.at
	var old:=glass.pivot
	glass.at=Transform3D.IDENTITY
	glass.pivot=Vector2.INF
	var flat:=Basis(X,-PI*.5)
	# Keep the soft occlusion footprint in the same frame as both axles.
	# Packed RGB holds half-track, tyre width and the contact half-length.
	# Leave room beyond the sills for the screen-space wet reflection.
	glass.paint(Color(track_x,width,radius*.38),.0,.0,.0,PRINT)
	glass.panel(Vector3(0,.015,(front_z+rear_z)*.5),
		Vector2((track_x+1.63)*2.,rear_z-front_z+1.85),flat)
	# A pair of short, feathered road returns. The sign of local z
	# distinguishes a running beam from the red reflection at the rear.
	# The road reflection spreads sideways at grazing angles. Keep the
	# projection in metres and pack each pair's lateral and vertical offset.
	glass.paint(Color(lamps.x,lamps.y*.5,float(kind==9)),.0,.0,.0,SPILL)
	glass.panel(Vector3(0,.018,-length_m*.5-1.31),Vector2(6.24,3.06),flat)
	glass.paint(Color(lamps.z,lamps.w*.5,.0),.0,.0,.0,SPILL)
	glass.panel(Vector3(0,.018,length_m*.5+.5),Vector2(5.26,1.32),flat)
	glass.at=saved
	glass.pivot=old

# The Karst's tailgate uses the same bronze forging as its four wheels.
# This one has neither a brake nor a rotating material. Build the outer
# tread as two staggered rows because it is fully exposed at eye level.
static func spare(f:F,drum:Vector3,low:bool):
	var keep:=f.at
	f.at=keep*Transform3D(Basis(X,Z,-Y),drum)
	var spec:Array=STOCK[3]
	var rim:float=.413*spec[0]
	var alloy:Color=spec[4]
	f.paint(Color("242526"),.708,.03)
	if low:
		f.rod(-Y*.137,Y*.137,.413,.413,12)
		f.paint(alloy.darkened(.49),.31,.583)
		_cap(f,Y*.138,rim,12)
	else:
		f.turned(Vector3.ZERO,[Vector2(rim-.011,-.121),Vector2(.372,-.138),
			Vector2(.402,-.106),Vector2(.402,.106),Vector2(.375,.132),
			Vector2(.331,.139),Vector2(.254,.132),Vector2(rim-.008,.116)],32)
		f.paint(Color("313236"),.622,.061)
		for j in 30:
			for s:float in [-1.,1.]:
				_spare_lug(f,TAU*(j+s*.138)/30.,s,j%2==0)
		f.paint(Color("191d21"),.49,.48)
		f.rod(-Y*.131,Y*.038,rim,rim,24)
		f.paint(alloy,.267,.782)
		f.turned(Vector3.ZERO,[Vector2(rim+.002,.113),Vector2(rim,.129),
			Vector2(rim-.015,.131),Vector2(rim-.021,.039)],32,Basis.IDENTITY,true)
		for j in 6:
			for fork:float in [-1.,1.]:
				_spoke(f,rim,.126,spec[2],TAU*j/6.,0.,fork,SPLIT)
		f.paint(Color("494741"),.381,.643)
		f.rod(Y*.032,Y*.129,.083,.076,16)
		f.paint(Color("b3ac9d"),.276,.726)
		for j in 6:
			var pin:=Basis(Y,TAU*(j+.53)/6.)*X*.059+Y*.126
			f.rod(pin,pin+Y*.011,.011,.009,6)
		f.paint(BLACK,.347,.368)
		f.rod(Y*.128,Y*.139,.042,.038,12)
		f.paint(alloy,.284,.72)
		f.rod(Y*.139,Y*.144,.023,.021,6)
	f.at=keep

# The middle ridge and tapered outer shoulder sit on the tyre radius.
# Cut the two rows on opposite diagonals, with an open rain channel.
static func _spare_lug(f:F,a:float,s:float,wide:bool):
	var start:=f._pos.size()
	var arc:=.074 if wide else .062
	for i in 3:
		var offset:float=[.006,.097,.127 if wide else .121][i]
		var radius:float=[.412,.411,.385][i]
		for j:float in [-1.,-.712,.72,1.]:
			var angle:=a+.38*offset-arc*j*(.76 if i==2 else 1.)
			var turn:=Basis(Y,angle)
			var side:=absf(j)>.9
			var p:=Vector3(radius-(.015 if side else .0),offset*s,.0)
			var n:=Vector3(1.,s*(1.46 if i==2 else .0),j*(2. if side else .13))
			f._v(turn*p,turn*n,Vector2(offset,j*.029),Vector2.ZERO)
		if i==0:continue
		for j in 3:
			var k:=start+(i-1)*4+j
			f._idx.append_array(PackedInt32Array([k,k+1,k+4,k+1,k+5,k+4] if s>0. else [k,k+4,k+1,k+1,k+4,k+5]))

static func _wheel(f:F,kind:int,r:float,half:float,far:bool,hand:float,front:bool)->void:
	var spec:Array=STOCK[kind]
	var rim:float=r*spec[0]
	var alloy:Color=spec[4]
	var pattern:int=spec[5]
	var offroad:=kind in [3,6,14]
	f.paint(Color("413c38") if offroad else Color("3d3a37"),.652,.012,0.,TREAD)
	if far:
		f.rod(-Y*half,Y*half,r,r,12)
		# The hub, dark brake cavity and a bright rolled lip survive at
		# street distance. This also keeps the silhouette visible at night.
		var closed:=pattern in [PRESSED,TURBINE,AERO]
		f.paint(alloy.darkened(.29 if closed else .46),.365,.44,0.,RIM)
		_cap(f,Y*(half+.002),rim,12)
		f.paint(alloy.lightened(.17),.27,.66,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(rim,half+.003),Vector2(rim*.84,half+.005)],12)
		_cap(f,Y*(half+.004),rim*(.59 if closed else .36),8)
		return

	# The tread diameter still controls travel, steering and squish. Only
	# the sidewall and the two shoulders differ across tyre constructions.
	var face:=half*(.924 if kind in [1,10] else .898)
	var shoulder:=.813 if offroad else (.75 if kind in [1,10,15] else .698)
	var mid:=lerpf(rim,r,.49)
	var shoulder_edge:=lerpf(rim,r,.783)
	var tyre_start:=f._pos.size()
	var segments:=44 if kind in [1,3,9,10,11,15,16] else 40
	# Slight crown across the tread. A raised protector runs just outside
	# the rim and rolls back into a shadow line where the bead seats.
	f.turned(Vector3.ZERO,[Vector2(rim*.95,-half*.94),Vector2(r*.89,-half),Vector2(r*.964,-half*.93),
		Vector2(r-.002,-half*shoulder),Vector2(r,.0),Vector2(r-.002,half*shoulder),
		Vector2(r*.976,half*.908),Vector2(shoulder_edge+.005,half*.945),
		Vector2(shoulder_edge+.001,half*.982),Vector2(shoulder_edge-.001,half*.984),
		Vector2(shoulder_edge-.004,half*.97),Vector2(lerpf(rim,r,.647),half*.998),
		Vector2(mid,half+.0014),
		Vector2(lerpf(rim,r,.228),half*.957),Vector2(rim+.008,face+.006),
		Vector2(rim+.004,face+.006),Vector2(rim+.0015,face-.0025),
		Vector2(rim-.009,face-.009)],segments)
	if offroad:_shoulder(f,r,half)
	# UV2 is reserved for the rolling pivot. The signed bead radius in
	# UV.x lets one material wrap lettering correctly on both flanks,
	# even on a mirrored tyre. UV.y spans the actual half tread width.
	for i in range(tyre_start,f._pos.size()):
		f._uv[i]=Vector2(hand*rim,f._uv[i].y/half)
	# Recess the visible brake system for wide polished lips. Rear rotors
	# are smaller, and their callipers stay on the leading edge.
	var recess:=.037 if pattern==DISH else (.019 if kind==0 else (.013 if pattern==PRESSED else .0))
	var back:=face-recess
	var steel:=pattern==PRESSED
	var barrel:=back-.073
	f.paint(Color("161b21"),.534,.46,0.,RIM)
	f.rod(-Y*half,Y*barrel,rim,rim,24)
	# The barrel and outside lip use different finishes. A single bright
	# extrusion here used to turn every spoked wheel into a silver drum.
	f.paint(alloy.darkened(.65 if not steel else .53),.405,.592,0.,RIM)
	f.turned(Vector3.ZERO,[Vector2(rim-.014,face-.002),Vector2(rim-.016,face-.014),
		Vector2(rim-.023,barrel-.003)],segments,Basis.IDENTITY,true)
	var bright:=not steel or kind==0
	f.paint(alloy.lightened(.337 if bright else .057),.175 if bright else .27,.817,0.,RIM)
	f.turned(Vector3.ZERO,[Vector2(rim+.001,face-.008),Vector2(rim,face),
		Vector2(rim-.004,face+.003),Vector2(rim-.011,face+.002),
		Vector2(rim-.014,face-.002)],segments)
	if pattern==DISH or kind==0:
		# The polished ledge on the deep-dish casting picks up a narrow
		# street reflection, then falls away into the dark inner barrel.
		var finish:=alloy.lightened(.14) if pattern==DISH else alloy.darkened(.29)
		var stop:=back+.005 if pattern==DISH else back-.014
		f.paint(finish,.19,.823,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(rim-.014,face-.002),Vector2(rim-.017,face-.008),
			Vector2(rim-.019,stop+.009),Vector2(rim-.022,stop+.003),
			Vector2(rim-.028,stop)],segments,Basis.IDENTITY,true)
		f.paint(finish.lightened(.25),.172,.85,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(rim-.028,stop),Vector2(rim-.031,stop+.001),
			Vector2(rim-.038,stop-.007)],segments,Basis.IDENTITY,true)

	var disc:=rim*(.783 if kind in [1,10,15] else .721)*(1. if front else .877)
	f.paint(Color("454340") if steel else Color("5f6164"),.385,.734,0.,ROTOR)
	f.rod(Y*(barrel+.003),Y*(barrel+.013),disc,disc,32)
	if not steel:
		_calliper(f,barrel+.013,disc,hand if front else -hand,kind)
	f.paint(Color("31353a"),.451,.59,0.,RIM)
	f.turned(Vector3.ZERO,[Vector2(disc*.612,barrel+.012),Vector2(disc*.611,barrel+.017),
		Vector2(rim*.314,barrel+.03),Vector2(rim*.288,back-.006)],24)
	var n:int=spec[1]
	if steel:
		_pressed(f,rim,back,alloy,n,kind==0)
	else:
		var sweep:float=spec[3]*hand
		var web:float=spec[2]
		f.paint(alloy,.197,.825,0.,RIM)
		for j in n:
			var a:=TAU*j/n
			if pattern==SPLIT:
				for fork:float in [-1.,1.]:
					_spoke(f,rim,back,web,a,sweep,fork,pattern)
			else:
				_spoke(f,rim,back,web,a,sweep,.0,pattern)
		if pattern in [AERO,TURBINE] or kind==10:
			_fairing(f,rim,face,alloy,kind)
		elif kind in [3,6,15]:
			_bead(f,rim,face,kind,alloy)
	_hub(f,rim,back,alloy,kind,spec[6])
	# Offset valve and replaceable cap, clear of the tyre shoulder.
	if pattern not in [AERO,TURBINE] and kind not in [0,10]:
		var root:=Basis(Y,PI/float(n)+float(spec[3])*hand)*X*(rim-.016)+Y*(face-.014)
		var stem:=(Y-root.normalized()*.38).normalized()
		f.paint(BLACK,.515,.131,0.,RIM)
		f.rod(root,root+stem*.019,.0065,.004,6,false)
		f.paint(Color("7e8388"),.298,.68,0.,RIM)
		f.rod(root+stem*.017,root+stem*.024,.005,.0045,6)

# One outboard face, for covered ends and distant wheels.
static func _cap(f:F,c:Vector3,r:float,n:int):
	var start:=f._pos.size()
	f._v(c,Y,Vector2.ZERO,Vector2.ZERO)
	for j in n:
		var v:=Vector2.from_angle(TAU*j/n)*r
		f._v(c+Vector3(v.x,.0,v.y),Y,v,Vector2.ZERO)
		f._idx.append_array(PackedInt32Array([start,start+1+j,start+1+(j+1)%n]))

# Alternating sizes of shoulder lug wrap onto the sidewall. The contact
# surface stays circular and retains the same rolling radius.
static func _shoulder(f:F,r:float,half:float):
	f.paint(Color("282928"),.758,.015,0.,TREAD)
	for j in 28:
		var dir:=Basis(Y,TAU*j/28.)
		var start:=f._pos.size()
		for i in 4:
			var angle:float=[-.081,-.061,.046,.069][i]
			var raised:=i==1 or i==2
			for k in 2:
				var t:=dir*Basis(Y,angle+.032*k)
				var rad:=r*(.979 if k else (.897 if j%2 else .871))
				var out:=half*(.90 if k else .991)+(.006 if raised else -.003)
				var n:=Vector3(.19+.34*k,1.,.45 if i==0 else (-.45 if i==3 else .0))
				f._v(t*Vector3(rad,out,.0),t*n,Vector2(.0,out),Vector2.ZERO)
			if i==0:continue
			var a:=start+(i-1)*2
			f._idx.append_array(PackedInt32Array([a,a+2,a+1,a+1,a+2,a+3]))

# The arc wraps around the rotor. The black bridge and its two machined
# ends travel with the knuckle and do not spin with the wheel.
static func _calliper(f:F,y:float,r:float,side:float,kind:int):
	var finish:=Color("777f87")
	if kind in [1,9,15]:finish=Color("d94122")
	if kind in [3,10]:finish=Color("da902b")
	if kind==11:finish=Color("3465a0")
	f.paint(finish,.286,.482,.0,CALIPER)
	var start:=f._pos.size()
	for i in 7:
		var t:=(i-3.)/3.
		var v:=PI*.5*side+t*.477
		var radial:=Vector3(cos(v),.0,sin(v))
		var end:=pow(t,4.)
		var lo:=r*(.66+.069*end)
		var hi:=r*(1.08-.075*end)
		var front:=y+.023-.009*end
		f._v(radial*lo+Y*(y+.002),-radial,Vector2.ZERO,Vector2.ZERO)
		f._v(radial*(lo+.007)+Y*front,Y-.39*radial,Vector2.ZERO,Vector2.ZERO)
		f._v(radial*(hi-.005)+Y*front,Y+.39*radial,Vector2.ZERO,Vector2.ZERO)
		f._v(radial*hi+Y*(y-.007),radial,Vector2.ZERO,Vector2.ZERO)
		if i==0:continue
		for j in 3:
			var a:=start+(i-1)*4+j
			f._idx.append_array(PackedInt32Array([a,a+1,a+4,a+1,a+5,a+4]))
	for end in 2:
		var row:=start+end*24
		var s:=2.*end-1.
		var angle:=PI*.5*side+s*.477
		var n:=s*Vector3(-sin(angle),.0,cos(angle))
		var a:=f._pos.size()
		for j in 4:
			f._v(Vector3.ZERO,n,Vector2.ZERO,Vector2.ZERO)
			f._pos[-1]=f._pos[row+j]
		f._idx.append_array(PackedInt32Array([a,a+1,a+2,a,a+2,a+3] if end else [a,a+2,a+1,a,a+3,a+2]))
	f.paint(Color("242a32"),.38,.626,.0,CALIPER)
	var p:=Vector3(0,y+.023,side*r*.872)
	f.box(p,Vector3(.38*r,.004,.059*r))
	for s:float in [-1.,1.]:
		var screw:=p+X*s*r*.307-Y*.006
		f.rod(screw,screw+Y*.006,.005,.004,6,false)

# A cold-formed dish with real openings. Adjacent sectors meet at each
# mounting web and the rolled inner wall leaves a dark return at each slot.
static func _pressed(f:F,r:float,face:float,alloy:Color,count:int,taxi:bool):
	const SURROUND:=[Vector2(-1,-1),Vector2(0,-1),Vector2(1,-1),Vector2(1,0),
		Vector2(1,1),Vector2(0,1),Vector2(-1,1),Vector2(-1,0)]
	var step:=PI/count
	var mid:=.752 if taxi else .63
	var depth:=.13 if taxi else .176
	f.paint(alloy,.23 if taxi else .355,.753 if taxi else .594,.0,RIM)
	f.turned(Vector3.ZERO,[Vector2(r-.014,face-.032),Vector2(r*(mid+depth+.028),face-.027),
		Vector2(r*(mid+depth),face-.02)],count*2)
	if not taxi:
		f.turned(Vector3.ZERO,[Vector2(r*.454,face+.002),Vector2(r*.376,face+.005),
			Vector2(r*.257,face-.003)],count*2,Basis.IDENTITY,true)
	for j in count:
		var start:=f._pos.size()
		for layer in 3:
			for u:Vector2 in SURROUND:
				var d:=u.normalized()
				var q:=u if layer==0 else d*Vector2(.69,.722)*(1. if layer==1 else .84)
				if taxi and layer>0:
					# Slim, slightly radiused rectangular slots under the
					# domed cap instead of the round holes on cargo wheels.
					q=u.lerp(d,.155)*Vector2(.817,.936)*(1. if layer==1 else .932)
				var v:=step*(2.*j+q.x)
				var radial:=Vector3(cos(v),.0,sin(v))
				var tangent:=Vector3(-sin(v),.0,cos(v))
				var radius:=r*(mid+depth*q.y)
				var p:=radial*radius+Y*(face-.009-.011*q.y)
				var n:Vector3=Y+radial*(.011/(r*depth))
				if layer==2:
					p-=Y*.009
					n=-d.x*tangent-d.y*radial+Y*.234
				elif layer==1:
					n-=.31*(d.x*tangent+d.y*radial)
				f._v(p,n,Vector2.ZERO,Vector2.ZERO)
				if layer==2:f._col[-1]=f._col[-1].darkened(.69)
		for i in 16:
			var a:=start+i
			var b:=start+(i+1 if i%8!=7 else i-7)
			f._idx.append_array(PackedInt32Array([a,a+8,b,b,a+8,b+8]))

# Broad, convex hub shields on the formal and shuttle cars. A thin
# outer deflector leaves the centre open on high-performance cars.
static func _fairing(f:F,r:float,y:float,alloy:Color,kind:int):
	var inset:=.76 if kind==10 else (.69 if kind==11 else .59)
	if kind in [12,16]:inset=.85
	f.paint(Color("3b4149") if kind in [0,10,11] else alloy,.23,.741,0.,RIM)
	f.turned(Vector3.ZERO,[Vector2(r*.962,y-.001),Vector2(r*.911,y+.006),
		Vector2(r*inset,y+.004),Vector2(r*(inset-.018),y-.011)],32,Basis.IDENTITY,true)
	f.paint(Color("c58a4b") if kind==10 else alloy.lightened(.22),.18,.862,0.,RIM)
	f.turned(Vector3.ZERO,[Vector2(r*(inset+.028),y+.0056),Vector2(r*inset,y+.005)],32,Basis.IDENTITY,true)

static func _bead(f:F,r:float,y:float,kind:int,alloy:Color):
	f.paint(alloy if kind==15 else Color("5b5146"),.287,.728,0.,RIM)
	f.turned(Vector3.ZERO,[Vector2(r-.003,y+.002),Vector2(r-.011,y+.006),
		Vector2(r-.023,y+.004)],32)
	if kind==15:return
	f.paint(Color("b7b6ab"),.344,.741,0.,RIM)
	for j in 12:
		var a:=Basis(Y,TAU*(j+.5)/12.)*X*(r-.013)
		f.rod(a+Y*(y+.003),a+Y*(y+.009),.006,.005,5,false)

static func _hub(f:F,r:float,face:float,alloy:Color,kind:int,bolts:int):
	if kind==0:
		# Mica's snap-on cover hides the bolts. Its central dome, dark
		# recess and bright rolled lips reflect different parts of the sky.
		f.paint(alloy,.205,.821,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(r*.648,face-.008),Vector2(r*.643,face+.003),
			Vector2(r*.614,face+.011),Vector2(r*.558,face+.015),
			Vector2(r*.456,face+.019),Vector2(r*.416,face+.017),
			Vector2(r*.363,face+.009)],32)
		f.paint(Color("403d39"),.278,.68,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(r*.396,face+.015),Vector2(r*.366,face+.011),
			Vector2(r*.322,face+.012)],32,Basis.IDENTITY,true)
		f.paint(alloy.lightened(.17),.168,.846,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(r*.638,face+.007),Vector2(r*.614,face+.014),
			Vector2(r*.587,face+.014)],32)
		f.turned(Vector3.ZERO,[Vector2(r*.45,face+.019),Vector2(r*.436,face+.021),
			Vector2(r*.42,face+.018)],32,Basis.IDENTITY,true)
		f.paint(alloy.darkened(.13),.214,.781,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(r*.355,face+.011),Vector2(r*.323,face+.017),
			Vector2(r*.234,face+.024),Vector2(r*.173,face+.025)],24)
		f.paint(BLACK,.289,.525,.0,RIM)
		_cap(f,Y*(face+.0255),r*.191,24)
		f.paint(alloy.lightened(.099),.181,.818,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(r*.138,face+.024),Vector2(r*.126,face+.029),
			Vector2(r*.08,face+.031)],18)
		_cap(f,Y*(face+.031),r*.08,18)
		return
	var cover:=kind in [8,12,16,17]
	var radius:=r*(.514 if kind in [12,16] else (.394 if cover else (.282 if bolts==0 or kind==9 else .321)))
	if not cover and STOCK[kind][5]!=PRESSED:face-=.012
	f.paint(alloy.darkened(.36),.307,.662,0.,RIM)
	f.rod(Y*(face-.019),Y*(face+.002),radius+.005,radius,18)
	if not cover:
		f.paint(alloy.darkened(.08),.268,.709,.0,RIM)
		f.turned(Vector3.ZERO,[Vector2(radius+.002,face-.003),Vector2(radius,face+.002),
			Vector2(radius-.005,face+.004),Vector2(r*.153,face+.003)],20)
	if cover:
		f.paint(alloy.darkened(.19 if kind==16 else .04),.206,.807,0.,RIM)
		f.turned(Vector3.ZERO,[Vector2(radius,face+.001),Vector2(radius*.854,face+.009),
			Vector2(radius*.441,face+.014),Vector2(radius*.338,face+.011)],24)
		if kind in [12,16]:
			f.paint(Color("c6ad82") if kind==16 else Color("545e67"),.209,.81,0.,RIM)
			f.turned(Vector3.ZERO,[Vector2(radius*.833,face+.0095),
				Vector2(radius*.797,face+.011),Vector2(radius*.775,face+.010)],28)
		face+=.011
	f.paint(BLACK,.282,.642,0.,RIM)
	f.rod(Y*(face-.002),Y*(face+.006),r*.171,r*.153,16)
	if bolts==0:
		f.paint(Color("c28a52") if kind==1 else Color("b44032"),.189,.75,0.,RIM)
		f.rod(Y*(face+.005),Y*(face+.011),r*.135,r*.117,6)
		f.paint(Color("181c21"),.32,.61,0.,RIM)
		_cap(f,Y*(face+.0115),r*.067,8)
	else:
		f.paint(alloy,.199,.752,0.,RIM)
		_cap(f,Y*(face+.0067),r*.116,12)
		if not cover:
			var socket:=minf(r*.073,.015)
			for j in bolts:
				var phase:=float(j) if kind==9 else j+.5
				var c:=Basis(Y,TAU*phase/bolts)*X*r*.24+Y*(face+.0045)
				f.paint(BLACK,.347,.37,0.,RIM)
				_cap(f,c,socket,8)
				f.paint(Color("bcb5ac"),.246,.791,0.,RIM)
				f.rod(c,c+Y*.005,socket*.70,socket*.565,6)

# A concave forging with a machined face and two return flanks. UV stores
# edge and radial fractions. UV2 always carries the steering pivot.
static func _spoke(f:F,rim:float,face:float,web:float,start:float,sweep:float,fork:float,pattern:int):
	const PROFILE:=[Vector3(-1.,-.017,-.99),Vector3(-.82,-.003,-.73),
		Vector3(-.61,.0,-.16),Vector3(.48,-.0005,.09),
		Vector3(.79,-.003,.54),Vector3(1.,-.017,.99)]
	var first:=f._pos.size()
	for i in 5:
		var t:=i*.25
		var d:=lerpf(.272,.959,t)
		var width:=web*(.434-.116*sin(PI*t))
		if pattern==TURBINE:width*=.48+.98*t
		if pattern==DISH:width=web*(.36-.067*t-.021*sin(PI*t))
		if pattern==AERO:width*=.723+.85*t
		if pattern==SPLIT:width*=.656+.312*t
		var angle:=start+sweep*t*t+fork*(width/d+.121*t*t)
		var height:=face-.017+.016*t-.0025*sin(PI*t)
		var slope:=(-.016+.00785*cos(PI*t))/(.687*rim)
		for j in PROFILE.size():
			var band:Vector3=PROFILE[j]
			var rot:=Basis(Y,angle-band.x*width/d)
			var n:=Vector3(slope,sqrt(1.-band.z*band.z),band.z)
			f._v(rot*Vector3(rim*d,height+band.y,0),rot*n,Vector2(band.x,-2.-t),Vector2.ZERO)
			if i==0 or j==0:continue
			var b:=first+i*PROFILE.size()+j
			var c:=b-PROFILE.size()-1
			f._idx.append_array(PackedInt32Array([c,b-1,b,c,b,c+1]))
