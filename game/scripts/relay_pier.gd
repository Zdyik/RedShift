extends RefCounted
## The north canal bridges on the three central Tideglass facets.
## Local zero is the portal. The dry span is 5.84 m wide with its deck at
## 0.1815 m, 10 m north of the portal. Keep the centre open for boarding.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("182b37")
const PATINA:=Color("31777a")
const ENAMEL:=Color("d1d5c7")
const BRONZE:=Color("c78f50")
const CORAL:=Color("ca5436")
const BULB:=Color("ffdc95")
const TEAK:=Color("a15d32")

static func fit(root:StaticBody3D,f:F,site:int,tint:Color):
	for s:float in [-1.,1.]:
		match site:
			0:
				_seat(root,f,Vector3(3.76*s,.205,.51))
				_seat(root,f,Vector3(2.35*s,.1815,-12.19),s*PI*.5)
			1:
				_scope(root,f,Vector3(2.189*s,.1815,-10.88-.63*s),s)
				_scope(root,f,Vector3(3.233*s,.205,.8),s)
				_handrail(root,f,s)
			2:
				_grow(root,f,Vector3(s*2.502,.1815,-12.114),s*PI*.5,1)
				_grow(root,f,Vector3(s*3.989,.205,.097),PI+.264*s,2)
		# Structural knee on the back of the portal, clear of the letters.
		f.paint([BRONZE,CORAL,PATINA][site],.36,.53)
		f.rod(Vector3(s*6.,2.743,.206),Vector3(s*4.018,5.083,.206),.13,.082,10)
		var hub:=X*s*6.
		f.rod(hub+Y*.201,hub+Y*.734,.724,.612,12)
		f.paint(INK,.34,.53)
		f.rod(hub+Y*.683,hub+Y*.813,.626,.585,12)
		Kit.cylinder_part(root,hub+Y*.481,.69,.621)
	if site==0:
		_shelter(root,f)
		f.paint(BRONZE,.34,.61)
		f.rod(Vector3(0,4.793,-.247),Vector3(0,5.06,-.247),.093,-1.,10)
		_clock(f,Vector3(0,4.082,-.247),.748)
	elif site==1:
		# Opposed fan ribs frame the view towards each bank.
		for s:float in [-1.,1.]:
			for i in 6:
				var foot:=Vector3(s*(5.74-.102*i),.206,.396)
				var tip:=Vector3(s*(4.82-.55*i),3.38+.285*i,.396)
				f.paint(CORAL.lerp(ENAMEL,i*.122),.37,.46)
				f.rod(foot,tip,.086,.044,10)
				f.paint(BULB,.32,.31,.64)
				f.ball(tip,Vector3.ONE*.091,10,5)
			Kit.box_part(root,Vector3(s*5.136,1.158,.396),Vector3(1.473,1.89,.197))
	else:
		for s:float in [-1.,1.]:
			f.paint(PATINA,.47,.41)
			f.rod(Vector3(s*4.82,3.014,.1),Vector3(s*4.82,4.99,.1),.052,-1.,8)
	# Different metal edging and controls stay outside the game / rotate label.
	for s:float in [-1.,1.]:
		var side:=Vector3(s*1.046,.691,-4.638)
		f.paint(INK,.31,.49)
		f.bevel(side,Vector3(.199,1.086,.948),Basis.IDENTITY,.054)
		f.paint([BRONZE,CORAL,PATINA][site],.32,.58)
		f.rod(side+Y*.54,side+Y*.608,.123,.109,16)
		f.paint(tint,.32,.31,.62)
		f.rod(side+Y*.606,side+Y*.622,.089,-1.,16)

static func _seat(root:StaticBody3D,f:F,at:Vector3,yaw:=PI):
	var axes:=Basis(Y,yaw)
	f.at=Transform3D(axes,at)
	for s:float in [-1.,1.]:
		var leg:=X*s*.915
		f.paint(INK,.32,.67)
		f.bevel(leg+Y*.043,Vector3(.241,.086,.614))
		f.rod(leg+Y*.048,leg+Y*.409,.096,.067,10)
		f.rod(leg-Z*.302+Y*.408,leg+Z*.271+Y*.408,.057,-1.,10)
		f.rod(leg-Z*.233+Y*.411,leg-Z*.355+Y*1.05,.046,-1.,10)
		f.paint(BRONZE,.28,.73)
		f.rod(leg+Y*.709-Z*.293,leg+Y*.709+Z*.153,.041,-1.,10)
		f.rod(leg+Z*.154+Y*.71,leg+Z*.154+Y*.449,.032,-1.,10)
	for i in 10:
		f.paint(TEAK.lerp(BRONZE,.11*(i%3)),.45,.05,0.,F.TIMBER)
		var p:=Vector3(0,.49,i*.103-.218) if i<5 else Vector3(0,.599+(i-5)*.105,-.23-(i-5)*.019)
		f.bevel(p,Vector3(2.323,.058,.097),Basis(X,0. if i<5 else 1.38),.012)
	Kit.box_part(root,f.at*Vector3(0,.259,0),Vector3(2.328,.518,.563),axes)
	Kit.box_part(root,f.at*Vector3(0,.76,-.289),Vector3(2.328,.614,.137),axes)
	f.at=Transform3D.IDENTITY

static func _shelter(root:StaticBody3D,f:F):
	# A rolled canopy over a pair of facing waiting benches. The third
	# transverse rib also carries the illuminated dial on the approach.
	for dz:float in [-2.949,0.,2.949]:
		var z:=-12.189+dz
		for s:float in [-1.,1.]:
			var foot:=Vector3(2.815*s,.18,z)
			f.paint(INK,.41,.62)
			f.rod(foot,foot+Y*2.967,.121,.081,10)
			f.paint(BRONZE,.31,.69)
			f.rod(foot,foot+Y*.203,.187,.146,10)
			f.rod(foot+Y*1.927,foot+Y*3.002-X*s*.909,.074,.049,8)
			Kit.cylinder_part(root,foot+Y*1.43,.128,2.86)
		f.paint(INK,.35,.66)
		f.bevel(Vector3(0,3.187,z),Vector3(5.942,.17,.182))
		for j in range(-4,5):
			f.rod(Vector3(j*.62,3.24,z),Vector3(j*.62,3.89-.082*j*j*.41,z),.034,-1.,7)
	for i in range(-5,5):
		var x:=float(i)+.5
		var p:=Vector3(x*.619,3.93-.033*x*x,-12.189)
		f.paint(ENAMEL,.37,.31)
		f.box(p,Vector3(.71,.089,6.538),Basis(Z,atan(-.1066*x)))
		f.paint(BRONZE,.32,.62)
		f.box(p-Y*.056,Vector3(.053,.057,6.544))
	_clock(f,Vector3(0,2.803,-9.181),.441)

static func _clock(f:F,p:Vector3,r:float):
	f.paint(INK,.37,.32)
	f.rod(p-Z*.067,p+Z*.067,r,-1.,32)
	f.paint(BRONZE,.28,.67)
	f.ring(p+Z*.062,Z,r,.048,36,6)
	f.ring(p-Z*.062,Z,r,.048,36,6)
	for s:float in [-1.,1.]:
		var face:=p+Z*s*.069
		f.paint(ENAMEL,.36,.07)
		f.rod(face,face+Z*s*.012,r*.89,-1.,32)
		f.paint(INK,.37,.31)
		for i in 12:
			var turn:=Basis(Z,i*TAU/12.)
			f.box(face+Z*s*.016+turn.y*r*.723,Vector3(.036,.213*r,.014),turn)
		f.rod(face+Z*s*.031,face+Z*s*.031+Vector3(s*.603,.317,0)*r,.032,.014,8)
		f.rod(face+Z*s*.031,face+Z*s*.031+Vector3(-s*.328,.29,0)*r,.048,.022,8)

static func _scope(root:StaticBody3D,f:F,p:Vector3,s:float):
	var hub:=p+Y*1.427
	var axis:=Vector3(s*.925,.138,-.497).normalized()
	var normal:=axis.cross(Y).normalized()
	f.paint(INK,.39,.53)
	f.rod(p,p+Y*.14,.352,.258,18)
	f.rod(p+Y*.103,hub,.153,.092,14)
	f.paint(CORAL,.38,.39)
	f.rod(p+Y*.252,p+Y*.971,.181,.143,14)
	f.paint(BRONZE,.29,.73)
	f.rod(p+Y*.969,p+Y*1.201,.143,.147,14)
	f.rod(hub-normal*.352,hub+normal*.352,.124,-1.,12)
	for sign_side:float in [-1.,1.]:
		var focus:=hub+normal*.153*sign_side
		f.paint(ENAMEL,.29,.37)
		f.rod(focus-axis*.343,focus+axis*.415,.107,.181,16)
		f.paint(INK,.31,.43)
		f.rod(focus+axis*.384,focus+axis*.489,.19,-1.,16)
		f.rod(focus-axis*.446,focus-axis*.335,.079,.099,14)
		f.paint(Color("164163"),.14,.21,.14,F.GLASS)
		f.rod(focus+axis*.491,focus+axis*.495,.137,-1.,14)
		f.rod(focus-axis*.445,focus-axis*.448,.054,-1.,12)
	Kit.cylinder_part(root,p+Y*.799,.343,1.598)

static func _handrail(root:StaticBody3D,f:F,s:float):
	# Keep openings at both ends for the two boarding ramps.
	var centre:=Vector3(2.795*s,.181,-11.986)
	for i in 4:
		var p:=centre+Z*(i-1.5)*1.94
		f.paint(INK,.39,.57)
		f.rod(p,p+Y*1.027,.086,.061,10)
		f.paint(CORAL,.39,.42)
		f.rod(p+Y*.106,p+Y*.361,.097,-1.,10)
	for j in 5:
		var p:=centre+Y*(.203+.193*j)
		f.paint(TEAK if j==4 else BRONZE,.39,.54)
		f.rod(p-Z*2.99,p+Z*2.99,.063 if j==4 else .018,-1.,10)
	Kit.box_part(root,centre+Y*.527,Vector3(.153,1.054,6.))

static func _grow(root:StaticBody3D,f:F,at:Vector3,yaw:float,tiers:int):
	# Overflow trays below the irrigation spine. Two tiers flank the
	# gateway, one on each bridge edge to keep the canal visible.
	var axes:=Basis(Y,yaw)
	f.at=Transform3D(axes,at)
	var top:=.549+1.251*tiers
	for s:float in [-1.,1.]:
		var p:=X*s*1.372
		f.paint(INK,.43,.37)
		f.bevel(p+Y*.084,Vector3(.329,.168,.758))
		f.rod(p+Y*.121,p+Y*top,.068,-1.,12)
		f.paint(BRONZE,.29,.64)
		for j in tiers+1:
			f.rod(p+Y*(.462+j*1.251),p+Y*(.617+j*1.251),.093,-1.,10)
	f.paint(PATINA,.43,.42)
	f.bevel(Y*top,Vector3(2.915,.129,.352))
	f.paint(BULB,.27,.12,1.02)
	f.box(Y*(top-.077),Vector3(2.509,.029,.133))
	for tier in tiers:
		var deck:=Y*(.623+tier*1.251)
		f.paint(PATINA,.38,.44)
		f.bevel(deck-Y*.153,Vector3(2.671,.306,.711),Basis.IDENTITY,.061)
		f.paint(ENAMEL,.34,.28)
		f.bevel(deck-Y*.046,Vector3(2.714,.069,.738))
		f.paint(INK,.41,.21)
		f.box(deck,Vector3(2.574,.025,.632))
		f.paint(BRONZE,.31,.62)
		f.rod(deck-X*1.34+Z*.362-Y*.162,deck+X*1.34+Z*.362-Y*.162,.032,-1.,8)
		for j in 7:
			var p:=deck+X*(j-3)*.349+Z*sin(j*1.74)*.098
			f.paint(INK,.43,.17)
			f.rod(p,p+Y*.113,.141,.162,10)
			if not f._cached:_leaves(f,p+Y*.092,j*17+tier*3)
	Kit.box_part(root,f.at*(Y*top*.5),Vector3(2.849,top,.733),axes)
	f.at=Transform3D.IDENTITY

static func _leaves(f:F,base:Vector3,seed_id:int):
	for leaf in 9:
		var arm:=Basis(Y,leaf*2.39996+seed_id).z
		var side:=arm.cross(Y)
		var spread:=.13+.191*(.5+.5*sin(leaf*1.849+seed_id))
		var h:=.43+.391*(.5+.5*cos(leaf*1.13+seed_id))
		f.paint(Color("165443").lerp(Color("91ab45"),.45+.39*sin(leaf*5.21+seed_id)),.47,.04,0.,31)
		for j in 6:
			var t:=j*.2
			var p:=base+arm*t*spread+Y*(h*t-.261*t*t*t)
			var n:=(arm*(-h+.783*t*t)+Y*spread).normalized()
			for edge in 3:
				var u:=edge-1.
				var q:=p+(side*u+n*absf(u)*.344)*(.004+.079*sin(PI*t))
				f._v(q,(n-side*u*.37).normalized(),Vector2(u,t),Vector2.ONE*999.)
				if j and edge:
					var k:=f._pos.size()-1
					f._idx.append_array(PackedInt32Array([k-4,k-1,k,k,k-3,k-4,k-4,k-3,k,k,k-1,k-4]))
