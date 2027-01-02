extends "minster_lights.gd"
## One shared bench, facing the choir (+Z). The cheek is sawn from a
## single plank. The same line drives its silhouette and the curled cap.
const DECK:=1
const STILE:=2
const POLISHED:=3
const CAST:=4
const RECESS:=5
const DAMASK:=6
const PIPING:=7
const LEAVES:=8
const BINDING:=9
const SHAFT:=10
const END:=1.78
const PITCH:=.432
const RAIL:=.0231

func settle()->ArrayMesh:
	# Keep the sawn shape, rolls, footings and cushions at all distances.
	# Drop the smallest carving first, then the bronze rack and tracery.
	_frame()
	for s:float in BOTH:_cheek(s)
	var far:=_idx.duplicate()
	for s:float in BOTH:
		_cheek_carving(s,false)
		_back(s,false)
	at=Transform3D.IDENTITY
	_rack()
	var mid:=_idx.duplicate()
	for s:float in BOTH:
		_cheek_carving(s,true)
		_back(s,true)
	return Mason._seal(self,{.009:mid,.029:far})

func _frame()->void:
	pivot=Vector2(DECK,1.)
	board(Y*.443+Z*.009,Vector3(3.49,.062,.481),Basis(X,-.022),.018)
	pivot=Vector2(POLISHED,2.)
	rod(Vector3(-1.733,.447,.239),Vector3(1.733,.447,.239),.032,.032,12,false)
	pivot=Vector2(RECESS,3.)
	# The book rail and kneelers are recessed under the projecting lip.
	bevel(Y*.25-Z*.039,Vector3(3.46,.329,.044),Basis.IDENTITY,.007)
	pivot=Vector2(STILE,4.)
	bevel(Y*.207,Vector3(.074,.414,.429),Basis.IDENTITY,.008)
	pivot=Vector2(DECK,5.)
	board(Y*.044+Z*.143,Vector3(3.466,.054,.273),Basis.IDENTITY,.009)
	for s:float in BOTH:
		pivot=Vector2(DAMASK,s)
		soft_box(X*s*.873+Y*.104+Z*.169,Vector3(1.651,.083,.239),.033)
		pivot=Vector2(PIPING,s)
		rod(X*s*.073+Y*.097+Z*.286,X*s*1.672+Y*.097+Z*.286,.005,.005,6)
	# Raked back with solid mortised rails. Same rake for the sunk panels.
	at=Transform3D(Basis(X,-.099),Vector3(0,.465,-.175))
	pivot=Vector2(RECESS,6.)
	box(Y*.27,Vector3(3.49,.545,.047))
	pivot=Vector2(DECK,7.)
	board(Y*.028,Vector3(3.48,.062,.085),Basis.IDENTITY,.008)
	pivot=Vector2(DECK,8.)
	board(Y*.52,Vector3(3.48,.065,.084),Basis.IDENTITY,.012)
	pivot=Vector2(POLISHED,9.)
	rod(Y*.555-X*1.74,Y*.555+X*1.74,.047,.047,14,false)
	at=Transform3D.IDENTITY

# All curved bands share vertices along their length. Flattening the
# half-round cutters makes the shadows under the tracery quite shallow.
func _sweep(path:PackedVector2Array,depth:float,r:float,h:float,n:int,full:=false,taper:=0.)->void:
	var along:=0.
	for i in path.size():
		if i>0:along+=path[i].distance_to(path[i-1])
		var dir:=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var across:=Vector3(-dir.y,dir.x,0.)
		var base:=Vector3(path[i].x,path[i].y,depth)
		var width:=1.-taper*smoothstep(.35,1.,float(i)/(path.size()-1))
		for j in n+1:
			var a:=(TAU if full else PI)*j/n
			var p:=base+across*(width*r*cos(a))+Z*(width*h*sin(a))
			var normal:=(across*h*cos(a)+Z*r*sin(a)).normalized()
			_v(p,normal,Vector2(a*r,along),pivot)
			if i==0 or j==0:continue
			var k:=_pos.size()-n-3
			_idx.append_array([k,k+n+1,k+1,k+1,k+n+1,k+n+2])
	if full:
		# The round cut on the back of the arm is visible from the row behind.
		var last:=_pos.size()-n-1
		var head:=last-(path.size()-1)*(n+1)
		for j in range(1,n-1):
			_idx.append_array([head,head+j,head+j+1,last,last+j+1,last+j])

func _curve(path:PackedVector2Array,a:Vector2,b:Vector2,c:Vector2,n:int)->void:
	var start:=path[-1]
	for i in range(1,n+1):
		path.append(start.bezier_interpolate(a,b,c,float(i)/n))

func _cheek(s:float)->void:
	at=Transform3D(Basis(Z,Y,-X),X*s*END)
	pivot=Vector2(DECK,11.)
	bevel(Y*.047,Vector3(.673,.094,.152),Basis.IDENTITY,.012)
	pivot=Vector2(DECK,12.)
	bevel(Y*.112,Vector3(.634,.05,.134),Basis.IDENTITY,.008)
	var cap:=PackedVector2Array([Vector2(-.297,.996)])
	_curve(cap,Vector2(-.289,1.147),Vector2(-.201,1.17),Vector2(-.154,1.17),8)
	_curve(cap,Vector2(.05,1.17),Vector2(-.032,.813),Vector2(.262,.813),13)
	var cheek:=PackedVector2Array([Vector2(-.31,.09),Vector2(.288,.09),Vector2(.288,.619)])
	_curve(cheek,Vector2(.286,.684),Vector2(.355,.659),Vector2(.342,.755),4)
	_curve(cheek,Vector2(.332,.796),Vector2(.294,.813),cap[-1],4)
	for i in range(cap.size()-2,-1,-1):cheek.append(cap[i])
	cheek.append(Vector2(-.319,.91))
	pivot=Vector2(STILE,14.)
	var tri:=Geometry2D.triangulate_polygon(cheek)
	for face:float in BOTH:
		var first:=_pos.size()
		for p:Vector2 in cheek:
			_v(Vector3(p.x,p.y,.051*face),Z*face,p,pivot)
		for i in range(0,tri.size(),3):
			var a:=first+tri[i]
			var b:=first+tri[i+1]
			var c:=first+tri[i+2]
			_idx.append_array([a,c,b] if face>0. else [a,b,c])
	for j in cheek.size():
		var p:=Vector3(cheek[j-1].x,cheek[j-1].y,-.051)
		var q:=Vector3(cheek[j].x,cheek[j].y,-.051)
		Mason._face(self,at*p,at*q,at*(q+Z*.102),at*(p+Z*.102),at.basis*((q-p).cross(Z)))
	pivot=Vector2(DECK,15.)
	bevel(Vector3(-.034,.73,0.),Vector3(.555,.043,.121),Basis.IDENTITY,.007)
	pivot=Vector2(STILE,16.)
	for x:float in [-.29,.264]:
		bevel(Vector3(x,.421,0.),Vector3(.049,.605,.12),Basis.IDENTITY,.008)
	# Rail, planted spiral on each face, and shallow brass pin at the eye.
	var eye:=Vector2(.262,.748)
	for j in range(1,14):cap.append(eye+Vector2.DOWN.rotated(-j*PI/13.)*.065)
	pivot=Vector2(POLISHED,17.)
	_sweep(cap,0.,.031,.073,12,true)
	for side:float in BOTH:
		var line:=PackedVector2Array()
		for i in 26:
			line.append(eye+Vector2.UP.rotated(-i*.291)*(.065-.00229*i))
		pivot=Vector2(POLISHED,18.)
		_sweep(line,.061*side,.011,.012,6,true,.57)
		var pin:=Vector3(eye.x,eye.y,.062*side)
		pivot=Vector2(CAST,19.)
		ball(pin,Vector3(.009,.009,.004),7,4)
	at=Transform3D.IDENTITY

# The little lancets on the back and the cheek use the same two-centred
# head and the same inward hooked cusps, cut at different radii.
func _lancet(p:Vector3,r:float,rise:float,fine:bool)->void:
	for s:float in BOTH:
		var path:=PackedVector2Array([Vector2(p.x+s*r,p.y)])
		if fine:
			path[0]+=Vector2(-s*.214*r,.573*rise)
			_curve(path,Vector2(p.x+s*.696*r,p.y+.52*rise),Vector2(p.x+s*.415*r,p.y+.511*rise),Vector2(p.x+s*.426*r,p.y+.306*rise),4)
			pivot=Vector2(POLISHED,21.)
			_sweep(path,p.z,.006,.01,3,false,.73)
			path=PackedVector2Array([path[-1]])
			_curve(path,Vector2(p.x+s*.364*r,p.y+.456*rise),Vector2(p.x+s*.526*r,p.y+.61*rise),Vector2(p.x+s*.196*r,p.y+.834*rise),4)
			path.reverse()
			_sweep(path,p.z,.006,.01,3,false,.73)
		else:
			_curve(path,Vector2(p.x+s*r,p.y+.442*rise),Vector2(p.x+s*.53*r,p.y+.791*rise),Vector2(p.x,p.y+rise),7)
			pivot=Vector2(POLISHED,22.)
			_sweep(path,p.z,.016,.021,5)

func _back(s:float,fine:bool)->void:
	at=Transform3D(Basis(X,-.099)*Basis(X*s,Y,Z*s),Vector3(0,.465,-.175))
	for j in 8:
		var x:=(j-3.5)*PITCH
		_lancet(Vector3(x,.298,RAIL),.197,.191,fine)
	for j in 9:
		var p:=Vector3((j-4)*PITCH,0.,RAIL)
		if fine:
			pivot=Vector2(SHAFT,24.)
			turned(p,[Vector2(.021,.256),Vector2(.027,.274),Vector2(.031,.28),Vector2(.027,.288),Vector2(.031,.298)],7)
		else:
			pivot=Vector2(STILE,25.)
			box(p+Y*.272,Vector3(.038,.466,.015))
			pivot=Vector2(SHAFT,26.)
			rod(p+Y*.053,p+Y*.275,.02,.016,7,false)

func _cheek_carving(s:float,fine:bool)->void:
	at=Transform3D(Basis(-Z*s,Y,X*s),s*X*(END+.05))
	for j in 3:
		_lancet(Vector3(s*(j-1)*.165,.534,0.),.081,.173,fine)
	if not fine:
		for j in 4:
			var p:=X*s*(j-1.5)*.165
			pivot=Vector2(SHAFT,27.)
			rod(p+Y*.129,p+Y*.529,.014,.013,8,false)
			turned(p,[Vector2(.018,.495),Vector2(.027,.523),Vector2(.024,.529),Vector2(.025,.539)],8)
	# Two lobes below a pointed crest. The poppy and its leaves are
	# relief carvings seated inside this frame, not on the hand rail.
	at.origin+=at.basis.x*s*.138
	for k:float in BOTH:
		if not fine:
			var loop:=PackedVector2Array([Vector2(.122*k,.746)])
			_curve(loop,Vector2(.18*k,.883),Vector2(.126*k,.962),Vector2(.044*k,.928),7)
			_curve(loop,Vector2(.079*k,.987),Vector2(.066*k,1.036),Vector2(0.,1.111),6)
			pivot=Vector2(POLISHED,28.)
			_sweep(loop,0.,.014,.024,5)
		else:
			pivot=Vector2(SHAFT,29.)
			var stem:=PackedVector2Array([Vector2(.0,.747)])
			_curve(stem,Vector2(k*.012,.852),Vector2(k*.032,.839),Vector2(k*.069,.881),5)
			_sweep(stem,.003,.005,.009,4)
			for j in 4:
				var v:=X*k*cos(.41+j*.537)+Y*sin(.41+j*.537)
				var start:=Vector3(k*.066,.877,.009)
				var tip:=start+v*.031
				rod(start,tip,.004,.011,6,false)
				ball(tip,Vector3(.01,.01,.011),5,3)
			for j in 3:
				var start:=Vector3(.0,.745+j*.026,.005)
				var tip:=start+Vector3((.113-.023*j)*k,.039+.011*j,0.)
				var mid:=start*.4+tip*.6+Y*.024
				rod(start,mid,.002,.014,6,false)
				rod(mid,tip,.014,.001,6,false)
	if fine:
		pivot=Vector2(SHAFT,30.)
		rod(Y*.741,Y*.962,.007,.004,7,false)
		turned(Vector3.ZERO,[Vector2(.006,.95),Vector2(.021,.967),Vector2(.023,.99),Vector2(.012,1.005),Vector2(.021,1.011),Vector2(0.,1.014)],9)

func _rack()->void:
	pivot=Vector2(CAST,0.)
	rod(Vector3(-1.65,.273,.077),Vector3(1.65,.273,.077),.008,.008,8)
	for x:float in [-1.633,.0,1.633]:
		var p:=Vector3(x,.273,.077)
		rod(p-Z*.112,p,.014,.007,7)
		ball(p,Vector3.ONE*.014,7,4)
		for s:float in BOTH:ball(p-Z*.098+s*Y*.023,Vector3(.011,.006,.011),6,3)
	pivot=Vector2(DECK,31.)
	bevel(Vector3(0,.171,.012),Vector3(3.46,.026,.141),Basis.IDENTITY,.005)
	for s:float in BOTH:
		var p:=Vector3(s*.875,.286,.032)
		var angle:=Basis(X,-.25)
		pivot=Vector2(LEAVES,s)
		bevel(p,Vector3(.136,.199,.029),angle,.003)
		pivot=Vector2(BINDING,s)
		for face:float in BOTH:
			bevel(p+angle.z*face*.017,Vector3(.151,.207,.006),angle,.002)
		rod(p-X*.071-angle.y*.103,p-X*.071+angle.y*.103,.019,.019,9)
