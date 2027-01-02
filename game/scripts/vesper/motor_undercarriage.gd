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
	var utility:=kind in [2,3,6,11,13,14]
	var hauler:=kind in [2,6,13,14]
	var sport:=kind in [1,10,15]
	var floor_y:=sill-.018
	var height:=floor_y*(.43 if utility else .26)
	# A splash shield tucks behind the lower lip. Both leading edges
	# turn up into the valance. Keep utility skid plates lower.
	var edge_y:=floor_y+height*(-.274 if utility else .16)
	var aft:=Vector3(0,edge_y,h-(.116 if utility else .157))
	var nose:=Vector3(0,edge_y,-h+(.117 if utility else .162))
	var wheel_gap:=g.w-tyre*.5-.063
	var span:=wheel_gap*1.793
	f.paint(GUN.darkened(.22),.415,.38,0.,SKID)
	if far:
		f.box(aft,Vector3(span,height,.256),Basis(X,-.087))
		f.box(nose,Vector3(span,height,.234),Basis(X,.087))
	else:
		f.bevel(aft,Vector3(span,height,.256),Basis(X,-.087),.017)
		f.bevel(nose,Vector3(span,height,.234),Basis(X,.087),.017)
	f.box(Vector3(0,floor_y-height*.26,g.y),Vector3(1.88*wheel_gap,height*.79,.211))
	if far:return
	# The lower wishbone, tie rod and bush seat on the inner face of
	# each front hub. Leave room for the steered edge of the tyre.
	for s:float in [-1.,1.]:
		var upright:=Vector3(s*(g.w-tyre*.5-.024),g.z*.682,g.x)
		var spring:=Vector3(s*wheel_gap*.62,floor_y+.016,g.x+.154)
		var low:=spring-Z*.309-Y*.003
		f.paint(GUN,.387,.51,0.,SKID)
		f.rod(low,upright,.031,.023,7,false)
		f.rod(spring,upright,.038,.025,7,false)
		f.paint(CAST,.391,.62,0.,SKID)
		f.rod(low+Y*.049,upright+Y*.054-Z*.056,.018,.015,7)
		f.paint(RUBBER,.64,.08,0.,SKID)
		f.rod(spring-Z*.024,spring+Z*.024,.046,.046,8)
		f.rod(upright-Y*.026,upright+Y*.078,.029,.036,8)
	if utility:
		# Driven half shafts end inside the uprights. The bolted aluminium
		# protection covers the differential and turns up at the crossmember.
		var diff:=Vector3(.0,g.z-.061,g.y)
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
			if hauler:
				# Nested leaves descend from the shackles on either side
				# of the driven axle. A shorter overload leaf sits below.
				var root:=Vector3(s*(wheel_gap-.087),g.z-.105,g.y)
				f.paint(GUN,.387,.59,0.,SKID)
				for leaf in 2:
					var reach:=.436-.157*leaf
					for d:float in [-1.,1.]:
						var p:=root+Vector3(.0,.025-.014*leaf,d*reach*.5)
						f.box(p,Vector3(.073,.015,reach+.004),Basis(X,-d*.112))
				f.paint(CAST,.421,.61,0.,SKID)
				f.bevel(root-Y*.018,Vector3(.093,.028,.118),Basis.IDENTITY,.006)
			_flap(f,s,floor_y,g,tyre)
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
		# A curved diffuser rises to meet the rear bumper. The fences
		# fan outward with the widening channels instead of running into
		# the rear tyres on shorter cars.
		f.paint(GUN,.36,.5,0.,SKID)
		var half:=3 if sport else (1 if kind in [8,17] else 2)
		var length:=minf(.766,h-g.y-.132)
		var surface:=floor_y-height*.52
		for j in range(-half,half+1):
			var x:float=wheel_gap*.818*j/half
			for step in 3:
				var t:=(step+.5)/3.
				var lift:=height*(t*t*.714-.26)
				var p:=Vector3(x*(.79+.21*t),surface+lift,h-.038-length*(1.-t))
				var rot:=Basis(Y,atan2(.21*x,length))*Basis(X,-atan2(1.43*t*height,length))
				var span_z:=sqrt(length*length+.0441*x*x)/3.+.006
				f.box(p,Vector3(.017,height*1.18,span_z),rot)
		f.paint(CAST,.373,.64,0.,SKID)
		f.bevel(aft+Z*.124,Vector3(span*.89,.013,.019),Basis.IDENTITY,.004)
		if kind in [8,15]:
			for s:float in [-1.,1.]:_flap(f,s,floor_y,g,tyre)
	# Recess the high-voltage pack between the rails. Drainage ribs,
	# service splits and a front splash tray catch the low street light.
	var tray:=Vector3(.0,floor_y-.012,(g.x+g.y)*.5)
	var depth:=g.y-g.x-2.*g.z-.285
	f.paint(GUN,.473,.526,0.,SKID)
	f.bevel(tray,Vector3(w*1.47,.042,depth),Basis.IDENTITY,.009)
	f.paint(CAST,.397,.605,0.,SKID)
	for x in range(-2,3):
		f.box(tray+Vector3(x*w*.245,-.022,.0),Vector3(.015,.009,depth-.081))
	f.paint(RUBBER,.587,.144,0.,SKID)
	f.box(tray-Y*.025-Z*(depth*.206),Vector3(1.415*w,.012,.036))
	for s:float in [-1.,1.]:
		f.paint(GUN,.42,.47,0.,SKID)
		var rail:=Vector3(s*w*.877,floor_y,(g.x+g.y)*.5)
		f.box(rail,Vector3(.128,height*.84,g.y-g.x-2.*g.z-.298))
		f.paint(CAST,.32,.67,0.,SKID)
		f.box(rail+X*s*.062,Vector3(.019,.016,g.y-g.x-2.*g.z-.329))

static func _flap(f:F,s:float,floor_y:float,g:Vector4,tyre:float):
	var high:=floor_y+.064
	var length:=minf(.205,high-.076)
	var flap:=Vector3(s*g.w,high-.5*length,g.y+g.z+.105)
	f.paint(RUBBER,.72,.064,0.,SKID)
	f.bevel(flap,Vector3(tyre*.97,length,.018),Basis(X,-.109),.006)
	f.paint(GUN,.343,.61,0.,SKID)
	var clip:=flap+Z*.012+Y*(length*.27)
	f.box(clip,Vector3(tyre*.933,.042,.018),Basis(X,-.109))
	for d:float in [-1.,1.]:
		var pin:=clip+Vector3(d*tyre*.281,.0,.008)
		f.paint(CAST,.39,.51,0.,SKID)
		f.rod(pin,pin+Z*.009,.009,-1.,6)
