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
const FACE_RADIUS:=[.64,.76,.59,.56,.695,.62,.585]
const SPOKES:=[6,5,8,6,10,4,6]
const WEB:=[.342,.156,.175,.139,.166,.201,.272]
const FINISH:=[Color("7a868f"),Color("535f6a"),Color("717982"),Color("9e7949"),
	Color("8d999f"),Color("a99f92"),Color("6a747e")]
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
		radius:float,width:float,distant:bool,length_m:=4.6)->void:
	var keep:=f.at
	var chart:=f.pivot
	for side:float in [-1.,1.]:
		for axle:float in [front_z,rear_z]:
			# Local +Y is always the outside of the rim.
			f.at=Transform3D(Basis(Y,X*side,-Z*side),Vector3(track_x*side,radius,axle))
			f.pivot=Vector2(radius,axle)
			_wheel(f,kind,radius,width*.5,distant,side)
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
	glass.paint(Color.WHITE,.0,.0,.0,SPILL)
	glass.panel(Vector3(0,.018,-length_m*.5-1.31),Vector2(3.2,3.06),flat)
	glass.panel(Vector3(0,.018,length_m*.5+.5),Vector2(2.7,1.32),flat)
	glass.at=saved
	glass.pivot=old

static func _wheel(f:F,kind:int,r:float,half:float,far:bool,hand:float)->void:
	var rim:float=r*FACE_RADIUS[kind]
	var face:float=half*.91
	var alloy:Color=FINISH[kind]
	f.paint(Color("292829"),.76,.015,0.,TREAD)
	if far:
		f.rod(-Y*half,Y*half,r,r,12)
		f.paint(alloy.darkened(.39),.36,.51,0.,RIM)
		f.rod(Y*half,Y*(half+.002),rim,rim,10)
		return
	# Two rounded shoulders, a bulging sidewall with a recessed bead,
	# and a small radial allowance for the contact patch under load.
	f.turned(Vector3.ZERO,[Vector2(rim*.95,-half*.94),Vector2(r*.89,-half),Vector2(r*.964,-half*.93),
		Vector2(r,-half*.72),Vector2(r,half*.72),Vector2(r*.975,half*.91),
		Vector2(r*.904,half),Vector2(lerpf(rim,r,.20),half*.973),Vector2(rim*.978,face-.006)],32)
	# Deep barrel, bright cut lip and a fixed caliper behind the spokes.
	f.paint(Color("242e38"),.34,.72,0.,RIM)
	f.rod(-Y*half,Y*(face-.066),rim,rim,24)
	f.paint(alloy.lightened(.129 if kind==1 else .19),.19,.89,0.,RIM)
	f.turned(Vector3.ZERO,[Vector2(rim+.001,face-.018),Vector2(rim,face),
		Vector2(rim-.012,face+.003),Vector2(rim-.018,face-.002),Vector2(rim-.018,face-.068)],32, Basis.IDENTITY,true)
	var disc:=rim*.762
	f.paint(Color("707174"),.31,.82,0.,ROTOR)
	f.rod(Y*(face-.061),Y*(face-.049),disc,disc,28)
	f.paint(Color("e43919") if kind in [1,3,6] else Color("71808b"),.28,.49,.0,CALIPER)
	f.bevel(Vector3(.014,face-.041,hand*disc*.86),Vector3(disc*.84,.022,.045),Basis(Y,.12*hand),.006)
	f.paint(BLACK,.36,.68,0.,RIM)
	f.rod(Y*(face-.049),Y*(face-.004),rim*.37,rim*.32,16)
	var n:int=SPOKES[kind]
	var bifurcate:=kind in [1,3,5]
	var sweep:float=[.326,.219,.0,.0,-.208,.123,.0][kind]*hand
	f.paint(alloy,.189,.835,0.,RIM)
	for j in n:
		var a:=TAU*j/n
		if bifurcate:
			for fork:float in [-1.,1.]:
				_spoke(f,rim,face,WEB[kind],a,sweep,fork)
		else:
			_spoke(f,rim,face,WEB[kind],a,sweep,.0)
	f.paint(alloy.darkened(.24),.245,.72,0.,RIM)
	f.rod(Y*(face-.011),Y*(face-.002),rim*.34,rim*.298,16)
	f.paint(BLACK,.27,.61,0.,RIM)
	f.rod(Y*(face-.002),Y*(face+.001),rim*.169,rim*.155,16)
	if kind==1:
		# A shallow anodised hex lock with a recessed drive socket.
		f.paint(Color("bd7842"),.189,.75,0.,RIM)
		f.rod(Y*(face+.001),Y*(face+.007),rim*.131,rim*.119,6)
		f.paint(Color("181c21"),.32,.61,0.,RIM)
		f.rod(Y*(face+.007),Y*(face+.008),rim*.065,rim*.066,8)
	var bolts:=6 if kind in [2,3,6] else 5
	f.paint(Color("bebbb6"),.216,.84,0.,RIM)
	for j in bolts:
		var c:=Basis(Y,TAU*(j+.5)/bolts)*X*rim*.229+Y*(face-.002)
		f.rod(c,c+Y*.004,.009,.008,6)

# A concave forging with a machined face and two return flanks. The
# spoke curves in polar coordinates, so split ends meet the same barrel.
# UV stores edge and radial fractions. Keep UV2 for the steering pivot.
static func _spoke(f:F,rim:float,face:float,web:float,start:float,sweep:float,fork:float):
	const PROFILE:=[Vector3(-1.,-.018,-.99),Vector3(-.79,-.003,-.57),
		Vector3(-.28,.0,-.08),Vector3(.64,-.001,.23),Vector3(1.,-.018,.99)]
	var first:=f._pos.size()
	for i in 4:
		var t:=i/3.
		var d:float=lerpf(.264,.962,t)
		var r:=rim*d
		var a:=start+sweep*t*t+fork*(.058+.147*t*t)
		var section:=web*(.47-.145*sin(PI*t))*(1.-.37*absf(fork)*(1.-t))
		var front:=face-.008+.007*t-.0025*sin(TAU*t)
		var slope:=(-.007+.0157*cos(TAU*t))/(.698*rim)
		for j in PROFILE.size():
			var band:Vector3=PROFILE[j]
			var rot:=Basis(Y,a-band.x*section/d)
			var n:=Vector3(slope,sqrt(1.-band.z*band.z),band.z)
			f._v(rot*Vector3(r,front+band.y,0),rot*n,Vector2(band.x,-2.-t),Vector2.ZERO)
			if i==0 or j==0:continue
			var b:=first+i*PROFILE.size()+j
			var c:=b-PROFILE.size()-1
			f._idx.append_array(PackedInt32Array([c,b-1,b,c,b,c+1]))
