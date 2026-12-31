extends RefCounted
## All line attachment points are measured in the pole frame. The X
## axis follows the kerb and +Z faces the street.
const F=preload("res://scripts/relay_forge.gd")
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const SIDE:=[-1.,1.]
const PIN_Z:=[-.92,.22,1.02,-.37,.37,-.65,-.27,.53,-.31,.27,.68]
const DROP:=[.2,.2,.2,1.4,1.4,3.78,3.78,3.78,4.34,4.34,4.34]
const COUNT:=[3,5,8,11]
const RUBBER:=Color("272933")
const WHITE:=Color("afbeb6")
const OXIDE:=Color("a76847")
const BRASS:=Color("c78647")
const BRONZE_DARK:=Color("816443")
const RACK:=Color("64707a")
const DARK:=Color("393e45")
const ALLOY:=Color("9d9c90")
const CABLE:=4
const ZINC:=5
const COAT:=6
const CHINA:=7
const COPPER:=8
const HATCH:=9
const TANK:=12
const GASKET:=13
const BAKELITE:=14
static var _material:ShaderMaterial
static var _details:Dictionary={}

static func sockets(height:float,kind:int)->PackedVector3Array:
	var result:=PackedVector3Array()
	for j in COUNT[kind]:
		result.append(Vector3(0.,height-DROP[j],PIN_Z[j]))
	return result

static func material()->ShaderMaterial:
	if not _material:
		_material=ShaderMaterial.new()
		_material.shader=preload("res://shaders/vesper/pole_gear.gdshader")
		preload("res://scripts/vesper/avenue.gd").bind_wear(_material)
		_material.set_shader_parameter("stone",preload("res://assets/vesper/wear/concrete_layers_02_diff_2k.jpg"))
		_material.set_shader_parameter("pores",preload("res://assets/vesper/wear/concrete_layers_02_nor_gl_2k.jpg"))
		_material.set_shader_parameter("door",preload("res://assets/vesper/utility_box_01/textures/utility_box_01_diff_1k.jpg"))
		_material.set_shader_parameter("hinges",preload("res://assets/vesper/utility_box_01/textures/utility_box_01_nor_gl_1k.jpg"))
		_material.set_shader_parameter("mill",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
		_material.set_shader_parameter("mill_normal",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
		_material.set_shader_parameter("oxidised",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
		_material.set_shader_parameter("spare_door",preload("res://assets/vesper/utility_box_02/textures/utility_box_02_diff_1k.jpg"))
	return _material

# Small fittings have their own short-range batch. The distribution circuit
# and its silhouette remain continuous when these fittings leave the view.
static func detail(height:float,kind:int,spec:int)->ArrayMesh:
	var id:=Vector3i(roundi(height*1000.),kind,spec)
	if _details.has(id):return _details[id]
	var f:=F.new()
	var pins:=sockets(height,kind)
	var cabinet:=Y*(3.37+.083*(spec%5))+Z*.314
	_hardware(f,pins,height,kind,spec)
	_lockset(f,cabinet,spec,kind)
	if kind>0 and spec%3!=1:
		_terminals(f,Y*(height-2.62)+X*.448,spec)
	if kind>1:
		_slack_loop(f,height,spec)
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},F.FORM)
	_details[id]=mesh
	return mesh

static func fit(f:F,height:float,kind:int,lod:int,spec:=0):
	if lod>=2:return
	var pins:=sockets(height,kind)
	var can:=kind>0 and spec%3!=1
	var cabinet:=Y*(3.37+.083*(spec%5))+Z*.314
	# Switchgear, primary distribution and communications do not share
	# an arm. Cable anchors stay fixed, even across a change in detail.
	var head:=Y*(height-.548)
	var tank:=Y*(height-2.62)+X*.448
	var colour:Color=[Color("748c87"),Color("697585"),Color("937257"),Color("7b856d")][spec%4]
	if lod==1:
		f.paint(RACK,.5,.49,0.,ZINC)
		f.box(head,Vector3(.193,.136,2.31))
		for i in 3:
			f.rod(pins[i]-Y*.31,pins[i]+Y*.019,.094,.072,5)
		for j in [3,5,8]:
			if j<pins.size():f.box(Y*(pins[j].y-.057),Vector3(.118,.163,1.06 if j==3 else 1.532))
		f.paint(colour,.53,.38,0.,COAT)
		if can:
			f.rod(tank-Y*.501,tank+Y*.494,.344,.357,7)
		elif kind>0:f.box(tank-X*.046,Vector3(.57,.83,.492))
		f.box(cabinet,Vector3(.426,.57,.342))
		f.paint(DARK,.69,.19,0.,CABLE)
		f.rod(Vector3(-.158,2.683,.092),Vector3(-.116,height-2.55,.065),.044,.04,4,false)
		if kind>1:f.ring(Y*(height-5.079)+Z*.319,Z,.35,.044,9,3)
		return
	_primary(f,pins,head,kind,spec)
	for j in [3,5,8]:
		if j>=pins.size():break
		var p:=Y*(pins[j].y-.158)
		f.paint(RACK if kind<2 or j==3 else OXIDE,.51,.49,0.,ZINC)
		f.box(p+Z*(.064 if j==8 else .0),Vector3(.109,.087,1.032 if j==3 else 1.546))
		f.paint(DARK,.45,.43,0.,ZINC)
		f.rod(p-Y*.063,p+Y*.063,.158,.158,8,false)
		for i in range(j,j+(2 if j==3 else 3)):
			var pt:=pins[i]
			f.paint(WHITE if j==3 else ALLOY,.31,.26,0.,CHINA if j==3 else ZINC)
			f.rod(pt-Y*.131,pt-Y*.012,.039,.057,5,false)
			f.paint(DARK,.55,.43,0.,ZINC)
			f.rod(pt-X*.065,pt+X*.065,.046,.046,6,false)
	if can:
		_transformer(f,pins,tank,colour,spec)
	elif kind>0:
		_fuses(f,pins,tank,colour)
	if kind>1:
		_spare(f,pins,kind,spec,height)
	_service(f,pins,kind,spec,cabinet,colour)

static func _primary(f:F,pins:PackedVector3Array,head:Vector3,kind:int,spec:int):
	# Each ceramic neck rises through two weather sheds and a rounded lip.
	f.paint(RACK if kind<2 else Color("826754"),.52,.44,0.,ZINC)
	for s:float in SIDE:
		f.box(head+s*X*.068,Vector3(.064,.122,2.314))
		f.rod(head-Y*.693,head+Z*s*.808,.04,.032,5,false)
	f.paint(DARK,.47,.48,0.,ZINC)
	f.rod(head-Y*.755,head-Y*.642,.142,.143,8,false)
	# The braces terminate on through bolts, not on the outer skin of
	# the arm. The ends are visible when looking up along the street.
	for s:float in SIDE:
		var joint:=head+Z*s*.808
		f.paint(RACK,.49,.41,0.,ZINC)
		f.box(joint+Z*.029-Y*.008,Vector3(.221,.158,.19))
	var glaze:Color=[WHITE,Color("7ba397"),Color("a5b0b3")][spec%3]
	for i in 3:
		var p:=pins[i]
		f.paint(glaze,.21,.09,0.,CHINA)
		f.turned(p,[Vector2(.045,-.3),Vector2(.052,-.217),Vector2(.107,-.204),
				Vector2(.054,-.151),Vector2(.1,-.132),Vector2(.048,-.085),
				Vector2(.052,-.017),Vector2(.012,.009)],7)
		f.paint(BRASS,.34,.57,0.,COPPER)
		f.rod(p-X*.079,p+X*.079,.048,.048,6,false)

static func _transformer(f:F,pins:PackedVector3Array,tank:Vector3,colour:Color,spec:int):
	# The tank has a pressed base, crimped flange, lid and two bushings.
	f.paint(colour,.36,.34,0.,TANK)
	f.turned(tank,[Vector2(.0,-.488),Vector2(.299,-.488),Vector2(.334,-.452),
			Vector2(.334,.389),Vector2(.365,.409),Vector2(.365,.452),
			Vector2(.313,.483),Vector2(.0,.503)],18)
	f.paint(ALLOY,.38,.59,0.,ZINC)
	f.rod(tank+Y*.36,tank+Y*.41,.349,.349,18,false)
	f.rod(tank-Y*.404,tank-Y*.367,.34,.34,18,false)
	f.paint(DARK,.42,.58,0.,ZINC)
	for k:float in [-.327,.302]:
		f.box(tank-X*.324+Y*k,Vector3(.352,.078,.448))
	for s:float in SIDE:
		var q:=tank+Z*.169*s+Y*.636
		f.paint(WHITE,.21,.12,0.,CHINA)
		f.turned(q,[Vector2(.054,-.162),Vector2(.069,-.094),Vector2(.04,-.067),
				Vector2(.068,-.056),Vector2(.037,-.017),Vector2(.023,.014)],7)
		var tap:=pins[0 if s<0 else 2]
		f.paint(OXIDE if s>0 and spec%2 else DARK,.44,.23,0.,CABLE)
		_jumper(f,tap,tap+X*.673+Z*s*.257,q+Y*.56+Z*s*.276,q,.023,10)
	# The outlet leaves the tank at an angle, clear of the access plate.
	var face:=(X+Z).normalized()
	var outlet:=tank+face*.444+Y*.091
	f.paint(DARK,.49,.48,0.,ZINC)
	f.rod(outlet-face*.149,outlet-face*.091,.113,.104,12,false)
	f.paint(RACK,.38,.56,0.,ZINC)
	f.rod(outlet-face*.091,outlet-face*.063,.104,.071,12,false)
	f.paint(ALLOY,.42,.63,0.,ZINC)
	f.rod(outlet-face*.076,outlet-face*.032,.078,.075,6)
	f.paint(RUBBER,.49,.09,0.,CABLE)
	f.rod(outlet-face*.039,outlet,.054,.033,8,false)
	f.paint(RUBBER,.52,.15,0.,CABLE)
	_jumper(f,pins[4],pins[4]+X*.732,outlet+face*.277+Y*.134,outlet,.027,10)
	# The maintenance decal is wrapped onto the cylinder in the shader.

static func _fuses(f:F,pins:PackedVector3Array,tank:Vector3,colour:Color):
	var rack:=tank-X*.056
	f.paint(colour,.54,.42,0.,COAT)
	f.bevel(rack,Vector3(.548,.794,.474),Basis.IDENTITY,.049)
	f.paint(ALLOY,.47,.54,0.,ZINC)
	f.box(rack+Y*.413,Vector3(.617,.068,.538))
	f.paint(WHITE,.52,.16,0.,HATCH)
	f.panel(rack+Z*.239,Vector2(.471,.699))
	for i in 3:
		var at:=rack+Y*.605+Z*(i-1)*.167
		f.paint(WHITE,.32,.22,0.,CHINA)
		f.turned(at,[Vector2(.052,-.172),Vector2(.078,-.128),Vector2(.038,-.089),
				Vector2(.069,-.074),Vector2(.028,.006)],6)
		f.paint(DARK,.47,.21,0.,CABLE)
		_jumper(f,pins[i],pins[i]+X*.651,at+Y*.43,at,.024,7)
	for j in 2:
		f.paint(RUBBER,.5,.11,0.,CABLE)
		var boot:=rack+Z*(.132-j*.263)-Y*.378
		_jumper(f,boot,boot-Y*.695,pins[4-j]+Z*(.37-j*.74)-Y*2.15,pins[4-j],.029,10)

static func _spare(f:F,pins:PackedVector3Array,kind:int,spec:int,height:float):
	# Slack hung from a steel keeper. Two staggered connections rise out
	# of the loop, so there is a physical route back to the lashing.
	var p:=Y*(height-5.197+spec%2*.123)+Z*.322
	var radius:=.323+(spec%3)*.036
	f.paint(DARK,.54,.21,0.,CABLE)
	f.ring(p,Z,radius,.046,16,4)
	_jumper(f,p+X*radius,p+X*radius+Y*.715,pins[-1]+X*.33,pins[-1],.028,6)
	var j:=6 if kind==2 else 9
	_jumper(f,p-X*radius,p-X*radius+Y*.594,pins[j]-X*.27,pins[j],.023,6)
	f.paint(ALLOY,.49,.51,0.,ZINC)
	f.box(p+Y*radius-Z*.154,Vector3(.111,.092,.385))
	for a:float in [.27,3.53]:
		var rim:=p+Vector3(cos(a),sin(a),0.)*radius
		f.paint(BRASS,.51,.34,0.,COPPER)
		f.box(rim,Vector3(.113,.065,.12),Basis(Z,a))

static func _service(f:F,pins:PackedVector3Array,kind:int,spec:int,cabinet:Vector3,colour:Color):
	var riser:=Vector3(-.158,2.7,.092)
	var tap:=pins[1] if kind==0 else pins[-2]
	var clamp:=Vector3(-.132,tap.y-.395,.071)
	f.paint(RACK,.46,.43,0.,ZINC)
	f.rod(riser,clamp,.031,.03,7,false)
	f.rod(riser-Y*.024,riser+Y*.097,.048,.049,8,false)
	f.paint(RUBBER,.48,.12,0.,CABLE)
	_jumper(f,clamp,clamp+Y*.32-X*.11,tap-X*.34,tap,.028,6)
	var gland:=cabinet-X*.077-Y*.295
	var feed:=Vector3(-.158,gland.y-.207,.092)
	_jumper(f,feed,feed-Y*.161,gland-Y*.487,gland,.026,12,6)
	f.paint(ALLOY,.39,.61,0.,ZINC)
	f.rod(gland-Y*.08,gland+Y*.01,.049,.046,8,false)
	for y:float in [cabinet.y-.182,cabinet.y+.195,5.16]:
		var p:=Y*y
		f.paint(DARK,.47,.57,0.,ZINC)
		f.rod(p-Y*.034,p+Y*.034,.187,.187,10,false)
		if y<5.:f.box(p+Z*.145,Vector3(.355,.062,.117))
	f.paint(colour,.48,.36,0.,COAT)
	f.bevel(cabinet,Vector3(.457,.614,.309),Basis.IDENTITY,.028)
	f.paint(WHITE,.47,.28,0.,HATCH)
	f.panel(cabinet+Z*.156,Vector2(.41,.561))
	f.paint(ALLOY,.37,.63,0.,ZINC)
	f.box(cabinet+Y*.328+Z*.029,Vector3(.54,.047,.428),Basis(X,.091))
	if kind<2 or spec%2==1:
		f.paint(RACK,.39,.58,0.,ZINC)
		for j in 4:
			f.box(cabinet+Vector3(.231,j*.038-.04,.034),Vector3(.027,.018,.177))

static func _hardware(f:F,pins:PackedVector3Array,height:float,kind:int,spec:int):
	var top:=Y*(height-.548)
	# Cap the hollow casting. The arm is captured by a split saddle,
	# with two bent channels and folded returns rather than square bars.
	f.paint(DARK,.47,.48,0.,ZINC)
	f.rod(Y*(height-.067),Y*(height+.003),.123,.122,16)
	f.paint(RACK,.42,.46,0.,ZINC)
	f.rod(Y*(height+.002),Y*(height+.026),.117,.095,16)
	f.paint(RACK if kind<2 else BRONZE_DARK,.54,.41,0.,ZINC)
	f.rod(top-Y*.109,top+Y*.109,.149,.149,16)
	for side:float in SIDE:
		var saddle:=top+X*.137*side
		f.paint(DARK,.48,.46,0.,ZINC)
		f.bevel(saddle,Vector3(.047,.192,.317),Basis.IDENTITY,.019)
		f.paint(ALLOY,.4,.61,0.,ZINC)
		f.rod(saddle+X*(side*.023),saddle+X*(side*.033),.054,.054,10)
		f.rod(saddle+X*(side*.031),saddle+X*(side*.067),.039,.034,6)
		for d:float in SIDE:
			f.paint(RACK if kind<2 else Color("856951"),.44,.49,0.,ZINC)
			f.box(top+X*(side*.08)+Y*(d*.056),Vector3(.099,.014,2.319))
			f.paint(BRONZE_DARK if kind>1 and spec%2 else DARK,.62,.34,0.,ZINC)
			f.box(top+X*(side*.068)+Z*(d*1.157),Vector3(.046,.089,.005))
	# Banding the lower arms gives each crosspiece a visible attachment
	# at the tapered shaft, including when seen from the pavement.
	for anchor in [3,5,8]:
		if anchor>=pins.size():break
		var y:=Y*(pins[anchor].y-.158)
		for d:float in SIDE:
			f.paint(RACK,.45,.49,0.,ZINC)
			f.box(y+Y*.057*d,Vector3(.132,.018,1.029 if anchor==3 else 1.55))
			var pin:=y+X*(.153*d)
			f.paint(ALLOY,.43,.58,0.,ZINC)
			f.rod(pin-X*.014*d,pin+X*.018*d,.044,.044,8)
			f.rod(pin+X*.014*d,pin+X*.047*d,.032,.031,6)
	# Forged straps surround the pole; projecting lugs secure the braces.
	for d:float in SIDE:
		var foot:=top+Z*(d*.808)
		f.paint(DARK,.48,.47,0.,ZINC)
		f.rod(foot-X*.142,foot+X*.142,.046,.046,6,false)
		f.rod(foot+X*.107,foot+X*.123,.072,.072,10,false)
		f.rod(foot-X*.107,foot-X*.123,.072,.072,10,false)
		f.paint(ALLOY,.38,.62,0.,ZINC)
		f.rod(foot+X*.121,foot+X*.159,.051,.046,6)
		f.rod(foot-X*.121,foot-X*.159,.051,.046,6)
		var toe:=top-Y*.675+Z*.129*d
		f.paint(RACK,.43,.49,0.,ZINC)
		f.box(toe,Vector3(.131,.173,.074))
		f.rod(toe+Z*.028*d,toe+Z*.064*d,.041,.037,6)
	for i in 3:
		var p:=pins[i]
		# Washer, dark ferrule and the tie over the neck of the insulator.
		f.paint(DARK,.44,.41,0.,ZINC)
		f.rod(p-Y*.302,p-Y*.266,.081,.074,10,false)
		f.rod(p-Y*.054,p-Y*.032,.06,.06,10,false)
		f.paint(WHITE.darkened(.13),.22,.06,0.,CHINA)
		f.rod(p-Y*.202,p-Y*.214,.108,.105,12,false)
		f.rod(p-Y*.128,p-Y*.14,.101,.101,12,false)
		for s:float in SIDE:
			var end:=p+X*(s*.074)
			f.paint(BRASS,.38,.62,0.,COPPER)
			f.rod(end-X*.017,end+X*.017,.053,.052,8)
			f.paint(RUBBER,.59,.09,0.,GASKET)
			f.rod(end+X*.008*s,end+X*.147*s,.041,.025,8)
	for i in range(3,pins.size()):
		var p:=pins[i]
		f.paint(ALLOY,.42,.48,0.,ZINC)
		f.rod(p-Y*.114,p-Y*.079,.063,.057,8,false)
		f.paint(BRONZE_DARK,.49,.31,0.,COPPER)
		f.rod(p-Y*.067,p-Y*.042,.071,.068,8,false)
		f.paint(RUBBER,.48,.11,0.,GASKET)
		for s:float in SIDE:
			f.rod(p+X*.051*s,p+X*.093*s,.054,.048,7)
	# The concrete casting has offset step studs. Avoid the cross-street
	# lamp carriers below 6.26m and keep the lead-in on the opposite face.
	for i in 8:
		var outward:=X.rotated(Y,.16)*(-1. if i%2 else 1.)
		var pin:=outward*.142+Y*(4.094+i*.37)
		f.paint(RACK,.54,.39,0.,ZINC)
		f.rod(pin-outward*.021,pin+outward*.034,.037,.033,7)
		f.paint(OXIDE if (spec+i)%3==0 else ALLOY,.49,.48,0.,ZINC)
		f.rod(pin+outward*.03,pin+outward*.177,.018,.016,6,false)
		f.rod(pin+outward*.168,pin+outward*.192,.026,.023,6)
	if kind==0:return
	# Earthing conductor with stand-offs. These are real clips, so
	# the line does not disappear into the tapered shaft halfway down.
	var base:=Y*2.82+Vector3(.148,0.,-.107)
	var high:=Y*(height-2.9)+Vector3(.122,0.,-.086)
	f.paint(Color("6e7058"),.54,.31,0.,CABLE)
	f.rod(base,high,.011,.011,5,false)
	for i in 6:
		var pin:=base.lerp(high,i*.2)
		f.paint(ALLOY,.41,.48,0.,ZINC)
		f.box(pin+Vector3(-.018,0.,.011),Vector3(.088,.037,.068))
	f.paint(Color("6e7058"),.54,.31,0.,CABLE)
	_jumper(f,base,base-Y*.346,Vector3(.076,2.77,.307),Vector3(.076,3.083+.083*(spec%5),.307),.011,8)

static func _lockset(f:F,cabinet:Vector3,spec:int,kind:int):
	var lid:=cabinet+Y*.328+Z*.029
	var tilt:=Basis(X,.091)
	# Folded metal eaves, their dark return, back lip and shadow gap.
	f.paint(DARK,.45,.43,0.,ZINC)
	f.box(lid+tilt*Vector3(.0,-.026,.207),Vector3(.538,.046,.027),tilt)
	f.box(lid+tilt*Vector3(.0,-.016,-.207),Vector3(.537,.067,.025),tilt)
	f.paint(ALLOY,.41,.51,0.,ZINC)
	f.rod(lid+tilt*Vector3(-.26,-.043,.217),lid+tilt*Vector3(.26,-.043,.217),.009,.009,8)
	for s:float in SIDE:
		f.box(lid+tilt*Vector3(.26*s,-.023,.0),Vector3(.02,.046,.401),tilt)
		# Three-part hinge pin with end caps and captive plates.
		var pin:=cabinet-X*.216+Y*(.161*s)+Z*.143
		f.paint(RACK,.53,.46,0.,ZINC)
		f.box(pin+X*.028+Z*.012,Vector3(.065,.067,.015))
		f.paint(DARK,.41,.5,0.,ZINC)
		f.rod(pin-Y*.026,pin+Y*.026,.024,.024,9,false)
		f.paint(ALLOY,.47,.56,0.,ZINC)
		for d:float in SIDE:
			f.rod(pin+Y*(d*.026),pin+Y*(d*.048),.023,.022,9,false)
			f.rod(pin+Y*(d*.048),pin+Y*(d*.06),.024,.018,9)
	# Project the catch beyond the rain gasket and let the key barrel
	# read as a dark core, rather than a second copy of the door texture.
	var lock:=cabinet+X*.173+Z*.187
	f.paint(DARK,.38,.5,0.,ZINC)
	f.box(lock-Z*.022,Vector3(.042,.127,.029))
	f.bevel(lock,Vector3(.047,.143,.029),Basis.IDENTITY,.01)
	f.paint(ALLOY,.39,.64,0.,ZINC)
	f.rod(lock+Z*.011,lock+Z*.043,.021,.018,10)
	f.paint(RUBBER,.5,.19,0.,GASKET)
	f.box(lock+Z*.044,Vector3(.004,.019,.002))
	f.paint(BRONZE_DARK if spec%2 else RACK,.42,.55,0.,ZINC)
	f.pipe([lock+Y*.046,lock+Y*.052+Z*.039,lock+Y*.037+Z*.052,lock-Y*.058+Z*.052],.008,6)
	var gland:=cabinet-X*.077-Y*.295
	f.paint(DARK,.43,.39,0.,ZINC)
	f.rod(gland-Y*.034,gland-Y*.012,.061,.061,12,false)
	f.paint(ALLOY,.41,.52,0.,ZINC)
	f.rod(gland-Y*.056,gland-Y*.028,.053,.056,6)
	f.paint(RUBBER,.53,.087,0.,GASKET)
	f.rod(gland-Y*.133,gland-Y*.065,.028,.047,10)
	for i in 3:
		var p:=gland-Y*(.086+i*.013)
		f.rod(p,p-Y*.006,.047-.004*i,.045-.004*i,8,false)
	# The metal riser ends in a T fitting clamping the downward service loop.
	var source:=Vector3(-.158,gland.y-.207,.092)
	f.paint(RACK,.47,.57,0.,ZINC)
	f.rod(source-Y*.078,source+Y*.045,.047,.047,14)
	f.paint(ALLOY,.47,.53,0.,ZINC)
	f.rod(source+Y*.026,source+Y*.047,.052,.052,12)
	f.rod(source-Y*.092,source-Y*.071,.049,.049,12)
	f.rod(source+Z*.014-Y*.053,source+Z*.044-Y*.081,.046,.044,8)
	f.paint(DARK,.59,.13,0.,GASKET)
	f.rod(source+Z*.031-Y*.067,source+Z*.073-Y*.107,.041,.029,12)
	if kind>0:
		var earth:=cabinet+X*.076-Y*.304-Z*.007
		f.paint(BRONZE_DARK,.46,.38,0.,COPPER)
		f.rod(earth+Y*.003,earth-Y*.027,.029,.028,6)
		f.paint(RUBBER,.48,.15,0.,GASKET)
		f.rod(earth-Y*.021,earth-Y*.054,.023,.015,8)

static func _terminals(f:F,p:Vector3,spec:int):
	# Rolled edge of the oil tank and a narrow elastomer joint.
	f.paint(DARK,.51,.29,0.,GASKET)
	f.rod(p+Y*.386,p+Y*.409,.357,.363,24,false)
	f.paint(ALLOY,.43,.58,0.,ZINC)
	f.ring(p+Y*.449,Y,.359,.012,28,5)
	f.ring(p-Y*.447,Y,.329,.012,28,5)
	for i in 4:
		var at:=p+Z.rotated(Y,i*TAU/4.)*.346+Y*.403
		f.rod(at-Y*.053,at+Y*.054,.026,.026,8,false)
		for s:float in SIDE:
			f.rod(at+Y*(.043*s),at+Y*(.071*s),.033,.029,6)
	for s:float in SIDE:
		var q:=p+Z*.169*s+Y*.636
		f.paint(DARK,.52,.46,0.,GASKET)
		f.rod(q-Y*.158,q-Y*.122,.087,.076,10)
		f.paint(ALLOY,.43,.57,0.,ZINC)
		f.rod(q-Y*.127,q-Y*.103,.073,.067,6)
		f.paint(BRASS,.45,.51,0.,COPPER)
		f.rod(q-Y*.026,q+Y*.023,.038,.042,8)
		f.paint(BRONZE_DARK if spec%2 else RACK,.51,.53,0.,ZINC)
		var lug:=p-X*.331+Y*(s*.314)
		f.box(lug,Vector3(.041,.18,.53))
		for k:float in SIDE:
			var end:=lug+Z*(k*.231)
			f.rod(end-X*.014,end+X*.044,.032,.029,6)
	# Drain valve and blind plug, with a dry shadow under the recessed base.
	var at:=p+Z*.086+X*.114-Y*.488
	f.paint(DARK,.54,.52,0.,ZINC)
	f.rod(at,at-Y*.022,.089,.081,12)
	f.paint(BRONZE_DARK,.47,.43,0.,COPPER)
	f.rod(at-Y*.019,at-Y*.097,.046,.035,8,false)
	f.paint(ALLOY,.46,.57,0.,ZINC)
	f.rod(at-Y*.077,at-Y*.118,.05,.051,6)
	f.paint(RACK,.41,.53,0.,ZINC)
	var face:=(X+Z).normalized()
	for i in 4:
		var flange:=p+face*.345+Y*.091+Y.rotated(face,i*PI*.5+.51)*.087
		f.rod(flange-face*.017,flange+face*.024,.014,.015,6)

static func _slack_loop(f:F,height:float,spec:int):
	var hub:=Y*(height-5.197+spec%2*.123)+Z*.322
	var radius:=.323+(spec%3)*.036
	var lean:=(Z+X*.051+Y*.023).normalized()
	f.paint(Color("202327"),.46,.15,0.,CABLE)
	f.ring(hub+Z*.037+Y*.016,lean,radius+.034,.016,25,5)
	f.ring(hub+Z*.049-X*.012,lean,radius-.021,.015,26,4)
	f.paint(ALLOY,.48,.51,0.,ZINC)
	for angle:float in [.27,3.53,1.64]:
		var p:=hub+Vector3(cos(angle),sin(angle),0.)*radius
		var band:=Vector3(-sin(angle),cos(angle),0.)
		f.rod(p-band*.022+Z*.008,p+band*.022+Z*.008,.073,.071,9)

# A low-sided sweep gives every drooping lead continuous normals; unlike
# individual rods the outside of each bend has no daylight cracks.
static func _jumper(f:F,a:Vector3,b:Vector3,c:Vector3,d:Vector3,r:float,n:int,facets:=4):
	var axis:=Z
	var prior:=a
	var along:=.0
	for i in n+1:
		var t:=float(i)/n
		var p:=a.bezier_interpolate(b,c,d,t)
		var tangent:=a.bezier_derivative(b,c,d,t).normalized()
		if absf(tangent.dot(axis))>.997:axis=X if absf(tangent.x)<.9 else Y
		var normal:=tangent.cross(axis).normalized()
		axis=normal.cross(tangent)
		along+=prior.distance_to(p)
		prior=p
		var base:=f._pos.size()
		for j in facets+1:
			var angle:=TAU*j/facets
			var radial:=axis*cos(angle)+normal*sin(angle)
			f._v(p+radial*r,radial,Vector2(angle*r,along),Vector2(1000.,r))
		if i==0:continue
		for j in facets:
			var l:=base+j
			var prev:=l-facets-1
			f._idx.append_array([prev,l,prev+1,prev+1,l,l+1])
