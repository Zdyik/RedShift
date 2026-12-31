extends "res://scripts/relay_block_kit.gd"
## A reusable perimeter around the fixed-size service core. All lengths are
## metres, the front is at z=0. No scale is applied to actors or collisions.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const PLASTER:=Color("c9c0b0")
const BRONZE:=Color("b69364")
const PANEL:=Color("525c62")
const SIDE_LIGHT_INSET:=.57
var rooms:=[]
var details:=[]
var roof_mesh:Mesh
var _roof:Forge
var roof_shapes:Array
var lanes:=[]
var spine_end:=12.8
var occlusion:ArrayOccluder3D
var points:=PackedVector3Array()
var faces:=PackedInt32Array()

# Inscribed two-sided depth planes. All doorways, glazing, lift openings,
# stairs and links are deliberately absent from this low resolution mesh.
func _screen(p:Vector3,x:Vector3,y:Vector3):
	var i:=points.size()
	points.append_array(PackedVector3Array([p-x-y,p+x-y,p+x+y,p-x+y]))
	faces.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3,i+2,i+1,i,i+3,i+2,i]))

func _slab(p:Vector3,s:Vector3,roof:bool):
	if not roof and minf(s.x,s.z)>.18:_screen(p-Y*.1,X*(s.x*.5-.07),Z*(s.z*.5-.07))
	surface(PANEL if roof else Color("b3b4ad"),p+Y*(H-.1 if roof else -.1),s,true,31 if roof else 30)

func _deck(roof:bool):
	_slab(Vector3(0,0,-(depth+11.4)*.5),Vector3(2.*wide,.2,depth-11.4),roof)
	for side in [-1.,1.]:
		_slab(Vector3(side*(wide+7.6)*.5,0,-5.7),Vector3(wide-7.6,.2,11.4),roof)

func assemble(size:Vector2,exits:int,bake_only:=false):
	_building=bake_only
	# Terrazzo finishes 3.5 mm above the physical deck.
	contact_height=.005
	wide=size.x*.5
	depth=size.y
	_deck(true)
	for side in [-1.,1.]:
		var p:=Vector3(side*(wide-.14),H+.31,-depth*.5)
		surface(PANEL,p,Vector3(.24,.62,depth),true,4)
		surface(SILVER,p+Y*.327,Vector3(.28,.04,depth),false,32)
		surface(PANEL,Vector3(side*(wide+7.6)*.5,H+.31,-.18),Vector3(wide-7.6,.62,.29),true,4)
	surface(PANEL,Vector3(0,H+.31,-depth+.14),Vector3(2.*wide,.62,.23),true,4)
	if _building:
		_roof=shell
		_roof.prepare_lods()
	else:roof_mesh=shell.mesh()
	roof_shapes=shapes
	shell=Forge.new()
	shapes=[]
	_deck(false)
	for s in [-1,1]:
		var p:=Vector3(s*(wide-.1),0,0)
		_glaze(p-Z*2.88,5.76,true)
		_glaze(p-Z*((depth+8.14)*.5),depth-8.14,true)
		if exits & (1 if s<0 else 2):
			surface(PANEL,p+Vector3(0,3.22,-6.95),Vector3(.21,.76,2.38),true,32)
			for z in [-5.76,-8.14]:block(GOLD,p+Vector3(0,1.41,z),Vector3(.22,2.82,.05),false,.84)
		else:_glaze(p-Z*6.95,2.38,true)
		_glaze(X*s*(wide+7.6)*.5,wide-7.6,false)
		_front(s)
	_glaze(Z*(-depth+.1),wide*2.,false)
	if depth<20.:_alcoves()
	else:_suites()
	if _building:
		for part in [f,shell,panes,contacts]:
			if part:part.prepare_lods()
		return self
	return finish_build()

func finish_build():
	if _building:
		_finish_shapes(shapes)
		_finish_shapes(roof_shapes)
		roof_mesh=_roof.mesh()
		_roof=null
		for i in details.size():details[i]=details[i].mesh()
		_building=false
	if not faces.is_empty():
		occlusion=ArrayOccluder3D.new()
		occlusion.set_arrays(points,faces)
	mesh=f.mesh()
	finish_mesh=shell.mesh()
	glass=panes.mesh()
	material=Mats.sm("relay_prop")
	f=null
	shell=null
	panes=null
	return self

func _glaze(p:Vector3,w:float,side:bool):
	var axis:=Z if side else X
	var n:=X if side else Z
	var extra:=.38 if side else (.49 if p.z> -1. else .41)
	var normal:=n*signf(p.dot(n)) if p.z!=0. else Z
	collider(p+Y*1.8+normal*extra*.5,axis*w+Y*3.6+n*(.19+extra))
	panes.box(p+Y*1.73,axis*w+Y*3.1+n*.043)
	surface(PANEL,p+Y*.098,axis*w+Y*.196+n*.24,false,32)
	surface(INK,p+Y*3.49,axis*w+Y*.62+n*.27,false,32)
	surface(BRONZE,p+Y*3.18,axis*w+Y*.044+n*.29,false,32)
	# Narrow glazing beads straddle the pane. The projecting cap and
	# continuous rubber seals catch the interior light from either side.
	surface(SILVER,p+Y*.201,axis*w+Y*.026+n*.277,false,32)
	surface(INK,p+Y*.222,axis*w+Y*.022+n*.079,false,13)
	surface(INK,p+Y*3.148,axis*w+Y*.024+n*.079,false,13)
	var count:=maxi(1,roundi(w/2.07))
	for j in count+1:
		var c:=p+axis*w*(float(j)/count-.5)
		surface(TRIM,c+Y*1.69,axis*.071+Y*3.21+n*.204,false,32)
		if j%4==0:surface(PANEL,c+Y*1.9,axis*.18+Y*3.8+n*.32,false,4)
		else:
			surface(INK,c+Y*1.69,axis*.094+Y*3.185+n*.067,false,13)
			surface(SILVER,c+Y*1.69,axis*.016+Y*3.185+n*.215,false,32)

func _wall(p:Vector3,span:Vector3,lit_side:=0.):
	if maxf(span.x,span.z)>.25:_screen(p+Y*1.8,(X if span.x>span.z else Z)*(maxf(span.x,span.z)*.5-.055),Y*1.755)
	# Side partitions belong to the permanent storey, not to a streamed
	# furnishing kit. Pack the actual lamp setback and lit face in the two
	# unused finish channels. A central passage has a lamp on one side only.
	var inset:=SIDE_LIGHT_INSET-span.x*.5 if span.z>span.x else 0.
	shell.paint(PLASTER,inset,.5+.5*lit_side,0.,25)
	shell.box(p+Y*1.8,span+Y*3.6)
	collider(p+Y*1.8,span+Y*3.6)
	var across:=X if span.z>span.x else Z
	var foot:=Vector2(span.x,span.z)+Vector2(across.x,across.z)*.05
	contact(p,foot,.37,.55,.18)
	# Recess the kick board under the panelling and cap its top lip.
	surface(INK,p+Y*.039,span+Y*.068+across*.061,false,13)
	surface(BRONZE,p+Y*.074,span+Y*.007+across*.068,false,32)
	var timber:=Color("956d52") if span.z>span.x else Color("755140")
	surface(timber,p+Y*.457,span+Y*.91+across*.048,false,21)
	surface(SILVER,p+Y*.112,span+Y*.012+across*.053,false,32)
	surface(BRONZE,p+Y*.927,span+Y*.031+across*.059,false,32)
	surface(TRIM,p+Y*3.49,span+Y*.105+across*.047,false,32)

func _door(p:Vector3,w:float):
	for sign_ in [-1,1]:
		_wall(p+X*sign_*(w+2.32)*.25,Vector3((w-2.32)*.5,0,.16))
		var jamb:Vector3=p+X*sign_*1.18
		shell.paint(Color("a38969"),.5,.06,0.,23)
		shell.bevel(jamb+Y*1.8,Vector3(.135,3.6,.222),Basis.IDENTITY,.009)
		surface(BRONZE,jamb+Y*1.39-X*sign_*.063,Vector3(.019,2.78,.236),false,32)
		surface(TRIM,jamb+Y*.117,Vector3(.152,.234,.24),false,32)
		surface(BRONZE,jamb+Y*.232,Vector3(.153,.023,.245),false,32)
		surface(TRIM,jamb+Y*2.837,Vector3(.147,.128,.235),false,32)
		for y in [1.08,1.127,1.174]:
			surface(INK,jamb+Y*y,Vector3(.088,.013,.227),false,32)
	surface(TRIM,p+Y*3.19,Vector3(2.32,.82,.18),true,32)
	surface(BRONZE,p+Y*2.853,Vector3(2.263,.023,.223),false,32)
	block(Color("ffde9c"),p+Y*2.79,Vector3(2.12,.034,.215),false,1.05)
	surface(BRONZE,p+Y*.009,Vector3(2.28,.017,.32),false,32)
	for j in 4:surface(INK,p+Y*.017+Z*(j-1.5)*.059,Vector3(2.17,.005,.015),false,13)

func _room(x:float,front:float,w:float,d:float,reverse:=false):
	var orient:=-1. if reverse else 1.
	var c:=Vector3(x,0,-front)
	_door(c,w)
	var centre:=c-Z*orient*d*.5
	rooms.append([Transform3D(Basis(Y,PI if reverse else 0.),centre),Vector2(w,d)])
	# Store small reliefs in room-local batches. The wall and collision
	# volume remain on the permanent storey even outside furniture range.
	var structural:=shell
	shell=Forge.new()
	_switch(c+X*1.461-Z*orient*.082+Y*1.19,Basis(Y,0. if reverse else PI))
	# Inlaid wall relief and a fitted sideboard run along a solid partition.
	var side_sign:= -1. if absf(x+w*.5-wide)<.1 else 1.
	var art:=centre+X*side_sign*(w*.5-.163)
	var oak:=Color("a87b53")
	var mat:=Color("233c48")
	surface(oak,art+Y*1.97,Vector3(.092,1.82,3.47),false,23)
	surface(mat,art+Y*1.97-X*side_sign*.053,Vector3(.031,1.7,3.35),false,24)
	var pos:=art+Y*1.97-X*side_sign*.071
	_wall_display(pos,side_sign,rooms.size()%6)
	var base:=art-X*side_sign*.246
	contact(base,Vector2(.456,3.30),.35,.65,.22)
	contact(base-X*side_sign*.20,Vector2(.048,3.28),.142,.52)
	surface(oak,base+Y*.42,Vector3(.49,.74,3.42),true,23)
	shell.paint(PLASTER,.33,.06,0.,30)
	shell.bevel(base+Y*.816,Vector3(.53,.074,3.49),Basis.IDENTITY,.011)
	surface(INK,base+Y*.048,Vector3(.412,.083,3.25),false,32)
	for j in 6:
		var door:=base+Z*(j-2.5)*.562-X*side_sign*.254
		surface(PANEL,door+Y*.43,Vector3(.029,.604,.546),false,23)
		Furniture.pull(shell,door+Y*.653-X*side_sign*.0145,.213,BRONZE,Basis(Y,-side_sign*PI*.5))
	_gallery(art,base,side_sign,d,rooms.size())
	block(Color("ffdda7"),art+Y*2.937-X*side_sign*.12,Vector3(.18,.048,3.34),false,.92)
	# A ceiling tray and two recessed linear lights frame each room.
	for side in [-1.,1.]:
		var margin:Vector3=centre+Z*side*(d*.5-.235)
		surface(Color("876248"),margin+Y*3.468,Vector3(w-.22,.192,.253),false,23)
		surface(BRONZE,margin+Y*3.391-Z*side*.129,Vector3(w-.26,.023,.027),false,32)
	_register(centre+Y*3.542+Z*orient*minf(d*.5-.682,2.89))
	if _building:
		shell.prepare_lods()
		details.append(shell)
	else:details.append(shell.mesh())
	shell=structural
	surface(Color("b3b0a5"),centre+Y*3.572,Vector3(w-.26,.05,d-.26),false,28)
	for side in [-1.,1.]:
		var lamp:Vector3=centre+X*side*(w*.5-SIDE_LIGHT_INSET)
		surface(TRIM,lamp+Y*3.51,Vector3(.19,.096,d-.84),false,32)
		surface(Color("896748"),lamp+Y*3.476+X*side*.248,Vector3(.304,.173,d-.79),false,23)
		block(IVORY,lamp+Y*3.45,Vector3(.094,.028,d-1.),false,1.1)

# Address-specific wall cabinets stay in the same streamed detail mesh.
# Its local Z faces into the room and the doors below still open clear.
func _wall_display(pos:Vector3,side_sign:float,style:int):
	var old:=shell.at
	shell.at=old*Transform3D(Basis(Y,-side_sign*PI*.5),pos)
	if style<2:
		shell.paint(IVORY,.5,0.,0.,18+style)
		shell.panel(Vector3.ZERO,Vector2(2.96,1.36),Basis.IDENTITY,0)
		for s in [-1.,1.]:
			surface(BRONZE,Y*s*.691,Vector3(2.988,.012,.014),false,32)
	elif style==2:
		# Three hanging scrolls, with the centre one slightly longer.
		for j in 3:
			var p:=X*(j-1)*.949
			var h:=1.43 if j==1 else 1.19
			surface(Color("986739"),p+Z*.024,Vector3(.823,h+.117,.046),false,15)
			shell.paint(IVORY,.69,0.,0.,18+j)
			shell.panel(p+Z*.049,Vector2(.754,h),Basis.IDENTITY,0)
			for s in [-1.,1.]:
				var rod:Vector3=p+Y*(h+.097)*s*.5+Z*.054
				shell.paint(BRONZE,.32,.65,0.,32)
				shell.rod(rod-X*.456,rod+X*.456,.019,-1.,8)
	elif style==5:
		# An orrery section with separate eccentric brass races.
		var c:=Z*.072
		shell.paint(BRONZE,.36,.68,0.,32)
		for j in 5:
			var r:=.292+.106*j
			shell.ring(c+X*(.372*j-.744),Z,r,.013,32,4)
			shell.ball(c+X*(.372*j-.744)+Vector3(cos(2.*j),sin(2.*j),0)*r,Vector3.ONE*.046,9,5)
		shell.rod(c-X*1.537,c+X*1.537,.016,-1.,8)
		shell.paint(IVORY,.78,0.,.56,1)
		shell.ball(c,Vector3.ONE*.159,20,10)
	else:
		# A shallow collection of folios and ceramics over the sideboard.
		for j in 2:
			var shelf:=Vector3(.23 if j==0 else -.23,j*.705-.558,.118)
			surface(OAK,shelf,Vector3(2.526,.051,.219),false,23)
			surface(BRONZE,shelf+Z*.113,Vector3(2.518,.013,.011),false,32)
			for s in [-1.,1.]:
				surface(BRONZE,shelf+Vector3(s*.966,-.093,-.091),Vector3(.029,.181,.032),false,32)
			for i in 11:
				var h:=.307+.096*sin(i*2.39+j)
				var p:=shelf+Vector3((i-5)*.087+.536*(1.-2.*j),.026+h*.5,.009*cos(i*4.78+j))
				var colour:Color=[IVORY,BRONZE,Color("792f21"),Color("344e43")][(i/3+j)%4]
				surface(colour,p,Vector3(.082,h,.157),false,15)
				surface(Color("bcaa85"),p+Y*(h*.5+.001),Vector3(.069,.002,.14),false,15)
				surface(colour.lightened(.13),p+Vector3(0,-h*.31,.079),Vector3(.079,.007,.004),false,15)
				surface(BRONZE,p+Vector3(0,.047,.081),Vector3(.058,.015,.006),false,32)
			for i in 2:
				var pot:=shelf+Vector3((.492+.271*i)*(2.*j-1.),.026,0)
				shell.paint(IVORY if i==0 else Color("6d9d91"),.31,0.,0.,17)
				var lip:=.321+i*.1
				# Profiles stay inside the 219 mm shelf. The rim turns back
				# inside the neck so the throat stays visible from above.
				var curve:=[Vector2(.061,0),Vector2(.061,.012),Vector2(.078,.025),
					Vector2(.098,.069),Vector2(.102,.129),Vector2(.091,.177),
					Vector2(.058,.213),Vector2(.036,.25)]
				if i==1:
					curve=[Vector2(.073,0),Vector2(.074,.014),Vector2(.087,.023),
						Vector2(.101,.154),Vector2(.1,.217),Vector2(.084,.251),
						Vector2(.043,.287),Vector2(.036,.312)]
				curve.append_array([Vector2(.034,lip-.017),Vector2(.044,lip-.009),
					Vector2(.041,lip),Vector2(.031,lip),Vector2(.027,lip-.026)])
				shell.turned(pot,curve,18)
				shell.paint(INK,.72,0.,0.,13)
				shell.rod(pot+Y*(lip-.029),pot+Y*(lip-.025),.027,-1.,12)
				shell.paint(BRONZE,.32,.67,0.,32)
				shell.ring(pot+Y*(lip-.01),Y,.043,.0027,18,4)
	shell.at=old

# Keep the wood slats, porcelain and stacked folios in the room's existing
# short-range detail mesh. Nothing projects beyond the built-in cabinet.
func _gallery(art:Vector3,base:Vector3,sign_:float,d:float,index:int):
	var inward:=-X*sign_
	var width:=minf(.76,d*.5-1.9)
	if width>.21:
		for side in [-1.,1.]:
			var band:Vector3=art+Z*side*(1.75+width*.5)+Y*1.976
			surface(INK,band,Vector3(.096,2.09,width),false,23)
			var n:=maxi(1,int(width/.082))
			for j in n:
				var rib:=band+Z*width*((j+.5)/n-.5)+inward*.077
				surface(Color("a37c59"),rib,Vector3(.068,2.09,.056),false,23)
			surface(BRONZE,band+inward*.065+Z*side*(width*.5),Vector3(.084,2.11,.017),false,32)
	surface(BRONZE,art+Y*2.973+inward*.133,Vector3(.212,.032,3.57),false,32)
	surface(INK,art+Y*2.938+inward*.227,Vector3(.027,.052,3.56),false,23)
	var top:=base+Y*.853
	var along:=Z*(1. if index%2 else -1.)
	var porcelain:Color=[Color("6b8d82"),Color("c78156"),Color("304b57")][index%3]
	for j in 2:
		var p:=top+along*(1.34-j*.334)
		var scale:=1. if j==0 else .7
		# A high-shouldered bottle and a round bud vase have different
		# silhouettes. Roll the glazed lip back into a recessed throat.
		var profile:=[Vector2(.079,0.),Vector2(.079,.013),Vector2(.095,.016),
			Vector2(.127,.054),Vector2(.148,.131),Vector2(.15,.204),
			Vector2(.123,.268),Vector2(.066,.316),Vector2(.051,.35),
			Vector2(.05,.407),Vector2(.058,.419),Vector2(.055,.426),
			Vector2(.042,.426),Vector2(.039,.416),Vector2(.038,.349)]
		if j==1:
			profile=[Vector2(.092,0.),Vector2(.093,.017),Vector2(.133,.041),
				Vector2(.171,.106),Vector2(.178,.163),Vector2(.156,.231),
				Vector2(.107,.287),Vector2(.054,.326),Vector2(.045,.371),
				Vector2(.058,.419),Vector2(.055,.426),Vector2(.042,.426),
				Vector2(.035,.407),Vector2(.034,.349)]
		for i in profile.size():profile[i]*=scale
		shell.paint(porcelain if j==0 else IVORY,.28,.014,0.,17)
		shell.turned(p,profile,20)
		shell.paint(Color("885f39"),.38,.66,0.,32)
		shell.ring(p+Y*.419*scale,Y,.056*scale,.0029*scale,20,4)
		shell.paint(INK,.7,0.,0.,13)
		shell.rod(p+Y*.349*scale,p+Y*.354*scale,.039*scale,-1.,12)
	for j in 4:
		var turn:=Basis(Y,.12*sin(index*2.+j*4.))
		var volume:=top-along*1.176+Y*(.028+j*.056)
		var spine:=turn*inward
		shell.paint([porcelain,INK,BRONZE,TRIM][j],.61,0.,0.,13)
		for edge in [-1.,1.]:
			shell.box(volume+Y*edge*.024,Vector3(.277,.007,.396),turn)
		shell.box(volume+spine*.132,Vector3(.014,.046,.396),turn)
		shell.paint(PLASTER,.82,0.,0.,13)
		shell.box(volume,Vector3(.253,.041,.382),turn)
		shell.paint(BRONZE,.4,.59,0.,32)
		for edge in [-1.,1.]:
			shell.box(volume+spine*.14+turn.z*edge*.148,Vector3(.004,.034,.007),turn)
	var foot:=top-along*.64
	surface(INK,foot+Y*.039,Vector3(.19,.078,.217),false,23)
	shell.paint(BRONZE,.33,.74,0.,32)
	for i in 3:
		shell.ring(foot+Y*.229,Vector3(1.,.31*i,.73*(i-1)).normalized(),.161-i*.016,.009,20,4)

func _front(s:int):
	var span:=wide-7.6
	var mid:=s*(wide+7.6)*.5
	if span<1.:
		# Deep window reveals beside the original stair and shop window.
		for z in [-2.88,-9.77]:
			surface(PANEL,Vector3(mid,1.8,z),Vector3(span,3.6,5.76 if z> -5. else 3.26),true,4)
		return
	var n:=floori(span/7.1)
	if n>0:
		var w:=span/n
		for j in n:
			_room(s*(7.6+(j+.5)*w),5.72,w,5.72,true)
			if j:_wall(Vector3(s*(7.6+j*w),0,-2.86),Vector3(.15,0,5.72))
	# A window seat, luggage rack and a lit display run beside the bridge.
	var count:=maxi(1,roundi(span/5.6))
	for j in count:
		var x:=s*(7.6+span*(j+.5)/count)
		var at:=Vector3(x,0,-9.85)
		var w:=minf(3.5,span/count-.65)
		surface(Color("926142"),at+Y*.204,Vector3(w,.408,.84),true,23)
		collider(at+Y*.69-Z*.36,Vector3(w,.52,.126))
		surface(PANEL,at+Y*.69-Z*.396,Vector3(w,.52,.049),false,32)
		surface(BRONZE,at+Y*.121+Z*.421,Vector3(w,.024,.012),false,32)
		var pads:=ceili(w/.97)
		for i in pads:
			var base:=at+X*((float(i)+.5)/pads-.5)*w
			Furniture.pad(shell,base+Y*.453,Vector3(w/pads-.009,.108,.81),Basis.IDENTITY,Color("526b76"),.047)
			Furniture.pad(shell,base+Y*.713-Z*.331,Vector3(w/pads-.009,.112,.452),Basis(X,1.505),Color("475359"),.065)
		block(IVORY,at+Y*3.44,Vector3(w,.083,.28),false,1.19)
	if n==0:
		var at:=Vector3(mid,0,-1.12)
		var w:=span-.65
		surface(PANEL,at+Y*.38,Vector3(w,.76,.71),true,23)
		surface(IVORY,at+Y*.81,Vector3(w+.05,.1,.75),false,27)
		loose.append([Cargo.GUIDE,at+Y*.86])
		plant(at+Y*.86-X*w*.31,.8)
		for j in 5:
			var v:=at+Y*2.39+X*(j-2)*.198
			post(v,v+Y*1.18,.012)
			f.paint(GOLD,.31,.18,.57)
			f.rod(v,v+Y*.38,.07,-1.,10)

func _alcoves():
	var z:=-depth+.77
	for j in [-1.,1.]:
		var p:=Vector3(j*(wide-2.68),0,z)
		var w:=3.67
		surface(Color("9d805c"),p+Y*.394,Vector3(w,.79,.81),true,23)
		surface(PLASTER,p+Y*.848,Vector3(w+.11,.11,.89),false,27)
		for i in 6:
			var v:=p+X*(i-2.5)*.598
			surface(TRIM,v+Y*.43+Z*.41,Vector3(.55,.626,.039),false,32)
			Furniture.pull(shell,v+Vector3(.131 if i%2==0 else -.131,.61,.4295),.175,BRONZE)
		plant(p+Y*.903+X*1.28,.98)
		loose.append([Cargo.JAR,p+Y*.903])
		loose.append([Cargo.TEA,p+Y*.903-X*.56])
		block(IVORY,p+Y*3.41,Vector3(w,.11,.37),false,.91)
	if depth>=16.:
		var p:=Vector3(.58,0,z)
		surface(PANEL,p+Y*.21,Vector3(3.41,.42,.82),true,23)
		surface(TRIM,p+Y*.76-Z*.438,Vector3(3.42,.74,.054),false,32)
		collider(p+Y*.76-Z*.4,Vector3(3.42,.74,.13))
		for i in 4:
			var seat:=p+X*(i-1.5)*.85
			Furniture.pad(shell,seat+Y*.48,Vector3(.837,.15,.84),Basis.IDENTITY,Color("6f8e88"),.081)
			Furniture.pad(shell,seat+Y*.827-Z*.36,Vector3(.837,.123,.587),Basis(X,1.462),Color("3a5953"),.074)
		loose.append([Cargo.BOOK,p+Y*.555])
	if depth>=18.:_runner(12.8)

func _runner(z:float):
	lanes.append(z)
	var c:=-Z*z
	surface(PLASTER,c+Y*3.574,Vector3(wide*2.-.5,.046,2.63),false,28)
	surface(Color("51636a"),c+Y*.005,Vector3(wide*2.-.49,.009,1.97),false,24)
	for s in [-1.,1.]:
		surface(BRONZE,c+Y*.01+Z*s*.938,Vector3(wide*2.-.5,.008,.027),false,32)
		block(IVORY,c+Y*3.496+Z*s*.89,Vector3(wide*2.-.5,.081,.08),false,.98)
	for j in range(-int(wide)+1,int(wide),3):
		surface(TRIM,c+X*j+Y*3.55,Vector3(.16,.1,2.62),false,32)

func _suites():
	var rows:=maxi(1,roundi((depth-11.4)/11.9))
	var pitch:=(depth-11.4)/rows
	for row in rows:
		var front:=14.2+row*pitch
		var room_depth:=pitch-2.8
		var centre:=front+room_depth*.5
		spine_end=front-1.4
		_runner(spine_end)
		var gap:=1.7 if row<rows-1 else 0.
		var count:=maxi(1,roundi((wide-gap)/9.6))
		var unit:=(wide-gap)/count
		if row<rows-1:
			block(IVORY,Vector3(0,3.52,-centre),Vector3(.26,.11,room_depth),false,1.15)
			for sign_ in [-1.,1.]:
				# Oak wainscot, floor numbers and a recessed amber track
				# break up the long sight line into individual cross passages.
				var side:=Vector3(sign_*1.604,0,-centre)
				surface(Color("ac7951"),side+Y*.689,Vector3(.046,1.27,room_depth-.09),false,23)
				block(GOLD,side+Y*1.352,Vector3(.071,.033,room_depth-.06),false,.74)
				for j in 3:
					var p:=side+Z*(j-1)*(room_depth*.41)
					surface(PANEL,p+Y*1.8,Vector3(.088,3.6,.256),false,32)
					block(IVORY,p+Y*2.43,Vector3(.097,1.34,.055),false,1.1)
				for z in [front+.15,front+room_depth-.15]:
					surface(PANEL,Vector3(0,3.24,-z),Vector3(3.4,.42,.21),false,32)
				_wall(Vector3(sign_*((wide+gap)*.5),0,-front-room_depth),Vector3(wide-gap,0,.16))
				surface(BRONZE,Vector3(sign_*1.37,.01,-centre),Vector3(.048,.014,room_depth),false,32)
		for sign_ in [-1.,1.]:
			for j in count:
				var edge:float=sign_*(gap+unit*j)
				if edge!=0. or sign_>0.:
					_wall(Vector3(edge,0,-centre),Vector3(.16,0,room_depth),sign_ if j==0 and gap>0. else 0.)
				_room(edge+sign_*unit*.5,front,unit,room_depth)
