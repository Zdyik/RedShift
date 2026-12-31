extends RefCounted
## One draw per exhibit. All revolving parts share the local Z spindle.
## CUSTOM0.w stores the motor number in the same units as relay_forge.
const F = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const AXLE := Basis(X,Z,-Y)
const INK := Color("101925")
const BLUE := Color("1f4058")
const GUN := Color("3e5366")
const STEEL := Color("8ea3b5")
const PLATINUM := Color("e3e8df")
const GOLD := Color("efb459")
const BRONZE := Color("ac6032")
const IVORY := Color("fff3c1")
const ICE := Color("8ae7ff")
const RED := Color("ff4825")
var f: F
var models: Dictionary[int,ArrayMesh] = {}

func build(kind: int) -> ArrayMesh:
	if models.has(kind):return models[kind]
	f=F.new()
	if kind==0: _chrono()
	else: _engine()
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},F.FORM)
	models[kind]=result
	f=null
	return result

func _paint(c:Color,motor:=0,glow:=0.) -> void:
	f.paint(c,.26,.83,glow,motor)

func _rim(at:Vector3,r:float,thick:float,c:Color,n:=48) -> void:
	_paint(c)
	f.ring(at,Z,r,thick,n,6)

func _wheel(at:Vector3,r:float,teeth:int,spokes:int) -> void:
	_rim(at,r*.865,r*.087,GOLD,32)
	_paint(BRONZE)
	for i in teeth:
		var turn:=Basis(Z,TAU*i/teeth)
		f.box(at+turn.y*r*.942,Vector3(2.89*r/teeth,.153*r,.14*r),turn)
	for i in spokes:
		var turn:=Basis(Z,TAU*i/spokes+.17)
		_paint(GOLD)
		f.box(at+turn.y*.464*r,Vector3(.106*r,.8*r,.106*r),turn)
	_paint(STEEL)
	f.rod(at-Z*.13*r,at+Z*.12*r,r*.212,r*.17,16)
	_paint(Color("bc2356"))
	f.ball(at+Z*.112*r,Vector3(.104,.104,.059)*r,10,5)

func _subdial(offset:Vector3,a:float) -> void:
	var p:=offset+Z*.048
	_paint(BLUE)
	f.rod(p-Z*.023,p,.102,.097,48)
	_rim(p,.098,.005,GOLD)
	_rim(p,.064,.002,STEEL,36)
	for j in 30:
		var t:=Basis(Z,j*TAU/30.)
		var major:=j%5==0
		_paint(IVORY if major else STEEL)
		f.box(p+t.y*.081+Z*.002,Vector3(.004,.019 if major else .01,.003),t)
	_paint(GOLD)
	var turn:=Basis(Z,a)
	f.box(p+turn.y*.025+Z*.007,Vector3(.006,.099,.005),turn)
	f.rod(p,p+Z*.012,.009,.007,12)

func _hand(motor:int,angle:float,h:float,w:float,z:float) -> void:
	var b:=Basis(Z,-angle)
	var p:=Z*z
	_paint(RED if motor==3 else GOLD,motor)
	f.box(p+b.y*(h*.42),Vector3(w,h*.95,.005),b)
	f.rod(p+b.y*h*.88,p+b.y*h,w*.5,.001,6)
	if motor==3:
		f.ring(p-b.y*.04,Z,.013,.004,16,5)
	else:
		_paint(IVORY,motor,1.25)
		f.box(p+b.y*(h*.53)+Z*.003,Vector3(w*.48,h*.616,.002),b)

func _chrono() -> void:
	# Stepped case and knurled outer flange with a recessed open movement.
	_paint(GUN)
	f.turned(Vector3.ZERO,[Vector2(.38,-.123),Vector2(.436,-.108),
		Vector2(.46,-.079),Vector2(.46,.049),Vector2(.433,.09),
		Vector2(.349,.088),Vector2(.339,.07)],88,AXLE)
	_paint(INK)
	f.rod(-Z*.12,-Z*.032,.398,.441,72)
	f.turned(Vector3.ZERO,[Vector2(.34,-.034),Vector2(.34,.078),Vector2(.358,.088)],72,AXLE,true)
	_rim(-Z*.091,.449,.009,GOLD,80)
	_rim(Z*.036,.458,.007,BRONZE,80)
	_rim(Z*.079,.438,.012,GOLD,88)
	_rim(Z*.092,.347,.006,GOLD,80)
	for i in 60:
		var b:=Basis(Z,TAU*i/60.)
		_paint(BRONZE if i%2==0 else STEEL)
		f.box(b.y*.46-Z*.023,Vector3(.008,.006,.082),b)
		if i%5:
			_paint(PLATINUM)
			f.box(b.y*.409+Z*.093,Vector3(.004,.018,.004),b)
		else:
			_paint(GOLD)
			f.box(b.y*.383+Z*.093,Vector3(.028,.079,.013),b)
			_paint(IVORY,1,.62)
			for side in ([-1.,1.] if i==0 else [0.]):
				f.box(b.y*.383+b.x*(.007*float(side))+Z*.101,Vector3(.007 if i==0 else .014,.058,.004),b)
	# Radial pushers and the diamond-cut winding crown.
	for side:float in [-1.,1.]:
		var v:=X.rotated(Z,side*.354)
		_paint(STEEL)
		f.rod(v*.442,v*.492,.033,.035,16)
		_paint(GOLD)
		f.rod(v*.485,v*.506,.044,.04,20)
	_paint(BRONZE)
	f.rod(X*.435,X*.528,.067,.058,32)
	for j in 22:
		var b:=Basis(X,TAU*j/22.)
		_paint(GOLD)
		f.box(X*.501+b.y*.06,Vector3(.057,.011,.008),b)
	_paint(BLUE)
	f.ball(X*.53,Vector3(.011,.043,.043),16,8)
	_wheel(Vector3(-.096,.157,.006),.13,30,7)
	_wheel(Vector3(.118,.157,-.001),.093,22,5)
	_wheel(Vector3(-.157,-.111,.001),.091,24,6)
	_wheel(Vector3(.162,-.129,.008),.097,24,6)
	_wheel(Vector3(0.,-.213,.021),.108,30,6)
	_rim(Vector3(0.,-.213,.047),.115,.008,PLATINUM)
	for i in 3:
		_rim(Vector3(0.,-.213,.048),.039+.016*i,.0024,GOLD,30)
	# Bridges join the jewels to the case. Blue screw heads have slotted caps.
	for s:float in [-1.,1.]:
		var a:=Vector3(.102*s,.314,.032)
		var b:=Vector3(.246*s,.014,.032)
		var c:=Vector3(.115*s,-.151,.032)
		_paint(STEEL)
		f.rod(a,b,.018,.037,8)
		f.rod(b,c,.035,.014,8)
		_paint(GUN)
		f.rod(c,Vector3(.014*s,-.207,.045),.024,.009,8)
		for p:Vector3 in [a,c]:
			_paint(GOLD)
			f.rod(p,p+Z*.039,.025,.02,16)
			_paint(INK)
			f.rod(p+Z*.039,p+Z*.041,.014,.014,16)
			f.box(p+Z*.042,Vector3(.018,.003,.002),Basis(Z,s*.54))
		_subdial(Vector3(.216*s,.013,0.),1.5*s+.67)
	_hand(5,TAU*(10.+8./60.)/12.,.255,.036,.081)
	_hand(4,TAU*8./60.,.336,.023,.094)
	_hand(3,TAU*35./60.,.4,.007,.109)
	_paint(GOLD)
	f.rod(-Z*.036,Z*.117,.034,.023,24)
	_paint(INK)
	f.rod(Z*.117,Z*.122,.015,.013,20)

# Chord narrows at the root and turns back on itself at the swept tip.
# The pitch also decreases with radius to keep incidence roughly constant.
func _foil(a:float,u:float,v:float) -> Vector3:
	var r:=.075+.273*u
	var chord:float=(.117+.061*pow(1.-u,2.))*(1.-.07*sin(u*PI))
	var theta:=a+.58*u-.94*u*u+chord*v
	var z:=.293+.02*sin(u*PI)+(.041-.022*u)*v+.012*(1.-v*v)-.034*u*u
	return Vector3(r*cos(theta),r*sin(theta),z)

func _fan(a:float) -> void:
	for side:float in [-1.,1.]:
		var start:=f._pos.size()
		for i in 11:
			var u:=i*.1
			for j in 6:
				var v:=side*(j*.4-1.)
				var du:=_foil(a,u+.002,v)-_foil(a,u-.002,v)
				var dv:=_foil(a,u,v+.002)-_foil(a,u,v-.002)
				var n:=du.cross(dv).normalized()*side
				_paint(PLATINUM if v>.98 else (STEEL if side>0. else GUN),2)
				f._v(_foil(a,u,v)+n*.0018,n,Vector2(u,v),Vector2.ZERO)
				if i==0 or j==0:continue
				var k:=start+i*6+j
				f._idx.append_array(PackedInt32Array([k-7,k-6,k,k-7,k,k-1]))

func _engine() -> void:
	# Rolled inlet, outer nacelle lip and the acoustic liner.
	_paint(BLUE)
	f.turned(Vector3.ZERO,[Vector2(.349,.037),Vector2(.4,.114),Vector2(.408,.328),
		Vector2(.397,.402),Vector2(.391,.413)],72,AXLE)
	_paint(PLATINUM)
	f.turned(Vector3.ZERO,[Vector2(.393,.408),Vector2(.387,.433),Vector2(.375,.439),
		Vector2(.363,.433),Vector2(.356,.412)],72,AXLE)
	_paint(INK)
	f.rod(Z*.065,Z*.416,.355,.355,72,false)
	f.turned(Vector3.ZERO,[Vector2(.35,.063),Vector2(.355,.418)],72,AXLE,true)
	_rim(Z*.391,.354,.004,GOLD,72)
	_rim(Z*.332,.354,.003,STEEL,72)
	_rim(Z*.368,.405,.008,BRONZE,72)
	_rim(Z*.143,.404,.007,PLATINUM,72)
	# Inlet struts lead to the first compressor stage behind the fan.
	for j in 22:
		var b:=Basis(Z,j*TAU/22.)
		_paint(GUN)
		f.box(b.y*.229+Z*.146,Vector3(.016,.25,.085),b*Basis(Y,.38))
		_paint(STEEL)
		f.box(b.y*.405+Z*.246,Vector3(.009,.008,.215),b)
		_paint(GOLD if j%3 else ICE,1,.46)
		f.box(b.y*.41+Z*.325,Vector3(.033,.007,.014),b)
	for i in 20:_fan(TAU*i/20.)
	_paint(GUN,2)
	f.turned(Vector3.ZERO,[Vector2(.092,.19),Vector2(.092,.33),Vector2(.079,.379),
		Vector2(.048,.419),Vector2(.021,.44),Vector2(.001,.445)],40,AXLE)
	_paint(GOLD,2)
	f.ring(Z*.338,Z,.091,.004,40,5)
	# Spiral on the spinner makes direction and spin visible at a distance.
	var prev:=Z*.445
	for j in range(1,29):
		var u:=j/28.
		var p:=Vector3(.07*u*cos(8.*u),.07*u*sin(8.*u),.446-.053*u*u)
		f.rod(prev,p,.004,.004,5,false)
		prev=p
	# Expose the spool behind the forward cowl, with stators and heat shields.
	_paint(GUN)
	f.turned(Vector3.ZERO,[Vector2(.162,-.462),Vector2(.24,-.291),Vector2(.236,-.056),
		Vector2(.189,.106),Vector2(.162,.217)],48,AXLE)
	for j in 7:
		var z:=.102-j*.066
		var r:=minf(.26,.206+j*.014)
		_paint(GOLD if j%3==1 else STEEL)
		f.rod(Z*(z-.019),Z*(z+.019),r,r-.005,44,false)
		_rim(Z*(z-.019),r,.006,BRONZE if j%2 else GUN,44)
		if j==1 or j==4:
			for i in 28:
				var b:=Basis(Z,i*TAU/28.)
				_paint(PLATINUM)
				f.box(b.y*(r+.025)+Z*z,Vector3(.01,.068,.043),b*Basis(Y,-.39))
	# The bypass cowl is cut away on both sides to reveal the fuel lines.
	for side:float in [-1.,1.]:
		for j in 7:
			var b:=Basis(Z,(j-3)*.174)
			_paint(BLUE if j%2 else GUN)
			f.box(b.y*.316*side-Z*.132,Vector3(.053,.016,.36),b)
		for j in 5:
			var v:Vector3=X.rotated(Z,(j-2)*.327)*side
			var w:=Z.cross(v)
			var p:=v*.303+Z*.059
			var q:=v*.302-Z*.109+w*.046
			var r:=v*.271-Z*.297+w*.046
			_paint(GOLD if j%2==0 else STEEL)
			f.rod(v*.357+Z*.102,p,.011,.011,7,false)
			f.rod(p,q,.011,.011,7,false)
			f.rod(q,r,.011,.011,7,false)
			_paint(INK)
			f.rod(p-Z*.021,p+Z*.014,.02,.019,8)
			f.rod(q-Z*.016,q+Z*.016,.02,.019,8)
	_rim(-Z*.301,.3,.017,PLATINUM,56)
	_rim(-Z*.056,.326,.008,GOLD,56)
	_paint(GUN)
	f.turned(Vector3.ZERO,[Vector2(.221,-.475),Vector2(.293,-.337),Vector2(.305,-.291)],56,AXLE)
	_paint(INK)
	f.turned(Vector3.ZERO,[Vector2(.219,-.475),Vector2(.245,-.381)],56,AXLE,true)
	_rim(-Z*.466,.224,.008,STEEL,52)
	_paint(BRONZE)
	f.rod(-Z*.49,-Z*.373,.046,.151,32)
	for j in 24:
		var b:=Basis(Z,j*TAU/24.)
		_paint(STEEL)
		f.box(b.y*.262-Z*.4,Vector3(.03,.006,.15),b*Basis(X,-.477))
