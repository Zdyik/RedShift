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

# Retain the existing footprint and top of seat so seated actors still fit.
static func bench(f:F,p:Vector3,w:float,d:float,h:float,back:=false):
	var count:=maxi(2,ceili(w/1.69))
	var pitch:=(w-.54)/(count-1)
	var board:=d/5.
	var deck:=p+Y*h
	for i in 5:
		f.paint(SLATS[i],.56,.0,0.,F.TIMBER)
		f.bevel(deck+Vector3(0,-.035,(i-2)*board),Vector3(w,.07,board-.009),Basis.IDENTITY,.009)
	for s:float in [-1.,1.]:
		f.paint(FRAME,.45,.52)
		f.box(deck+Vector3(0,-.109,s*d*.29),Vector3(w-.13,.068,.058))
		f.paint(STEEL,.38,.66)
		f.box(deck+Vector3(0,-.104,s*(d*.29+.03)),Vector3(w-.14,.019,.009))
	if back:
		for i in 3:
			f.paint(SLATS[4-i],.55,.0,0.,F.TIMBER)
			f.bevel(deck+Vector3(0,.167+i*.101,-d*.53-i*.018),Vector3(w-.09,.092,.047),Basis(X,-.17),.009)
	for j in count:
		var foot:=p+X*(j*pitch-(w-.54)*.5)
		f.paint(FRAME,.47,.48)
		f.bevel(foot+Y*.023,Vector3(.196,.043,d*.95),Basis.IDENTITY,.008)
		f.box(foot+Y*(h-.09),Vector3(.105,.045,d-.03))
		for s:float in [-1.,1.]:
			var pad:=foot+Z*s*d*.34
			f.paint(STEEL,.34,.72)
			f.box(pad+Y*(h*.48)-Z*s*.023,Vector3(.069,h-.066,.073),Basis(X,-s*.13))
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
				f.rod(end-Y*.212,end,.022,-1.,9,false)
				f.paint(COPPER,.32,.65)
				f.rod(end-Y*.205,end-Y*.177,.033,.026,9)
				f.paint(STEEL,.36,.58)
			f.bevel(arm,Vector3(.082,.042,d*.78),Basis.IDENTITY,.008)
			f.paint(FRAME,.67,.03)
			f.bevel(arm+Y*.023,Vector3(.078,.023,d*.74),Basis.IDENTITY,.004)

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
