extends RefCounted
## Line 3 passenger saloon. X runs along the car. The platform is on -Z.
## All fittings share the body's mesh, distance LODs and market sign atlas.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("142331")
const SLATE:=Color("394958")
const COACH:=Color("d5d6cb")
const ALLOY:=Color("98a6ab")
const COPPER:=Color("bd7b47")
const ORANGE:=Color("e67a31")
const ICE:=Color("8fddf1")
const MILK:=Color("ffecca")
const OCEAN:=Color("28556a")
const SEAM:=Color("142e3a")
const ATLAS:=Vector2(4,8)
const LINE_MAP:=15
const GAP:=29

static func fit(f:F,a:float,b:float,doors:Array,lead:int)->void:
	var original:=f.at
	var saved:=f.pivot
	f.pivot=Vector2.INF
	var start:=a+.145
	var end:=b-.145
	var first:float=doors[0]
	var last:float=doors[1]
	_floor(f,a,b,doors)
	_ceiling(f,start,end,doors,lead)
	# Seated riders are authored at z=1.05. Keep their hips supported
	# and leave a clear standing bay opposite the boarding door in car 2.
	if lead==0:
		_seats(f,start+.18,first-1.198,1.)
		_seats(f,first+1.198,end-.18,1.)
		_observation(f,first)
	else:
		_seats(f,start+.18,end-.18,1.)
	_seats(f,first+1.237,last-1.237,-1.)
	for i in 2:
		var door:float=doors[i]
		_portal(f,door,i)
		var dir:=1. if i else -1.
		var limit:=end if i else start
		var gap:=absf(door-limit)-1.153
		_locker(f,limit-dir*gap*.5,gap-.084)
		var wall:=Basis(Y,-dir*PI*.5)
		var sign_pos:=Vector3(limit-dir*.072,2.391,0)
		f.paint(INK,.39,.41)
		f.box(sign_pos,Vector3(1.325,.356,.094),wall)
		f.paint(Color.WHITE,.41,.05,1.07,F.ART)
		f.panel(sign_pos+wall.z*.052,Vector2(.64,.32),wall,LINE_MAP,ATLAS)
		for s:float in [-1.,1.]:
			f.paint(ICE,.33,.21,1.38,F.LAMP)
			f.panel(sign_pos+wall*Vector3(s*.49,0,.052),Vector2(.214,.037),wall)
	f.at=original
	f.pivot=saved

static func _floor(f:F,a:float,b:float,doors:Array):
	var mid:=(a+b)*.5
	var span:=b-a
	var flat:=Basis(X,-PI*.5)
	f.paint(INK,.69,.17)
	f.box(Vector3(mid,-.071,0),Vector3(span,.142,2.758))
	# Removable rubber panels fit between two extruded drainage channels.
	var n:=ceili(span/1.22)
	for j in n:
		var x:=a+(j+.5)*span/n
		f.paint(Color("45525a") if j%3 else Color("414e56"),.82,.07)
		# Static inserts use UV2.y for relay_train_finish's tread and stud
		# patterns. UV2.x retains the width of the panel before batching.
		f.pivot=Vector2(span/n*.5-.004,978.)
		f.panel(Vector3(x,.01,0),Vector2(span/n-.008,1.204),flat)
		f.pivot=Vector2.INF
		# Quarter-turn fastener plates just inboard of the two channels.
		for side:float in [-1.,1.]:
			var shoe:=Vector3(x-span/n*.5+.059,.011,side*.552)
			f.paint(SLATE,.65,.25)
			f.panel(shoe,Vector2(.079,.071),flat)
			f.paint(ALLOY,.48,.69)
			f.panel(shoe+Y*.0017,Vector2(.046,.04),flat)
			f.paint(INK,.56,.19)
			f.panel(shoe+Y*.0025,Vector2(.025,.005),flat*Basis(Z,j*1.63))
	for s:float in [-1.,1.]:
		f.paint(SLATE,.73,.09)
		f.pivot=Vector2(span*.5,979.)
		f.panel(Vector3(mid,.008,s*1.038),Vector2(span,.685),flat)
		f.pivot=Vector2.INF
		f.paint(ALLOY,.48,.68)
		f.panel(Vector3(mid,.01,s*.624),Vector2(span,.023),flat)
		for j in n:
			var x:=a+(j+.5)*span/n
			f.paint(ICE,.43,.04,.87,F.LAMP)
			f.panel(Vector3(x,.009,s*.668),Vector2(.314,.016),flat)
	for x:float in doors:
		f.paint(ORANGE,.61,.09)
		f.panel(Vector3(x,.01,-1.309),Vector2(1.605,.115),flat)
		f.paint(ALLOY,.48,.62)
		for j in 4:
			f.panel(Vector3(x,.01,-1.21+j*.044),Vector2(1.599,.018),flat)

# Each channel is distance from the edge, upholstery depth, and slope
# across the roll. UV2.y identifies the woven insert in relay_prop.
const MOQUETTE:=998.
static func _pad(f:F,x:float,w:float,side:float,profile:Array,cloth:Color,band:Color):
	var start:=f._pos.size()
	var half_width:=w*.5
	var sections:=[Vector3(half_width,-.026,-5.),Vector3(half_width-.009,-.002,-.53),
		Vector3(half_width-.023,.004,.045),Vector3(half_width-.038,-.003,.21),
		Vector3(half_width-.061,.004,-.107),Vector3(0,.001,0)]
	var columns:=sections.size()*2-1
	var run:=0.
	for i in profile.size():
		var p:Vector2=profile[i]
		var tangent:Vector2=profile[mini(i+1,profile.size()-1)]-profile[maxi(0,i-1)]
		var normal:=Vector3(0,tangent.y,-side*tangent.x).normalized()
		if i>0:run+=p.distance_to(profile[i-1])
		var colour:=band if (p.x>=.838 and p.x<=.857) or (p.x>=.867 and p.x<=.876) else cloth
		if i==0 or i==profile.size()-1:colour=colour.darkened(.24)
		var seat:bool=profile[0].y<1.
		var stretch:=smoothstep(.89,1.024,p.y)*(1.-smoothstep(1.127,1.23,p.y)) if seat else smoothstep(.434,.623,p.x)*(1.-smoothstep(.707,.81,p.x))
		var depth:=(.011 if seat else .008)+.0037*sin(17.7*x)
		for j in columns:
			var index:=mini(j,columns-1-j)
			var sign_x:float=-1. if j<sections.size()-1 else 1.
			var section:Vector3=sections[index]
			var u:=section.x/half_width
			var hollow:=stretch*depth*(1.-u*u)
			var pos:=Vector3(x+sign_x*section.x,p.x,p.y*side)+normal*(section.y-hollow)
			var facing:=(normal-X*(section.z+2.*stretch*depth*u/half_width)*sign_x).normalized()
			f.paint(colour.darkened(.37 if index==0 else .17) if index==0 or index==3 else colour,.81,.0)
			f._v(pos,facing,Vector2(section.x*sign_x,run),Vector2(half_width,MOQUETTE))
			if i and j:
				var k:=start+i*columns+j
				var a:=k-columns-1
				if side>0.:f._idx.append_array(PackedInt32Array([a,a+1,k-1,k-1,a+1,k]))
				else:f._idx.append_array(PackedInt32Array([a,k-1,a+1,k-1,k,a+1]))

static func _seats(f:F,a:float,b:float,side:float):
	var length:=b-a
	var mid:=(a+b)*.5
	var count:=maxi(1,roundi(length/.554))
	var width:=length/count
	f.paint(INK,.48,.35)
	f.box(Vector3(mid,.272,side*1.211),Vector3(length,.231,.296))
	f.box(Vector3(mid,.385,side*1.092),Vector3(length,.054,.541))
	f.box(Vector3(mid,.683,side*1.327),Vector3(length,.607,.086))
	f.paint(ALLOY,.41,.68)
	f.box(Vector3(mid,.379,side*.819),Vector3(length,.036,.028))
	f.paint(ICE,.32,.05,.75,F.LAMP)
	f.box(Vector3(mid,.167,side*1.056),Vector3(length-.058,.015,.017))
	var squab:=[Vector2(.395,.883),Vector2(.412,.839),Vector2(.437,.837),Vector2(.452,.847),
		Vector2(.478,.912),Vector2(.477,.968),Vector2(.47,.977),Vector2(.475,.987),
		Vector2(.459,1.128),Vector2(.461,1.181),Vector2(.424,1.264)]
	var back:=[Vector2(.422,1.259),Vector2(.539,1.213),Vector2(.696,1.211),
		Vector2(.801,1.231),Vector2(.814,1.241),Vector2(.827,1.233),
		Vector2(.837,1.233),Vector2(.84,1.234),Vector2(.855,1.236),Vector2(.859,1.237),
		Vector2(.866,1.238),Vector2(.869,1.239),Vector2(.875,1.24),Vector2(.878,1.241),
		Vector2(.927,1.251),Vector2(.977,1.266),Vector2(.989,1.276),Vector2(.995,1.331)]
	for i in count:
		var x:=a+(i+.5)*width
		var priority:=side<0. and i<2
		var cloth:=Color("934f3b") if priority else (OCEAN if i%4 else Color("306378"))
		_pad(f,x,width-.009,side,squab,cloth,cloth)
		_pad(f,x,width-.009,side,back,cloth,Color("db9561") if priority else Color("6d9eaa"))
		f.paint(SEAM,.79)
		f.box(Vector3(x,.428,side*1.071),Vector3(width-.003,.041,.383))
		# Retaining clips lock each individual cushion into the seat pan.
		var clip:=Vector3(x,.379,side*.803)
		var turn:=Basis(Y,PI if side>0. else 0.)
		f.paint(INK,.5,.15)
		f.box(clip,Vector3(.087,.031,.014))
		f.paint(ORANGE if priority else ALLOY,.42,.48)
		f.panel(clip+turn.z*.008,Vector2(.063,.015),turn)
		if side<0. and i>0 and i%3==2:
			var rest:=Vector3(x-width*.5,.603,-1.084)
			f.paint(INK,.69,.09)
			f.bevel(rest,Vector3(.07,.059,.398),Basis.IDENTITY,.017)
			f.paint(SLATE,.81,.0)
			f.bevel(rest+Y*.027,Vector3(.069,.027,.382),Basis.IDENTITY,.007)
			f.paint(ALLOY,.41,.58)
			f.box(rest+Vector3(0,-.083,.024),Vector3(.034,.148,.113),Basis(X,-.53))
			f.rod(rest-X*.04-Z*.133,rest+X*.04-Z*.133,.027,-1.,10)
			f.paint(INK,.47,.29)
			f.rod(rest-X*.042-Z*.133,rest+X*.042-Z*.133,.009,-1.,6)
			for u:float in [-1.,1.]:
				var p:=rest+Vector3(.035*u,.012,.045)
				f.paint(COPPER,.36,.65)
				f.rod(p-Z*.141,p+Z*.124,.0026,-1.,5,false)
	for x:float in [a,b]:
		f.paint(COACH,.47,.17)
		f.bevel(Vector3(x,.524,side*1.096),Vector3(.049,.239,.549),Basis.IDENTITY,.016)
		# The exposed end of a seat row takes suitcase impacts. A separate
		# brushed rub plate tucks under the rolled top of the end cap.
		var face:=Basis(Y,-PI*.5 if x==a else PI*.5)
		var guard:=Vector3(x,.509,side*1.096)+face.z*.026
		f.paint(SEAM,.41,.32)
		f.bevel(guard,Vector3(.467,.143,.012),face,.002)
		f.paint(ALLOY,.46,.58)
		f.bevel(guard+face.z*.006,Vector3(.448,.128,.009),face,.0017)
		for k:float in [-1.,1.]:
			f.paint(INK,.46,.38)
			f.panel(guard+face.z*.012+face.x*k*.188,Vector2(.023,.019),face)
			f.paint(SLATE,.43,.43)
			f.panel(guard+face.z*.012+Y*k*.028,Vector2(.294,.009),face)
		f.paint(COPPER,.35,.69)
		f.rod(Vector3(x,.651,side*.872),Vector3(x,.651,side*1.346),.021,-1.,7)
		for z:float in [.883,1.293]:
			var stem:=Vector3(x,.651,side*z)
			f.paint(INK,.45,.29)
			f.rod(stem-Z*.017,stem+Z*.017,.026,-1.,9)
			f.paint(ALLOY,.35,.71)
			f.rod(stem-Y*.05,stem,.016,-1.,8,false)
		f.paint(SLATE,.47,.38)
		f.box(Vector3(x,.806,side*1.291),Vector3(.037,.37,.14))

static func _observation(f:F,x:float):
	# The camera rests at x=door, z=.02. Put the handgrips at the
	# edges of the panorama and keep the centre clear above the sill.
	f.paint(COACH,.54,.19)
	f.bevel(Vector3(x,.365,1.317),Vector3(2.314,.682,.113),Basis.IDENTITY,.026)
	f.paint(INK,.53,.33)
	f.box(Vector3(x,.429,1.254),Vector3(2.161,.38,.021))
	f.paint(ALLOY,.46,.64)
	for j in 6:f.box(Vector3(x,.301+j*.049,1.237),Vector3(2.073,.021,.022),Basis(X,-.35))
	f.paint(ORANGE,.49,.22)
	f.box(Vector3(x,.659,1.254),Vector3(2.272,.056,.021))
	f.paint(INK,.47,.29)
	f.bevel(Vector3(x,.738,1.276),Vector3(2.364,.066,.21),Basis.IDENTITY,.024)
	f.paint(ICE,.27,.07,.72,F.LAMP)
	f.box(Vector3(x,.734,1.169),Vector3(2.179,.015,.009))
	for s:float in [-1.,1.]:
		var post:=Vector3(x+s*1.103,0,1.165)
		f.paint(INK,.41,.53)
		f.rod(post+Y*.728,post+Y*2.307,.034,-1.,8)
		f.paint(COPPER,.34,.69)
		f.rod(post+Y*.897,post+Y*1.897,.038,-1.,8)
		for h:float in [.834,1.943,2.198]:
			f.paint(SLATE,.42,.46)
			f.rod(post+Y*h,post+Y*h+Z*.199,.042,-1.,6)
			f.paint(ORANGE,.42,.24)
			f.rod(post+Y*(h-.036),post+Y*(h+.036),.048,-1.,8)
			f.paint(ALLOY,.33,.76)
			f.rod(post+Y*h+Z*.155,post+Y*h+Z*.188,.061,.069,10)
			for dir:float in [-1.,1.]:
				var end:=post+Y*(h+dir*.035)
				f.rod(end-Y*.006,end+Y*.006,.049,-1.,10)
			var screw:=post+Y*h-Z*.043
			f.rod(screw,screw-Z*.008,.013,-1.,10)
			f.paint(INK,.51,.15)
			f.rod(screw-Z*.008,screw-Z*.009,.006,-1.,6)
	f.paint(COPPER,.37,.63)
	f.rod(Vector3(x-1.112,.835,1.165),Vector3(x+1.112,.835,1.165),.024,-1.,9)

# A flattened grip swept along a rounded triangular mould, under a folded
# strap with a metal eye and a pair of clamp collars around the rail.
static func _hanger(f:F,p:Vector3):
	f.paint(SEAM,.71)
	f.box(p-Y*.085,Vector3(.047,.157,.017))
	for side:float in [-1.,1.]:
		f.paint(Color("7d96a0"),.82)
		f.box(p-Y*.084+X*side*.018,Vector3(.003,.115,.018))
		f.paint(ALLOY,.36,.67)
		var edge:=p+X*side*.036
		f.rod(edge-X*.005,edge+X*.005,.032,-1.,9)
	f.paint(ORANGE,.46,.22)
	f.rod(p-X*.032,p+X*.032,.034,-1.,10,false)
	f.box(p-Y*.146,Vector3(.062,.058,.032))
	f.paint(ALLOY,.39,.72)
	var pin:=p-Y*.139
	f.rod(pin-Z*.019,pin+Z*.019,.009,-1.,8)
	const OUTLINE:=[
		Vector2(-.071,-.276),Vector2(-.055,-.281),Vector2(.055,-.281),Vector2(.071,-.276),
		Vector2(.079,-.266),Vector2(.081,-.254),Vector2(.076,-.24),Vector2(.03,-.171),
		Vector2(.018,-.162),Vector2(-.018,-.162),Vector2(-.03,-.171),Vector2(-.076,-.24),
		Vector2(-.081,-.254),Vector2(-.079,-.266)]
	var start:=f._pos.size()
	for i in OUTLINE.size():
		var contour:Vector2=OUTLINE[i]
		var tangent:Vector2=OUTLINE[(i+1)%OUTLINE.size()]-OUTLINE[i-1]
		var outward:=Vector3(tangent.y,-tangent.x,0).normalized()
		var centre:=p+Vector3(contour.x,contour.y,0.)
		f.paint(COACH,.49,.06)
		for k in 6:
			var a:=TAU*k/6.
			var normal:=outward*cos(a)+Z*sin(a)
			f._v(centre+normal*.013,normal,Vector2.ZERO,Vector2(999.,999.))
			var u:=start+i*6+k
			var v:=start+i*6+(k+1)%6
			var shift:=6 if i<OUTLINE.size()-1 else -i*6
			f._idx.append_array(PackedInt32Array([u,v,u+shift,v,v+shift,u+shift]))
	f.paint(Color("865338"),.67,.06)
	f.rod(p-Y*.281-X*.054,p-Y*.281+X*.054,.017,-1.,9)
	f.paint(ALLOY,.32,.71)
	for s:float in [-1.,1.]:
		var grip:=p-Y*.281+X*.047*s
		f.rod(grip-X*.005,grip+X*.005,.018,-1.,8)

static func _ceiling(f:F,a:float,b:float,doors:Array,lead:int):
	var mid:=(a+b)*.5
	var span:=b-a
	var down:=Basis(X,PI*.5)
	var sections:=ceili(span/1.624)
	var pitch:=span/sections
	f.paint(SLATE,.51,.27)
	f.box(Vector3(mid,2.69,0),Vector3(span,.06,2.36))
	for j in sections:
		var x:=a+(j+.5)*pitch
		f.paint(COACH,.57,.13)
		f.pivot=Vector2(pitch*.5-.0065,980.)
		f.panel(Vector3(x,2.657,0),Vector2(pitch-.013,1.945),down)
		f.pivot=Vector2.INF
		f.paint(INK,.48,.23)
		f.bevel(Vector3(x,2.64,0),Vector3(pitch-.18,.046,.369),Basis.IDENTITY,.009)
		for s:float in [-1.,1.]:
			# A replaceable air return cassette. A dark pocket separates
			# its slotted vanes from the flange above the headrail.
			var centre:=Vector3(x,2.645,s*.432)
			f.paint(INK,.48,.29)
			f.bevel(centre,Vector3(pitch*.785,.028,.161),Basis.IDENTITY,.006)
			f.paint(SLATE,.41,.31)
			f.pivot=Vector2(pitch*.36,981.)
			f.panel(centre-Y*.016,Vector2(pitch*.72,.134),down)
			f.pivot=Vector2.INF
			for k:float in [-1.,1.]:
				f.paint(ALLOY,.38,.67)
				f.panel(centre-Y*.017+Z*k*.069,Vector2(pitch*.738,.009),down)
				# Two spring latches and a recessed latch slot per cassette.
				var lock:=centre+X*(k*pitch*.375)-Y*.018
				f.panel(lock,Vector2(.028,.093),down)
				f.paint(INK,.42,.4)
				f.panel(lock-Y*.0017,Vector2(.009,.039),down)
		f.paint(ALLOY,.4,.48)
		f.panel(Vector3(x,2.614,0),Vector2(pitch-.216,.316),down)
		# The diffuser is clipped in two halves for replacement in situ.
		for s:float in [-1.,1.]:
			var lens:=Vector3(x+s*(pitch-.229)*.25,2.611,0)
			f.paint(MILK if j%5!=1 else Color("ffe4bc"),.37,.04,1.76,F.LAMP)
			f.panel(lens,Vector2((pitch-.269)*.5,.263),down)
			f.paint(INK,.45,.25)
			f.box(Vector3(x,2.601,.147*s),Vector3(pitch-.223,.035,.019))
			f.paint(ALLOY,.32,.62)
			f.box(Vector3(x,2.587,.141*s),Vector3(pitch-.244,.009,.015))
			for dz:float in [-.106,.106]:
				var pin:=lens+X*s*(pitch-.362)*.25+Z*dz
				f.rod(pin,pin-Y*.009,.012,-1.,7)
		f.paint(SLATE,.37,.63)
		f.box(Vector3(x,2.608,0),Vector3(.022,.008,.323))
	for s:float in [-1.,1.]:
		var tilt:=Basis(X,-s*.55)
		var rail:=Vector3(0,2.174,s*.718)
		f.paint(COACH,.45,.18)
		f.box(Vector3(mid,2.479,s*1.225),Vector3(span,.431,.084),tilt)
		# Snap-in cards sit in the angled lighting cove above the windows.
		var mount:=tilt*Basis(Y,PI if s>0. else 0.)
		for k in sections:
			var x:=a+(k+.5)*pitch
			var over_portal:=s<0. and (absf(x-doors[0])<1.403 or absf(x-doors[1])<1.403)
			var point:=Vector3(x,2.479,s*1.225)+mount.z*.057-mount.y*.055
			if over_portal or k%3==1:
				f.paint(SLATE,.44,.37)
				f.bevel(point,Vector3(.926,.173,.026),mount,.005)
				f.paint(ALLOY,.4,.58)
				f.pivot=Vector2(.431,981.)
				f.panel(point+mount.z*.015,Vector2(.862,.136),mount)
				f.pivot=Vector2.INF
			else:
				var id:int=[15,16,7,3,27,15,1,20,4,12,29][posmod(k+2*lead+(3 if s>0. else 0),11)]
				f.paint(INK,.46,.42)
				f.box(point,Vector3(.629,.314,.051),mount)
				f.paint(Color.WHITE,.45,.03,.82,F.ART)
				f.panel(point+mount.z*.028,Vector2(.565,.2825),mount,id,ATLAS)
		f.paint(INK,.47,.35)
		f.box(Vector3(mid,2.602,s*1.011),Vector3(span,.13,.204),tilt)
		for j in sections:
			var x:=a+(j+.5)*pitch
			f.paint(ICE,.34,.04,1.34,F.LAMP)
			f.box(Vector3(x,2.526,s*.988),Vector3(pitch-.053,.031,.105),tilt)
			f.paint(SLATE,.4,.35)
			f.box(Vector3(x-pitch*.5+.014,2.479,s*1.225),Vector3(.019,.428,.098),tilt)
		f.paint(COPPER,.36,.67)
		f.rod(rail+X*(a+.119),rail+X*(b-.119),.022,-1.,8)
		for j in sections+1:
			var pos:=rail+X*clampf(a+j*pitch,a+.133,b-.133)
			f.paint(ALLOY,.39,.62)
			f.rod(pos,pos+Y*.49,.016,.023,6,false)
			f.paint(SLATE,.48,.31)
			f.box(pos,Vector3(.081,.061,.058))
			f.box(pos+Y*.464,Vector3(.108,.053,.104))
			if j==sections:continue
			var x:=a+(j+.5)*pitch
			if s<0. and (absf(x-doors[0])<.88 or absf(x-doors[1])<.88):continue
			if s>0. and lead==0 and absf(x-doors[0])<1.12:continue
			_hanger(f,rail+X*x)

static func _portal(f:F,x:float,i:int):
	# Fixed trim is outside door travel. The inset edge on each side is a grip.
	f.paint(INK,.43,.32)
	f.bevel(Vector3(x,2.395,-1.136),Vector3(2.086,.352,.13),Basis.IDENTITY,.029)
	f.paint(Color.WHITE,.49,.03,.92,F.ART)
	f.panel(Vector3(x-.351,2.395,-1.068),Vector2(.615,.3075),Basis.IDENTITY,LINE_MAP,ATLAS)
	f.panel(Vector3(x+.351,2.395,-1.068),Vector2(.615,.3075),Basis.IDENTITY,GAP if i==0 else 21,ATLAS)
	for s:float in [-1.,1.]:
		var post:=Vector3(x+s*.986,0,-1.279)
		f.paint(COACH,.5,.18)
		f.bevel(post+Y*1.122,Vector3(.213,2.224,.184),Basis.IDENTITY,.012)
		f.paint(SLATE,.41,.24)
		f.box(post-X*s*.108+Y*1.114,Vector3(.009,2.162,.131))
		for j in 3:
			var insert:=post-X*s*.114+Y*(.38+.72*j)
			f.paint(INK,.43,.32)
			f.box(insert,Vector3(.012,.69,.074))
			f.paint(MILK,.31,.08,1.53,F.LAMP)
			f.panel(insert-X*s*.0065,Vector2(.036,.636),Basis(Y,-s*PI*.5))
		f.paint(SLATE,.47,.26)
		f.box(post+Y*1.162+Z*.104,Vector3(.134,1.18,.038))
		# Passenger counter uplights and a covered sensor head in the
		# fixed jamb, above the grab handle and outside the glass travel.
		var sensor:=post+Vector3(0,1.97,.101)
		f.paint(INK,.41,.34)
		f.bevel(sensor,Vector3(.15,.284,.041),Basis.IDENTITY,.008)
		f.paint(ALLOY,.36,.62)
		f.bevel(sensor+Z*.021,Vector3(.129,.255,.019),Basis.IDENTITY,.004)
		f.paint(SEAM,.29,.23)
		f.rod(sensor+Z*.032,sensor+Z*.044,.047,.041,14)
		f.paint(INK,.16,.18)
		f.rod(sensor+Z*.045,sensor+Z*.052,.031,.026,12)
		f.paint(ICE,.42,.1,.82,F.LAMP)
		f.panel(sensor-Y*.091+Z*.034,Vector2(.068,.009))
		f.paint(SLATE,.38,.58)
		for sx:float in [-1.,1.]:
			var cap:=sensor+Vector3(sx*.041,.092,.03)
			f.rod(cap,cap+Z*.004,.009,-1.,6)
		var grip:=post+Z*.186
		f.paint(COPPER,.36,.6)
		f.rod(grip+Y*.71,grip+Y*1.61,.024,-1.,12,false)
		f.paint(SLATE,.62,.13)
		f.rod(grip+Y*.963,grip+Y*1.365,.027,-1.,12,false)
		f.paint(ALLOY,.32,.72)
		for h:float in [.963,1.365]:
			f.rod(grip+Y*(h-.008),grip+Y*(h+.008),.03,-1.,12)
		for h:float in [.71,1.61]:
			f.paint(ORANGE,.48,.23)
			f.bevel(post+Y*h+Z*.151,Vector3(.086,.075,.13),Basis.IDENTITY,.014)
			f.paint(ALLOY,.37,.68)
			var screw:=post+Y*h+Z*.216
			f.rod(screw,screw+Z*.006,.014,.011,10)
			f.paint(INK,.52,.16)
			f.rod(screw+Z*.006,screw+Z*.008,.006,-1.,6)
		f.paint(ICE,.34,.08,1.61,F.LAMP)
		f.panel(Vector3(x+s*.863,2.395,-1.068),Vector2(.189,.046))

static func _locker(f:F,x:float,width:float):
	# Service hatches stop below the window and sit on a recessed kick plate.
	f.paint(INK,.52,.28)
	f.box(Vector3(x,.353,-1.241),Vector3(width,.673,.244))
	f.paint(COACH,.5,.14)
	f.bevel(Vector3(x,.67,-1.192),Vector3(width,.109,.365),Basis.IDENTITY,.026)
	for s:float in [-1.,1.]:
		var face:=Vector3(x+s*width*.248,.358,-1.098)
		f.paint(ALLOY,.52,.4)
		f.box(face,Vector3(width*.489,.49,.093))
		f.paint(INK,.51,.24)
		var socket:=face+Vector3(-s*width*.164,.152,.05)
		f.bevel(socket,Vector3(.179,.066,.018),Basis.IDENTITY,.006)
		f.paint(COPPER,.35,.64)
		for sign_x:float in [-1.,1.]:
			var pivot:=socket+X*sign_x*.065
			f.rod(pivot,pivot+Z*.037,.015,.011,8)
		f.rod(socket-X*.076+Z*.034,socket+X*.076+Z*.034,.011,-1.,9)
		f.paint(INK,.51,.24)
		for j in 4:
			var slot:=face+Vector3(0,j*.041-.17,.05)
			f.panel(slot,Vector2(width*.383,.021))
			f.paint(SLATE,.42,.52)
			f.box(slot+Y*.009+Z*.006,Vector3(width*.383,.005,.021),Basis(X,.39))
			f.paint(INK,.51,.24)
		f.paint(ORANGE,.48,.14)
		f.panel(face+Vector3(s*width*.167,.152,.05),Vector2(.105,.037))
