extends RefCounted
## All geometry uses metres in a deck facet. The surface and its contact shapes
## are authored here together, including the landings between flights.
const F=preload("res://scripts/relay_forge.gd")
const Fittings=preload("res://scripts/relay_platform_kit.gd")
const Cargo=preload("res://scripts/cargo_list.gd")
const W=preload("res://scripts/relay_works.gd")
const Crowd=preload("res://scripts/relay_crowd.gd")
const D=preload("res://scripts/relay_district.gd")
const G=preload("res://scripts/relay_garden.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const H:=5.1
const INK:=Color("101c2c")
const STEEL:=Color("496273")
const SILVER:=Color("b6c6d0")
const JADE:=Color("40f4ce")
const SKY:=Color("49d5ff")
const ROSE:=Color("ff5485")
const BRASS:=Color("bb7343")
const PEACH:=Color("ffb764")
const WOOD:=Color("8e4831")
const IVORY:=Color("f7edd4")
const MOSS:=Color("15483d")
var host:Node3D
var body:StaticBody3D
var f:F
var lamps:Array
var tint:Color
var world
var loader
var rng:=RandomNumberGenerator.new()

func build(parent, loading):
	world=parent
	loader=loading
	rng.seed=43190
	for venue in [_balcony, _market, _exchange.bind(false), _exchange.bind(true),
			_park, _orchard.bind(-1.), _orchard.bind(1.)]:
		if loading: await loading.step()
		venue.call()

func _start(parent:Node3D,title:String,tr:Transform3D,c:Color):
	host=Node3D.new()
	world.shore.stage_branch(host)
	host.name=title
	parent.add_child(host)
	host.transform=tr
	body=Kit.collision_body(host)
	f=F.new(loader,"walk_"+title)
	lamps=[]
	tint=c

func _finish(far:=225.):
	f.place(host,"Structure",W.lit(lamps,{"wear":.22}),far)

func _light(at:Vector3,c:Color,r:float,power:=2.):
	if lamps.size()<8:lamps.append([at,r,c,power])
	var l:=Kit.omni(host,at,c,power*.85,r)
	l.light_cull_mask=RingCity.MASK
	l.light_specular=.25
	l.light_volumetric_fog_energy=.18
	l.distance_fade_enabled=true
	l.distance_fade_begin=44.
	l.distance_fade_length=15.

func _label(t:String,at:Vector3,h:float,c:Color,yaw:=180.,far:=90.,finish:="paint",width:=INF)->Label3D:
	var font:Font=Kit.Type.ROMAN if finish=="brass" else Kit.Type.DIN
	var l:=Kit.label(host,t,at,88,c,1.05,Vector3(0,yaw,0),font,finish)
	l.pixel_size=minf(h/88.,width/maxf(1.,font.get_string_size(t,HORIZONTAL_ALIGNMENT_LEFT,-1.,88).x))
	l.visibility_range_end=far
	l.visibility_range_end_margin=far*.15
	return l

# Sign case, inset panel, edge lighting and four slotted retainers share
# the existing static mesh. The datum is the outside of the panel.
func _case(face:Vector3,w:float,h:float,turn:Basis,frame:=STEEL):
	var old:=f.at
	f.at=old*Transform3D(turn,face)
	var r:=minf(h*.038,.039)
	f.paint(frame,.37,.48)
	f.bevel(-Z*r*2.91,Vector3(w,h,r*5.46),Basis.IDENTITY,r)
	f.paint(INK,.42,.29)
	f.bevel(-Z*r*.47,Vector3(w-2.*r,h-2.*r,r*.94),Basis.IDENTITY,r*.17)
	for s:float in [-1.,1.]:
		f.paint(tint,.33,.18,.53)
		f.box(Vector3(0,s*(h*.5-r*1.82),0),Vector3(w-9.*r,r*.272,.002))
		for end:float in [-1.,1.]:
			var pin:=Vector3(end*(w*.5-2.47*r),s*(h*.5-2.54*r),0)
			f.paint(BRASS,.33,.72)
			f.rod(pin,pin+Z*r*.37,r*.76,-1.,7)
			f.paint(INK,.44,.39)
			f.box(pin+Z*r*.37,Vector3(r,r*.18,.001),Basis(Z,.49*s*end))
	f.at=old

func _solid(at:Vector3,size:Vector3,c:Color,turn:=Basis.IDENTITY):
	f.paint(c,.36,.35)
	f.box(at,size,turn)
	Kit.box_part(body,at,size,turn)

func _column(at:Vector3,h:float,r:float,c:Color):
	f.paint(c,.36,.46)
	f.rod(at,at+Y*h,r,r,12)
	Kit.cylinder_part(body,at+Y*h*.5,r,h)
	for y in [.1,h-.26]:
		f.paint(BRASS,.3,.59)
		f.rod(at+Y*(y-.1),at+Y*(y+.1),r+.055)
		f.paint(tint,.28,.21,1.47)
		f.ring(at+Y*(y+.13),Y,r+.015,.025,14,5)

func _deck(at:Vector3,w:float,d:float,outdoor:=false):
	_solid(at-Y*.215,Vector3(w,.43,d),WOOD if outdoor else STEEL)
	var n:=ceili(w/(.34 if outdoor else 1.86))
	if outdoor:f.paint(Color("aa7854"),.55,.0,0.,F.TIMBER)
	else:f.paint(Color("70808b"),.53,.25)
	for i in n:
		f.box(at+X*w*((i+.5)/n-.5),Vector3(w/n-.021,.022,d-.024))
	for s:float in [-1.,1.]:
		f.paint(INK,.28,.5)
		f.box(at+Z*(d*.5-.09)*s-Y*.24,Vector3(w,.49,.23))
		f.paint(tint,.24,.33,1.36)
		f.box(at+Z*(d*.5+.029)*s-Y*.14,Vector3(w,.074,.031))

func _guard(a:Vector3,b:Vector3):
	var along:=(b-a).normalized()
	var across:=along.cross(Y).normalized()
	f.paint(SILVER,.36,.59)
	W.railing(f,a,b,1.18,1.86)
	Fittings.shoes(f,a,b,1.18,1.86)
	f.paint(tint,.24,.28,1.0)
	f.rod(a+Y*1.16,b+Y*1.16,.052)
	f.paint(INK,.35,.47)
	f.rod(a+Y*.16,b+Y*.16,.077)
	Kit.box_part(body,(a+b)*.5+Y*.6,Vector3(a.distance_to(b),1.24,.13),Basis(along,across.cross(along),across))

func _stairs(low:Vector3,high:Vector3):
	var dir:=(high-low).slide(Y).normalized()
	var cross_:=dir.cross(Y)
	var frame:=Basis(dir,Y,cross_)
	var slope:=(high-low).normalized()
	var up:=cross_.cross(slope)
	var length:=low.distance_to(high)
	var mid:=(low+high)*.5
	var tilt:=Basis(slope,up,cross_)
	var rise:=(high-low)/30.
	f.paint(INK,.33,.57)
	f.box(mid-up*.19,Vector3(length,.37,3.46),tilt)
	# Single smooth top surface. Do not leave a capsule-sized wedge under the first steps.
	Kit.box_part(body,mid-up*.21,Vector3(length+.09,.42,3.46),tilt)
	# Stepped infill follows the underside, always below the ramp. A full
	# height block at the toe would present a vertical face on the way up.
	for j in range(2,11):
		var h:=j*.5*rise.y/rise.dot(dir)-.38
		_solid(low+dir*(j*.5+.25)+Y*h*.5,Vector3(.50,h,3.27),INK,frame)
	for i in 30:
		var q:=low+rise*(i+.5)
		f.paint(STEEL,.4,.35)
		f.box(q-Y*.07,Vector3(rise.dot(dir),.19,3.38),frame)
		f.paint(tint,.3,.22,1.13 if i%3==0 else .42)
		f.box(q-dir*.138+Y*.032,Vector3(.046,.017,3.16),frame)
		f.paint(INK,.73,.05)
		for j in 3:
			f.panel(q+dir*(j-.73)*.074+Y*.029,Vector2(.023,3.023),frame*Basis(X,-PI*.5))
		f.paint(SILVER,.4,.71)
		for sign_z:float in [-1.,1.]:
			f.box(q+cross_*1.612*sign_z+Y*.027,Vector3(.281,.013,.05),frame)
	for s:float in [-1.,1.]:
		var off:=cross_*s*1.68
		_guard(low+off,high+off)
		f.paint(BRASS,.31,.55)
		f.rod(low+off,high+off,.084)
		f.paint(tint,.32,.19,1.22)
		f.rod(low+off-Y*.14,high+off-Y*.14,.027)

func _balcony():
	_start(world,"SignalWalk",Transform3D(Basis.IDENTITY,Vector3(0,-155,0)),SKY)
	_deck(Vector3(0,H,201.5),158.,4.)
	_guard(Vector3(-79,H,203.5),Vector3(79,H,203.5))
	_guard(Vector3(-44.5,H,199.5),Vector3(44.5,H,199.5))
	for s:float in [-1.,1.]:
		tint=SKY if s<0 else PEACH
		_guard(Vector3(s*48.5,H,199.5),Vector3(s*79,H,199.5))
		_stairs(Vector3(s*34,0,197.7),Vector3(s*44.5,H,197.7))
		_deck(Vector3(s*46.5,H,197.7),4.,3.6)
		_guard(Vector3(s*44.5,H,195.9),Vector3(s*48.5,H,195.9))
		_guard(Vector3(s*48.5,H,195.9),Vector3(s*48.5,H,199.5))
		_stairs(Vector3(s*68.5,0,206),Vector3(s*79,H,206))
		_deck(Vector3(s*89,H,201),20.,15.)
		for x in [79.,99.]:
			_guard(Vector3(s*x,H,193.5),Vector3(s*x,H,199.5 if x<90. else 208.5))
		_guard(Vector3(s*79,H,203.5),Vector3(s*79,H,204.28))
		_guard(Vector3(s*79,H,207.72),Vector3(s*79,H,208.5))
		for z in [193.5,208.5]:
			_guard(Vector3(s*79,H,z),Vector3(s*99,H,z))
			for j in [81.,90.,97.]:_column(Vector3(j*s,0,z),H-.4,.31,STEEL)
		for i in 7:
			var x:float=s*(6.+11.35*i)
			f.paint(STEEL,.3,.51)
			f.truss(Vector3(x-5.6,H-.65,201.5),Vector3(x+5.6,H-.65,201.5),2.9,.42,.044,8)
			for z in [199.66,203.34]:
				f.rod(Vector3(x,H-.46,z),Vector3(x,12.9,z),.065)
				Kit.cylinder_part(body,Vector3(x,H+3.8,z),.072,7.6)
				f.paint(tint,.3,.1,1.8)
				f.box(Vector3(x,H+2.4,z),Vector3(.12,1.9,.12))
			f.paint(IVORY,.34,.13,1.61)
			f.box(Vector3(x,H-.91,201.5),Vector3(5.8,.066,.23))
		var name_:String="ECHO   /   DEEP SPACE" if s<0 else "WING   /   AERONAUTICS"
		var fascia:=Vector3(s*89,10.03,192.214)
		_case(fascia,14.13,1.623,Basis.IDENTITY)
		_label(name_,fascia+Z*.0007,1.03,tint,0.,90.,"glass",13.41)
		var guide:=Vector3(s*38,4.234,199.388)
		_case(guide,7.244,.691,Basis(Y,PI))
		f.paint(STEEL,.36,.54)
		for dx:float in [-2.913,2.913]:
			f.box(guide+Vector3(dx,.39,.121),Vector3(.087,.24,.138))
		_label(name_+"    01",guide-Z*.0005,.43,tint,180.,90.,"paint",6.74)
		_light(Vector3(s*87,9,199),tint,15.,3.)
		_light(Vector3(s*47,8.8,201),tint,14.)
		_light(Vector3(s*91,3.5,202),IVORY,10.)
		_bay_details(s)
		_instrument(s)
	# Suspended route board visible directly from the lift.
	f.paint(INK,.29,.56)
	f.box(Vector3(0,3.94,199.36),Vector3(12.6,1.15,.24))
	for dx:float in [-5.313,5.313]:
		f.box(Vector3(dx,4.581,199.462),Vector3(.138,.291,.204))
	_label("LEFT TO WING       SKY WALK       RIGHT TO ECHO",Vector3(0,3.96,199.2394),.51,IVORY,180.,90.,"glass",11.73)
	_finish(170.)

func _bay_details(s:float):
	# Reinforced end bulkheads and live signal strips wrap the two galleries.
	var o:=Vector3(89*s,H,201)
	var turn:=Basis(Y,-s*PI*.5)
	for j in 9:
		var a:=Vector3(s*99.81,6.35,193.+j*1.83)
		f.paint(INK,.33,.45)
		f.box(a,Vector3(.28,12.5,1.74))
		f.paint(STEEL,.28,.51)
		f.box(a-X*s*.21,Vector3(.19,11.89,.117))
		f.paint(tint,.24,.13,.71,F.SCREEN)
		for y in [1.27,-4.13]:
			f.panel(a+Y*y-X*s*.17,Vector2(1.51,3.31),turn)
		f.paint(BRASS,.28,.52)
		for k in 9:f.box(a+Y*(3.28+k*.211)-X*s*.21,Vector3(.22,.093,1.78))
	for i in 48:
		var b:=Basis(Y,i*TAU/48.)
		f.paint(tint,.27,.24,.68 if i%4 else 1.06)
		f.box(o+b*Z*4.09+Y*.025,Vector3(.058,.011,.7 if i%4==0 else .21),b)
	f.paint(INK,.35,.45)
	for r in [3.18,4.52]:
		f.ring(o+Y*.016,Y,r,.039,64,5)
	for j in 3:
		f.paint(INK,.39,.38)
		f.ring(o+Y*(6.+j*.53),Y,4.07+j*.56,.168,48)
		f.paint(tint,.28,.12,1.14)
		f.ring(o+Y*(5.84+j*.53),Y,4.07+j*.56,.045,48)
	for t:float in [-1.,1.]:
		var b:=Basis(Y,PI if t>0 else 0.)
		for j in 3:
			var c:=o+Vector3(2.46*(j-1),1.43,t*5.92)
			_solid(c,Vector3(2.32,.86,.11),STEEL)
			f.paint(tint,.26,.18,.82,F.SCREEN)
			f.panel(c-Z*t*.067,Vector2(2.19,.73),b)
		for k in 5:
			var u:=o+Vector3(k*3.95-7.9,-H,t*7.45)
			f.paint(INK,.32,.51)
			f.box(u+Y*4.22,Vector3(3.76,.86,.41))
			f.paint(tint,.35,.1,1.1)
			f.box(u+Y*4.11,Vector3(3.39,.112,.47))
		# Maintenance cabinets beneath the cantilever.
		# Keep both the transfer atrium and the west concourse exits clear.
		if t<0.:continue
		var q:=Vector3(s*96.68,0,201.+t*3.24)
		_solid(q+Y*1.91,Vector3(1.82,3.82,5.68),INK)
		for j in 6:
			var slot:=q+Vector3(-s*.929,1.94,j*.91-2.28)
			f.paint(STEEL,.34,.54)
			f.bevel(slot,Vector3(.09,3.46,.84),Basis.IDENTITY,.016)
			f.paint(INK,.47,.19)
			f.bevel(slot+Vector3(-s*.047,.994,.21),Vector3(.025,.864,.337),Basis.IDENTITY,.005)
			for k in 10:
				f.paint(tint,.28,.14,.84,F.BLINK if k==3 else F.PLAIN)
				f.box(slot+Vector3(-s*.061,1.33-k*.079,.21),Vector3(.039,.041,.28))
			var pull:=slot+Vector3(-s*.134,-.354,-.221)
			f.paint(INK,.38,.24)
			f.bevel(pull+X*s*.08,Vector3(.023,.503,.142),Basis.IDENTITY,.004)
			f.paint(BRASS,.31,.68)
			f.rod(pull-Y*.213,pull+Y*.213,.025,-1.,10)
			for u:float in [-1.,1.]:
				var joint:=pull+Y*u*.188
				f.rod(joint,joint+X*s*.103,.024,.038,9)
				var hinge:=slot+Vector3(-s*.048,u*1.247,.38)
				f.paint(SILVER,.34,.72)
				f.rod(hinge-Y*.091,hinge+Y*.091,.029,-1.,8)
				f.paint(BRASS,.31,.68)
			for k in 6:
				var vent:=slot+Vector3(-s*.049,-1.49+.059*k,.0)
				f.paint(INK,.51,.11)
				f.box(vent,Vector3(.011,.035,.653))
				f.paint(SILVER,.4,.52)
				f.box(vent+Y*.016-X*s*.008,Vector3(.025,.007,.656),Basis(Z,-.43*s))
	for z in [197.,205.]:
		var a:=Vector3(s*89,0,z)
		Kit.box_part(body,a+Y*.24,Vector3(6.7,.48,.93))
		Fittings.bench(f,a,6.7,.93,.547)
		f.paint(IVORY,.29,.16,1.21)
		f.box(a+Y*3.97,Vector3(6.11,.088,.29))
		Crowd.still(f,a+X*.88,0. if z<200 else PI,2,STEEL,1)
	# The sample is read from the approach side, facing the outer wall.
	var tag:=o+turn.z*2.796+Y*.409
	for dx:float in [-.754,.754]:
		var pin:=tag+turn.x*dx
		f.paint(STEEL,.32,.51)
		f.rod(pin-turn.z*.35,pin-turn.z*.051,.044,-1.,8)
	_case(tag,2.147,.378,turn,BRASS)
	_label("RX    /    1.42 GHz" if s<0 else "TUNNEL    /    03",tag+turn.z*.00039,.238,IVORY,-90.*s,90.,"paint",1.964)

func _instrument(s:float):
	var o:=Vector3(s*89,H,201)
	var title:="Echo" if s<0 else "Wing"
	for k in 3:
		var q:=o+Y*k*.27
		f.paint([INK,BRASS,STEEL][k],.32,.58)
		f.rod(q,q+Y*.27,2.9-k*.28,2.75-k*.28,40)
		f.paint(tint,.24,.14,1.91)
		f.ring(q+Y*.23,Y,2.79-k*.28,.037,48)
	Kit.cylinder_part(body,o+Y*.42,2.86,.84)
	for j in 40:
		var turn:=Basis(Y,j*TAU/40.)
		f.paint(tint,.28,.27,1.52 if j%5==0 else .43)
		f.box(o+turn*Vector3(0,.825,2.01),Vector3(.04,.039,.37 if j%5==0 else .14),turn)
	for k:float in [-1.,1.]:
		var q:=o+Z*k*5.7
		_solid(q+Y*.47,Vector3(8.,.94,.87),INK)
		for j in 6:
			var station:=q+Vector3(j*1.3-3.25,.99,0)
			var frame:=Basis(Y,PI if k>0 else 0.)*Basis(X,-PI*.5)
			f.paint(STEEL,.37,.52)
			f.bevel(station,Vector3(1.235,.102,.791),Basis.IDENTITY,.016)
			f.paint(INK,.33,.19)
			f.bevel(station+Y*.054,Vector3(1.164,.027,.732),Basis.IDENTITY,.006)
			f.paint(tint,.3,.16,1.03,F.SCREEN)
			f.panel(station+frame*Vector3(-.128,.061,.069),Vector2(.838,.517),frame)
			for key in 8:
				var at:=station+frame*Vector3(-.482+key*.098,-.286,.076)
				f.paint(BRASS if key==7 else STEEL,.4,.57)
				f.box(at,Vector3(.084,.077,.024),frame)
				f.paint(tint,.39,.17,1.07 if key==j else .36)
				f.panel(at+Y*.013,Vector2(.035,.013),frame)
			for k2 in 2:
				var dial:=station+frame*Vector3(.434,.136-k2*.312,.067)
				f.paint(BRASS,.31,.72)
				f.rod(dial,dial+Y*.061,.091,.082,14)
				f.paint(INK,.47,.19)
				f.rod(dial+Y*.061,dial+Y*.069,.068,-1.,14)
				f.paint(IVORY,.36,.11,.69)
				var axis:=frame*Basis(Z,(j-3+k2)*.46)
				f.panel(dial+Y*.07+axis.y*.039,Vector2(.011,.05),axis)
	var rotor:=F.new()
	if s<0.:
		for i in 4:
			var axis:=Basis(Z,i*.59)*Y
			rotor.paint(SKY,.32,.23,1.21)
			rotor.ring(Vector3.ZERO,axis,1.08+i*.34,.022,68)
			for j in 3:
				var v:=Basis(axis,j*TAU/3.+i*.9)*Z*(1.08+i*.34)
				rotor.paint([IVORY,ROSE,JADE][j],.28,.12,1.83)
				rotor.ball(v,Vector3.ONE*.119)
		rotor.paint(SKY,.18,.54,.93,F.PULSE)
		rotor.ball(Vector3.ZERO,Vector3.ONE*.74,30,18)
	else:
		_glider(rotor,PEACH)
	var obj:=rotor.place(host,title,W.lit([[Y*3.,9.,PEACH,2.]]),100.)
	obj.position=o+Y*3.14
	if s>0:obj.scale=Vector3.ONE*1.38
	world.rotors[title]=obj
	world.action(title,host,o-X*s*2.63+Y,4.1)

func _glider(g:F,c:Color):
	g.paint(IVORY,.27,.38)
	g.ball(Vector3.ZERO,Vector3(.26,.22,1.32),20,9)
	g.paint(INK,.14,.45)
	g.ball(Vector3(0,.16,-.23),Vector3(.18,.14,.61))
	for s:float in [-1.,1.]:
		var p:=Vector3(1.39*s,.11,.62)
		g.paint(c,.27,.41)
		g.ball(p*.5,Vector3(.84,.067,.31),18,8,Basis(Y,-s*.42))
		g.ball(p*.31+Z*.76,Vector3(.47,.048,.22),14,7,Basis(Y,-s*.47))
		g.paint(STEEL,.28,.68)
		g.rod(p*.59-Z*.14,p*.59+Z*.55,.096,.148)
		g.paint(SKY,.28,.12,2.91)
		g.ring(p*.59+Z*.56,Z,.109,.043)
		g.ball(p,Vector3.ONE*.049)

func _market():
	_start(world.shore.cy.canyon,"Vela",D.street(30,369),ROSE)
	var samples:={Cargo.MEAL:[],Cargo.BOTTLE:[],Cargo.TEA:[]}
	# A long open night hall. The concave, striped roof leaves a skylight
	# along the length of the racing table. Textile fins shade the booths.
	for s:float in [-1.,1.]:
		for z in [-11.,-4.,4.,11.]:
			var q:=Vector3(10*s,0,z)
			_column(q,8.,.22,INK)
			f.paint(BRASS,.3,.53)
			f.pipe([q+Y*4.,q+Vector3(-s,6.,0),q+Vector3(-s*5,8.6,0),q+Vector3(-s*8,10.3,0)],.15)
		for j in 16:
			var x:=2.+j*.6
			var y:=7.1+pow((x-9.)*.255,2.)
			f.paint([INK,Color("9d203d"),Color("a73336")][j%3],.54,.16)
			f.box(Vector3(s*x,y,0),Vector3(.81,.08,23.4),Basis(Z,s*atan((x-9.)*.13)))
		for i in 11:
			var q:=Vector3(s*8.,5.76+cos(i*.67)*.54,i*2.-10.)
			_lantern(q,ROSE if i%3==0 else PEACH,.49)
		for k:float in [-1.,1.]:
			var q:=Vector3(s*8.,0,k*5.4)
			_solid(q+Y*.55,Vector3(1.36,1.1,5.),INK)
			for j in 7:
				var a:=q+Z*(j*.65-2.)+Y*1.1
				var product:int=[Cargo.MEAL,Cargo.BOTTLE,Cargo.TEA][(j+int(s*k)+1)%3]
				var top:=a+Y*(.068 if product==Cargo.MEAL else .143)
				f.paint(STEEL,.32,.47)
				f.rod(a,top,.241,.197,18)
				f.paint(BRASS,.26,.69)
				f.rod(top,top+Y*.022,.249,-1.,22)
				f.paint([JADE,ROSE,PEACH][j%3],.29,.15,1.12)
				f.ring(top+Y*.012,Y,.251,.006,22,4)
				f.paint(INK,.63,.09)
				f.rod(top+Y*.022,top+Y*.03,.227,-1.,22)
				samples[product].append(Transform3D(Basis(Y,-s*PI*.5+j*.087),top+Y*.03))
			Crowd.still(f,q+X*s*1.03,-s*PI*.5,2,WOOD)
			var board:=q+X*s*1.8+Y*2.66
			D.sign_(f,D.BOWLS if k*s>0 else D.RACER,board,Vector2(4.7,2.3),Basis(Y,-s*PI*.5),1.22)
			_light(q+Y*3.,PEACH,9.)
	# Sealed samples on the racing hall's plinths use the same meshes as
	# the ship galley. No extra pickup slots, stock or interaction prompts.
	var catalogue:=preload("res://scripts/cargo_models.gd").new()
	var finish:=Mats.sm("cargo_finish")
	for product:int in samples:
		F.many(host,"CounterSample"+str(product),catalogue.get_mesh(product),finish,samples[product],[],52.)
	for side:float in [-1.,1.]:
		var base:=Z*side*11.
		f.paint(INK,.32,.55)
		f.truss(base-X*10.+Y*6.65,base+X*10.+Y*6.65,.75,.74,.075,12)
		f.box(base+Y*5.66,Vector3(14.,1.89,.27))
		f.paint(ROSE,.25,.18,2.44)
		f.box(base+Y*4.71,Vector3(17.,.067,.35))
		var yaw:=180. if side<0 else 0.
		_label("V E L A    /    CIRCUIT",base+Y*5.72+Z*side*.13565,1.12,ROSE,yaw,90.,"glass",13.47)
		for x in [-6.,6.]:
			_lantern(base+X*x+Y*3.74,JADE,.32)
	for j in 5:
		f.paint(ROSE if j%2==0 else SKY,.34,.17,1.1)
		f.ring(Y*(7.72+j*.53),Y,3.9-j*.49,.042,48)
	var o:=Y*1.09
	f.paint(INK,.28,.61)
	f.rod(Vector3.ZERO,o,4.18,4.43,64)
	Kit.cylinder_part(body,o*.5,4.41,1.09)
	for j in 8:
		f.paint(ROSE if j%2==0 else SKY,.23,.2,1.44)
		f.ring(Y*(.12+j*.11),Y,4.235+j*.03,.024,64,5,-j*.64,3.81-j*.64)
	for j in 3:
		var c:Color=[PEACH,ROSE,SKY][j]
		f.paint(c,.27,.19,1.38)
		f.ring(o+Y*.027,Y,2.32+j*.82,.03,64)
		var g:=F.new()
		_glider(g,c)
		var racer:=g.place(host,"Racer",W.lit([[Y*2.,6.,c,2.]]),92.)
		racer.scale=Vector3.ONE*.232
		world.racers.append(racer)
	f.paint(STEEL,.28,.52)
	f.rod(o,o+Y*1.9,.41,.076)
	for j in 10:
		f.paint(INK if j%2 else IVORY,.4,.21,.43)
		f.box(o+Vector3(2.01+j*.224,.024,0),Vector3(.22,.026,.18))
	f.paint(PEACH,.28,.21,1.5)
	f.ring(o+Y*1.9,Y,.75,.061,36)
	world.score=_label("F   /   START",o+Y*2.95,.53,IVORY,180.,90.,"marker")
	world.score.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	world.action("Vela",host,o-Z*4.,3.45)
	_light(Y*5.6,ROSE,16.,3.)
	f.place(host,"NightHall",D.art_mat(lamps),225.)

func _lantern(q:Vector3,c:Color,r:float,drop:=1.86):
	f.paint(INK,.34,.44)
	f.rod(q,q+Y*drop,.019)
	f.paint(c,.38,.09,1.24,F.PULSE)
	f.ball(q,Vector3(r,r*1.44,r),14,10)
	for k in range(-3,4):
		f.paint(BRASS if absi(k)<3 else INK,.29,.47)
		f.ring(q+Y*k*r*.396,Y,r*sqrt(1.-pow(k*.273,2.)),.021,14,5)
	f.rod(q-Y*r*1.3,q-Y*r*1.94,.044,.021,6)

func _exchange(hot:bool):
	const Specimen = preload("res://scripts/relay_exchange.gd")
	var id:="Foundry" if hot else "SeedVault"
	var x:=404. if hot else -398.
	_start(world.shore.cy.canyon,id,D.street(x,398),PEACH if hot else JADE)
	f=F.new(loader,"walk_"+id+"_specimens_v2")
	for s:float in [-1.,1.]:
		for z in [-8.,8.]:
			var q:=Vector3(s*10.,0,z)
			_column(q,11.,.48,STEEL if hot else IVORY)
			f.paint(BRASS,.29,.56)
			f.truss(q+Y*10.,q+Y*10.-X*s*10.,1.32,1.05,.094,6)
		for k in 5:
			var o:=Vector3(s*8.,0,(k-2)*3.)
			Kit.cylinder_part(body,o+Y*2.425,1.16,4.85)
			Specimen.vessel(f,o,s,k,hot)
			if hot:
				f.paint(STEEL,.3,.54)
				f.pipe([o+Y*4.8,o+Y*(7.+k*.26),o+Vector3(s*2.,8.,0)],.32)
		_light(Vector3(s*5.4,6.3,1.4*s),IVORY if hot else Color("bde8e3"),12.,2.7)
	for side:float in [-1.,1.]:
		var v:=Z*side*8.
		f.paint(INK,.29,.51)
		f.box(v+Y*8.31,Vector3(16.,2.3,.41))
		_label("03   /   FOUNDRY" if hot else "01   /   SEED VAULT",v+Y*8.35+Z*side*.20575,1.29,tint,0. if side>0 else 180.,155.,"glass",15.24)
		f.paint(tint,.3,.11,1.7)
		f.box(v+Y*7.16,Vector3(16.,.09,.54))
	for k in 7:
		f.paint(INK if hot else IVORY,.37,.42)
		f.ring(Y*(10.5+k*.56),Y,10.1-k*1.24,.32,40)
		f.paint(tint,.3,.24,1.62)
		f.ring(Y*(10.19+k*.56),Y,10.1-k*1.24,.056,40)
	Kit.cylinder_part(body,Y*.56,3.4,1.12)
	Specimen.dais(f,hot)
	var g:=F.new()
	if hot: Specimen.crystal(g)
	else: Specimen.pod(g)
	var core:=Color("ff8136") if hot else Color("f6d585")
	# Project the lower tip onto the receiver. Falloff reaches zero before
	# the rim, so the brass insert picks up colour without tinting the sign.
	lamps.append([Y*2.37,3.06,core,4.32])
	var obj:=g.place(host,"Capsule",W.lit([[Vector3(-2.,3.,2.),9.,IVORY,2.3],
		[Vector3(2.,.45,-2.),6.3,SKY,1.7],[Y*.24,2.75,core,2.3]],{"wear":.04}),174.)
	obj.position=Y*4.04
	world.rotors[id]=obj
	world.action(id,host,Y+Z*3.18,3.6)
	var plate:=Vector3(0,1.581,3.096)
	f.paint(STEEL,.37,.56)
	for dx:float in [-1.19,1.19]:
		var foot:=Vector3(dx,1.111,2.96)
		f.bevel(foot,Vector3(.286,.061,.271))
		f.box(foot+Y*.188,Vector3(.078,.384,.092))
	_case(plate,4.73,.601,Basis.IDENTITY,BRASS)
	_label("COLLECT   /   SUN GLASS" if hot else "COLLECT   /   MOON SEED",plate+Z*.00044,.38,IVORY,0.,90.,"glass",4.329)
	_finish(255.)

func _palm(o:Vector3,r:float):
	f.paint(WOOD,.48,.12)
	f.rod(o,o+Y*r,.15,.09,9)
	for i in 13:
		var b:=Basis(Y,i*2.4)*Basis(Z,-.58-.082*i)
		f.paint([MOSS,Color("4f955d"),Color("a6bb51")][i%3],.56,.09,.1)
		f.ball(o+Y*r+b*Y*r*.52,Vector3(r*.087,r*.68,r*.163),9,5,b)

func _garden_paths():
	# Stepping stones follow the two axial approaches. Side gates are
	# intentionally clear for direct shortcuts to the park.
	for s:float in [-1.,1.]:
		for i in 14:
			var p:=Z*(5.51+i*1.11)*s
			for j in range(-2,3):
				f.paint(Color("91775b") if (i+j)%3 else Color("bc9b71"),.69,.12)
				f.box(p+X*(j*1.01+(i%2)*.31),Vector3(.967,.049,1.038))
			if i%3==0:
				for t:float in [-1.,1.]:
					var a:=p+X*3.4*t
					_column(a,.51,.119,WOOD)
					f.paint(PEACH,.3,.15,1.6)
					f.ball(a+Y*.59,Vector3(.136,.119,.136))
		for t:float in [-1.,1.]:
			var bed:=Vector3(12.*s,0,t*10.78)
			_solid(bed+Y*.31,Vector3(8.,.62,2.18),MOSS)
			f.paint(BRASS,.28,.41)
			f.box(bed+Y*.59,Vector3(8.11,.083,2.29))
			for k in 56:
				var q:=bed+Vector3(rng.randf_range(-3.85,3.85),.63,rng.randf_range(-.92,.92))
				var stem:=q+Y*rng.randf_range(.23,.74)
				f.paint(Color("467440"),.56,.11)
				f.rod(q,stem,.025,.014,5)
				var dir:=Basis(Y,k*2.4)*Basis(Z,.98)
				f.ball(q+dir*Y*.22,Vector3(.13,.37,.096),7,4,dir)
				f.paint([ROSE,IVORY,PEACH][k%3],.48,.15,.22)
				f.ball(stem,Vector3(.098,.163,.11),7,5)
			var seat:=Vector3(12.*s,0,t*9.26)
			Kit.box_part(body,seat+Y*.24,Vector3(6.7,.48,.82))
			Fittings.bench(f,seat,6.7,.82,.547)

func _flower(leaves:F,light:F):
	# Radial whorls, branching stems and veined leaves. Each inflorescence
	# opens around its own local axis, keeping the silhouette irregular.
	for j in 25:
		var b:=Basis(Y,j*2.4)
		var height:=2.4+5.1*j/24.
		var width:=.4+sin(PI*(.18+.82*j/24.))*2.26
		var tip:=b*Vector3(width,height,0)
		var elbow:=b*Vector3(width*.42,height*.6,.31)
		leaves.paint(Color("497443"),.54,.15,.061)
		leaves.rod(Vector3.ZERO,elbow,.12,.079,7)
		leaves.rod(elbow,tip,.087,.046,7)
		for k in 3:
			var a:=elbow.lerp(tip,k*.27)
			var turn:=b*Basis(Y,k*2.4)*Basis(Z,-1.14)
			leaves.paint([MOSS,Color("459356"),Color("9ac669")][(j+k)%3],.41,.23,.093)
			leaves.ball(a+turn*Y*.76,Vector3(.125,.93,.31),9,5,turn)
			leaves.paint(Color("b0d157"),.35,.19,.12)
			leaves.rod(a+turn*X*.08,a+turn*Vector3(.07,1.59,0),.024,.011,5)
		var head:=b*Basis(Z,-.62)
		for k in 13:
			var axis:=head*Basis(Y,k*2.4)*Basis(Z,-.48-k*.08)
			var r:=.35+.018*k
			light.paint([Color("f55a7a"),Color("ff9f88"),Color("ffdda7")][k%3],.39,.17,.52)
			light.ball(tip+axis*Y*r,Vector3(.093,r*1.19,.221),9,5,axis)
		light.paint(PEACH,.23,.21,1.82,F.PULSE)
		light.ball(tip+head*Y*.34,Vector3.ONE*.241)

func _park():
	_start(world.shore.cy.terrace,"Moonwell",G.spot(0,407.5),JADE)
	for s:float in [-1.,1.]:
		_deck(Vector3(0,H,s*6.5),52.,4.,true)
		_deck(Vector3(s*24,H,0),4.,9.,true)
		_guard(Vector3(-22,H,s*4.5),Vector3(22,H,s*4.5))
		_guard(Vector3(s*22,H,-4.5),Vector3(s*22,H,4.5))
		_guard(Vector3(s*26,H,-8.5),Vector3(s*26,H,8.5))
		_guard(Vector3(-21.95,H,s*8.5),Vector3(21.95,H,s*8.5))
		for t:float in [-1.,1.]:
			_stairs(Vector3(s*24,0,t*18.65),Vector3(s*24,H,t*8.5))
			for x in [7.,17.,24.]:
				var foot:=Vector3(s*x,0,t*6.5)
				_column(foot,H-.43,.274,WOOD)
				f.paint(IVORY,.36,.28)
				for dx:float in [-1.,1.]:f.rod(foot+Y*2.4,foot+Vector3(dx*2.,H-.44,0),.1)
			var q:=Vector3(18*s,0,t*1.91)
			_column(q,.76,1.74,IVORY)
			_palm(q+Y*.73,2.81)
		# Two rows of willow ribs shape the raised promenades.
		for j in range(-5,6):
			var v:=Vector3(j*4.,H,s*6.5)
			f.paint(IVORY,.39,.28)
			for t:float in [-1.,1.]:
				var a:=v+Z*t*1.92
				f.pipe([a,a+Y*2.46,v+Vector3(0,3.8,t*1.38),v+Y*4.35],.089)
				Kit.cylinder_part(body,a+Y*1.23,.093,2.46)
				f.paint(WOOD,.33,.31)
				f.rod(a+Y*.24,a+Y*1.68,.115)
			_lantern(v+Y*3.56,PEACH if j%2 else ROSE,.26)
		for j in range(-3,4):
			var v:=Vector3(0,H+4.46-.349*absi(j),s*6.5+j*.51)
			f.paint(WOOD,.45,.21)
			f.rod(v-X*21.,v+X*21.,.093)
		var arch:=Vector3(0,4.,s*8.66)
		f.paint(MOSS,.42,.36)
		f.box(arch,Vector3(12.,1.1,.18))
		f.paint(WOOD,.45,.19)
		for dx:float in [-4.63,4.63]:
			f.box(arch+Vector3(dx,.572,-s*.128),Vector3(.127,.367,.298))
		_label("M O O N W E L L    /    R3",arch+Z*s*.09054,.68,IVORY,0. if s>0 else 180.,90.,"brass",11.34)
		_light(Vector3(s*13,7.78,-6.4),PEACH,11.,1.46)
	_garden_paths()
	# Porcelain reflecting pool with a walkable perimeter.
	f.paint(IVORY,.37,.19)
	f.rod(Vector3.ZERO,Y*.52,4.7,4.92,60)
	Kit.cylinder_part(body,Y*.28,4.9,.56)
	f.paint(Color("177974"),.18,.26,.24,F.WATER)
	f.rod(Y*.5,Y*.55,4.64,4.64,60)
	for i in 3:
		f.paint(JADE,.25,.23,1.38)
		f.ring(Y*(.17+i*.18),Y,4.8+i*.072,.041,60)
	_column(Y*.53,1.52,1.53,MOSS)
	for j in 13:
		var b:=Basis(Y,j*TAU/13.)
		var o:=b*Z*3.3+Y*.59
		f.paint(MOSS,.52,.14)
		f.ball(o,Vector3(.63,.075,.46),10,5,b)
		f.paint(Color("ffccae"),.35,.11,1.32)
		f.ball(o+Y*.2,Vector3(.19,.23,.19))
	# The two seedlings form one tall crown. Branches grow around a clear core
	# so both upper walks stay outside the canopy at every stage.
	var petals:=F.new()
	var glow:=F.new()
	_flower(petals,glow)
	world.leaves=petals.place(host,"Spring",W.lit([[Y*9.,14.,IVORY,2.]]),159.)
	world.leaves.position=Y*2.05
	world.blossom=glow.place(host,"Solstice",W.lit([]),159.)
	world.blossom.position=Y*2.05
	world.blossom.visible=false
	world.leaves.scale=Vector3.ONE*.28
	world.action("Moonwell",host,Y*.91-Z*4.39,3.1)
	_finish()

func _orchard_fronds(root:Vector3,h:float):
	# A bent midrib carries paired leaflets. Leave gaps to transmit light.
	f.paint(WOOD,.76,.0,.0,F.TIMBER)
	var head:=root+Y*h
	f.rod(root,head,.156,.093,10)
	for j in 9:
		var b:=Basis(Y,j*2.4)
		var prev:=head
		for n in range(1,10):
			var t:=n/9.
			var p:=head+b.z*(2.06*t)+Y*(t*(2.98-.167*j)-2.07*t*t)
			f.paint(Color("50552b"),.73)
			f.rod(prev,p,.038-.026*t,.034-.026*t,5,false)
			for s:float in [-1.,1.]:
				var a:=s*b.x
				var reach:=.14+.45*sin(t*PI)
				var tip:=p+(a+b.z*.59-Y*(.29+t*.49))*reach
				f.paint([Color("476538"),Color("668143"),Color("416333")][(n+j)%3],.71)
				var v:=f._pos.size()
				var normal:Vector3=(tip-p).cross(b.z).normalized()*(-s)
				f._tag=0.
				for u:Vector3 in [p-b.z*.111,p+b.z*.107,tip,(tip+p)*.5+Y*.033]:
					f._v(u,normal,Vector2.ZERO,Vector2(1e3,1e3))
				for pair:Array in [[0,1],[1,2],[2,0]]:
					f._idx.append_array(PackedInt32Array([v+pair[0],v+pair[1],v+3,v+pair[1],v+pair[0],v+3]))
			prev=p

func _orchard(s:float):
	var id:="Lanterns" if s<0 else "Kites"
	_start(world.shore.cy.terrace,id,G.spot(s*203,404),ROSE if s<0 else SKY)
	var rest:=F.new()
	Fittings.bench(rest,Vector3.ZERO,2.48,1.22,.56)
	var rests:=[]
	for j in 16:
		if j%4==0:continue
		var b:=Basis(Y,j*TAU/16.)
		var o:=b*Z*9.
		_column(o,6.3,.17,WOOD)
		# Tie the post cap into each roof hoop. The inboard hanger
		# terminates in a ferrule rather than disappearing into empty air.
		var arm:=o+Y*6.14
		f.paint(WOOD,.52,.0,.0,F.TIMBER)
		f.board(arm-b.z*.37,Vector3(.17,.18,1.76),b,.012)
		f.rod(arm-Y*.77,arm-b.z*.76-Y*.084,.065,.049,9)
		for r in 5:
			var foot:=b.z*(9.34-r*.96)+Y*(6.27+r*.42)
			f.rod(foot,foot-b.z*.96+Y*.42,.094,-1.,8)
		f.paint(BRASS,.36,.76)
		for h in [5.32,5.97,6.22]:f.rod(o+Y*h,o+Y*(h+.068),.198,-1.,14)
		var hook:=arm-b.z*.82
		f.rod(hook-Y*.14,hook+Y*.141,.054,-1.,10)
		_lantern(o+Y*4.7-b*Z*.82,tint,.42,1.44)
		Kit.box_part(body,o*.81+Y*.28,Vector3(2.48,.56,1.22),b)
		rests.append(Transform3D(b,o*.81))
		if j%4==2:
			_orchard_fronds(o*1.14,3.7)
	F.many(host,"OrchardBenches",rest.mesh(),W.lit([]),rests,[],97.)
	for j in 6:
		f.paint(IVORY if j%2==0 else WOOD,.4,.28)
		f.ring(Y*(6.27+j*.42),Y,9.34-j*.96,.17,48)
		f.paint(tint,.36,.26,1.09)
		f.ring(Y*(6.31+j*.42),Y,9.56-j*.96,.035,48)
	_column(Vector3.ZERO,1.08,1.58,WOOD)
	for side:float in [-1.,1.]:
		var turn:=Basis(Y,0. if side>0 else PI)
		var plate:=Y*5.605+turn.z*9.128
		_case(plate,6.921,1.066,turn,BRASS)
		f.paint(BRASS,.34,.71)
		for dx:float in [-2.47,2.47]:
			var mount:=plate+X*dx-turn.z*.126
			f.rod(mount+Y*.486,mount+Y*.677,.042,-1.,8)
		_label("WISH GARDEN" if s<0 else "KITE HOUSE",plate+turn.z*.00056,.75,IVORY,0. if side>0 else 180.,90.,"brass",6.176)
	var group:=Node3D.new()
	host.add_child(group)
	for j in 12:
		var g:=F.new()
		if s<0:
			g.paint(PEACH if j%2 else ROSE,.35,.21,1.37,F.PULSE)
			g.ball(Vector3.ZERO,Vector3(.44,.68,.44),16,9)
			g.paint(BRASS,.32,.52)
			for y in [-.51,0.,.51]:g.ring(Y*y,Y,.47 if y==0. else .31,.036)
			g.rod(-Y*.5,-Y*1.2,.06,.018)
		else:
			_glider(g,SKY if j%2 else IVORY)
		var unit:=g.place(group,"Flight",W.lit([[Y*2.,6.,PEACH,2.]]),166.)
		unit.scale=Vector3.ONE*(.73 if s<0 else .44)
	world.flights[id]=group
	world.action(id,host,Y+Z*1.3,3.6)
	_finish()
