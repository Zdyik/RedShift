extends "res://scripts/relay_forge.gd"
## Offline patterns in metres for the railway foundry. Reused by all spans.
## Positive Z is the outboard face of the girder. Its details are two-sided.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const ARCH_STEPS := 40
const SECTION := [
	Vector2(.358,.284),Vector2(.339,.307),Vector2(-.339,.307),Vector2(-.358,.284),
	Vector2(-.358,.247),Vector2(-.346,.232),Vector2(-.12,.232),Vector2(-.085,.19),
	Vector2(-.085,-.19),Vector2(-.12,-.232),Vector2(-.346,-.232),Vector2(-.358,-.247),
	Vector2(-.358,-.284),Vector2(-.339,-.307),Vector2(.339,-.307),Vector2(.358,-.284),
	Vector2(.358,-.247),Vector2(.346,-.232),Vector2(.12,-.232),Vector2(.085,-.19),
	Vector2(.085,.19),Vector2(.12,.232),Vector2(.346,.232),Vector2(.358,.247)
]

func _point(x:float)->Vector3:
	return X*x-Y*(1.28+5.2*(x*x/64.))

func _rib(x:float)->Basis:
	var t:=(X-Y*(10.4*x/64.)).normalized()
	return Basis(t,Z.cross(t),Z)

func _rivet(p:Vector3,n:Vector3,r:float)->void:
	rod(p-n*r*.16,p+n*r*.29,r*1.21,r*1.21,8,false)
	rod(p+n*r*.29,p+n*r*.76,r,r*.70,8)

func _sweep()->void:
	# A swept flanged section, with a smooth tangent down its length and
	# separate normals across rolled arrises. The web is recessed on both sides.
	for i in SECTION.size():
		var a:Vector2=SECTION[i]
		var b:Vector2=SECTION[(i+1)%SECTION.size()]
		var normal:=(Z*(b.y-a.y)-Y*(b.x-a.x)).normalized()
		var k:=_pos.size()
		for j in ARCH_STEPS+1:
			var x:=16.*j/ARCH_STEPS-8.
			var frame:=_rib(x)
			var p:=_point(x)
			for e:Vector2 in [a,b]:
				_v(p+frame.y*e.y+Z*e.x,frame*normal,Vector2(x,e.distance_to(a)),Vector2.ONE*1000.)
			if j>0:
				_idx.append_array(PackedInt32Array([k,k+1,k+2,k+2,k+1,k+3]))
				k+=2

func distance_rib()->ArrayMesh:
	# Keep both flanges, the web, the haunches and their hard normals.
	# All levels index the same section vertices. Only sampling along
	# the parabolic centreline changes. Maximum sagitta for n intervals
	# is 5.2/n² metres, with a small allowance for the offset flanges.
	_sweep()
	var levels:={}
	# Pin every vertical joint, including the exact crown at x = 0.
	# Each two metre bay has five source steps. The least detailed
	# tier still has a full rolled section at each end of every bay.
	for cuts:Array in [[0,2,3,5],[0,2,5],[0,5]]:
		var ix:=PackedInt32Array()
		for i in SECTION.size():
			var first:=i*2*(ARCH_STEPS+1)
			for j in range(0,ARCH_STEPS,5):
				for k in range(1,cuts.size()):
					var a:=first+(j+int(cuts[k-1]))*2
					var d:=first+(j+int(cuts[k]))*2
					ix.append_array(PackedInt32Array([a,a+1,d,d,a+1,d+1]))
		var step:=float(cuts[-1]-cuts[-2])/ARCH_STEPS
		levels[7.2*step*step]=ix
	var rib:=ArrayMesh.new()
	rib.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_arrays(),[],levels,FORM)
	return rib

func _bow()->void:
	_sweep()
	# End faces run into the masonry. Web joints align with the verticals,
	# leaving clear space for the diagonals on both faces.
	for i in range(-3,4):
		var x:=i*2.
		var frame:=_rib(x)
		var p:=_point(x)
		for s:float in BOTH:
			var q:=p+Z*s*.104
			bevel(q,Vector3(.459,.444,.056),frame,.014)
			bevel(p+Z*s*.214,Vector3(.081,.475,.223),frame,.01)
			for arm:float in BOTH:
				for level:float in BOTH:
					_rivet(q+Z*s*.029+frame.x*arm*.146+frame.y*level*.137,Z*s,.033)
		if i%2==0: continue
		# Riveted splice plates sit proud of the outer flanges.
		for h:float in BOTH:
			var strip:=p+frame.y*h*.314
			bevel(strip,Vector3(.415,.037,.707),frame,.008)
			for side:float in BOTH:
				for offset:float in BOTH:
					_rivet(strip+frame.y*h*.019+frame.x*side*.123+Z*offset*.276,frame.y*h,.031)

func _girder()->void:
	# One panel of the plate girder along the outer brickwork, two metres
	# from post to post. The moulded edges run through the expansion plates.
	for h:float in [-.094,-.952]:
		bevel(Y*h,Vector3(2.,.091,.096),Basis.IDENTITY,.014)
		box(Y*(h+.061),Vector3(2.,.034,.044))
	for side:float in BOTH:
		var foot:=X*(.936*side)-Y*.522
		bevel(foot,Vector3(.119,.794,.062),Basis.IDENTITY,.011)
		for k in 4:
			_rivet(foot+Y*((k-1.5)*.199)+Z*.031,Z,.024)

func _kerb()->void:
	# Hand-dressed capstones with scarfed shoulders and a recessed bed.
	# Centre the post over a full stone instead of a mortar joint.
	box(-Y*.026,Vector3(2.,.091,.369))
	for i in 2:
		var size:=.942 if i==0 else 1.036
		var p:=X*(-.53 if i==0 else .471)
		paint(Color.WHITE*(.79 if i==0 else .97))
		board(p-Y*(.019+.003*i),Vector3(size,.13,.411-.008*i),Basis.IDENTITY,.022,.95)

func _ashlar()->void:
	# A bonded outer course around the existing solid pier head.
	box(Vector3.ZERO,Vector3(4.478,1.198,10.53))
	for s:float in BOTH:
		for row in 2:
			var y:=(row-.5)*.639
			var count:=3+row
			var span:=4.55/count
			for i in count:
				var d:=sin(i*3.81+row*1.21+s)
				paint(Color.WHITE*(.806+.116*d))
				var p:=Vector3((i+.5)*span-2.275,y,s*(5.09+d*.008))
				board(p,Vector3(span-.012,.623,.413),Basis.IDENTITY,.046+.011*d,.91)
			count=6+row
			span=9.74/count
			for i in count:
				var d:=sin(i*3.44+row*2.851+s)
				paint(Color.WHITE*(.845+.13*d))
				var p:=Vector3(s*(2.08+d*.008),y,(i+.5)*span-4.87)
				bevel(p,Vector3(.4,.621,span-.013),Basis.IDENTITY,.028+.012*d)

func _lamp_foot()->void:
	turned(Vector3.ZERO,[
		Vector2(.138,.025),Vector2(.149,.037),Vector2(.149,.085),
		Vector2(.138,.099),Vector2(.111,.102),Vector2(.093,.131),
		Vector2(.108,.204),Vector2(.109,.25),Vector2(.094,.286),
		Vector2(.091,.831),Vector2(.11,.854),Vector2(.104,.897),
		Vector2(.077,.913)],20)
	for i in 8:
		var d:=Z.rotated(Y,i*TAU/8.)
		rod(Y*.254+d*.104,Y*.874+d*.097,.011,.009,6,false)
		if i%2==1:
			bevel(Y*.071+d*.163,Vector3(.094,.065,.094),Basis.IDENTITY,.012)
			rod(Y*.099+d*.165,Y*.128+d*.165,.021,.021,6)

func _guard()->void:
	# The moulded foot straddles the kerb. The rings are cast in the same
	# piece as the post so there are no coplanar end caps between collars.
	turned(Vector3.ZERO,[
		Vector2(.121,-.025),Vector2(.121,.051),Vector2(.113,.062),Vector2(.087,.062),
		Vector2(.07,.088),Vector2(.066,.139),Vector2(.077,.15),Vector2(.074,.163),
		Vector2(.05,.176),Vector2(.039,.396),Vector2(.06,.426),Vector2(.063,.548),
		Vector2(.047,.564),Vector2(.036,.769),Vector2(.041,.897),Vector2(.06,.926),
		Vector2(.059,.953),Vector2(.072,.968),Vector2(.072,1.023),Vector2(.041,1.051)],12)
	rod(X*.022+Y*.492,X*1.978+Y*.492,.031,.031,9,false)
	# Offset the two flats a little in depth where they cross. Attach the
	# angled brace to the pillar with a proper forged eye above the sill.
	var a:=X*.037+Y*.191
	var b:=X*1.971+Y*.954
	var t:=(b-a).normalized()
	bevel((a+b)*.5,Vector3(a.distance_to(b),.046,.047),Basis(t,Z.cross(t),Z),.007)
	# Two tangent quadrant returns beneath each cap; a single knuckle
	# controls their height. These are load-bearing open castings.
	for sign_x:float in BOTH:
		var end:=X*(1.-sign_x)
		# ring() starts at -X and proceeds through -Y in the XY plane.
		var q:=end+X*sign_x*.211+Y*.815
		ring(q,Z,.18,.016,9,6,PI*1.5 if sign_x>0. else PI,TAU if sign_x>0. else PI*1.5)
		rod(q+Y*.18,q+Y*.224,.028,.042,8,false)

func _cap()->void:
	# The rolled handrail remains continuous at the 2 m gauge. An
	# expansion sleeve, rolled lips and a domed screw break its reflection.
	turned(Y*1.07,[
		Vector2(.054,-.002),Vector2(.054,.051),Vector2(.052,.058),
		Vector2(.048,.071),Vector2(.047,.136),Vector2(.048,1.877),
		Vector2(.05,1.933),Vector2(.054,1.944),Vector2(.054,1.998)],14,Basis(Z,-PI*.5))
	turned(Y*1.07,[
		Vector2(.052,-.079),Vector2(.063,-.072),Vector2(.064,-.063),
		Vector2(.059,-.057),Vector2(.059,.057),Vector2(.064,.063),
		Vector2(.063,.072),Vector2(.052,.079)],16,Basis(Z,-PI*.5))
	for s:float in BOTH:
		_rivet(Y*1.069+Z*s*.058,Z*s,.013)
		_rivet(Y*.49+Z*s*.059,Z*s,.021)

func _shade()->void:
	# Rolled and folded copper sheet with a concave underside, recessed
	# return, bell shoulder, ventilator seat and weather cap.
	turned(Vector3.ZERO,[
		Vector2(.124,.404),Vector2(.265,.407),Vector2(.328,.454),
		Vector2(.391,.451),Vector2(.472,.386),Vector2(.496,.386),
		Vector2(.507,.399),Vector2(.505,.418),Vector2(.496,.427),
		Vector2(.464,.432),Vector2(.409,.468),Vector2(.351,.53),
		Vector2(.319,.584),Vector2(.277,.681),Vector2(.209,.765),
		Vector2(.158,.813),Vector2(.156,.829),Vector2(.171,.847),
		Vector2(.171,.866),Vector2(.145,.887),Vector2(.127,.91),
		Vector2(.088,.932),Vector2(.061,.958)],40)
	for j in 16:
		var d:=Z.rotated(Y,(j+.5)*TAU/16.)
		var q:=Y*.631+d*.301
		# Punched louvres on the air intake, tucked under the hem.
		var frame:=Basis(Y,(j+.5)*TAU/16.)
		bevel(q,Vector3(.082,.031,.021),frame*Basis(X,-.38),.005)

func _copper()->void:
	ring(Y*.401,Y,.502,.012,42,6)
	ring(Y*.855,Y,.169,.011,32,6)
	for i in 8:
		var a:=TAU*i/8.
		var d:=Z.rotated(Y,a)
		var path:=[Y*.42+d*.48,Y*.468+d*.41,Y*.534+d*.352,
			Y*.582+d*.321,Y*.683+d*.277,Y*.768+d*.21,Y*.829+d*.156]
		for j in path.size()-1:
			rod(path[j],path[j+1],.0115,.0115,6,false)
		_rivet(path[0],d,.019)
	# A turned gallery, slotted mounting ring and oil cup beneath the glass.
	turned(Vector3.ZERO,[
		Vector2(.094,-.677),Vector2(.121,-.661),Vector2(.124,-.637),
		Vector2(.113,-.622),Vector2(.162,-.589),Vector2(.192,-.574),
		Vector2(.211,-.539),Vector2(.301,-.528),Vector2(.331,-.513),
		Vector2(.331,-.487),Vector2(.309,-.475),Vector2(.287,-.46)],28)
	for i in 12:
		var d:=Z.rotated(Y,i*TAU/12.)
		_rivet(d*.24-Y*.532,-Y,.016)

func _gas_socket()->void:
	turned(Vector3.ZERO,[
		Vector2(.092,-1.054),Vector2(.153,-1.012),Vector2(.156,-.995),
		Vector2(.152,-.971),Vector2(.181,-.955),Vector2(.209,-.944),
		Vector2(.215,-.923),Vector2(.216,-.863),Vector2(.198,-.846),
		Vector2(.153,-.84),Vector2(.142,-.811),Vector2(.145,-.794),
		Vector2(.128,-.783),Vector2(.118,-.703),Vector2(.132,-.681),
		Vector2(.127,-.66),Vector2(.091,-.609)],28)
	for j in 10:
		var d:=Z.rotated(Y,TAU*j/10.)
		_rivet(d*.212-Y*.897,d,.017)

func _cage()->void:
	for i in 6:
		var d:=Z.rotated(Y,i*TAU/6.)
		rod(d*.287-Y*.473,d*.287+Y*.436,.019,.017,9,false)
		rod(d*.287+Y*.31,d*.403+Y*.428,.016,.021,8)
	for h:float in [-.45,-.32,.28,.42]:
		ring(Y*h,Y,.29,.017,24,6)
	for s:float in BOTH:
		var q:=Z*.31+Y*.015+X*s*.032
		rod(q-Y*.074,q+Y*.077,.022,.022,10)
	bevel(Z*.303,Vector3(.082,.19,.042),Basis.IDENTITY,.011)
	_rivet(Z*.335,Z,.026)

func _finial()->void:
	# A weather spindle in the same 1.6 m envelope as the former plain rod.
	# The socket sits inside the existing sphere. Keep a narrow tapered stem
	# between the mounting collars and the leaf-shaped conductor tip.
	turned(Vector3.ZERO,[
		Vector2(.084,.032),Vector2(.107,.114),Vector2(.129,.154),Vector2(.126,.186),
		Vector2(.108,.199),Vector2(.102,.226),Vector2(.071,.259),Vector2(.067,.312),
		Vector2(.074,.346),Vector2(.082,.36),Vector2(.082,.386),Vector2(.057,.406),
		Vector2(.047,.468),Vector2(.041,.864),Vector2(.049,.946),Vector2(.074,.971),
		Vector2(.075,.991),Vector2(.062,1.005),Vector2(.061,1.033),Vector2(.071,1.045),
		Vector2(.071,1.062),Vector2(.037,1.095),Vector2(.039,1.133),Vector2(.073,1.176),
		Vector2(.087,1.236),Vector2(.076,1.294),Vector2(.048,1.347),Vector2(.031,1.393),
		Vector2(.012,1.535),Vector2(.001,1.6)],20)
	paint(Color("7c907f").srgb_to_linear())
	for h:float in [.211,.328,1.014]:
		ring(Y*h,Y,.108 if h<.3 else .066,.009,20,6)
	paint(Color("fae0ac").srgb_to_linear())
	for i in 6:
		var d:=Z.rotated(Y,TAU*i/6.)
		rod(Y*1.143+d*.043,Y*1.236+d*.087,.008,.011,7,false)
		rod(Y*1.236+d*.087,Y*1.379+d*.035,.011,.004,7,false)

func _oxeye()->void:
	# The vent has a recessed timber throat, individually folded blades,
	# and a standing eyebrow seam protecting the upper half from rain.
	paint(Color("4d6c65").srgb_to_linear())
	rod(-Z*1.85,-Z*.14,.76,.963,40)
	paint(Color("141c20").srgb_to_linear())
	rod(-Z*.152,Z*.008,.878,.835,40)
	var facing:=Basis(X,PI*.5)
	paint(Color("a27547").srgb_to_linear())
	turned(Vector3.ZERO,[
		Vector2(.957,-.153),Vector2(.986,-.122),Vector2(.986,-.09),
		Vector2(.959,-.075),Vector2(.936,-.044),Vector2(.93,.035),
		Vector2(.918,.059),Vector2(.888,.068),Vector2(.873,.094),
		Vector2(.858,.101),Vector2(.811,.111),Vector2(.78,.118),
		Vector2(.738,.101),Vector2(.722,.059),Vector2(.722,-.014)],48,facing)
	paint(Color("ddb078").srgb_to_linear())
	ring(Z*.094,Z,.855,.023,48,8)
	ring(Z*.092,Z,.75,.025,48,8)
	ring(-Z*.085,Z,.977,.025,48,8)
	paint(Color("5b776c").srgb_to_linear())
	ring(-Z*.121,Z,.989,.082,28,8,PI,TAU)
	ring(-Z*.049,Z,.993,.03,28,7,PI,TAU)
	bevel(-Y*.919-Z*.317,Vector3(1.648,.128,1.14),Basis.IDENTITY,.034)
	paint(Color("aa875d").srgb_to_linear())
	board(-Y*.857-Z*.264,Vector3(1.704,.076,1.102),Basis.IDENTITY,.014,.67)
	for i in 16:
		var d:=Y.rotated(Z,(i+.5)*TAU/16.)
		_rivet(d*.809+Z*.107,Z,.026)
	for i in range(-2,3):
		var y:=i*.245
		var length:=2.*sqrt(.602-y*y)
		var angle:=.44+.014*sin(i*3.71+.82)
		var centre:=Y*y+Z*.077
		var turn:=Basis(X,angle)
		paint(Color("819489").darkened(.048*(i+2)).srgb_to_linear())
		board(centre,Vector3(length,.062,.231),turn,.009,.73)
		var drip:=centre+turn.z*.105-turn.y*.028
		paint(Color("52675f").srgb_to_linear())
		rod(drip-X*length*.48,drip+X*length*.48,.018,.018,10)
		for side:float in BOTH:
			_rivet(centre+X*side*(length*.5-.115)+turn.z*.117,turn.z,.016)
	paint(Color("577064").srgb_to_linear())
	turned(Y*.894-Z*.126,[
		Vector2(.128,.0),Vector2(.153,.062),Vector2(.13,.127),Vector2(.107,.153),
		Vector2(.093,.192),Vector2(.103,.221),Vector2(.096,.234),Vector2(.071,.253),
		Vector2(.041,.311),Vector2(.006,.449)],18)
	paint(Color("c49a60").srgb_to_linear())
	ring(Y*1.11-Z*.126,Y,.103,.018,20,6)

func pattern(name:String)->ArrayMesh:
	paint(Color.WHITE)
	match name:
		"rook_bow": _bow()
		"rook_side": _girder()
		"rook_kerb": _kerb()
		"rook_ashlar": _ashlar()
		"lamp_foot": _lamp_foot()
		"gas_socket": _gas_socket()
		"weather_tip": _finial()
		"oxeye": _oxeye()
		"rook_post": _guard()
		"rook_cap": _cap()
		"gas_shade": _shade()
		"gas_copper": _copper()
		"gas_cage": _cage()
		_: return null
	var source:=_source()
	source.generate_lods(55.,-1.,[])
	return source.get_mesh()
