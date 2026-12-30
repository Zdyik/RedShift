extends RefCounted
## The four trades share a structural bay. Local +Z faces the queue.
const F=preload("res://scripts/relay_forge.gd")
const S=preload("res://scripts/street_goods.gd")
const P=S.Print
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const INK:=Color("162432")
const BRASS:=Color("bd844d")
const PALE:=Color("ecc283")
const STEEL:=Color("9eabad")
const DARK:=Color("482823")
const OAK:=Color("98502d")
const IVORY:=Color("f4ddb0")
const CLOTH:=Vector2(999.,996.)
const LACQUER:=[Color("144556"),Color("813322"),Color("70213d"),Color("344444")]
const CANVAS:=[Color("276774"),Color("cc642e"),Color("952943"),Color("4c7262")]
const BULBS:=[Color("acdeef"),Color("ffb359"),Color("ffa879"),Color("ffda8a")]

static func _patch(f:F,k:int,stride:int):
	var a:=k-stride-1
	f._idx.append_array(PackedInt32Array([a,a+1,k-1,k-1,a+1,k]))

# Canvas is cut to the sloping frame. Creases start tight at the rail and
# open into a curved hem. The two sides share the same seam positions.
static func _hem(u:float,v:float,style:int) -> Vector3:
	var a:=TAU*u
	var dip:=.5-.5*cos(a)
	var y:float=2.53-(.236+dip*(.103 if style!=3 else .052))*v
	var flap:=.039*sin(2.*a+.48*style)+.024*cos(a)
	return Vector3((u-.5)*.55,y,.699+flap*(.19+.81*v)+v*v*.028)

static func _skirt(f:F,k:int):
	for j in 8:
		var dye:Color=CANVAS[k] if j%2==0 else IVORY.darkened(.076)
		var centre:=X*(j-3.5)*.55
		var edge:=[]
		for side in [1.,-1.]:
			f.paint(dye,.86)
			for i in 11:
				var u:float=i*.1 if side>0. else 1.-i*.1
				for row in 4:
					var v:=1.-row/3.
					var p:=_hem(u,v,k)
					var a:=_hem(u+.005,v,k)-_hem(u-.005,v,k)
					var b:=_hem(u,v-.005,k)-_hem(u,v+.005,k)
					f._v(centre+p+Z*.002*side,a.cross(b).normalized()*side,Vector2(p.x,p.y),CLOTH)
					if row and i:_patch(f,f._pos.size()-1,4)
					if side>0. and row==0:edge.append(centre+p)
		f.paint(PALE,.62,.16)
		f.pipe(edge,.0102,5)
		# The roof cloth is supported at the quarter points along the run.
		for side in [1.,-1.]:
			f.paint(dye,.83)
			for i in 4:
				var x:float=(i/3.-.5)*.55*side
				for a in 9:
					var t:=a/8.
					var y:float=2.535+.403*t-.048*absf(sin(TAU*t))-.019*sin(i*PI/3.)
					var n:=Vector3(.091*cos(i*PI/3.),1.,.112-.084*cos(TAU*t)*signf(sin(TAU*t)))
					var z:=.703-3.58*t
					f._v(centre+Vector3(x,y+side*.005,z),n.normalized()*side,Vector2(x,z),CLOTH)
					if i and a:_patch(f,f._pos.size()-1,9)

static func bay(f:F,x:float,k:int,sign_cell:int,cells:Vector2):
	var initial:=f.at
	f.at*=Transform3D(Basis.IDENTITY,X*x)
	_skirt(f,k)
	_goods_in(f,k,sign_cell,cells)
	# No diagonal strut crosses the standing space between the posts.
	for s:float in [-1.,1.]:
		var post:=X*s*2.
		f.paint(INK,.31,.42)
		f.rod(post,post+Y*2.61,.057,-1.,10)
		f.rod(post-Z*2.6,post+Y*2.9-Z*2.6,.061,-1.,10)
		f.rod(post+Y*2.026,post+Y*2.465+Z*.604,.034,-1.,8)
		f.rod(post+Y*2.117,post+Y*2.817-Z*2.61,.031,-1.,8)
		f.bevel(post+Y*.152,Vector3(.197,.304,.185))
		f.paint(BRASS,.34,.64)
		for h in [.273,.89,2.08,2.421]:
			f.rod(post+Y*h,post+Y*(h+.058),.076,-1.,10)
		f.rod(post+Y*2.485+Z*.708,post+Y*2.886-Z*2.82,.032,-1.,7)
		# Thin channel around the existing artwork, never over the lettering.
		var b:=Basis(X,-.06)
		var board:=Vector3(0,3.45,.2)
		f.box(board+b.x*1.232*s,Vector3(.051,1.324,.061),b)
		f.box(board+b.y*.63*s,Vector3(2.44,.045,.061),b)
		f.paint(LACQUER[k],.36,.29)
		f.box(board+X*s*1.524-Y*.164-Z*.091,Vector3(.53,.883,.14))
		for j in 6:
			f.paint(BRASS,.42,.45)
			f.box(board+X*s*1.533+Y*(j*.119-.443),Vector3(.441,.043,.05),Basis(X,.21))
	f.paint(INK,.33,.53)
	for p in [Vector3(0,2.509,.688),Vector3(0,2.65,-1.092),Vector3(0,2.843,-2.69)]:
		f.rod(p-X*2.17,p+X*2.17,.045,-1.,10)
	# The lanterns hang from a rigid crossbar. A backboard closes the
	# stockroom, with an open slot between it and the return shelf.
	f.rod(Vector3(-2.,2.548,-.3),Vector3(2.,2.548,-.3),.038,-1.,8)
	f.paint(DARK,.56,0.,0.,F.TIMBER)
	f.bevel(Vector3(0,1.422,-2.774),Vector3(3.94,2.825,.117))
	f.paint(LACQUER[k],.49,.16)
	f.box(Vector3(0,1.927,-2.689),Vector3(3.76,1.577,.083))
	f.paint(INK,.36,.61)
	f.box(Vector3(0,2.666,-2.398),Vector3(3.852,.151,.546))
	f.paint(BULBS[k],.36,.07,2.47)
	f.box(Vector3(0,2.583,-2.258),Vector3(3.612,.025,.089))
	f.paint(OAK,.52,0.,0.,F.TIMBER)
	for j in 2:
		f.box(Vector3(0,.297+j*.55,-2.407),Vector3(3.802,.545,.411))
		f.paint(BRASS,.35,.68)
		f.box(Vector3(0,.306+j*.55,-2.188),Vector3(.394,.042,.049))
		f.paint(OAK,.52,0.,0.,F.TIMBER)
	# Individual hardware for the refrigerated case, the fruit stand,
	# the draper's brass rule and the refurbished electronics bench.
	f.paint(LACQUER[k],.29,.33)
	f.bevel(Vector3(0,.16,.141),Vector3(3.793,.132,.046))
	f.bevel(Vector3(0,.788,.141),Vector3(3.795,.098,.044))
	f.paint(BRASS,.33,.67)
	f.box(Vector3(0,.735,.163),Vector3(3.818,.017,.015))
	for s in [-1.,1.]:
		f.box(Vector3(1.83*s,.457,.15),Vector3(.068,.763,.06))
	f.at=initial

static func rigging(f:F):
	# Cable clamps and a sagging insulated lead keep every bulb attached.
	for k in 4:
		var x:=-6.6+4.4*k
		var wire:=[]
		for j in 17:
			var t:=j/16.
			var p:=Vector3(x-2.2+4.4*t,3.01-.258*4.*t*(1.-t),.805)
			wire.append(p)
			if j%2==0:continue
			f.paint(INK,.31,.42)
			f.rod(p+Y*.021,p-Y*.049,.025,-1.,8)
			f.paint(PALE,.3,.48)
			f.rod(p-Y*.039,p-Y*.059,.028,-1.,8)
			f.paint(BULBS[k],.32,0.,2.34)
			f.ball(p-Y*.087,Vector3(.037,.049,.037),8,5)
		f.paint(INK,.58,.15)
		f.pipe(wire,.013,5)
		for a in ([-2.2,2.2] if k==3 else [-2.2]):
			var tip:=Vector3(x+a,3.012,.809)
			var base:=Vector3(x+a+(.2 if a<0. else -.2),2.49,.695)
			f.paint(BRASS,.37,.52)
			f.rod(base,tip,.021,-1.,8)
			f.rod(tip,base-Z*.337,.018,-1.,8)
			f.ball(tip,Vector3.ONE*.033,8,4)

# Close fittings occupy one separate batch shared between all five rows.
static func fittings(f:F):
	for k in 4:
		f.at=Transform3D(Basis.IDENTITY,X*(-6.6+k*4.4))
		for h in [.192,.759]:
			for x in [-1.83,1.83]:
				var screw:=Vector3(x,h,.188)
				f.paint(PALE,.35,.66)
				f.rod(screw-Z*.011,screw+Z*.008,.018,-1.,6)
		match k:
			0:_cold_case(f)
			1:_fruiter(f)
			2:_draper(f)
			3:_repair(f)
	f.at=Transform3D.IDENTITY

static func _dial(f:F,p:Vector3,r:float,normal:Basis,hue:Color,needle:float):
	var old:=f.at
	f.at*=Transform3D(normal,p)
	f.paint(INK,.36,.42)
	f.rod(-Z*.052,Z*.006,r*1.16,r*1.06,32)
	f.paint(hue,.32,.06,.37)
	f.rod(Z*.006,Z*.012,r,-1.,30)
	f.paint(PALE,.26,.64)
	f.ring(Z*.012,Z,r*1.04,r*.066,32,5)
	for i in 29:
		var tr:=Basis(Z,-2.28+i*4.56/28.)
		f.paint(Color("c83e20") if i<6 else INK,.39,.12)
		f.box(tr.y*r*.834+Z*.014,Vector3(.008,r*(.181 if i%4==0 else .079),.006),tr)
	f.paint(Color("eb552c"),.31,.26)
	var pin:=Basis(Z,needle)
	f.rod(Z*.023-pin.y*.029,Z*.023+pin.y*r*.79,.014,.003,7)
	f.paint(BRASS,.26,.69)
	f.rod(Z*.019,Z*.04,r*.126,-1.,12)
	f.at=old

static func _cold_case(f:F):
	# Chilled plinth below the three existing ice trays.
	for j in 3:
		var p:=Vector3((j-1)*1.154,.464,.161)
		f.paint(STEEL,.31,.71)
		f.bevel(p,Vector3(1.115,.439,.071),Basis.IDENTITY,.021)
		f.paint(INK,.39,.45)
		f.bevel(p+Z*.037,Vector3(1.05,.378,.031),Basis.IDENTITY,.01)
		f.paint(Color("88dfee"),.32,.22,1.58)
		f.box(p+Y*.14+Z*.055,Vector3(.954,.017,.01))
		if j==1:
			P.display(f,12,p+Z*.057,.724,.258)
		else:
			for m in 4:
				f.paint(STEEL,.31,.74)
				f.box(p+Vector3(0,.082-.063*m,.057),Vector3(.931,.027,.034),Basis(X,.38))
	f.paint(STEEL,.28,.72)
	for x in [-1.725,-.572,.572,1.725]:
		f.rod(Vector3(x,.255,.221),Vector3(x,.667,.221),.012,-1.,7)
	# Ribbed refrigeration unit on the back wall, a pressure dial and cold lines.
	f.paint(INK,.42,.36)
	f.bevel(Vector3(.82,2.061,-2.413),Vector3(1.872,.876,.433))
	for j in 15:
		f.paint(STEEL,.29,.69)
		f.box(Vector3(.32+j*.088,2.091,-2.18),Vector3(.038,.597,.106),Basis(Y,.35))
	_dial(f,Vector3(.034,2.01,-2.162),.195,Basis.IDENTITY,BULBS[0],-.67)
	for h in [1.87,2.016,2.162]:
		f.paint(BRASS,.31,.67)
		f.pipe([Vector3(-1.774,h-.19,-2.488),Vector3(-1.774,h-.065,-2.488),
			Vector3(-1.688,h,-2.488),Vector3(-.083,h,-2.488)],.028,8)
		for x in [-1.29,-.32]:
			f.paint(STEEL,.25,.61)
			f.rod(Vector3(x,h,-2.488),Vector3(x+.053,h,-2.488),.036,-1.,8)
	# Suspended market scale on the outer side of the bay.
	var scale:=Vector3(-1.62,2.107,.071)
	f.paint(BRASS,.3,.69)
	f.rod(scale+Y*.192-Z*.022,scale+Y*.449-Z*.022,.016,-1.,8)
	f.rod(scale+Y*.189-Z*.022,scale+Y*.226-Z*.022,.04,.025,10)
	_dial(f,scale,.18,Basis.IDENTITY,IVORY,1.02)
	var bowl:=scale-Y*.626
	f.paint(STEEL,.29,.65)
	f.turned(bowl,[Vector2(.112,0),Vector2(.192,.025),Vector2(.252,.081),Vector2(.271,.109)],24)
	f.turned(bowl,[Vector2(.014,.009),Vector2(.11,.009),Vector2(.194,.036),Vector2(.261,.11)],24,Basis.IDENTITY,true)
	f.ring(bowl+Y*.108,Y,.267,.01,24,5)
	for j in 3:
		f.rod(bowl+Y*.11+Basis(Y,j*TAU/3.).z*.262,scale-Y*.193-Z*.016,.005,-1.,5)

static func _crate(f:F,p:Vector3,w:float,h:float,tint:Color):
	f.paint(tint.darkened(.48),.52,0.,0.,F.TIMBER)
	f.box(p,Vector3(w,h,.099))
	for j in 3:
		f.paint(tint.lightened(.035*j),.54,0.,0.,F.TIMBER)
		f.box(p+Y*(j-1)*h*.305+Z*.062,Vector3(w-.018,h*.27,.029))
	for s:float in [-1.,1.]:
		f.paint(tint,.49,0.,0.,F.TIMBER)
		f.box(p+X*s*(w*.5-.061)+Z*.081,Vector3(.078,h,.036))
		f.paint(BRASS,.37,.43)
		for h0:float in [-.35,.35]:
			var pin:=p+X*s*(w*.5-.061)+Z*.099+Y*h0*h
			f.rod(pin,pin+Z*.009,.013,-1.,7)
	f.paint(DARK,.79)
	f.bevel(p+Z*.08+Y*h*.306,Vector3(w*.33,.054,.015),Basis.IDENTITY,.007)

static func _fruiter(f:F):
	for j in 4:
		var p:=Vector3((j-1.5)*.876,.471,.164)
		_crate(f,p,.853,.439,OAK)
		P.face(f,[24,29,25,30][j],p+Z*.091-Y*.054,.294,.244)
	# Botanical plate wall over the potted seedlings.
	for j in 5:
		var at:=Vector3((j-2)*.673,2.168,-2.562)
		f.paint(OAK,.46,.07,0.,F.TIMBER)
		f.bevel(at,Vector3(.614,.659,.162),Basis.IDENTITY,.016)
		f.paint(BRASS,.37,.67)
		f.box(at+Z*.084,Vector3(.565,.61,.023))
		P.face(f,[1,6,2,4,0][j],at+Z*.099,.532,.568)
	# Baskets are pulled up above the two ends, leaving the centre clear.
	for s:float in [-1.,1.]:
		var c:=Vector3(s*1.611,1.686+.088*s,-.407)
		f.paint(OAK,.51,.03)
		f.rod(c,c+Y*.197,.135,.241,20)
		for j in 7:
			f.paint(PALE.darkened(.046*(j%3)),.56)
			f.ring(c+Y*(.012+j*.031),Y,.15+j*.017,.014,20,4)
		for j in 12:
			var n:=Basis(Y,j*PI/6.).z
			f.paint(BRASS,.45,.19)
			f.rod(c+n*.151,c+Y*.206+n*.253,.011,-1.,6)
			if j%4==0:f.rod(c+Y*.191+n*.252,Vector3(c.x,2.539,c.z),.008,-1.,6)
			f.paint(Color("43753e").lightened(.053*(j%4)),.52)
			var b:=Basis(Y,j*PI/6.)*Basis(X,.56+.31*sin(j*1.452))
			f.ball(c+n*.218+Y*(.251+.019*cos(j)),Vector3(.048,.012,.118),7,4,b)
		for j in 7:
			var p:=c+Y*(.246 if j<6 else .319)+Basis(Y,j*PI/3.).z*(.133 if j<6 else 0.)
			f.paint(Color("f6a129") if s>0. else Color("c33527"),.42)
			f.ball(p,Vector3(.069,.071,.068),10,6)
			f.paint(DARK,.71)
			f.rod(p+Y*.064,p+Y*.084+X*.012,.005,-1.,5)

static func _draper(f:F):
	# A stamped measuring rail below the bolts. Samples fall from a
	# second rod so their edges stay clear of the merchandise on top.
	f.paint(PALE,.31,.55)
	f.box(Vector3(0,.834,.172),Vector3(3.596,.061,.024))
	f.paint(INK,.48)
	for j in 145:
		var h:=.041 if j%4==0 else .02
		f.box(Vector3((j-72)*.0245,.863-h*.5,.186),Vector3(.005,h,.006))
	f.paint(BRASS,.31,.56)
	f.rod(Vector3(-1.795,.69,.224),Vector3(1.795,.69,.224),.023,-1.,10)
	for x in [-1.764,0.,1.764]:
		f.rod(Vector3(x,.69,.136),Vector3(x,.69,.226),.037,-1.,9)
	for i in 6:
		var x:=(i-2.5)*.537
		var bottom:=.174+.037*sin(1.91*i)
		var old:=f.at
		f.at*=Transform3D(Basis.IDENTITY,X*x)
		for a in [-.183,.183]:
			f.paint(PALE,.32,.61)
			f.ring(Vector3(a,.678,.226),X,.039,.008,10,5)
		var fringe:=[]
		for u0 in 17:
			var u:=u0/16.
			var angle:=u*TAU*2.
			for v0 in 5:
				var v:=v0/4.
				var p:=Vector3((u-.5)*.492,lerpf(bottom+.026*sin(angle+.7),.66,v),
					.231+(.018-.009*v)*cos(angle))
				f.paint(IVORY,.82)
				P._point(f,p,Vector3(.424*sin(angle),0,1).normalized(),48+(i*3+1)%8,u,v)
				if u0 and v0:_patch(f,f._pos.size()-1,5)
				if v0==0:fringe.append(p)
		f.paint(IVORY if i%2 else PALE,.87)
		for index in fringe.size():
			var end:Vector3=fringe[index]
			f.rod(end,end-Y*(.052+.013*sin(index*3.)),.006,.004,4)
		f.at=old
	# Spools at the side of the measuring bench.
	for s:float in [-1.,1.]:
		var rack:=Vector3(s*1.882,1.643,-.495)
		f.paint(BRASS,.32,.62)
		f.rod(rack-Y*.74,rack+Y*.428,.017,-1.,8)
		for j in 4:
			var at:=rack+Y*(j*.212-.514)
			f.paint(DARK,.45,.07,0.,F.TIMBER)
			f.rod(at-Y*.072,at-Y*.06,.102,-1.,12)
			f.rod(at+Y*.061,at+Y*.074,.102,-1.,12)
			f.paint(CANVAS[j],.82)
			f.pivot=CLOTH
			f.rod(at-Y*.061,at+Y*.061,.085,-1.,16)
			f.pivot=Vector2.INF

static func _repair(f:F):
	for j in 3:
		var c:=Vector3((j-1)*1.138,.467,.188)
		f.paint(INK,.38,.34)
		f.bevel(c,Vector3(1.106,.485,.092),Basis.IDENTITY,.021)
		for i in 3:
			var a:=c+Y*(i-1)*.147+Z*.055
			f.paint(Color("506164"),.39,.34)
			f.bevel(a,Vector3(1.054,.126,.029),Basis.IDENTITY,.011)
			f.paint(BRASS,.38,.64)
			f.box(a+Z*.034,Vector3(.255,.048,.043))
			P.face(f,32+i+j*2,a+Z*.017-X*.362,.199,.114)
			f.paint(BULBS[3],.42,.03,1.02)
			f.box(a+Z*.018+X*.424,Vector3(.05,.014,.005))
	# A reel-to-reel test deck, meter bridge and a rack of patch cords.
	var deck:=Vector3(-.714,2.063,-2.409)
	f.paint(DARK,.38,.11,0.,F.TIMBER)
	f.bevel(deck,Vector3(1.93,.898,.424))
	f.paint(STEEL,.32,.67)
	f.bevel(deck+Z*.221,Vector3(1.831,.81,.038))
	f.paint(INK,.31,.67)
	f.box(deck+Z*.245-Y*.253,Vector3(1.738,.141,.024))
	for s:float in [-1.,1.]:
		var centre:=deck+X*s*.428+Y*.088+Z*.244
		f.paint(INK,.38,.4)
		f.rod(centre,centre+Z*.042,.319,-1.,26)
		f.paint(BRASS,.34,.71)
		f.rod(centre+Z*.031,centre+Z*.05,.249,-1.,24)
		f.paint(STEEL,.23,.74)
		f.ring(centre+Z*.061,Z,.311,.017,30,5)
		for j in 3:
			var turn:=Basis(Z,TAU*j/3.+s*.25)
			f.box(centre+turn.x*.162+Z*.061,Vector3(.319,.052,.017),turn)
		f.rod(centre+Z*.051,centre+Z*.093,.072,.064,14)
		f.paint(PALE,.26,.71)
		f.rod(centre+Z*.093,centre+Z*.112,.028,-1.,10)
	_dial(f,deck+Z*.247-Y*.018,.111,Basis.IDENTITY,IVORY,.73)
	for i in 9:
		f.paint(BULBS[i%4],.3,.36,.91)
		f.box(deck+Vector3((i-4)*.051,-.247,.264),Vector3(.022,.03,.014))
	for i in 4:
		var p:=Vector3(.505+.29*i,2.418,-2.39)
		f.paint(STEEL,.31,.73)
		f.rod(p-Z*.263,p+Z*.041,.024,-1.,8)
		f.paint([Color("c3532e"),INK,PALE,Color("4da69b")][i],.44,.11)
		for j in 3:
			f.ring(p-Y*.198+Z*(.022-.032*j),Z,.222-.017*j,.014,19,5)
		f.rod(p-Y*.189+X*.214,p-Y*.477+X*.197,.013,-1.,6)
		f.paint(BRASS,.33,.72)
		f.rod(p-Y*.477+X*.197,p-Y*.555+X*.195,.026,.022,7)

# A back lane runs behind these four shops. Shutters, cold-room
# intakes and the linen hatch all fit inside the original 3 m bay.
static func _goods_in(f:F,k:int,sign_cell:int,cells:Vector2):
	var original:=f.at
	f.at*=Transform3D(Basis(Y,PI),-Z*2.837)
	var width:=1.88 if k%2==0 else 2.16
	var x:=.38 if k%2==0 else -.37
	var c:=Vector3(x,1.302,.036)
	f.paint(INK,.4,.52)
	f.bevel(c,Vector3(width+.262,2.58,.07))
	f.paint(LACQUER[k],.39,.24)
	f.box(c+Z*.045,Vector3(width,2.377,.029))
	f.paint(BRASS,.33,.71)
	for s:float in [-1.,1.]:
		f.box(c+X*s*(width*.5+.057)+Z*.061,Vector3(.039,2.45,.048))
		f.box(c+X*s*(width*.5-.21)-Y*.861+Z*.099,Vector3(.192,.125,.037))
		f.box(Vector3(s*1.872,1.4,.059),Vector3(.079,2.742,.06))
	if k in [0,3]:
		for i in 20:
			f.paint(Color("56616c") if k==0 else Color("52615b"),.39,.49)
			f.box(c+Vector3(0,.11*i-1.019,.067),Vector3(width-.027,.092,.026),Basis(X,.123))
	else:
		for i in 17:
			f.paint(OAK.darkened(.22+.06*(i%3)),.49,.01,0.,F.TIMBER)
			f.box(c+Vector3((i-8)*.124,0,.068),Vector3(.115,2.278,.031))
	f.paint(INK,.4,.53)
	f.bevel(c+Y*.484+Z*.094,Vector3(1.408,.752,.059))
	f.paint(Color.WHITE,.34,0.,.61,F.ART)
	f.panel(c+Y*.484+Z*.126,Vector2(1.315,.6575),Basis.IDENTITY,sign_cell,cells)
	f.paint(BRASS,.41,.68)
	f.box(c-Y*.439+Z*.096,Vector3(width-.18,.105,.048))
	f.paint(INK,.35,.51)
	f.box(Vector3(0,2.66,.08),Vector3(3.863,.202,.152))
	f.paint(BULBS[k],.4,.18,1.58)
	f.box(Vector3(0,2.604,.156),Vector3(3.662,.022,.013))
	var module:=Vector3(-1.258 if x>0 else 1.325,1.357,.046)
	f.paint(INK,.42,.38)
	f.bevel(module,Vector3(.782,1.94,.092))
	f.paint(LACQUER[k],.32,.23)
	f.bevel(module+Z*.052,Vector3(.711,1.891,.039))
	if k==3 or k==0:
		for j in 10:
			f.paint(STEEL,.38,.71)
			f.box(module+Vector3(0,-.71+.106*j,.079),Vector3(.568,.069,.034),Basis(X,.26))
	else:
		for j in 4:
			f.paint(BRASS,.31,.56)
			f.box(module+Vector3(0,-.714+.253*j,.08),Vector3(.469,.048,.027))
	f.paint(INK,.3,.47)
	f.bevel(module+Y*.56+Z*.078,Vector3(.624,.441,.044))
	P.display(f,[12,6,4,14][k],module+Y*.561+Z*.102,.581,.369)
	for s:float in [-1.,1.]:
		var a:=Vector3(s*1.965,2.779,.021)
		f.paint(INK,.42,.41)
		f.rod(a-X*.228,a+X*.228,.041,-1.,7)
		f.paint(BRASS,.39,.71)
		f.rod(a-Y*2.734,a,.037,-1.,9)
	f.at=original
