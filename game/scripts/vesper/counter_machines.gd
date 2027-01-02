extends RefCounted
## Counter fittings built on the same fixtures as the original stall.
## The coarse pass reuses every mounting point, losing only small parts.
const F = preload("res://scripts/relay_forge.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const STEEL = Color("b9ad97")
const BRASS = Color("cc924b")
const BRONZE = Color("926342")
const GREEN = Color("123c30")
const SEAL = Color("211c19")
const CHINA = Color("efdcbf")
enum { PLAIN, TIMBER, PEENED, KNURL, PORCELAIN, DRIP, LINEN, LACQUER,
	ENAMEL, EMBER, ASH, CHICKEN, PEPPER, ONION, BAMBOO, IRON, GLASS, BEANS }

var f:F
var bend:Callable
var far:bool
var booth:bool

func _init(forge:F,sweep:Callable,coarse:bool):
	f=forge
	bend=sweep
	far=coarse
	# A coffee machine also lives in a combined market booth. Its
	# shared material reserves the other CUSTOM0 codes for animation.
	booth=f.at!=Transform3D.IDENTITY

static func equipment(forge:F,draw:Callable)->Array:
	draw.call(forge,false)
	var n:=forge._idx.size()
	draw.call(forge,true)
	var distant:=forge._idx.slice(n)
	forge._idx.resize(n)
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,forge._arrays(),[],{.009:distant},F.FORM)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/vesper/counter_machines.gdshader")
	mat.set_shader_parameter("burnish",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	mat.set_shader_parameter("scoring",preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"))
	mat.set_shader_parameter("pits",preload("res://assets/surfaces/worn_asphalt_disp_1k.jpg"))
	mat.set_shader_parameter("grain",preload("res://assets/surfaces/wood_cabinet_worn_long_diff_1k.jpg"))
	return [mesh,mat]

func _skin(c:Color,rough:float,metal:=0.,code:=PLAIN):
	f.paint(c,rough,metal,0.,(F.TIMBER if code==TIMBER else F.PLAIN) if booth else code)

# Alternating radius/height coordinates in millimetres, ascending along
# the shaft. Use a real lip returning into the bore on open profiles.
func _turn(p:Vector3,axis:Vector3,mm:Array,cuts:=24):
	var shape:=[]
	for j in range(0,mm.size(),2): shape.append(Vector2(mm[j],mm[j+1])*.001)
	var frame:=Basis(Quaternion(Y,axis))
	f.turned(p,shape,mini(cuts,10) if far else cuts,frame)

func _bolt(p:Vector3,axis:Vector3,r:float):
	_skin(SEAL,.54,.33)
	f.rod(p-axis*.001,p+axis*.002,r,-1.,10)
	_skin(STEEL,.32,.78)
	f.rod(p+axis*.002,p+axis*.007,r*.84,r*.71,6)

func _tray(p:Vector3,w:float,d:float,along:bool):
	_skin(STEEL,.32,.76,DRIP)
	f.soft_box(p-Y*.008,Vector3(w,.016,d),.006)
	_skin(Color("191412"),.5,.49)
	f.bevel(p-Y*.001,Vector3(w-.025,.006,d-.025))
	_skin(STEEL,.28,.75,DRIP)
	if far:
		f.box(p+Y*.003,Vector3(w-.027,.003,d-.027))
		return
	var count:=14 if along else 37
	var pitch:=((d if along else w)-.027)/count
	for j in count:
		var shift:=pitch*(j-.5*(count-1))
		var size:=Vector3(w-.026,.007,.64*pitch) if along else Vector3(.49*pitch,.007,d-.026)
		f.bevel(p+Y*.004+(Z if along else X)*shift,size,Basis.IDENTITY,.002)

func taps():
	_skin(Color("423326"),.37,.46)
	f.soft_box(Y*.016,Vector3(1.77,.032,.66),.012)
	_skin(Color("817567"),.36,.69,DRIP)
	f.soft_box(Y*.032,Vector3(1.761,.018,.651),.006)
	_tray(Vector3(0,.052,.191),1.56,.237,false)
	var base:=Vector3(0,.041,-.145)
	_skin(SEAL,.55)
	f.rod(base,base+Y*.009,.179,-1.,14 if far else 32)
	_skin(BRASS,.31,.83)
	_turn(base,Y,[178,8,178,17,175,21,134,21,128,26,126,32,117,34,109,48,108,56],32)
	if not far:
		for i in 10: _bolt(base+Y*.021+Basis(Y,i*TAU/10.).x*.152,Y,.012)
	var hub:=base+Y*.58
	_skin(Color("735b48"),.4,.78,PEENED)
	f.rod(base+Y*.054,hub,.108,.101,12 if far else 36,false)
	f.rod(hub-X*.629,hub+X*.629,.113,-1.,12 if far else 36)
	for side:float in [-1.,1.]:
		var cap:=hub+X*(side*.617)
		_skin(BRASS,.28,.83)
		_turn(cap,X*side,[112,0,118,4,119,14,116,21,103,24,93,24,88,27],32)
		_skin(BRONZE,.29,.77)
		f.rod(cap+X*side*.022,cap+X*side*.03,.092,.086,12 if far else 28)
		if not far:
			for i in 6: _bolt(cap+X*side*.023+Basis(X,i*TAU/6.).y*.102,X*side,.009)
	for i in 3: _faucet(hub+X*((i-1)*.453),i)

func _faucet(p:Vector3,i:int):
	_skin(Color("70503a"),.38,.75)
	_turn(p,Z,[72,78,79,97,79,112,75,119,64,122,58,128,51,128,49,132])
	_skin(Color("82582f"),.39,.74)
	f.rod(p+Z*.127,p+Z*.153,.059,.056,8)
	var joint:=p+Z*.212
	var axis:=Vector3(0,-.924,.382).normalized()
	var nose:=p+Vector3(0,-.083,.312)
	f.rod(p+Z*.149,joint,.043,-1.,10 if far else 24,false)
	bend.call(f,joint,joint+Z*.056,nose-axis*.072,nose,.043,4 if far else 13,10 if far else 24)
	_turn(nose,axis,[43,0,46,4,46,9,41,11,41,39,33,42],20)
	_skin(Color("99703e"),.42,.68,KNURL)
	f.rod(nose+axis*.008,nose+axis*.037,.046,-1.,12 if far else 24,false)
	_skin(SEAL,.38,.16)
	f.rod(nose+axis*.038,nose+axis*.05,.039,.034,10 if far else 22)
	var lip:=nose+axis*.05
	_skin(Color("766656"),.4,.77)
	_turn(lip,axis,[32,-1,32,4,28,6,26,79,25,82,21,82,20,79,20,60],20)
	_skin(Color("160e09"),.64)
	f.rod(lip+axis*.055,lip+axis*.061,.021,-1.,16)
	if i==0 and not far:
		var bead:=lip+axis*.081+Vector3(.003,-.009,-.021)
		_skin(Color("bf8642"),.09,.36,GLASS)
		_turn(bead-Y*.014,Y,[1,0,6,2,8,6,8,10,6,14,3,19,2,22],13)
	var lever:=Basis(X,.14-.07*i).y
	_skin(BRONZE,.33,.73)
	f.rod(joint,joint+lever*.065,.031,-1.,14)
	_skin(SEAL,.46)
	f.rod(joint+lever*.054,joint+lever*.067,.032,-1.,14)
	_skin(Color("916438"),.33,.8)
	_turn(joint,lever,[35,62,39,65,39,86,37,90,29,91,27,97],18)
	var start:=joint+lever*.091
	_skin(Color("151514") if i==1 else Color("442417"),.26 if i==1 else .34,.04,LACQUER if i==1 else TIMBER)
	if far:
		f.rod(start,start+lever*.198,.036,.047,10)
		return
	var spindle:Array=[
		[33,0,45,4,47,10,43,16,36,18,42,26,52,42,53,57,47,74,35,91,33,108,35,117,44,121,44,131,38,136,46,143,53,158,53,174,48,187,37,196,24,201,7,204],
		[32,0,41,4,42,10,35,17,33,28,35,56,45,102,55,145,55,165,49,184,37,197,18,205,6,206],
		[34,0,42,5,42,13,34,18,41,22,40,30,33,34,35,47,50,100,51,129,46,156,33,180,24,188,15,191,6,192]][i]
	_turn(start,lever,spindle,26)
	f.rod(start+lever*(spindle[-1]*.001-.003),start+lever*(spindle[-1]*.001+.0005),.009,.007,16)

func coffee():
	var p:=Vector3(-.17,0,0)
	_skin(GREEN,.28,.17,ENAMEL)
	f.soft_box(p+Y*.038,Vector3(.981,.076,.51),.026)
	f.soft_box(p+Vector3(0,.279,-.128),Vector3(.979,.503,.256),.054)
	_skin(STEEL,.28,.76,DRIP)
	f.soft_box(p+Vector3(0,.061,.249),Vector3(.88,.027,.022),.009)
	f.soft_box(p+Vector3(0,.196,.0),Vector3(.666,.246,.015),.007)
	_tray(p+Vector3(0,.081,.125),.902,.241,true)
	_skin(STEEL,.25,.81)
	f.soft_box(p+Vector3(0,.521,-.119),Vector3(.918,.026,.237),.011)
	f.rod(p+Vector3(-.432,.584,-.222),p+Vector3(.432,.584,-.222),.009)
	for s:float in [-1.,1.]:
		_skin(STEEL,.25,.81)
		var anchor:=p+Vector3(s*.432,.584,-.222)
		f.rod(anchor-Y*.069,anchor,.009)
		var shoulder:=p+Vector3(.469*s,.426,-.006)
		f.rod(shoulder-Y*.37,shoulder,.014,-1.,12)
		var end:=p+Vector3(.387*s,.505,.003)
		bend.call(f,shoulder,shoulder+Y*.053,end+X*.05*s,end,.014,6,10)
		f.rod(end,p+Vector3(.0,.505,.003),.014,-1.,10,false)
		var head:=p+Vector3(.172*s,.0,.115)
		_group(head,s)
		_cup(head+Y*.0885,s*.31,false)
		_wand(p+Vector3(.387*s,.416,0),s)
		if not far:
			_bolt(p+Vector3(.306*s,.11,.007),Z,.009)
			_bolt(p+Vector3(.401*s,.055,.26),Z,.008)
	_dial(p+Vector3(0,.389,0))
	for i in 4:
		var pos:=p+Vector3((i-1.5)*.184,.534,-.096+.016*sin(11.*i))
		_cup(pos,.25*sin(5.*i),true)
	_mill(p-X*.804+Z*.002)
	_service()

func _group(p:Vector3,s:float):
	_skin(SEAL,.43,.42)
	f.soft_box(p+Vector3(0,.392,-.112),Vector3(.183,.182,.025),.012)
	_skin(STEEL,.24,.86)
	f.soft_box(p+Vector3(0,.392,-.09),Vector3(.172,.171,.044),.019)
	f.soft_box(p+Vector3(0,.367,-.04),Vector3(.142,.093,.127),.026)
	if far:
		f.rod(p+Y*.27,p+Y*.451,.081,.062,12)
	else:
		_turn(p,Y,[29,245,49,249,61,255,65,261,65,299,77,301,85,304,86,311,86,348,83,359,76,365,63,368,62,376,66,379,66,385,60,389,52,444,49,451,39,455],30)
		f.rod(p+Y*.451,p+Y*.456,.042,.039,28)
		_skin(BRONZE,.36,.69)
		f.rod(p+Y*.297,p+Y*.303,.069,-1.,26)
		_bolt(p+Vector3(0,.333,.085),Z,.007)
	_skin(BRASS,.26,.79)
	f.rod(p+Y*.223,p+Y*.254,.028,.045,18)
	if not far:
		for sign_x:float in [-1.,1.]:
			var tip:=p+Vector3(sign_x*.023,.204,0)
			bend.call(f,p+Y*.232,p+Y*.226+X*.019*sign_x,tip+Y*.017,tip,.0075,6,8)
			f.rod(tip+Y*.002,tip-Y*.002,.008,.005,9)
	var start:=p+Y*.272
	var axis:=Vector3(.64 if s>0. else -.23,-.097,.85).normalized()
	_skin(STEEL,.27,.77)
	f.rod(start+axis*.053,start+axis*.131,.016,.02,14)
	_skin(BRASS,.25,.82)
	f.rod(start+axis*.112,start+axis*.128,.023,-1.,16)
	_skin(Color("62331e"),.31,.0,TIMBER)
	if far: f.rod(start+axis*.126,start+axis*.286,.019,.031,9)
	else:
		_turn(start,axis,[18,125,23,129,25,137,29,237,31,265,30,273,26,281,19,286,9,288],20)
		_skin(BRASS,.24,.78)
		f.rod(start+axis*.285,start+axis*.29,.011,.009,14)

func _dial(p:Vector3):
	_skin(BRONZE,.28,.79)
	f.rod(p,p+Z*.022,.062,-1.,12 if far else 30)
	_skin(CHINA,.41)
	f.rod(p+Z*.021,p+Z*.025,.051,-1.,12 if far else 32)
	if far:return
	_skin(BRASS,.26,.84)
	f.ring(p+Z*.025,Z,.055,.005,32,7)
	for i in 37:
		var turn:=Basis(Z,(i-18)*.128)
		_skin(Color("982913") if i<6 else SEAL,.48)
		f.box(p+turn.y*.041+Z*.0256,Vector3(.0017,.012 if i%3==0 else .005,.0008),turn)
	var arm:=Basis(Z,-.794)
	f.box(p+arm.y*.011+Z*.027,Vector3(.0028,.053,.0028),arm)
	_skin(BRASS,.31,.74)
	f.rod(p+Z*.026,p+Z*.031,.006,.003,12)

func _wand(p:Vector3,s:float):
	_skin(BRASS,.26,.79)
	f.rod(p,p+Z*.022,.041,.034,16)
	f.rod(p+Z*.021,p+Z*.059,.023,-1.,8)
	_skin(Color("cb7c4d"),.25,.83)
	var arc:=p+Vector3(-.014*s,-.088,.134)
	var axis:=Vector3(-.12*s,-.961,.25).normalized()
	bend.call(f,p+Z*.055,p+Z*.124,arc-axis*.061,arc,.012,5 if far else 13,12)
	f.rod(arc,arc+axis*.189,.012,-1.,12,false)
	_skin(SEAL,.36)
	f.rod(arc+axis*.073,arc+axis*.16,.019,-1.,14)
	if not far:
		for i in 6:
			f.rod(arc+axis*(.074+i*.015),arc+axis*(.079+i*.015),.0205,-1.,12)
	_skin(BRASS,.28,.81)
	f.rod(arc+axis*.167,arc+axis*.201,.016,.014,13)

func _cup(p:Vector3,yaw:float,inverted:bool):
	var turn:=Basis(Y,yaw)*Basis(X,PI if inverted else 0.)
	var root:=p+Y*(.084 if inverted else 0.)
	_skin(CHINA,.23,.01,PORCELAIN)
	if far:
		f.rod(root,root+turn.y*.084,.033,.058,12)
		return
	elif inverted:
		_turn(root,turn.y,[34,0,35,6,40,9,47,19,54,41,58,67,59,81,58,84],23)
		f.rod(root,root+turn.y*.004,.034,.034,23)
	else:
		_turn(root,Y,[34,0,35,6,40,9,47,19,54,41,58,67,59,81,58,84,55,84,54,81,52,62],27)
		_skin(Color("67341c"),.16)
		f.drink(root+Y*.068,.0533,24)
		_skin(CHINA,.23,.01,PORCELAIN)
	bend.call(f,root+turn*Vector3(.052,.063,0),root+turn*Vector3(.098,.08,0),
			root+turn*Vector3(.094,.024,0),root+turn*Vector3(.042,.018,0),.006,12,7)

func _mill(p:Vector3):
	_skin(GREEN,.28,.17,ENAMEL)
	f.soft_box(p+Y*.023,Vector3(.326,.046,.394),.016)
	f.soft_box(p+Vector3(0,.218,-.082),Vector3(.22,.401,.164),.039)
	f.rod(p+Y*.352,p+Y*.48,.136,.128,12 if far else 28)
	_skin(STEEL,.26,.82)
	f.rod(p+Y*.469,p+Y*.498,.139,-1.,12 if far else 28)
	f.rod(p+Vector3(0,.386,.068),p+Vector3(0,.261,.151),.053,.027,15)
	var bin:=p+Z*.094
	_turn(bin,Y,[62,46,67,56,74,157,79,167,77,171,73,170,68,148,65,121],20)
	_skin(Color("3d2317"),.57)
	f.rod(bin+Y*.124,bin+Y*.136,.068,-1.,17)
	_skin(Color("452719"),.18,.06,BEANS)
	_turn(p,Y,[74,495,125,585,131,603,131,749],28)
	_skin(SEAL,.29,.21)
	f.rod(p+Y*.745,p+Y*.767,.144,.14,12 if far else 30)
	f.rod(p+Y*.764,p+Y*.782,.038,.032,13)
	_skin(BRASS,.26,.78)
	f.rod(p+Y*.738,p+Y*.746,.142,-1.,12 if far else 28)

func _service():
	var cloth:=Vector3(.659,0,.153)
	_skin(Color("697a70"),.84,.0,LINEN)
	f.soft_box(cloth+Y*.009,Vector3(.461,.018,.46),.008)
	f.soft_box(cloth+Y*.025,Vector3(.43,.017,.454),.008,Basis(Y,.019))
	_skin(CHINA,.81,.0,LINEN)
	for i in 2: f.box(cloth+Vector3(.165+.015*i,.0335,0),Vector3(.006,.001,.437))
	var jug:=cloth+Vector3(-.039,.033,-.04)
	_skin(STEEL,.23,.81)
	_turn(jug,Y,[66,0,74,8,77,19,73,92,59,155,62,181,56,181,65,92],24)
	bend.call(f,jug+Vector3(.059,.147,0),jug+Vector3(.141,.164,0),
			jug+Vector3(.143,.043,0),jug+Vector3(.07,.043,0),.008,8,7)
	_skin(CHINA,.29,.0,PORCELAIN)
	f.rod(jug+Y*.099,jug+Y*.103,.065,-1.,18)
	for j in 4:
		var dish:=Vector3(1.211,.014*j,.055)
		_turn(dish,Y,[84,0,144,21,153,28,151,32,139,30,83,11],24)
		f.rod(dish+Y*.003,dish+Y*.011,.084,-1.,12 if far else 22)

func grill():
	_skin(Color("473934"),.48,.48,IRON)
	f.soft_box(Y*.088,Vector3(1.66,.176,.68),.024)
	_skin(Color("803424"),.88,.0,EMBER)
	f.box(Y*.169,Vector3(1.602,.019,.609))
	if not far:
		# Small banks of ash leave gaps through which the fire is visible.
		var coals:=RandomNumberGenerator.new()
		coals.seed=8439
		for k in 6:
			for j in 18:
				var hot:=coals.randf()
				_skin(Color("625955").darkened(.54*hot),.88,.0,ASH)
				var c:=Vector3((j-8.5)*.087+coals.randf_range(-.013,.013),.174,
						(k-2.5)*.096+coals.randf_range(-.014,.014))
				var scale:=Vector3(.051,.036-.013*hot,.052)*coals.randf_range(.79,1.1)
				_lump(c,scale,k*18+j,6,3)
	_skin(Color("3e332e"),.41,.58,IRON)
	for s:float in [-1.,1.]:
		f.soft_box(Vector3(0,.197,s*.319),Vector3(1.603,.063,.042),.009)
		f.soft_box(Vector3(s*.816,.197,0),Vector3(.041,.064,.681),.008)
	for i in (8 if far else 12):
		var v:=Vector3(0,.219,-.286+i*(.572/(7. if far else 11.)))
		f.rod(v-X*.81,v+X*.81,.0055,-1.,7,false)
	for j in (12 if far else 24):
		var v:=Vector3((j-(5.5 if far else 11.5))*(.13 if far else .067),.209,0)
		f.rod(v-Z*.317,v+Z*.317,.0055,-1.,7,false)
	for i in 9: _skewer(i)
	for i in 4:
		var p:=Vector3((i-1.5)*.36,.087,.34)
		_skin(STEEL,.34,.72)
		f.rod(p,p+Z*.021,.057,.051,12 if far else 24)
		_skin(SEAL,.31,.23)
		f.rod(p+Z*.019,p+Z*.051,.041,.037,12 if far else 21)
		if far: continue
		var setting:=Basis(Z,.63*sin(i*4.1)-.14)
		f.soft_box(p+Z*.054,Vector3(.029,.072,.022),.008,setting)
		_skin(CHINA,.38)
		f.box(p+setting*Vector3(0,.017,.065),Vector3(.004,.024,.002),setting)
		for k in 9:
			var turn:=Basis(Z,(k-4)*.47)
			f.box(p+turn.y*.067,Vector3(.003,.009,.003),turn)
		_skin(BRONZE,.32,.71)
		_bolt(p+X*.147,Z,.009)

func _skewer(i:int):
	var mid:=Vector3((i-4)*.176,.2825,.011*sin(i*4.))
	var axis:=Basis(Y,.055*sin(i*11.13)).z
	_skin(Color("d99955"),.41,.0,BAMBOO)
	f.rod(mid-axis*.349,mid+axis*.439,.002,.008,7)
	f.soft_box(mid+axis*(.393+.013*sin(7.9*i)),Vector3(.026,.017,.18),.005,Basis(Y,.055*sin(i*11.13)))
	# Tails sit in actual saddles. Each stack is compressed to the
	# same usable length regardless of how many vegetable slices it has.
	for s:float in [-1.,1.]:
		var rest:=mid+axis*.321*s-Y*.032
		rest.z=.32*s
		_skin(Color("453329"),.44,.61,IRON)
		f.bevel(rest,Vector3(.032,.053,.027))
	var slices:Array=[
		[0,0,1,0,3,0],[0,2,0,0,0],[0,0,0,3,0,0],
		[0,2,0,3,0],[0,0,1,0,0,1],[0,2,0,0,3,0],
		[0,0,0,0,0],[0,1,3,2,0],[0,0,2,0,0,3]][i]
	var total:=0.
	var widths:=[]
	for j in slices.size():
		var width:float=[1.,.63,.59,.52][slices[j]]*(1.+.093*sin(17.*i+31.*j))
		total+=width
		widths.append(width)
	var z:=-.265
	for j in slices.size():
		var cut:int=slices[j]
		var depth:float=widths[j]*.53/total
		var p:=mid+axis*(z+.5*depth)
		z+=depth
		var seed_:=float(11*i+j)
		var tint:Color=[Color("b85521"),Color("ac2112"),Color("676a13"),Color("ebae69")][cut]
		_skin(tint.darkened(.109+.103*sin(seed_*25.7)),.28,.0,CHICKEN if cut==0 else (ONION if cut==3 else PEPPER))
		var size:=Vector3(.066+.008*cos(seed_*2.1),.059,.564*depth)
		if far: f.rod(p-axis*.5*depth,p+axis*.5*depth,.059,.055,7,true)
		else: _lump(p,size,seed_,15 if cut==0 else 12,7 if cut==0 else 5)

# Uneven cooked folds and broken charcoal, with flat caps at the poles.
# Reconstruct smooth normals from neighbouring facets after deforming.
func _lump(p:Vector3,r:Vector3,seed_:float,sides:int,rows:int):
	var start:=f._pos.size()
	var coal:=rows==3
	var skew:=sin(seed_*57.2)*.093
	var wave:=seed_*2.14
	var t:=Vector2(1.e3,1.e3)
	for j in rows:
		var u:=float(j)/(rows-1)
		var v:=u*2.-1.
		var radius:=sqrt(1.-.73*v*v)
		for i in sides:
			var a:=TAU*i/sides+.21*sin(seed_*4.31)+skew*v
			var fold:=sin(3.*a+wave+v*2.3)*.098+sin(5.*a-wave+v)*.064
			fold+=sin(2.*a+u*7.9-wave)*.079
			var d:=Vector3(cos(a)*radius*(1.+fold),sin(a)*radius*(1.+fold),v*.92+.12*cos(a*3.+wave))
			if not coal: d.y=maxf(-.979,d.y)
			f._v(p+d*r,d,Vector2(a,u),t)
	for j in rows:
		for i in sides:
			var k:=start+j*sides+i
			var prev:=start+j*sides+(i+sides-1)%sides
			var next:=start+j*sides+(i+1)%sides
			var across:Vector3=f._pos[next]-f._pos[prev]
			var along:Vector3=f._pos[k+(sides if j<rows-1 else 0)]-f._pos[k-(sides if j>0 else 0)]
			f._nor[k]=across.cross(along).normalized()
			if j<rows-1:f._idx.append_array(PackedInt32Array([k,k+sides,next,next,k+sides,next+sides]))
	for cap in 2:
		var hub:=f._pos.size()
		var axis:=Z*(cap*2.-1.)
		f._v(p+axis*r,axis,Vector2(0,cap),t)
		for j in sides:
			var k:=start+cap*(rows-1)*sides
			var a:=k+j
			var b:=k+(j+1)%sides
			f._idx.append_array(PackedInt32Array([hub,b,a] if cap else [hub,a,b]))
