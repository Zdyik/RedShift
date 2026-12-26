extends RefCounted
## One reusable storey. Front at z=0, street to +z. Slabs stop at the
## stairwell and at the glazed car shaft. Dimensions in metres.
const Forge = preload("res://scripts/relay_forge.gd")
const Cargo=preload("res://scripts/cargo_list.gd")
var loose:=[]
var fittings:=[]
const SEATS:=["res://assets/furniture/ArmChair_01/ArmChair_01_1k.gltf","res://assets/furniture/Sofa_01/Sofa_01_1k.gltf"]

# One imported mesh per design. Map the actual foot plane and envelope
# onto this floor's furniture plan, keeping the collider in the same frame.
func seating(kind_id:int,foot:Vector3,size:Vector3,orientation:=Basis.IDENTITY):
	var path:String=SEATS[kind_id]
	if not Mats.cache.has(path):
		var scene:Node3D=load(path).instantiate()
		var part:MeshInstance3D=scene if scene is MeshInstance3D else scene.find_children("*","MeshInstance3D",true,false)[0]
		Mats.cache[path]=part.mesh
		scene.free()
	var model:Mesh=Mats.cache[path]
	var box:=model.get_aabb()
	var bottom:=Vector3(box.get_center().x,box.position.y,box.get_center().z)
	var frame:=orientation*Basis.from_scale(size/box.size)
	fittings.append([model,Transform3D(frame,foot-frame*bottom)])
	collider(foot+orientation.y*size.y*.48,size*Vector3(.975,.96,.966),orientation)

func install(parent:Node3D):
	for item in fittings:
		var m:=MeshInstance3D.new()
		m.mesh=item[0]
		m.transform=item[1]
		m.lod_bias=.54
		parent.add_child(m)
const Works = preload("res://scripts/relay_works.gd")
const H := 3.8
const ENTRY := -1.1
const WINDOW := 1.32
const CAR := 1.5
const RAIL := -6.52
const SHAFT := -8.16
const INK := Color(.115,.14,.17)
const TRIM := Color(.23,.27,.30)
const SILVER := Color(.57,.62,.64)
const IVORY := Color(.76,.74,.67)
const OAK := Color(.51,.305,.17)
const GOLD := Color(.93,.61,.29)
const ICE := Color(.56,.84,.95)
const APARTMENTS := ["Night loft","Tea room","Botanic lab","Star studio","Radio workshop","Reading room","Reef room","Pottery loft","Light atelier","Drone garage"]
const SHOPS := ["Orbit noodles","Rinse cycle","Gyro repair","Seed exchange","Day clinic","Pixel club","Used books","Velvet tailor","Prism optics","Coral nursery","Ceramic works","Photon lab","Drone depot"]
const PALETTE := [Color(.75,.33,.17),Color(.20,.52,.6),Color(.26,.54,.43),Color(.44,.37,.62),Color(.26,.49,.64),Color(.72,.47,.2)]
var f := Forge.new()
var shell:=Forge.new()
var finish_mesh:Mesh
var panes := Forge.new()
var shapes := []
var mesh:Mesh
var glass:Mesh
var material:Material
var accent:Color
var wide:float
var depth:float
var title:String
var desk:Vector3
var kind:int
var compact:bool
var home:bool
var layout:=-1
var district:=3

func block(c:Color, p:Vector3, s:Vector3, solid:=false, emit:=0.) -> void:
	f.paint(c,.47,.22,emit)
	f.box(p,s)
	if solid: collider(p,s)

# Wall sections retain their solid travel boundary. Only the operable
# window and the door have moving bodies, in the pocket behind the facade.
func surface(c:Color,p:Vector3,s:Vector3,solid:=false,finish:=31):
	shell.paint(c,.24,.46,0.,finish)
	if finish==30 and solid and is_equal_approx(p.y,-.1):
		# Keep physics at zero and separate the stone from the street mesh.
		shell.box(p+Vector3.UP*.00175,s+Vector3.UP*.0035)
	else:shell.box(p,s)
	if solid:collider(p,s)

# Flush fittings share the finish mesh and can never own a travel collider.
# Positions refer to the exposed face, metres, with the room on +Z.
func _switch(p:Vector3,turn:=Basis.IDENTITY):
	shell.paint(INK,.31,.6,0.,32)
	shell.bevel(p+turn.z*.009,Vector3(.174,.171,.023),turn,.005)
	for s in [-1.,1.]:
		shell.paint(SILVER,.35,.54,0.,32)
		shell.bevel(p+turn*Vector3(.036*s,0,.024),Vector3(.068,.128,.016),turn*Basis(Vector3.RIGHT,.059),.003)
		shell.paint(IVORY,.5,0.,.81,1)
		shell.box(p+turn*Vector3(.036*s,.039,.037),Vector3(.032,.006,.003),turn)

func _register(p:Vector3,turn:=Basis.IDENTITY):
	# Double return, dark plenum and louvres. Visible from either approach.
	shell.paint(SILVER,.37,.4,0.,32)
	shell.bevel(p,Vector3(1.14,.033,.241),turn,.006)
	shell.paint(Color("161b1e"),.47,.23,0.,32)
	shell.box(p-Vector3.UP*.017,Vector3(1.091,.012,.201),turn)
	shell.paint(TRIM,.38,.51,0.,32)
	for j in 6:
		shell.box(p+turn*Vector3(0,-.034,(j-2.5)*.031),Vector3(1.08,.027,.012),turn*Basis(Vector3.RIGHT,.34 if j<3 else -.34))
	for side in [-1.,1.]:
		shell.box(p+turn*Vector3(side*.31,-.036,0),Vector3(.012,.027,.207),turn)

func _lining(c:Vector3,span:Vector3,paint:Color):
	surface(paint,c+Vector3.UP*1.8,span+Vector3.UP*3.6,true,25)
	var across:=Vector3(.032,0,0) if span.x<span.z else Vector3(0,0,.032)
	surface(TRIM,c+Vector3.UP*.082,span+Vector3.UP*.164+across,false,32)
	surface(SILVER,c+Vector3.UP*.163,span+Vector3.UP*.012+across*1.18,false,32)
	surface(INK,c+Vector3.UP*3.52,span+Vector3.UP*.083+across*1.29,false,32)

func curtain(a:float,b:float):
	collider(Vector3((a+b)*.5,1.565,0),Vector3(b-a,3.13,.2))
	var count:=maxi(1,roundi((b-a)/1.87))
	var module:=(b-a)/count
	for j in count:
		panes.box(Vector3(a+module*(j+.5),1.565,.087),Vector3(module,3.13,.024))
	for j in count+1:
		var x:=a+j*module
		surface(INK,Vector3(x,1.565,.011),Vector3(.095,3.13,.231),false,32)
		surface(SILVER,Vector3(x,1.565,.156),Vector3(.047,3.13,.075),false,32)
	for y in [.046,3.091]:
		surface(TRIM,Vector3((a+b)*.5,y,0),Vector3(b-a,.088,.29),false,32)

func collider(p:Vector3,s:Vector3,basis:=Basis.IDENTITY) -> void:
	var b:=BoxShape3D.new()
	b.size=s
	shapes.append([b,Transform3D(basis,p)])

func pane(p:Vector3,s:Vector3) -> void:
	panes.box(p,s)
	collider(p,s)

func post(a:Vector3,b:Vector3,r:float,c:=SILVER) -> void:
	f.paint(c,.32,.55)
	f.rod(a,b,r,-1.,8)

func plant(p:Vector3,h:float) -> void:
	preload("res://scripts/relay_botany.gd").pot(f,p,h,maxi(0,district-3))

func make(residential:bool,theme:int,ground:bool,top:bool,size:Vector2,exits:=0,deck:=3,variant:=0,storefront:=false):
	district=deck
	home=residential
	kind=theme
	wide=size.x*.5
	depth=size.y
	compact=storefront or depth<11.3
	title=APARTMENTS[theme] if home else SHOPS[theme]
	accent=PALETTE[(theme+2*int(home))%6]
	desk=Vector3(-wide+1.55,1.,-3.65)
	var base:=Color(.32,.31,.28) if home else TRIM
	var lining:=Color(.59,.54,.46) if home else Color(.41,.48,.53)
	if deck>3:
		base=[Color("48666a"),Color("613e33"),Color("37415c")][deck-4]
		lining=[Color("b3cacc"),Color("bf8966"),Color("929fbe")][deck-4]
		accent=accent.lerp([Color("107e80"),Color("d59652"),Color("8877bf")][deck-4],.65)
	accent=accent.lerp(Color("747778"),.37)
	base=base.lerp(Color("b5b4ac") if home else Color("81949e"),.71)
	lining=lining.lerp(Color("d6d4cc"),.66)
	# Slab split around both vertical circulation routes.
	if compact:
		surface(base,Vector3(0,-.1,-depth*.5),Vector3(2*wide,.2,depth),true,30)
	else:
		surface(base,Vector3(-1.2,-.1,-4.08),Vector3(12.8,.2,8.16),true,30)
		surface(base,Vector3(6.4,-.1,-.71),Vector3(2.4,.2,1.42),true,30)
		surface(base,Vector3(6.4,-.1,-6.99),Vector3(2.4,.2,2.34),true,30)
		if ground: surface(base,Vector3(6.4,-.1,-3.62),Vector3(2.4,.2,4.4),true,30)
		surface(base,Vector3(-3.8,-.1,-9.78),Vector3(7.6,.2,3.24),true,30)
		surface(base,Vector3(5.3,-.1,-9.78),Vector3(4.6,.2,3.24),true,30)
	if top:
		block(TRIM,Vector3(0,H-.1,-depth*.5),Vector3(2*wide,.2,depth),true)
		block(SILVER,Vector3(0,H-.16,.14),Vector3(2*wide+.36,.24,.55))
		for x in [-2.7,2.7]:
			block(INK,Vector3(x,H+.19,-depth*.68),Vector3(2.95,.38,1.8),true)
			for i in 14: block(SILVER,Vector3(x-1.3+.2*i,H+.4,-depth*.68),Vector3(.11,.04,1.72))
	# Front frame. Window and door leaves have independent moving bodies.
	surface(SILVER,Vector3(0,3.37,0),Vector3(2*wide,.48,.22),true,32)
	surface(INK,Vector3(0,3.64,.04),Vector3(2*wide,.24,.28),false,32)
	surface(IVORY,Vector3(0,3.18,.125),Vector3(2*wide,.044,.035),false,32)
	var left:=1.64 if not compact else .57
	var right:=2.18 if not compact else .69
	surface(lining,Vector3(-wide+left*.5,1.565,0),Vector3(left,3.13,.2),true)
	curtain(-wide+left,-2.15)
	block(INK,Vector3(.085,1.565,0),Vector3(.27,3.13,.22),true)
	curtain(2.42,wide-right)
	surface(lining,Vector3(wide-right*.5,1.565,0),Vector3(right,3.13,.2),true)
	if not ground:curtain(-2.15,-.05)
	block(SILVER,Vector3(WINDOW,.16,0),Vector3(2.2,.32,.27),true)
	for x in [.22,2.42]:
		block(INK,Vector3(x,1.72,0),Vector3(.12,2.86,.31))
	block(INK,Vector3(WINDOW,3.1,0),Vector3(2.35,.12,.35))
	block(ICE,Vector3(WINDOW,3.,-.18),Vector3(2.12,.033,.035),false,.82)
	for side in [-1.,1.]:
		var x:float=(wide-.09)*side
		_lining(Vector3(x,0,-.81),Vector3(.18,0,1.62),lining)
		if exits & (1 if side<0. else 2):
			_lining(Vector3(x,0,-5.22),Vector3(.18,0,1.08),lining)
			_lining(Vector3(x,0,-9.77),Vector3(.18,0,3.26),lining)
			block(INK,Vector3(x,3.23,-6.95),Vector3(.22,.74,2.38),true)
			for z in [-5.74,-8.16]:
				block(GOLD,Vector3(x,1.41,z),Vector3(.23,2.82,.06),false,.71)
		else:
			_lining(Vector3(x,0,-(depth+4.68)*.5),Vector3(.18,0,depth-4.68),lining)
		# Fixed side lights run to the skirting, flush with the corner return.
		collider(Vector3(x,1.8,-3.15),Vector3(.18,3.6,3.06))
		panes.box(Vector3(x,1.78,-3.15),Vector3(.052,3.31,3.06))
		for y in [.068,3.514]:surface(SILVER,Vector3(x,y,-3.15),Vector3(.21,.17,3.06),false,32)
		for z in [-1.64,-3.15,-4.66]:surface(SILVER,Vector3(x,1.8,z),Vector3(.21,3.6,.052),false,32)
		block(INK,Vector3(x,1.81,.12),Vector3(.24,3.62,.32))
		block(accent,Vector3(x,2.2,.286),Vector3(.11,2.45,.021),false,.37)
	if compact:
		_lining(Vector3(0,0,-depth+.1),Vector3(2*wide,0,.2),lining)
	else:
		_core(ground,top,lining)
	var door_z:=0. if ground else -5.66
	for x in [-2.165,-.035]:
		block(INK,Vector3(x,1.5,door_z),Vector3(.12,3.,.34))
		block(GOLD,Vector3(x,2.15,door_z+.177),Vector3(.04,.64,.01),false,.72)
	block(INK,Vector3(ENTRY,2.99,door_z),Vector3(2.14,.34,.27),true)
	if not compact:
		for dx in [-.29,.29]:
			post(Vector3(RAIL+dx,0,.32),Vector3(RAIL+dx,H,.32),.048)
		for j in 12:
			post(Vector3(RAIL-.3,.16+j*H/12.,.31),Vector3(RAIL+.3,.16+j*H/12.,.31),.036,GOLD if j%4==0 else TRIM)
	if ground: _entry(deck)
	if not compact:
		_switch(Vector3(-2.39,1.23,-5.76),Basis(Vector3.UP,PI))
		_register(Vector3(-3.84,3.566,-6.29))
	if home:preload("res://scripts/relay_apartments.gd").new().build(self,deck,variant)
	else:_shop_decor()
	_finish(ground,top)
	if deck>3:_district(deck,top)
	mesh=f.mesh()
	finish_mesh=shell.mesh()
	shell=null
	glass=panes.mesh()
	var lamp:=Color(1.,.78,.53) if home else Color(.84,.9,1.)
	if deck>3:lamp=[Color(.77,1.,.98),Color(1.,.74,.49),Color(.74,.82,1.)][deck-4]
	material=Works.lit([[Vector3(-1,3.37,-3),7.8,lamp,2.27],[desk+Vector3.UP*1.6,4.43,GOLD,1.65],
		[Vector3(WINDOW,2.,-.12),5.4,ICE,1.3],[Vector3(1.,3.1,-7.),7.,ICE,1.82],[Vector3(6.,3.3,-2.5),5.8,ICE,2.12],
		[Vector3(ENTRY,2.7,.36),5.44,lamp,1.44],[Vector3(5.78,2.1,-5.01),5.4,ICE,1.59]],{"lamp_soft":.052})
	f=null
	panes=null
	return self

func _core(ground:bool,top:bool,lining:Color) -> void:
	_lining(Vector3(3.22,0,-2.87),Vector3(.18,0,5.74),lining)
	_lining(Vector3(-4.875,0,-5.66),Vector3(5.45,0,.18),lining)
	_lining(Vector3(1.63,0,-5.66),Vector3(3.36,0,.18),lining)
	if ground: block(INK,Vector3(ENTRY,3.19,-5.66),Vector3(2.1,.82,.18),true)
	for x in [-.095,3.095]:
		block(TRIM,Vector3(x,1.8,-9.77),Vector3(.19,3.6,3.22),true)
	# Passage centred on x=-4 links the public lift hall to the rear suite.
	block(TRIM,Vector3(-4.,3.25,-11.3),Vector3(2.8,.7,.2),true)
	block(GOLD,Vector3(-4.,2.92,-11.18),Vector3(2.8,.04,.05),false,.71)
	for r:Vector2 in [Vector2(-6.5,2.2),Vector2(-1.3,2.6),Vector2(5.3,4.6)]:
		_lining(Vector3(r.x,0,-11.3),Vector3(r.y,0,.2),lining)
	# The glazed lift overlooks the rear gallery.
	pane(Vector3(CAR,1.88,-11.35),Vector3(3.,3.76,.08))
	block(INK,Vector3(CAR,3.2,SHAFT),Vector3(3.,.8,.24),true)
	for x in [.2,2.8]:
		block(INK,Vector3(x,1.4,SHAFT),Vector3(.4,2.8,.22),true)
		block(GOLD,Vector3(x,1.64,SHAFT+.12),Vector3(.07,1.32,.03),false,.72)
	block(SILVER,Vector3(1.35,3.52,-6.92),Vector3(9.,.14,.47))
	block(ICE,Vector3(1.35,3.44,-6.92),Vector3(8.88,.04,.38),false,1.14)
	# Open stair flight with separate return aisle. A continuous inclined
	# collider avoids alternating tread-edge contacts at sprint speed.
	if not top:
		var rise:=H/18.
		var run:=4.4/18.
		for i in 18:
			var y:=rise*(i+1)
			var z:=-1.42-(i+.5)*run
			# timber on a bent plate, a metal nose, the riser set back in its shadow
			block(OAK if home else TRIM,Vector3(6.4,y-.020,z+.008),Vector3(2.10,.040,run+.030))
			block(SILVER,Vector3(6.4,y-.022,z+run*.5+.022),Vector3(2.10,.046,.006))
			block(INK,Vector3(6.4,y-.135,z+run*.5-.022),Vector3(2.10,.190,.010))
			if i%3==0: block(GOLD,Vector3(6.4,y-.052,z+run*.5-.012),Vector3(1.9,.008,.006),false,.6)
		# stringers that carry the treads, cut to the slope
		for sx in [5.335,7.465]:
			var turn_:=Basis(Vector3.RIGHT,atan2(H,4.4))
			f.paint(Color("3a4148"),.45,.35)
			f.box(Vector3(sx,H*.5-.06,-3.62),Vector3(.030,.36,Vector2(H,4.4).length()+.10),turn_)
		collider(Vector3(6.4,H*.5-.048,-3.62),Vector3(2.4,.21,Vector2(H,4.4).length()),Basis(Vector3.RIGHT,atan2(H,4.4)))
		for x in [5.3,7.29]:
			post(Vector3(x,.88,-1.42),Vector3(x,H+.88,-5.82),.055)
			for i in 7:
				var a:=Vector3(x,H*i/6.,-1.42-4.4*i/6.)
				post(a,a+Vector3.UP*.88,.03)
	else: block(TRIM,Vector3(6.4,.52,-1.44),Vector3(2.39,1.04,.12),true)
	# Central stringer separates the two directions of travel.
	block(INK,Vector3(5.21,1.8,-3.62),Vector3(.14,3.6,4.4),true)
	block(ICE,Vector3(5.13,.21,-3.62),Vector3(.03,.046,4.25),false,.56)
	surface(INK,Vector3(4.23,1.62,-.115),Vector3(1.44,1.07,.08),false,32)
	plant(Vector3(-6.83,0,-9.3),2.02)
	for j in 4:
		var x:float=[-6.93,-6.06,-1.95,-1.08][j]
		block(TRIM,Vector3(x,1.09,-10.76),Vector3(.84,2.18,.8),true)
		for i in 3:
			block(SILVER,Vector3(x,.42+i*.67,-10.34),Vector3(.74,.61,.03))
			block(INK,Vector3(x+.19,.46+i*.67,-10.31),Vector3(.18,.045,.03))

func _entry(deck:int) -> void:
	surface(INK,Vector3(-3.5,1.97,.147),Vector3(2.55,.81,.09),false,32)
	for y in [1.56,2.38]:surface(SILVER,Vector3(-3.5,y,.15),Vector3(2.55,.025,.084),false,32)
	if home:
		surface(Color("575758"),Vector3(ENTRY,.14,.42),Vector3(1.8,.18,.84),true)
		block(OAK,Vector3(-4.7,.46,.7),Vector3(1.9,.14,.54),true)
		for x in [-5.45,-3.95]: block(INK,Vector3(x,.21,.7),Vector3(.15,.42,.44),true)
		plant(Vector3(2.4,0,.55),1.56)
		collider(Vector3(2.4,.36,.55),Vector3(.56,.72,.56))
	elif compact:
		for j in 5: block(TRIM,Vector3(wide-1.21,1.05+j*.29,.148),Vector3(1.7,.23,.12))
		block(accent,Vector3(wide-1.23,2.72,.165),Vector3(1.82,.18,.14),false,.78)

func _shop_decor() -> void:
	var right:=wide-.24 if compact else 3.08
	var timber:=OAK if home else TRIM
	var back:=-depth+.23 if compact else -5.54
	var trim:=GOLD if home else ICE
	var back_edge:=-depth+.22 if compact else -5.53
	var x0:=-wide+.22
	surface(Color("c2c6c4"),Vector3((x0+right)*.5,3.571,(back_edge-.22)*.5),Vector3(right-x0,.048,-back_edge-.22),false,28)
	_register(Vector3(-1.12,3.541,-.71))
	# Framed, recessed luminaires, vent baffles, and a patterned floor runner.
	for x in [-2.35,.26]:
		block(INK,Vector3(x,3.51,-3.12),Vector3(.49,.18,3.24))
		block(IVORY if home else ICE,Vector3(x,3.412,-3.12),Vector3(.33,.03,3.08),false,1.22)
	for j in 6: surface(Color('946e52'),Vector3(right-1.93+j*.32,3.52,-3.08),Vector3(.11,.14,4.4),false,23)
	surface(Color('444a50'),Vector3(-1.08,.007,-2.76),Vector3(2.75,.012,4.27))
	for x in [-2.38,.22]:
		block(trim,Vector3(x,.016,-2.76),Vector3(.03,.008,4.1))
	for j in 6:
		block(timber,Vector3(right-.15-j*.31,1.54,back),Vector3(.23,3.08,.09))
	# Instrument counter and product wall. Keep the line from window to hall free.
	surface(Color("6f523d"),desk-Vector3.UP*.56,Vector3(2.38,.89,1.06),true,21)
	shell.paint(IVORY,.4,.04,0.,30)
	shell.bevel(desk-Vector3.UP*.06,Vector3(2.56,.12,1.22),Basis.IDENTITY,.012)
	collider(desk-Vector3.UP*.06,Vector3(2.56,.12,1.22))
	for j in 8:
		block(accent,desk+Vector3(j*.29-1.,-.52,.547),Vector3(.19,.62,.035))
	block(trim,desk+Vector3(0,-.19,.552),Vector3(2.38,.03,.04),false,.69)
	var rack:=Vector3(-wide+1.54,0,back+.24)
	block(INK,rack+Vector3.UP*1.39,Vector3(2.68,2.78,.42),true)
	for i in 4:
		var row:=rack+Vector3(0,.52+i*.59,.29)
		block(timber,row,Vector3(2.68,.073,.59))
		block(trim,row+Vector3(0,-.052,.28),Vector3(2.53,.026,.02),false,.47)
		var shelf:=_shelf()
		for j in 9:
			var pos:=row+Vector3(-1.12+j*.275,.041,.14)
			loose.append([shelf[(i*2+j/3)%shelf.size()],pos,.12*sin(i*9+j)])
	if compact:
		# Independent street stores have a rear lounge and a second display.
		for j in 3:
			var at:=Vector3(right-1.33,0,back+1.+j*1.7)
			block(timber,at+Vector3.UP*.58,Vector3(1.8,1.16,1.29),true)
			_goods(at+Vector3.UP*1.16)
		block(accent,Vector3(0,.36,back+.9),Vector3(3.,.72,1.3),true)
		block(TRIM,Vector3(0,1.,back+.35),Vector3(3.,1.,.21),true)
	else:
		block(timber,Vector3(2.41,.25,-4.),Vector3(1.01,.5,2.55),true)
		block(accent,Vector3(2.85,.79,-4.),Vector3(.23,.79,2.55),true)
		for i in 3: block(accent.lightened(.12),Vector3(2.31,.54,-4.83+i*.83),Vector3(.79,.18,.79))
		block(INK,Vector3(1.13,.37,-4.),Vector3(.62,.74,1.5),true)
		block(IVORY,Vector3(1.13,.78,-4.),Vector3(.75,.08,1.6))
		loose.append([Cargo.POT,Vector3(1.13,.82,-4.)])
		loose.append([Cargo.TONIC,Vector3(1.16,.82,-3.49)])
	plant(Vector3(-wide+.82,0,-.86),1.68)
	collider(Vector3(-wide+.82,.34,-.86),Vector3(.57,.68,.57))
	_goods(desk)
	loose.append([Cargo.TOOL if kind==2 else Cargo.BOTTLE,desk+Vector3(-1.,0,.41)])
	# Backlit wall art with an orbital motif.
	var art:=Vector3(right-1.21,2.2,back+.12)
	block(INK,art,Vector3(2.14,1.45,.12))
	f.paint(accent,.27,.38,.34)
	f.ball(art+Vector3(0,0,.062),Vector3(.49,.49,.04))
	f.paint(trim,.33,.5,.69)
	f.ring(art+Vector3(0,0,.122),Vector3.FORWARD,.52,.018)
	for i in 3:
		block(trim,art+Vector3(.69,0,.09)+Vector3.UP*(.19-i*.11),Vector3(.23+i*.06,.03,.017),false,.53)

func _shelf()->Array:
	if home:return [
		[Cargo.TIN,Cargo.BOOK,Cargo.GEL,Cargo.TONIC],
		[Cargo.TEA,Cargo.BOTTLE,Cargo.TIN,Cargo.TONIC],
		[Cargo.SEED,Cargo.REEF,Cargo.FRUIT,Cargo.POT],
		[Cargo.LENS,Cargo.LOG,Cargo.BOOK,Cargo.CAMERA],
		[Cargo.TAPE,Cargo.CELL,Cargo.LOG,Cargo.CIRCUIT],
		[Cargo.BOOK,Cargo.MAP,Cargo.TAPE,Cargo.TABLET],
		[Cargo.REEF,Cargo.SEED,Cargo.TONIC,Cargo.TIN],
		[Cargo.JAR,Cargo.QUARTZ,Cargo.TIN,Cargo.BOOK],
		[Cargo.LENS,Cargo.QUARTZ,Cargo.CELL,Cargo.CIRCUIT],
		[Cargo.COIL,Cargo.CELL,Cargo.CIRCUIT,Cargo.LENS]][kind]
	return [
		[Cargo.TIN,Cargo.FRUIT,Cargo.TEA,Cargo.TONIC],
		[Cargo.TIN,Cargo.CELL,Cargo.TONIC],
		[Cargo.CELL,Cargo.CIRCUIT,Cargo.COIL],
		[Cargo.SEED,Cargo.POT,Cargo.REEF],
		[Cargo.GEL,Cargo.TONIC,Cargo.TIN],
		[Cargo.TAPE,Cargo.CIRCUIT,Cargo.CELL],
		[Cargo.MAP,Cargo.BOOK,Cargo.TAPE],
		[Cargo.MAP,Cargo.CIRCUIT,Cargo.TABLET],
		[Cargo.CAMERA,Cargo.LENS,Cargo.QUARTZ],
		[Cargo.REEF,Cargo.SEED,Cargo.FRUIT],
		[Cargo.JAR,Cargo.QUARTZ,Cargo.TEA],
		[Cargo.LENS,Cargo.CELL,Cargo.CIRCUIT],
		[Cargo.COIL,Cargo.CELL,Cargo.CIRCUIT]][kind]

func _goods(p:Vector3) -> void:
	var service:=kind-(6 if home else 9)
	if service>=0:
		preload("res://scripts/relay_workshops.gd").bench(f,p,service)
		return
	var item:int=[9,0,3,8,2,6][kind] if home else kind
	match item:
		0:
			for j in 3:loose.append([Cargo.TEA if home else Cargo.MEAL,p+Vector3(.52*j-.52,0,0)])
		1,5,9:
			block(INK,p+Vector3.UP*.39,Vector3(1.27,.78,.69))
			if item==1:
				f.paint(SILVER)
				f.ring(p+Vector3(0,.4,.38),Vector3.FORWARD,.31,.046)
			else:
				block(accent,p+Vector3(0,.45,.35),Vector3(1.12,.51,.03),false,.81)
				for j in 10:
					block(ICE,p+Vector3(j*.098-.45,.4,.38),Vector3(.05,.065+j%4*.071,.02),false,1.)
			for x in [-.46,.46]: block(GOLD,p+Vector3(x,.14,.37),Vector3(.16,.04,.05),false,.82)
		2,8:
			for x in [-.56,.56]: post(p+Vector3(x,0,0),p+Vector3(x,.55,0),.04)
			for i in 3:
				f.paint(GOLD if i==0 else SILVER,.26,.6,.24)
				f.ring(p+Vector3(0,.52,0),Vector3(.4*i,.5,1),.45-.084*i,.031,22,5)
			f.paint(ICE,.28,.39,.65)
			f.ball(p+Vector3.UP*.52,Vector3.ONE*.18)
		3:
			for x in [-.54,0.,.54]:loose.append([Cargo.POT,p+Vector3.RIGHT*x])
		4:
			block(IVORY,p+Vector3.UP*.34,Vector3(1.21,.68,.49))
			for s in [Vector3(.14,.49,.024),Vector3(.49,.14,.024)]: block(accent,p+Vector3(0,.34,.26),s,false,.8)
		6,7:
			for j in 6:loose.append([Cargo.BOOK if j%2 else Cargo.MAP,p+Vector3(j*.192-.48,0,0)])

func _finish(ground:bool,top:bool) -> void:
	# Slatted rainscreen, window recesses and a continuous brass handhold.
	var tint:=GOLD if home else ICE
	if not compact and not ground:
		for h in [.18,1.66]:
			post(Vector3(RAIL,h,.24),Vector3(.24,h,.24),.048,GOLD if h>1. else TRIM)
			for j in 6:post(Vector3(-5.8+j*1.14,h,.07),Vector3(-5.8+j*1.14,h,.23),.044,INK)
		block(INK,Vector3(-2.03,.06,.21),Vector3(7.68,.11,.44))
	for j in 3:
		surface(SILVER,Vector3(-wide+.24+j*.11,1.59,.117),Vector3(.032,3.15,.083),false,32)
	if not compact:
		surface(INK,Vector3(6.21,1.91,.213),Vector3(1.35,1.43,.186),false,32)
		for y in [1.18,2.64]:surface(SILVER,Vector3(6.21,y,.239),Vector3(1.35,.035,.17),false,32)
		block(tint,Vector3(5.61,1.91,.314),Vector3(.017,1.29,.022),false,.67)
		for x in [-5.98,-4.61,-3.24,-1.87,-.5, .87,2.24]:
			block(INK,Vector3(x,.018,-7.05),Vector3(.011,.02,2.44))
		for z in [-7.62,-6.25]:
			block(tint,Vector3(.39,.026,z),Vector3(9.36,.021,.036),false,.53)
		for x in [3.75,4.66]:
			block(SILVER,Vector3(x,.015,-3.47),Vector3(.036,.021,6.72))
		for j in 6:
			block(accent,Vector3(5.116,1.63,-1.86-j*.71),Vector3(.037,2.55,.644))
		for j in 8:
			block(tint,Vector3(5.294,1.1+j*.32,-1.7-j*.54),Vector3(.028,.079,.52),false,.83)
		block(INK,Vector3(-1.03,3.06,-5.51),Vector3(2.65,.64,.08))
		for z in [-1.19,-4.22]:
			block(INK,Vector3(4.26,3.46,z),Vector3(1.47,.27,.44))
			block(ICE,Vector3(4.26,3.309,z),Vector3(1.35,.03,.35),false,.97)
		block(TRIM,Vector3(5.18,1.2,-10.62),Vector3(3.31,2.4,1.03),true)
		for j in 7:
			block(INK,Vector3(5.21,1.98-j*.22,-10.09),Vector3(2.56,.13,.048))
			block(tint,Vector3(4.13+j*.23,1.98-j*.22,-10.06),Vector3(.29,.039,.029),false,.83)
		# Preserve the view through every opening, even beside the staircase.
		if top:
			for x in [-7.36,7.36]:
				block(TRIM,Vector3(x,H+.16,-6.),Vector3(.17,.32,10.48),true)
				block(tint,Vector3(x,H+.338,-6.),Vector3(.16,.038,10.48),false,.69)
	var finish:=OAK if home else TRIM
	# Reveal around the window, latch marking and warm blinds above.
	block(INK,Vector3(WINDOW,.225,-.19),Vector3(2.41,.15,.29))
	for j in 3:block(finish,Vector3(WINDOW,3.39-j*.114,-.18),Vector3(2.48,.081,.2))
	# Counter lighting, drawers and hardware.
	for x in [-.85,.85]:
		post(desk+Vector3(x,1.57,0),desk+Vector3(x,2.58,0),.024,TRIM)
	block(finish,desk+Vector3.UP*1.56,Vector3(2.38,.16,.47))
	block(tint,desk+Vector3.UP*1.46,Vector3(2.21,.047,.35),false,1.25)
	for j in 5:
		block(INK,desk+Vector3(1.23,-.24-j*.142,0),Vector3(.11,.124,.92))
		block(SILVER,desk+Vector3(1.295,-.24-j*.142,0),Vector3(.029,.043,.32))
	if home:
		if kind in [0,5] and district!=5:
			# A book ledge and two uneven stacks of paperbacks.
			block(OAK,Vector3(-4.59,.79,-.52),Vector3(2.19,.109,.52),true)
			for j in 10:loose.append([Cargo.BOOK if j%3 else Cargo.MAP,Vector3(-5.37+.16*j,.845,-.52)])
		elif kind==3:
			for j in 6:
				var v:=Vector3(-3.8+j*.79,3.05-.11*(j%3),-2.06)
				post(v,v+Vector3.UP*(3.6-v.y),.01,TRIM)
				f.paint(GOLD if j%2 else ICE,.24,.39,.49)
				f.ball(v,Vector3.ONE*(.07+.027*j),9,6)
	else:
		# A checkout tablet faces the aisle. The compact shops also have
		# a long product island with a different display in each bay.
		block(INK,desk+Vector3(.94,.14,.295),Vector3(.398,.28,.13))
		block(ICE,desk+Vector3(.94,.16,.369),Vector3(.329,.193,.024),false,.75)
		for j in 3:
			block(accent,desk+Vector3(.94,.101+j*.061,.39),Vector3(.24,.025,.021))
		if compact:
			for j in 4:
				var pt:=Vector3(-1.23+j*.79,.69,-depth+1.33)
				block(accent.lightened(.15),pt,Vector3(.73,.14,.88))
			for j in 5:
				var x:float=wide-1.26-j*.92
				block(TRIM,Vector3(x,1.83,-depth+.27),Vector3(.72,2.79,.108))
				block(tint,Vector3(x,2.78,-depth+.34),Vector3(.52,.061,.048),false,.74)
			for j in 3:
				var p:=Vector3(-wide+1.8,2.37,-5.26-j*.53)
				block(INK,p,Vector3(2.48,.38,.32))
				block(tint,p-Vector3.UP*.21,Vector3(2.41,.044,.27),false,.92)

func _district(deck:int,top:bool):
	match deck:
		4:
			# Ceramic porthole, capillary tubes and hanging plants.
			for x in [-5.2,-4.,-2.8]:
				post(Vector3(x,3.6,-1.04),Vector3(x,2.54,-1.04),.017)
				plant(Vector3(x,2.28,-1.04),.71)
			for j in 3:
				f.paint(ICE,.26,.52,.35)
				f.ring(Vector3(3.071,1.92,-1.47),Vector3.RIGHT,.48+j*.077,.018,22,5)
		5:
			for j in 6:
				var x:float=-5.8+.75*j
				block(OAK,Vector3(x,3.33,-2.7),Vector3(.21,.28,4.97))
				block(GOLD,Vector3(x,3.181,-2.74),Vector3(.04,.029,2.94),false,.43)
			# Banded clay amphora by the display wall.
			f.paint(accent,.7,.08)
			f.turned(Vector3(-5.53,0,-1.04),[Vector2(.22,0),Vector2(.33,.59),Vector2(.15,.83),Vector2(.18,.91)],12)
		6:
			for j in 9:
				var v:=Vector3(-5.8+j*.58,3.56,-1.02)
				f.paint(ICE,.29,.37,.54)
				f.rod(v,v-Vector3.UP*(.36+.47*sin(j*.77)*sin(j*.77)),.115,.011,6)
	if top:
		for i in 4:
			var pt:=Vector3(-3.9+i*2.6,H,-4.3)
			if deck==4:plant(pt,1.55)
			elif deck==5:block(OAK,pt+Vector3.UP*.18,Vector3(1.76,.36,.71),true)
			else:block(ICE,pt+Vector3.UP*.066,Vector3(2.37,.132,.62),true,.32)
