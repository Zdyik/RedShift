extends "res://worlds/jing/architecture.gd"
## One open shop on the wharf. The existing continuous quay collision plane
## runs right under this floor. Use the same tile/wood and paper shader as
## the houses next door, but build the street level wall by wall.
const Forge = preload("res://scripts/relay_forge.gd")
const Goods = preload("street_wares.gd")
const Lighting = preload("res://scripts/task_lighting.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const OAK := Color("875633")
const EBONY := Color("4d3528")
const BRASS := Color("ad8752")
var hall := Node3D.new()
var joinery := Forge.new()
var wares := Forge.new()
var body := StaticBody3D.new()

func install(quay: Node3D,p: Vector3) -> void:
	hall.name = "RiverTea"
	quay.add_child(hall)
	hall.position = p
	hall.add_child(body)
	_photo = true
	_material = quay._source.architecture._material
	var shell := MeshInstance3D.new()
	shell.mesh = mesh("shop",1,0)
	shell.visibility_range_end = 1350.
	hall.add_child(shell)
	Casements.submit(shell,shell.mesh,[Transform3D.IDENTITY])
	preload("paper_lights.gd").submit(shell,shell.mesh,[Transform3D.IDENTITY])
	_room()
	var finish: ShaderMaterial = quay._craft._finish
	joinery.place(hall,"Cabinetry",finish,84.,true)
	wares.place(hall,"TeaService",finish,34.,true)
	# The station light limiter assigns shadows to the nearest fixtures.
	# Keep the emitter just clear of the lantern's shadow-casting tassel.
	for x: float in [-2.66,2.66]:
		quay._counter_lights.append(Lighting.mount(hall,null,Vector3(x,2.425,-.36),
				Vector3(x,.83,-.72),Color.WHITE,2.,5.6,70.,.22,Color.BLACK,2.65))
	var fill := OmniLight3D.new()
	fill.name = "PaperBounce"
	fill.position = Vector3(.22,2.83,-1.87)
	fill.light_color = Color("ffe1ba")
	fill.light_energy = 2.1
	fill.light_specular = .18
	fill.omni_range = 6.6
	fill.distance_fade_enabled = true
	fill.distance_fade_begin = 15.
	fill.distance_fade_length = 8.
	hall.add_child(fill)
	var boards = quay._source.inscriptions
	boards.fit(hall,Transform3D(Basis.IDENTITY,Vector3(.42,3.32,4.208)),
			Vector2(2.992,.738),preload("inscription.gd").LARGE,3,54.)
	boards.fit(hall,Transform3D(Basis.IDENTITY,Vector3(-2.86,2.98,-3.601)),
			Vector2(1.784,.583),preload("inscription.gd").LARGE,4,32.)
	var steam := MeshInstance3D.new()
	steam.mesh = quay._steam
	steam.position = Vector3(-2.546,1.35,-.436)
	steam.visibility_range_end = 12.
	steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hall.add_child(steam)

func _solid(p: Vector3,size: Vector3,b := Basis.IDENTITY) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var collision := CollisionShape3D.new()
	collision.shape = box
	collision.transform = Transform3D(b,p)
	body.add_child(collision)

func _house(_shop: bool) -> void:
	# West and east overlooks have actual apertures in the lower storey.
	for s: float in [-1.,1.]:
		_rot = Basis(Y,s*PI*.5)
		_window(0.,5.39,2.84)
		for i: float in [-1.,1.]:
			_box(PLASTER,i*2.72,1.96,5.39,2.57,3.92,.19)
			_column(i*1.54,5.39,0.,3.96,.14)
		_solid(Vector3(s*5.39,1.98,0),Vector3(.23,3.96,8.))
	_rot = Basis.IDENTITY
	_window(.24,-3.91,3.08)
	_solid(Vector3(0,1.98,-3.91),Vector3(10.78,3.96,.21))
	for s: float in [-1.,1.]:
		var rear := s*3.47+.12
		_box(PLASTER,rear,1.96,-3.91,3.91-.24*s,3.92,.19)
		var width := 3.77-s*.42
		var x := .42+s*(1.62+width*.5)
		_window(x,3.91,width)
		_solid(Vector3(x,1.98,3.91),Vector3(width,3.96,.27))
		for xx: float in [5.39*s,.42+1.62*s]:
			_column(xx,3.95,0.,3.96,.15)
			_bracket(xx,3.97,3.97,.86)
		_column(s*5.39,-3.91,0.,3.96,.16)
		_fold(s)
		_box(CARVED,2.66*s,3.795,-.28,.124,.142,.65)
		_box(TIMBER,.42+1.82*s,3.59,4.13,.088,.123,.62)
		_lantern(2.66*s,3.82,-.36,1.05)
		_lantern(.42+1.82*s,3.62,4.31,.76)
	_box(TIMBER,.42,3.37,3.91,3.36,1.06,.30)
	_box(GILT,.42,3.32,4.09,3.07,.81,.132)
	_box(PAINT,.42,3.32,4.16,3.,.748,.087)
	_box(TIMBER,.42,.034,3.91,3.29,.068,.28)
	_solid(Vector3(.42,3.37,3.91),Vector3(3.38,1.06,.34))
	for j in 5:
		var z := -3.74+j*1.87
		_box(TIMBER,0,3.78,z,11.1,.31,.22)
		_box(CARVED,0,3.61,z,10.9,.053,.26)
	for j in 19:
		_box(SOFFIT,(j-9)*.57,3.934,0,.563,.111,8.)
	_box(TIMBER,0,4.,0,11.17,.1,8.13)
	_floor(4.05,10.74,7.69,3.4,5,false)
	_roof(4.1,13.32,10.31,1.04,.49)
	_roof(7.45,12.03,11.08,2.85,.41,false,true)
	Detail.gable_ends(self,11.,8.,7.45)
	_solid(Vector3(0,5.62,0),Vector3(11.,4.,8.1))

func _window(x: float,z: float,w: float) -> void:
	_box(PLASTER,x,.52,z,w,1.04,.18)
	_box(RUBBLE,x,.19,z,w,.38,.22)
	_box(TIMBER,x,1.03,z,w,.12,.39)
	_box(PLASTER,x,3.45,z,w,.89,.18)
	for y in [1.16,2.53,2.94,3.07]:
		_box(TIMBER,x,y,z,w,.08,.14)
	for j in 13:
		var px := x+w*(j/12.-.5)
		_box(TIMBER,px,2.04,z,.062 if j%3==0 else .028,1.97,.082)
		if j==12: continue
		for y in [1.32,2.72]:
			_box(TIMBER,px+w*.04167,y,z,w*.08333,.032,.063)

func _wood(p: Vector3,sz: Vector3,b := Basis.IDENTITY,c := OAK,rounding := .0) -> void:
	joinery.paint(c,.68,.0,.0,1)
	if rounding>0.: joinery.bevel(p,sz,b,rounding)
	else: joinery.box(p,sz,b)

func _fold(s: float) -> void:
	var hinge := Vector3(.42+1.58*s,0.,3.91)
	for i in 2:
		var b := Basis(Y,s*(-1.11 if i==0 else 1.34))
		var centre := hinge-b.x*.375*s
		_solid(centre+Y*1.41,Vector3(.75,2.82,.086),b)
		for dx in [-.343,.343]:
			_wood(centre+Y*1.42+b.x*dx,Vector3(.062,2.8,.09),b,EBONY,.006)
		for y in [.135,1.136,2.71]:
			_wood(centre+Y*y,Vector3(.64,.15,.088),b,EBONY)
		_wood(centre+Y*.64,Vector3(.65,.89,.044),b)
		for j in 3:
			var part := centre+Y*.64+b.x*((j-1)*.181)
			_wood(part,Vector3(.179,.75,.07),b,OAK.darkened(.06+.05*cos(j*7.1+i)),.005)
		for dy in [-.404,.404]:
			_wood(centre+Y*(.64+dy),Vector3(.584,.033,.078),b,EBONY,.005)
		for j in 5:
			_wood(centre+b.x*(j-2.)*.111+Y*1.92,Vector3(.025,1.47,.041),b)
		for j in 6:
			_wood(centre+Y*(1.31+j*.244),Vector3(.65,.026,.048),b)
		for y in [.37,1.24,2.51]:
			joinery.paint(BRASS,.48,.59)
			joinery.rod(hinge+Y*y,hinge+Y*(y+.19),.04,.04,9)
		hinge -= b.x*.75*s

# A split along the grain has been arrested with a butterfly key. It sits
# flush with the face, inside the end of one board, clear of the corner pegs.
func _repair(p: Vector3,b: Basis) -> void:
	var tip := p
	joinery.paint(Color("301e16"),.82)
	for delta: Vector3 in [Vector3(.087,0,.005),Vector3(.038,0,-.003),Vector3(.11,0,.008),
			Vector3(.058,0,-.001)]:
		var step := b*delta
		joinery.rod(tip,tip+step,.0018,.00125,4,false)
		tip += step
	var centre := p+b*Vector3(.159,.0017,.004)
	joinery.paint(Color("744427"),.53)
	var base := joinery._pos.size()
	for j in 3:
		for side in [-1.,1.]:
			var cut := Vector3(side*(.016 if j==1 else .033),0,(j-1)*.052)
			joinery._v(centre+b*cut,Y,Vector2(cut.x,cut.z),Vector2.ONE)
		if j>0: Goods._join(joinery,base+(j-1)*2,1)

func _tabletop(p: Vector3,w: float,d: float) -> void:
	var frame := Basis.IDENTITY if w>d else Basis(Y,-PI*.5)
	var length := maxf(w,d)
	var breadth := minf(w,d)
	var end := .084 if breadth<.6 else .117
	var n := 2 if breadth<.6 else 5
	var previous := -.5*breadth
	for i in n:
		var edge := (-.5+(i+1.)/n)*breadth
		if i<n-1: edge += .016*sin(4.3*i+length)
		var tint := OAK.lerp(EBONY,.19+.18*cos(i*2.31+p.z))
		var strip := Vector3(length-2.*end-.003,.09,edge-previous-.003)
		var origin := p+frame.z*(edge+previous)*.5
		joinery.paint(tint,.64,0.,0.,1)
		joinery.soft_box(origin-Y*.045,strip,.004+.002*sin(1.7*i),frame)
		if i==n-1 and breadth>.6:
			_repair(origin-frame.x*(strip.x*.5-.004)+Y*.00044,frame)
		previous = edge
	# Pegged breadboard ends with a little cross-grain shrinkage.
	for s: float in [-1.,1.]:
		var cap := p+frame.x*s*(length-end)*.5
		joinery.paint(OAK.darkened(.12),.59,0.,0.,1)
		joinery.soft_box(cap-Y*.045,Vector3(end,.09,breadth-.003*s),.008+.002*s,frame)
		for j in 3:
			var pin := cap+frame.z*((j-1)*breadth*.34)
			joinery.paint(EBONY,.65)
			joinery.rod(pin-Y*.01,pin+Y*.00067,.0115,.011,8)

func _table(p: Vector3,w: float,h: float,d: float) -> void:
	_solid(p+Y*h*.5,Vector3(w,h,d))
	_tabletop(p+Y*h,w,d)
	_wood(p+Y*(h-.147),Vector3(w-.17,.145,d-.16),Basis.IDENTITY,EBONY,.012)
	for s in [-1.,1.]:
		_wood(p+X*s*(w*.5-.117)+Y*.2,Vector3(.073,.067,d-.14),Basis.IDENTITY,EBONY)
		for t in [-1.,1.]:
			var foot := p+Vector3(s*(w*.5-.117),0.,t*(d*.5-.105))
			_wood(foot+Y*(h-.09)*.5,Vector3(.114,h-.09,.114),Basis.IDENTITY,EBONY,.012)
			# Exposed stretcher tenon and locking pin on either side of the joint.
			_wood(foot+Z*t*.055+Y*.2,Vector3(.067,.058,.014),Basis.IDENTITY,OAK,.003)
			var pin := foot+Y*(h-.16)
			joinery.paint(OAK,.61)
			joinery.rod(pin+Z*t*.051,pin+Z*t*.058,.012,.011,8)

func _cabinet(x: float,tea: bool) -> void:
	var p := Vector3(x,0.,-3.47)
	_solid(p+Y*1.3,Vector3(3.22,2.6,.684))
	_wood(p+Y*.43,Vector3(3.16,.82,.64),Basis.IDENTITY,EBONY)
	for i in 5:
		_wood(p+Vector3((i-2)*.79,1.66,0.),Vector3(.066,1.94,.623),Basis.IDENTITY,EBONY,.005)
	for y in [.785,1.37,1.953,2.54]:
		_wood(p+Y*y,Vector3(3.29,.071,.672),Basis.IDENTITY,OAK,.008)
	for i in 4:
		var c := p+X*(i-1.5)*.79
		for y: float in [.241,.592]:
			var pull := sin(3.17*x+i*4.72+13.*y)
			var drawer := c+Z*(.35+.012*pull)+Y*y
			var tint := OAK.lerp(EBONY,.18+.14*pull)
			_wood(drawer,Vector3(.751,.315,.086),Basis.IDENTITY,tint,.011+.003*pull)
			var pivot := drawer+Vector3(.005*pull,.045,.043)
			wares.paint(Color("694d2e"),.53,.52)
			wares.rod(pivot-Z*.002,pivot+Z*.005,.061,.058,12)
			wares.paint(BRASS,.34,.62)
			wares.rod(pivot,pivot+Z*.032,.021,.015,10)
			wares.ring(pivot+Z*.03-Y*.045,Z,.049,.009,12,5)
		for j in 3:
			var q := c+Y*(.821+.583*j)
			var k := i*3+j
			if (tea and j<2) or (not tea and k%4==0):
				for s in [-1.,1.]:
					# Each shelf holds eight different slips. Offset the next row.
					var slip := posmod(i*2+int(s>0.)+j*3,8)
					_caddy(q+X*.157*s+Z*.054*cos(k+s),k+s,slip)
			elif k%3==1:
				Goods.teapot(wares,q,.56+i*2.,Goods.TEAL)
			else:
				Goods.vase(wares,q,.431+.06*sin(k*3.67),Goods.PORCELAIN if k%2 else Goods.TEAL,k%3)

func _caddy(p: Vector3,k: float,slip: int) -> void:
	var h := .306+.055*sin(k*4.59)
	wares.paint(Color("8d522c") if k>2 else Color("4e3628"),.44,0.,0.,28)
	wares.turned(p,[Vector2(.101,0),Vector2(.112,.025),Vector2(.114,h-.02),
		Vector2(.108,h),Vector2(.084,h+.015),Vector2(.0,h+.016)],32)
	wares.paint(BRASS,.56,.47)
	wares.turned(p+Y*h,[Vector2(.089,.011),Vector2(.094,.022),Vector2(.089,.027),
		Vector2(.089,.048),Vector2(.082,.055),Vector2(.03,.056),Vector2(.024,.069),Vector2(0,.07)],16)
	wares.paint(Goods.ROPE,.7,0.,0.,19)
	wares.ring(p+Y*(h-.013),Y,.113,.005,16,4)
	# Conform the paper to the taper of the canister. The last few
	# millimetres lift gently at one corner where the rice paste dried.
	var rotation := .26*sin(3.81*k+p.x)
	var lean := .059*cos(4.12*k+p.z)
	wares.paint(Color.WHITE,.79,0.,0.,30)
	for j in 6:
		for i in 11:
			var u := i*.1
			var v := j*.2
			var a := rotation+(u-.5)*1.164+lean*(v-.5)
			var n := Vector3(sin(a),0.,cos(a))
			var y := h*.51+(.5-v)*.177+.011*lean*(u-.5)
			var radius := .1131+.002*(y-.025)/(h-.045)+.0031*pow(u*v,6.)
			var idx := wares._pos.size()
			wares._v(p+n*radius+Y*y,n,Vector2(u,v),Vector2(slip,0.))
			if i and j:
				wares._idx.append_array(PackedInt32Array([idx-12,idx-11,idx,idx-12,idx,idx-1]))

func _room() -> void:
	# Walkable floorboards lie just above the existing deck.
	for i in 28:
		_wood(Vector3((i-13.5)*.38,-.018,0.),Vector3(.377,.077,7.82),Basis.IDENTITY,OAK.lerp(EBONY,.38+.31*cos(13.43*i)),.004)
	_cabinet(-2.86,true)
	_cabinet(3.52,false)
	_wood(Vector3(-2.86,2.98,-3.7),Vector3(1.84,.64,.19),Basis.IDENTITY,EBONY,.016)
	var p := Vector3(-2.68,0.,-.36)
	_table(p,2.48,.851,1.17)
	Goods.cup_mark(wares,p+Vector3(.484,.852,.229),.037,-.3)
	Goods.cup_mark(wares,p+Vector3(-.575,.852,-.223),.073,2.48)
	for side in [-1.,1.]:
		_table(p+Z*side*1.03,1.92,.476,.42)
	Goods.tea(wares,p+Y*.852)
	Goods.cakes(wares,p+Y*.852+X*.828)
	Goods.vase(wares,p+Y*.852-X*.875,.44,Goods.TEAL,1)
	var counter := Vector3(2.66,0.,-.36)
	_table(counter,1.09,.96,3.17)
	Goods.tea(wares,counter+Y*.961-Z*.81)
	Goods.steamer(wares,counter+Y*.961+Z*.16,2)
	_caddy(counter+Y*.961+Z*1.19,4.,4)
	_caddy(counter+Y*.961+Z*.87+X*.192,2.,2)
	_wood(counter+Y*.453,Vector3(.92,.79,2.95),Basis.IDENTITY,EBONY)
	for s: float in [-1.,1.]:
		for i in 4:
			var panel := counter+X*(s*.463)+Y*.45+Z*((i-1.5)*.706)
			_wood(panel,Vector3(.049,.618,.689),Basis.IDENTITY,OAK.darkened(.25+.085*cos(i*4.2)),.013)
			for j in [-1.,1.]:
				_wood(panel+Y*.261*j+X*.02*s,Vector3(.025,.029,.634),Basis.IDENTITY,EBONY,.005)
