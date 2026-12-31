extends RefCounted
## Countertop and street trades stand on the 52 mm paving. Each complete
## group is a shared prototype, including its hardware and ground contact.
const F=preload("res://scripts/relay_forge.gd")
const Goods=preload("street_wares.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const S:=[-1.,1.]
const OAK:=Color("805132")
const BARK:=Color("452f21")
const REED:=Color("c29760")
const FLAX:=Color("c5ab79")
const PATINA:=Color("445648")
const GILT:=Color("c59051")
const DYES:=[Color("6c2331"),Color("173c50"),Color("ad7430"),Color("5a6850"),Color("b5a884")]

static func _wood(f:F,p:Vector3,sz:Vector3,c:Color,near:bool):
	f.paint(c,.72,0.,0.,1)
	if near:f.bevel(p,sz,Basis.IDENTITY,.008)
	else:f.box(p,sz)

static func _trestle(f:F,p:Vector3,w:float,h:float,d:float,near:bool):
	for s:float in S:
		var cross:=p+X*s*(w*.5-.122)
		for t:float in S:
			var leg:=cross+Z*t*(d*.5-.096)
			_wood(f,leg+Y*(h-.05)*.5,Vector3(.084,h-.05,.086),BARK,near)
			if near:
				f.paint(PATINA,.49,.55)
				f.box(leg+Y*.058,Vector3(.092,.081,.096))
		_wood(f,cross+Y*h*.45,Vector3(.066,.078,d-.073),OAK,false)
		_wood(f,p+Z*s*(d*.5-.093)+Y*(h-.136),Vector3(w-.046,.117,.067),OAK,near)
	_wood(f,p+Y*h*.43,Vector3(w-.078,.078,.061),OAK,false)
	for j in 3:
		_wood(f,p+Y*(h-.034)+Z*(d/3.)*(j-1),Vector3(w,.068,d/3.-.004),OAK.lightened(.031*j),near)

static func seat(f:F,near:bool):
	# A spare place to wait by the censer, with a rear screen for privacy.
	var foot:=Y*.052
	_trestle(f,foot-X*.32,2.26,.47,.684,near)
	for side:float in S:
		_wood(f,foot+X*side*1.403-Z*.35+Y*.926,Vector3(.105,1.852,.105),BARK,near)
		_wood(f,foot+Y*(1.143+side*.62)-Z*.35,Vector3(2.94,.094,.105),OAK,near)
		f.paint(GILT,.39,.61)
		f.rod(foot+X*side*1.403-Z*.35+Y*1.85,foot+X*side*1.403-Z*.35+Y*1.973,.067,.036,9)
	f.paint(REED,.83,0.,0.,3)
	f.box(foot+Y*1.142-Z*.359,Vector3(2.75,1.174,.037))
	f.paint(BARK,.79,0.,0.,1)
	for j in 9:
		var stem:=foot+Y*1.148+X*(j-4)*.283-Z*.321
		f.box(stem,Vector3(.036,1.17,.047))
		if near:
			for s:float in S:
				f.box(stem+Y*s*.406,Vector3(.197,.197,.035),Basis(Z,PI*.25))
	f.paint(PATINA,.42,.39)
	var pot:=foot+X*1.116+Z*.069
	f.turned(pot,[Vector2(.213,.0),Vector2(.274,.081),Vector2(.323,.589),Vector2(.351,.614),
		Vector2(.351,.684),Vector2(.282,.684),Vector2(.275,.592),Vector2(0,.592)],16)
	for i in (16 if near else 8):
		var turn:=Basis(Y,i*2.4)*Basis(Z,.193+.27*(i%4))
		var length:=.341+.044*(i%7)
		f.paint(Color("587643").darkened((i%3)*.102),.73)
		f.ball(pot+Y*.586+turn.y*length*.69,Vector3(.066,length*.636,.023),6,4,turn)
	if near:
		f.paint(DYES[1],.75,0.,0.,3)
		f.soft_box(foot+Y*.496-X*.94,Vector3(.47,.055,.455),.022)
		Goods.cup_mark(f,foot+Y*.471+X*.28,.072,.68)

static func loading(f:F,near:bool):
	# Open porter platform. The shafts of the adjoining handcart face
	# away from the stacked chests and the single open picking end.
	var foot:=Y*.052
	for side:float in S:
		_wood(f,foot+Z*side*.62+Y*.089,Vector3(3.53,.178,.184),BARK,near)
	for j in 10:
		_wood(f,foot+X*(j-4.5)*.36+Y*.209,Vector3(.351,.061,1.77),OAK.lightened(.05*(j%3)),false)
	var deck:=foot+Y*.24
	for j in 5:
		var upper:=j>2
		var x:float=(j-3.63)*1.024 if upper else (j-1)*1.1
		var p:=deck+Vector3(x,.631 if upper else 0.,-.321+.093*(j%3))
		var w:=.89 if upper else 1.04
		_wood(f,p+Y*.315,Vector3(w,.629,.953),OAK.darkened(.056*(j%4)),near)
		for side:float in S:
			f.paint(BARK,.72,0.,0.,1)
			f.box(p+Y*(.315+side*.25),Vector3(w+.023,.091,.997))
			f.paint(GILT if upper else PATINA,.51,.56)
			f.box(p+Y*.315+X*side*(w*.5-.126),Vector3(.065,.633,1.01))
			if near:
				for k:float in S:
					f.ball(p+Y*(.315+.25*k)+X*side*(w*.5-.126)+Z*.507,Vector3(.016,.016,.011),7,4)
		if near:
			f.paint(FLAX,.77,0.,0.,3)
			f.box(p+Y*.298+Z*.477,Vector3(.228,.241,.009))
			f.paint(DYES[0],.72,0.,0.,3)
			f.box(p+Y*.268+Z*.484,Vector3(.119,.119,.008),Basis(Z,PI*.25))
	for s:float in S:
		var leg:=foot+X*s*1.714-Z*.799
		f.paint(BARK,.7,0.,0.,1)
		f.rod(leg,leg+Y*2.748,.078,.061,9)
		f.rod(leg+Y*1.988,leg+Y*2.614-X*s*.612,.042,.042,7)
		f.paint(PATINA,.52,.55)
		f.rod(leg,leg+Y*.28,.093,.089,9)
	_wood(f,foot+Y*2.624-Z*.799,Vector3(3.91,.117,.114),OAK,near)
	if near:
		for i in 4:
			f.paint(FLAX,.79,0.,0.,19)
			f.ring(foot+X*(.92+i*.06)+Y*2.24-Z*.79,X,.49-i*.023,.025,18,5)
		for i in 3:
			var sack:=deck+X*(i-1)*.803+Z*.553
			f.paint(FLAX.darkened(.053*i),.83,0.,0.,3)
			f.ball(sack+Y*.227,Vector3(.365,.23,.254),13,8)
			f.ball(sack+Y*.481,Vector3(.112,.057,.081),9,5)
			f.paint(BARK,.84,0.,0.,19)
			f.ring(sack+Y*.414,Y,.096,.021,10,4)

static func tea(f:F,near:bool):
	var foot:=Y*.052
	_trestle(f,foot,1.43,.726,.932,near)
	for s:float in S:
		_trestle(f,foot+X*s*.999+Z*s*.143,.458,.376,.463,near)
	if near:
		Goods.tea(f,foot+Y*.726+X*.102)
		Goods.runner(f,foot+Y*.726-X*.458+Z*.469,3,.371)
	var base:=foot-Z*.617
	f.paint(PATINA,.49,.31)
	f.rod(base,base+Y*.142,.207,.166,10)
	f.paint(REED,.67,0.,0.,1)
	f.rod(base,base+Y*2.973,.046,.039,10)
	var peak:=base+Y*2.813
	var count:=24 if near else 12
	for i in count:
		var a:=Basis(Y,TAU*i/count).x
		var d:=Basis(Y,TAU*(i+1)/count).x
		var eave:=peak+a*1.647-Y*.436
		f.paint(REED,.62,0.,0.,1)
		f.rod(peak-Y*.037,eave-Y*.035,.017,.014,6)
		if near:f.rod(peak-Y*.592,peak+a*.86-Y*.268,.012,.013,5)
		f.paint(Color("bc6741").lightened(.05*(i%3)),.81,0.,0.,3)
		# The paper canopy has a crease at each reed and a softer mid-span.
		for ring in 3:
			var k:=f._pos.size()
			for radial:int in [ring,ring+1]:
				var t:=radial/3.
				for step in 3:
					var dir:=a.lerp(d,step*.5)
					var point:=peak+dir*(.042+1.605*t)-Y*(.436*t+.034*t*(step%2))
					f._v(point,(Y+dir*.27).normalized(),Vector2(point.x,point.z),Vector2.ONE)
			for step in 2:
				var j:=k+step
				f._idx.append_array(PackedInt32Array([j,j+1,j+3,j+1,j+4,j+3]))
		f.paint(DYES[0],.77,0.,0.,3)
		f.rod(eave,eave+(d-a)*1.647,.024,.023,5)
	f.paint(GILT,.39,.5)
	f.rod(peak-Y*.035,peak+Y*.182,.082,.046,10)

static func silk(f:F,near:bool):
	var foot:=Y*.052
	_trestle(f,foot+Z*.154,3.99,.778,.953,near)
	for s:float in S:
		var post:=foot+X*s*1.835-Z*.546
		_wood(f,post+Y*1.687,Vector3(.128,3.374,.128),BARK,near)
		_wood(f,post+Y*3.248+Z*.55,Vector3(.113,.097,1.36),OAK,near)
		f.paint(PATINA,.51,.44)
		f.rod(post,post+Y*.32,.117,.112,10)
		f.paint(REED,.72,0.,0.,1)
		f.rod(post+Y*2.46,post+Y*3.209+Z*.868,.041,.035,8)
	_wood(f,foot+Y*3.213-Z*.548,Vector3(4.44,.156,.136),OAK,near)
	_wood(f,foot+Y*3.23+Z*.585,Vector3(4.26,.11,.114),BARK,near)
	# Cloth hangs from separate bamboo bobbins. Reserve a metric chart for
	# the weave and an independent 0..1 chart for the printed patterns.
	var rows:=10 if near else 4
	var cols:=12 if near else 4
	for j in 4:
		var top:=foot+Y*3.091+X*(j-1.5)*.823-Z*.514
		f.paint(REED,.65,0.,0.,1)
		f.rod(top-X*.421,top+X*.421,.049,.049,9)
		f.paint(DYES[j],.66,0.,0.,3)
		for r in rows+1:
			var t:=float(r)/rows
			for i in cols+1:
				var u:=float(i)/cols
				var angle:=u*TAU*2.+.43*j+t*.84
				var p:=top+Vector3((u-.5)*.749,-t*(1.88+.12*sin(j*3.6))-.037*sin(PI*u),
					.086+.033*cos(angle)+.054*sin(2.*t+j))
				var n:=Vector3(.55*sin(angle),0.,1.).normalized()
				var k:=f._pos.size()
				f._v(p,n,Vector2(p.x,p.y),Vector2(12.+2.*j+u,t))
				if i and r:
					var a:=k-cols-2
					f._idx.append_array(PackedInt32Array([a,a+1,k,a,k,k-1]))
	if not near:return
	for i in 4:
		for j in (3 if i==0 else (2 if i==3 else 1)):
			var bolt:=foot+Vector3(.847*(i-1.5),.902+.224*j,.186+.036*sin(i+j))
			f.paint(REED,.67,0.,0.,1)
			f.rod(bolt-X*.41,bolt+X*.41,.056,.058,9)
			f.paint(DYES[(i+j)%5],.69,0.,0.,3)
			f.rod(bolt-X*.337,bolt+X*.337,.115,.115,16)
			for s:float in S:
				f.paint(FLAX,.72,0.,0.,19)
				f.ring(bolt+X*s*.213,X,.114,.008,14,4)
		Goods.runner(f,foot+Y*.78+X*.847*(i-1.5)+Z*.633,i,.504)
