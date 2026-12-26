extends RefCounted
## Work surfaces are the local XZ plane, +Z towards the customer. Keep all
## of the moving parts, paper, handles and inscriptions on the furniture.
const Batch = preload("batch.gd")
const Atlas = preload("atlas.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const WALNUT := Color("654330")
const DARK := Color("39281f")
const GILT := Color("bc9153")
const COPPER := Color("9d5e3c")
const IRON := Color("343337")
const IVORY := Color("d9c9a5")
const INK := Color("201c1c")
const JADE := Color("234b45")
const WINE := Color("652d29")
const SADDLE := Color("774632")
const HEMP := Color("a38a66")
const MILK := Color("d6c7a6")
const PAINT := [JADE,WINE,Color("445238"),Color("363a4a"),Color("254050")]
var b: Batch
var frame := Transform3D.IDENTITY
var parent: Node3D
var origin := Vector3.ZERO
var font := SystemFont.new()
var print_run := []
var type_cache := {}

func _init() -> void:
	font.font_names = PackedStringArray(["Georgia","Baskerville","Times New Roman","Liberation Serif"])
	font.font_weight = 700

func _begin(batch: Batch, pos: Vector3, yaw: float, distance := 34.) -> void:
	parent = batch.root
	origin = batch.shift
	frame = Transform3D(Basis(Y,yaw),pos)
	b = batch.detail(pos,distance)

func _end() -> void:
	if not print_run.is_empty():
		var key := "station_ink_%s" % print_run.hash()
		if not b.palette.meshes.has(key):
			var tool := SurfaceTool.new()
			for entry: Array in print_run:
				var glyphs: String = entry[0]
				if not type_cache.has(glyphs):
					var type := TextMesh.new()
					type.font = font
					type.text = glyphs
					type.font_size = 38
					type.depth = 0.
					type.curve_step = 1.7
					type_cache[glyphs] = type
				var mesh: TextMesh = type_cache[glyphs]
				var bounds := mesh.get_aabb()
				var size := minf(entry[2]/maxf(.001,bounds.size.y),entry[3]/maxf(.001,bounds.size.x))
				var rot: Basis = entry[4].scaled(Vector3.ONE*size)
				tool.append_from(mesh,0,Transform3D(rot,entry[1]-rot*bounds.get_center()))
			b.palette.meshes[key] = tool.commit()
		b.part(key,frame.origin,Vector3.ONE,INK,"paper",frame.basis)
		print_run.clear()
	b = null
	parent = null

func _box(p: Vector3, size: Vector3, tint: Color, mat := "wood", basis := Basis.IDENTITY) -> void:
	b.part("box",frame*p,size,tint,mat,frame.basis*basis)

func _rod(a: Vector3, end: Vector3, r: float, tint := GILT, mat := "brass") -> void:
	b.rod(frame*a,frame*end,r,tint,mat)

func _orb(p: Vector3, size: Vector3, tint: Color, mat := "brass") -> void:
	b.part("sphere",frame*p,size,tint,mat,frame.basis)

func _rim(p: Vector3, dia: float, tint: Color, basis := Basis.IDENTITY, mat := "brass") -> void:
	b.part("torus",frame*p,Vector3.ONE*dia,tint,mat,frame.basis*basis)

func _text(p: Vector3, text: String, height: float, width: float, colour := IVORY, basis := Basis.IDENTITY) -> void:
	# All printed matter on the same fixture shares one cached surface.
	if colour==INK:
		print_run.append([text,p,height*.73,width,basis])
		return
	var label := Label3D.new()
	label.text = text
	label.font = font
	label.font_size = 56
	label.pixel_size = minf(height/56.,width/maxf(1.,font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1.,56).x))
	label.transform = Transform3D(frame.basis*basis,frame*p+origin)
	label.modulate = colour.darkened(.12)
	label.outline_size = 0
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.visibility_range_end = 17.
	label.visibility_range_end_margin = 1.6
	parent.add_child(label)

func _work_light(source: Vector3, target: Vector3, energy: float) -> void:
	b.task(frame*source,frame*target,Color("ffdb9f"),energy,3.2,53.,.068,Color("8b4a28"),1.45)

# Turn a radial profile once. An inside lip and a recessed, shaded interior
# distinguish the china and metalware from capped cylinders at arm's length.
func _turned(key: String, p: Vector3, profile: Array, tint: Color, mat: String) -> void:
	if not b.palette.meshes.has(key):
		const SIDES := 24
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var uv := PackedVector2Array()
		var idx := PackedInt32Array()
		for j in profile.size():
			var q: Vector2 = profile[j]
			var direction: Vector2 = profile[mini(j+1,profile.size()-1)]-profile[maxi(j-1,0)]
			for i in SIDES+1:
				var t := i*TAU/SIDES
				var ray := Vector3(cos(t),0,-sin(t))
				var k := verts.size()
				verts.append(ray*q.x+Y*q.y)
				normals.append((ray*direction.y-Y*direction.x).normalized())
				uv.append(Vector2(t*.17,q.y))
				if j+1<profile.size() and i<SIDES:
					var u := k+SIDES+1
					idx.append_array(PackedInt32Array([k,u,k+1,k+1,u,u+1]))
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = verts
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_TEX_UV] = uv
		data[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		b.palette.meshes[key] = mesh
	b.part(key,frame*p,Vector3.ONE,tint,mat,frame.basis)

func _ticket_stack(p: Vector3, tint: Color, count: int) -> void:
	for j in count:
		_box(p+Y*(j+.5)*.007,Vector3(.166,.007,.095),tint.darkened(.24 if j%2 else .04),"paper",Basis(Y,.042*sin(j*4.31)))
	_box(p+Y*count*.007,Vector3(.033,.003,.098),WINE,"cloth")
	for s: float in BOTH:
		_box(p+Y*(count*.0035)+Z*.048*s,Vector3(.033,count*.007,.003),WINE,"cloth")
	var top := p+Y*(count*.007+.002)
	for s: float in BOTH:
		_text(top+X*s*.048,"No 421" if s>0. else "B.R.",.014,.053,INK,Basis(X,-PI*.5))
		for k: float in BOTH:
			_box(top+X*s*.049+Z*k*.027,Vector3(.053,.001,.002),INK,"paper")

func _paper(p: Vector3, w: float, d: float, title: String, angle: float) -> void:
	var rot := Basis(Y,angle)
	_box(p+Y*.002,Vector3(w,.004,d),IVORY,"paper",rot)
	_text(p+Y*.005-rot.z*d*.36,title,w*.098,w*.86,INK,rot*Basis(X,-PI*.5))
	for j in 9:
		var q := p+Y*.0045+rot.z*d*(j*.071-.21)
		for s: float in BOTH:
			var length := .34+.045*sin(j*4.+s)
			_box(q+rot.x*w*(s*.217+(length-.34)*.5),Vector3(w*length,.0014,.003),DARK,"paper",rot)
			_box(q+rot.x*w*(s*.217+(length-.34)*.4)+rot.z*d*.021,Vector3(w*length*.92,.0014,.0018),DARK,"paper",rot)
	_box(p+Y*.0045,Vector3(.002,.0014,d*.57),DARK,"paper",rot)

func _parcel(p: Vector3, size: Vector3, tint: Color, seal: Color) -> void:
	var mid := p+Y*size.y*.5
	_box(mid,size,tint,"paper")
	for s: float in BOTH:
		var a := mid+Z*s*(size.z*.5+.001)
		_box(a,Vector3(size.x*.94,.022,.004),tint.darkened(.11),"paper")
		for dx: float in BOTH:
			var edge := a+X*size.x*dx*.5
			for dy: float in BOTH:
				_rod(edge+Y*dy*(size.y*.48),edge-X*dx*size.y*.45,.002,tint.darkened(.21),"paper")
		var u := a+X*size.x*.13
		_rod(u-Y*size.y*.5,u+Y*size.y*.5,.005,HEMP,"rope")
		var side := mid+X*s*(size.x*.5+.001)
		_rod(side-Y*size.y*.5,side+Y*size.y*.5,.005,HEMP,"rope")
	var top := p+Y*(size.y+.003)
	_rod(top-X*size.x*.5,top+X*size.x*.5,.005,HEMP,"rope")
	_rod(top-Z*size.z*.5+X*size.x*.13,top+Z*size.z*.5+X*size.x*.13,.005,HEMP,"rope")
	_orb(top+X*size.x*.13+Y*.007,Vector3(.047,.014,.041),seal,"wax")
	_box(top-X*size.x*.22+Z*size.z*.21,Vector3(size.x*.33,.004,size.z*.25),IVORY,"paper",Basis(Y,-.12))
	var stamp := mid-X*size.x*.28+Y*size.y*.214+Z*(size.z*.5+.006)
	_box(stamp,Vector3(size.x*.28,size.y*.21,.003),IVORY,"paper",Basis(Z,-.09))
	_text(stamp+Z*.002,"P.P.  6d",.025,size.x*.24,INK,Basis(Z,-.09))
	for j in 3:
		_box(top-X*size.x*.22+Z*size.z*(.16+.06*j)+Y*.003,Vector3(size.x*.23,.002,.002),IRON,"paper",Basis(Y,-.12))

func _bell(p: Vector3) -> void:
	_turned("call_bell",p,[Vector2(.086,0),Vector2(.086,.013),Vector2(.064,.022),Vector2(.061,.028),
		Vector2(.079,.035),Vector2(.078,.055),Vector2(.07,.073),Vector2(.049,.094),Vector2(.025,.102),Vector2(0,.103)],GILT,"brass")
	_rod(p+Y*.097,p+Y*.127,.009,INK,"iron")
	_orb(p+Y*.13,Vector3(.049,.018,.049),WALNUT,"wood")
	_rod(p+Y*.021,p+Y*.026,.072,DARK,"wood")

func _dial(p: Vector3, radius: float, angle: float, units: String, step := 0) -> void:
	_rod(p-Z*radius*.42,p,radius,IRON,"iron")
	_rod(p,p+Z*.008,radius*.924,IVORY,"ceramic")
	_rim(p+Z*.008,radius*2.03,GILT,Basis(X,PI*.5))
	for j in 31:
		var arm := Basis(Z,2.36-j*4.72/30.)
		_box(p+arm.y*radius*.722+Z*.01,Vector3(radius*(.02 if j%5 else .04),radius*(.08 if j%5 else .18),.003),INK,"enamel",arm)
		if j%5==0 and step>0:
			_text(p+arm.y*radius*.5+Z*.012,str(int(j/5.)*step),radius*.161,radius*.31,INK)
	var direction := Basis(Z,angle).y
	_rod(p-direction*radius*.23+Z*.016,p+direction*radius*.67+Z*.016,.005,WINE,"iron")
	_rod(p+Z*.014,p+Z*.026,.013)
	_text(p-Y*radius*.409+Z*.014,units,radius*.194,radius*.44,INK)

func _samovar(p: Vector3) -> void:
	_turned("tea_boiler",p,[Vector2(.163,0),Vector2(.169,.019),Vector2(.156,.042),Vector2(.111,.053),
		Vector2(.084,.117),Vector2(.09,.18),Vector2(.19,.246),Vector2(.212,.308),Vector2(.199,.424),
		Vector2(.163,.548),Vector2(.175,.573),Vector2(.19,.585),Vector2(.172,.599),Vector2(.149,.61),
		Vector2(.098,.639),Vector2(.073,.659),Vector2(.073,.728),Vector2(.082,.741),Vector2(.066,.749),
		Vector2(.058,.74),Vector2(.058,.612)],COPPER,"brass")
	for h: float in [.068,.151,.582,.729]:
		var radius := .113 if h<.16 else (.195 if h<.6 else .082)
		_rod(p+Y*h,p+Y*(h+.016),radius)
	for side: float in BOTH:
		var q := p+X*side*.273
		for h: float in [.31,.482]:
			_rod(p+Y*h,q+Y*h,.018)
			_orb(q+Y*h,Vector3.ONE*.049,GILT)
		_rod(q+Y*.319,q+Y*.476,.024,DARK,"wood")
	var tap := p+Y*.282+Z*.31
	_rod(p+Y*.282,tap,.024)
	_rod(tap+Y*.035,tap-Y*.073,.021)
	_rod(tap+Y*.031,tap+Y*.093,.011,IRON,"iron")
	_rod(tap+Y*.091-X*.059,tap+Y*.091+X*.059,.015,DARK,"wood")
	_rod(tap-Y*.073,tap-Y*.079,.014,INK,"iron")
	_dial(p+Y*.452+Z*.215,.068,.37,"PSI")

func _china(p: Vector3) -> void:
	_turned("saucer",p,[Vector2(.04,0),Vector2(.061,.004),Vector2(.099,.019),Vector2(.103,.023),
		Vector2(.098,.025),Vector2(.056,.011),Vector2(0,.011)],MILK,"ceramic")
	_turned("tea_cup",p+Y*.011,[Vector2(.029,0),Vector2(.029,.009),Vector2(.042,.016),
		Vector2(.049,.032),Vector2(.056,.072),Vector2(.059,.079),Vector2(.055,.079),Vector2(.052,.071),
		Vector2(.045,.034),Vector2(.032,.018),Vector2(.01,.009)],MILK,"ceramic")
	_rod(p+Y*.074,p+Y*.078,.052,Color("633213"),"bottle")
	_rod(p+Y*.073,p+Y*.076,.057,JADE,"ceramic")
	_rim(p+X*.062+Y*.059,.053,MILK,Basis(X,PI*.5),"ceramic")
	_rod(p-X*.093+Z*.042+Y*.025,p-X*.152+Z*.099+Y*.011,.004,GILT)
	_orb(p-X*.087+Z*.035+Y*.025,Vector3(.022,.009,.039),GILT)

func _tea() -> void:
	_samovar(Vector3(-.81,0,-.064))
	_china(Vector3(-.81,0,.244))
	_box(Vector3(.14,.013,.045),Vector3(.91,.026,.48),DARK)
	for s: float in BOTH:
		_box(Vector3(.14,.041,.045+.231*s),Vector3(.91,.038,.016),WALNUT)
		_box(Vector3(.14+.449*s,.041,.045),Vector3(.017,.043,.48),GILT,"brass")
		_china(Vector3(.14+.278*s,.026,.071))
	_turned("milk_jug",Vector3(.133,.026,.07),[Vector2(.046,0),Vector2(.069,.044),Vector2(.053,.139),
		Vector2(.044,.17),Vector2(.055,.188),Vector2(.048,.188),Vector2(.038,.164)],JADE,"ceramic")
	_rim(Vector3(.19,.135,.07),.085,GILT,Basis(X,PI*.5))
	for i in 3:
		var p := Vector3(.795+.195*i,0,-.03+sin(i)*.17)
		var h := .276-.056*i
		_rod(p,p+Y*h,.091,JADE if i%2 else WINE,"enamel")
		_rod(p+Y*h,p+Y*(h+.017),.094)
		_rod(p,p+Y*.009,.094)
		_orb(p+Y*(h+.028),Vector3(.034,.026,.034),GILT)
		_text(p+Y*h*.55+Z*.096,["BLACK","GREEN","SPICE"][i],.031,.126)

func _post() -> void:
	# Dial weight scale with cast base, suspended pan and adjustable feet.
	var p := Vector3(-.54,0,.055)
	_box(p+Y*.051,Vector3(.516,.088,.386),JADE,"enamel")
	_box(p+Y*.101,Vector3(.53,.021,.398),GILT,"brass")
	for dx: float in BOTH:
		for dz: float in BOTH:
			_rod(p+X*dx*.215+Z*dz*.15,p+X*dx*.215+Z*dz*.15+Y*.023,.026)
	_rod(p+Y*.08,p+Y*.581,.101,JADE,"enamel")
	_rod(p+Y*.44,p+Y*.612,.047)
	_dial(p+Vector3(0,.321,.175),.203,-.47,"LB",2)
	_box(p+Y*.052+Z*.196,Vector3(.23,.049,.008),GILT,"brass")
	_text(p+Y*.052+Z*.201,"GALE  &  CO.",.026,.205,INK)
	_box(p+Y*.604,Vector3(.674,.024,.492),IRON,"iron")
	_box(p+Y*.624,Vector3(.691,.02,.503),GILT,"brass")
	_parcel(p+Y*.634,Vector3(.43,.245,.29),HEMP,WINE)
	_parcel(Vector3(.325,0,-.004),Vector3(.611,.226,.372),Color("bd9161"),WINE)
	_parcel(Vector3(.376,.226,-.02),Vector3(.398,.171,.31),Color("ac8359"),JADE)
	_ticket_stack(Vector3(.434,0,.311),IVORY,9)
	_paper(Vector3(.953,0,.187),.296,.35,"POSTAL ORDERS",.15)
	_rod(Vector3(.982,.005,-.113),Vector3(.982,.084,-.113),.047,WINE,"wax")
	_rod(Vector3(.982,.084,-.113),Vector3(.982,.163,-.113),.019)
	_orb(Vector3(.982,.178,-.113),Vector3(.072,.069,.072),DARK,"wood")

func _tickets(city: int) -> void:
	var p := Vector3(-.475,0,.025)
	_box(p+Y*.037,Vector3(.44,.074,.392),INK,"iron")
	_box(p+Y*.082,Vector3(.403,.022,.364),GILT,"brass")
	_box(p+Y*.108+Z*.033,Vector3(.273,.031,.279),WINE,"leather")
	_ticket_stack(p+Y*.124+Z*.077,IVORY,2)
	for s: float in BOTH:
		var q := p+X*.133*s-Z*.117
		_rod(q+Y*.089,q+Y*.439,.035,JADE,"enamel")
		for h: float in [.09,.142,.378,.43]: _rod(q+Y*h,q+Y*(h+.03),.046)
	_box(p+Y*.458-Z*.035,Vector3(.362,.104,.269),JADE,"enamel")
	_box(p+Y*.496-Z*.035,Vector3(.373,.022,.274),GILT,"brass")
	_rod(p+Y*.22+Z*.05,p+Y*.584+Z*.05,.038)
	_box(p+Y*.238+Z*.05,Vector3(.18,.042,.114),IRON,"iron")
	for i in 7:
		_rim(p+Y*(.282+i*.016)+Z*.05,.1,IRON,Basis(X,.096),"iron")
	var pivot := p+Y*.583+Z*.05
	for s: float in BOTH:
		_box(p+Y*.55+Z*(.05+s*.043),Vector3(.093,.103,.018),JADE,"enamel")
		_rod(pivot+Z*s*.051,pivot+Z*s*.065,.023)
		_rod(p+Y*.013+X*.18*s+Z*.198,p+Y*.013+X*.18*s+Z*.208,.009)
	_rod(pivot-Z*.053,pivot+Z*.053,.036,COPPER)
	_rod(pivot,pivot+Vector3(.289,.166,0),.019)
	_rod(pivot+Vector3(.246,.141,0),pivot+Vector3(.415,.239,0),.032,DARK,"wood")
	_orb(pivot+Vector3(.415,.239,0),Vector3.ONE*.064,DARK,"wood")
	_box(p+Y*.041+Z*.198,Vector3(.187,.038,.009),GILT,"brass")
	_text(p+Y*.041+Z*.204,"SERIES   IV",.023,.169,INK)
	_text(p+Y*.452+Z*.109,"B   R",.043,.162)
	_box(Vector3(.377,.009,.074),Vector3(.679,.018,.501),JADE,"leather")
	_paper(Vector3(.395,.018,.078),.467,.443,"MAIN LINE",-.14)
	_rod(Vector3(.116,.028,.244),Vector3(.148,.028,-.071),.01,WINE,"wood")
	_rod(Vector3(.116,.028,.245),Vector3(.112,.028,.275),.007)
	for i in 3:
		var fee := Vector3(-.953+i*.077,.003,-.071+sin(3.9*i)*.064)
		for j in (2+i*2):
			_rod(fee+Y*(j*.005-.003),fee+Y*(j*.005+.002),.026,GILT if j%2 else COPPER)
		_rim(fee+Y*((2+i*2)*.005-.003),.049,GILT)
	_ticket_stack(Vector3(.903,0,.231),IVORY,11)
	_bell(Vector3(-.96,0,.238))
	var destination: String = Atlas.NAMES[(city+1)%5].to_upper()
	_box(Vector3(.97,.234,-.18),Vector3(.594,.468,.044),DARK)
	_box(Vector3(.97,.235,-.152),Vector3(.552,.421,.019),JADE,"enamel")
	_text(Vector3(.97,.328,-.141),destination,.063,.475)
	_text(Vector3(.97,.171,-.141),"NEXT   8.45",.059,.456)
	for s: float in BOTH: _box(Vector3(.97,.235+s*.168,-.14),Vector3(.507,.006,.004),GILT,"brass")

func _news(city: int) -> void:
	for i in 3:
		var p := Vector3((i-1)*.77,0,.031)
		var bundle := ["THE GAZETTE","EVENING MAIL","THE DISPATCH"]
		for j in 9+i*6:
			_box(p+Y*(j+.5)*.009,Vector3(.55,.009,.382),IVORY.darkened(.05+.023*(j%4)),"paper",Basis(Y,.036*sin(j)))
		var top := p+Y*(9+i*6)*.009
		_paper(top,.55,.382,bundle[(i+city)%3],0.)
		for s: float in BOTH:
			var q := p+X*s*.19
			_rod(q+Z*.195,q+Z*.195+Y*(9+i*6)*.009,.005,HEMP,"rope")
			_rod(top+X*s*.19+Z*.195+Y*.006,top+X*s*.19-Z*.195+Y*.006,.005,HEMP,"rope")
	_bell(Vector3(-1.203,0,.234))

func _pigeonhole(q: Vector3, seed_id: int, shop: String) -> void:
	# Goods lean against the back of the sorter, clear of the front ledge.
	if shop=="TEA   ROOM":
		for s: float in BOTH:
			var jar := q+X*s*.079+Y*.016+Z*.065
			var h := .154+.017*sin(s+seed_id)
			_rod(jar,jar+Y*h,.063,PAINT[posmod(seed_id+int(s),5)],"enamel")
			_rod(jar+Y*h,jar+Y*(h+.012),.067)
			_rod(jar+Y*.011,jar+Y*.017,.064)
			_box(jar+Y*.08+Z*.062,Vector3(.074,.053,.007),HEMP,"paper")
			_text(jar+Y*.079+Z*.066,"No %d" % (seed_id+int(s)+2),.02,.064,INK)
	elif shop=="ROYAL   MAIL":
		for i in 6:
			var packet := q+X*(i-2.5)*.039+Y*.105+Z*.033
			_box(packet,Vector3(.033,.18,.25),IVORY.darkened(.033*((seed_id+i)%6)),"paper",Basis(Z,.17))
		_box(q+Y*.1+Z*.166,Vector3(.252,.027,.008),WINE,"cloth")
	else:
		var count := 3+seed_id%3
		for k in count:
			_box(q+Y*(.036+k*.039)+X*sin(k*3.52)*.012,Vector3(.235,.036,.296),IVORY.darkened(k*.057),"paper",Basis(Y,.073*sin(k+seed_id)))
		if shop=="NEWS   AGENT":
			_rod(q+Z*.155+Y*.016,q+Z*.155+Y*(.018+count*.039),.007,HEMP,"rope")
			_rod(q+Z*.155+Y*(.018+count*.039),q-Z*.153+Y*(.018+count*.039),.007,HEMP,"rope")

func kiosk(batch: Batch, p: Vector3, front: float, title: String, city: int) -> void:
	_begin(batch,p+Y*1.15+Z*front*2.14,0. if front>0. else PI)
	# A dark recess, drawers and sorter, with an over-counter opaline lamp.
	_box(Vector3(0,.822,-1.012),Vector3(3.32,1.656,.048),DARK)
	for s: float in BOTH:
		_box(Vector3(1.603*s,.812,-.431),Vector3(.058,1.65,1.19),WALNUT)
		_box(Vector3(1.617*s,.805,.208),Vector3(.091,1.69,.094),GILT,"brass")
		_box(Vector3(1.513*s,.807,.236),Vector3(.068,1.72,.095),JADE,"enamel")
	_box(Vector3(0,-.047,.46),Vector3(3.25,.018,.031),GILT,"brass")
	# Broken ridges on the lip catch grazing light where parcels slide over it.
	for j in 16:
		var groove := Vector3(sin(j*3.73)*1.174,.0001,.428+.025*sin(j*1.42))
		_rod(groove,groove+Vector3(.037*sin(j*1.57),0,-.056-.043*cos(j*2.17)),.00085,DARK if j%3 else SADDLE,"wood")
	for j in 4:
		var base := Vector3(0,.082+j*.257,-.819)
		_box(base,Vector3(3.17,.032,.347),WALNUT)
		_box(base+Z*.174,Vector3(3.181,.013,.015),GILT,"brass")
		for i in 9:
			var q := base+X*(i-4)*.35
			if i<8: _box(q+X*.175+Y*.123,Vector3(.026,.251,.34),WALNUT)
			if (i+j*3+city)%4 == 0 or (title=="TEA   ROOM" and (j==2 or j==0)):
				_pigeonhole(q,i+j*9,title)
				continue
			if (i+3*j+city)%13==2: q.z+=.074
			_box(q+Y*.127,Vector3(.315,.207,.343),WALNUT.darkened(.09*(i%3)))
			_box(q+Y*.153+Z*.181,Vector3(.129,.069,.022),GILT,"brass")
			_box(q+Y*.153+Z*.194,Vector3(.109,.045,.008),IVORY.darkened(.044*((i+j*7)%5)),"paper")
			_text(q+Y*.153+Z*.199,"%s • %02d" % ["ABCD"[3-j],i+1],.032,.092,INK)
			_rod(q+Y*.073+Z*.178,q+Y*.073+Z*.214,.014)
			_orb(q+Y*.073+Z*.216,Vector3.ONE*.05,GILT)
	_box(Vector3(0,1.39,-.934),Vector3(2.8,.42,.076),PAINT[city],"enamel")
	_text(Vector3(0,1.389,-.89),Atlas.NAMES[city].to_upper()+"   •   "+title,.207,2.48)
	for s: float in BOTH:
		_box(Vector3(0,1.39+s*.185,-.892),Vector3(2.72,.012,.005),GILT,"brass")
	var light := Vector3(0,1.481,.204)
	_rod(light,light+Y*.38,.024)
	_orb(light,Vector3(.46,.184,.371),JADE,"enamel")
	_orb(light-Y*.052,Vector3(.366,.171,.295),Color("cc9551"),"glow")
	_work_light(light-Y*.147,Vector3(0,.12,-.158),2.67)
	match title:
		"RAIL   TICKETS": _tickets(city)
		"ROYAL   MAIL": _post()
		"TEA   ROOM": _tea()
		_: _news(city)
	_end()

func _grip(p: Vector3, width: float, axis: Vector3) -> void:
	for s: float in BOTH:
		var q := p+X*s*width*.5
		_rod(q,q+axis*.024,.031)
		_rod(q+axis*.016,q-X*s*.031+axis*.069,.012)
	_rod(p-X*(width*.5-.026)+axis*.069,p+X*(width*.5-.026)+axis*.069,.024,DARK,"leather")

func _bowler(p: Vector3) -> void:
	_turned("rail_bowler",p,[Vector2(.079,0),Vector2(.139,.004),Vector2(.159,.026),
		Vector2(.156,.032),Vector2(.139,.018),Vector2(.106,.016),Vector2(.107,.097),
		Vector2(.101,.14),Vector2(.079,.163),Vector2(.045,.176),Vector2(0,.178)],INK,"cloth")
	_rod(p+Y*.017,p+Y*.059,.11,WINE,"cloth")
	_box(p+Y*.038+X*.11,Vector3(.012,.037,.102),WINE,"cloth")

func waiting(batch: Batch, p: Vector3, front: float, city: int, set_id: int) -> void:
	_begin(batch,p+Y*.547,0. if front>0. else PI,24.)
	for s: float in BOTH:
		for j in 4:
			_orb(X*s*1.34+Y*(.123+j*.142)-Z*(.277+j*.026),Vector3(.031,.031,.012),GILT)
	if set_id==0 or set_id==3:
		# A doctor's bag with a pinched throat, bail handle and brass hasp.
		var q := X*(.614 if set_id==0 else -.45)
		_box(q+Y*.143,Vector3(.512,.286,.302),SADDLE,"leather")
		_box(q+Y*.023,Vector3(.528,.042,.313),DARK,"leather")
		for s: float in BOTH:
			_box(q+Y*.327+Z*s*.084,Vector3(.512,.021,.158),SADDLE,"leather",Basis(X,s*.54))
			_box(q+Y*.19+X*s*.243,Vector3(.029,.366,.162),DARK,"leather")
			_rod(q+X*s*.242+Z*.149,q+Y*.292+X*s*.242+Z*.149,.008,DARK,"leather")
			_rod(q+X*s*.242+Z*.149+Y*.292,q+Y*.371+X*s*.242,.008,DARK,"leather")
		_box(q+Y*.374,Vector3(.539,.022,.043),GILT,"brass")
		_box(q+Y*.368+Z*.028,Vector3(.086,.047,.026),GILT,"brass")
		_grip(q+Y*.383,.207,Y)
		if set_id==0: _paper(X*-.073,.438,.395,"EVENING MAIL",.157)
		else: _bowler(X*.19)
	else:
		if set_id==1: _bowler(X*-.732)
		else: _parcel(X*.704,Vector3(.415,.143,.253),HEMP,WINE)
		var q := Vector3(.18 if set_id==1 else -.35,.058,.05)
		# A furled umbrella with runner, ribs, ferrule and bent cane handle.
		_rod(q-X*.475,q+X*.49,.012,COPPER,"brass")
		b.part("cone",frame*q,Vector3(.127,.76,.127),PAINT[city],"cloth",frame.basis*Basis(Z,PI*.5))
		for i in 8:
			var edge := Basis(X,TAU*i/8.).y
			_rod(q-X*.364,q+X*.37+edge*.062,.004,INK,"cloth")
		_rod(q+X*.15,q+X*.188,.049,DARK,"leather")
		var c := q+X*.49-Z*.071
		for i in 10:
			_rod(c+Basis(Y,i*PI*.112).z*.071,c+Basis(Y,(i+1)*PI*.112).z*.071,.016,WALNUT,"wood")
	_end()

func _trunk(p: Vector3, destination: String) -> void:
	for s: float in BOTH:
		for h: float in [.037,.515]:
			var q := p+X*s*.546+Y*h
			for dz: float in BOTH:
				_box(q+Z*.36*dz,Vector3(.087,.065,.041),GILT,"brass")
				_box(q+Z*.327*dz+X*s*.033,Vector3(.023,.065,.092),GILT,"brass")
			_rod(q+Z*.376,q+Z*.389,.012,IRON,"iron")
		var buckle := p+X*s*.37+Y*.372+Z*.391
		for j: float in BOTH:
			_box(buckle+Y*j*.039,Vector3(.092,.011,.013),GILT,"brass")
			_box(buckle+X*j*.04,Vector3(.012,.077,.013),GILT,"brass")
		_box(buckle-Y*.081,Vector3(.058,.118,.015),DARK,"leather")
		for j in 4: _rod(buckle-Y*(.091+.03*j),buckle-Y*(.091+.03*j)+Z*.011,.005,INK,"iron")
		_rod(buckle+Y*.04,buckle-Y*.011,.005)
	_grip(p+Y*.193+Z*.367,.239,Z)
	_box(p+Vector3(0,.369,.384),Vector3(.123,.109,.029),GILT,"brass")
	_rod(p+Vector3(0,.373,.391),p+Vector3(0,.373,.403),.014,DARK,"iron")
	_box(p+Vector3(0,.354,.401),Vector3(.013,.027,.008),DARK,"iron")
	var tag := p+Vector3(.222,.248,.388)
	var rot := Basis(Z,.18)
	_box(tag,Vector3(.224,.123,.009),IVORY,"paper",rot)
	_box(tag-rot.y*.044+Z*.005,Vector3(.214,.014,.003),WINE,"paper",rot)
	_text(tag+Z*.007,destination.to_upper(),.029,.19,INK,rot)
	_rod(tag+rot.y*.042+rot.x*.091,p+Vector3(.366,.388,.392),.004,HEMP,"rope")

func _refractor(p: Vector3) -> void:
	# In transit, the drawtube rides in two padded yokes above the case.
	var axis := p+Y*.188
	for s: float in BOTH:
		var q := p+X*.247*s
		_box(q+Y*.022,Vector3(.088,.044,.337),WALNUT)
		_box(q+Y*.071,Vector3(.078,.064,.21),DARK,"leather")
		for t: float in BOTH:
			_box(q+Y*.136+Z*.099*t,Vector3(.058,.103,.044),SADDLE,"leather",Basis(X,t*.33))
		_rim(axis+X*s*.247,.217,IRON,Basis(Z,PI*.5),"iron")
	_rod(axis-X*.315,axis+X*.412,.09,GILT)
	_rod(axis-X*.449,axis-X*.314,.066,COPPER)
	_rod(axis-X*.532,axis-X*.422,.046,INK,"enamel")
	_rod(axis+X*.383,axis+X*.529,.112,IRON,"enamel")
	_rod(axis+X*.524,axis+X*.532,.089,Color("26444a"),"bottle")
	for h: float in [-.523,-.487,-.439,-.334,-.317,.311,.365,.389,.512]:
		var r := .056 if h<-.44 else (.075 if h<-.34 else (.098 if h<.38 else .116))
		_rod(axis+X*h,axis+X*(h+.013),r,GILT)
	for i in 12:
		var q := axis-X*(.344+.006*i)
		_rod(q,q-X*.002,.068,DARK,"iron")
	for x: float in [.033,.237]:
		_rod(axis+X*x+Y*.084,axis+X*x+Y*.144,.014,IRON,"iron")
	_rod(axis+Y*.147-X*.026,axis+Y*.147+X*.279,.024,COPPER)
	for x: float in [-.029,.26]:
		_rod(axis+X*x+Y*.147,axis+X*(x+.02)+Y*.147,.034)
	_box(axis+Z*.092,Vector3(.29,.063,.008),INK,"enamel")
	_text(axis+Z*.097,"STARMINSTER",.04,.26)

func _lantern(p: Vector3) -> void:
	_turned("porter_lamp",p,[Vector2(.128,0),Vector2(.14,.027),Vector2(.132,.067),
		Vector2(.086,.087),Vector2(.079,.111),Vector2(.054,.129)],JADE,"enamel")
	_rod(p+Y*.124,p+Y*.351,.087,Color("dfa05b"),"glow")
	for h: float in [.103,.33,.372]:
		_rod(p+Y*h,p+Y*(h+.024),.107)
	for i in 6:
		var q := p+Basis(Y,i*PI/3.).x*.095
		_rod(q+Y*.12,q+Y*.34,.007,IRON,"iron")
	_turned("porter_cap",p+Y*.35,[Vector2(.139,0),Vector2(.134,.016),Vector2(.071,.065),
		Vector2(.067,.094),Vector2(.076,.104),Vector2(.071,.113),Vector2(0,.129)],JADE,"enamel")
	for s: float in BOTH:
		var q := p+X*.108*s
		_rod(q+Y*.349,q+Y*.517,.008,IRON,"iron")
		_rod(q+Y*.517,q+Y*.561-X*.046*s,.008,IRON,"iron")
	_rod(p+Y*.56-X*.071,p+Y*.56+X*.071,.016,DARK,"wood")

func luggage(batch: Batch, p: Vector3, city: int) -> void:
	_begin(batch,p,PI if p.z>0. else 0.)
	for i in 3:
		var q := Vector3(.86*(i-1),.36,.586)
		for j in 5:
			_box(q+X*.135*(j-2),Vector3(.004,.711,.003),DARK)
		for s: float in BOTH:
			_box(q+Y*s*.305,Vector3(.81,.079,.036),WALNUT)
			for t: float in BOTH:
				_rod(q+Y*s*.304+X*t*.334,q+Y*s*.304+X*t*.334+Z*.032,.011,IRON,"iron")
		_box(q,Vector3(.52,.124,.012),HEMP,"paper")
		_text(q+Z*.008,["HANDLE WITH CARE","THIS WAY UP","KEEP DRY"][(i+city)%3],.052,.45,INK)
	for s: float in BOTH:
		_trunk(X*s*.63+Y*.72,Atlas.NAMES[posmod(city+int(s),5)])
	var right := Vector3(.63,1.27,0)
	var left := Vector3(-.63,1.27,0)
	if p.z<0. and p.x>0.:
		var lamp := left-X*.294-Z*.089
		_lantern(lamp)
		_work_light(lamp+X*.129+Y*.254,left+X*.932+Y*.114,1.22)
		var glow := OmniLight3D.new()
		glow.position = frame*(lamp+Y*.221)+b.shift
		glow.light_color = Color("ffcb84")
		glow.light_energy = .52
		glow.light_volumetric_fog_energy = .13
		glow.omni_range = 2.5
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 8.
		glow.distance_fade_length = 4.
		b.root.add_child(glow)
		_paper(left+X*.17+Z*.06,.474,.49,["JOURNAL","INVOICE","SEED LIST","STAR ATLAS","TIDE TABLES"][city],.23)
		match city:
			3: _refractor(right)
			0:
				_box(right+Y*.204,Vector3(.402,.408,.177),WALNUT)
				_box(right+Y*.034,Vector3(.539,.068,.267),DARK)
				_dial(right+Y*.233+Z*.129,.17,.75,"SEC")
				_grip(right+Y*.405,.16,Y)
			1:
				_box(right+Y*.029,Vector3(.851,.058,.324),WINE,"cloth")
				for i in 3:
					var q := right+Z*(i-1)*.1+Y*.095
					_rod(q-X*.27,q+X*(.21+.027*i),.028,WALNUT,"wood")
					_box(q-X*.247,Vector3(.094,.076,.097),IRON,"iron")
					_rod(q+X*.22,q+X*(.23+.027*i),.032)
			2:
				_box(right+Y*.105,Vector3(.66,.21,.383),WALNUT)
				for i in 4:
					var q := right+X*(i-1.5)*.15+Y*.21
					_rod(q,q+Y*.064,.057,JADE,"bottle")
					_rod(q+Y*.06,q+Y*.15,.028,COPPER,"brass")
					_rod(q+Y*.144,q+Y*.18,.036,HEMP,"wood")
				_text(right+Y*.142+Z*.194,"BOTANICAL EXPEDITION",.048,.57)
			4: _parcel(right,Vector3(.561,.29,.392),HEMP,WINE)
	elif p.x<0. and p.z<0.:
		_parcel(right,Vector3(.573,.228,.373),HEMP,WINE)
		_parcel(right+Y*.228+X*.051,Vector3(.297,.111,.231),IVORY,JADE)
	elif p.x>0.:
		_bowler(left)
	_end()

func boiler(batch: Batch, p: Vector3, side: float) -> void:
	_begin(batch,p,-PI*.5*side,31.)
	# Hinges and a locking bar over the fire door. The upper and lower louvres
	# interrupt the bright firebox, leaving strips of embers behind the bars.
	for s: float in BOTH:
		var rail := Vector3(.688*s,2.18,1.785)
		_box(rail,Vector3(.052,1.41,.02),COPPER,"brass")
		for i in 5:
			var stud := rail+Y*(i-2)*.319
			_rod(stud,stud+Z*.026,.021)
		var hinge := Vector3(-.694,2.18+s*.481,1.818)
		_rod(hinge-Y*.107,hinge+Y*.107,.043)
		_box(hinge+X*.182,Vector3(.354,.074,.062),IRON,"iron")
		for i in 3:
			var q := Vector3(0,2.18+s*(.61-.085*i),1.751)
			_box(q,Vector3(1.32,.061,.072),IRON,"iron",Basis(X,.48))
	var lock := Vector3(.628,2.18,1.818)
	_box(lock-X*.631,Vector3(1.396,.11,.069),IRON,"iron")
	_rod(lock,lock+Z*.068,.071)
	_rod(lock+Z*.07,lock+Z*.07-X*.35,.018)
	_rod(lock+Z*.07-X*.263,lock+Z*.07-X*.44,.036,DARK,"wood")
	_box(Vector3(0,1.28,1.618),Vector3(1.22,.242,.132),IRON,"iron")
	for i in 12:
		_box(Vector3((i-5.5)*.089,1.28,1.686),Vector3(.042,.138,.006),INK,"iron")
	var gauge := Vector3(1.063,2.203,1.507)
	var wheel := gauge+Vector3(0,-.61,.168)
	_rod(gauge-Z*.551,gauge-Z*.045,.121,IRON,"iron")
	_rod(gauge-Y*.654-Z*.154,gauge-Z*.154,.058,COPPER)
	_rod(wheel-Z*.86,wheel,.064,COPPER)
	for j in 3:
		var flange := wheel-Z*(.139+.116*j)
		_rod(flange,flange-Z*.042,.103)
	_dial(gauge,.268,.81*sin(p.z*1.35),"PSI",20)
	var enamel := Color("853826")
	_rim(wheel,.482,enamel,Basis(X,PI*.5),"enamel")
	for i in 6:
		var dir := Basis(Z,i*PI/3.).x
		_rod(wheel,wheel+dir*.216,.017,enamel,"enamel")
	_rod(wheel-Z*.068,wheel+Z*.039,.058,IRON,"iron")
	_rod(wheel+Z*.038,wheel+Z*.059,.029)
	_box(Vector3(-.944,2.031,1.444),Vector3(.399,.294,.172),IRON,"iron")
	_box(Vector3(-.944,2.031,1.534),Vector3(.367,.256,.019),JADE,"enamel")
	_text(Vector3(-.944,2.076,1.545),"CINDERWICK",.046,.319)
	_text(Vector3(-.944,1.981,1.545),"No. "+str(int(p.z)),.056,.283)
	_end()

func planter(batch: Batch, p: Vector3, side: float, row: int) -> void:
	_begin(batch,p+Y*.74,-PI*.5*side,26.)
	var centre := Vector3(.39,.418,1.89)
	var slope := Basis(X,-.39)
	for s: float in BOTH:
		var foot := centre+X*s*.28
		_rod(foot-Y*.419,foot,.014)
		_rod(foot-Y*.399,foot-Y*.336,.026,IRON,"iron")
		_rod(foot+Z*.014,foot+Z*.039,.009)
	_box(centre,Vector3(.63,.226,.026),GILT,"brass",slope)
	_box(centre+slope.z*.016,Vector3(.606,.201,.013),JADE,"enamel",slope)
	_text(centre+slope.z*.024+slope.y*.032,"WEEPING WILLOW" if row%2 else "SILVER FIR",.06,.481,IVORY,slope)
	_text(centre+slope.z*.024-slope.y*.048,"VERDANT   •   %02d" % (row+1+(6 if side>0. else 0)),.034,.36,IVORY,slope)
	if (row==2 and side<0.) or (row==4 and side>0.):
		var can := Vector3(-.715,0,1.746)
		_turned("water_can",can,[Vector2(.152,0),Vector2(.162,.023),Vector2(.156,.047),
			Vector2(.156,.277),Vector2(.165,.294),Vector2(.083,.309),Vector2(.084,.316),
			Vector2(.077,.316),Vector2(.077,.206)],JADE,"enamel")
		_rod(can+Y*.027,can+Y*.045,.163,GILT)
		_rod(can+Y*.27,can+Y*.279,.162,GILT)
		_rod(can+Y*.082-X*.112,can+Y*.349-X*.491,.034,COPPER)
		_rod(can+Y*.343-X*.479,can+Y*.378-X*.528,.067)
		for i in 12:
			var c := can+Y*.303
			_rod(c+Basis(Z,i*PI/12.).x*.142,c+Basis(Z,(i+1)*PI/12.).x*.142,.012)
		_rim(can+X*.178+Y*.152,.219,GILT,Basis(X,PI*.5))
	_end()

func meridian(batch: Batch, p: Vector3, side: float) -> void:
	_begin(batch,p+Y*1.42,0.,32.)
	var base := Z*1.131
	var hub := base+Y*.574
	_rod(base,base+Y*.059,.368,JADE,"enamel")
	_rod(base+Y*.059,base+Y*.079,.331)
	_rod(base+Y*.079,base+Y*.193,.119,IRON,"iron")
	_rod(base+Y*.14,base+Y*.165,.149)
	_orb(hub,Vector3.ONE*.145,GILT)
	_rim(hub,.856,GILT,Basis(X,PI*.5))
	var spin := Basis(Z,side*.476)
	_rod(hub-spin.y*.457,hub+spin.y*.457,.015)
	for s: float in BOTH:
		_orb(hub+spin.y*.435*s,Vector3.ONE*.057,COPPER)
		_rim(hub+spin.y*.162*s,.522,COPPER,spin)
	_rim(hub,.689,GILT,spin)
	_rim(hub,.71,JADE,spin*Basis(Z,PI*.5),"enamel")
	_rim(hub,.74,COPPER,spin*Basis(X,.41))
	for j in 36:
		var orientation := Basis(Z,j*TAU/36.)
		_box(hub+orientation.y*.381+Z*.042,Vector3(.007,.047 if j%3==0 else .024,.003),DARK,"enamel",orientation)
	_box(base+Vector3(0,-.19,.379),Vector3(1.323,.262,.03),GILT,"brass")
	_box(base+Vector3(0,-.19,.398),Vector3(1.296,.228,.02),PAINT[3],"enamel")
	_text(base+Vector3(0,-.19,.409),"CELESTIAL EQUATOR" if side>0. else "ECLIPTIC",.105,1.154)
	_end()

func mooring(batch: Batch, p: Vector3, side: float) -> void:
	_begin(batch,p+Y*1.08,-PI*.5*side,28.)
	for i in 5:
		_rim(Y*(.033+i*.065),.701,HEMP,Basis(Z,.014*sin(i*.92)),"rope")
	_rod(Y*.342,Y*.584,.337,IRON,"iron")
	_rod(Y*.571,Y*.6,.36)
	_rod(Y*.413-Z*.121,Y*.413+Z*.648,.063)
	_rod(Y*.413+Z*.648-X*.329,Y*.413+Z*.648+X*.329,.037,WALNUT,"wood")
	for s: float in BOTH:
		_rod(Y*.413+Z*.648+X*.302*s,Y*.413+Z*.648+X*.343*s,.048)
	var loop := Vector3(.556,0,.491)
	for j in 4:
		_rim(loop+Y*(.025+j*.048)+X*sin(j*1.4)*.018,.541,HEMP,Basis(Y,j*1.2),"rope")
	_rod(loop+Y*.167-X*.246,Vector3(.254,.086,.178),.024,HEMP,"rope")
	var plaque := Vector3(0,.846,.301)
	_box(plaque,Vector3(.726,.314,.079),WALNUT)
	_box(plaque+Z*.042,Vector3(.686,.268,.019),PAINT[4],"enamel")
	var berth := 1+int(p.z>60.)*2+int(p.z>80.)*2+int(side>0.)
	_text(plaque+Z*.053,"BERTH   %02d" % berth,.104,.603)
	_end()
