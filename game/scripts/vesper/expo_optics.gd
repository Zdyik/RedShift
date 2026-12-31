extends RefCounted
## Optical and acoustic exhibits. The +Z axis passes through the iris.
## All the moving focus parts use that same origin and material channel.
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO
const LEATHER := Color("3d283b")
const BLACK := Color("151426")
const BERRY := Color("99113d")
const RED := Color("ee3152")
const NICKEL := Color("c7c1cb")
const BRASS := Color("e5aa77")
const PLUM := Color("6c3657")
const METAL := Color("4d5e70")
const GLASS := Color("48efff")
const FOCUS := 6
var f: Forge

func build(kind:int) -> ArrayMesh:
	f = Forge.new()
	if kind==0: _headset()
	else: _lens()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},Forge.FORM)
	f = null
	return mesh

func _stitch(i:int,j:int,stride:int,flip:=true) -> void:
	if not i or not j: return
	var p := f._pos.size()-1
	if flip: f._idx.append_array(PackedInt32Array([p-stride-1,p,p-1,p-stride-1,p-stride,p]))
	else: f._idx.append_array(PackedInt32Array([p-stride-1,p-1,p,p-stride-1,p,p-stride]))

# A section in the radial / axial plane. The oval cushions have small
# stretched folds on the inner piping, where the leather gathers.
func _lathe(profile:Array, width:=1., height:=1., segments:=52, gathers:=false) -> void:
	for i in profile.size():
		var d:Vector2 = profile[mini(profile.size()-1,i+1)]-profile[maxi(0,i-1)]
		var p:Vector2 = profile[i]
		for j in segments+1:
			var a := TAU*j/segments
			var r := p.x
			var roll := 0.
			if gathers:
				var k := (1.-smoothstep(.12,.176,p.x))*.66+.34
				var w := 29.*a + p.y*25.+2.*sin(8.*a)
				r += .0019*k*cos(w)
				roll = .28*k*sin(w)
			var u := Vector3(width*cos(a),height*sin(a),0.)
			var normal := Vector3(d.y*cos(a+roll)/width,d.y*sin(a+roll)/height,-d.x).normalized()
			f._v(u*r+Z*p.y,normal,Vector2(a,p.y),Vector2.ZERO)
			_stitch(i,j,segments+1,false)

func _band(r:float, thick:float, depth:float, shift:float, arc:float) -> void:
	# Elliptical padded steel strip following a real semicircle. Both edges
	# carry separate seams, independent of the anodised outer spring.
	for i in 49:
		var a := PI*.5 + (i/48.-.5)*arc
		var n := Vector3(cos(a),sin(a),0.)
		for j in 13:
			var b := TAU*j/12.
			var p := Y*.082+n*(r+thick*cos(b))+Z*(shift+depth*sin(b))
			var normal := (n*depth*cos(b)+Z*thick*sin(b)).normalized()
			f._v(p,normal,Vector2(a,b),Vector2.ZERO)
			_stitch(i,j,13)

func _headset() -> void:
	f.paint(BERRY,.25,.66)
	_band(.381,.024,.084,0.,PI)
	f.paint(LEATHER,.63,.05)
	_band(.353,.026,.075,0.,2.68)
	f.paint(BRASS,.29,.79)
	for s:float in [-1.,1.]:
		_band(.38,.004,.004,.083*s,PI)
	for s:float in [-1.,1.]:
		f.paint(BLACK,.34,.4)
		f.bevel(Vector3(.38*s,.097,0.),Vector3(.061,.139,.166),Basis.IDENTITY,.014)
		f.paint(PLUM,.33,.59)
		f.bevel(Vector3(.38*s,.1,0.),Vector3(.064,.105,.168),Basis.IDENTITY,.014)
		f.paint(NICKEL,.21,.82)
		f.bevel(Vector3(.38*s,.058,.0),Vector3(.065,.014,.168),Basis.IDENTITY,.004)
		for k in 4:
			f.box(Vector3(.412*s,.092+.011*k,.0),Vector3(.003,.004,.049))
		# Pivot axis is tilted inwards at its lower end.
		var turn := Basis(Y,s*1.22)*Basis(X,.122)
		f.at = Transform3D(turn,Vector3(s*.327,-.226,-.006))
		_cup()
		f.at = Transform3D.IDENTITY
		var upper := turn*Vector3(0.,.255,.063)+Vector3(s*.327,-.226,-.006)
		f.paint(NICKEL,.24,.8)
		f.rod(upper-Y*.009,Vector3(.381*s,.061,0.),.029,.024,16)

func _cup() -> void:
	f.paint(BLACK,.72,.08)
	f.rod(-Z*.057,Z*.016,.16,.163,40)
	f.paint(LEATHER,.64,.06)
	_lathe([Vector2(.101,-.051),Vector2(.095,-.112),Vector2(.1,-.135),
		Vector2(.117,-.151),Vector2(.147,-.154),Vector2(.165,-.145),
		Vector2(.178,-.125),Vector2(.181,-.09),Vector2(.175,-.062),
		Vector2(.164,-.049),Vector2(.101,-.051)],1.,1.23,84,true)
	f.paint(PLUM,.48,.12)
	_lathe([Vector2(.18,-.113),Vector2(.185,-.109),Vector2(.182,-.105)],1.,1.23)
	f.paint(BLACK,.44,.42)
	_lathe([Vector2(.11,-.064),Vector2(.175,-.059),Vector2(.184,-.05),
		Vector2(.183,-.027),Vector2(.17,-.021)],1.,1.23)
	f.paint(BRASS,.27,.82)
	_lathe([Vector2(.182,-.038),Vector2(.186,-.036),Vector2(.186,-.029),Vector2(.176,-.027)],1.,1.23)
	f.paint(BERRY,.245,.43)
	_lathe([Vector2(.174,-.03),Vector2(.19,-.015),Vector2(.19,.033),
		Vector2(.183,.061),Vector2(.171,.082),Vector2(.146,.101),Vector2(.113,.11),
		Vector2(.003,.106)],1.,1.21)
	f.paint(BLACK,.34,.54)
	f.rod(Z*.087,Z*.114,.145,.135,48)
	f.paint(RED,.25,.31,1.5,1)
	f.ring(Z*.114,Z,.13,.0042,48,5)
	f.paint(BRASS,.24,.86)
	f.ring(Z*.116,Z,.115,.0035,48,5)
	# Scalloped radial openings in the satin transducer cover.
	for i in 32:
		var turn := Basis(Z,TAU*i/32.)
		f.paint(PLUM,.36,.56)
		f.box(turn*Vector3(.0,.079,.116),Vector3(.007,.047,.005),turn*Basis(Z,.24))
	f.paint(BERRY,.23,.6)
	f.rod(Z*.115,Z*.122,.049,.043,32)
	f.paint(NICKEL,.2,.82)
	f.ring(Z*.121,Z,.044,.0024,28,5)
	# A continuous wishbone from each side hinge to the band socket.
	f.paint(METAL,.31,.72)
	for i in 33:
		var a := i*PI/32.
		var n := Vector3(cos(a),sin(a),0.)
		var hub := Vector3(.217*n.x,.251*n.y,.032+.024*n.y)
		for j in 9:
			var b := TAU*j/8.
			var normal := n*cos(b)+Z*sin(b)
			f._v(hub+normal*.015,normal,Vector2(a,b),Vector2.ZERO)
			_stitch(i,j,9)
	for s:float in [-1.,1.]:
		var axis := X*s
		f.paint(NICKEL,.245,.75)
		f.rod(axis*.173+Z*.032,axis*.23+Z*.032,.034,.031,16)
		f.paint(BLACK,.31,.36)
		f.rod(axis*.23+Z*.032,axis*.232+Z*.032,.025,.025,16)
		f.paint(BRASS,.3,.71)
		f.rod(axis*.232+Z*.032,axis*.235+Z*.032,.011,.011,6)
	f.paint(BLACK,.34,.3)
	f.rod(-Y*.216,-Y*.237,.016,.015,12)
	f.paint(NICKEL,.38,.72)
	f.ring(-Y*.237,Y,.014,.003,12,5)

func _lens() -> void:
	# Single continuous recessed barrel, including the return baffles.
	f.paint(METAL,.315,.82)
	_lathe([Vector2(.005,-.498),Vector2(.265,-.498),Vector2(.284,-.484),
		Vector2(.286,-.407),Vector2(.345,-.389),Vector2(.359,-.344),
		Vector2(.359,.202),Vector2(.424,.291),Vector2(.43,.432),
		Vector2(.422,.467),Vector2(.408,.48),Vector2(.366,.48),
		Vector2(.343,.462),Vector2(.343,.408),Vector2(.316,.375),
		Vector2(.315,.342),Vector2(.29,.324),Vector2(.281,.251)],1.,1.,72)
	f.paint(BLACK,.41,.57)
	f.rod(-Z*.478,-Z*.439,.291,.292,64)
	f.rod(-Z*.361,-Z*.249,.373,.37,64)
	f.rod(-Z*.089,Z*.116,.366,.37,64)
	f.paint(NICKEL,.21,.91)
	f.ring(-Z*.419,Z,.297,.013,52,6)
	f.ring(Z*.475,Z,.408,.005,68,5)
	f.paint(RED,.26,.38,1.3,1)
	f.ring(Z*.343,Z,.432,.008,64,6)
	f.paint(BRASS,.26,.79)
	f.ring(-Z*.241,Z,.363,.008,60,5)
	f.ring(Z*.103,Z,.37,.006,60,5)
	for i in 3:
		var turn:=Basis(Z,TAU*i/3.)
		f.paint(NICKEL,.27,.87)
		f.box(turn*Vector3(.284,0.,-.468),Vector3(.028,.121,.038),turn)
	# Gear teeth and narrow index marks are independent of the fixed scale.
	for j in 2:
		var radius:=.391 if j==0 else .457
		var z:float=-.17 if j==0 else .244
		var length:=.113 if j==0 else .152
		var count:=64 if j==0 else 84
		f.paint(BLACK,.51,.62,0.,FOCUS)
		# Bore the front sleeve through so its cap cannot occult the iris.
		_lathe([Vector2(.354,z-length*.5),Vector2(radius-.009,z-length*.5),
			Vector2(radius-.009,z+length*.5),Vector2(.354 if j==0 else .416,z+length*.5)],1.,1.,64)
		f.paint(METAL,.324,.65,0.,FOCUS)
		for i in count:
			var turn:=Basis(Z,TAU*i/count)
			f.box(turn*Vector3(radius,0.,z),Vector3(.025,.014,length-.008),turn)
		for i in 96:
			var turn:=Basis(Z,TAU*i/96.)
			var h:=.04 if i%8==0 else (.027 if i%2==0 else .016)
			f.paint(BRASS if i%8==0 else NICKEL,.34,.6,0.,FOCUS)
			f.box(turn*Vector3(radius-.008,0.,z+length*.5-h*.5),Vector3(.006,.005,h),turn)
	# Raised distance scale and a ribbed focus puller.
	for i in 48:
		var turn:=Basis(Z,TAU*i/48.)
		var large:=i%4==0
		f.paint(BRASS if large else NICKEL,.39,.56)
		f.box(turn*Vector3(.37,0.,.016),Vector3(.009,.009,.09 if large else .037),turn)
		if large:
			f.paint(BLACK,.36,.5)
			f.box(turn*Vector3(.389,0.,-.331),Vector3(.04,.052,.084),turn)
	f.paint(RED,.24,.39,1.6,1)
	f.rod(Y*.365,Y*.388,.019,.017,12)
	f.paint(BLACK,.41,.42)
	for i in 4:
		f.ring(Z*(.357+i*.022),Z,.313+i*.009,.006,64,5)
	for i in 12:
		var v := Basis(Z,TAU*i/12.)
		var at := v*Vector3(.388,0.,.483)
		f.paint(BLACK,.38,.54)
		f.rod(at-Z*.006,at,.012,.014,12)
		f.paint(NICKEL,.32,.67)
		f.box(at+Z*.001,Vector3(.016,.004,.002),v*Basis(Z,.44))
	_aperture()

func _aperture() -> void:
	# Twelve curved overlapping iris blades behind a pair of coated elements.
	f.paint(Color("071127"),.18,.17)
	f.rod(Z*.194,Z*.238,.288,.288,52)
	for leaf in 12:
		var a:=TAU*leaf/12.
		for i in 13:
			var t:=i/12.
			var r:=.092+.202*t
			for j in 5:
				var s:=j/4.
				var phi:=a+.91*sqrt(t)+s*TAU/12.
				var n:=Vector3(cos(phi),sin(phi),0.)
				var tint:=Color("104470").lerp(Color("2ddade"),(.19+.69*t)*(1.-.79*s))
				f.paint(tint,.12,.49,0.,FOCUS)
				var p:=n*r+Z*(.272-.024*t+.008*s)
				f._v(p,(Z+n*.29).normalized(),Vector2(t,s),Vector2.ZERO)
				_stitch(i,j,5)
	f.paint(GLASS,.17,.21,1.8,1)
	f.ring(Z*.274,Z,.093,.004,56,6)
	f.paint(Color("1782a1"),.09,.68)
	_lathe([Vector2(.285,.255),Vector2(.302,.286),Vector2(.303,.31),
		Vector2(.282,.306),Vector2(.26,.29)],1.,1.,64)
	f.paint(GLASS,.13,.3,1.2,1)
	f.ring(Z*.307,Z,.281,.004,64,6)
	f.paint(Color("93f5ff"),.09,.15,1.12,1)
	f.ring(Z*.308,Z,.232,.006,18,5,3.37,4.63)
	f.paint(Color("9270ff"),.08,.21,.7,1)
	f.ring(Z*.31,Z,.21,.004,16,5,.32,1.51)
