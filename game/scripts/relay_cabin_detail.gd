extends RefCounted
## Kestrel-specific changes, before the existing per-room material weld.
## The kit owns both the drawing surfaces and the low-cost shadow pass.
const Set = preload("res://scripts/crew_kit.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]

var pieces := {}

func stock(finish: String) -> Forge:
	if not pieces.has(finish): pieces[finish] = Forge.new()
	return pieces[finish]

# Relay Forge packs an unrelated vertex payload for its own shader.
# Here a positive UV2 would incorrectly mark a curved face as a flat
# fitting. Let solid.gdshader derive metric grain in the ship's frame.
func weld(k, xf: Transform3D) -> void:
	for finish: String in pieces:
		var f: Forge = pieces[finish]
		var a := f._arrays()
		a[Mesh.ARRAY_CUSTOM0] = null
		a[Mesh.ARRAY_TEX_UV2] = null
		a[Mesh.ARRAY_COLOR] = null
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		k._append(k._dark() if finish=="shade" else k._tool(finish),m,0,xf)
	pieces.clear()

func plates(k, p: Vector3, count:=1) -> void:
	if not k._cached.is_empty(): return
	# The 62 mm foot sits on the well of the next plate. Outside that
	# radius the underside turns up before the rim of the lower plate.
	for i in count:
		var o := Y*i*.014
		stock("ceramic").turned(o,[
			Vector2(.0,.007),Vector2(.053,.007),Vector2(.057,.006),
			Vector2(.059,.001),Vector2(.060,.0),Vector2(.064,.0),
			Vector2(.065,.001),Vector2(.066,.006),Vector2(.072,.007),
			Vector2(.081,.010),Vector2(.092,.016),Vector2(.105,.024),
			Vector2(.117,.028),Vector2(.121,.032),Vector2(.122,.035),
			Vector2(.121,.037),Vector2(.119,.038),Vector2(.115,.037),
			Vector2(.110,.035),Vector2(.101,.031),Vector2(.092,.025),
			Vector2(.083,.019),Vector2(.077,.016),Vector2(.070,.0145),
			Vector2(.062,.014),Vector2(.0,.014)],72)
		# Two fired blue bands follow the lip, one inside the eating face.
		var line := stock("glaze_blue")
		line.ring(o+Y*.037,Y,.1165,.00155,72,8)
		line.ring(o+Y*.0316,Y,.103,.00086,72,6)
		stock("shade").rod(o+Y*.0002,o+Y*.035,.062,.12,24)
	weld(k,k.at*Transform3D(Basis.IDENTITY,p))

static func _ridge(u:float) -> float:
	return exp(-u*u)

# Compress the lower shell against the mattress. Both halves are warped
# by position so that their shared seam survives GLB vertex splits.
static func _pillow(p:Vector3, variation:int) -> Vector3:
	var u := p.x/.31
	var v := p.z/.19
	var phase := variation*2.17
	var edge := maxf(absf(u),absf(v))
	var upper := smoothstep(.052,.108,p.y)
	var dent := _ridge((u-.26*cos(phase))/.43)*_ridge((v+.19*sin(phase))/.55)
	var pinch := sin(16.*u+4.*v+phase)+.63*sin(21.*v-5.*u+phase)
	var q := p
	q.y = maxf(.0,p.y-.028)
	q.y += .008*pinch*smoothstep(.39,.99,edge)
	q.y += upper*(.013+.016*sin(phase)-.028*dent+.011*u*cos(phase))
	q.y += .009*(1.-upper)*_ridge((edge-.83)/.17)
	q.y = maxf(.0,q.y)
	q.x += .013*sin(4.*v+phase)*absf(u)+.006*sin(v*15.+phase)*u
	q.z += .008*sin(5.*u+phase)*v+.007*pinch*absf(v)
	return q

static func _drape(p:Vector3, style:String) -> Vector3:
	var q := p
	if style=="blanket_folded":
		q.y += (.005*sin(25.*p.x+13.*p.z)+.003*sin(39.*p.z-16.*p.x))*smoothstep(.0,.06,p.y)
		q.z += .007*sin(31.*p.x+36.*p.y)
		return q
	var double := style=="captain_blanket"
	var slept := style=="blanket_slept"
	var half_width := .775 if double else .433
	var foot := 2.05 if double else 1.90
	var height := .16 if double else .13
	var start := .55 if double else (.82 if slept else .52)
	var x := p.x/half_width
	var run := p.z-start
	var side := smoothstep(.80,.997,absf(x))
	var flat := smoothstep(height-.087,height-.021,p.y)
	var phase := 3.6 if slept else (1.73 if double else .0)
	# A broad slack area, compression at the turned head and two opposing
	# fans of folds pulled from opposite corners, all fixed to the cloth.
	var drift := .44*sin(run*4.2+phase)+.12*sin(run*11.)
	var gather := .036*_ridge((x+.51-.46*run+.14*drift)/.125)*_ridge((run-.48)/.57)
	gather += .027*_ridge((x-.69+run*.49+.13*drift)/.082)*_ridge((run-.80)/.54)
	gather += .016*_ridge((run-.28-.12*sin(2.5*x+phase))/.054)
	var ridges := .009*sin(15.*x+6.*run+3.*drift)+.006*sin(24.*run+6.*x+2.*drift)
	var hem := .033*_ridge((run-.046-.028*sin(x*4.))/.053)
	var loose := 1.25 if slept else (1. if double else .65)
	# The simulated blankets have a 4 mm shell. Keep its bottom on the
	# mattress under the broad folds instead of lifting both faces.
	var rest := height+(.012 if slept else .008)
	var bottom := (1.-smoothstep(rest-.0006,rest+.0046,p.y))
	bottom *= 1.-smoothstep(.76,.94,absf(x))
	bottom *= 1.-smoothstep(foot-.138,foot-.06,p.z)
	var rise := .019+loose*(gather+hem+ridges+.009*sin(4.3*x+phase+run*3.))
	q.y += flat*lerpf(maxf(.002,rise),height-rest-.001,bottom)
	q.y += side*(.013*sin(11.*run+9.*x)+.008*cos(18.*run+phase))
	q.x += signf(x)*side*(.013+.011*sin(run*17.+phase)+.007*sin(run*30.+7.*x))
	q.z += .016*sin(6.*x+phase)*(1.-smoothstep(.0,.35,run))
	# Roll the free edge over the footboard; the crew berth has a shorter,
	# tucked return so that it stays behind the ladder.
	var turn := smoothstep(foot-.113,foot-.005,p.z)
	q.z += (.072*turn-.037*turn*turn)*(1. if double else .76)
	q.y -= (.094 if double else .046)*smoothstep(foot-.049,foot+.007,p.z)*(1.-.42*side)
	return q

static func _cloth_mesh(mesh:Mesh, surface:int, style:String, variation:int) -> ArrayMesh:
	var a := mesh.surface_get_arrays(surface)
	var p:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var index:PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var smooth := PackedVector3Array()
	smooth.resize(p.size())
	for i in p.size():
		p[i] = _pillow(p[i],variation) if style=="pillow" else _drape(p[i],style)
	# Godot's face order is clockwise. Area weighting avoids the tiny
	# triangles at the seam distorting the normals of the large panels.
	for t in range(0,index.size(),3):
		var i := index[t]
		var j := index[t+1]
		var l := index[t+2]
		var area := (p[l]-p[i]).cross(p[j]-p[i])
		smooth[i] += area
		smooth[j] += area
		smooth[l] += area
	var tint := PackedColorArray()
	for i in p.size():
		if smooth[i].length_squared()>1e-16: n[i] = smooth[i].normalized()
		var up := n[i].y
		var open := .59+.41*smoothstep(-.65,.42,up)
		tint.append(Color(open,1.,1.))
	a[Mesh.ARRAY_VERTEX] = p
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = tint
	a[Mesh.ARRAY_TANGENT] = null
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return result

func cloth(k, style:String, p:Vector3, yaw:=0., variation:=0) -> void:
	if not k._cached.is_empty(): return
	var xf:Transform3D = k.at*Transform3D(Basis(Y,deg_to_rad(yaw)),p)
	for part in Set.prop(style):
		var mesh := _cloth_mesh(part[0],part[1],style,variation)
		k._append(k._tool(part[2]),mesh,0,xf)
	# Deform the production shadow proxy with exactly the same constraints.
	if Set._library.has(style+"_shade"):
		var proxy:Array = Set._library[style+"_shade"][0]
		k._append(k._dark(),_cloth_mesh(proxy[0],proxy[1],style,variation),0,xf)
	if style=="pillow":
		var thread := stock("curtain")
		for s:float in BOTH:
			var seam:Array = []
			for i in 21:
				var u := i*.1-1.
				seam.append(_pillow(Vector3(u*.2945,.065,s*.19*(1.-.06*u*u)),variation))
			for i in 20: thread.rod(seam[i],seam[i+1],.0026,.0026,6,false)
			seam.clear()
			for i in 15:
				var v := i/7.-1.
				seam.append(_pillow(Vector3(s*.31*(1.-.05*v*v),.065,v*.1786),variation))
			for i in 14: thread.rod(seam[i],seam[i+1],.0026,.0026,6,false)
		weld(k,xf)

# The 150 x 280 mm pressed shell is the imported one. Replace its solid
# black rectangle and wire handle with a lever, keeper, bail and hinges.
func ammo(k, p:Vector3, yaw:float, slate:=false) -> void:
	if not k._cached.is_empty(): return
	var xf:Transform3D = k.at*Transform3D(Basis(Y,deg_to_rad(yaw)),p)
	var paint := "case_slate" if slate else "olive"
	for part in Set.prop("ammo_box"):
		if part[2]=="olive": k._append(k._tool(paint),part[0],part[1],xf)
	var body := stock(paint)
	var zinc := stock("galv")
	var steel := stock("steel")
	var black := stock("graphite")
	var seal := stock("rubber")
	stock("shade").box(Vector3(0,.101,0),Vector3(.15,.199,.28))
	# Lower rolled foot bears on the table; a rubber gasket separates
	# the lid's hem from the reinforcing bead on the can.
	body.bevel(Y*.006,Vector3(.154,.012,.284))
	zinc.bevel(Y*.012,Vector3(.155,.004,.285))
	body.bevel(Y*.169,Vector3(.155,.009,.285))
	seal.bevel(Y*.1775,Vector3(.157,.007,.287))
	zinc.bevel(Y*.182,Vector3(.160,.004,.29))
	for s:float in BOTH:
		for r:float in BOTH:
			# Half-buried beads pressed into the lid and sidewalls.
			body.rod(Vector3(s*.051,.199,r*.018),Vector3(s*.051,.199,r*.116),.007,.007,10)
			body.rod(Vector3(s*.073,.038,r*.107),Vector3(s*.073,.142,r*.107),.008,.008,10)
		body.bevel(Vector3(s*.075,.089,0.),Vector3(.006,.091,.166))
		body.bevel(Vector3(s*.044,.092,.139),Vector3(.013,.114,.009))
		zinc.bevel(Vector3(0,.201,s*.063),Vector3(.056,.005,.039))
		for x:float in BOTH:
			var seat:=Vector3(.013*x,.207,s*.064)
			black.bevel(seat,Vector3(.005,.015,.021))
			steel.rod(seat+Y*.001-X*.004,seat+Y*.001+X*.004,.004,.004,10)
			zinc.rod(Vector3(.021*x,.203,s*.064),Vector3(.021*x,.206,s*.064),.003,.003,8)
		zinc.rod(Vector3(s*.061,.176,-.144),Vector3(s*.026,.176,-.144),.006,.006,10)
		black.bevel(Vector3(s*.044,.168,-.142),Vector3(.028,.046,.004))
	var a:=Vector3(.0,.208,.064)
	steel.pipe([a,Vector3(0,.235,.057),Vector3(0,.241,.045),
		Vector3(0,.241,-.045),Vector3(0,.235,-.057),Vector3(0,.208,-.064)],.0044,8)
	seal.rod(Vector3(0,.241,-.043),Vector3(0,.241,.043),.009,.009,14)
	for i in range(-4,5):
		black.ring(Vector3(0,.241,i*.009),Z,.0088,.0012,12,5)
	stock("shade").box(Vector3(0,.24,0),Vector3(.017,.017,.098))
	# Pivot pin, sprung over-centre strap and a folded lip on the keeper.
	black.bevel(Vector3(0,.113,.143),Vector3(.053,.067,.007))
	zinc.bevel(Vector3(0,.193,.147),Vector3(.054,.015,.009))
	zinc.bevel(Vector3(0,.197,.152),Vector3(.054,.006,.009))
	var post:=Vector3(0,.138,.154)
	steel.rod(post-X*.031,post+X*.031,.005,.005,12)
	for s:float in BOTH:
		zinc.bevel(Vector3(s*.023,.126,.149),Vector3(.006,.035,.014))
		for y:float in [.088,.116]:
			var stud:=Vector3(s*.019,y,.146)
			steel.rod(stud,stud+Z*.004,.0034,.0031,9)
		steel.rod(Vector3(s*.019,.139,.156),Vector3(s*.019,.191,.158),.0026,.0026,8)
	steel.rod(Vector3(-.021,.191,.158),Vector3(.021,.191,.158),.0027,.0027,8)
	zinc.bevel(Vector3(0,.119,.157),Vector3(.033,.051,.007),Basis(X,-.12))
	black.bevel(Vector3(0,.118,.162),Vector3(.021,.029,.003),Basis(X,-.12))
	zinc.bevel(Vector3(0,.094,.164),Vector3(.038,.009,.011))
	stock("shade").box(Vector3(.0,.135,.151),Vector3(.042,.091,.017))
	weld(k,xf)

# Keep the vise, bench, drawers, bins, lamp and perforations in the GLB.
# Remove just the original flat tool silhouettes, in board coordinates.
static func _bare_board(source:Mesh, surface:int, finish:String) -> ArrayMesh:
	var a := source.surface_get_arrays(surface)
	var points:PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var triangles:PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kept := PackedInt32Array()
	for t in range(0,triangles.size(),3):
		var p := (points[triangles[t]]+points[triangles[t+1]]+points[triangles[t+2]])/3.
		if p.y>1.355 and p.y<1.78 and p.z>.021 and p.z<.051 and (finish!="dark" or p.x<.1):
			continue
		kept.append(triangles[t])
		kept.append(triangles[t+1])
		kept.append(triangles[t+2])
	a[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh

func _peg(x:float,y:float) -> void:
	var p := Vector3(x,y,.020)
	stock("graphite").rod(p,p+Z*.015,.015,.012,12)
	stock("steel").rod(p+Z*.012,p+Z*.085,.005,.005,10)
	stock("steel").rod(p+Z*.083-Y*.002,p+Z*.091+Y*.017,.005,.005,10)
	stock("shade").box(p+Z*.046,Vector3(.013,.013,.092))

func _spanner(i:int) -> void:
	var s := 1.-.064*i
	var x := -.844+i*.083
	var top := Vector3(x,1.759-.012*s,.091)
	var heel := top-Y*(.351-.028*i)
	var steel := stock("steel")
	var satin := stock("galv")
	_peg(x,1.759)
	steel.ring(top,Z,.022*s,.0069*s,24,8)
	satin.bevel((top+heel)*.5,Vector3(.025*s,top.y-heel.y-.04*s,.011))
	steel.bevel((top+heel)*.5+Z*.0056,Vector3(.014*s,top.y-heel.y-.085*s,.002))
	steel.rod(top-Y*.018*s,top-Y*.046*s,.012*s,.009*s,10)
	# Open jaws on a 15 degree offset, each with a flat working face.
	var tilt := Basis(Z,.262)
	steel.bevel(heel+Y*.017,Vector3(.047,.032,.016)*s,tilt)
	for side:float in BOTH:
		var arm:=tilt*Vector3(side*.021,-.003,.0)
		steel.bevel(heel+arm*s,Vector3(.013,.039,.016)*s,tilt*Basis(Z,.11*side))
	stock("shade").box((top+heel)*.5,Vector3(.025*s,top.y-heel.y+.026,.012))
	stock("shade").box(heel,Vector3(.049*s,.035*s,.015))

func _pliers(i:int) -> void:
	var p:=Vector3(-.237+i*.132,1.624,.094)
	var grip:=stock(["red","orange","blue"][i])
	var steel:=stock("steel")
	var black:=stock("graphite")
	for s:float in BOTH:
		_peg(p.x+.023*s,p.y-.016)
		var a:=p+Vector3(.026*s,-.064,.0)
		var b:=p+Vector3(.038*s,-.162,.005)
		var c:=p+Vector3(.031*s,-.204,.009)
		steel.rod(p,a,.012,.009,12)
		grip.rod(a,b,.015,.014,12)
		grip.rod(b,c,.014,.012,12)
		black.rod(a+(p-a)*.07,a+(a-p)*.12,.017,.017,12)
		black.rod(c,c+Y*.015,.0125,.014,12)
		# Three jaw profiles, each a pair of separate forgings.
		var tip:=Vector3(.005*s,[.107,.069,.088][i],0.)
		steel.rod(p+X*.011*s,p+tip,.0115,.004 if i==0 else .007,10)
		black.bevel(p+tip-Y*.009,Vector3(.008,.019,.014))
		stock("shade").rod(c,p,.013,.012,6)
	steel.rod(p-Z*.014,p+Z*.014,.026,.025,16)
	black.rod(p+Z*.014,p+Z*.017,.012,.012,14)
	steel.rod(p+Z*.017,p+Z*.019,.007,.007,12)
	stock("shade").rod(p,p+Y*.086,.022,.009,6)

func _hand_tools() -> void:
	var steel:=stock("steel")
	var black:=stock("graphite")
	var zinc:=stock("galv")
	for y:float in [1.759,1.176]:
		black.bevel(Vector3(-.314,y,.032),Vector3(1.30,.049,.025))
		zinc.bevel(Vector3(-.314,y+.021,.045),Vector3(1.30,.005,.006))
		for x:float in [-.944,-.341,.307]:
			steel.rod(Vector3(x,y,.043),Vector3(x,y,.05),.007,.007,8)
	for i in 7: _spanner(i)
	for i in 3: _pliers(i)
	# Hammer retained under its head by a pair of upturned pins.
	for s:float in BOTH: _peg(.177+s*.038,1.714)
	var head:=Vector3(.177,1.744,.088)
	stock("wood").rod(head-Y*.367,head+Y*.024,.021,.013,14)
	black.bevel(head,Vector3(.116,.053,.053))
	steel.rod(head+X*.051,head+X*.091,.018,.029,12)
	steel.rod(head-X*.052,head-X*.086,.024,.013,12)
	stock("rubber").rod(head-Y*.376,head-Y*.256,.024,.019,14)
	stock("shade").box(head,Vector3(.18,.057,.055))
	stock("shade").rod(head,head-Y*.376,.019,.019,6)
	_peg(.326,1.721)
	steel.bevel(Vector3(.326,1.566,.077),Vector3(.042,.385,.009))
	black.bevel(Vector3(.423,1.748,.076),Vector3(.229,.042,.022))
	for i in 17:
		black.box(Vector3(.314,1.395+.018*i,.082),Vector3(.016 if i%5==0 else .009,.002,.001))
	# Hex bits and sockets seat on the lower organizer, with dark bores
	# inside the rolled ends instead of circles printed on the board.
	zinc.bevel(Vector3(-.513,1.134,.078),Vector3(.83,.022,.109))
	for i in 11:
		var r:=.031-.0016*i
		var base:=Vector3(-.871+i*.071,1.146,.083)
		black.rod(base,base+Y*.011,r,r,12)
		steel.rod(base+Y*.009,base+Y*.073,r,r*.9,16)
		zinc.ring(base+Y*.027,Y,r*.967,.0025,16,6)
		black.rod(base+Y*.073,base+Y*.074,r*.64,r*.64,6)
	stock("shade").box(Vector3(-.513,1.159,.078),Vector3(.82,.073,.098))
	for i in 4:
		var p:=Vector3(.47+i*.125,1.61,.135)
		var paint:=stock(["orange","blue","linen","green"][i])
		paint.bevel(p+Y*.045,Vector3(.124,.018,.029))
		black.bevel(p+Y*.005,Vector3(.092,.036,.009))
		stock("paper").box(p+Y*.005+Z*.005,Vector3(.076,.023,.002))
		for j in 4:
			black.box(p+Vector3(-.026+.015*j,.008,.0065),Vector3(.008,.004,.001))
		zinc.rod(p+Z*.002-Y*.034,p+Z*.008-Y*.034,.007,.006,8)
	# A few tools are out of the organizer on a marked rubber pad.
	stock("rubber").bevel(Vector3(-.346,.911,.469),Vector3(.375,.007,.353))
	for i in 3:
		var p:=Vector3(-.455+i*.091,.931,.583)
		var axis:=Vector3(.17*i,-.01,-1.).normalized()
		stock("blue" if i==1 else "red").rod(p,p+axis*.106,.015,.02,14)
		black.rod(p+axis*.096,p+axis*.118,.022,.021,14)
		steel.rod(p+axis*.118,p+axis*(.265-.021*i),.005,.005,10)
		stock("shade").rod(p,p+axis*.119,.017,.017,6)
	# Metal front strip, rubbed at the vise and anchored into both
	# ends. Protect just the portion used for clamping and measuring.
	zinc.bevel(Vector3(-.433,.877,.701),Vector3(1.074,.039,.008))
	for i in 7:
		var start:=Vector3(-.918+i*.157,.877,.705)
		black.rod(start,start+Z*.004,.005,.005,8)

func workbench(k, below:Node3D) -> void:
	var xf:Transform3D=k.at
	# Both lights remain in the ship's local frame on cache hits. The
	# rail grazes the actual board; the articulated arm lights the pad.
	var task:=preload("res://scripts/task_lighting.gd")
	task.mount(below,Set.coat("steel") as ShaderMaterial,
		xf*Vector3(-.26,1.93,.342),xf*Vector3(-.25,1.51,.07),
		Color("e5f1ff"),.68,1.54,67.,.084,Color("93999d"),.75,Z,true)
	task.mount(below,Set.coat("wood") as ShaderMaterial,
		xf*Vector3(.42,1.31,.42),xf*Vector3(.176,.917,.42),
		Color("ffe1af"),.37,1.13,55.,.048,Color("c79969"),.47,Y,true)
	if not k._cached.is_empty(): return
	for part in Set.prop("workbench"):
		var finish:String=part[2]
		if finish in ["steel","wood","red","dark"]:
			k._append(k._tool(finish),_bare_board(part[0],part[1],finish),0,xf)
		else:
			k._append(k._tool(finish),part[0],part[1],xf)
	var proxy:Array=Set._library.workbench_shade[0]
	k._append(k._dark(),proxy[0],proxy[1],xf)
	_hand_tools()
	for s:float in BOTH:
		var p:=Vector3(.933*s,1.96,.02)
		stock("graphite").bevel(p+Z*.166,Vector3(.042,.056,.352))
		stock("steel").rod(p-Y*.145,p+Z*.293,.009,.009,8)
	var rail:=Vector3(0.,1.974,.344)
	stock("graphite").bevel(rail,Vector3(1.925,.062,.092))
	stock("galv").bevel(rail+Z*.045,Vector3(1.919,.028,.009))
	stock("lamp_work").bevel(rail-Y*.032,Vector3(1.768,.009,.064))
	stock("shade").box(rail,Vector3(1.926,.061,.092))
	weld(k,xf)
