extends RefCounted
## Near running gear, baked into the coach mesh. The local Y axis is
## always the spindle, pointing upwards for fans and outwards for wheels.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const DARK:=Color("101820")
const IRON:=Color("38424b")
const TITANIUM:=Color("7c8b95")
const BRIGHT:=Color("c1c8c9")
const PAINT:=8
const MACHINE:=9
const RUBBER:=10
const ALLOY:=11
const ROTOR:=12
const CARBON:=13
const ROLL:=Vector2(96.,96.)
const SPIN:=Vector2(96.,97.)
const KNUCKLE:=Vector2(96.,98.)
const LAMPS:=[Color("89dcff"),Color("ffe097"),Color("ff983c"),Color("5dbeff"),
	Color("deb378"),Color("bfd7e8"),Color("ff603b"),Color("65f5d6"),Color("f2b54f"),Color("bbf475")]

func mount(f:F,kind:int,tone:Color,air:bool):
	var base:=f.at
	var saved:=f.pivot
	f.pivot=Vector2.INF
	for s in [-1.,1.]:
		var side:float=s
		for z in [-1.362,1.382]:
			if air:
				f.at=base*Transform3D(Basis(X*side,Y,Z*side),Vector3(1.025*side,0.,z))
				_duct(f,kind,tone,1. if side*z>0. else -1.)
			else:
				f.at=base*Transform3D(Basis(Y,X*side,-Z*side),Vector3(.967*side,-.48,z))
				_wheel(f,kind,tone,side,1. if z<0. else -1.)
	f.at=base
	f.pivot=saved

# Sweep a radial cross-section. Point order follows the outside first
# and the recessed return last. Normals follow the profile at each bend.
func _sweep(f:F,points:Array,count:int,a0:=0.,a1:=TAU,seal:=false):
	var first:=f._pos.size()
	var n:=points.size()
	for i in n:
		var p:Vector2=points[i]
		var prev:Vector2=points[maxi(i-1,0)]
		var after:Vector2=points[mini(i+1,n-1)]
		var d:=((after-p).normalized()+(p-prev).normalized()).normalized()
		for j in count+1:
			var a:=lerpf(a0,a1,float(j)/count)
			var radial:=Vector3(cos(a),0,sin(a))
			f._v(radial*p.x+Y*p.y,radial*d.y-Y*d.x,Vector2(a*.421,p.y),Vector2(999.,999.))
	for i in n-1:
		for j in count:
			var k:=first+i*(count+1)+j
			f._idx.append_array(PackedInt32Array([k,k+1,k+count+1,k+1,k+count+2,k+count+1]))
	if seal:
		# A cut fairing has two exposed return edges. Cap them separately
		# so their normals do not blend into the polished outer surface.
		for j in 2:
			var a:=a0 if j==0 else a1
			var radial:=Vector3(cos(a),0,sin(a))
			var normal:=Vector3(-sin(a),0,cos(a))*(-1. if j==0 else 1.)
			var k:=f._pos.size()
			for point in points:
				var p:Vector2=point
				f._v(radial*p.x+Y*p.y,normal,p,Vector2(999.,999.))
			for i in range(1,n-1):
				f._idx.append_array(PackedInt32Array([k,k+i,k+i+1] if j==0 else [k,k+i+1,k+i]))

# Solid radial blade. Chord, pitch and swept tip vary continuously from
# the root. Two cams above the chord and a flatter pressure face below.
func _blade(f:F,angle:float,hand:float,width:float):
	var first:=f._pos.size()
	var foil:=[Vector2(-1.,0.),Vector2(-.66,.005),Vector2(.12,.007),Vector2(1.,.001),
		Vector2(.3,-.002),Vector2(-.74,-.0028)]
	for j in 5:
		var t:=j*.25
		var a:=angle+hand*(.096*t-.326*t*t)
		var radial:=Vector3(cos(a),0,sin(a))
		var tangent:=Vector3(-sin(a),0,cos(a))
		var pitch:=hand*lerpf(.77,.246,t)
		var along:=tangent*cos(pitch)+Y*sin(pitch)
		var up:=Y*cos(pitch)-tangent*sin(pitch)
		var p:=radial*lerpf(.056,.289,t)-Y*(.041+.013*t)
		var size:float=lerpf(.017,width,t)
		for k in 6:
			var v:Vector2=foil[k]
			var normal:Vector3=-along if k==0 else (along if k==3 else (up if k<3 else -up))
			f._v(p+along*v.x*size+up*v.y,normal,Vector2(t*.235,v.x*size),Vector2(999.,999.))
	for j in 4:
		for k in 6:
			var i:=first+j*6+k
			var next:=first+j*6+(k+1)%6
			f._idx.append_array(PackedInt32Array([i,i+6,next,next,i+6,next+6]))

func _duct(f:F,kind:int,tone:Color,hand:float):
	var saved:=f.at
	var color:Color=LAMPS[kind]
	var racing:=kind==0 or kind==6
	var spokes:int=[3,5,6,4,0,0,3,4][kind]
	var blades:int=[15,13,11,17,0,0,19,14][kind]
	# Paired saddles carry the duct into the hull. The axial outlet
	# terminates at the existing jet attachment, y = -.594.
	for s in [-1.,1.]:
		f.paint(tone,.284,.45,0.,PAINT)
		f.bevel(Vector3(-.199,-.173,s*.283),Vector3(.464,.22,.163),Basis(Y,s*.34),.047)
		f.paint(IRON,.39,.56,0.,MACHINE)
		f.rod(Vector3(-.36,-.353,s*.303),Vector3(-.013,-.278,s*.298),.054,.046,8,false)
	f.paint(DARK,.39,.57,0.,MACHINE)
	_sweep(f,[Vector2(.204,-.591),Vector2(.283,-.548),Vector2(.344,-.442),Vector2(.354,-.24),
		Vector2(.359,-.121),Vector2(.322,-.071),Vector2(.297,-.035),Vector2(.295,-.154)],36)
	f.paint(tone,.26,.44,0.,PAINT)
	_sweep(f,[Vector2(.346,-.156),Vector2(.38,-.14),Vector2(.395,-.089),Vector2(.401,-.025),
		Vector2(.392,.021),Vector2(.373,.045),Vector2(.332,.05),Vector2(.308,.036)],44)
	f.paint(BRIGHT,.23,.81,0.,ALLOY)
	_sweep(f,[Vector2(.332,.047),Vector2(.316,.049),Vector2(.299,.036),Vector2(.292,.011),
		Vector2(.292,-.031)],44)
	f.paint(DARK,.41,.28,0.,CARBON)
	f.rod(-Y*.174,-Y*.16,.308,-1.,28)
	f.rod(-Y*.154,-Y*.016,.081,.071,20)
	f.paint(color,.25,.17,1.68,1)
	f.ring(-Y*.111,Y,.274,.0067,32,4)
	f.ring(-Y*.15,Y,.355,.0065,40,4)
	f.paint(TITANIUM,.34,.79,0.,ALLOY)
	f.pivot=SPIN
	for i in blades:_blade(f,TAU*i/blades,hand,.96/float(blades))
	f.pivot=Vector2.INF
	# Static guard, nose cone and fine retaining bolts on the return lip.
	f.paint(IRON,.29,.65,0.,MACHINE)
	_sweep(f,[Vector2(.07,-.022),Vector2(.087,.021),Vector2(.079,.051),Vector2(.051,.072),Vector2(.0,.077)],24)
	f.paint(BRIGHT,.27,.79,0.,ALLOY)
	for i in spokes:
		var b:=Basis(Y,i*TAU/spokes)
		f.rod(b*Vector3(.066,.042,0),b*Vector3(.307,.033,.031*hand),.012,.008,6,false)
	f.ring(Y*.057,Y,.072,.0042,22,4)
	f.paint(color,.32,.27,1.32,1)
	f.rod(Y*.073,Y*.078,.036,.033,16)
	var count:int=8 if racing else (6 if kind==2 else 10)
	for i in count:
		f.at=saved*Transform3D(Basis(Y,TAU*i/count),Vector3.ZERO)
		f.paint(DARK,.36,.53,0.,MACHINE)
		f.rod(Vector3(.355,.044,0),Vector3(.355,.051,0),.012,-1.,7)
		f.paint(TITANIUM,.27,.79,0.,ALLOY)
		f.rod(Vector3(.355,.051,0),Vector3(.355,.054,0),.0078,-1.,6)
		var half:=PI/count
		# Segmented, curved cooling fairing with an exposed black seam.
		f.paint(tone if i%2==0 or not racing else IRON,.305,.46,0.,PAINT if i%2==0 or not racing else MACHINE)
		_sweep(f,[Vector2(.345,-.386),Vector2(.376,-.364),Vector2(.39,-.231),
			Vector2(.386,-.193),Vector2(.353,-.18)],5,-half+.038,half-.038,true)
		f.paint(TITANIUM,.32,.72,0.,ALLOY)
		f.box(Vector3(.384,-.298,0),Vector3(.021,.123,.031),Basis(Z,-.099)*Basis(X,hand*.196))
		f.paint(DARK,.37,.26,0.,CARBON)
		for j in 3:
			var t:=Basis(Y,.116+j*.057)
			f.box(t*Vector3(.391-j*.001,-.249-j*.012,0),Vector3(.009,.075,.012),t*Basis(Z,-.095))
		f.paint(color,.31,.16,1.7,1)
		_sweep(f,[Vector2(.401,-.062),Vector2(.402,-.048)],5,-half+.08,half-.08)
	f.at=saved
	f.paint(TITANIUM,.33,.81,0.,ALLOY)
	_sweep(f,[Vector2(.29,-.541),Vector2(.357,-.443),Vector2(.363,-.409),Vector2(.35,-.398)],36)
	f.paint(IRON,.416,.51,0.,MACHINE)
	_sweep(f,[Vector2(.173,-.604),Vector2(.219,-.616),Vector2(.269,-.578),Vector2(.276,-.542)],32)
	f.paint(color,.24,.13,1.94,1)
	f.rod(-Y*.598,-Y*.581,.188,.204,24)

func _arch(f:F,kind:int,tone:Color):
	var cross_country:=kind==8
	var start:float=-1.602
	var end:float=1.602
	# The folded return overlaps the lower sill at both ends. Its
	# inner radius stays clear of the loaded tyre by at least 22 mm.
	f.paint(tone,.28,.41,0.,PAINT)
	_sweep(f,[Vector2(.544,-.299),Vector2(.538,-.113),Vector2(.516,.074),
		Vector2(.503,.118),Vector2(.477,.146),Vector2(.454,.143)],31,start,end)
	f.paint(IRON if cross_country else DARK,.41,.22,0.,CARBON)
	_sweep(f,[Vector2(.499 if cross_country else .469,.145),Vector2(.46,.153),
		Vector2(.444,.144),Vector2(.444,-.187)],31,start,end)
	for side in [-1.,1.]:
		f.bevel(Vector3(.011,-.029,side*.489),Vector3(.062,.353,.084),Basis.IDENTITY,.018)
		f.paint(TITANIUM,.3,.69,0.,ALLOY)
		f.box(Vector3(.051,.148,side*.474),Vector3(.081,.01,.022))
		f.paint(DARK,.36,.31,0.,CARBON)
	if cross_country:
		for j in 9:
			var turn:=Basis(Y,(j-4)*.366)
			var p:=turn*X*.476+Y*.153
			f.paint(BRIGHT,.31,.76,0.,ALLOY)
			f.rod(p-Y*.009,p+Y*.003,.009,-1.,6)

func _wheel(f:F,kind:int,tone:Color,side:float,front:float):
	var sporty:=kind==9
	var rough:=kind==8 or kind==5
	var rim:float=.318 if sporty else (.262 if rough else .299)
	var radius:float=rim-.057
	var color:Color=Color("db3522") if sporty else (Color("cf842d") if kind==8 else IRON)
	_arch(f,kind,tone)
	f.pivot=KNUCKLE
	f.paint(DARK,.43,.44,0.,MACHINE)
	f.rod(-Y*.286,Y*.039,.102,-1.,20)
	# Caliper and carrier are fixed to the knuckle, never the rotating disc.
	var saved:=f.at
	f.at=saved*Transform3D(Basis(Y,side*front*1.316),Vector3.ZERO)
	f.paint(color,.376,.38,0.,MACHINE)
	f.bevel(Vector3(radius-.034,.052,0),Vector3(.066,.053,.151),Basis.IDENTITY,.014)
	f.paint(BRIGHT,.33,.77,0.,ALLOY)
	for z in [-.044,.044]:
		var p:=Vector3(radius-.039,.079,z)
		f.rod(p-Y*.006,p+Y*.002,.009,-1.,6)
	f.at=saved
	f.pivot=ROLL
	f.paint(Color("26292d"),.76,.012,0.,RUBBER)
	# Extra shoulder loops give the loaded carcass room to flex. Retain
	# the rigid bead at the metal rim and a narrow crown across the tread.
	_sweep(f,[Vector2(rim,-.105),Vector2((rim+.373)*.5,-.124),Vector2(.373,-.123),
		Vector2(.401,-.116),Vector2(.416,-.092),Vector2(.421,-.054),Vector2(.421,.054),
		Vector2(.416,.092),Vector2(.410,.108),Vector2(.401,.119),Vector2(.386,.128),
		Vector2((rim+.385)*.5,.134),Vector2(rim+.017,.127),Vector2(rim,.114)],72)
	# Raised tread shoulders on utility wheels. The crown keeps its
	# 421 mm rolling radius even on the high sidewall cross-country tyre.
	if rough:
		for i in 32:
			var b:=Basis(Y,TAU*i/32.)
			for s in [-1.,1.]:
				f.box(b*Vector3(.408,s*.106,0),Vector3(.013,.026,.049),b*Basis(Z,s*.49))
	f.paint(IRON,.366,.76,0.,MACHINE)
	_sweep(f,[Vector2(rim+.006,-.114),Vector2(rim+.004,.111),Vector2(rim-.014,.124),
		Vector2(rim-.028,.106),Vector2(rim-.03,-.097),Vector2(0.,-.097)],40)
	f.paint(BRIGHT,.23,.82,0.,ALLOY)
	_sweep(f,[Vector2(rim+.007,.114),Vector2(rim+.006,.13),Vector2(rim-.016,.134),
		Vector2(rim-.024,.115)],48)
	# Radial sidewall relief, rim protector and a valve between two spokes.
	f.paint(Color("323439"),.68,.03,0.,RUBBER)
	f.ring(Y*.132,Y,(rim+.385)*.5,.0036,48,4)
	f.ring(Y*.129,Y,rim+.014,.0039,48,4)
	var stem:=Basis(Y,-.362)*X*(rim-.024)
	f.paint(DARK,.547,.128)
	f.rod(stem+Y*.099,stem+Y*.136,.007,.005,7)
	f.paint(BRIGHT,.258,.74,0.,ALLOY)
	f.rod(stem+Y*.134,stem+Y*.142,.006,-1.,7)
	f.paint(TITANIUM,.46,.73,0.,ROTOR)
	f.rod(Y*.015,Y*.04,radius,-1.,40)
	f.paint(DARK,.37,.39,0.,MACHINE)
	for j in 30:
		var b:=Basis(Y,TAU*j/30.)
		var p:=b*X*(radius-.017-.013*(j%2))+Y*.0408
		f.rod(p-Y*.003,p,.0067,-1.,5)
	f.paint(IRON,.37,.67,0.,MACHINE)
	f.rod(Y*.039,Y*.105,.104,.081,24)
	var count:int=5 if sporty else (6 if kind==8 else (8 if kind==5 else 10))
	for i in count:
		var b:=Basis(Y,TAU*i/count)
		f.paint(BRIGHT if kind==4 else TITANIUM,.276,.81,0.,ALLOY)
		var width:float=.047 if rough else .031
		f.bevel(b*Vector3((rim+.056)*.5,.113,0),Vector3(rim-.065,.044,width),b*Basis(Y,.142*side),.008)
		if sporty or kind==8:
			f.paint(IRON if sporty else TITANIUM,.282,.77,0.,ALLOY)
			f.bevel(b*Vector3((rim+.113)*.5,.11,.043*side),Vector3(rim-.113,.033,.028),b*Basis(Y,-.437*side),.006)
		f.paint(DARK,.39,.23,0.,CARBON)
		f.box(b*Vector3(.162,.136,.003*side),Vector3(.091,.005,.009),b*Basis(Y,.142*side))
	f.paint(TITANIUM,.28,.72,0.,ALLOY)
	f.rod(Y*.104,Y*.138,.088,.084,24)
	f.paint(DARK,.32,.43,0.,MACHINE)
	f.rod(Y*.137,Y*.143,.05,-1.,20)
	for i in 5:
		var p:=Basis(Y,i*TAU/5.)*X*.067+Y*.138
		f.paint(IRON,.42,.57,0.,MACHINE)
		f.rod(p-Y*.001,p+Y*.004,.013,-1.,8)
		f.paint(BRIGHT,.28,.77,0.,ALLOY)
		f.rod(p+Y*.004,p+Y*.012,.009,-1.,6)
	f.paint(LAMPS[kind],.33,.41,0.,MACHINE)
	for i in 3:
		f.box(Vector3((i-1)*.017,.144,0),Vector3(.009,.004,.042),Basis(Y,.442))
	f.pivot=Vector2.INF
