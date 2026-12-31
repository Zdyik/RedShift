extends RefCounted
## Line 03. X is the direction of travel, -Z faces the platform. All
## three shells use the same datum, section and rail clearances.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const PEARL:=Color("d3dbe2")
const BLUE:=Color("155477")
const INK:=Color("101b27")
const RUBBER:=Color("11161c")
const GUN:=Color("435364")
const ALLOY:=Color("9aa7b2")
const GOLD:=Color("e5aa54")
const FIRE:=Color("f1761e")
const ICE:=Color("77dafa")
const RED:=Color("ff3317")
const WHITE:=Color("e0f7ff")
const RAW:=Vector2(1000.,1000.)
var f:F
var glass:F

func build(body:F,panes:F,a:float,b:float,doors:Array,lead:int):
	f=body
	glass=panes
	var middle:=(a+b)*.5
	var span:=b-a
	_roof(middle,span)
	_keel(middle,span)
	_windows(a+.12,b-.12,1.,6)
	_windows(a+.12,doors[0]-1.025,-1.,2)
	_windows(doors[0]+1.025,doors[1]-1.025,-1.,3)
	_windows(doors[1]+1.025,b-.12,-1.,2)
	for d:float in doors:_door(d)
	for s:float in [-1.,1.]:
		var x:=b if s>0. else a
		_end_wall(x,s,lead==int(s))
		if lead==int(s):
			f.at=Transform3D(Basis(Y,0. if s>0. else PI),X*x)
			glass.at=f.at
			_cab(lead>0)
			f.at=Transform3D.IDENTITY
			glass.at=f.at
		_route(middle,s)

# Loft height, half-beam, reach and lift at centre. Each horizontal
# section is a flattened ellipse. The windscreen and painted brow share
# their boundary loops, so the dark band never cuts into the fairing.
const SECTIONS:=[
	Vector4(-.742,1.16,1.61,0.),Vector4(-.68,1.296,2.06,.019),
	Vector4(-.574,1.378,2.257,.013),Vector4(-.504,1.419,2.38,.036),
	Vector4(-.427,1.452,2.453,.057),Vector4(-.335,1.472,2.49,.056),
	Vector4(-.252,1.492,2.591,.062),Vector4(-.057,1.503,2.666,.094),
	Vector4(.085,1.503,2.693,.092),Vector4(.126,1.503,2.699,.094),
	Vector4(.425,1.5,2.66,.106),Vector4(.47,1.498,2.637,.11),
	Vector4(.618,1.494,2.561,.125),Vector4(.661,1.492,2.541,.122),
	Vector4(.731,1.491,2.48,.116),Vector4(.78,1.491,2.448,.113),
	Vector4(.96,1.489,2.328,.135),Vector4(1.22,1.48,2.137,.16),
	Vector4(1.54,1.468,1.871,.19),Vector4(1.89,1.449,1.54,.227),
	Vector4(2.21,1.424,1.215,.219),Vector4(2.318,1.412,1.092,.211),
	Vector4(2.369,1.406,1.033,.202),Vector4(2.422,1.39,.957,.194),
	Vector4(2.573,1.337,.761,.166),Vector4(2.721,1.232,.544,.119),
	Vector4(2.844,1.046,.344,.061),Vector4(2.91,.823,.189,.02),
	Vector4(2.931,.544,.081,0.)]
const SEG:=40

static func _point(row:int,t:float)->Vector3:
	var q:Vector4=SECTIONS[row]
	var u:=sin(t*PI*.5)
	var c:=cos(t*PI*.5)
	return Vector3(q.z*c*(1.+.342*u*u),q.x+q.w*c*c,q.y*u)

static func _normal(row:int,t:float)->Vector3:
	var side:=_point(row,t+.001)-_point(row,t-.001)
	var up:=_point(mini(row+1,SECTIONS.size()-1),t)-_point(maxi(0,row-1),t)
	return up.cross(side).normalized()

func _band(mesh:F,row:int,lift:float):
	var first:=mesh._pos.size()
	for j in SEG+1:
		var t:=j*2./SEG-1.
		for i:int in [row,row+1]:
			var n:=_normal(i,t)
			var p:=_point(i,t)
			mesh._v(p+n*lift,n,Vector2(t*2.47,p.y),RAW)
		if j==0:continue
		var k:=first+(j-1)*2
		mesh._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))

func _cab(forward:bool):
	for i in SECTIONS.size()-1:
		match i:
			0,1,4,8,14,21:f.paint(INK,.3,.47)
			2,10,22:f.paint(ALLOY,.235,.79)
			3,11:f.paint(BLUE,.28,.27)
			5:f.paint(ICE if forward else RED,.31,.18,1.28)
			9:f.paint(RUBBER,.26,.27)
			12:f.paint(GOLD,.23,.71)
			15,16,17,18,19,20:
				f.paint(Color("09203a"),.11,.27,0.,F.GLASS)
				glass.paint(Color.WHITE)
				_band(glass,i,.009)
			_:f.paint(PEARL,.29,.265)
		_band(f,i,0.)
		if i in [6,7,10,11,12,13,22,23,24,25,26,27]:
			glass.paint(Color(.46,.46,.46))
			_band(glass,i,.005)
	for row:int in [0,SECTIONS.size()-1]:
		f.paint(GUN if row==0 else PEARL,.39,.32)
		var start:=f._pos.size()
		var normal:=-Y if row==0 else Y
		f._v(X*.015+Y*SECTIONS[row].x,normal,Vector2.ZERO,RAW)
		for j in SEG+1:
			var v:=_point(row,j*2./SEG-1.)
			f._v(v,normal,Vector2(v.x,v.z),RAW)
			if j==0:continue
			var k:=start+j
			if row==0:f._idx.append_array(PackedInt32Array([start,k+1,k]))
			else:f._idx.append_array(PackedInt32Array([start,k,k+1]))
	for s:float in [-1.,1.]:
		# Wrap-around LED blades, recessed into the dark crash beam.
		var hue:=WHITE if forward else RED
		for j in 6:
			var t:=s*(.234+j*.081)
			var lo:=_point(9,t)
			var hi:=_point(10,t)
			var centre:=(lo+hi)*.5
			var n:=_normal(9,t)
			var u:=Y.cross(n).normalized()
			var turn:=Basis(u,n.cross(u),n)
			var wide:=_point(9,t+.04).distance_to(_point(9,t-.04))
			f.paint(GUN,.29,.66)
			f.bevel(centre+n*.022,Vector3(wide-.006,.206,.061),turn,.016)
			f.paint(INK,.22,.16)
			f.box(centre+n*.054,Vector3(wide-.017,.166,.016),turn)
			var lens:=centre+n*.071+turn.y*(.012-j*.004)
			f.paint(ALLOY,.245,.7)
			f.bevel(lens,Vector3(wide*.852,.102,.027),turn,.012)
			for k:float in [-1.,0.,1.]:
				var inset:=lens+n*.017+turn.x*(k*wide*.268)
				f.paint(RUBBER,.38,.15)
				f.bevel(inset,Vector3(wide*.244,.083,.021),turn,.006)
				f.paint(hue,.19,.12,2.25 if forward else 1.89)
				f.pivot=Vector2(wide*.1055,972.)
				f.panel(inset+n*.011,Vector2(wide*.211,.069),turn)
				f.pivot=Vector2.INF
			f.paint(GOLD if forward else RED,.25,.11,1.39)
			f.box(centre+n*.066+turn.y*.072,Vector3(wide-.019,.012,.014),turn)
		# Windshield border, wiper arm, rubber blade and actuator.
		for i in range(14,22):
			var t:=s*.748
			f.paint(INK,.25,.43)
			f.rod(_point(i,t),_point(i+1,t),.023,-1.,7,false)
		var hub:=_point(14,.372*s)+X*.038
		var pivot:=_point(16,.273*s)+X*.047
		f.paint(GUN,.31,.77)
		f.rod(hub-X*.04,hub+X*.028,.052,-1.,10)
		f.paint(RUBBER,.51,.2)
		f.rod(hub,pivot,.017,-1.,7)
		f.paint(ALLOY,.23,.76)
		f.rod(hub+X*.028,hub+X*.039,.026,-1.,9)
		f.rod(pivot-X*.024,pivot+X*.014,.033,-1.,8)
		for j in 7:
			var u:=s*(.089+j*.051)
			f.paint(RUBBER,.46,.26)
			f.rod(_point(16,u)+X*.046,_point(16,u+s*.051)+X*.046,.014,-1.,6,false)
			f.paint(GUN,.25,.68)
			f.rod(_point(16,u)+X*.059,_point(16,u+s*.051)+X*.059,.008,-1.,5,false)
		# Cooling slot and running light tucked into the cheek.
		for i in 8:
			var t:=s*(.526+i*.045)
			f.paint(INK,.46,.41)
			f.rod(_point(6,t),_point(7,t+.024*s),.025,-1.,6)
		f.paint(GOLD,.27,.63)
		f.rod(_point(3,s*.48),_point(2,s*.487),.029,-1.,8)
		# A recessed marker pod at the end of the light bar.
		var t0:=.822*s
		var marker:=_point(9,t0).lerp(_point(10,t0),.5)
		var normal:=_normal(9,t0)
		var axis:=Y.cross(normal).normalized()
		var bracket:=Basis(axis,normal.cross(axis),normal)
		f.paint(ALLOY,.37,.72)
		f.bevel(marker+normal*.016,Vector3(.384,.124,.048),bracket,.019)
		f.paint(INK,.27,.42)
		f.box(marker+normal*.043,Vector3(.341,.087,.016),bracket)
		f.paint(FIRE if forward else RED,.25,.18,1.12)
		for i in 4:
			f.box(marker+normal*.056+axis*((i-1.5)*.075),Vector3(.059,.054,.018),bracket)
	# Raised route plate on the relatively flat centre of the nose.
	var face:=Basis(Y,PI*.5)*Basis(X,-.127)
	var plate:=Vector3(2.70,.382,0)
	f.paint(ALLOY,.3,.62)
	f.bevel(plate,Vector3(.682,.288,.055),face,.026)
	f.paint(INK,.37,.33)
	f.bevel(plate+face.z*.03,Vector3(.649,.256,.027),face,.013)
	_digits(plate+face.z*.046,face,.19,WHITE if forward else RED)
	f.paint(BLUE,.3,.29)
	f.bevel(Vector3(2.612,-.17,0),Vector3(.098,.22,.645),Basis(Z,.327),.032)
	f.paint(INK,.37,.43)
	f.bevel(Vector3(2.676,-.158,0),Vector3(.052,.122,.391),Basis(Z,.327),.022)
	for i in 6:
		f.paint(GUN,.29,.66)
		f.box(Vector3(2.703,-.157,(i-2.5)*.055),Vector3(.017,.095,.016),Basis(Z,.327))

func _digits(p:Vector3,b:Basis,h:float,colour:Color):
	f.paint(colour,.32,.0,1.66)
	for digit in 2:
		var centre:=p+b.x*(digit-.5)*h*.87
		for s:float in [-1.,1.]:
			f.box(centre+b.y*(h*.424*s),Vector3(h*.54,h*.122,.009),b)
			for side:float in [-1.,1.]:
				if digit==1 and side<0.:continue
				f.box(centre+b.x*(side*h*.265)+b.y*(s*h*.215),Vector3(h*.119,h*.386,.009),b)
		if digit==1:f.box(centre,Vector3(h*.51,h*.112,.009),b)

func _route(mid:float,s:float):
	var turn:=Basis(Y,0. if s>0. else PI)
	var p:=Vector3(mid,.328,s*1.502)
	f.paint(INK,.37,.42)
	f.bevel(p,Vector3(1.158,.479,.061),turn,.029)
	f.paint(GUN,.4,.61)
	for dy:float in [-.218,.218]:
		f.box(p+turn.y*dy+turn.z*.032,Vector3(1.103,.026,.033),turn)
	f.paint(ALLOY,.31,.6)
	for sx:float in [-.531,.531]:
		for sy:float in [-.17,.17]:
			var pin:=p+turn*Vector3(sx,sy,.03)
			f.rod(pin,pin+turn.z*.009,.012,-1.,7)
	_digits(p+turn.z*.035,turn,.353,Color("d7eced"))
	for i in 3:
		f.paint(GOLD if i==0 else ICE,.29,.23,1.13)
		f.box(p+turn*Vector3(-.495+i*.05,0,.035),Vector3(.022,.299,.009),turn*Basis(Z,-.18))

# Make the reveal and the glass from matching rings. A single broad
# pane is centred on the rider in the second coach, with no post in view.
func _window(p:Vector3,w:float,h:float,s:float,sliding:=false):
	var r:=.124 if sliding else .179
	var kind:=F.DOOR if sliding else F.PLAIN
	var cuts:=[Vector3(0,0,.0),Vector3(.046,.021,.008),Vector3(.078,.015,.057),Vector3(.094,-.035,r)]
	var normal:=Z*s
	var order:=PackedInt32Array()
	for layer in 3:
		f.paint([INK,GUN,RUBBER][layer],.34,.47 if layer==1 else .17,0.,kind)
		var first:=f._pos.size()
		for j in 16:
			var corner:=int(j/4)
			var q:=PI*.5*(corner+(j%4)/3.)
			var dir:=Vector2(cos(q),sin(q))
			var sign2:=Vector2(1. if corner in [0,3] else -1.,1. if corner<2 else -1.)
			for slice:int in [layer,layer+1]:
				var data:Vector3=cuts[slice]
				var radius:=maxf(data.z,.001)
				var xy:Vector2=sign2*(Vector2(w,h)*.5-Vector2.ONE*(data.x+radius))+dir*radius
				var n:=normal if layer<2 else (normal-Vector3(dir.x,dir.y,0)*.58).normalized()
				f._v(p+Vector3(xy.x,xy.y,s*data.y),n,xy,RAW)
				if layer==2 and slice==3:
					order.append(glass._pos.size())
					glass._v(p+Vector3(xy.x,xy.y,-s*.034),normal,xy,Vector2.ZERO)
		for j in 16:
			var a:=first+j*2
			var b:=first+((j+1)%16)*2
			if s>0.:f._idx.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1]))
			else:f._idx.append_array(PackedInt32Array([a,b,a+1,b,b+1,a+1]))
	for j in range(1,15):
		glass._idx.append_array(PackedInt32Array([order[0],order[j+1],order[j]]))

func _windows(a:float,b:float,s:float,count:int):
	var pitch:=(b-a)/count
	var width:=b-a
	var c:=Vector3((a+b)*.5,.325,1.433*s)
	f.paint(INK,.39,.37)
	f.box(c,Vector3(width,.794,.093))
	f.paint(ALLOY,.32,.65)
	f.box(c+Vector3(0,.373,.038*s),Vector3(width,.053,.08))
	for i in count:
		var x:=a+pitch*(i+.5)
		f.paint(PEARL,.34,.25)
		f.pivot=Vector2(pitch*.5-.006,976.)
		f.box(Vector3(x,.319,s*1.475),Vector3(pitch-.012,.684,.047))
		f.pivot=Vector2.INF
		# Each service bay has one release socket and a pair of recessed
		# stiffeners. Keep the surface under the sweep of the open door.
		var turn:=Basis(Y,0. if s>0. else PI)
		var face:=Vector3(x,.456,s*1.499)
		for k:float in [-1.,1.]:
			var rib:=face+Y*k*.063
			f.paint(Color("919fae"),.4,.26)
			f.panel(rib+turn.z*.001,Vector2(pitch-.316,.023),turn)
			f.paint(PEARL,.33,.27)
			f.panel(rib-Y*.004+turn.z*.003,Vector2(pitch-.338,.013),turn)
		var socket:=face+X*(.5*pitch-.155)+Y*.112
		f.paint(GUN,.38,.55)
		f.bevel(socket,Vector3(.126,.056,.009),Basis.IDENTITY,.002)
		f.paint(RUBBER,.58,.15)
		f.panel(socket+turn.z*.006,Vector2(.089,.021),turn)
		f.paint(ALLOY,.33,.66)
		f.panel(socket+turn.z*.008,Vector2(.032,.013),turn)
		f.paint(BLUE,.31,.22)
		f.box(Vector3(x,.048,s*1.503),Vector3(pitch-.008,.157,.02))
		f.paint(GOLD,.27,.67)
		f.box(Vector3(x,.146,s*1.501),Vector3(pitch-.014,.023,.018))
		f.paint(INK,.34,.24)
		f.box(Vector3(x-pitch*.5+.045,1.514,s*1.421),Vector3(.086,1.63,.113))
		f.box(Vector3(x,2.291,s*1.423),Vector3(pitch,.166,.113))
		_window(Vector3(x,1.511,s*1.485),pitch,1.691,s)
	f.paint(INK,.36,.17)
	f.box(Vector3(b-.04,1.514,s*1.421),Vector3(.079,1.63,.113))

func _door(d:float):
	f.paint(GUN,.33,.63)
	f.box(Vector3(d,.002,-1.487),Vector3(2.039,.044,.217))
	f.box(Vector3(d,2.328,-1.483),Vector3(2.047,.177,.157))
	f.paint(GOLD,.41,.51)
	f.box(Vector3(d,.028,-1.566),Vector3(1.84,.012,.039))
	for s:float in [-1.,1.]:
		var pivot:=Vector2(s*.80,0.)
		var x:=d+s*.466
		f.paint(INK,.38,.56)
		f.box(Vector3(d+s*.973,1.172,-1.448),Vector3(.112,2.341,.113))
		f.paint(FIRE,.36,.18)
		f.box(Vector3(d+s*.978,1.126,-1.504),Vector3(.068,2.235,.014))
		var lintel:=Vector3(d+s*.448,2.339,-1.569)
		f.paint(INK,.44,.27)
		f.bevel(lintel,Vector3(.832,.088,.035),Basis.IDENTITY,.009)
		f.paint(ICE,.28,.09,1.97)
		for i in 3:
			f.panel(lintel+X*(i-1)*.263-Z*.018,Vector2(.247,.049),Basis(Y,PI))
		f.paint(ALLOY,.35,.65)
		f.box(lintel+Y*.054,Vector3(.863,.018,.062))
		# Shielded downward illumination on the threshold.
		f.paint(WHITE,.38,.07,2.32)
		f.panel(lintel-Y*.046,Vector2(.769,.029),Basis(X,PI*.5))
		f.pivot=pivot
		glass.pivot=pivot
		f.paint(PEARL,.334,.25,0.,F.DOOR)
		# The door's X payload is the motor travel. The second component
		# identifies the sliding kick panel without changing that travel.
		f.pivot=Vector2(pivot.x,976.)
		f.bevel(Vector3(x,.385,-1.539),Vector3(.917,.701,.047),Basis.IDENTITY,.008)
		f.pivot=pivot
		f.bevel(Vector3(x,2.152,-1.539),Vector3(.917,.181,.047),Basis.IDENTITY,.007)
		# Recessed inspection cover over the carrier bogie. Retaining
		# sockets at each end, interrupted burnish along the pressed return.
		var lid:=Vector3(x,2.151,-1.563)
		f.paint(GUN,.4,.48,0.,F.DOOR)
		f.bevel(lid,Vector3(.712,.117,.012),Basis.IDENTITY,.002)
		f.paint(ALLOY,.38,.61,0.,F.DOOR)
		f.bevel(lid-Z*.006,Vector3(.692,.096,.009),Basis.IDENTITY,.0018)
		f.paint(INK,.47,.24,0.,F.DOOR)
		f.box(lid-Z*.011,Vector3(.438,.021,.004))
		for k:float in [-1.,1.]:
			var pin:=lid+X*k*.301-Z*.01
			f.rod(pin,pin-Z*.006,.021,.019,10)
			f.paint(PEARL,.33,.27,0.,F.DOOR)
			f.box(pin-Z*.007,Vector3(.024,.005,.002),Basis(Z,k*.437))
			f.paint(INK,.47,.24,0.,F.DOOR)
		_window(Vector3(x,1.395,-1.561),.918,1.329,-1.,true)
		f.paint(BLUE,.32,.27,0.,F.DOOR)
		f.box(Vector3(x,.114,-1.569),Vector3(.913,.13,.022))
		f.paint(RUBBER,.54,.1,0.,F.DOOR)
		f.box(Vector3(d+s*.027,1.131,-1.558),Vector3(.046,2.202,.063))
		f.paint(FIRE,.4,.16,0.,F.DOOR)
		f.box(Vector3(d+s*.064,1.131,-1.586),Vector3(.046,2.202,.017))
		f.paint(GUN,.31,.65,0.,F.DOOR)
		f.bevel(Vector3(x,.448,-1.569),Vector3(.291,.096,.022),Basis.IDENTITY,.004)
		for h:float in [.315,.578]:
			f.paint(Color("8996a2"),.41,.47,0.,F.DOOR)
			f.bevel(Vector3(x,h,-1.565),Vector3(.644,.031,.009),Basis.IDENTITY,.0018)
			f.paint(PEARL,.36,.25,0.,F.DOOR)
			f.box(Vector3(x,h-.004,-1.57),Vector3(.618,.018,.003))
		f.paint(GUN,.31,.65,0.,F.DOOR)
		# Recessed lower kick plate and hinge caps travel with each leaf.
		f.box(Vector3(x,.207,-1.57),Vector3(.793,.02,.019))
		f.box(Vector3(x,.678,-1.57),Vector3(.793,.024,.019))
		for q:float in [-1.,1.]:
			f.box(Vector3(x+q*.389,.442,-1.57),Vector3(.013,.474,.019))
			for top:float in [.252,.631]:
				f.rod(Vector3(x+q*.351,top,-1.562),Vector3(x+q*.351,top,-1.581),.014,-1.,6)
		# A sliding shoe seats in the lower track below the blue band.
		f.paint(INK,.55,.16,0.,F.DOOR)
		f.box(Vector3(x,.102,-1.582),Vector3(.742,.051,.007))
		f.paint(ALLOY,.43,.67,0.,F.DOOR)
		for rail:float in [-1.,1.]:
			f.box(Vector3(x,.102+rail*.013,-1.587),Vector3(.713,.006,.004))
		for j in 3:
			f.paint(GOLD,.4,.36,0.,F.DOOR)
			f.box(Vector3(x-.083+j*.083,.448,-1.585),Vector3(.029,.073,.012),Basis(Z,-.42))
		f.pivot=Vector2.INF
		glass.pivot=Vector2.INF

func _roof(mid:float,span:float):
	# Matching curved shoulders above the windows, with twin cable rails.
	f.paint(PEARL,.32,.26)
	f.pivot=Vector2(mid+700.,977.)
	f.box(Vector3(mid,2.819,0),Vector3(span,.197,1.812))
	f.pivot=Vector2.INF
	for s:float in [-1.,1.]:
		for j in range(21,SECTIONS.size()-1):
			f.paint(INK if j==21 else (GOLD if j==22 else PEARL),.32,.29)
			var base:=f._pos.size()
			for dx:float in [-1.,1.]:
				for row:int in [j,j+1]:
					var section:Vector4=SECTIONS[row]
					var n:=_normal(row,s)
					var x:=mid+dx*span*.5
					f._v(Vector3(x,section.x,section.y*s),n,Vector2(x,section.x-section.y),Vector2(mid+700.,977.))
			if s>0.:f._idx.append_array(PackedInt32Array([base,base+1,base+2,base+2,base+1,base+3]))
			else:f._idx.append_array(PackedInt32Array([base,base+2,base+1,base+2,base+3,base+1]))
		f.paint(GUN,.34,.54)
		f.box(Vector3(mid,2.622,s*1.172),Vector3(span,.107,.343),Basis(X,.47*s))
		f.paint(INK,.33,.34)
		f.box(Vector3(mid,2.412,s*1.374),Vector3(span,.133,.088))
		for k in 9:
			var c:=Vector3(mid+(k-4)*span/9.,2.422,s*1.425)
			f.paint(ICE,.3,.0,1.03)
			f.box(c,Vector3(span/9.-.086,.031,.017))
			f.paint(GUN,.42,.47)
			f.box(c-X*(span/18.-.034),Vector3(.053,.114,.032))
		f.paint(GUN,.32,.69)
		f.rod(Vector3(mid-span*.5+.21,2.929,s*.937),Vector3(mid+span*.5-.21,2.929,s*.937),.044,-1.,8)
		for i in 9:
			f.box(Vector3(mid+(i-4)*span*.115,2.906,s*.937),Vector3(.134,.11,.19))
		var cap:=Vector3(mid+s*span*.29,2.987,0)
		f.paint(GUN,.36,.57)
		f.bevel(cap,Vector3(3.15,.185,1.543),Basis.IDENTITY,.066)
		f.paint(PEARL,.41,.28)
		f.bevel(cap+Y*.097,Vector3(3.025,.13,1.466),Basis.IDENTITY,.045)
		for j:float in [-1.,1.]:
			var p:=cap+Vector3(j*.737,.159,0)
			f.paint(INK,.45,.27)
			f.rod(p,p+Y*.026,.593,-1.,22)
			f.paint(ALLOY,.37,.7)
			f.ring(p+Y*.034,Y,.568,.027,24,5)
			f.paint(GUN,.4,.54)
			for k in 11:
				var turn:=Basis(Y,TAU*k/11.)
				f.box(p+Y*.034+turn*X*.289,Vector3(.462,.038,.097),turn*Basis(Y,.265))
			f.paint(GOLD,.36,.64)
			f.rod(p+Y*.02,p+Y*.082,.132,-1.,12)
			# Two slender crossed guards bolt to the service ring.
			f.paint(ALLOY,.38,.62)
			for d:float in [-1.,1.]:
				f.box(p+Y*.087,Vector3(1.194,.012,.028),Basis(Y,d*PI*.25))
				for q:float in [-1.,1.]:
					var support:=p+Vector3(d*.412,.039,q*.412)
					f.rod(support,support+Y*.061,.028,-1.,6)
	f.paint(GUN,.42,.54)
	f.bevel(Vector3(mid,2.982,0),Vector3(span*.286,.147,1.23),Basis.IDENTITY,.044)
	f.paint(INK,.49,.29)
	for i in 16:
		f.box(Vector3(mid+(i-7.5)*.18,3.06,0),Vector3(.098,.016,.947))

func _keel(mid:float,span:float):
	f.paint(INK,.46,.31)
	f.bevel(Vector3(mid,-.388,0),Vector3(span,.55,2.847),Basis.IDENTITY,.118)
	f.paint(GUN,.42,.55)
	f.bevel(Vector3(mid,-.767,0),Vector3(span-.25,.313,2.062),Basis.IDENTITY,.114)
	for s:float in [-1.,1.]:
		f.paint(BLUE,.35,.28)
		f.box(Vector3(mid,-.131,s*1.434),Vector3(span,.254,.152))
		f.paint(INK,.41,.32)
		f.box(Vector3(mid,-.226,s*1.516),Vector3(span,.079,.024))
		f.paint(ICE,.29,.03,1.96,F.CHASE)
		for k in 9:
			var light:=Vector3(mid+(k-4)*span/9.,-.226,s*1.53)
			f.panel(light,Vector2(span/9.-.051,.041),Basis(Y,PI if s<0. else 0.))
		f.paint(GOLD,.34,.65)
		f.box(Vector3(mid,-.311,s*1.461),Vector3(span,.049,.084))
		var pitch:=span/9.
		for i in 9:
			var x:=mid+(i-4)*pitch
			f.paint(PEARL,.36,.29)
			f.box(Vector3(x,-.519,s*1.408),Vector3(pitch-.023,.323,.088),Basis(X,-s*.27))
			if i%3==1:
				f.paint(INK,.45,.46)
				for j in 7:f.box(Vector3(x+(j-3)*.081,-.511,s*1.459),Vector3(.054,.186,.026),Basis(X,-s*.27)*Basis(Z,.26))
		for end:float in [-1.,1.]:
			var p:=Vector3(mid+end*span*.294,-.841,s*1.053)
			f.paint(INK,.43,.53)
			f.bevel(p,Vector3(2.012,.497,.343),Basis.IDENTITY,.066)
			for j:float in [-1.,1.]:
				var q:=p+X*j*.545
				f.paint(ALLOY,.4,.71)
				f.rod(q,q+Z*s*.19,.193,-1.,12)
				f.paint(GUN,.35,.43)
				f.rod(q+Z*s*.191,q+Z*s*.227,.162,-1.,12)
				f.paint(GOLD,.32,.72)
				f.rod(q+Z*s*.229,q+Z*s*.243,.085,-1.,8)

func _end_wall(x:float,s:float,cab:bool):
	var keep:=f.at
	# Local +Z always points into the saloon. Hardware stays in the
	# original end zone, clear of the side-door motion and seat frames.
	f.at=keep*Transform3D(Basis(Y,-s*PI*.5),X*x)
	f.paint(GUN,.39,.35)
	f.box(Vector3(0,1.327,.058),Vector3(2.755,2.72,.128))
	f.paint(INK,.37,.39)
	f.bevel(Vector3(0,1.11,.126),Vector3(1.36,2.22,.055),Basis.IDENTITY,.009)
	for lane:float in [-1.,1.]:
		var p:=X*lane*.307
		f.paint(PEARL,.38,.22)
		f.bevel(p+Vector3(0,1.09,.16),Vector3(.59,2.14,.046),Basis.IDENTITY,.009)
		f.paint(ALLOY,.35,.71)
		f.bevel(p+Vector3(0,1.51,.184),Vector3(.501,.855,.037),Basis.IDENTITY,.007)
		f.paint(RUBBER,.61,.04)
		f.bevel(p+Vector3(0,1.51,.198),Vector3(.476,.826,.033),Basis.IDENTITY,.006)
		f.paint(Color("184269"),.12,.31,.0,F.GLASS)
		f.bevel(p+Vector3(0,1.51,.212),Vector3(.429,.769,.022),Basis.IDENTITY,.004)
		f.paint(ICE,.26,.04,.53)
		for k in 3:f.panel(p+Vector3(0,1.65-k*.019,.224),Vector2(.383,.006))
		f.paint(GUN,.43,.39)
		f.bevel(p+Vector3(0,.212,.184),Vector3(.553,.303,.018),Basis.IDENTITY,.003)
		f.paint(ALLOY,.36,.6)
		for j in 5:f.box(p+Vector3(0,.109+.051*j,.194),Vector3(.472,.012,.012))
		f.paint(BLUE,.4,.28)
		f.box(p+Vector3(0,.557,.184),Vector3(.588,.183,.014))
		f.paint(GOLD,.37,.54)
		f.box(p+Vector3(0,.683,.184),Vector3(.586,.027,.012))
		f.paint(RUBBER,.59,.04)
		f.box(Vector3(lane*.017,1.094,.188),Vector3(.025,2.136,.026))
		# Handhold, face plate and hinge pins for the end doors.
		var grip:=Vector3(lane*.099,.917,.19)
		f.paint(INK,.43,.12)
		f.bevel(grip,Vector3(.119,.289,.023),Basis.IDENTITY,.004)
		f.paint(ALLOY,.32,.72)
		for dir:float in [-1.,1.]:
			var pad:=grip+Y*.097*dir
			f.rod(pad,pad+Z*.065,.023,.015,9)
		f.rod(grip+Z*.061-Y*.113,grip+Z*.061+Y*.113,.016,-1.,9)
		var jamb:=X*lane*.65
		f.paint(ALLOY,.36,.66)
		f.bevel(jamb+Vector3(0,1.108,.172),Vector3(.059,2.183,.076),Basis.IDENTITY,.01)
		f.paint(GUN,.32,.61)
		for y in [.279,.958,1.937]:
			f.rod(jamb+Vector3(0,y-.071,.213),jamb+Vector3(0,y+.071,.213),.022,-1.,8)
		var wall:=Vector3(lane*.972,1.124,.131)
		f.paint(PEARL,.39,.16)
		f.bevel(wall,Vector3(.545,2.138,.038),Basis.IDENTITY,.007)
		f.paint(INK,.47,.23)
		for j in 6:
			f.panel(wall+Vector3(0,-.79+j*.048,.021),Vector2(.432,.021))
		f.paint(GOLD,.41,.35)
		f.box(wall+Vector3(0,-.364,.023),Vector3(.545,.033,.012))
		if lane>0.:_intercom(wall+Vector3(0,.143,.031))
		else:
			f.paint(GUN,.38,.53)
			f.bevel(wall+Vector3(0,.268,.03),Vector3(.439,.275,.034),Basis.IDENTITY,.006)
			f.paint(Color.WHITE,.39,.08,.91,F.ART)
			f.panel(wall+Vector3(0,.268,.048),Vector2(.409,.2045),Basis.IDENTITY,29,Vector2(4,8))
			f.paint(ALLOY,.34,.74)
			f.rod(wall+Vector3(0,-.133,.048),wall+Vector3(0,.065,.048),.018,-1.,10)
			for y:float in [-.132,.064]:
				var foot:=wall+Y*y
				f.rod(foot,foot+Z*.05,.026,.018,9)
	f.paint(INK,.37,.22)
	f.bevel(Vector3(0,2.107,.197),Vector3(.728,.072,.057),Basis.IDENTITY,.009)
	f.paint(FIRE if cab else ICE,.28,.12,1.43)
	f.panel(Vector3(0,2.106,.227),Vector2(.687,.03))
	if not cab:_bellows()
	f.at=keep

func _intercom(p:Vector3):
	f.paint(INK,.42,.21)
	f.bevel(p,Vector3(.285,.472,.068),Basis.IDENTITY,.012)
	f.paint(FIRE,.4,.17)
	f.bevel(p+Z*.036,Vector3(.256,.442,.024),Basis.IDENTITY,.004)
	f.paint(INK,.46,.24)
	for j in 6:
		f.box(p+Vector3(0,.048+.023*j,.05),Vector3(.173,.012,.006))
	var key:=p+Vector3(0,-.092,.048)
	f.paint(ALLOY,.31,.71)
	f.rod(key,key+Z*.021,.087,.079,16)
	f.paint(RED,.33,.18,.19)
	f.rod(key+Z*.021,key+Z*.036,.061,.057,16)
	f.paint(WHITE,.31,.15,1.04)
	f.panel(key+Z*.037,Vector2(.011,.043))
	f.panel(key+Vector3(0,-.033,.037),Vector2(.011,.011))
	f.panel(p+Vector3(0,.189,.049),Vector2(.061,.012))

func _bellows():
	# Two mirrored 150 mm halves meet at the coupling plane. Flexible
	# folds cover the gangway and metal tie plates span the lower sill.
	f.paint(RUBBER,.69,.04)
	f.bevel(Vector3(0,1.179,-.075),Vector3(2.349,2.545,.15),Basis.IDENTITY,.027)
	for i in 4:
		f.paint(GUN if i in [0,3] else Color("29323a"),.52,.29)
		f.bevel(Vector3(0,1.179,-.019-i*.036),Vector3(2.467,2.637,.024),Basis.IDENTITY,.005)
	for side:float in [-1.,1.]:
		var post:=Vector3(side*1.295,1.25,-.021)
		f.paint(PEARL,.36,.22)
		f.bevel(post,Vector3(.109,2.535,.084),Basis.IDENTITY,.016)
		for j in 5:
			var clip:=post+Y*(j-2)*.532
			f.paint(GUN,.4,.52)
			f.box(clip,Vector3(.151,.093,.119))
			f.paint(ALLOY,.34,.68)
			f.rod(clip+X*side*.074,clip+X*side*.083,.026,-1.,6)
		f.paint(FIRE,.43,.16)
		f.bevel(post+Y*1.027,Vector3(.131,.185,.089),Basis.IDENTITY,.013)
		var ram:=Vector3(side*.924,-.411,0)
		f.paint(GUN,.4,.67)
		f.rod(ram+Z*.085,ram-Z*.068,.152,.137,14)
		f.paint(ALLOY,.29,.73)
		f.rod(ram-Z*.068,ram-Z*.15,.092,-1.,14)
		f.paint(GOLD,.38,.57)
		f.rod(ram-Z*.056,ram-Z*.074,.149,-1.,14)
		f.paint(RUBBER,.67,.04)
		for j in 2:
			var cable:=Vector3(side*(1.127+j*.083),-.213,0)
			f.rod(cable,cable-Z*.086-Y*.22,.026,-1.,7,false)
			f.rod(cable-Z*.086-Y*.22,cable-Z*.15-Y*.289,.026,-1.,7,false)
	f.paint(GUN,.4,.58)
	f.bevel(Vector3(0,-.489,-.065),Vector3(.747,.302,.17),Basis.IDENTITY,.026)
	f.paint(GOLD,.34,.65)
	f.box(Vector3(0,-.437,-.131),Vector3(.776,.061,.026))
