extends "res://scripts/relay_forge.gd"
## One room in door coordinates. All local axes face into the room.
## The front wall at -220 mm leaves the entire frame pocket free.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BOTH:=[-1.,1.]
const WALNUT:=Color("86563b")
const OAK:=Color("a77951")
const EBONY:=Color("42352e")
const RUBBED:=Color("6c412f")
const BRASS:=Color("dca354")
const GOLD:=Color("e6bc74")
const IRON:=Color("47403c")
const CREAM:=Color("e9d1a2")
const WINE:=Color("903c36")
const INK:=Color("25352f")
const PLUM:=Color("742634")
const CLARET:=Color("631e2a")
const CARVED:=Color("653b25")
const INLAY:=Color("ae7240")
const TRIM:=Color("c9914c")
const FOOT:=Vector3(.404,0.,.39)
enum {WOOD,METAL,VELVET,WALL,RUG,PAINTING,WINDOW,TILE,PARQUET,SPINE,LIGHT,ENAMEL,CLOCK,PLASTER,PLUSH,THROW}
var candles:Array[Vector3]=[]
var seats:=[]
var lights:=[]
var hearth:=Vector3.ZERO

func build(shop:bool,width:float,depth:float,height:float)->Dictionary:
	_shell(shop,width,depth,height)
	_objects(shop)
	# Near-only room, cached across all city blocks. Do not build a new
	# simplification chain while streaming each room type for the first time.
	var room:=ArrayMesh.new()
	room.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],{},FORM)
	return {"mesh":room,"seats":seats,"lights":lights,"fire":hearth,"candles":candles}

func _finish(tint:Color,stock:=WOOD)->void:
	paint(tint,.5,stock/16.)

func _solid(p:Vector3,w:float,h:float,d:float,curve:=0.)->void:
	seats.append({"p":at*p,"size":Vector3(w,h,d),"basis":at.basis,"roundness":curve})

func _light(p:Vector3,c:Color,power:float,reach:float,coal:=false)->void:
	lights.append({"p":at*p,"tint":c,"energy":power,"reach":reach,"coal":coal})

func _shell(shop:bool,width:float,depth:float,h:float)->void:
	var mid:=Z*(-depth*.5)
	_finish(Color.WHITE,TILE if shop else PARQUET)
	box(mid-Y*.008,Vector3(width,.032,depth-.012))
	_finish(Color("ac8961") if shop else Color("d9caac"),PLASTER)
	box(mid+Y*(h-.018),Vector3(width,.04,depth))
	for i in 7:
		_finish(EBONY if shop else OAK)
		box(mid+Y*(h-.062)+X*(i-3),Vector3(.064,.071,depth))
		box(mid+Y*(h-.063)+Z*(i-3),Vector3(width,.074,.066))
	_face(Vector3(0,0,-depth),0.,width,h,shop)
	for s:float in BOTH:
		_face(Vector3(width*.5*s,0,-depth*.5),-PI*.5*s,depth,h,shop)
		var a:=width*.25+.508
		_face(Vector3(a*s,0,-.22),PI,width*.5-1.016,h,shop)
	at=Transform3D.IDENTITY
	_finish(EBONY)
	box(Vector3(0,(h+2.65)*.5,-.258),Vector3(2.04,h-2.65,.082))
	for side:float in BOTH:
		box(Vector3(side*1.068,1.352,-.287),Vector3(.095,2.704,.121))
	box(Vector3(0,2.704,-.289),Vector3(2.244,.102,.136))

func _face(p:Vector3,yaw:float,w:float,h:float,shop:bool)->void:
	at=Transform3D(Basis(Y,yaw),p)
	_finish(Color.WHITE,WALL)
	box(Vector3(0,h*.5,.022),Vector3(w,h,.044))
	_finish(EBONY)
	box(Vector3(0,.485,.053),Vector3(w,.97,.036))
	var count:=roundi(w/.63)
	var pitch:=w/count
	for j in count:
		var x:=(j+.5)*pitch-w*.5
		_finish(WALNUT)
		bevel(Vector3(x,.514,.072),Vector3(pitch-.037,.688,.035),Basis.IDENTITY,.012)
		_finish(RUBBED)
		bevel(Vector3(x,.514,.085),Vector3(pitch-.112,.623,.034),Basis.IDENTITY,.016)
	for row:Vector3 in [Vector3(.073,.122,.125),Vector3(.905,.053,.132),Vector3(.967,.074,.154),
			Vector3(1.026,.034,.136),Vector3(h-.229,.036,.135),Vector3(h-.166,.088,.157),Vector3(h-.085,.082,.209)]:
		_finish(OAK if row.x>1.16 and not shop else WALNUT)
		bevel(Vector3(0,row.x,row.z*.5),Vector3(w,row.y,row.z),Basis.IDENTITY,.012)
	_finish(BRASS,METAL)
	box(Vector3(0,1.007,.145),Vector3(w,.009,.014))

func _objects(shop:bool)->void:
	if shop:_shop()
	else:_parlour()
	_frame(Vector3(0,0,-.3),PI)
	for side:float in BOTH:
		_frame(Vector3(2.49*side,0,-.302),PI)
		_cabinet(1.72,3 if shop else 2)
	_frame(Vector3(0.,0.,-4.06))
	_pendant()
	_light(Y*2.48,Color("ffd2a2"),2.76,5.65)

func _frame(p:Vector3,yaw:=0.)->void:
	at=Transform3D(Basis(Y,yaw),p)

func _pendant()->void:
	_finish(BRASS,METAL)
	turned(Vector3.ZERO,[Vector2(.029,3.05),Vector2(.021,3.28),Vector2(.036,3.29),Vector2(.037,3.42),
		Vector2(.156,3.458),Vector2(.164,3.51)],14)
	turned(Vector3.ZERO,[Vector2(.057,2.951),Vector2(.204,2.977),Vector2(.224,2.989),Vector2(.23,3.011),
		Vector2(.141,3.056),Vector2(.066,3.122),Vector2(.048,3.199)],18)
	turned(Vector3.ZERO,[Vector2(.018,2.542),Vector2(.042,2.578),Vector2(.036,2.609),Vector2(.098,2.65),
		Vector2(.116,2.703),Vector2(.092,2.739)],14)
	for i in 3:
		var off:=X.rotated(Y,TAU*i/3.)
		rod(Y*2.687+off*.078,Y*2.85+off*.209,.008,-1.,6)
		rod(Y*2.849+off*.209,Y*3.012+off*.225,.008,-1.,6)
	_finish(Color("ffe4af"),LIGHT)
	ball(Y*2.849,Vector3(.138,.172,.138),16,10)

func _sash(width:float)->void:
	_finish(EBONY)
	box(Vector3(0,1.98,.132),Vector3(width+.18,2.296,.149))
	_finish(Color.WHITE,WINDOW)
	panel(Vector3(0,1.979,.214),Vector2(width,2.14),Basis.IDENTITY,0)
	_finish(OAK)
	for j in 4:
		var y:=.94+j*.692
		box(Vector3(0,y,.247),Vector3(width,.041,.062))
	for j in 5:
		box(Vector3((j-2.)*width*.25,1.963,.246),Vector3(.038,2.17,.059))
	for s:float in BOTH:
		bevel(Vector3(s*(width*.5+.038),1.98,.223),Vector3(.131,2.288,.139))
	bevel(Vector3(0,.898,.184),Vector3(width+.41,.092,.407))
	bevel(Vector3(0,3.106,.16),Vector3(width+.314,.136,.287))
	_finish(BRASS,METAL)
	rod(Vector3(-width*.5-.44,3.257,.327),Vector3(width*.5+.44,3.257,.327),.025)
	for s:float in BOTH:
		_finish(Color("66402f"),VELVET)
		# Heavy folds taper into a gathered tie, then flare towards the hem.
		for i in 9:
			var dx:=(i-4.)*.076
			var start:=Vector3(s*(width*.5+dx),3.254,.384+.043*sin(i*2.36))
			var tie:=Vector3(s*(width*.5+.118+dx*.48),1.318,.374+.03*sin(i*2.36))
			var floor_end:=Vector3(s*(width*.5+.063+dx*.86),.058+.021*sin(i),.461+.052*sin(i*2.36))
			rod(start,tie,.078,.048,7)
			rod(tie,floor_end,.048,.077,7)
		_finish(BRASS,METAL)
		var p:=Vector3(s*(width*.5+.118),1.318,.374)
		ring(p,Y,.205,.017,19,5)
		rod(p+Z*.204,p+Z*.235-Y*.19,.012,.021,6)
	_light(Vector3(0,2.029,.66),Color("b0d5ff"),2.19,5.52)

func _canvas(w:float,h:float)->void:
	_finish(WALNUT)
	box(Vector3(0,2.306,.087),Vector3(w+.23,h+.23,.084))
	_finish(Color.WHITE,PAINTING)
	panel(Vector3(0,2.306,.134),Vector2(w,h),Basis.IDENTITY,0)
	_finish(GOLD,METAL)
	for s:float in BOTH:
		for rim in [0.,.061]:
			var r:float=rim
			bevel(Vector3(0,2.306+s*(h*.5+.017+r),.143),Vector3(w+.061+r*2.,.043,.061),Basis.IDENTITY,.009)
			bevel(Vector3(s*(w*.5+.017+r),2.306,.143),Vector3(.043,h+.061+r*2.,.061),Basis.IDENTITY,.009)
		for t:float in BOTH:
			ball(Vector3(s*(w*.5+.048),2.306+t*(h*.5+.048),.174),Vector3(.064,.064,.024),8,4)

func _bookcase(w:float)->void:
	_cabinet(w,2)
	_finish(EBONY)
	box(Vector3(0,1.993,.127),Vector3(w,2.14,.066))
	_finish(WALNUT)
	for s:float in BOTH:
		bevel(Vector3((w-.081)*s*.5,1.99,.254),Vector3(.072,2.14,.372))
	for i in 7:
		var y:=1.032+i*.337
		_finish(OAK)
		bevel(Vector3(0,y,.26),Vector3(w+.024,.042,.403),Basis.IDENTITY,.007)
		if i==6:break
		var count:=floori((w-.193)/.073)
		var pitch:=(w-.193)/count
		for j in count:
			var id:=(i*7+j*19+int(w*52))%16
			var h:=.214+.061*(.5+.5*cos(i*4.31+.723*j))
			var q:=Vector3((j+.5-count*.5)*pitch,y+.022+h*.5,.261+.016*sin(i+j))
			_finish(RUBBED)
			box(q,Vector3(pitch-.002,h,.282))
			_finish(Color.WHITE,SPINE)
			panel(q+Z*.142,Vector2(pitch-.004,h),Basis.IDENTITY,id,Vector2(8.,2.))
	_finish(RUBBED)
	bevel(Vector3(0,3.13,.26),Vector3(w+.118,.135,.539))

func _cabinet(w:float,drawers:int,counter:=false)->void:
	var d:=.769 if counter else .526
	_solid(Z*d*.5,w,1.,d)
	_finish(EBONY)
	box(Vector3(0,.485,d*.5),Vector3(w,.926,d))
	for base:Vector2 in [Vector2(.086,.117),Vector2(.916,.066),Vector2(.99,.073)]:
		_finish(OAK if base.x>.951 else WALNUT)
		bevel(Vector3(0,base.x,d*.5),Vector3(w+.082,base.y,d+.128),Basis.IDENTITY,.012)
	var n:=maxi(2,roundi(w/.623))
	var span:=(w-.081)/n
	for i in n:
		var x:=(i+.5-n*.5)*span
		var step:=.681/drawers
		for j in drawers:
			var p:=Vector3(x,.17+(j+.5)*step,d+.024)
			_finish(WALNUT)
			bevel(p,Vector3(span-.017,step-.018,.052),Basis.IDENTITY,.009)
			_finish(RUBBED)
			box(p+Z*.029,Vector3(span-.078,step-.066,.018))
			_finish(BRASS,METAL)
			bevel(p+Z*.049,Vector3(.154,.051,.027),Basis.IDENTITY,.006)
			ball(p+Z*.063,Vector3(.048,.026,.027),7,4)
		_finish(OAK)
		box(Vector3(x+span*.5,.508,d+.03),Vector3(.023,.739,.047))

func _dial(p:Vector3,r:float,angle:float)->void:
	_finish(BRASS,METAL)
	rod(p-Z*.085,p,r,-1.,22)
	ring(p,Z,.958*r,.048*r,24,5)
	_finish(CREAM,ENAMEL)
	rod(p,p+Z*.005,r*.908,-1.,24)
	_finish(Color.WHITE,CLOCK)
	panel(p+Z*.006,Vector2.ONE*r*1.794,Basis.IDENTITY,0)
	_finish(INK,METAL)
	for i in 12:
		var v:=Y.rotated(Z,TAU*i/12.)
		box(p+v*r*.741+Z*.01,Vector3(r*.038,r*.159,.004),Basis(Z,TAU*i/12.))
	for t:float in [angle,angle*5.72]:
		var v:=Y.rotated(Z,t)
		rod(p-v*r*.096+Z*.017,p+v*r*(.462 if t==angle else .75)+Z*.017,.024*r,.012*r,5)
	_finish(GOLD,METAL)
	rod(p+Z*.016,p+Z*.031,r*.071,-1.,8)

func _book(p:Vector3,a:float)->void:
	_finish(CREAM,ENAMEL)
	box(p+Y*.027,Vector3(.198,.041,.273),Basis(Y,a))
	_finish(WINE if a>0. else INK,VELVET)
	for y:float in [.003,.051]:
		box(p+Y*y,Vector3(.21,.008,.286),Basis(Y,a))
	rod(p+Y*.027+Basis(Y,a)*Vector3(-.101,0,-.142),p+Y*.027+Basis(Y,a)*Vector3(-.101,0,.142),.028,-1.,7)

func _candle(p:Vector3)->void:
	# A turned column, fluted foot and a shallow, rolled drip pan. The
	# return down to the socket closes the top even from a high angle.
	_finish(Color("6e4424"),METAL)
	rod(p-Y*.002,p+Y*.006,.078,.081,32)
	_finish(BRASS,METAL)
	turned(p,[Vector2(.081,.004),Vector2(.083,.008),Vector2(.083,.013),Vector2(.079,.016),
		Vector2(.066,.017),Vector2(.061,.023),Vector2(.045,.026),Vector2(.033,.039),
		Vector2(.022,.054),Vector2(.022,.063),Vector2(.026,.066),Vector2(.024,.071),
		Vector2(.017,.074),Vector2(.013,.133),Vector2(.016,.156),Vector2(.024,.163),
		Vector2(.027,.169),Vector2(.026,.177),Vector2(.019,.184),Vector2(.017,.195),
		Vector2(.028,.208),Vector2(.048,.215),Vector2(.057,.222),Vector2(.06,.229),
		Vector2(.059,.232),Vector2(.056,.233),Vector2(.053,.23),Vector2(.049,.224),
		Vector2(.045,.222),Vector2(.033,.222),Vector2(.032,.229),Vector2(.033,.241),
		Vector2(.032,.246),Vector2(.029,.246),Vector2(.028,.231),Vector2(.025,.23),
		Vector2(.0,.23)],32)
	_finish(TRIM,METAL)
	for k in 16:
		var a:=k*TAU/16.
		ball(p+Y*.033+X.rotated(Y,a)*.042,Vector3(.015,.004,.004),8,4,Basis(Y,a)*Basis(Z,-.72))
	for y:float in [.076,.083,.149]:
		ring(p+Y*y,Y,.017,.0025,18,6)
	_finish(GOLD,METAL)
	ring(p+Y*.232,Y,.058,.002,36,6)
	ring(p+Y*.245,Y,.032,.0023,26,6)
	ring(p+Y*.014,Y,.082,.002,32,6)
	candles.append(at*(p+Y*.23))

# Each row follows a closed section of the upholstered shape. Calculate
# normals after stuffing and tufting so they also describe the depressions.
func _skin(start:int,count:int,reverse:=false)->void:
	var last:=_pos.size()-count
	for row in range(start,last+1,count):
		for j in count:
			var a:=row+j
			var b:=row+(j+1)%count
			var u:=_pos[b]-_pos[row+(j+count-1)%count]
			var v:=_pos[mini(row+count,last)+j]-_pos[maxi(row-count,start)+j]
			_nor[a]=u.cross(v).normalized()*(-1. if reverse else 1.)
			if row==last:continue
			if reverse:
				_idx.append_array([a,b,a+count,b,b+count,a+count])
			else:
				_idx.append_array([a,a+count,b,b,a+count,b+count])
	# A fan caps each end. Side normals stay continuous at the join.
	for row:int in [start,last]:
		var mid:=Vector3.ZERO
		for j in count:mid+=_pos[row+j]
		var hub:=_pos.size()
		_v(Vector3.ZERO,Y,Vector2.ZERO,Vector2.ZERO)
		_pos[hub]=mid/count
		var cap:=Vector3.ZERO
		for j in count:
			var a:=row+j
			var b:=row+(j+1)%count
			cap+=(_pos[a]-_pos[hub]).cross(_pos[b]-_pos[hub])
			if (row==last)!=reverse:_idx.append_array([hub,b,a])
			else:_idx.append_array([hub,a,b])
		_nor[hub]=cap.normalized()*(1. if (row==last)!=reverse else -1.)

# A shaped length of piping or the raised bead of a carved moulding.
func _braid(path:PackedVector3Array,axis:Vector3,r:float,steps:=6)->void:
	var start:=_pos.size()
	var length:=0.
	for i in path.size():
		var p:=path[i]
		var tangent:=(path[mini(path.size()-1,i+1)]-path[maxi(i-1,0)]).normalized()
		var across:=axis.cross(tangent).normalized()
		var up:=tangent.cross(across)
		if i>0:length+=p.distance_to(path[i-1])
		for j in steps:
			var a:=j*TAU/steps
			var n:=up*cos(a)-across*sin(a)
			_v(p+n*r,n,Vector2(length,a*r),Vector2.ZERO)
	_skin(start,steps)

func _pile(p:Vector3,occlusion:float)->void:
	# The first custom channel carries the compression of the velvet.
	_p[0]=roundi(clampf(occlusion,.06,1.)*255.)
	_v(p,Y,Vector2.ZERO,Vector2.ZERO)

# Pull the cloth through a staggered grid of buttons. The two diagonal
# folds peter out before they reach the rolled top and the seat joint.
func _tuft(u:float,v:float)->Vector4:
	var x:=u*(.368+.022*v)
	var y:=.353+.962*v+.034*u*u*v*v*v-.064*(1.-smoothstep(0.,.156,v))
	var z:=-.156-.151*v+.079*u*u+.018*cos(v*PI*3.)
	var a:=4.*u
	var b:=(v-.25)*6.
	var mask:=smoothstep(.045,.182,v)*(1.-smoothstep(.79,.942,v))
	var warp:=sin(PI*b)*(.041*sin(11.*v+7.*u)+.049*sin(13.*u))
	var l:=absf(fposmod(a+b+warp+1.,2.)-1.)
	var r:=absf(fposmod(a-b+warp+1.,2.)-1.)
	var d:=minf(l,r)
	var well:=exp(-5.62*(l*l+r*r))
	var valley:=exp(-12.*d)
	var puff:=sqrt(l*r)
	z+=mask*(.026*puff-.044*well-.013*valley)
	z-=.029*smoothstep(.952,1.,v)
	var shade:=(1.-mask*(.66*well+.23*valley))*(.51+.49*smoothstep(.14,.24,v))
	return Vector4(x,y,z,shade)

func _tufted_back()->void:
	_finish(PLUM,PLUSH)
	var start:=_pos.size()
	const N:=48
	var crown:=PackedVector3Array()
	for row in 49:
		var v:=row/48.
		var end:=_tuft(1.,v)
		var rear:=-.334-.143*v+.034*smoothstep(.92,1.,v)
		var half:=end.x
		for j in N+1:
			var q:=_tuft(j*2./N-1.,v)
			var p:=Vector3(q.x,q.y,q.z)
			_pile(p,q.w)
			if row==48:crown.append(p-Z*.005)
		_pile(Vector3(half+.025,end.y,end.z-.079),.7)
		_pile(Vector3(half+.021,end.y,rear+.075),.75)
		for j in 17:
			var u:=1.-j*.125
			_pile(Vector3(u*half,end.y-.034*(1.-u*u)*v*v*v,rear+.021*u*u),.92)
		_pile(Vector3(-half-.021,end.y,rear+.075),.75)
		_pile(Vector3(-half-.025,end.y,end.z-.079),.7)
	_skin(start,N+22)
	_finish(CLARET,PLUSH)
	_braid(crown,Y,.005)
	for j in 4:
		for i in range(-3,4):
			if (i+j)%2!=0:continue
			var p:=_tuft(i*.25,.25+j/6.)
			ball(Vector3(p.x,p.y,p.z+.005),Vector3(.017,.018,.012),9,4)

func _corner(t:float,n:float)->Vector2:
	var v:=Vector2(sin(t),cos(t))
	return v*pow(pow(absf(v.x),n)+pow(absf(v.y),n),-1./n)

func _seat_pad()->void:
	_finish(PLUM,PLUSH)
	var start:=_pos.size()
	var welt:=PackedVector3Array()
	# Radius, height, contact with surrounding fabric.
	const SECTION:=[Vector3(.74,.292,.3),Vector3(.942,.296,.42),Vector3(.993,.321,.7),
		Vector3(1.016,.362,.92),Vector3(1.02,.41,1.),Vector3(.998,.466,.88),
		Vector3(.981,.477,.71),Vector3(.963,.489,.98),Vector3(.917,.505,1.),
		Vector3(.82,.524,1.),Vector3(.71,.533,1.),Vector3(.575,.535,1.),
		Vector3(.408,.523,.95),Vector3(.251,.51,.92),Vector3(.098,.506,.91)]
	const N:=64
	for k in SECTION.size():
		var section:Vector3=SECTION[k]
		for j in N:
			var t:=TAU*j/N
			var radial:=_corner(t,8.)
			var x:=radial.x
			var z:=radial.y
			var crease:=pow(.5+.5*sin(19.*t+2.*sin(t*5.)+k*.38),4.)
			var pull:=crease*smoothstep(.51,.92,section.x)
			var r:=section.x-.011*pull
			var p:=Vector3(.359*x*r,section.y+.007*sin(t*7.+.32*k)*r-.009*pull,.098+.387*z*r)
			_pile(p,section.z-.14*pull)
			if k in [2,6]:welt.append(p+Vector3(x,0.,z)*.002)
	_skin(start,N)
	_finish(Color("8d3442"),PLUSH)
	for row in 2:
		var loop:=welt.slice(row*N,(row+1)*N)
		loop.append(loop[0])
		_braid(loop,Y,.005)

func _wing(s:float)->void:
	# Each row specifies height, distance from the centre line, thickness
	# and the reach of the ear towards the front of the chair.
	const CUT:=[Vector4(.505,.408,.073,-.036),Vector4(.672,.407,.078,-.017),
		Vector4(.768,.406,.075,-.058),Vector4(.87,.397,.069,-.103),
		Vector4(.961,.396,.068,-.113),Vector4(1.042,.404,.067,-.098),
		Vector4(1.136,.425,.07,-.054),Vector4(1.229,.444,.072,-.02),
		Vector4(1.29,.45,.069,-.016),Vector4(1.334,.441,.062,-.048),
		Vector4(1.357,.434,.043,-.117),Vector4(1.36,.431,.026,-.21)]
	_finish(PLUM,PLUSH)
	var start:=_pos.size()
	var seam:=PackedVector3Array()
	const N:=24
	for row in (CUT.size()-1)*3+1:
		var k:=mini(row/3,CUT.size()-2)
		var a:Vector4=CUT[k]
		var b:Vector4=CUT[k+1]
		var cut:=a.cubic_interpolate(b,CUT[maxi(0,k-1)],CUT[mini(CUT.size()-1,k+2)],row/3.-k)
		var back:=-.326-.122*cut.x+.032*smoothstep(1.302,1.36,cut.x)
		for j in N:
			var radial:=_corner(TAU*j/N,3.37)
			var z:=lerpf(back,cut.w,.5+.5*radial.y)
			var x:=cut.y+cut.z*radial.x+.006*sin(4.*z+row*.227)
			_pile(Vector3(s*x,cut.x,z),.63+.37*smoothstep(.68,.88,cut.x))
		if row>=6:seam.append(Vector3(s*(cut.y+.014),cut.x,cut.w))
	_skin(start,N,s<0.)
	_finish(CLARET,PLUSH)
	_braid(seam,X,.006)
	_studs(seam,.027,.0076)

func _studs(line:PackedVector3Array,pitch:float,r:float)->void:
	_finish(TRIM,METAL)
	var along:=pitch*.5
	for k in range(1,line.size()):
		var span:=line[k]-line[k-1]
		var len:=span.length()
		while along<len:
			ball(line[k-1]+span*(along/len),Vector3.ONE*r,6,3)
			along+=pitch
		along-=len

func _rolled_arm(s:float)->void:
	_finish(PLUM,PLUSH)
	# The rolled edge and the upholstered flank share a continuous skin.
	const ROLL:=[Vector2(.366,.207),Vector2(.336,.245),Vector2(.332,.366),
		Vector2(.333,.507),Vector2(.332,.579),Vector2(.313,.635),
		Vector2(.312,.686),Vector2(.335,.738),Vector2(.37,.777),
		Vector2(.418,.795),Vector2(.467,.796),Vector2(.509,.781),
		Vector2(.542,.743),Vector2(.55,.693),Vector2(.542,.658),
		Vector2(.521,.639),Vector2(.491,.633),Vector2(.478,.642),
		Vector2(.49,.605),Vector2(.49,.548),Vector2(.487,.407),
		Vector2(.488,.261),Vector2(.462,.217)]
	var start:=_pos.size()
	var line:=PackedVector3Array()
	for j in 15:
		var v:=j/14.
		var drop:=.038*sin(PI*v)+.009*smoothstep(.9,1.,v)
		var wrap:=smoothstep(.78,1.,v)
		for k in ROLL.size():
			var cut:Vector2=ROLL[k]
			var rim:=smoothstep(.48,.69,cut.y)
			var x:=cut.x+rim*.004*sin(j*2.+k*.135)
			var y:=cut.y-rim*drop
			var z:=-.336+.76*v+.015*rim-.02*wrap*absf(k-10.)/10.
			var p:=Vector3(s*x,y,z)
			_pile(p,.94-.41*(1.-smoothstep(.22,.34,y)))
			if j==14 and k<=16:line.append(p+Z*.002)
	_skin(start,ROLL.size(),s>0.)
	_finish(CLARET,PLUSH)
	_braid(line,Z,.006)
	_studs(line,.031,.008)
	var scroll:=PackedVector3Array()
	var p0:=Vector3(s*.405,.177,.409)
	var p1:=Vector3(s*.405,.481,.429)
	var p2:=Vector3(s*.411,.717,.464)
	for j in 7:
		scroll.append(p0.bezier_interpolate(p0+Y*.113,p1+X*s*.049-Y*.076,p1,j/7.))
	for j in 8:
		scroll.append(p1.bezier_interpolate(p1-X*s*.057+Y*.117,p2-X*s*.092,p2,j/8.))
	for j in 19:
		var a:=j*TAU*1.115/18.
		var r:=.059-.0026*j
		scroll.append(Vector3(s*(.411+r*sin(a)),.658+r*cos(a),.464))
	_finish(CARVED)
	_braid(scroll,Z,.035,16)
	for i in [-1.,1.]:
		var bead:=PackedVector3Array()
		for j in 20:
			var tangent:=(scroll[j+1]-scroll[maxi(0,j-1)]).normalized()
			bead.append(scroll[j]+i*.022*Z.cross(tangent)+Z*.031)
		_finish(INLAY)
		_braid(bead,Z,.0041)
	_finish(OAK)
	ball(scroll[-1]+Z*.031,Vector3(.017,.017,.014),10,5)
	_finish(INLAY)
	for i in scroll.size():scroll[i]+=Z*.034
	_braid(scroll,Z,.0032)

func _feet()->void:
	_finish(CARVED)
	for s:float in BOTH:
		for t:float in BOTH:
			var p:=FOOT*Vector3(s,0.,t)
			# The knee kicks forward; each toe bears on the rug or parquet.
			var start:=_pos.size()
			for k in 10:
				var v:=k/9.
				var r:=.029+.04*smoothstep(.4,.74,v)+.012*cos(v*TAU)+.006*cos(v*17.)
				var centre:=p+Vector3(.01*s,.006+v*.229,.026*t)*Vector3(sin(v*TAU),1.,-sin(v*TAU))
				for i in 12:
					var angle:=i*TAU/12.
					var flute:=r*(1.+.089*cos(4.*angle))
					_v(centre+Vector3(sin(angle),0.,cos(angle))*flute,Y,Vector2.ZERO,Vector2.ZERO)
			_skin(start,12)
			for i in [-1.,0.,1.]:
				ball(p+Vector3(i*.028,.035,t*.033),Vector3(.023,.032,.032),8,4)
			if t>0.:
				_finish(INLAY)
				for i in [-1.,0.,1.]:
					ball(p+Vector3(i*.024,.152,.074),Vector3(.009,.035,.012),7,3,Basis(Z,-i*.6))
				_finish(CARVED)
			bevel(p+Y*.215,Vector3(.126,.071,.122),Basis.IDENTITY,.009)
		bevel(Vector3(s*.406,.203,0),Vector3(.081,.058,.77))
	var apron:=PackedVector3Array()
	for j in 25:
		var u:=j/12.-1.
		apron.append(Vector3(.399*u,.143+.043*sin(PI*absf(u)),.414-.013*u*u))
	_braid(apron,Y,.026,10)
	_finish(INLAY)
	for j in apron.size():apron[j]+=Z*.024
	_braid(apron,Z,.0058)
	ball(Vector3(0,.159,.434),Vector3(.032,.049,.013),9,4)
	_finish(CARVED)
	bevel(Vector3(0,.206,.402),Vector3(.829,.061,.069))
	bevel(Vector3(0,.206,-.396),Vector3(.829,.061,.07))
	_finish(CLARET,PLUSH)
	soft_box(Vector3(0,.272,0),Vector3(.92,.118,.883),.043)
	_studs(PackedVector3Array([Vector3(-.39,.241,.441),Vector3(.39,.241,.441)]),.022,.007)

# Across the rolled arm and down under gravity. Allow deeper folds in
# the hanging part, then draw them in over the arm and onto the cushion.
func _shawl()->void:
	const PROFILE:=[Vector2(-.595,.137),Vector2(-.586,.23),Vector2(-.577,.352),
		Vector2(-.569,.488),Vector2(-.565,.602),Vector2(-.558,.69),
		Vector2(-.548,.725),Vector2(-.525,.756),Vector2(-.492,.783),
		Vector2(-.448,.8),Vector2(-.412,.799),Vector2(-.364,.783),
		Vector2(-.33,.75),Vector2(-.312,.713),Vector2(-.303,.657),
		Vector2(-.301,.599),Vector2(-.294,.565),Vector2(-.264,.544),
		Vector2(-.208,.54),Vector2(-.141,.542)]
	const N:=42
	var ends:=PackedVector3Array()
	var edges:=[PackedVector3Array(),PackedVector3Array()]
	var start:=_pos.size()
	var length:=0.
	_finish(CREAM,THROW)
	for i in PROFILE.size():
		var section:Vector2=PROFILE[i]
		if i>0:length+=section.distance_to(PROFILE[i-1])
		var tangent:Vector2=(PROFILE[mini(PROFILE.size()-1,i+1)]-PROFILE[maxi(i-1,0)]).normalized()
		var n:=Vector3(-tangent.y,tangent.x,0.)
		var free:=1.-smoothstep(.19,.72,section.y)
		for j in N+1:
			var u:=j/float(N)
			var z:=.06+.251*u+.012*sin(u*4.+i*.46)+free*(.054*u-.012)
			var phase:=u*22.+sin(u*13.3+length*4.8)*.85+length
			var ripple:=.49+.36*sin(phase)+.14*cos(1.94*phase)
			var sag:=.038*sin(PI*(z+.336)/.76)*smoothstep(.66,.786,section.y)
			var p:=Vector3(section.x,section.y-sag,z)
			p+=n*(.006+(.024+.022*free)*ripple+.005*smoothstep(.676,.756,section.y))
			if i<5:p.y+=free*(.07*u-.035+.016*cos(phase*.59))
			if j==0:edges[0].append(p)
			if j==N:edges[1].append(p)
			if i==0:ends.append(p)
			_v(p,n,Vector2(u,length/1.346),Vector2.ZERO)
	var front:=_idx.size()
	for i in PROFILE.size():
		for j in N+1:
			var a:=start+i*(N+1)+j
			var u:=_pos[a+int(j<N)]-_pos[a-int(j>0)]
			var v:=_pos[a+(N+1)*int(i<PROFILE.size()-1)]-_pos[a-(N+1)*int(i>0)]
			_nor[a]=u.cross(v).normalized()
			if j==N or i==PROFILE.size()-1:continue
			_idx.append_array([a,a+N+1,a+1,a+1,a+N+1,a+N+2])
	# Give the hanging edge a darker lining folded into its cord.
	var span:=_pos.size()-start
	_p[0]=32
	for i in range(start,start+span):
		_v(Vector3.ZERO,Y,_uv[i],Vector2.ZERO)
		_pos[-1]=_pos[i]-_nor[i]*.002
		_nor[-1]=-_nor[i]
	for i in range(front,_idx.size(),3):
		_idx.append_array([_idx[i]+span,_idx[i+2]+span,_idx[i+1]+span])
	_finish(Color("976738"),VELVET)
	for edge:PackedVector3Array in edges:_braid(edge,Z,.003)
	_braid(ends,Y,.003)
	for i in range(1,N,2):
		var knot:=ends[i]-Y*.013+Z*.002*sin(i)
		var drop:=knot-Y*(.041+.01*cos(i*3.4))-X*.004*sin(i*.7)
		rod(ends[i-1],knot,.0017,-1.,5,false)
		rod(ends[i+1],knot,.0017,-1.,5,false)
		rod(knot,drop,.0024,.004,6)

func _chair()->void:
	_solid(Vector3.ZERO,1.014,1.16,.962,.222)
	_feet()
	_seat_pad()
	_tufted_back()
	for s:float in BOTH:
		_wing(s)
		_rolled_arm(s)

func _hearth()->void:
	_solid(Z*.352,2.066,1.363,.719)
	_canvas(1.607,1.084)
	_finish(IRON,METAL)
	bevel(Vector3(0,.051,.46),Vector3(2.34,.081,.904))
	box(Vector3(0,.616,.135),Vector3(1.948,1.16,.111))
	hearth=at*Vector3(0,.501,.215)
	_finish(EBONY)
	box(Vector3(0,1.187,.314),Vector3(2.1,.313,.494))
	_finish(WALNUT)
	bevel(Vector3(0,1.372,.337),Vector3(2.28,.091,.72))
	for s:float in BOTH:
		_finish(WALNUT)
		bevel(Vector3(.75*s,.697,.336),Vector3(.491,1.199,.49))
		turned(Vector3(.792*s,.079,.598),[Vector2(.102,0),Vector2(.102,.152),Vector2(.056,.188),Vector2(.073,.784),
			Vector2(.068,.884),Vector2(.109,.929),Vector2(.122,.981)],12)
		_candle(Vector3(.994*s,1.418,.456))
		for r:float in [.461,.524]:
			_finish(BRASS if r<.47 else IRON,METAL)
			ring(Vector3(0,.562,.52),-Z,r,.034,20,5,PI,TAU)
			rod(Vector3(r*s,.091,.52),Vector3(r*s,.562,.52),.032,-1.,9)
	_finish(IRON,METAL)
	for j in 3:rod(Vector3(-.39,.178+.099*j,.541),Vector3(.39,.178+.099*j,.541),.018,-1.,8)
	for j in 6:rod(Vector3((j-2.5)*.143,.096,.52),Vector3((j-2.5)*.156,.421,.559),.018,-1.,8)
	_book(Vector3(.608,1.421,.367),.138)
	_book(Vector3(.629,1.474,.371),-.072)
	_light(Vector3(0,.57,.746),Color("ff8936"),2.46,3.15,true)

func _parlour()->void:
	_frame(Vector3(0,0,-7.966))
	_sash(2.57)
	for s:float in BOTH:
		_frame(Vector3(2.721*s,0,-7.946))
		_bookcase(1.51)
	_frame(Vector3(3.971,0,-4.206),-PI*.5)
	_hearth()
	_frame(Vector3(-3.982,0,-4.71),PI*.5)
	_cabinet(2.97,3)
	_dial(Vector3(0,2.11,.226),.514,1.37)
	for s:float in BOTH:_candle(Vector3(s*.76,1.0265,.212))
	_light(Vector3(0,1.708,.708),Color("ffcd86"),1.43,3.91)
	_frame(Vector3(.085,0,-4.362))
	_finish(Color.WHITE,RUG)
	panel(Y*.019,Vector2(4.52,4.14),Basis(X,-PI*.5),0)
	_frame(Vector3(.933,0,-6.253),.553)
	_chair()
	_shawl()
	_frame(Vector3(2.013,0,-2.534),2.961)
	_chair()
	_frame(Vector3(2.039,0,-5.963))
	_solid(Vector3.ZERO,.742,.712,.742,1.)
	_finish(WALNUT)
	turned(Vector3.ZERO,[Vector2(.32,.019),Vector2(.327,.061),Vector2(.102,.119),Vector2(.056,.23),
		Vector2(.081,.317),Vector2(.068,.453),Vector2(.04,.519),Vector2(.123,.632)],17)
	rod(Y*.615,Y*.686,.392,.396,64)
	_finish(RUBBED)
	ring(Y*.625,Y,.393,.009,64,8)
	ring(Y*.677,Y,.393,.007,64,8)
	_finish(BRASS,METAL)
	ring(Y*.668,Y,.396,.002,64,6)
	_book(Vector3(-.132,.688,.023),.213)
	_book(Vector3(-.116,.741,.028),-.182)
	_candle(Vector3(.174,.686,-.058))
	_frame(Vector3(-1.849,0,-4.645),1.412)
	_chair()

func _bottle(p:Vector3,h:float,ink:Color)->void:
	_finish(ink,ENAMEL)
	turned(p,[Vector2(.036,0),Vector2(.047,.012),Vector2(.047,h*.655),Vector2(.016,h*.761),Vector2(.016,h*.912),
		Vector2(.022,h*.913),Vector2(.022,h*.947)],8)
	_finish(OAK)
	rod(p+Y*(h*.913),p+Y*h,.019,.021,7)
	_finish(CREAM,ENAMEL)
	rod(p+Y*h*.178,p+Y*h*.447,.048,-1.,8,false)

func _armillary(p:Vector3,r:float)->void:
	_finish(BRASS,METAL)
	turned(p,[Vector2(.136,0),Vector2(.137,.024),Vector2(.043,.049),Vector2(.025,.088),Vector2(.031,.124)],11)
	var c:=p+Y*(r+.123)
	for n:Vector3 in [Z,Y,(Y+X).normalized(),(Y+Z*.47).normalized()]:
		ring(c,n,r,.008,18,5)
	rod(c-X*r,c+X*r,.009)
	_finish(GOLD,METAL)
	ball(c,Vector3.ONE*r*.31,10,5)

func _display(w:float,id:int)->void:
	_cabinet(w,3)
	_finish(EBONY)
	box(Vector3(0,2.011,.101),Vector3(w,2.16,.109))
	_finish(WALNUT)
	bevel(Vector3(0,3.202,.305),Vector3(w+.069,.164,.623))
	for s:float in BOTH:
		box(Vector3((w-.07)*s*.5,2.01,.276),Vector3(.078,2.3,.434))
		rod(Vector3((w-.07)*s*.5,.993,.493),Vector3((w-.07)*s*.5,3.186,.493),.04)
	for j in 4:
		var y:=1.036+j*.524
		var p:=Vector3(0,y,.31)
		_finish(OAK)
		box(p-Y*.024,Vector3(w-.078,.049,.417))
		_finish(BRASS,METAL)
		box(p+Z*.212-Y*.018,Vector3(w-.076,.011,.014))
		var mode:=(j+id+int(j==1 and id%2==0))%4
		if mode==0:
			for k in 8:
				var tone:Color=[Color("77582b"),INK,Color("78432b"),Color("384947")][(k+id)%4]
				_bottle(p+X*((k-3.5)*.155),.316+.092*sin(k*713.+id),tone)
		elif mode==2 and id%2:
			for k in 4:
				_book(p-X*.38+Y*(k*.055),.209*sin(k*6.32+id))
			_armillary(p+X*.108,.14)
			_bottle(p+X*.492,.332,WINE)
		elif mode==1 or mode==3:
			var s:=1. if mode==1 else -1.
			_finish(WALNUT)
			bevel(p+X*.26*s+Y*.187,Vector3(.445,.377,.201))
			bevel(p+X*.26*s+Y*.028,Vector3(.49,.053,.256))
			_dial(p+X*.26*s+Y*.21+Z*.11,.167,.376*(id+j))
			if mode==1:
				_armillary(p-X*.241*s,.157)
			else:
				for t in 3:_bottle(p-X*.241*s+X*(t-1)*.133,.355-.043*t,INK)
		else:
			_finish(BRASS,METAL)
			var c:=p+Y*.245
			for k in 3:
				rod(p+X.rotated(Y,TAU*k/3.)*.191,c,.013)
			rod(c-X*.431-Y*.103,c+X*.198+Y*.047,.051,.067,11)
			rod(c+X*.193+Y*.046,c+X*.46+Y*.109,.081,.084,11)
			_finish(IRON,METAL)
			rod(c+X*.45+Y*.106,c+X*.488+Y*.116,.089,-1.,10)

func _balance(p:Vector3)->void:
	_finish(EBONY)
	bevel(p+Y*.059,Vector3(.53,.115,.285))
	_finish(GOLD,METAL)
	turned(p,[Vector2(.101,.117),Vector2(.101,.141),Vector2(.049,.166),Vector2(.022,.254),
		Vector2(.016,.644),Vector2(.032,.678),Vector2(.022,.74)],12)
	ring(p+Y*.78,Z,.052,.008,13,5)
	rod(p-X*.464+Y*.685,p+X*.464+Y*.685,.014,-1.,8)
	for s:float in BOTH:
		var q:=p+X*.402*s
		turned(q,[Vector2(.024,.247),Vector2(.075,.254),Vector2(.136,.285),Vector2(.149,.313),
			Vector2(.141,.315),Vector2(.117,.296),Vector2(.049,.263),Vector2(0,.261)],16)
		for j in 3:rod(q+Y*.309+X.rotated(Y,TAU*j/3.)*.145,q+Y*.684,.003,-1.,5)

func _shop()->void:
	_frame(Vector3(-3.986,0,-4.481),PI*.5)
	_sash(3.57)
	_frame(Vector3(-3.82,0,-4.563),PI*.5)
	_cabinet(3.96,2)
	_armillary(Vector3(-.965,1.026,.293),.227)
	_armillary(Vector3(1.143,1.026,.238),.172)
	_book(Vector3(.542,1.026,.263),.14)
	for i in 4:
		_frame(Vector3(3.948,0,-6.847+i*1.68),-PI*.5)
		_display(1.667,i)
	for i in 4:
		_frame(Vector3(-2.489+i*1.644,0,-7.968))
		_display(1.627,3-i)
	_frame(Vector3(1.583,0,-4.238),-PI*.5)
	_cabinet(3.787,1,true)
	_balance(Vector3(-.215,1.028,.419))
	_book(Vector3(.826,1.028,.406),.179)
	_book(Vector3(.819,1.082,.413),-.192)
	_armillary(Vector3(-1.18,1.029,.314),.193)
	_finish(WINE,VELVET)
	soft_box(Vector3(.372,1.052,.422),Vector3(.371,.046,.331),.02)
	_finish(GOLD,METAL)
	for j in 4:
		var w:=Vector3(.254+.076*j,1.075,.421)
		var h:=.094-.014*j
		rod(w,w+Y*h,.032,.026,10)
		rod(w+Y*h,w+Y*(h+.016),.012,.018,9)
	_finish(WALNUT)
	bevel(Vector3(1.443,1.241,.286),Vector3(.453,.423,.193))
	_dial(Vector3(1.443,1.239,.4),.195,-.382)
	_light(Vector3(0,1.931,.396),Color("ffd4a6"),1.76,3.59)
	_frame(Vector3(.06,0,-6.571))
	_pendant()
	_light(Y*2.37,Color("ffc48c"),2.34,4.73)
	_frame(Vector3(-1.218,0,-7.311))
	_solid(Z*.364,.568,1.661,.789)
	for s:float in BOTH:
		_finish(WALNUT)
		bevel(Vector3(.244*s,1.291,.431),Vector3(.052,2.719,.082),Basis(X,-.298),.009)
		_finish(BRASS,METAL)
		bevel(Vector3(.244*s,.101,.79),Vector3(.071,.187,.092),Basis(X,-.298),.008)
	for i in 8:
		var p:=Vector3(0,.257+.308*i,.749-.0946*i)
		_finish(OAK)
		bevel(p,Vector3(.503,.038,.089),Basis.IDENTITY,.009)
		_finish(GOLD,METAL)
		for s:float in BOTH:rod(p+X*s*.239+Z*.013,p+X*s*.239+Z*.062,.012,-1.,6)
	_frame(Vector3(2.49,0,-3.772))
	_solid(Vector3.ZERO,.598,.721,.598,1.)
	_finish(WALNUT)
	for i in 4:
		var offset:=X.rotated(Y,i*PI*.5)
		rod(offset*.276+Y*.008,offset*.154+Y*.636,.033,.049,9)
	rod(Y*.598,Y*.673,.266,-1.,17)
	_finish(GOLD,METAL)
	ring(Y*.223,Y,.245,.019,21,5)
	_finish(WINE,VELVET)
	ball(Y*.681,Vector3(.281,.071,.281),16,7)
