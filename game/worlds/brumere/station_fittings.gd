extends RefCounted
## Work surfaces are the local XZ plane, +Z towards the customer. Keep all
## of the moving parts, paper, handles and inscriptions on the furniture.
const Batch = preload("batch.gd")
const Type = preload("rail_type.gd")
const Joinery = preload("joinery.gd")
const Atlas = preload("atlas.gd")
const Goods = preload("goods.gd")
const Footings = preload("counter_footings.gd")
const Prints = preload("ticket_prints.gd")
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
var print_run := {}
var type_cache := {}

func _begin(batch: Batch, pos: Vector3, yaw: float, distance := 34.) -> void:
	frame = Transform3D(Basis(Y,yaw),pos)
	b = batch.detail(pos,distance)

func _end(resume := Signal()) -> void:
	var deadline := Time.get_ticks_usec()+8000
	for colour: Color in print_run:
		var run: Array = print_run[colour]
		var key := "station_ink_%s" % run.hash()
		if not b.palette.meshes.has(key):
			var tool := SurfaceTool.new()
			for entry: Array in run:
				# A single ticket counter can have dozens of individual 3D inscriptions.
				if not resume.is_null() and Time.get_ticks_usec()>=deadline:
					await resume
					deadline = Time.get_ticks_usec()+8000
				var glyphs: String = entry[0]
				var face: Font = entry[5]
				var raised := colour!=INK
				var name := hash([face.resource_path,glyphs,raised])
				if not type_cache.has(name):
					type_cache[name] = Type.mould(glyphs,face,raised)
				var mesh: TextMesh = type_cache[name]
				var bounds := mesh.get_aabb()
				var size := minf(entry[2]/maxf(.001,bounds.size.y),entry[3]/maxf(.001,bounds.size.x))
				var thickness := clampf(.042*entry[2],.0008,.004) if raised else 0.
				var basis: Basis = entry[4]
				var rot := basis.scaled_local(Vector3(size,size,thickness/.028 if raised else size))
				var seat: Vector3 = entry[1]+basis.z*(thickness*.45 if raised else .00017)
				tool.append_from(mesh,0,Transform3D(rot,seat-rot*bounds.get_center()))
			b.palette.meshes[key] = tool.commit()
		b.part(key,frame.origin,Vector3.ONE,colour,"printing_ink" if colour==INK else "raised_type",frame.basis)
	print_run.clear()
	b = null

func _box(p: Vector3, size: Vector3, tint: Color, mat := "wood", basis := Basis.IDENTITY, wear := Batch.Wear.GENERAL) -> void:
	b.part("box",frame*p,size,tint,mat,frame.basis*basis,wear)

func _rod(a: Vector3, end: Vector3, r: float, tint := GILT, mat := "brass") -> void:
	b.rod(frame*a,frame*end,r,tint,mat)

func _orb(p: Vector3, size: Vector3, tint: Color, mat := "brass") -> void:
	b.part("sphere",frame*p,size,tint,mat,frame.basis)

func _rim(p: Vector3, dia: float, tint: Color, basis := Basis.IDENTITY, mat := "brass") -> void:
	b.part("torus",frame*p,Vector3.ONE*dia,tint,mat,frame.basis*basis)

func _text(p: Vector3, text: String, height: float, width: float, colour := IVORY,
		basis := Basis.IDENTITY, face: Font = Type.ROMAN) -> void:
	# Pass the actual face of the stock. Keep ink within 0.17 mm of the
	# fibres. Raised legends instead extend a short way into their mounting.
	if not print_run.has(colour): print_run[colour] = []
	print_run[colour].append([text,p,height*.73,width,basis,face])

func _cast(p: Vector3, size: Vector3, colour: Color, mat: String) -> void:
	b.part("formed",frame*p,size,colour,mat,frame.basis,Batch.Wear.FOUNDRY)

func _contact(p: Vector3, width: float, depth: float, round_base := false,
		opacity := .39, yaw := 0., radius := 0.) -> void:
	var halo := radius if radius>0. else minf(.054,.32*minf(width,depth))
	Footings.place(b,frame*p,frame.basis*Basis(Y,yaw),width,depth,halo,round_base,opacity)

func _work_light(source: Vector3, target: Vector3, energy: float) -> void:
	b.task(frame*source,frame*target,Color("ffdb9f"),energy,3.2,53.,.068,Color("8b4a28"),1.45)

# Turn a radial profile once. An inside lip and a recessed, shaded interior
# distinguish the china and metalware from capped cylinders at arm's length.
func _turned(key: String, p: Vector3, profile: Array, tint: Color, mat: String) -> void:
	if not b.palette.meshes.has(key):
		const SIDES := 40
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
				var wobble := .00073*sin(3.*t+.8)+.00031*cos(t*7.) if mat=="ceramic" and q.x>.01 else 0.
				verts.append(ray*(q.x+wobble)+Y*(q.y+wobble*.59))
				normals.append((ray*direction.y-Y*direction.x).normalized())
				uv.append(Vector2(970.5,profile[0].x) if mat=="tea" else Vector2(t*.17,q.y))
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
	b.part(key,frame*p,Vector3.ONE,tint,mat,frame.basis,Batch.Wear.HAND if key=="call_bell" else Batch.Wear.GENERAL)

func _printed(p: Vector3, size: Vector3, face: Basis, edition: int) -> void:
	Prints.place(b,frame*p,size,frame.basis*face,edition)

func _ticket_stack(p: Vector3, edition: int, count: int) -> void:
	_contact(p,.166,.095,false,.37,0.,minf(.032,.01*count))
	for j in count-1:
		_box(p+Y*(j+.5)*.007+X*.002*sin(j*3.),Vector3(.166,.007,.095),IVORY.darkened(.08+.125*sin(j*1.151)),"paper",Basis(Y,.042*sin(j*4.31)))
	_printed(p+Y*(count-.5)*.007,Vector3(.166,.095,.007),Basis(X,-PI*.5),edition)
	# The two cards in the platen are loose. Strap reserve stock on the
	# left so the clerk can read the destination without undoing the band.
	if count<=2: return
	var band := p-X*.06
	_box(band+Y*count*.007,Vector3(.014,.003,.098),WINE,"cloth")
	for s: float in BOTH:
		_box(band+Y*(count*.0035)+Z*.048*s,Vector3(.014,count*.007,.003),WINE,"cloth")

func _paper(p: Vector3, w: float, d: float, edition: int, angle: float) -> void:
	var rot := Basis(Y,angle)
	var face := rot*Basis(X,-PI*.5)
	_contact(p-rot.x*.006-rot.z*.003,w,d,false,.31,angle+.026,.006)
	# Slightly offset backing sheet under the printed front page.
	_box(p+Y*.0008-rot.x*.006-rot.z*.003,Vector3(w,.0016,d),HEMP,"paper",Basis(Y,angle+.026))
	_printed(p+Y*.0023,Vector3(w,d,.0014),face,edition)
	# Typeset station names, times and prices in the blank parts of the
	# timetable and postal forms, away from the letterhead and its footer.
	if edition!=Prints.MAIN_LINE and edition!=Prints.POSTAL_ORDERS: return
	var rail := edition==Prints.MAIN_LINE
	var top := p+Y*.003
	_box(top+rot.z*d*.096,Vector3(.001,.0007,d*.548),DARK,"paper",rot)
	var times := ["6.20","8.45","10.12","12.18","3.45"]
	for s: float in BOTH:
		var org := top+rot.x*w*s*.224
		var header := ("DEPARTURES" if s<0. else "ARRIVALS") if rail else ("FROM" if s<0. else "TO")
		_text(org-rot.z*d*.164,header,w*.047,w*.366,INK,face,Type.BOOK)
		for j in 5:
			var line := org+rot.z*d*(j*.096-.067)
			var index := j if s<0. else 4-j
			_text(line-rot.x*w*.061,Atlas.NAMES[index],w*.039,w*.241,INK,face,Type.BOOK)
			_text(line+rot.x*w*.135,times[j] if rail else str(index+1)+"d",w*.039,w*.101,INK,face,Type.STAMP)
			_box(line+rot.z*d*.048,Vector3(w*.39,.0008,.0012),Color("835c47"),"paper",rot)

func _parcel(p: Vector3, size: Vector3, tint: Color, seal: Color) -> void:
	var mid := p+Y*size.y*.5
	_contact(p,size.x,size.z)
	_cast(mid,size,tint,"paper")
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
	var label := Prints.FRAGILE if seal==JADE else Prints.EXPRESS
	_printed(top-X*size.x*.22+Z*size.z*.21,Vector3(size.x*.33,size.z*.25,.004),Basis(Y,-.12)*Basis(X,-PI*.5),label)
	var stamp := mid-X*size.x*.28+Y*size.y*.214+Z*(size.z*.5+.006)
	var postmark := Basis(Z,.44*sin(size.x*31.))
	var width := minf(size.x*.28,size.y*.55)
	_printed(stamp,Vector3(width,width*.5,.003),postmark,Prints.ROYAL_MAIL)
	var mark := mid+X*size.x*.307+Z*(size.z*.5+.002)
	var roll := Basis(Z,.18*sin(size.x*47.))
	_rim(mark,.062,WINE,roll*Basis(X,PI*.5),"paper")
	_text(mark-Z*.002,"BR",.018,.039,INK,roll)
	for i in 3:
		_box(mark+roll.x*.029+roll.y*(i-1)*.009+Z*.001,Vector3(.029,.0014,.001),WINE,"paper",roll)

func _bell(p: Vector3) -> void:
	_contact(p,.166,.166,true)
	_turned("call_bell",p,[Vector2(.083,0),Vector2(.087,.005),Vector2(.086,.01),Vector2(.082,.014),
		Vector2(.069,.017),Vector2(.064,.022),Vector2(.061,.028),Vector2(.079,.032),Vector2(.081,.035),
		Vector2(.079,.039),Vector2(.078,.055),Vector2(.074,.067),Vector2(.064,.081),Vector2(.053,.09),
		Vector2(.037,.098),Vector2(.018,.102),Vector2(.017,.107),Vector2(0,.107)],GILT,"brass")
	_rod(p+Y*.004,p+Y*.009,.088,INK,"iron")
	b.part("torus",frame*(p+Y*.039),Vector3(.162,.034,.162),COPPER,"brass",frame.basis)
	_rod(p+Y*.101,p+Y*.11,.019,GILT)
	_rod(p+Y*.097,p+Y*.127,.009,INK,"iron")
	_turned("bell_crown",p+Y*.121,[Vector2(.012,0),Vector2(.022,.004),Vector2(.026,.01),
		Vector2(.021,.016),Vector2(.012,.019),Vector2(0,.02)],SADDLE,"wood")
	_rod(p+Y*.021,p+Y*.026,.072,DARK,"wood")

func _dial(p: Vector3, radius: float, angle: float, units: String, step := 0) -> void:
	_rod(p-Z*radius*.42,p,radius,IRON,"iron")
	_rod(p,p+Z*.008,radius*.924,IVORY,"ceramic")
	if step>0:
		_text(p+Z*.008+Y*radius*.21,"IMPERIAL",radius*.071,radius*.39,INK)
		for s: float in BOTH:
			var nut := p+X*radius*.334*s+Z*.0085
			_rod(nut,nut+Z*.003,radius*.024,COPPER)
			_box(nut+Z*.0033,Vector3(radius*.031,.001,.001),INK,"iron",Basis(Z,s*.48))
	_rim(p+Z*.008,radius*2.03,GILT,Basis(X,PI*.5))
	for j in 31:
		var arm := Basis(Z,2.36-j*4.72/30.)
		_box(p+arm.y*radius*.722+Z*.01,Vector3(radius*(.02 if j%5 else .04),radius*(.08 if j%5 else .18),.003),INK,"enamel",arm)
		if j%5==0 and step>0:
			_text(p+arm.y*radius*.5+Z*.008,str(int(j/5.)*step),radius*.161,radius*.31,INK)
	var direction := Basis(Z,angle).y
	_rod(p-direction*radius*.23+Z*.016,p+direction*radius*.67+Z*.016,.005,WINE,"iron")
	_rod(p+Z*.014,p+Z*.026,.013)
	_text(p-Y*radius*.409+Z*.008,units,radius*.194,radius*.44,INK)

func _samovar(p: Vector3) -> void:
	_contact(p,.326,.326,true)
	# Neck rolls, skirt rivets and heat patina at the fire tube.
	for h: float in [.043,.574,.632,.686]:
		var radius := .156 if h<.1 else (.183 if h<.61 else (.113 if h<.66 else .075))
		_rod(p+Y*h,p+Y*(h+.005),radius,DARK,"iron")
	for i in 18:
		var pin := p+Basis(Y,i*TAU/18.).x*.166+Y*.026
		_orb(pin,Vector3.ONE*.012,GILT)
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
	_rod(tap-Y*.041,tap-Y*.058,.025,COPPER)
	_rod(p+Y*.282+Z*.164,p+Y*.282+Z*.229,.049,COPPER)
	_rod(p+Y*.282+Z*.223,p+Y*.282+Z*.235,.038,GILT)
	_dial(p+Y*.452+Z*.215,.068,.37,"PSI",10)

# Two flared lugs meet only the outside wall. A closed ring would pass
# through the inner glaze and, on the cup, protrude into the drink.
func _loop(key: String, p: Vector3, start: Vector3, end: Vector3,
		reach: float, radius: float, tint: Color, mat: String) -> void:
	if not b.palette.meshes.has(key):
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var tex := PackedVector2Array()
		var idx := PackedInt32Array()
		const STEPS := 22
		const SIDES := 10
		var a := start+X*reach+Y*radius
		var c := end+X*reach+Y*radius*2.2
		for i in STEPS+1:
			var t := float(i)/STEPS
			var mid := start.bezier_interpolate(a,c,end,t)
			var tangent := start.bezier_derivative(a,c,end,t).normalized()
			var side := Z.cross(tangent)
			var flare := 1.-smoothstep(.0,.106,minf(t,1.-t))
			for j in SIDES+1:
				var angle := TAU*j/SIDES
				var n := side*cos(angle)+Z*sin(angle)
				var k := verts.size()
				verts.append(mid+n*radius*(1.+flare*.59))
				normals.append(n)
				tex.append(Vector2(t*reach*2.,radius*angle))
				if i<STEPS and j<SIDES:
					var ahead := k+SIDES+1
					idx.append_array(PackedInt32Array([k,ahead,k+1,k+1,ahead,ahead+1]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = tex
		arrays[Mesh.ARRAY_INDEX] = idx
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		b.palette.meshes[key] = mesh
	b.part(key,frame*p,Vector3.ONE,tint,mat,frame.basis,Batch.Wear.HAND)

func _spoon() -> void:
	# The shallow underside follows the slope of the saucer. The neck
	# clears the lip and the flattened finial touches the wooden tray.
	var bowl := Vector3(-.070,.0187,.0374)
	var axis := Vector3(-.80,0.,.60)
	var saved := frame
	var across := axis.cross(Y)
	var incline := Basis(across,.208)*Basis(axis,Y,across)
	frame = saved*Transform3D(incline.scaled_local(Vector3(1.56,1.,1.)),bowl)
	_turned("spoon_bowl",Vector3.ZERO,[Vector2(0.,0.),Vector2(.005,.00084),
		Vector2(.009,.0036),Vector2(.012,.0069),Vector2(.0114,.0075),
		Vector2(.0084,.0045),Vector2(.0046,.0019),Vector2(0.,.0012)],GILT,"brass")
	frame = saved
	var neck := bowl+axis*.0165+Y*.0101
	var tip := bowl+axis*.108-Y*.017
	_contact(tip-Y*.0017,.011,.011,true,.23)
	_rod(neck,tip,.00186,GILT)
	var along := (tip-neck).normalized()
	b.part("sphere",frame*(tip-along*.004),Vector3(.021,.0034,.012),
		GILT,"brass",frame.basis*Basis(along,across.cross(along),across))

func _china(p: Vector3, angle: float, level: float) -> void:
	var previous := frame
	frame = frame*Transform3D(Basis(Y,angle),p)
	p = Vector3.ZERO
	_contact(p,.113,.113,true,.32,0.,.043)
	_contact(p+Y*.011,.058,.058,true,.31,0.,.018)
	_turned("saucer",p,[Vector2(.04,0),Vector2(.061,.004),Vector2(.099,.019),Vector2(.103,.023),
		Vector2(.098,.025),Vector2(.056,.011),Vector2(0,.011)],MILK,"ceramic")
	_turned("tea_cup",p+Y*.011,[Vector2(.029,0),Vector2(.029,.009),Vector2(.042,.016),
		Vector2(.049,.032),Vector2(.056,.072),Vector2(.059,.079),Vector2(.055,.079),Vector2(.052,.071),
		Vector2(.045,.034),Vector2(.032,.018),Vector2(.01,.009)],MILK,"ceramic")
	# Seat the meniscus against the actual tapered inner wall.
	var radius := lerpf(.045,.052,clampf((level-.045)/.037,0.,1.))
	_turned("tea_surface_%d"%roundi(level*1000.),p+Y*level,
		[Vector2(radius+.0015,.0016),Vector2(radius-.0004,.00046),
		Vector2(radius-.002,0.),Vector2(0.,0.)],Color("582915"),"tea")
	# Open rings leave the surface of the tea visible from above.
	for r: float in [.098,.055]:
		var ring := p+Y*(.021 if r>.06 else .075)
		b.part("torus",frame*ring,Vector3(r*2.046,.018,r*2.046),JADE,"ceramic",frame.basis)
	_loop("cup_ear",p,Vector3(.0476,.044,0),Vector3(.054,.077,0),.047,.0042,MILK,"ceramic")
	_spoon()
	frame = previous

func _tea() -> void:
	_samovar(Vector3(-.81,0,-.064))
	_china(Vector3(-.81,0,.244),-.21,.066)
	_contact(Vector3(.14,0,.045),.91,.48,false,.33,0.,.038)
	_cast(Vector3(.14,.013,.045),Vector3(.91,.026,.48),DARK,"wood")
	for s: float in BOTH:
		_box(Vector3(.14,.041,.045+.231*s),Vector3(.91,.038,.016),WALNUT)
		_box(Vector3(.14+.449*s,.041,.045),Vector3(.017,.043,.48),GILT,"brass")
		_china(Vector3(.14+.252*s,.026,.064+.041*s),-.19 if s<0. else -.4,.078 if s<0. else .059)
		for end: float in BOTH:
			_rod(Vector3(.14+.449*s,.059,.045+.201*end),Vector3(.14+.449*s,.066,.045+.201*end),.005,COPPER)
	_contact(Vector3(.133,.026,.07),.092,.092,true)
	_turned("milk_jug",Vector3(.133,.026,.07),[Vector2(.046,0),Vector2(.069,.044),Vector2(.053,.139),
		Vector2(.044,.17),Vector2(.055,.188),Vector2(.048,.188),Vector2(.038,.164),
		Vector2(.047,.139),Vector2(.062,.044),Vector2(.043,.009),Vector2(0.,.009)],JADE,"ceramic")
	_loop("jug_ear",Vector3(.133,.026,.07),Vector3(.065,.061,0),Vector3(.047,.156,0),.062,.005,GILT,"brass")
	for i in 3:
		var p := Vector3(.795+.195*i,0,-.03+sin(i)*.17)
		var h := .276-.056*i
		_contact(p,.187,.187,true)
		_rod(p,p+Y*h,.091,JADE if i%2 else WINE,"enamel")
		for y in [.02,h-.014]:
			_rod(p+Y*y,p+Y*(y+.004),.092,COPPER)
		var plaque := p+Y*h*.55+Z*.092
		_box(plaque,Vector3(.127,.056,.011),GILT,"brass")
		_box(plaque+Z*.006,Vector3(.117,.046,.002),IVORY,"paper")
		_rod(p+Y*h,p+Y*(h+.017),.094)
		_rod(p,p+Y*.009,.094)
		_orb(p+Y*(h+.028),Vector3(.034,.026,.034),GILT)
		_text(plaque+Z*.007,["BLACK","GREEN","SPICE"][i],.025,.102,INK)

func _post() -> void:
	# Dial weight scale with cast base, suspended pan and adjustable feet.
	var p := Vector3(-.54,0,.055)
	_contact(p,.516,.386,false,.15)
	_cast(p+Y*.051,Vector3(.516,.088,.386),JADE,"enamel")
	_box(p+Y*.101,Vector3(.53,.021,.398),GILT,"brass")
	for dx: float in BOTH:
		for dz: float in BOTH:
			var foot := p+X*dx*.215+Z*dz*.15
			_contact(foot,.052,.052,true,.36)
			_rod(foot,foot+Y*.023,.026)
	_rod(p+Y*.08,p+Y*.581,.101,JADE,"enamel")
	_rod(p+Y*.44,p+Y*.612,.047)
	_dial(p+Vector3(0,.321,.175),.203,-.47,"LB",2)
	_box(p+Y*.052+Z*.196,Vector3(.23,.049,.008),GILT,"brass")
	_text(p+Y*.052+Z*.2,"GALE  &  CO.",.026,.205,INK)
	_box(p+Y*.604,Vector3(.674,.024,.492),IRON,"iron")
	_box(p+Y*.624,Vector3(.691,.02,.503),GILT,"brass")
	_parcel(p+Y*.634,Vector3(.43,.245,.29),HEMP,WINE)
	_parcel(Vector3(.325,0,-.004),Vector3(.611,.226,.372),Color("bd9161"),WINE)
	_parcel(Vector3(.376,.226,-.02),Vector3(.398,.171,.31),Color("ac8359"),JADE)
	_ticket_stack(Vector3(.434,0,.311),Prints.EXPRESS,9)
	_paper(Vector3(.953,0,.187),.296,.35,Prints.POSTAL_ORDERS,.15)
	_contact(Vector3(.982,0,-.113),.094,.094,true)
	_rod(Vector3(.982,0,-.113),Vector3(.982,.084,-.113),.047,WINE,"wax")
	_rod(Vector3(.982,.084,-.113),Vector3(.982,.163,-.113),.019)
	_orb(Vector3(.982,.178,-.113),Vector3(.072,.069,.072),DARK,"wood")

func _tickets(city: int) -> void:
	var p := Vector3(-.475,0,.025)
	_contact(p,.44,.392)
	_cast(p+Y*.037,Vector3(.44,.074,.392),INK,"iron")
	_box(p+Y*.013,Vector3(.454,.021,.403),IRON,"iron",Basis.IDENTITY,Batch.Wear.FOUNDRY)
	_box(p+Y*.082,Vector3(.403,.022,.364),GILT,"brass")
	_box(p+Y*.108+Z*.033,Vector3(.273,.031,.279),WINE,"leather")
	_contact(p+Y*.093+Z*.033,.273,.279,false,.29,0.,.026)
	_ticket_stack(p+Y*.1235+Z*.077,Prints.TICKETS[(city+1)%5],2)
	for s: float in BOTH:
		var q := p+X*.133*s-Z*.117
		_contact(q+Y*.093,.121,.121,true,.31)
		_rod(q+Y*.089,q+Y*.439,.035,JADE,"enamel")
		_turned("press_socket",q+Y*.089,[Vector2(.061,0),Vector2(.059,.015),Vector2(.053,.021),
			Vector2(.047,.024),Vector2(.039,.041),Vector2(.036,.055)],JADE,"enamel")
		_turned("press_cap",q+Y*.351,[Vector2(.035,0),Vector2(.038,.019),Vector2(.047,.032),
			Vector2(.05,.038),Vector2(.052,.042),Vector2(.061,.049)],JADE,"enamel")
		for t: float in BOTH:
			var pin := p+X*s*.176+Y*.092+Z*t*.154
			_rod(pin,pin+Y*.006,.01,COPPER)
			_box(pin+Y*.006,Vector3(.015,.001,.002),INK,"iron",Basis(Y,.7*s+1.67*t))
		for h: float in [.09,.142,.378,.43]: _rod(q+Y*h,q+Y*(h+.03),.046)
	_cast(p+Y*.458-Z*.035,Vector3(.362,.104,.269),JADE,"enamel")
	_box(p+Y*.496-Z*.035,Vector3(.373,.022,.274),GILT,"brass")
	_rod(p+Y*.22+Z*.05,p+Y*.584+Z*.05,.038)
	_box(p+Y*.238+Z*.05,Vector3(.18,.042,.114),IRON,"iron")
	# Continuous compression spring, seated at both ends.
	var end := p+Y*.273+Z*.05+X*.045
	for i in range(1,113):
		var spin := Basis(Y,i*TAU/16.)
		var point := p+Y*(.273+.12*i/112.)+Z*.05+spin.x*.045
		_rod(end,point,.005,IRON,"iron")
		end = point
	for h: float in [.259,.39]:
		_rod(p+Y*h+Z*.05,p+Y*(h+.016)+Z*.05,.056,COPPER)
	var pivot := p+Y*.583+Z*.05
	for s: float in BOTH:
		_box(p+Y*.55+Z*(.05+s*.043),Vector3(.093,.103,.018),JADE,"enamel")
		_rod(pivot+Z*s*.051,pivot+Z*s*.065,.023)
		_rod(p+Y*.013+X*.18*s+Z*.198,p+Y*.013+X*.18*s+Z*.208,.009)
	_rod(pivot-Z*.053,pivot+Z*.053,.036,COPPER)
	_rod(pivot,pivot+Vector3(.289,.166,0),.019)
	var handle := pivot+Vector3(.246,.141,0)
	var axis := Vector3(.169,.098,0).normalized()
	b.rod(frame*handle,frame*(handle+axis*.193),.032,WALNUT,"wood",Batch.Wear.HAND)
	for h: float in [.0,.169]: _rod(handle+axis*h,handle+axis*(h+.012),.034)
	_orb(handle+axis*.19,Vector3.ONE*.064,WALNUT,"wood")
	_box(p+Y*.041+Z*.198,Vector3(.187,.038,.009),GILT,"brass")
	_text(p+Y*.041+Z*.2025,"SERIES   IV",.023,.169,INK)
	_text(p+Y*.452+Z*.0995,"B   R",.043,.162,IVORY,Basis.IDENTITY,Type.TITLE)
	_contact(Vector3(.377,0,.074),.679,.501,false,.32,0.,.023)
	_cast(Vector3(.377,.009,.074),Vector3(.679,.018,.501),JADE,"leather")
	for s: float in BOTH:
		for i in 18:
			var point := Vector3(.077+.035*i,.0182,.074+s*.235)
			_rod(point,point+X*.017,.0008,HEMP,"rope")
	_paper(Vector3(.395,.018,.078),.467,.443,Prints.MAIN_LINE,-.14)
	_rod(Vector3(.116,.028,.244),Vector3(.148,.028,-.071),.01,WINE,"wood")
	_rod(Vector3(.116,.028,.245),Vector3(.112,.028,.275),.007)
	for i in 3:
		var fee := Vector3(-.953+i*.077,.003,-.071+sin(3.9*i)*.064)
		_contact(fee-Y*.003,.052,.052,true,.34,0.,.014)
		for j in (2+i*2):
			_rod(fee+Y*(j*.005-.003),fee+Y*(j*.005+.002),.026,GILT if j%2 else COPPER)
		_rim(fee+Y*((2+i*2)*.005-.003),.049,GILT)
	_ticket_stack(Vector3(.903,0,.231),Prints.TICKETS[(city+2)%5],11)
	_bell(Vector3(-.96,0,.238))
	var destination: String = Atlas.NAMES[(city+1)%5].to_upper()
	_contact(Vector3(.97,0,-.18),.594,.044)
	_box(Vector3(.97,.234,-.18),Vector3(.594,.468,.044),DARK)
	_box(Vector3(.97,.235,-.152),Vector3(.552,.421,.019),JADE,"enamel")
	_text(Vector3(.97,.328,-.1425),destination,.073,.475,IVORY,Basis.IDENTITY,Type.TITLE)
	_text(Vector3(.97,.171,-.1425),"NEXT   8.45",.053,.456)
	for s: float in BOTH: _box(Vector3(.97,.235+s*.168,-.14),Vector3(.507,.006,.004),GILT,"brass")

func _news(city: int) -> void:
	for i in 3:
		var p := Vector3((i-1)*.77,0,.031)
		_contact(p,.55,.382)
		for j in 9+i*6:
			_box(p+Y*(j+.5)*.009,Vector3(.55,.009,.382),IVORY.darkened(.05+.023*(j%4)),"paper",Basis(Y,.036*sin(j)))
		var top := p+Y*(9+i*6)*.009
		_paper(top,.55,.382,Prints.BUNDLES[city][i],0.)
		for s: float in BOTH:
			var q := p+X*s*.19
			_rod(q+Z*.195,q+Z*.195+Y*(9+i*6)*.009,.005,HEMP,"rope")
			_rod(top+X*s*.19+Z*.195+Y*.006,top+X*s*.19-Z*.195+Y*.006,.005,HEMP,"rope")
	_bell(Vector3(-1.203,0,.234))

func _pigeonhole(q: Vector3, seed_id: int, shop: String) -> void:
	# Goods lean against the back of the sorter, clear of the front ledge.
	if shop=="TEA   ROOM":
		for s: float in BOTH:
			if (seed_id*3+int(s))%11==3: continue
			var jar := q+X*s*.079+Y*.016+Z*(.033+.049*sin(seed_id*3.74+s))
			var h := .149+.033*sin(s+seed_id)
			_contact(jar,.126,.126,true,.34)
			_rod(jar,jar+Y*h,.063,PAINT[posmod(seed_id+int(s),5)],"enamel")
			_rod(jar+Y*h,jar+Y*(h+.012),.067)
			_rod(jar+Y*.011,jar+Y*.017,.064)
			_box(jar+Y*.08+Z*.062,Vector3(.074,.053,.007),HEMP,"paper")
			_text(jar+Y*.079+Z*.0655,"No %d" % (seed_id+int(s)+2),.02,.064,INK)
	elif shop=="ROYAL   MAIL":
		var lean := .198*sin(seed_id)
		for i in 6:
			var height := .173+.019*sin(seed_id+i*2.71)
			# Set the lower corner of each leaning packet on its shelf.
			var rise := .018*absf(sin(lean))+.5*height*cos(lean)
			var packet := q+X*(i-2.5)*.039+Y*(.016+rise)+Z*.033
			_box(packet,Vector3(.036,height,.25),IVORY.darkened(.044*((seed_id+i)%6)),"paper",Basis(Z,lean))
		_box(q+Y*.1+Z*.16,Vector3(.252,.019,.008),WINE if seed_id%3 else JADE,"cloth")
	else:
		var count := 2+seed_id%4
		for k in count:
			var size := Vector3(.229+.029*sin(seed_id),.039,.283)
			var turn := Basis(Y,.128*sin(k+seed_id))
			var packet := q+Y*(.0355+k*.039)+X*sin(k*3.52+seed_id)*.013+Z*.013
			var stock := IVORY.darkened(k*.039+.052*posmod(seed_id,4))
			# Torn edges of a stack, with a faded transit band around all leaves.
			for n in 4:
				var shift := sin(3.17*k+2.13*n+seed_id)
				var leaf := packet+Y*(n-1.5)*.00973+turn.z*shift*.0026+turn.x*shift*.0021
				_box(leaf,Vector3(size.x,.00945,size.z),stock.darkened(.084*(1.+shift)),"paper",turn)
			var band := packet+turn.x*(.027+.018*sin(k+seed_id))
			var dye: Color = [WINE,JADE,Color("a67546"),Color("4b565f")][(k+seed_id)%4]
			_box(band+turn.z*.145,Vector3(.027,.039,.002),dye,"cloth",turn)
			_box(band+Y*.0195,Vector3(.027,.001,.29),dye,"cloth",turn)
			_box(packet+turn.z*.145-turn.x*.048,Vector3(.062,.0018,.002),WALNUT,"paper",turn)
		if shop=="NEWS   AGENT":
			_rod(q+Z*.155+Y*.016,q+Z*.155+Y*(.018+count*.039),.007,HEMP,"rope")
			_rod(q+Z*.155+Y*(.018+count*.039),q-Z*.153+Y*(.018+count*.039),.007,HEMP,"rope")

func _apron(title: String) -> void:
	if not b.palette.meshes.has("writing_bracket"):
		b.palette.meshes.writing_bracket = Joinery.corbel()
	# The corbels sit on the existing half-metre pilasters. The brass is
	# screwed on in replaceable sections where trunks hit the projecting lip.
	for i in range(-5,6):
		var foot := X*i*.56-Y*.16+Z*.237
		b.part("writing_bracket",frame*foot,Vector3.ONE,IRON,"iron",frame.basis)
		_box(foot+Y*.081+Z*.239,Vector3(.049,.126,.012),COPPER,"brass")
		for t: float in BOTH:
			var rivet := foot+Y*(.081+t*.043)+Z*.244
			_rod(rivet,rivet+Z*.005,.006,GILT)
			_box(rivet+Z*.005,Vector3(.008,.0011,.001),INK,"iron",Basis(Z,t*.82+i*.3))
		if i==5: continue
		var mid := foot+X*.28
		_box(mid+Y*.083+Z*.235,Vector3(.519,.018,.012),GILT.darkened(.08+.08*cos(i*2.1)),"brass")
		# Recessed panels between the uprights. The dark offset leaves a
		# visible joint and a real shadow under the counter.
		_box(mid-Y*.408-Z*.061,Vector3(.445,.703,.045),WALNUT.darkened(.13+.085*sin(i)),"wood")
		_box(mid-Y*.41-Z*.032,Vector3(.398,.632,.028),JADE if title=="TEA   ROOM" else DARK,"wood")
		for t: float in BOTH:
			_box(mid-Y*.41+X*.206*t-Z*.029,Vector3(.013,.65,.014),COPPER,"brass")
			_box(mid+Y*(-.41+t*.322)-Z*.029,Vector3(.422,.015,.014),COPPER,"brass")

func _ticket_case(city: int) -> void:
	# A webbing strap, leather keeper and old forwarding slip on the blank
	# face of the clerk's case. Fit the belt to the actual imported bounds.
	var pos := Vector3(-1.091,0,-.389)
	var yaw := .12
	Goods.place(b,"case",frame*pos,.613,yaw)
	var dims: Vector3 = b.palette.meshes.case.get_aabb().size
	dims *= .613/dims.x
	var save := frame
	frame = frame*Transform3D(Basis(Y,yaw),pos)
	var belt := Vector3(.146,dims.y*.5,dims.z*.5)
	_box(belt-Z*.001,Vector3(.041,dims.y-.024,.009),Color("986b41"),"leather")
	_box(belt-Y*.041+Z*.005,Vector3(.05,.058,.006),SADDLE,"leather")
	for s: float in BOTH:
		_box(belt+X*s*.022+Z*.01,Vector3(.005,.044,.008),GILT,"brass")
		_box(belt+Y*s*.02+Z*.01,Vector3(.048,.005,.008),GILT,"brass")
		var tip := belt+Y*s*(dims.y*.5-.006)
		_box(tip-Z*.012,Vector3(.041,.019,.028),SADDLE,"leather")
		_box(tip-Z*(dims.z*.5),Vector3(.041,.012,dims.z-.036),SADDLE,"leather")
	for i in 3:
		var pin := belt+Y*(.045+i*.024)+Z*.003
		_rod(pin,pin+Z*.002,.003,INK,"iron")
	var ticket := Vector3(-.069,.157,dims.z*.5+.002)
	var turn := Basis(Z,-.132)
	_printed(ticket,Vector3(.207,.109,.005),turn,Prints.TICKETS[city])
	frame = save

func kiosk(batch: Batch, p: Vector3, front: float, title: String, city: int, resume := Signal()) -> void:
	_begin(batch,p+Y*1.15+Z*front*2.14,0. if front>0. else PI)
	_apron(title)
	# A dark recess, drawers and sorter, with an over-counter opaline lamp.
	_box(Vector3(0,.822,-1.012),Vector3(3.32,1.656,.048),DARK)
	for s: float in BOTH:
		_box(Vector3(1.603*s,.812,-.431),Vector3(.058,1.65,1.19),WALNUT)
		_box(Vector3(1.617*s,.805,.208),Vector3(.091,1.69,.094),GILT,"brass")
		_box(Vector3(1.513*s,.807,.236),Vector3(.068,1.72,.095),JADE,"enamel")
	_box(Vector3(0,1.719,-.34),Vector3(3.33,.08,1.405),DARK)
	_box(Vector3(0,.041,-.805),Vector3(3.16,.082,.34),DARK)
	if not b.palette.meshes.has("drawer_pull"):
		b.palette.meshes.drawer_pull = Joinery.pull()
		b.palette.meshes.card_slot = Joinery.card_slot()
	for j in 4:
		var base := Vector3(0,.082+j*.257,-.819)
		_box(base,Vector3(3.17,.032,.347),WALNUT)
		for i in 9:
			var q := base+X*(i-4)*.35
			# Individual runners end at each stile, with a small brass stop
			# over the tenon. Preserve the actual drawer opening.
			var stop := q+Z*.174
			_box(stop,Vector3(.317,.013,.015),GILT.darkened(.12+.11*sin(i*4.76+j)),"brass")
			if i<8:
				_box(q+X*.175+Y*.123,Vector3(.026,.251,.34),WALNUT)
				var foot := stop+X*.175
				_box(foot,Vector3(.041,.031,.019),COPPER,"brass")
				_box(foot+Y*.024,Vector3(.021,.029,.011),GILT,"brass")
				_rod(foot+Z*.009,foot+Z*.014,.006,IRON,"iron")
				_box(foot+Z*.014,Vector3(.008,.0013,.001),GILT,"brass",Basis(Z,j*.84+i*.71))
			if (i+j*3+city)%4 == 0 or (title=="TEA   ROOM" and (j==2 or j==0)):
				_pigeonhole(q,i+j*9,title)
				continue
			var wear := sin((i+city*7)*3.43+j*2.37)
			q.z += .011*(1.+wear)
			if (i+3*j+city)%13==2: q.z+=.074
			var centre := q+Y*(.127+.0023*wear)
			var tilt := Basis(Z,.014*wear)
			_box(centre-Z*.005,Vector3(.315,.218,.33),WALNUT.darkened(.18+wear*.094),"wood",tilt)
			_box(centre+Z*.165,Vector3(.303,.205,.021),WALNUT.darkened(.084+wear*.098),"wood",tilt,Batch.Wear.DRAWER)
			var knob := centre-tilt.y*.054+Z*.175
			var tag := centre+Y*(.036+.004*wear)+Z*.181
			var skew := Basis(Z,sin(i*2.76+j*4.79)*.041)
			var replacement := (i+3*j+city)%11==1
			var tint := COPPER if replacement else GILT.darkened(.091+.08*wear)
			b.part("drawer_pull",frame*knob,Vector3.ONE,tint,"brass",frame.basis,Batch.Wear.HAND)
			b.part("card_slot",frame*tag,Vector3.ONE,tint,"brass",frame.basis*skew)
			_box(tag-Z*.002,Vector3(.113,.05,.006),IVORY.darkened(.052*((i+j*7)%5)),"paper",skew)
			_text(tag+Z*.001,"%s • %02d" % ["ABCD"[3-j],i+1],.032,.092,INK,skew,Type.STAMP)
			for s: float in BOTH:
				_box(tag+skew.x*s*.069+Z*.005,Vector3(.006,.001,.001),INK,"iron",Basis(Z,s*wear+.71))
	_box(Vector3(0,1.39,-.934),Vector3(2.8,.42,.076),PAINT[city],"enamel")
	for side: float in BOTH:
		for end: float in BOTH:
			var nail := Vector3(1.336*side,1.39+.139*end,-.897)
			_rod(nail,nail+Z*.01,.013,COPPER)
			_box(nail+Z*.01,Vector3(.018,.003,.002),INK,"iron",Basis(Z,side*end*.64))
	var house := Type.concession(title)
	var legend: String = Atlas.NAMES[city].to_upper()+"   •   "+title
	if house==Type.ITALIC: legend=Atlas.NAMES[city]+"  •  Tea Room"
	_text(Vector3(0,1.389,-.896),legend,.207,2.48,IVORY,Basis.IDENTITY,house)
	for s: float in BOTH:
		_box(Vector3(0,1.39+s*.185,-.892),Vector3(2.72,.012,.005),GILT,"brass")
	var light := Vector3(0,1.481,.204)
	_rod(light,light+Y*.38,.024)
	_orb(light,Vector3(.46,.184,.371),JADE,"enamel")
	_orb(light-Y*.052,Vector3(.366,.171,.295),Color("cc9551"),"glow")
	_work_light(light-Y*.147,Vector3(0,.12,-.158),2.67)
	match title:
		"RAIL   TICKETS":
			_tickets(city)
			_ticket_case(city)
		"ROYAL   MAIL":
			_post()
			Goods.place(b,"trunk",frame*Vector3(-1.172,0,-.243),.505,-.124)
		"TEA   ROOM": _tea()
		_: _news(city)
	await _end(resume)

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
	if set_id==0 or set_id==3:
		var side := -1. if set_id==0 else 1.
		Goods.place(b,"case" if set_id==0 else "trunk",frame*Vector3(.863*side,0,.057),.708,
				(0. if front>0. else PI)+side*.16)
	for s: float in BOTH:
		for j in 4:
			_orb(X*s*1.34+Y*(.123+j*.142)-Z*(.277+j*.026),Vector3(.031,.031,.012),GILT)
	if set_id==0 or set_id==3:
		# A doctor's bag with a pinched throat, bail handle and brass hasp.
		var q := X*(.614 if set_id==0 else -.45)
		_contact(q,.512,.302)
		_cast(q+Y*.143,Vector3(.512,.286,.302),SADDLE,"leather")
		_cast(q+Y*.023,Vector3(.528,.042,.313),DARK,"leather")
		for s: float in BOTH:
			_box(q+Y*.327+Z*s*.084,Vector3(.512,.021,.158),SADDLE,"leather",Basis(X,s*.54))
			_box(q+Y*.19+X*s*.243,Vector3(.029,.366,.162),DARK,"leather")
			_rod(q+X*s*.242+Z*.149,q+Y*.292+X*s*.242+Z*.149,.008,DARK,"leather")
			_rod(q+X*s*.242+Z*.149+Y*.292,q+Y*.371+X*s*.242,.008,DARK,"leather")
		_box(q+Y*.374,Vector3(.539,.022,.043),GILT,"brass")
		_box(q+Y*.368+Z*.028,Vector3(.086,.047,.026),GILT,"brass")
		_grip(q+Y*.383,.207,Y)
		if set_id==0: _paper(X*-.073,.416,.405,Prints.COVERS[city],.157)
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
		# Waxed thread just inside strap edges and scuffed, double-sided piping.
		for side: float in BOTH:
			var seam := p+X*(s*.37+side*.023)+Z*.3841
			for i in 21:
				var pin := seam+Y*(.016+i*.0257)
				_rod(pin,pin+Y*.013,.0011,HEMP,"cloth")
			for i in 12:
				var pin := p+Y*.551+X*(s*.37+side*.023)+Z*(.335-i*.06)
				_rod(pin,pin-Z*.022,.0011,HEMP,"cloth")
		var corner := p+X*s*.575+Z*.371
		_rod(corner+Y*.056,corner+Y*.5,.006,DARK,"leather")
		for h: float in [.037,.515]:
			var q := p+X*s*.546+Y*h
			for dz: float in BOTH:
				_cast(q+Z*.36*dz,Vector3(.087,.065,.041),GILT,"brass")
				_cast(q+Z*.327*dz+X*s*.033,Vector3(.023,.065,.092),GILT,"brass")
				_rod(q+Z*.303*dz+X*s*.043,q+Z*.303*dz+X*s*.049,.007,COPPER)
				var lip := q+Z*.33*dz+Y*signf(h-.2)*.033
				_cast(lip,Vector3(.085,.009,.084),GILT,"brass")
			for dx: float in BOTH:
				var stud := q+Z*.381+X*dx*.025
				_rod(stud-Z*.003,stud+Z*.004,.007,IRON,"iron")
				_rod(stud+Z*.004-Y*.004,stud+Z*.004+Y*.004,.001,GILT)
		var buckle := p+X*s*.37+Y*.372+Z*.391
		for j: float in BOTH:
			_box(buckle+Y*j*.039,Vector3(.092,.011,.013),GILT,"brass")
			_box(buckle+X*j*.04,Vector3(.012,.077,.013),GILT,"brass")
		_box(buckle-Y*.081,Vector3(.058,.118,.015),DARK,"leather")
		for j in 4: _rod(buckle-Y*(.091+.03*j),buckle-Y*(.091+.03*j)+Z*.011,.005,INK,"iron")
		_rod(buckle+Y*.04,buckle-Y*.011,.005)
	_grip(p+Y*.193+Z*.367,.239,Z)
	_cast(p+Vector3(0,.369,.384),Vector3(.123,.109,.029),GILT,"brass")
	for side: float in BOTH:
		for dy: float in BOTH:
			var stud := p+Vector3(side*.046,.369+dy*.038,.401)
			_rod(stud-Z*.004,stud+Z*.001,.0045,COPPER)
		var hinge := p+Vector3(side*.051,.411,.404)
		_rod(hinge,hinge-X*side*.052,.007,COPPER)
		var foot := p+X*.119*side+Y*.193+Z*.391
		_rod(foot,foot+Z*.02,.021,COPPER)
		_rod(foot+Z*.019,foot+Z*.026,.012,GILT)
	_rod(p+Vector3(0,.373,.391),p+Vector3(0,.373,.403),.014,DARK,"iron")
	_box(p+Vector3(0,.354,.401),Vector3(.013,.027,.008),DARK,"iron")
	var tag := p+Vector3(.229,.248+.031*signf(p.x),.399)
	var rot := Basis(Z,.219+.13*signf(p.x))
	_box(tag,Vector3(.224,.123,.009),IVORY,"paper",rot)
	_box(tag-rot.y*.044+Z*.005,Vector3(.214,.014,.003),WINE,"paper",rot)
	_text(tag+Z*.0045,destination.to_upper(),.029,.19,INK,rot,Type.STAMP)
	_text(tag+rot.y*.029+Z*.0045,"B.R.    •    BAGGAGE",.011,.134,INK,rot)
	var eye := tag+rot.y*.042+rot.x*.091+Z*.006
	_rim(eye,.023,GILT,Basis(X,PI*.5))
	_rod(eye,p+Vector3(.366,.388,.392),.003,HEMP,"rope")

func _refractor(p: Vector3) -> void:
	# In transit, the drawtube rides in two padded yokes above the case.
	var axis := p+Y*.188
	for s: float in BOTH:
		var q := p+X*.247*s
		_cast(q+Y*.022,Vector3(.088,.044,.337),WALNUT,"wood")
		_cast(q+Y*.071,Vector3(.078,.064,.21),DARK,"leather")
		for dz: float in BOTH:
			_rod(q+Z*dz*.14+Y*.041,q+Z*dz*.14+Y*.049,.009,GILT)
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
	_cast(axis+Z*.092,Vector3(.29,.063,.008),INK,"enamel")
	for sign_x: float in BOTH:
		for h: float in BOTH:
			var pin := axis+X*sign_x*.132+Y*h*.021+Z*.094
			_rod(pin,pin+Z*.004,.004,GILT)
	for i in 17:
		var graduation := axis-X*(.349+.0044*i)+Y*.041+Z*.049
		_rod(graduation,graduation+(Y-Z)*(.008 if i%4 else .014),.0008,IVORY,"enamel")
	_text(axis+Z*.096,"STARMINSTER",.04,.26)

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
		_text(q+Z*.006,["HANDLE WITH CARE","THIS WAY UP","KEEP DRY"][(i+city)%3],.052,.45,INK,Basis.IDENTITY,Type.STAMP)
	for s: float in BOTH:
		_trunk(X*s*.63+Y*.72,Atlas.NAMES[posmod(city+int(s),5)])
	var right := Vector3(.63,1.27,0)
	var left := Vector3(-.63,1.27,0)
	if p.z<0. and p.x>0.:
		var lamp := left-X*.294-Z*.089
		_contact(lamp,.286,.286,true)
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
		_paper(left+X*.17+Z*.06,.474,.49,Prints.DOCUMENTS[city],.23)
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
				_text(right+Y*.142+Z*.1915,"BOTANICAL EXPEDITION",.048,.57)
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
	# A slotted ash door in front of the boiler. Only the raised rim
	# reaches the cylinder. The twelve clear slots expose the recessed
	# firebrick to both daylight and the lamp above the footplate.
	_box(Vector3(0,1.28,1.579),Vector3(1.17,.195,.037),INK,"iron")
	for sign_x: float in BOTH:
		_box(Vector3(.56025*sign_x,1.28,1.618),Vector3(.0995,.242,.132),IRON,"iron")
		_box(Vector3(0,1.28+sign_x*.095,1.638),Vector3(1.021,.052,.092),IRON,"iron")
	for i in 11:
		_box(Vector3((i-5)*.089,1.28,1.668),Vector3(.047,.138,.032),IRON,"iron")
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
	_text(Vector3(-.944,2.076,1.5435),"CINDERWICK",.046,.319)
	_text(Vector3(-.944,1.981,1.5435),"No. "+str(int(p.z)),.056,.283)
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
	_text(centre+slope.z*.0225+slope.y*.032,"WEEPING WILLOW" if row%2 else "SILVER FIR",.06,.481,IVORY,slope)
	_text(centre+slope.z*.0225-slope.y*.048,"VERDANT   •   %02d" % (row+1+(6 if side>0. else 0)),.034,.36,IVORY,slope)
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
	_text(base+Vector3(0,-.19,.408),"CELESTIAL EQUATOR" if side>0. else "ECLIPTIC",.105,1.154)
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
	_text(plaque+Z*.0515,"BERTH   %02d" % berth,.104,.603)
	_end()
