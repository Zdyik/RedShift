extends RefCounted
## Fixtures shared by elevated walkways, the Line 3 stops and the
## passenger lifts. Added directly to the host's mesh in local metres.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const FRAME:=Color("233342")
const STEEL:=Color("758491")
const ALLOY:=Color("b4c2c9")
const COPPER:=Color("c2854a")
const SLATS:=[Color("965634"),Color("ad714a"),Color("995f39"),Color("ab6c43"),Color("8c5132")]
const FLOOR:=Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)

# Same local origins as Crowd.still. Couple both soles to the actual drawn
# floor and keep the much softer body penumbra independent of shoe size.
static func passenger_contact(shade:F,p:Vector3,yaw:float,seated:bool):
	var turn:=Basis(Y,yaw)
	var foot:=p+turn*Vector3(0,0,-.43 if seated else -.045)
	shade.support_patch(foot,Vector2(.26,.19),turn*FLOOR,.41,.27,1.,FRAME)
	for s:float in [-1.,1.]:
		shade.support_patch(foot+turn.x*s*(.12 if seated else .10),Vector2(.102,.212),turn*FLOOR,.085,.76,.92,FRAME)

# An extruded channel carries two signs back to back. One pair of feet per
# assembly, not per face. Keep every part in the existing platform batch.
static func sign_mount(f:F,at:Vector3):
	for s:float in [-1.,1.]:
		var p:=at+X*s*1.19
		f.paint(FRAME,.42,.41)
		f.bevel(p+Y*.042,Vector3(.247,.084,.233),Basis.IDENTITY,.014)
		f.box(p+Y*.558,Vector3(.11,1.03,.112))
		f.paint(STEEL,.36,.58)
		f.box(p+Y*.532+Z*.059,Vector3(.065,.869,.012))
		f.box(p+Y*.958,Vector3(.263,.105,.192))
		f.paint(COPPER,.46,.43)
		f.box(p+Y*.881,Vector3(.132,.045,.137))
		f.paint(ALLOY,.33,.63)
		for dx:float in [-.084,.084]:
			var pin:=p+X*dx+Y*.083
			f.rod(pin,pin+Y*.017,.018,-1.,6)

static func lightbox(f:F,cell:int,p:Vector3,size:Vector2,b:Basis,flux:float):
	var saved:=f.at
	f.at=saved*Transform3D(b,p)
	var half:=size*.5
	var scale:=maxf(1.,size.x/4.2)
	f.paint(FRAME,.48,.52)
	f.bevel(-Z*.071,Vector3(size.x+.18,size.y+.18,.118),Basis.IDENTITY,.018)
	f.paint(Color("0d141d"),.52,.08)
	f.box(-Z*.009,Vector3(size.x+.035,size.y+.035,.02))
	for s:float in [-1.,1.]:
		# Anodised return, dark reveal and narrow polished front lip.
		f.paint(STEEL,.42,.54)
		f.bevel(Y*s*(half.y+.047),Vector3(size.x+.142,.079,.104),Basis.IDENTITY,.011)
		f.bevel(X*s*(half.x+.046),Vector3(.078,size.y+.016,.104),Basis.IDENTITY,.011)
		f.paint(ALLOY,.29,.7)
		f.box(Y*s*(half.y+.016)+Z*.049,Vector3(size.x+.026,.013,.012))
		f.box(X*s*(half.x+.015)+Z*.047,Vector3(.012,size.y+.017,.009))
		f.paint(FRAME,.47,.21)
		for sy:float in [-1.,1.]:
			var corner:=Vector3(s*(half.x+.029),sy*(half.y+.029),.044)
			f.bevel(corner,Vector3(.128,.127,.043),Basis.IDENTITY,.009)
			f.paint(ALLOY,.38,.64)
			f.rod(corner+Z*.021,corner+Z*.029,.016,-1.,8)
			f.paint(FRAME,.47,.23)
			f.box(corner+Z*.029,Vector3(.021,.005,.003),Basis(Z,s*sy*.53))
		# Captive clips on each serviceable long edge.
		for i in 3:
			var pad:=X*(i-1)*half.x*.68+Y*s*(half.y+.048)+Z*.052
			f.paint(FRAME,.43,.4)
			f.box(pad,Vector3(.122*scale,.065,.017))
			f.paint(COPPER,.38,.51)
			f.rod(pad-X*.047*scale,pad+X*.047*scale,.019,-1.,8)
	f.paint(Color.WHITE,.38,0.,flux,F.ART)
	f.panel(Z*.006,size,Basis.IDENTITY,cell,Vector2(4,8))
	f.at=saved

# The suspension rods, body and dark blades intercept the light before
# it reaches the ribbed canopy. Each trough has four separate lenses.
static func canopy(f:F,p:Vector3,w:float):
	f.paint(FRAME,.44,.46)
	f.bevel(p+Y*.052,Vector3(w,.133,.324),Basis.IDENTITY,.023)
	for s:float in [-1.,1.]:
		f.paint(STEEL,.36,.58)
		f.box(p+Z*s*.156,Vector3(w-.021,.066,.034))
		var hanger:=p+X*s*w*.37
		f.rod(hanger+Y*.105,hanger+Y*.256,.036,-1.,8)
		f.paint(ALLOY,.31,.7)
		f.box(hanger+Y*.114,Vector3(.185,.053,.308))
	var down:=Basis(X,PI*.5)
	for i in 4:
		var c:=p+X*(i-1.5)*w*.25
		f.paint(Color("ffedcd") if i!=1 else Color("ffe5c2"),.37,.06,2.45)
		f.panel(c-Y*.018,Vector2(w*.25-.08,.217),down)
		f.paint(STEEL,.37,.59)
		for s:float in [-1.,1.]:
			f.box(c+X*s*(w*.125-.031)-Y*.021,Vector3(.023,.044,.3))

# Sweep one continuous bend, with the two open ends buried in the seat
# socket and the underside of the grip. A single ring at each joint keeps
# light flowing around the bend without spherical knuckles.
static func _bend(f:F,end:Vector3,side:float) -> void:
	if f.is_cached():return
	var path:=PackedVector3Array([end-Y*.212,end-Y*.095+Z*side*.026,
		end-Y*.059+Z*side*.024,end-Y*.034+Z*side*.006,end-Y*.012-Z*side*.043])
	var start:=f._pos.size()
	var length:=.0
	for i in path.size():
		var axis:=(path[mini(path.size()-1,i+1)]-path[maxi(0,i-1)]).normalized()
		if i>0:length+=path[i].distance_to(path[i-1])
		for j in 8:
			var angle:=j*TAU/8.
			var n:=X*cos(angle)+axis.cross(X)*sin(angle)
			f._v(path[i]+n*.021,n,Vector2(angle*.021,length),Vector2.ZERO)
			if i==0:continue
			var a:=start+8*(i-1)+j
			var b:=start+8*(i-1)+(j+1)%8
			f._idx.append_array([a,a+8,b,b,a+8,b+8])

# Retain the existing footprint and top of seat so seated actors still fit.
static func bench(f:F,p:Vector3,w:float,d:float,h:float,back:=false):
	var count:=maxi(2,ceili(w/1.69))
	var pitch:=(w-.54)/(count-1)
	var board:=d/5.
	var deck:=p+Y*h
	for i in 5:
		f.paint(SLATS[i],.56,.0,0.,F.TIMBER)
		f.board(deck+Vector3(0,-.035,(i-2)*board),Vector3(w,.07,board-.009),Basis.IDENTITY,.012,1. if i==4 else .57)
	for s:float in [-1.,1.]:
		f.paint(FRAME,.45,.52)
		f.bevel(deck+Vector3(0,-.109,s*d*.29),Vector3(w-.13,.068,.058),Basis.IDENTITY,.009)
		f.paint(STEEL,.38,.66)
		f.box(deck+Vector3(0,-.104,s*(d*.29+.03)),Vector3(w-.14,.019,.009))
	if back:
		for i in 3:
			f.paint(SLATS[4-i],.55,.0,0.,F.TIMBER)
			f.board(deck+Vector3(0,.167+i*.101,-d*.53-i*.018),Vector3(w-.09,.092,.047),Basis(X,-.17),.009,.86)
	for j in count:
		var foot:=p+X*(j*pitch-(w-.54)*.5)
		f.paint(FRAME,.47,.48)
		f.bevel(foot+Y*.023,Vector3(.196,.043,d*.95),Basis.IDENTITY,.008)
		f.box(foot+Y*(h-.09),Vector3(.105,.045,d-.03))
		for s:float in [-1.,1.]:
			var pad:=foot+Z*s*d*.34
			f.paint(STEEL,.34,.72)
			f.bevel(pad+Y*(h*.48)-Z*s*.023,Vector3(.069,h-.066,.073),Basis(X,-s*.13),.01)
			f.paint(ALLOY,.38,.71)
			f.rod(pad+Vector3(.068,.043,0),pad+Vector3(.068,.057,0),.018,-1.,6)
			for k in 2:
				var pin:=foot+Vector3(0,h,s*board*(k+1))
				f.rod(pin-Y*.002,pin+Y*.003,.01,-1.,8)
		if back:
			var support:=foot+Vector3(0,h+.146,-d*.62)
			f.paint(STEEL,.38,.64)
			f.bevel(support,Vector3(.067,.57,.061),Basis(X,-.17),.009)
			f.box(foot+Y*(h-.099)-Z*d*.46,Vector3(.069,.069,d*.36))
		# Outermost armrests only. The middle stays clear for riders.
		if j==0 or j==count-1:
			var arm:=foot+Y*(h+.206)
			f.paint(STEEL,.36,.58)
			for s:float in [-1.,1.]:
				var end:=arm+Z*d*.276*s
				# A bent leg and a swaged foot, under the padded grip.
				_bend(f,end,s)
				f.paint(COPPER,.32,.65)
				f.rod(end-Y*.205,end-Y*.177,.033,.026,9)
				f.paint(STEEL,.36,.58)
			f.soft_box(arm,Vector3(.082,.042,d*.78),.014)
			f.paint(FRAME,.67,.03)
			f.soft_box(arm+Y*.023,Vector3(.078,.023,d*.74),.01)

# Retrofit a flanged shoe and swaged collar on the existing rail posts.
static func shoes(f:F,a:Vector3,b:Vector3,h:float,pitch:float):
	var n:=maxi(1,int(a.distance_to(b)/pitch))
	var tangent:=(b-a).normalized()
	var across:=tangent.cross(Y).normalized()
	var base:=Basis(Y,atan2(-tangent.z,tangent.x))
	for i in n+1:
		var p:=a.lerp(b,float(i)/n)
		f.paint(FRAME,.42,.36)
		f.box(p+Y*.028,Vector3(.192,.045,.153),base)
		f.paint(STEEL,.38,.68)
		f.rod(p+Y*.047,p+Y*.155,.065,.044,8,false)
		f.paint(COPPER,.34,.63)
		var centre:=p+Y*h
		f.rod(centre-tangent*.065,centre+tangent*.065,.061,-1.,8)
		if i%3==0 or i==n:
			f.paint(ALLOY,.32,.71)
			for s:float in [-1.,1.]:
				var pin:=p+(tangent*.071+across*.048)*s
				f.rod(pin+Y*.05,pin+Y*.066,.015,-1.,6)

# A paired set of raised keys for the through-lift or one directional
# key for the platform landing. The chevrons are etched into steel caps.
static func calls(f:F,pos:Vector3,b:Basis,tint:Color,direction:=0):
	var save:=f.at
	f.at=save*Transform3D(b,pos)
	f.paint(FRAME,.42,.23)
	f.bevel(Vector3.ZERO,Vector3(.189,.438,.068),Basis.IDENTITY,.014)
	f.paint(STEEL,.35,.68)
	f.bevel(Z*.035,Vector3(.168,.413,.014),Basis.IDENTITY,.003)
	f.paint(FRAME,.31,.18)
	f.bevel(Vector3(0,.131,.045),Vector3(.146,.107,.012),Basis.IDENTITY,.002)
	for i in 7:
		f.paint(tint,.32,.18,.91 if i%2==0 else .31)
		f.panel(Vector3((i-3)*.016,.129,.052),Vector2(.008,.036+(.03 if i%3==0 else 0.)))
	for s:float in [-1.,1.]:
		if direction!=0 and direction!=int(s):continue
		var key:=Vector3(0,-.053+(.063*s if direction==0 else .0),.043)
		f.paint(FRAME,.42,.16)
		f.rod(key-Z*.002,key+Z*.011,.057,.054,20)
		f.paint(tint,.31,.09,1.27)
		f.ring(key+Z*.011,Z,.046,.0037,20,5)
		f.paint(ALLOY,.32,.69)
		f.rod(key+Z*.009,key+Z*.018,.041,.038,20)
		f.paint(FRAME,.47,.08)
		for k:float in [-1.,1.]:
			f.panel(key+Vector3(k*.011,0,.0187),Vector2(.031,.008),Basis(Z,-k*s*.63))
	for u:float in [-1.,1.]:
		for v:float in [-1.,1.]:
			var pin:=Vector3(u*.068,v*.187,.042)
			f.paint(ALLOY,.32,.69)
			f.rod(pin,pin+Z*.004,.007,-1.,8)
			f.paint(FRAME,.5,.15)
			f.panel(pin+Z*.0047,Vector2(.01,.002),Basis(Z,u*.73))
	f.at=save

static func rail_clamp(f:F,p:Vector3,axis:Vector3):
	f.paint(FRAME,.48,.25)
	f.rod(p-axis*.062,p+axis*.062,.054,-1.,10)
	f.paint(ALLOY,.27,.71)
	for s:float in [-1.,1.]:
		f.rod(p+axis*(s*.059),p+axis*(s*.074),.055,.048,10)
