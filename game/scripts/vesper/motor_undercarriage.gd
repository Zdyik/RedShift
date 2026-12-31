extends RefCounted
## The commuter fleet drives on roads now. Leave the tread and steering
## to motor_wheels. All non-rotating parts share the painted body's draw.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const GUN:=Color("424f59")
const CAST:=Color("848994")
const RUBBER:=Color("191e20")
const SKID:=23

static func fit(f:F,kind:int,far:bool,h:float,w:float,sill:float,g:Vector4,tyre:float):
	var utility:=kind in [2,3,6]
	var floor_y:=sill-.018
	var height:=floor_y*(.43 if utility else .26)
	var aft:=Vector3(0,floor_y-.43*height,h-.078)
	var nose:=Vector3(0,floor_y-.44*height,-h+.077)
	var wheel_gap:=g.w-tyre*.5-.063
	var span:=wheel_gap*1.94
	f.paint(GUN,.39,.41,0.,SKID)
	f.box(aft,Vector3(span,height,.256),Basis(X,.136))
	f.box(nose,Vector3(span,height,.234),Basis(X,-.136))
	f.box(Vector3(0,floor_y-height*.26,g.y),Vector3(1.88*wheel_gap,height*.79,.211))
	if far:return
	if utility:
		# Driven half shafts end inside the uprights. The bolted aluminium
		# protection covers the differential and turns up at the crossmember.
		var diff:=Vector3(.0,floor_y-.038,g.y)
		f.paint(CAST,.462,.57,0.,SKID)
		f.rod(diff-Z*.144,diff+Z*.136,.126,.118,12)
		f.paint(GUN,.37,.59,0.,SKID)
		f.rod(diff+Z*.136,diff+Z*.164,.097,.089,12)
		f.paint(CAST,.379,.67,0.,SKID)
		for i in 8:
			var p:=diff+Basis(Z,TAU*i/8.).x*.108+Z*.134
			f.rod(p,p+Z*.016,.014,-1.,6)
		for s:float in [-1.,1.]:
			var spindle:=Vector3(g.w*s,g.z,g.y)
			var mount:=diff+X*s*.098
			var end:=spindle-Y*.111-Z*.042
			f.paint(GUN,.337,.61,0.,SKID)
			f.rod(mount,spindle,.053,.042,8)
			f.paint(CAST,.46,.58,0.,SKID)
			f.rod(diff+Z*.189+X*s*.241,end,.038,.027,7)
			f.rod(diff-Z*.284+X*s*.258,end,.031,.026,7)
			f.paint(RUBBER,.69,.054,0.,SKID)
			for j in 4:
				var t:=.162+j*.044
				f.rod(mount.lerp(spindle,t),mount.lerp(spindle,t+.028),.071,.063,7)
			var flap:=Vector3(s*g.w,floor_y-.024,g.y+g.z+.099)
			f.box(flap,Vector3(tyre*.94,.182,.018),Basis(X,-.109))
			f.paint(GUN,.343,.61,0.,SKID)
			f.box(flap+Z*.014+Y*.041,Vector3(tyre*.933,.047,.018))
			for d:float in [-1.,1.]:
				var pin:=flap+Vector3(d*tyre*.281,.041,.021)
				f.paint(CAST,.39,.51,0.,SKID)
				f.rod(pin,pin+Z*.011,.01,-1.,6)
			var foot:=aft+X*s*.471
			f.rod(foot,foot-Z*(h-g.y),.043,-1.,7)
			f.paint(GUN,.386,.4,0.,SKID)
			f.bevel(foot+Z*.114,Vector3(.136,.126,.119),Basis.IDENTITY,.018)
		f.paint(CAST,.37,.52,0.,SKID)
		f.bevel(aft+Z*.132,Vector3(.766,height+.036,.079),Basis(X,.092),.013)
		f.bevel(nose-Z*.124,Vector3(.841,height+.024,.062),Basis(X,-.114),.012)
		f.paint(RUBBER,.57,.17,0.,SKID)
		for i in 5:
			f.box(aft+Vector3((i-2)*.134,.003,.174),Vector3(.081,.027,.011),Basis(X,.097))
			f.box(nose+Vector3((i-2)*.15,.0,-.157),Vector3(.088,.031,.013),Basis(X,-.114))
	else:
		# Shallow Venturi strakes on the low cars clear the suspension.
		f.paint(GUN,.36,.5,0.,SKID)
		for j in (7 if kind==1 else 5):
			var x:float=(j-(3 if kind==1 else 2))*(.159 if kind==1 else .237)
			f.box(aft+X*x-Z*.174-Y*.009,Vector3(.022,height*1.46,.684),Basis(X,.043))
		f.paint(CAST,.373,.64,0.,SKID)
		f.box(aft+Z*.128,Vector3(span,.013,.019))
	for s:float in [-1.,1.]:
		f.paint(GUN,.42,.47,0.,SKID)
		var rail:=Vector3(s*w*.877,floor_y,(g.x+g.y)*.5)
		f.box(rail,Vector3(.128,height*.84,g.y-g.x-2.*g.z-.298))
		f.paint(CAST,.32,.67,0.,SKID)
		f.box(rail+X*s*.062,Vector3(.019,.016,g.y-g.x-2.*g.z-.329))
