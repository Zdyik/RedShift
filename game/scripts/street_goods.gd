extends RefCounted
## M2 / R3 street stock. All measurements in metres, fronts face local +Z.
## The vendor material overrides only its paper sheet. No extra label draws.
const F=preload("res://scripts/relay_forge.gd")
const W=preload("res://scripts/relay_works.gd")
const Print=preload("res://scripts/prop_print.gd")
const Plant=preload("res://scripts/relay_botany.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("20252a")
const BRASS:=Color("c69351")
const OAK:=Color("975530")
const STEEL:=Color("acb8b7")
const IVORY:=Color("f6dfb5")

static func material(lamps:Array,street:=true)->ShaderMaterial:
	return W.lit(lamps,{"print_sheet":preload("res://assets/ui/prints/market.png"),
		"air":.74 if street else 0.,"wear":.27,"grime":.19})

static func board(f:F,at:Vector3,size:Vector3,c:Color,turn:=Basis.IDENTITY):
	f.paint(c,.5,0.,0.,F.TIMBER)
	# Only long exposed stock warrants a swept profile. Preserve the
	# dimensions and grain direction on the sides of the market stalls.
	if size.x>=.62 and size.x>size.y*3. and size.x>=size.z:
		f.board(at,size,turn,.007)
	elif size.z>=.62 and size.z>size.y*3. and size.z>size.x:
		f.board(at,Vector3(size.z,size.y,size.x),turn*Basis(Y,PI*.5),.007)
	else:
		f.bevel(at,size,turn,.007)

static func tag(f:F,p:Vector3,cell:int,w:float,h:float,turn:=Basis.IDENTITY):
	f.paint(INK,.47,.14)
	f.bevel(p,Vector3(w+.014,h+.012,.012),turn,.003)
	Print.face(f,cell,p+turn.z*.0068,w,h,turn)

# Shallow hardware bins with an exposed lip and a label holder.
static func tray(f:F,base:Vector3,w:float,d:float,h:float,c:Color):
	board(f,base+Y*.012,Vector3(w,.024,d),c.darkened(.36))
	for s in [-1.,1.]:
		board(f,base+Vector3(s*(w*.5-.012),h*.54,0),Vector3(.024,h*1.08,d),c)
		board(f,base+Vector3(0,h*.5,s*(d*.5-.012)),Vector3(w-.048,h,.024),c.lightened(.04))
		f.paint(BRASS,.41,.58)
		f.box(base+Vector3(s*(w*.5-.029),h*.521,d*.5),Vector3(.037,h*.89,.004))

const MAT_FABRIC:=Vector2(999.,996.)
const MAT_HIDE:=Vector2(999.,995.)
const MAT_CLAY:=Vector2(999.,993.)
const MAT_GRILL:=Vector2(999.,992.)
const PETALS:=[Color("ffae28"),Color("b887d4"),Color("ffefe2"),Color("fff6e2"),Color("dd3846"),Color("ec98b5"),Color("7d63cd"),Color("db649b")]

# The front and back share a pinched perimeter. Bow the printed paper with
# its contents so a raking view sees the fill and the two flattened seams.
static func packet(f:F,p:Vector3,i:int,b:Basis):
	var keep:=f.at
	f.at=keep*Transform3D(b,p)
	var phase:=i*2.739+p.x*9.
	for side:float in [1.,-1.]:
		var root:=f._pos.size()
		for j in 7:
			var v:=j/6.
			var y:=(v-.5)*.265
			var bulge:=sin(PI*v)*(.027-.014*v+.003*cos(phase))
			for k in 7:
				var u:=k/6.
				var x:=(u-.5)*.198
				var crinkle:=.0015*sin(phase+u*13.+v*7.)+.001*cos(v*17.-u*5.)
				var q:=Vector3(x,y+.0015*sin(phase+4.*u),crinkle+side*bulge*sin(PI*u))
				var n:=Vector3(-.27*cos(PI*u)*sin(PI*v),-.24*cos(PI*v)*sin(PI*u),side).normalized()
				if side>0.:
					f.paint(Color.WHITE,.65)
					Print._point(f,q,n,i%8,u,v)
				else:
					f.paint(IVORY.darkened(.08 if k in [0,6] else .0),.73)
					f._v(q,n,Vector2(x,y),Vector2.ONE*1000.)
				if k==0 or j==0:continue
				var a:=root+j*7+k-8
				if side>0.:f._idx.append_array(PackedInt32Array([a,a+7,a+1,a+1,a+7,a+8]))
				else:f._idx.append_array(PackedInt32Array([a,a+1,a+7,a+1,a+8,a+7]))
		var seam:=Vector3(0,side*.139,.0)
		var fold:=Basis(X,.053*cos(phase))*Basis(Z,.018*sin(phase))
		f.paint(IVORY.darkened(.12),.67)
		f.box(seam,Vector3(.198,.016,.006),fold)
		f.paint(IVORY,.64)
		f.box(seam+Y*.003*side-Z*.003,Vector3(.196,.011,.004),fold)
		f.paint(OAK,.63)
		f.box(seam+Z*.0033,Vector3(.191,.0018,.001),fold)
	f.at=keep

# Double-sided petal. The curved centre rib rolls into a thinner, crimped
# margin. Closed buds curl up, long rays fold back towards the stem.
static func _petal(f:F,o:Vector3,front:Vector3,dir:Vector3,r:float,span:float,cup:float,curve:float,twist:float,tint:Color):
	var side:=dir.cross(front)
	for s:float in [1.,-1.]:
		var start:=f._pos.size()
		for j in 5:
			var u:=j*.25
			var arch:=sin(PI*u)
			var width:=span*(.053+.926*arch+.27*u*u)
			var centre:=o+r*(dir*u+front*(cup*u-curve*arch)+side*twist*u*u)
			var tangent:=dir+front*(cup-curve*PI*cos(PI*u))+side*twist*2.*u
			for k:float in [-1.,0.,1.]:
				var lip:=absf(k)
				var q:=centre+width*(side*k+front*(lip*.29-.084+k*twist*.83))
				if j==4:q-=dir*lip*r*.074
				var n:=(side+front*(k*.54+twist*.83)).cross(tangent).normalized()*s
				var color:=tint.darkened(.46*(1.-u)*(1.-u)+(.1 if s<0. else .0)).lightened(.092*u+.048*lip)
				f.paint(color,.47,.0)
				f._v(q,n,Vector2(k*width,u*r),Vector2.ONE*1000.)
		for j in 4:
			for k in 2:
				var a:=start+j*3+k
				if s>0.:f._idx.append_array(PackedInt32Array([a,a+3,a+1,a+1,a+3,a+4]))
				else:f._idx.append_array(PackedInt32Array([a,a+1,a+3,a+1,a+4,a+3]))

static func flower(f:F,foot:Vector3,head:Vector3,species:int,key:int,r:float):
	var tint:Color=PETALS[species].lightened(.086+.072*sin(key*3.56))
	var middle:=foot.lerp(head,.55)+Vector3(.019*cos(key),0,.021*sin(key*1.93))
	f.paint(Color("456735"),.58)
	f.rod(foot,middle,.004,.0035,6,false)
	f.rod(middle,head,.0036,.0027,6,false)
	for j in 2:
		var v:=Vector3(cos(2.41*key+j*3.),0,sin(2.41*key+j*3.))
		var root:=middle.lerp(head,.22*j)
		var hue:=Color("6f9746") if j else Color("34583f")
		Plant._frond(f,hue,root,root+v*.084+Y*.09,Y.cross(v)*(.02+.005*sin(key)),.031)
	var face:=Basis(Y,sin(key*3.73)*1.37)*Basis(X,.47+.72*absf(cos(key*1.78)))
	var front:=face.y
	var rose:=species==4 or species==5
	var lily:=species in [2,6,7]
	var layers:=3 if rose else (1 if species==3 else 2)
	var count:int=[11,10,3,14,6,7,3,3][species]
	f.paint(Color("567036"),.64)
	f.rod(head-front*r*.27,head+front*r*.033,.004,r*.25,8)
	for layer in layers:
		var scale:=1.-layer*(.285 if rose else .20)
		for j in count:
			var a:=j*TAU/count+key+PI*layer/count+.057*cos(j*4.7)
			var dir:=face*Vector3(cos(a),0,sin(a))
			var radius:=r*scale*(1.+.093*sin(key+j*2.54))
			var width:=radius*(.225 if count>=10 else (.578 if lily else .69))
			var cup:=.04+.28*layer+.116*cos(key+j*3.12)
			var curve:=.086
			if rose:
				cup=.43+.72*layer
				curve=.29
			elif lily:
				cup=.53*layer+(.19 if species!=6 else -.29)
				curve=-.187
			var tone:=tint.lerp(Color("ffc264"),.091*cos(a*3.)+.099).darkened(.084*layer)
			_petal(f,head+front*r*.046*layer,front,dir,radius,width,cup,curve,.23 if rose else .133*sin(a*2.53),tone)
	if rose:
		f.paint(tint.darkened(.24),.46)
		f.ball(head+front*r*.55,r*Vector3(.183,.243,.183),7,4,face)
		return
	var core:=head+front*r*.089
	f.paint(Color("56341c") if species==0 else Color("e38b27"),.61)
	f.ball(core,r*Vector3(.294,.198,.294),9,4,face)
	for j in (6 if lily else 12):
		var a:=j*2.39996
		var v:=face*Vector3(cos(a),0,sin(a))
		var tip:=core+r*(v*(.117+.013*j)+front*(.156+.038*cos(a*2.)))
		if lily:
			tip+=front*r*(.31+.12*sin(a))
			f.paint(IVORY,.6)
			f.rod(core,tip,.001,-1.,4,false)
		f.paint(Color("ffd35b") if j%3 else Color("dd8527"),.56)
		f.ball(tip,r*Vector3(.054,.079 if lily else .058,.054),4,3,face)

static func pot(f:F,p:Vector3,h:float,kind:int):
	var clay:Color=[Color("a65735"),Color("688b88"),Color("c59a67"),Color("8d4232")][kind%4]
	var size:=Basis.from_scale(Vector3.ONE*h)
	f.paint(clay.darkened(.42),.68)
	f.rod(p,p+Y*(h*.128),h*.348,h*.382,24)
	f.paint(clay,.39,.035)
	f.pivot=MAT_CLAY
	var profile:=[Vector2(.338,.042),Vector2(.355,.062),Vector2(.369,.112)]
	var bands:=8 if h>.33 else 4
	for k in bands:
		var radius:=.374+.088*k/bands
		var y:=.143+k*.672/bands
		profile.append_array([Vector2(radius,y),Vector2(radius+.072/bands,y+.352/bands),Vector2(radius+.072/bands,y+.552/bands)])
	profile.append_array([Vector2(.47,.824),Vector2(.501,.831),Vector2(.517,.859),Vector2(.517,.951),
		Vector2(.507,.986),Vector2(.48,1.),Vector2(.441,.992),Vector2(.426,.973),Vector2(.421,.908)])
	for j in profile.size():profile[j]*=h
	f.turned(p,profile,28 if h>.33 else 20)
	f.pivot=Vector2.INF
	f.paint(IVORY,.47)
	f.ring(p+Y*h*.905,Y,.516*h,.008*h,28,4)
	f.paint(clay.darkened(.28),.61)
	f.ring(p+Y*h*.117,Y,.376*h,.021*h,24,5)
	f.paint(Color("39271c"),.94)
	f.rod(p+Y*h*.86,p+Y*h*.931,h*.434,-1.,24)
	var blooming:=h>.33 and kind%2==0
	Plant.tuft(f,p+Y*h*.92,h*(.79 if blooming else 1.31+.18*sin(kind*2.)),kind,14,true)
	for i in (21 if h>.33 else 11):
		var a:=i*2.4+kind
		var v:=Vector3(cos(a),0,sin(a))
		f.paint(Color("603e29").lightened(.063*(i%5)),.86)
		f.ball(p+size*(v*(.18+.19*absf(sin(i*.63)))+Y*.933),Vector3(.039,.021,.053)*h,5,3,Basis(Y,a))
	if h>.33:
		var marker:=p+size*Vector3(.17,.905,.252)
		var turn:=Basis(Z,-.19+cos(kind)*.148)*Basis(X,-.238)
		f.paint(IVORY,.54)
		f.box(marker+turn.y*.094,Vector3(.018,.199,.006),turn)
		tag(f,marker+turn.y*.191,kind%8,.075,.099,turn)
		if blooming:
			for j in 3:
				var v:=Vector3(.265*sin(2.4*j),.89+.126*cos(j*3.3),.255*cos(j*2.4))
				flower(f,p+Y*h*.923,p+Y*h+v*h,kind%4,j+kind*13,.159*h)

# Asymmetric, flattened cuts and shorter folded peppers. Compute the
# normals from the actual ridges, including the return at the cut ends.
static func grilled(f:F,centre:Vector3,b:Basis,key:int,size:=1.):
	var pepper:=key%3==1
	var onion:=key%7==3 and not pepper
	var tone:Color=[Color("99471f"),Color("be632d"),Color("813515")][key/3%3]
	if pepper:tone=Color("759022") if key%2 else Color("cf3818")
	if onion:tone=Color("f1c78a")
	var length:=(.082 if pepper else (.076 if onion else .123))+.012*sin(key*3.4)
	var cut:=key*1.783
	var n:=14 if size>.91 else 10
	var positions:=PackedVector3Array()
	for j in 9:
		var t:=j/8.
		var taper:=pow(maxf(.0002,sin(PI*t)),.198) if j>0 and j<8 else .084
		var bias:=(t-.5)*length
		for i in n:
			var a:=TAU*i/n
			var shape:=.65 if not pepper else .49
			var x:=signf(cos(a))*pow(absf(cos(a)),shape)
			var y:=signf(sin(a))*pow(absf(sin(a)),shape)
			var trim:=.96+.072*sin(a*3.+cut+3.8*t)+.071*sin(cut+j*1.8-a*4.)-.061*cos(a*2.+key)
			var vx:=x*(.057+.004*sin(cut))*taper*trim
			var vy:=y*(.05+.004*cos(cut))*taper*(trim+.043*sin(a*7.+cut))
			var vz:=bias+.008*x*taper+.004*vy*6.
			if pepper:vz+=.013*cos(a*3.+key)*taper
			if onion:vy*=.88+.12*cos(t*12.566)
			positions.append(Vector3(vx+.006*sin(t*4.+cut),vy,vz))
	var start:=f._pos.size()
	f.pivot=MAT_GRILL
	for j in 9:
		for i in n+1:
			var a:=TAU*i/n
			var row:=j*n
			var point:=positions[row+i%n]
			var turn:=positions[row+(i+1)%n]-positions[row+(i+n-1)%n]
			var rise:=positions[mini(8,j+1)*n+i%n]-positions[maxi(0,j-1)*n+i%n]
			var normal:=turn.cross(rise).normalized()
			var veil:=sin(a*4.+cut+float(j)*1.286)
			var crust:=.11+.076*cos(a+1.4)+.11*veil
			var color:=tone.darkened(clampf(crust,.0,.41))
			if j in [2,6] and cos(a*2.-cut)>.013:
				color=color.lerp(Color("35160b"),.89 if not onion else .57)
			elif onion:
				color=color.lerp(IVORY,.49 if j%2 else .03)
			elif not pepper and sin(a*2.+cut+j*.61)>.78:
				color=color.lerp(Color("f5b867"),.57)
			f.paint(color,.254+.065*veil,.01)
			f._v(centre+b*point*size,b*normal,Vector2(a*.052,point.z)*size,Vector2.ONE*1000.)
			if i==0 or j==0:continue
			var m:=start+j*(n+1)+i
			f._idx.append_array(PackedInt32Array([m-n-2,m-1,m-n-1,m-1,m,m-n-1]))
	f.pivot=Vector2.INF
	if pepper or onion or size<.91:return
	# Two broken grill marks, flush with the deformed upper surface.
	f.paint(Color("321409"),.58)
	for row:int in [2,6]:
		var first:=2+(row+key)%2
		for j in 3:
			var k:=row*n+first+j
			var a:=centre+b*positions[k]*size
			var c:=centre+b*positions[k+1]*size
			f.rod(a,c,.0025+.001*cos(cut+j),.0024,5,false)
	# Flecks of toasted sesame and cracked black pepper on the glaze.
	for j in 4:
		var index:=(2+(j+key)%5)*n+2+(j*7+key)%4
		var p:=positions[index]
		f.paint(IVORY if j%3 else Color("351f13"),.54)
		f.ball(centre+b*(p+Y*.001),Vector3(.0054,.0022,.0028),5,3,b*Basis(Y,cut+j))
