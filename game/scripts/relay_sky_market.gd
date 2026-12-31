extends RefCounted
## Night exchange on the two shop roofs. The frame is at the bridge
## deck, +Z towards the lift. No supports in the pedestrian concourse.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SLATE:=Color("213343")
const VERDE:=Color("21605f")
const POST:=Color("962d1d")
const GOLD:=Color("ba773d")
const BEAM:=Color("512425")
const PAPER:=Color("ffcc84")
const VERMILION:=Color("ff4820")
const JADE:=Color("64ddca")
var f:F
var lamps:=[]
var wares:=[[],[],[],[]]
var frame:Transform3D
var architecture

func build(host:Node3D,arch,origin:Transform3D,finish:Material,loading = null):
	f=F.new(loading,"sky_exchange_optics")
	frame=origin
	architecture=arch
	arch.frame=frame
	_span()
	# Two enclosed dining floors above a common counter, separated from
	# the smaller pavilion by an open stretch of balcony.
	_hall(8.,0.,17.8,4.71,0)
	_roof(8.,4.76,11.9,3.75,2.58)
	_hall(8.,7.24,10.6,3.64,1)
	_roof(8.,10.87,8.22,3.64,3.04)
	_hall(-14.,0.,12.64,4.25,1)
	_roof(-14.,4.28,8.77,3.39,2.45)
	for s:float in [-1.,1.]:
		_hall(30.*s,0.,7.92,4.55,2)
		_roof(30.*s,4.59,5.86,3.18,1.87)
	# Tiered bracket sets below the upper floor.
	for x:float in [3.25,5.65,8.,10.35,12.75]:
		f.paint(POST,.45,.26)
		f.box(Vector3(x,6.23,1.78),Vector3(.42,2.18,.48))
		f.paint(GOLD,.31,.65)
		f.box(Vector3(x,6.84,1.78),Vector3(1.31,.28,.72))
	f.paint(BEAM,.42,.18)
	f.box(Vector3(8.,7.11,0),Vector3(11.5,.49,4.22))
	arch.block(Vector3(8.,6.1,0),Vector3(10.6,2.35,3.6))
	arch.frame=Transform3D.IDENTITY
	# Keep illumination local to the bridge batch. The three lower halls
	# and the gallery above them each have a different pool on the timber.
	var strips:=[]
	for hall in [[-14.,0.,12.64],[8.,0.,17.8],[8.,7.24,10.6],[-30.,0.,7.92],[30.,0.,7.92]]:
		var centre:=Vector3(hall[0],hall[1]+1.48,1.04)
		var span:Vector3=X*hall[2]*.477
		strips.append([centre-span,centre+span,.126,2.31,PAPER,1.96])
	strips.append([Vector3(-34.,-.73,2.58),Vector3(34.,-.73,2.58),.049,1.06,PAPER,1.84])
	var shell:=f.place(host,"SkyExchange",Mats.tubes(finish.duplicate(),strips),248.,false,loading)
	shell.transform=frame
	shell.lod_bias=.62
	var lantern:=F.new()
	_pendant(lantern)
	var paper:=Mats.sm("relay_exchange_lantern",{"fibre":preload("res://assets/surfaces/rough_linen_diff_1k.jpg")})
	F.many(host,"ExchangePendents",lantern.mesh(),paper,lamps,[],175.,false,.19,230.)
	# Scatter the same four silhouettes at their real counter height.
	# Independent range keeps the small wares out of the skyline batch.
	for k in wares.size():
		F.many(host,"ExchangeWare%d"%k,_vessel(k),finish,wares[k],[],116.,false,0.,144.)

func _span():
	f.paint(SLATE,.42,.52)
	f.box(Vector3(0,-.50,0),Vector3(68.5,.96,5.13))
	architecture.block(Vector3(0,-.50,0),Vector3(68.5,.96,5.13))
	for s:float in [-1.,1.]:
		# The end towers are behind the existing rooftop advertising.
		var x:=s*31.5
		f.paint(BEAM,.47,.29)
		f.box(Vector3(x,-6.65,-.39),Vector3(6.72,11.85,3.39))
		architecture.block(Vector3(x,-6.65,-.39),Vector3(6.72,11.85,3.39))
		for side:float in [-1.,1.]:
			var p:=Vector3(x+side*3.1,-6.65,1.39)
			f.paint(POST,.39,.26)
			f.box(p,Vector3(.62,11.85,.77))
			f.paint(VERMILION,.4,0.,2.07)
			f.box(p+Z*.405,Vector3(.132,10.88,.04))
		for j in 3:
			var p:=Vector3(x,-10.51+j*3.71,1.4)
			f.paint(PAPER,.52,0.,.82)
			f.box(p,Vector3(5.31,2.22,.085))
			f.paint(SLATE,.42,.52)
			f.box(p-Y*1.37,Vector3(7.76,.35,1.12))
			for k in 7:f.box(p+X*(k-3)*.66+Z*.086,Vector3(.089,2.52,.094))
		var z:=s*2.39
		f.paint(GOLD,.33,.64)
		f.box(Vector3(0,-.21,z),Vector3(68.6,.25,.53))
		for j in 23:
			var lamp:=Vector3((j-11)*2.975,-.78,s*2.586)
			f.paint(SLATE,.42,.53)
			f.box(lamp,Vector3(2.945,.139,.091))
			f.paint(PAPER,.41,0.,1.64)
			f.box(lamp+Z*s*.049,Vector3(2.837,.061,.018))
		# Paired load arches, with open triangular spandrels. Their
		# underside rises out of the view of the express train.
		var a:=Vector3(-28.31,-6.97,z)
		for i in range(1,25):
			var u:=i/12.-1.
			var b:=Vector3(u*28.31,-1.34-5.63*u*u,z)
			f.paint(POST,.42,.42)
			f.rod(a,b,.358,-1.,8,false)
			f.paint(GOLD,.36,.61)
			f.rod(b,Vector3(b.x,-.62,z),.134,-1.,6,false)
			if absf(u)>.38:f.rod(a,Vector3(b.x,-.76,z),.079,-1.,5,false)
			f.paint(JADE,.36,0.,1.68)
			f.rod(a-Y*.331,b-Y*.331,.062,-1.,6,false)
			a=b
		f.paint(POST,.41,.34)
		for h in [.23,1.12]:f.box(Vector3(0,h,z),Vector3(68.5,.136,.164))
		for i in 49:
			var x0:float=(i-24)*1.41
			f.box(Vector3(x0,.576,z),Vector3(.134,1.26,.141))
			if i%2==0:
				f.paint(GOLD,.35,.62)
				f.box(Vector3(x0,1.24,z),Vector3(.226,.107,.221))
				f.paint(POST,.41,.34)
	f.paint(SLATE,.44,.46)
	for i in 23:f.box(Vector3((i-11)*3.,-.961,0),Vector3(.31,.32,5.64))
	# Scalloped pendant cables over the two open-air approaches.
	for gap in [[-26.,-20.4],[-7.62,-.92],[16.93,26.]]:
		var a:=Vector3(gap[0],3.81,2.11)
		for i in range(1,9):
			var u:=i*.125
			var b:=Vector3(lerpf(gap[0],gap[1],u),3.81-.78*sin(PI*u),2.11)
			f.paint(SLATE,.51,.37)
			f.rod(a,b,.031,-1.,5,false)
			if i%2:_hang(b,.76)
			a=b

func _hall(x:float,base:float,width:float,height:float,style:int):
	var mid:=Vector3(x,base,0)
	var count:=roundi(width/2.12)
	var step_x:=width/count
	# The luminous paper screens are set behind a real service counter.
	# Leave a clear strip of balcony in front, with a second open rail.
	f.paint(BEAM,.42,.21)
	f.box(mid+Y*height*.5-Z*.46,Vector3(width,height,2.49))
	architecture.block(mid+Y*height*.5-Z*.46,Vector3(width,height,2.49))
	for i in count:
		var p:=mid+X*((i+.5)*step_x-width*.5)
		var dim:bool=(i+style*2)%5==2
		var tint:Color=[PAPER,Color("ffa353"),Color("ffddad"),Color("f99459")][(i+style)%4]
		f.paint(tint,.63,0.,.26 if dim else (.93+.19*(i%3)))
		for s:float in [-1.,1.]:
			f.box(p+Y*(height*.51)+Z*(.812 if s>0. else -1.73),Vector3(step_x-.106,height-.64,.057))
		f.paint(BEAM,.42,.26)
		for j in [-1.,0.,1.]:
			f.box(p+Vector3(j*step_x*.241,height*.52,.88),Vector3(.058,height-.53,.092))
		for h in [.33,.73,.84]:
			f.box(p+Vector3(0,height*h,.881),Vector3(step_x,.084,.109))
		f.paint(BEAM,.53,.09,0.,F.TIMBER)
		f.bevel(p+Vector3(0,.52,1.14),Vector3(step_x,1.04,.63))
		for s:float in [-1.,1.]:
			var drawer:=p+Vector3(step_x*.236*s,.558,1.472)
			f.paint(SLATE,.37,.37)
			f.bevel(drawer,Vector3(step_x*.46,.763,.048))
			f.paint(GOLD,.34,.63)
			f.rod(drawer+Y*.196,drawer+Y*.196+Z*.051,.061,.045,12)
			f.ring(drawer+Y*.129+Z*.06,Z,.074,.009,14,5)
		f.paint(GOLD,.32,.57)
		f.bevel(p+Vector3(0,1.09,1.17),Vector3(step_x,.11,.73))
		f.paint(BEAM,.52,.05,0.,F.TIMBER)
		f.box(p+Vector3(0,1.097,1.537),Vector3(step_x-.013,.038,.009))
		for j in 4:
			var q:=p+Vector3((j-1.5)*step_x*.205,1.145,1.222+.034*sin(i+j*3.))
			var variant:=posmod(style+3*i+(3-j if i%2 else j),4)
			var angle:=.327*sin(j*8.3+i*2.97+x)
			var scale_factor:=.96+.097*cos(j*1.77+i*5.16+x)
			var pose:=Basis(Y,angle).scaled(Vector3.ONE*scale_factor)
			wares[variant].append(frame*Transform3D(pose,q))
		# Split shop curtains, cut short above each bay.
		f.paint(BEAM,.48,.09,0.,F.TIMBER)
		f.rod(p+Vector3(-step_x*.5,height-.291,1.52),p+Vector3(step_x*.5,height-.291,1.52),.036,-1.,9)
		for j in 3:
			var q:=p+Vector3((j-1)*step_x*.309,height-.78,1.52)
			_curtain(q,step_x*.29,style,i*3+j)
	for i in count+1:
		var p:=mid+Vector3(i*step_x-width*.5,0,1.675)
		f.paint(POST,.42,.27)
		f.rod(p,p+Y*height,.159,.134,8)
		f.paint(GOLD,.36,.62)
		f.box(p+Y*(height-.39),Vector3(.83,.231,1.06))
		f.box(p+Y*(height-.17),Vector3(1.27,.219,2.13))
		if i%2==0:_hang(p+Y*(height-.09)+Z*1.083,1.13)
	for s:float in [-1.,1.]:
		var p:=mid+Vector3(width*.5*s,height*.5,-.43)
		f.paint(PAPER,.37,.0,.72)
		f.box(p,Vector3(.12,height-.72,2.14))
		f.paint(POST,.37,.22)
		for j in [-1.,0.,1.]:f.box(p+Z*j*.64,Vector3(.18,height,.096))

func _hang(p:Vector3,scale_:float):
	lamps.append(frame*Transform3D(Basis.from_scale(Vector3.ONE*scale_),p))

func _curtain(p:Vector3,w:float,style:int,index:int):
	if f.is_cached():return
	# Two-sided fabric, a doubled hem and a medallion sewn onto the fold.
	var cloth:Color=[POST,VERDE,Color("553454")][style]
	var phase:=index*2.39996
	var fall:=.46+.027*cos(phase)
	const STRIDE:=15
	for side:float in [-1.,1.]:
		var start:=f._pos.size()
		for row in 4:
			var v:float=[0.,.031,.057,1.][row]
			f.paint(PAPER if row==1 else cloth,.73,0.,.13)
			for i in STRIDE:
				var u:=float(i)/(STRIDE-1)-.5
				var angle:=u*TAU*2.+phase
				var shift:=.023-v*.014
				var y:=lerpf(-fall,.485,v)+.027*u*u+.004*cos(angle)
				var n:=Vector3(-cos(angle)*TAU*2.*shift/w,0,1).normalized()
				var point:=p+Vector3(u*w,y,shift*sin(angle)+.003*side)
				f._v(point,n*side,Vector2(u*w,y),Vector2(w*.5,.507))
				if row>0 and i>0:
					var a:=start+(row-1)*STRIDE+i-1
					var b:=a+STRIDE
					f._idx.append_array(PackedInt32Array([a,b,a+1,a+1,b,b+1] if side>0. else [a,a+1,b,a+1,b+1,b]))
	f.paint(GOLD,.43,.57)
	for dx:float in [-.34,.34]:
		f.ring(p+Vector3(dx*w,.484,0),X,.042,.008,12,5)
	f.paint(BEAM,.53,.15)
	f.rod(p,p+Z*.026,.126,-1.,20)
	f.paint(PAPER,.55,.06,.64)
	f.ring(p+Z*.029,Z,.123,.008,20,5)
	for i in 3+style:
		var turn:=Basis(Z,TAU*i/(3.+style))
		f.ball(p+turn.y*.053+Z*.029,Vector3(.017,.044,.005),6,4,turn)

static func _vessel(k:int)->Mesh:
	var g:=F.new()
	var body:Color=[VERDE,POST,Color("bf7333"),SLATE][k]
	# A porcelain flask, a round storage jar, lacquer tea tin and long bottle.
	var profiles:=[
		[Vector2(.082,.021),Vector2(.109,.037),Vector2(.128,.115),Vector2(.118,.261),
			Vector2(.094,.328),Vector2(.055,.364),Vector2(.048,.411),Vector2(.059,.447)],
		[Vector2(.091,.021),Vector2(.128,.071),Vector2(.146,.119),Vector2(.143,.233),
			Vector2(.126,.281),Vector2(.107,.297),Vector2(.108,.32)],
		[Vector2(.103,.021),Vector2(.121,.033),Vector2(.123,.061),Vector2(.123,.315),
			Vector2(.118,.33),Vector2(.112,.352)],
		[Vector2(.089,.021),Vector2(.102,.036),Vector2(.107,.101),Vector2(.105,.323),
			Vector2(.097,.373),Vector2(.048,.419),Vector2(.043,.463),Vector2(.043,.548)]]
	var profile:Array=profiles[k]
	var lip:Vector2=profile.back()
	g.paint(GOLD,.35,.6)
	g.rod(Vector3.ZERO,Y*.021,profile[0].x,-1.,20)
	g.paint(body,.27,.09)
	g.turned(Vector3.ZERO,profile,24)
	g.paint(GOLD,.31,.65)
	g.ring(Y*lip.y,Y,lip.x,.007,24,5)
	g.rod(Y*lip.y,Y*(lip.y+.023),lip.x+.007,lip.x,24)
	g.paint(BEAM,.47,.01,0.,F.TIMBER)
	g.rod(Y*(lip.y+.023),Y*(lip.y+.066),lip.x*.59,lip.x*.49,18)
	# The paper follows the taper between the two waist profile stations.
	var low:Vector2=profile[2]
	var high:Vector2=profile[3]
	preload("res://scripts/prop_print.gd").wrap(g,[7,12,34,5][k],Y*low.y,low.x+.002,high.y-low.y,1.61,high.x+.002,13)
	g.paint(GOLD,.36,.58)
	for mark:Vector2 in [low,high]:g.ring(Y*mark.y,Y,mark.x+.001,.003,24,4)
	return g.mesh()

static func _pendant(l:F):
	l.paint(SLATE,.44,.37)
	l.rod(Vector3.ZERO,-Y*.29,.031,-1.,5)
	var p:=-Y*.813
	l.paint(VERMILION,.44,.0,2.5)
	l.turned(p,[Vector2(.187,-.532),Vector2(.295,-.454),Vector2(.334,-.397),
		Vector2(.367,-.186),Vector2(.377,.0),Vector2(.367,.186),Vector2(.334,.397),
		Vector2(.295,.454),Vector2(.187,.532)],24)
	l.paint(BEAM,.48,.12)
	for i in range(-4,5):
		l.ring(p+Y*(i*.096),Y,.377-.041*pow(float(i)*.25,2.),.006,24,4)
	for s:float in [-1.,1.]:
		l.paint(GOLD,.38,.41)
		l.rod(p+Y*.49*s,p+Y*.573*s,.248,.192,20)
		l.paint(PAPER,.51,.0,1.93)
		l.ring(p+Y*.318*s,Y,.348,.013,24,5)
	l.paint(POST,.56,.0,.36)
	for i in 9:
		var n:=Basis(Y,TAU*i/9.)
		l.rod(p-Y*.57+n.z*.03,p-Y*(.901+.029*sin(i*3.71))+n.z*.073,.013,.021,6)

# A hipped roof with a concave tile profile. The ridge is shorter than
# the eave, and only the outer ends of the eave turn up.
static func _tile(u:float,v:float,w:float,d:float,rise:float)->Vector3:
	var k:=absf(v)
	var flare:=u*u*u*u*k*k
	return Vector3(w*u*(.62+.38*k),rise*(pow(1.-k,1.94)+.514*flare),v*d)

func _roof(x:float,y:float,w:float,d:float,rise:float):
	var centre:=Vector3(x,y,0)
	var cols:=ceili(w*2.44)
	# Close the underside with a timber soffit. Both roof faces are
	# built from the same points, with separate normals and winding.
	f.paint(BEAM,.42,.26)
	f.box(centre,Vector3(w*1.57,.34,d*1.42))
	var ridge:=centre+Y*rise
	f.paint(VERDE,.36,.47)
	f.rod(ridge-X*(w*.62+.32),ridge+X*(w*.62+.32),.222,-1.,10)
	for s:float in [-1.,1.]:
		var end:=ridge+X*s*w*.62
		f.paint(GOLD,.29,.64)
		f.rod(end,end+Vector3(s*.82,.84,0),.241,.061,8)
		f.ball(end+Vector3(s*.82,.86,0),Vector3.ONE*.129,8,4)
		for j in cols:
			var u:=j*2./cols-1.
			var u1:float=u+2./cols
			for k in 5:
				var v:=k*.2*s
				var v1:=v+.2*s
				var a:=centre+_tile(u,v,w,d,rise)
				var b:=centre+_tile(u1,v,w,d,rise)
				var c:=centre+_tile(u1,v1,w,d,rise)
				var e:=centre+_tile(u,v1,w,d,rise)
				_surface(a,b,c,e,VERDE if j%3==1 else SLATE)
				f.paint(VERDE,.34,.46)
				f.rod(a,e,.067,-1.,5,false)
				if j==cols-1:
					f.rod(b,c,.113,-1.,6,false)
					_surface(b,c,Vector3(c.x,y-.025,c.z),Vector3(b.x,y-.025,b.z),BEAM)
				if j==0:_surface(a,e,Vector3(e.x,y-.025,e.z),Vector3(a.x,y-.025,a.z),BEAM)
				if k!=4:continue
				f.paint(GOLD,.35,.58)
				f.rod(e,c,.181,-1.,8,false)
				f.paint(PAPER,.37,.0,2.43)
				f.rod(e-Y*.177,c-Y*.177,.064,-1.,6,false)
				f.paint(POST,.42,.36)
				f.rod(e-Y*.255,e-Z*s*1.43-Y*.315,.096,-1.,6)
				if j==0 or j==cols-1:
					var p:=e if j==0 else c
					f.paint(GOLD,.32,.62)
					f.rod(p,p+Vector3(signf(p.x-x)*.87,.87,.09*s),.18,.031,8)
					_hang(p-Y*.124,1.42)

func _surface(a:Vector3,b:Vector3,c:Vector3,d:Vector3,colour:Color):
	if f.is_cached():return
	var normal:=(b-a).cross(d-a).normalized()
	var width:=a.distance_to(b)
	var height:=a.distance_to(d)
	var none:=Vector2(1000.,1000.)
	for sign_:float in [-1.,1.]:
		var i:=f._pos.size()
		var n:=normal*sign_
		f.paint(BEAM if n.y<-.05 else colour,.43,.39)
		f._v(a,n,Vector2.ZERO,none)
		f._v(b,n,Vector2(width,0),none)
		f._v(c,n,Vector2(width,height),none)
		f._v(d,n,Vector2(0,height),none)
		if sign_>0.:f._idx.append_array(PackedInt32Array([i,i+2,i+1,i,i+3,i+2]))
		else:f._idx.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))
