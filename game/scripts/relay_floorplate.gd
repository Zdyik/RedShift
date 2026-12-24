extends "res://scripts/relay_block_kit.gd"
## A reusable perimeter around the fixed-size service core. All lengths are
## metres, the front is at z=0. No scale is applied to actors or collisions.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
const PLASTER:=Color("c9c0b0")
const BRONZE:=Color("b69364")
const PANEL:=Color("525c62")
var rooms:=[]
var details:=[]
var roof_mesh:Mesh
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

func assemble(size:Vector2,exits:int):
	wide=size.x*.5
	depth=size.y
	_deck(true)
	for side in [-1.,1.]:
		var p:=Vector3(side*(wide-.14),H+.31,-depth*.5)
		surface(PANEL,p,Vector3(.24,.62,depth),true,4)
		surface(SILVER,p+Y*.327,Vector3(.28,.04,depth),false,32)
		surface(PANEL,Vector3(side*(wide+7.6)*.5,H+.31,-.18),Vector3(wide-7.6,.62,.29),true,4)
	surface(PANEL,Vector3(0,H+.31,-depth+.14),Vector3(2.*wide,.62,.23),true,4)
	roof_mesh=shell.mesh()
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
	var count:=maxi(1,roundi(w/2.07))
	for j in count+1:
		var c:=p+axis*w*(float(j)/count-.5)
		surface(TRIM,c+Y*1.69,axis*.071+Y*3.21+n*.204,false,32)
		if j%4==0:surface(PANEL,c+Y*1.9,axis*.18+Y*3.8+n*.32,false,4)

func _wall(p:Vector3,span:Vector3):
	if maxf(span.x,span.z)>.25:_screen(p+Y*1.8,(X if span.x>span.z else Z)*(maxf(span.x,span.z)*.5-.055),Y*1.755)
	surface(PLASTER,p+Y*1.8,span+Y*3.6,true,25)
	var across:=X if span.z>span.x else Z
	var timber:=Color("956d52") if span.z>span.x else Color("755140")
	surface(timber,p+Y*.457,span+Y*.91+across*.048,false,21)
	surface(SILVER,p+Y*.112,span+Y*.012+across*.053,false,32)
	surface(BRONZE,p+Y*.927,span+Y*.031+across*.059,false,32)
	surface(TRIM,p+Y*3.49,span+Y*.105+across*.047,false,32)

func _door(p:Vector3,w:float):
	for sign_ in [-1,1]:
		_wall(p+X*sign_*(w+2.32)*.25,Vector3((w-2.32)*.5,0,.16))
		surface(Color("a38969"),p+Y*1.8+X*sign_*1.18,Vector3(.135,3.6,.222),false,23)
	surface(TRIM,p+Y*3.19,Vector3(2.32,.82,.18),true,32)
	surface(BRONZE,p+Y*2.853,Vector3(2.263,.023,.223),false,32)
	block(Color("ffde9c"),p+Y*2.79,Vector3(2.12,.034,.215),false,1.05)
	surface(BRONZE,p+Y*.009,Vector3(2.28,.017,.32),false,32)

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
	# Printed landscape on a recessed mat. One quad replaces rows of solid
	# studs and rings on all sides of each partition, including hidden rooms.
	var pos:=art+Y*1.97-X*side_sign*.071
	shell.paint(Color(.78,.78,.78),.5,0.,0.,18+rooms.size()%3)
	shell.panel(pos,Vector2(2.96,1.36),Basis(Y,-side_sign*PI*.5),0)
	for offset in [-1.,1.]:
		surface(BRONZE,pos+Y*offset*.691,Vector3(.014,.012,2.988),false,32)
	var base:=art-X*side_sign*.246
	surface(oak,base+Y*.42,Vector3(.49,.74,3.42),true,23)
	shell.paint(PLASTER,.33,.06,0.,30)
	shell.bevel(base+Y*.816,Vector3(.53,.074,3.49),Basis.IDENTITY,.011)
	surface(INK,base+Y*.048,Vector3(.412,.083,3.25),false,32)
	for j in 6:
		var door:=base+Z*(j-2.5)*.562-X*side_sign*.254
		surface(PANEL,door+Y*.43,Vector3(.029,.604,.546),false,23)
		surface(BRONZE,door+Y*.653-X*side_sign*.02,Vector3(.04,.03,.269),false,32)
	block(IVORY,art+Y*2.937-X*side_sign*.12,Vector3(.18,.048,3.34),false,.97)
	# A ceiling tray and two recessed linear lights frame each room.
	for side in [-1.,1.]:
		var margin:Vector3=centre+Z*side*(d*.5-.235)
		surface(Color("876248"),margin+Y*3.468,Vector3(w-.22,.192,.253),false,23)
		surface(BRONZE,margin+Y*3.391-Z*side*.129,Vector3(w-.26,.023,.027),false,32)
	_register(centre+Y*3.542+Z*orient*minf(d*.5-.682,2.89))
	details.append(shell.mesh())
	shell=structural
	surface(Color("c4c1b7"),centre+Y*3.572,Vector3(w-.26,.05,d-.26),false,28)
	for side in [-1.,1.]:
		var lamp:Vector3=centre+X*side*(w*.5-.57)
		surface(TRIM,lamp+Y*3.51,Vector3(.19,.096,d-.84),false,32)
		surface(Color("896748"),lamp+Y*3.476+X*side*.248,Vector3(.304,.173,d-.79),false,23)
		block(IVORY,lamp+Y*3.45,Vector3(.094,.028,d-1.),false,1.1)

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
		surface(Color("526b76"),at+Y*.453,Vector3(w,.108,.81),false,24)
		surface(PANEL,at+Y*.69-Z*.36,Vector3(w,.52,.126),true,24)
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
			block(BRONZE,v+Vector3(.14,.61,.45),Vector3(.19,.024,.04))
		plant(p+Y*.903+X*1.28,.98)
		loose.append([Cargo.JAR,p+Y*.903])
		loose.append([Cargo.TEA,p+Y*.903-X*.56])
		block(IVORY,p+Y*3.41,Vector3(w,.11,.37),false,.91)
	if depth>=16.:
		var p:=Vector3(.58,0,z)
		surface(PANEL,p+Y*.21,Vector3(3.41,.42,.82),true,23)
		for i in 4:surface(Color("6f8e88"),p+Y*.48+X*(i-1.5)*.85,Vector3(.837,.15,.84),false,24)
		surface(TRIM,p+Y*.76-Z*.4,Vector3(3.42,.74,.13),true,24)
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
					_wall(Vector3(edge,0,-centre),Vector3(.16,0,room_depth))
				_room(edge+sign_*unit*.5,front,unit,room_depth)
