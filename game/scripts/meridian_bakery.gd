extends RefCounted
## Static, full-size bakery fittings in the garden cafe's coordinate system.
const F=preload("res://scripts/relay_forge.gd")
const Coals=preload("res://scripts/relay_coals.gd")
const Print=preload("res://scripts/prop_print.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const BRASS:=Color("c6914d")
const OAK:=Color("945736")
const TEAL:=Color("1f4d47")
const CREAM:=Color("efe0bc")
const DARK:=Color("241f1d")
const STEEL:=Color("b1b6b3")
const LINEN:=Vector2(999,996)
const CLAY:=Vector2(999,989)
const FIRECLAY:=Vector2(999,987)
const GLAZE:=Vector2(999,993)
const CRUST:=Vector2(999,991)
const TOP:=1.165
const OVEN_FACE:=Vector3(4.6,1.334,-3.58)

# Two adjacent sections of a swept pastry share the cross-section seam.
static func _stitch(f:F,k:int,step:int):
	for j in step-1:
		var q:=k+j
		f._idx.append_array(PackedInt32Array([q,q+step,q+1,q+1,q+step,q+step+1]))

# Recover the normals from the actual cut and rolled profiles. Both ends
# of each circular section share a normal across the texture seam.
static func _bake_normals(f:F,k:int,rows:int,steps:int):
	var stride:=steps+1
	for i in range(1,rows-1):
		var start:=k+i*stride
		for j in stride:
			var u:=f._pos[start+j+stride]-f._pos[start+j-stride]
			var v:=f._pos[start+(j+1)%steps]-f._pos[start+(j+steps-1)%steps]
			var n:=v.cross(u)
			if n.length_squared()>1e-15:f._nor[start+j]=n.normalized()

# Cut the loaf before baking. Openings follow the curved crown, with a
# darker raised lip on one side of the score and pale, expanded crumb.
static func _loaf(f:F,p:Vector3,yaw:float,style:int):
	var rot:=Basis(Y,yaw)
	var length:float=[.22,.198,.173][style]
	var depth:float=[.104,.115,.121][style]
	var rise:=.080+.006*style
	var colour:Color=[Color("bd6529"),Color("9b4819"),Color("d2843e")][style]
	var k:=f._pos.size()
	for i in 49:
		var t:=(i-24)/24.
		var u:=sin(t*PI*.5)
		var w:=pow(maxf(.0001,1.-u*u),.38)
		for j in 27:
			var a:=(j-13)*PI/13.
			var x:=u*length+sin(a)*w*.036
			var d:=sin(a)*depth*w
			var cut:=absf(fposmod(u+.25,.5)-.25)
			var exposure:=(1.-smoothstep(.016,.145,cut))*(1.-smoothstep(.5,1.12,absf(a)))*(1.-smoothstep(.78,.98,absf(u)))
			var lip:=(1.-smoothstep(.0,.089,absf(cut-.132)))*(1.-smoothstep(.49,1.29,absf(a)))
			var uneven:=.003*sin(a*7.+u*13.+yaw)+.0016*cos(u*31.-a*5.)
			var height:=maxf(.0,rise*.71+cos(a)*(rise*w+uneven)+lip*.01-exposure*.018)
			var n:=Vector3(u*.58,cos(a)*w,sin(a)*w).normalized()
			var tone:=colour.lerp(Color("edb975"),exposure).darkened(.14*lip+.18*(1.-maxf(0.,cos(a))))
			f.paint(tone,.64)
			f._v(p+rot*Vector3(x,height,d),rot*n,Vector2(x,a*rise),CRUST)
		if i>0:_stitch(f,k+(i-1)*27,27)
	_bake_normals(f,k,49,26)
	# Some loaves are rolled in sesame before they go into the oven.
	if style!=1:
		for i in 97:
			var t:=sin(i*784.3+p.x)*.82
			var a:=cos(i*761.+p.z)*1.15
			if absf(fposmod(t+.25,.5)-.25)<.152:continue
			var j:=k+int(round(asin(t)*48./PI)+24)*27+int(round(a*13./PI)+13)
			f.paint(CREAM.darkened(.24*absf(t)),.73)
			f.ball(f.at.affine_inverse()*f._pos[j],Vector3(.004,.0015,.0021),5,3,rot*Basis(X,a)*Basis(Y,i*.54))

# Build laminated dough as a tapering crescent with a rolled seam.
static func _crescent(f:F,p:Vector3,yaw:float,scale_:float):
	var rot:=Basis(Y,yaw)
	var k:=f._pos.size()
	for i in 57:
		var t:=(i-28.)/28.
		var a:=t*(1.08+sin(p.x*6.)*.125)
		var phase:=fposmod(absf(t)*4.5-.68+.045*sin(t*8.+p.x),1.)
		var roll:=1.-smoothstep(.76,1.,phase)
		var r:=(.006+.042*pow(1.-t*t,1.13))*(.84+.16*roll)
		var bend:=Vector3(.121*sin(a),r*.62,.119*(1.-cos(a))-.027)
		var axis:=Vector3(-sin(a),0,cos(a))
		for j in 17:
			var b:=TAU*j/16.
			var n:=Y*cos(b)+axis*sin(b)
			var h:=r*(1.+.027*cos(8.*b+14.*t))
			var v:=bend+n*h
			v.y=maxf(v.y,0.)
			var crumb:=Color("90350c").lerp(Color("eb9f48"),clampf(.49*(1.-roll)+.32*absf(sin(b))+.26*phase,0.,1.))
			crumb=crumb.darkened(.29*(1.-smoothstep(.0,.029,v.y))+.07*cos(13.*t+7.*p.x))
			f.paint(crumb,.45)
			f._v(p+rot*v*scale_,rot*n,Vector2(t*.12,b*h),CRUST)
		if i>0:_stitch(f,k+(i-1)*17,17)
	_bake_normals(f,k,57,16)
	if sin(p.x*17.+p.z*2.)>.18:
		for i in 17:
			var a:=k+(13+(i*43)%29)*17+(i*79)%5
			f.paint(Color("e9bc78").darkened(.1*sin(i*54.)),.69)
			f.ball(f.at.affine_inverse()*f._pos[a],Vector3(.007,.0016,.004),6,3,
				rot*Basis(X,.29*(i*79%5))*Basis(Y,i*6.7))

# Baked contact beneath each pastry, following the linen surface. All
# positions and footprints are in the coordinates of this particular tray.
static func _liner(f:F,p:Vector3,half:Vector2,goods:Array,tint:Color):
	var k:=f._pos.size()
	for i in 35:
		for j in 23:
			var x:=(i/17.-1.)*half.x
			var z:=(j/11.-1.)*half.y
			var shadow:=0.
			for item in goods:
				var d:=Vector2((x-item.x)/item.z,(z-item.y)/item.w).length()
				shadow=maxf(shadow,1.-smoothstep(.41,1.19,d))
			var edge:=minf(half.x-absf(x),half.y-absf(z))
			var wrinkle:=(1.-smoothstep(.0,.049,edge))*(.009+.005*sin(z*44.+x*33.))
			var stripe:=absf(edge-.022)
			var colour:=tint.lerp(TEAL,.71 if stripe<.006 else .0)
			f.paint(colour.darkened(shadow*.69),.79)
			f._v(p+Vector3(x,wrinkle,z),Y,Vector2(x,z),LINEN)
		if i>0:_stitch(f,k+(i-1)*23,23)

static func _tray(f:F,x:float,kind:int):
	var p:=Vector3(x,TOP,-1.661)
	var half:=Vector2(.538,.338)
	f.paint(Color("563625"),.56,0.,0.,F.TIMBER)
	f.board(p+Y*.018,Vector3(1.11,.036,.716),Basis.IDENTITY,.009,.65)
	for s:float in [-1.,1.]:
		f.bevel(p+Vector3(0,.038,s*.347),Vector3(1.106,.059,.021),Basis.IDENTITY,.006)
		f.bevel(p+Vector3(s*.545,.046,0),Vector3(.022,.077,.69),Basis.IDENTITY,.006)
		f.paint(BRASS,.32,.76)
		f.box(p+Vector3(0,.054,s*.359),Vector3(1.10,.004,.002))
		f.paint(Color("76492f"),.56,0.,0.,F.TIMBER)
	var items:=[]
	var cols:int=[2,4,3][kind]
	var step:=.97/cols
	for row in 2:
		for col in cols:
			var cx:=(col-(cols-1)*.5)*step+.011*sin(1.+row*5.+col)
			var cz:=(row-.5)*.273+.021*sin(3.*col+row)
			if kind==1:cz+=.038*cos(col*1.16+row)
			items.append(Vector4(cx,cz-(.032 if kind==1 else .0),step*.531,.146 if kind==0 else .091))
			var a:=.173*sin(17.*row+col*1.39+kind)
			var origin:=p+Vector3(cx,.037,cz)
			if kind==0:_loaf(f,origin,a,(row*2+col)%3)
			elif kind==1:_crescent(f,origin-Z*.015,a+sin(col*5.+row)*.51,.96+.069*cos(row+col))
			else:_crescent(f,origin,a+PI*.48,1.13)
	_liner(f,p+Y*.037,half,items,CREAM if kind!=2 else Color("a9bea1"))
	var card:=p+Vector3(.243,.099,.405)
	var tilt:=Basis(X,-.3)
	f.paint(BRASS,.37,.65)
	f.rod(card-Y*.099,card,.009,-1.,8)
	f.rod(card-Y*.099,card-Y*.091,.048,-1.,16)
	f.bevel(card,Vector3(.224,.123,.012),tilt,.004)
	Print.transfer(f,[2,4,5][kind],card+tilt.z*.007,.212,.11,tilt)


# Split lengths of wood. The bark side keeps a curved profile but the two
# split faces are flatter. The broken end of each fibre finishes separately.
static func _billet(f:F,centre:Vector3,turn:Basis,half_length:float,radius:float,phase:float):
	const SIDES:=21
	const SECTIONS:=10
	var shell:=PackedVector3Array()
	var offset:=.51*cos(phase)
	var split:=Vector3(0,-sin(offset),cos(offset))
	for j in SIDES:
		var angle:=PI+TAU*(j+.088*sin(j*7.83+phase))/SIDES
		var ray:=Vector3(0,-sin(angle),cos(angle))
		var cut:=maxf(ray.dot(split),-ray.y*.94)
		var shape:=minf(1.,.66/maxf(.01,cut))
		var rib:=.95+.073*sin(j*13.1+phase)+.044*cos(j*9.17+phase)
		for i in SECTIONS:
			var s:=2.*i/(SECTIONS-1.)-1.
			var lobe:=sin(i*1.7+phase+3.*j)
			var end:=s*(half_length-(.01+.009*lobe)*pow(absf(s),9.))
			var thickness:=radius*shape*(rib+.069*lobe-.038*s-.078*pow(absf(s),7.))
			shell.append(ray*thickness+X*end+Y*(.004*sin(2.4*s+phase)))
	var k:=f._pos.size()
	f.paint(Color("371b08"),.86)
	f.pivot=Vector2(-13.,3.)
	for j in SIDES+1:
		for i in SECTIONS:
			var id:=(j%SIDES)*SECTIONS+i
			var p:=shell[id]
			var u:=shell[(id+SECTIONS)%shell.size()]-shell[posmod(id-SECTIONS,shell.size())]
			var v:=shell[id+int(i<SECTIONS-1)]-shell[id-int(i>0)]
			var uv:=Vector2(radius*TAU*j/SIDES,p.x)
			f._v(centre+turn*p,turn*u.cross(v).normalized(),uv,f.pivot)
			if i==SECTIONS-1 or j==SIDES:continue
			var a:=k+id
			var b:=a+SECTIONS
			f._idx.append_array(PackedInt32Array([a,a+1,b,b,a+1,b+1]))
	# Separate end-grain charts keep the saw cut crisp.
	f.pivot=Vector2(-13.,3.25)
	for side in 2:
		var axis:=turn.x*(2.*side-1.)
		k=f._pos.size()
		f._v(centre+axis*(half_length-.018),axis,Vector2.ZERO,f.pivot)
		for j in SIDES:
			var p:=shell[j*SECTIONS+side*(SECTIONS-1)]
			f._v(centre+turn*p,axis,Vector2(p.z,p.y),f.pivot)
			var a:=k+1+j
			var b:=k+1+(j+1)%SIDES
			f._idx.append_array(PackedInt32Array([k,b,a] if side else [k,a,b]))
	f.pivot=Vector2.INF

static func oven(f:F):
	# The spring line sits above the hearth. Back, jambs and vault are
	# separate pieces so the mouth is visible in profile from the terrace.
	var c:=Vector3(4.6,0,-4.70)
	f.pivot=CLAY
	f.paint(Color("9e5e40"),.79)
	f.turned(c,[Vector2(1.108,.11),Vector2(1.108,1.17),Vector2(1.085,1.42),
		Vector2(1.018,1.66),Vector2(.89,1.89),Vector2(.69,2.09),Vector2(.41,2.26),Vector2(.235,2.31)],48)
	for row in 6:
		for i in 22:
			var turn:=Basis(Y,(i+.5*(row%2))*TAU/22.)
			f.paint(Color("94432b").lightened(.187*absf(cos(i*7.+row*13.))),.82)
			f.bevel(c+turn.z*1.121+Y*(.181+.148*row),Vector3(.318,.139,.077),turn,.008)
	f.pivot=Vector2.INF
	f.paint(Color("272c2a"),.58,.47)
	f.rod(c+Y*2.29,c+Y*3.68,.206,-1.,32,false)
	for y:float in [1.00,1.064,2.308,2.36,2.88,3.42]:
		var r:=1.182 if y<2. else .221
		f.rod(c+Y*y,c+Y*(y+.039),r,-1.,40)
	for y:float in [2.385,2.913,3.45]:
		f.paint(BRASS,.38,.66)
		f.rod(c+Y*y,c+Y*(y+.014),.225,-1.,28,false)
	var front:=OVEN_FACE
	f.pivot=FIRECLAY
	f.paint(Color("75534a"),.87)
	f.bevel(front+Vector3(0,-.278,.015),Vector3(1.97,.122,.881),Basis.IDENTITY,.026)
	f.pivot=Vector2.INF
	f.paint(Color("160c0a"),.93)
	f.pivot=Vector2(-13.,2.)
	f.box(front-Y*.108,Vector3(1.332,.221,.048))
	# Semicircular soot-black chamber back. The curve follows the arch.
	var k:=f._pos.size()
	f._v(front+Z*.024,Z,Vector2.ZERO,CLAY)
	for j in 33:
		var axis:=Vector3(cos(j*PI/32.),sin(j*PI/32.),0)
		f._v(front+Z*.024+axis*.665,Z,Vector2(axis.x,axis.y),CLAY)
		if j>0:f._idx.append_array(PackedInt32Array([k,k+j+1,k+j]))
	# Stagger cut bricks up the vault. The dark continuous back is exposed
	# only through their recessed joints, never through the outside shell.
	for row in 8:
		var y:=-.16+.10*row
		var limit:=sqrt(.578*.578-pow(maxf(y-.05,0.),2.))
		for i in range(-3,4):
			var mid:=(i+.5*(row%2))*.224
			var left:=maxf(-limit,mid-.109)
			var right:=minf(limit,mid+.109)
			if right-left<.025:continue
			var brick:=front+Vector3((left+right)*.5,y,.028+.002*sin(row*19.+i*5.))
			f.bevel(brick,Vector3(right-left,.095,.027),Basis.IDENTITY,.003)
	f.pivot=Vector2.INF
	for i in 19:
		var a:=(i+.5)*PI/19.
		var rot:=Basis(Z,a-PI*.5)
		# Tapered voussoirs, slightly darker kiln lining inside.
		for layer in 3:
			f.pivot=FIRECLAY if layer==0 else CLAY
			var r:=.624+.079*layer
			f.paint(Color("bc7846").darkened(.12*absf(sin(7.6*i))+.18*(2-layer)),.79)
			f.bevel(front+rot.y*r+Z*(.107-.012*layer),Vector3(.158*r,.083,.499),rot,.007)
		f.pivot=Vector2.INF
		f.paint(Color("302829"),.69,.36)
		f.box(front+rot.y*.582+Z*.352,Vector3(.098,.044,.033),rot)
		f.paint(BRASS.darkened(.38),.56,.65)
		f.rod(front+rot.y*.582+Z*.367,front+rot.y*.582+Z*.377,.011,-1.,7)
	for s:float in [-1.,1.]:
		f.paint(Color("ad6646"),.77)
		f.pivot=FIRECLAY
		for j in 2:
			f.bevel(front+Vector3(.693*s,-.054-j*.106,.106),Vector3(.242,.10,.492),Basis.IDENTITY,.009)
		f.pivot=Vector2.INF
		f.paint(DARK,.44,.64)
		f.bevel(front+Vector3(.574*s,-.104,.351),Vector3(.048,.225,.044))
	# Low ember bed and charred bark split down to the glowing heart.
	var bed:=front+Vector3(0,-.193,.189)
	Coals.bed(f,bed-Y*.027,Vector3(1.01,.063,.27),Vector2i(15,5),843)
	_billet(f,bed+Vector3(-.246,.068,.038),Basis(Z,-.048)*Basis(Y,.195),.253,.065,1.3)
	_billet(f,bed+Vector3(.249,.064,.026),Basis(Z,.055)*Basis(Y,-.088),.229,.058,4.2)
	_billet(f,bed+Vector3(-.271,.159,.012),Basis(Z,.034)*Basis(Y,-.194),.181,.056,8.6)
	_billet(f,bed+Vector3(.195,.156,.023),Basis(Z,-.065)*Basis(Y,.184),.239,.063,2.7)
	# Cleanout hatch with hinges, latch, and a peel along the side.
	var door:=c+Vector3(0,.598,1.166)
	f.paint(Color("312d29"),.56,.54)
	f.bevel(door,Vector3(1.14,.614,.108),Basis.IDENTITY,.026)
	f.paint(Color("673823"),.48,.6)
	f.bevel(door+Z*.058,Vector3(1.048,.513,.028))
	for j in 10:
		f.paint(DARK,.61)
		f.bevel(door+Vector3((j-4.5)*.083,-.081,.076),Vector3(.039,.168,.014))
	f.paint(BRASS,.45,.67)
	f.pipe([door+Vector3(-.213,.119,.057),door+Vector3(-.213,.119,.17),
		door+Vector3(.213,.119,.17),door+Vector3(.213,.119,.057)],.024)
	for s:float in [-1.,1.]:
		f.rod(door+Vector3(-.526,.177*s-.058,.091),door+Vector3(-.526,.177*s+.058,.091),.034)
	var paddle:=c+Vector3(1.16,.402,.74)
	f.paint(OAK,.53,0.,0.,F.TIMBER)
	f.bevel(paddle,Vector3(.43,.551,.072),Basis(Z,.19),.036)
	f.rod(paddle,paddle+Vector3(-.41,2.,0),.046,.021,14)
	f.paint(BRASS,.4,.65)
	f.rod(paddle+Vector3(-.078,.386,0),paddle+Vector3(-.10,.492,0),.047,-1.,14)


static func counter(f:F):
	var mid:=Vector3(-1.2,0,-1.62)
	f.paint(Color("43261b"),.51,0.,0.,F.TIMBER)
	f.bevel(mid+Vector3(0,.57,-.08),Vector3(8.67,1.08,.7))
	f.paint(TEAL,.46)
	f.bevel(mid+Vector3(0,.605,.303),Vector3(8.65,.92,.131))
	for j in 8:
		var panel:=mid+Vector3((j-3.5)*1.059,.603,.376)
		f.paint(Color("285e54"),.42)
		f.bevel(panel,Vector3(1.019,.754,.038))
		f.paint(TEAL,.48)
		f.bevel(panel+Z*.009,Vector3(.923,.665,.04))
		f.paint(BRASS,.32,.72)
		for s:float in [-1.,1.]:
			f.box(panel+Vector3(0,s*.339,.023),Vector3(.951,.009,.008))
			f.box(panel+Vector3(.473*s,0,.023),Vector3(.008,.68,.008))
		if j in [1,4,6]:
			Print.transfer(f,15,panel+Z*.03,.541,.541)
	for j in 5:
		f.paint(OAK.darkened(.041*(j%3)),.36,0.,0.,F.TIMBER)
		f.board(mid+Vector3(0,1.13,(j-2)*.19),Vector3(8.90,.07,.189),Basis.IDENTITY,.007)
	f.paint(BRASS,.28,.76)
	f.rod(mid+Vector3(-4.25,.26,.626),mid+Vector3(4.25,.26,.626),.031,-1.,14)
	f.box(mid+Vector3(0,1.111,.476),Vector3(8.861,.012,.01))
	for j in 9:
		var post:=mid+Vector3((j-4)*1.05,.26,.626)
		f.rod(post-Z*.266,post,.017,-1.,10)
		f.rod(post-X*.03,post+X*.03,.044,-1.,12)
	f.paint(Color("dda55f"),.4,0.,.71)
	f.box(mid+Vector3(0,1.083,.434),Vector3(8.61,.015,.016))
	# Each fired tile occupies one quadrant of transfer 1. Stagger the
	# sequence rather than stamping the full contact sheet on every tile.
	var saved_tile_pivot:=f.pivot
	f.pivot=Print.TRANSFER
	f.paint(Color.WHITE,.67)
	for j in 23:
		for row in 3:
			var tile:int=[2,3,11,10][(j+row*3+j/5)%4]
			f.panel(Vector3(-6.26+j*.304,.256+row*.304,-5.867),Vector2(.302,.302),Basis.IDENTITY,tile,Vector2(8,8))
	f.pivot=saved_tile_pivot
	var menu:=Vector3(1.896,2.02,-5.791)
	f.paint(OAK,.37,0.,0.,F.TIMBER)
	f.bevel(menu,Vector3(1.912,1.855,.133))
	f.paint(BRASS,.43,.72)
	f.bevel(menu+Z*.071,Vector3(1.821,1.768,.021))
	Print.transfer(f,0,menu+Z*.083,1.79,1.744)
	for j in 3:_tray(f,-4.62+1.209*j,j)
	# Wrapped takeaway bags and their block-printed seals.
	for j in 3:
		var bag:=Vector3(-1.32+.231*j,TOP,-1.845+.04*sin(j))
		var h:=.357+.036*sin(j*13.3)
		f.paint(Color("ba8a55"),.76)
		f.bevel(bag+Y*h*.5,Vector3(.213,h,.168),Basis(Y,-.04),.009)
		f.bevel(bag+Y*(h-.018)+Z*.034,Vector3(.216,.04,.128),Basis(X,.25),.007)
		f.paint(BRASS,.37,.44)
		f.box(bag+Vector3(0,h-.021,.101),Vector3(.084,.009,.005))
		Print.transfer(f,15,bag+Vector3(-.003,h*.53,.085),.162,.15,Basis(Y,-.04))
	# Small blackboard on a sloped brass cradle.
	var list:=Vector3(-.337,TOP+.235,-1.438)
	f.paint(BRASS,.35,.75)
	f.bevel(list,Vector3(.379,.466,.032),Basis(X,-.227),.009)
	for s:float in [-1.,1.]:
		f.rod(list+X*(s*.128),list+Vector3(s*.128,-.235,-.161),.012)
	Print.transfer(f,0,list+Basis(X,-.227).z*.018,.359,.445,Basis(X,-.227))
	_station(f,Vector3(1.6,TOP,-1.8))

static func _china(f:F,p:Vector3,tone:Color):
	f.paint(tone,.24)
	f.pivot=GLAZE
	f.turned(p,[Vector2(.029,0),Vector2(.032,.009),Vector2(.045,.025),
		Vector2(.051,.058),Vector2(.052,.078),Vector2(.048,.078),
		Vector2(.044,.036),Vector2(.031,.019),Vector2(0,.018)],24)
	f.ring(p+Vector3(.052,.041,0),Z,.022,.005,16,6,PI*.4,PI*1.6)
	f.pivot=Vector2.INF
	f.paint(BRASS,.37,.65)
	f.rod(p+Y*.068,p+Y*.072,.052,-1.,24,false)

static func _station(f:F,p:Vector3):
	for i in 5:
		var pos:=p+Vector3((i-2)*.166,.523,.051)
		_china(f,pos,TEAL if i%3==1 else CREAM)
		if i%2==1:_china(f,pos+Y*.054,CREAM)
	for side:float in [-1.,1.]:
		_china(f,p+Vector3(side*.159,.073,.098),CREAM if side>0. else TEAL)
		f.paint(STEEL,.23,.76)
		f.rod(p+Vector3(side*.406,.517,-.213),p+Vector3(side*.406,.593,-.213),.009)
	f.rod(p+Vector3(-.406,.59,-.213),p+Vector3(.406,.59,-.213),.009)
	var dial:=p+Vector3(0,.45,.267)
	for i in 17:
		var turn:=Basis(Z,(i-8)*.276)
		f.paint(Color("9c3122") if i<4 else DARK,.5)
		f.box(dial+turn.y*.036,Vector3(.0027,.012 if i%4==0 else .006,.001),turn)
	var mill:=p+Vector3(-.804,0,.002)
	f.paint(TEAL,.37,.14)
	f.bevel(mill+Y*.024,Vector3(.326,.048,.394))
	f.bevel(mill+Vector3(0,.224,-.079),Vector3(.221,.404,.157))
	f.rod(mill+Y*.352,mill+Y*.483,.136,.127,24)
	f.paint(STEEL,.22,.82)
	f.rod(mill+Y*.471,mill+Y*.502,.139,-1.,32)
	f.rod(mill+Vector3(0,.384,.067),mill+Vector3(0,.266,.149),.053,.027,18)
	f.rod(mill+Vector3(0,.057,.095),mill+Vector3(0,.178,.095),.06,.072,24)
	f.paint(Color("533122"),.14,.0,.0,F.GLASS)
	f.turned(mill,[Vector2(.072,.503),Vector2(.132,.591),Vector2(.132,.747),Vector2(.126,.76)],32)
	f.paint(Color("3e2217"),.39)
	for i in 45:
		var a:=TAU*i/15.
		f.ball(mill+Vector3(.128*sin(a+.51*(i/15)),.604+.039*(i/15),.128*cos(a+.51*(i/15))),
			Vector3(.021,.016,.014),7,4,Basis(Z,sin(i)))
	f.paint(DARK,.42,.32)
	f.rod(mill+Y*.743,mill+Y*.762,.144,-1.,32)
	f.rod(mill+Y*.761,mill+Y*.782,.04,.036,16)
	f.paint(BRASS,.32,.72)
	f.rod(mill+Y*.742,mill+Y*.747,.145,-1.,32,false)
	for i in 23:
		var a:=(i-11)*.097
		var turn:=Basis(Y,a)
		f.box(mill+turn.z*.14+Y*.485,Vector3(.004,.026 if i%4==0 else .014,.002),turn)
	var cloth:=p+Vector3(.829,0,.153)
	f.pivot=LINEN
	f.paint(Color("708f88"),.8)
	f.bevel(cloth+Y*.008,Vector3(.461,.016,.46))
	f.bevel(cloth+Y*.023,Vector3(.43,.017,.454),Basis(Y,.019),.004)
	for j in 2:
		f.paint(CREAM,.78)
		f.box(cloth+Vector3(.156+.021*j,.032,0),Vector3(.009,.0015,.443))
	f.pivot=Vector2.INF
	var jug:=cloth+Vector3(-.039,.032,-.04)
	f.paint(STEEL,.22,.87)
	f.turned(jug,[Vector2(.066,0),Vector2(.077,.013),Vector2(.073,.092),Vector2(.059,.155),
		Vector2(.062,.181),Vector2(.056,.181),Vector2(.067,.038),Vector2(0,.023)],28)
	f.pipe([jug+Vector3(.06,.147,0),jug+Vector3(.12,.155,0),
		jug+Vector3(.122,.063,0),jug+Vector3(.073,.039,0)],.007)
	f.paint(Color("e3d6b9"),.42)
	f.rod(jug+Y*.101,jug+Y*.102,.063,-1.,24)
	for j in 4:
		var plate:=p+Vector3(1.381,.014*j,.055)
		f.paint(CREAM,.22)
		f.pivot=GLAZE
		f.turned(plate,[Vector2(.084,0),Vector2(.149,.024),Vector2(.153,.03),Vector2(.147,.031),
			Vector2(.081,.009),Vector2(0,.009)],28)
		f.pivot=Vector2.INF


static func place_setting(f:F):
	var p:=Vector3(-.138,0,.194)
	f.pivot=LINEN
	f.paint(Color("296358"),.79)
	f.bevel(p+Y*.003,Vector3(.261,.006,.247),Basis(Y,.065),.002)
	f.bevel(p+Y*.007,Vector3(.255,.004,.242),Basis(Y,.082),.002)
	for i in 3:
		f.paint(CREAM,.76)
		f.box(p+Vector3(0,.009,.087+i*.008),Vector3(.247,.001,.004),Basis(Y,.082))
	f.pivot=GLAZE
	f.paint(CREAM,.25)
	var dish:=p+Y*.01
	f.turned(dish,[Vector2(.066,0),Vector2(.116,.014),Vector2(.12,.019),
		Vector2(.114,.02),Vector2(.082,.007),Vector2(0,.007)],32)
	f.pivot=Vector2.INF
	f.paint(TEAL,.27)
	f.ring(dish+Y*.0195,Y,.113,.002,32,5)
	_crescent(f,dish+Y*.007,.28,.794)
	for j in 12:
		var q:=dish+Vector3(cos(12.3*j)*.086,.008,sin(12.3*j)*.086)
		f.paint(Color("b56528"),.62)
		f.ball(q,Vector3(.003,.0017,.002),5,3)
	f.paint(STEEL,.22,.83)
	var spoon:=Vector3(.022,.008,.23)
	f.rod(spoon+Z*.093,spoon-Z*.061,.005,.003,9)
	f.ball(spoon+Z*.084,Vector3(.009,.004,.026),12,5)
	f.ball(spoon-Z*.072,Vector3(.017,.006,.026),14,6)
	var fork:=Vector3(.169,.006,.269)
	f.rod(fork-X*.089,fork+X*.037,.006,.004,10)
	f.bevel(fork+X*.04,Vector3(.023,.006,.031),Basis.IDENTITY,.002)
	for j in 4:
		var tine:=fork+Vector3(.05,0,(j-1.5)*.009)
		f.rod(tine,tine+Vector3(.041,.006,0),.0021,.001,6)
	var light:=Vector3(-.12,0,-.05)
	f.paint(BRASS,.34,.67)
	for i in 12:
		var axis:=Basis(Y,i*TAU/12.).z
		f.pipe([light+axis*.086+Y*.105,light+axis*.085+Y*.119,light+axis*.069+Y*.154,
			light+axis*.052+Y*.182,light+axis*.03+Y*.192],.0017,5)
	f.ring(light+Y*.191,Y,.03,.0028,24,5)
	f.ring(light+Y*.016,Y,.057,.002,24,5)
