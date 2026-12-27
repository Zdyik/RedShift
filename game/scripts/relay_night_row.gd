extends RefCounted
## Retail fittings on the two market rows. +Z is outwards. The fixed
## showcases sit against existing solid bays, clear of the door pockets.
const F = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const IRON := Color("23313a")
const COPPER := Color("ac6b3b")
const TIMBER := Color("9f5332")
const WICK := Color("ffca80")
const VERMILION := Color("e54119")
const INKS := [Color("98311d"),Color("0d535c"),Color("4f2743")]

const Print=preload("res://scripts/prop_print.gd")
const GLAZE:=[Color("e9e6d5"),Color("94b1a1"),Color("73251d"),Color("172f51"),Color("e7ce8b"),Color("d8bf9d")]
const GOLD:=Color("d6a257")
const LACQUER:=Color("573529")

# One continuous transfer, centred on the front. Place the sole join at
# the rear, under the lid return. Use the same 36 facets as the rim.
static func _transfer(f:F,c:Vector3,profile:Array,cell:int,phase:float):
	var total:float=profile[-1].y-profile[0].y
	var sheet:=Vector2(cell%4,cell/4)
	f.paint(Color.WHITE,.19)
	var k:=f._pos.size()
	for i in profile.size():
		var pt:Vector2=profile[i]
		var slope:Vector2=profile[mini(profile.size()-1,i+1)]-profile[maxi(0,i-1)]
		var v:float=(pt.y-profile[0].y)/total
		for j in 37:
			var u:=float(j)/36.
			var a:=(u-.5)*TAU+snappedf(phase,TAU/36.)
			var n:=Vector3(sin(a),0,cos(a))
			var uv:=(sheet+Vector2(.011+u*.978,.989-v*.978))*.25
			f._v(c+n*pt.x+Y*pt.y,(n*slope.y-Y*slope.x).normalized(),uv,Vector2(-11,993))
			if j==0 or i==0:continue
			var q:=k+i*37+j
			f._idx.append_array(PackedInt32Array([q-38,q-1,q-37,q-37,q-1,q]))

static func _vessel(f:F,c:Vector3,design:int,form:int,yaw:float):
	var body:Color=GLAZE[design]
	var foot:float=[.066,.081,.072][form]
	var lip:float=[.144,.113,.099][form]
	var h:float=[.166,.216,.264][form]
	var middle:float=[.121,.125,.116][form]
	var start:=foot+.024
	f.paint(body.darkened(.28),.24)
	f.pivot=Vector2(999,993)
	f.turned(c,[Vector2(foot-.012,0),Vector2(foot,.004),Vector2(foot,.018),
		Vector2(foot+.009,.021),Vector2(start,.034)],36)
	f.pivot=Vector2.INF
	_transfer(f,c,[Vector2(start,.034),Vector2(middle,h*.418),Vector2(middle+.01,h*.64),
		Vector2(lerpf(middle+.01,lip,.7),h*.857),Vector2(lip,h-.012)],design+9,yaw)
	f.pivot=Vector2(999,993)
	f.paint(body,.22)
	var top:float=h+[.047,.029,.045][form]
	f.turned(c,[Vector2(lip,h-.012),Vector2(lip+.002,h-.007),Vector2(lip,h-.003),
		Vector2(lip-.006,h),Vector2(lip-.015,h+.002)],36)
	f.turned(c,[Vector2(lip-.013,h+.001),Vector2(lip,h+.006),Vector2(lip-.002,h+.015),
		Vector2(lip*.82,lerpf(h+.015,top,.52)),Vector2(lip*.56,top-.003),Vector2(.026,top)],36)
	f.paint(body.darkened(.23),.27)
	f.turned(c,[Vector2(.028,top),Vector2(.021,top+.012),Vector2(.026,top+.021),
		Vector2(.036,top+.03),Vector2(.035,top+.036),Vector2(.029,top+.036),
		Vector2(.02,top+.02),Vector2(0,top+.018)],24)
	f.pivot=Vector2.INF
	f.paint(GOLD,.28,.83)
	for b in [Vector2(foot+.002,.016),Vector2(start,.034),Vector2(lip+.002,h-.009),Vector2(lip+.001,h+.008),Vector2(.036,top+.033)]:
		f.rod(c+Y*b.y,c+Y*(b.y+.003),b.x,-1.,36,false)
	f.paint(GLAZE[(design+1)%6],.25)
	f.rod(c+Y*(h-.002),c+Y*(h+.003),lip-.006,-1.,36,false)

static func _carton(f:F,c:Vector3,h:float,index:int):
	var cover:Color=[Color("235650"),Color("aa462a"),Color("bd8242"),Color("30374d"),Color("985537"),Color("45584b")][index]
	var tie:=Color("eac482") if index%2==0 else Color("912f25")
	var w:=.114+.006*(index%3)
	f.pivot=Vector2(999,996)
	f.paint(cover,.72)
	f.bevel(c+Y*h*.5,Vector3(w*2,h,.151),Basis.IDENTITY,.005)
	f.paint(cover.lightened(.094),.68)
	f.bevel(c+Y*(h-.012),Vector3(2*w+.008,.03,.16),Basis.IDENTITY,.004)
	f.paint(tie,.62)
	var x:=w-.017
	f.box(c+Vector3(x,h*.5,.079),Vector3(.018,h,.005))
	f.box(c+Vector3(x,h+.004,0),Vector3(.018,.003,.159))
	f.box(c+Vector3(0,h-.012,.082),Vector3(w*2+.008,.009,.002))
	f.pivot=Vector2.INF
	f.paint(GOLD,.33,.72)
	f.box(c+Vector3(0,h-.026,.081),Vector3(w*2+.008,.003,.001))
	f.box(c+Vector3(0,.008,.076),Vector3(w*2,.003,.002))
	f.paint(cover.darkened(.46),.64)
	f.box(c+Vector3(0,h-.03,.076),Vector3(w*2,.003,.001))
	# Rolled satin knot, two loops and tails, held with a foil seal.
	var knot:=c+Vector3(x,h-.026,.087)
	for s:float in [-1.,1.]:
		f.paint(tie,.49)
		var rot:=Basis(Z,s*.64)
		f.ring(knot+rot*X*(s*.014),Z,.012,.0028,11,4)
		f.box(knot+Vector3(s*.009,-.024,.001),Vector3(.009,.05,.003),Basis(Z,s*.4))
	f.paint(GOLD,.27,.72)
	f.rod(knot,knot+Z*.006,.009,-1.,14)
	Print.face(f,15+index,c+Vector3(-.012,h*.46,.0765),w*1.39,minf(h*.693,.193))

# Four separate drops carrying one continuous piece of embroidery. The menu
# hangs over the other two bays. Keep the front inside its 25 mm clearance.
static func _valance(f:F,style:int):
	for j in 4:
		var start:=f._pos.size()
		f.paint(Color.WHITE,.76)
		for k in 17:
			var u:=k/16.
			var a:=TAU*(u*2.+.179*j)
			var fold:=.009*sin(a)+.003*cos(a*2.)
			var slope:=(.009*cos(a)-.006*sin(2.*a))*2.*TAU/.497
			for v in [0.,1.]:
				var drop:=.529+sin(PI*u)*.008+.004*sin(7.19*j)
				var pt:=Vector3((j-2.5)*.51+(u-.5)*.497,2.747-v*drop,.241+fold)
				var normal:=Vector3(-slope,0,1).normalized()
				f._v(pt,normal,Vector2((j+u)*.25,v),Vector2(-12,style))
			if k>0:
				var q:=start+2*k
				f._idx.append_array(PackedInt32Array([q-2,q,q-1,q,q+1,q-1]))

static func window(f:F, style:int):
	var ink:Color=INKS[style]
	# Recessed walnut slats behind the lit shelves.
	f.paint(IRON,.42,.42)
	f.box(Vector3(0,1.59,.129),Vector3(3.366,3.16,.039))
	for j in 3:
		var x:float=(j-1)*1.06
		for bar in 9:
			f.paint(LACQUER.lightened(.048*(bar%3)),.59,0.,0.,F.TIMBER)
			f.box(Vector3(x+(bar-4)*.114,1.611,.165),Vector3(.111,2.10,.011))
		f.paint(ink.darkened(.61),.6)
		f.box(Vector3(x,1.61,.155),Vector3(1.03,2.12,.014))
	f.paint(TIMBER,.46,0.,0.,F.TIMBER)
	f.box(Vector3(0,.31,.191),Vector3(3.31,.56,.127))
	for s:float in [-1.,1.]:
		f.box(Vector3(s*1.628,1.62,.21),Vector3(.105,3.17,.144))
		f.box(Vector3(s*.53,1.56,.184),Vector3(.048,2.18,.032))
	for i in 16:
		f.box(Vector3((i-7.5)*.199,.302,.266),Vector3(.044,.46,.036))
	f.paint(COPPER,.32,.72)
	f.box(Vector3(0,.066,.276),Vector3(3.33,.094,.06))
	# Real shelf returns and a projecting service ledge. The case is
	# shallow enough to stay inside the walker's stand-off from the wall.
	for tier in 3:
		var y:=.61+tier*.531
		f.paint(IRON,.36,.52)
		f.box(Vector3(0,y-.025,.248),Vector3(3.24,.054,.21 if tier==0 else .174))
		f.paint(WICK,.42,.0,.87)
		f.box(Vector3(0,y-.05,.323),Vector3(3.13,.017,.018))
		f.paint(COPPER,.29,.69)
		f.bevel(Vector3(0,y-.02,.353),Vector3(3.213,.036,.018),Basis.IDENTITY,.004)
		f.paint(Color("9fb4a9"),.23,.08,0.,F.GLASS)
		f.box(Vector3(0,y-.003,.345),Vector3(3.21,.012,.043))
		for s:float in [-1.54,-.515,.515,1.54]:
			f.paint(COPPER,.36,.71)
			f.rod(Vector3(s,y-.163,.18),Vector3(s,y-.044,.307),.012,-1.,8)
			f.box(Vector3(s,y-.113,.19),Vector3(.046,.147,.013))
		for section in 3:
			var card:=Vector3((section-1)*1.026,y-.028,.371)
			f.paint(LACQUER,.41)
			f.bevel(card,Vector3(.161,.075,.012),Basis.IDENTITY,.002)
			Print.transfer(f,6+style,card+Z*.007,.151,.066)
		for j in 9:
			var c:=Vector3((j-4)*.342,y+.003,.256)
			var group:=int(j/3)+tier*2
			var h:=.259+.043*((group*3+j)%4)
			if style==0:
				_vessel(f,c+Z*.024,(j+tier*2)%6,(tier+j+j/3)%3,sin(tier*9.+j)*.32)
			elif style==1:
				preload("res://scripts/prop_cellar.gd").bottle(f,c,(tier*3+j)%8,.081,h,true,.141*sin(j*1.13+tier))
			else:
				_carton(f,c,h,(j+tier*2)%6)
	# Embroidered cloth under the transom, in front of its dark lining.
	f.paint(IRON,.37,.54)
	f.box(Vector3(0,2.94,.189),Vector3(3.29,.41,.124))
	f.paint(ink.darkened(.34),.75)
	f.box(Vector3(0,2.482,.206),Vector3(3.09,.528,.022))
	_valance(f,style)
	for j in 13:
		f.paint(WICK,.34,.0,1.37 if j%4 else .73)
		f.box(Vector3((j-6)*.235,2.944,.256),Vector3(.191,.245,.015))
	f.paint(COPPER,.32,.61)
	for y in [2.752,3.11]:f.box(Vector3(0,y,.247),Vector3(3.32,.052,.08))

static func hood(f:F):
	# Cantilevered eaves turn the corner. All outer fittings are above
	# head height. No freestanding posts across the route to the tram.
	f.paint(IRON,.37,.54)
	f.box(Vector3(0,3.51,.788),Vector3(3.392,.144,1.81),Basis(X,.151))
	f.box(Vector3(0,3.327,1.64),Vector3(3.394,.253,.162))
	f.paint(COPPER,.32,.58)
	for j in 7:
		f.box(Vector3((j-3)*.475,3.595,.788),Vector3(.055,.042,1.81),Basis(X,.151))
	for s:float in [-1.,1.]:
		var p:=X*(s*1.604)
		f.rod(p+Vector3(0,2.39,.115),p+Vector3(0,3.298,1.51),.053,-1.,7)
		f.rod(p+Vector3(0,3.30,.115),p+Vector3(0,3.298,1.59),.057,-1.,7)
	f.paint(WICK,.42,.0,2.75)
	f.box(Vector3(0,3.269,1.729),Vector3(3.31,.061,.028))
	# Curved brass spandrel with a line of light set into the lower lip.
	var prior:=Vector3(-1.623,2.619,1.522)
	for j in range(1,13):
		var a:=PI*j/12.
		var p:=Vector3(-1.623*cos(a),2.619+.534*sin(a),1.522)
		f.paint(COPPER,.36,.6)
		f.rod(prior,p,.072,-1.,7,false)
		f.rod(p,Vector3(p.x,3.289,p.z),.022,-1.,5,false)
		f.paint(VERMILION,.33,.0,2.64)
		f.rod(prior-Y*.067,p-Y*.067,.032,-1.,6,false)
		prior=p
	# A suspended ribbed paper shade at alternating brass joints.
	var at:=Vector3(-1.196,2.716,1.186)
	f.paint(IRON,.51,.36)
	f.rod(at+Y*.21,at+Y*.59,.019,-1.,6)
	f.paint(Color("ff983f"),.61,.0,2.05)
	f.turned(at,[Vector2(.095,-.265),Vector2(.171,-.206),Vector2(.189,0),Vector2(.171,.206),Vector2(.095,.265)],12)
	f.paint(Color("622618"),.55,.21)
	for s:float in [-1.,1.]:
		f.rod(at+Y*.244*s,at+Y*.288*s,.109,-1.,9)
		f.ring(at+Y*.158*s,Y,.181,.009,12,4)

static func gallery(f:F):
	# One illuminated roof monitor over the existing four market stalls.
	# The two end supports are inside the original stall footprint.
	for side:float in [-1.,1.]:
		var x:=side*8.61
		f.paint(IRON,.4,.42)
		f.box(Vector3(x,2.16,-1.89),Vector3(.259,4.32,.32))
		f.rod(Vector3(x,2.71,-1.89),Vector3(x,4.28,.02),.107,-1.,8)
		f.paint(TIMBER,.53,.0,.0,F.TIMBER)
		f.box(Vector3(x,4.32,-1.07),Vector3(.278,.292,2.54))
		f.paint(COPPER,.39,.5)
		f.rod(Vector3(side*2.13,4.22,-.41),Vector3(side*2.13,6.86,-.41),.112,-1.,8)
		f.rod(Vector3(side*2.13,6.4,-.41),Vector3(side*.49,4.29,-.41),.072,-1.,7)
	for j in 24:
		var x:float=(j-11.5)*.76
		var y:=4.53+1.86*exp(-x*x*.048)+.62*pow(absf(x)*.11,6.)
		var slope:float=-.17856*x*exp(-x*x*.048)+.4092*signf(x)*pow(absf(x)*.11,5.)
		var turn:=Basis(Z,atan(slope))
		var p:=Vector3(x,y+.287,-1.06)
		f.paint(IRON,.32,.54)
		f.box(p,Vector3(.876,.248,3.14),turn)
		f.box(Vector3(x,(y+4.24)*.5,-.22),Vector3(.751,y-4.16,.32))
		f.paint(COPPER,.35,.63)
		f.box(p+Y*.136,Vector3(.073,.117,3.23),turn)
		f.paint(WICK,.33,0.,2.58)
		f.box(p+Z*.522*3.,Vector3(.827,.084,.103),turn)
		if absf(x)>2.25:
			f.paint(Color("f76426"),.37,.0,1.35)
			f.box(Vector3(x,(y+4.32)*.5,-.026),Vector3(.623,y-4.345,.035))
			f.paint(COPPER,.35,.53)
			f.box(Vector3(x,(y+4.32)*.5,.007),Vector3(.045,y-4.34,.05))
	f.paint(TIMBER,.53,.0,.0,F.TIMBER)
	f.box(Vector3(0,4.223,-.062),Vector3(17.84,.194,.47))
	f.paint(WICK,.33,.0,1.81)
	f.box(Vector3(0,4.178,.186),Vector3(17.67,.076,.032))
