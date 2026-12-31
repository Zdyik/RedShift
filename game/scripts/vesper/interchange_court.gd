extends RefCounted
## The pair of open courts beside a stack. All dimensions are relative
## to the centre paving stone. Neither route needs a separate interior.
const Plan=preload("res://scripts/vesper/plan.gd")
const Trunk=preload("res://scripts/vesper/motor_trunk.gd")
const Y:=Vector3.UP
const X:=Vector3.RIGHT
const Z:=Vector3.BACK
const BASE:=Plan.CENTRE+Y*.12
const DARK:=Color("182637")
const STEEL:=Color("586975")
const PEARL:=Color("acbcbc")
const OXIDE:=Color("a35637")
const LAMP:=Color("ffca87")
const COOL:=Color("b9e4eb")
const SIDES:=[-1.,1.]
const SHOPS:=[8,25,9,23,31,19,28,20]
var _glass:=ShaderMaterial.new()
var _clad:ShaderMaterial
var _sign:ShaderMaterial

func _init():
	_glass.shader=preload("res://shaders/vesper/interchange_hall.gdshader")
	_glass.set_shader_parameter("halls",preload("res://assets/vesper/facades/halls.png"))
	_glass.set_shader_parameter("shops",preload("res://assets/vesper/facades/ribbons.png"))
	_glass.set_shader_parameter("film",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))

func build(b,cell:Vector2i,district:int,lod:int,court,clad:ShaderMaterial):
	_clad=clad
	_sign=court._type
	var style:=Plan.flyover(cell)
	var terminal:=style==15
	var seed:=posmod(hash(cell),8)
	# A shop row on either side of every principal walk. All side walls
	# stop at least 9 m before a diagonal and 13 m before an axial walk.
	for side in 4:
		var yaw:=PI*.5*side
		var frame:=Basis(Y,yaw)
		var full:bool=side%2==int(terminal)
		for s:float in SIDES:
			var at:=BASE+frame*Vector3(53.,0.,s*20.)
			var id:=side*2+int(s>0.)
			var floors:=1 if not full else (2 if terminal or s<0. else 3)
			_arcade(b,at,yaw,frame,s,floors,seed+id,terminal,lod)
		if full:_bridge(b,BASE+frame*X*53.,yaw,frame,terminal,lod)
	if terminal:_vault(b,lod)
	elif lod<2:_market(b,seed,lod)
	if lod>0:return
	# Keep the old concourse's bench and garden assets. Sample the actual
	# connector stations before placing their roots on the outside apron.
	var route:Trunk=Trunk.path(style)
	var piers:=[]
	for u:float in [.23,.41,.59,.77]:
		var p:=route.sample(u*route.length)
		piers.append(Vector2(p.x,p.z))
	court.plots.clear()
	for side in 4:
		court._yaw=PI*.5*side
		court._axes=Basis(Y,court._yaw)
		for s:float in SIDES:
			var center:Vector3=court._place(s*39.,0.,68.)
			var clear:=true
			for pier:Vector2 in piers:
				if pier.distance_to(Vector2(center.x,center.z))<12.:clear=false
			if not clear:continue
			court._reeds(b,s*39.,68.,Plan.INK[district])
			court._bench(b,s*39.,64.8)
	court.seats.build(b,Plan.INK[district])
	court.gardens.build(b,cell,district,lod,court.plots)

func _market(b,seed:int,lod:int):
	# Covered counters flank the through path. The colonnade carries a
	# glazed arcade over each aisle, leaving an open centre and corners.
	for side:float in SIDES:
		var centre:=BASE+X*side*25.4
		for s:float in SIDES:
			var post:=centre+Z*s*11.14
			b.box(post+Y*.483,Vector3(8.172,.966,3.154),OXIDE,_clad)
			b.box(post+Y*1.815,Vector3(7.915,1.781,2.818),DARK,_clad)
			b.box(post+Y*3.07,Vector3(8.49,.831,3.347),STEEL,_clad)
			b.box(post+Y*3.54,Vector3(9.934,.181,4.874),OXIDE,_clad)
			if lod==0:b.solid(post+Y*1.682,Vector3(8.198,3.364,3.246))
			var j:=seed+int(side>0.)*3+int(s>0.)*2
			for face:float in SIDES:
				var yaw:=PI if face<0. else 0.
				_pane(b,post+Y*1.828+Z*face*1.449,Vector3(7.691,1.663,.081),yaw,LAMP,(j*3+int(face>0.))%32)
				var advert:int=SHOPS[(j+int(face>0.))%8]
				b.box(post+Y*3.001+Z*face*1.717,Vector3(4.106,1.076,.141),Color(LAMP,(advert+.5)/128.),_sign,yaw)
				b.box(post+Y*.98+Z*face*1.706,Vector3(8.24,.105,.623),PEARL)
				b.box(post+Y*3.394+Z*face*2.308,Vector3(9.398,.094,.079),LAMP,b.glow)
				for i:float in SIDES:
					b.box(post+Y*1.808+Z*face*1.543+X*i*3.991,Vector3(.217,1.871,.208),STEEL)
			for i:float in SIDES:
				var foot:=post+X*i*4.455
				b.box(foot+Y*2.726,Vector3(.279,5.452,.309),STEEL,_clad)
				if lod==0:b.solid(foot+Y*2.726,Vector3(.279,5.452,.309))
				b.beam(foot+Y*4.192,foot+Y*5.867-Z*s*3.622,.216,.26,PEARL)
		for i in 6:
			var p:=centre+Y*5.849+Z*(i-2.5)*4.207
			_pane(b,p,Vector3(9.607,.264,4.114),0.,LAMP,48+i%2)
			b.box(p-Z*2.087,Vector3(9.831,.469,.198),STEEL,_clad)
			b.box(p-Z*2.087-Y*.273,Vector3(8.93,.071,.084),LAMP,b.glow)
		for i:float in SIDES:
			b.box(centre+X*i*4.455+Y*5.546,Vector3(.417,.69,25.54),STEEL,_clad)
			b.box(centre+X*i*4.761+Y*5.771,Vector3(.251,.383,25.48),OXIDE,_clad)

func _pane(b,p:Vector3,size:Vector3,yaw:float,tint:Color,page:int):
	b.box(p,size,Color(tint,(page+.5)/64.),_glass,yaw)

func _arcade(b,p:Vector3,yaw:float,r:Basis,s:float,levels:int,id:int,terminal:bool,lod:int):
	var tint:=COOL if terminal else LAMP
	var trim:=PEARL if terminal else OXIDE
	var roof:=levels*4.72
	var offset:=r.z*s
	var width:=30.2 if levels>1 else 24.2
	var count:=5 if levels>1 else 4
	# Ground-level granite skirting, opaque service spine and timber returns.
	b.box(p+Y*.37,Vector3(width,.74,12.22),STEEL,_clad,yaw)
	if lod==0:
		var size:=Vector3(width,roof,12.22)
		b.solid(p+Y*roof*.5,(r*size).abs())
	for level in levels:
		var base:=p+Y*(level*4.72)+offset*(.61*level)
		var beam:=12.-1.22*level
		b.box(base+Y*2.44,Vector3(width,4.54,beam),DARK,_clad,yaw)
		b.box(base+Y*4.568,Vector3(width+.42,.383,beam+.731),trim,_clad,yaw)
		for front:float in SIDES:
			var face:=base+r.z*(beam*.5+.042)*front
			var facing:=yaw if front>0. else yaw+PI
			for i in count:
				var glass:=face+r.x*((i-(count-1)*.5)*6.)
				var page:=posmod(id*7+i+level*5+int(front>0.)*9,32)
				_pane(b,glass+Y*2.12,Vector3(5.85,3.12,.073),facing,tint,page)
				if lod==0:
					b.box(glass+Y*2.07+r.x*2.99,Vector3(.124,4.12,.311),STEEL,null,yaw)
					if level==0 and (i+id)%2==0:
						var ad:int=SHOPS[(id+i+int(front>0.)*3)%8]
						b.box(glass+Y*3.946+r.z*front*.103,Vector3(5.56,1.13,.21),
							Color(tint,(ad+.5)/128.),_sign,facing)
			b.box(face+Y*4.237,Vector3(width+.316,.177,.781),DARK,_clad,yaw)
			if lod<2:
				b.box(face+Y*4.122+r.z*front*.365,Vector3(width-.461,.067,.067),tint,b.glow,yaw)
		for x:float in SIDES:
			var end:=base+r.x*x*(width*.5+.046)
			_pane(b,end+Y*2.33,Vector3(beam-.55,3.518,.081),yaw+x*PI*.5,tint,32+posmod(id+level,8))
			if lod!=0:continue
			for z:float in SIDES:
				b.box(end+r.z*z*(beam*.5-.131)+Y*2.274,Vector3(.368,4.55,.387),trim,_clad,yaw)
			for j in 4:
				b.box(end+Y*2.342+r.z*((j-1.5)*beam*.195),Vector3(.185,3.67,.093),STEEL,null,yaw)
	var top:=p+Y*roof+offset*(.61*(levels-1))
	b.box(top,Vector3(width+.606,.316,12.85-1.22*(levels-1)),STEEL,_clad,yaw)
	# Clerestory rooflights and ventilator banks read from the upper decks.
	for i in count:
		var hatch:=top+r.x*((i-(count-1)*.5)*6.)
		_pane(b,hatch+Y*.231,Vector3(5.54,.244,6.35),yaw,tint,48+(i+id)%2)
		if lod>0:continue
		for z:float in SIDES:
			b.box(hatch+r.z*z*3.297+Y*.311,Vector3(6.,.346,.21),DARK,null,yaw)
		b.box(hatch+r.x*2.868+Y*.321,Vector3(.211,.391,6.754),PEARL,null,yaw)
		if i%2==1:
			var duct:=hatch+offset*4.07+Y*.53
			b.box(duct,Vector3(4.801,.76,1.19),STEEL,_clad,yaw)
			for j in 8:b.box(duct+Y*.392+r.x*(j-3.5)*.547,Vector3(.378,.087,.931),DARK,null,yaw)
	if lod==2:return
	# Independent canopy and downpipes on the covered shop side.
	var walk:=p-offset*7.633
	b.box(walk+Y*3.19,Vector3(width+.332,.213,3.52),trim,_clad,yaw)
	b.box(walk+Y*3.052-offset*1.663,Vector3(width,.074,.129),LAMP,b.glow,yaw)
	for j in count+1:
		var foot:=walk+r.x*((j-count*.5)*5.854)-offset*1.296
		b.box(foot+Y*1.56,Vector3(.211,3.12,.25),STEEL,null,yaw)
		if lod==0:
			b.solid(foot+Y*1.56,Vector3(.257,3.12,.257))
			b.box(foot+Y*.295,Vector3(.329,.59,.352),DARK,null,yaw)
			b.beam(foot+Y*2.311,foot+Y*3.083+offset*1.427,.144,.151,PEARL)

func _bridge(b,p:Vector3,yaw:float,r:Basis,terminal:bool,lod:int):
	var tint:=COOL if terminal else LAMP
	var deck:=p+Y*5.113
	b.box(deck,Vector3(7.28,.629,30.71),STEEL,_clad,yaw)
	b.box(deck+Y*3.715,Vector3(7.93,.361,30.606),DARK,_clad,yaw)
	b.box(deck+Y*1.962,Vector3(6.66,3.41,30.636),DARK,_clad,yaw)
	for s:float in SIDES:
		var face:=deck+r.x*s*3.377
		for j in 5:
			var bay:=face+r.z*(j-2)*6.01
			_pane(b,bay+Y*1.922,Vector3(5.964,3.054,.071),yaw+s*PI*.5,tint,32+(j+int(terminal))%6)
			if lod==2:continue
			var a:=bay+r.x*s*.198+Y*.376
			b.beam(a-r.z*3.,a+Y*3.181,.209,.127,PEARL)
			b.beam(a+r.z*3.,a+Y*3.181,.209,.127,PEARL)
		b.box(face+r.x*s*.24-Y*.097,Vector3(.089,.099,29.61),tint,b.glow,yaw)

func _vault(b,lod:int):
	# A folded railway roof across the ticket hall. A split ridge admits
	# daylight. Posts land outside both paved axes and diagonal shortcuts.
	for side:float in SIDES:
		for k in 8:
			var center:=BASE+X*(k-3.5)*7.27
			var p:=center+Vector3(.0,11.28,.96*side)
			for j in 3:
				var q:=p+Vector3(.0,-.528-j*.65,side*4.18)
				b.beam(p,q,7.162,.247,PEARL,_clad)
				if lod!=2:
					b.beam(p+X*3.599-Y*.124,q+X*3.599-Y*.124,.183,.611,STEEL,_clad)
					b.beam(p+X*3.594-Y*.462,q+X*3.594-Y*.462,.108,.067,LAMP,b.glow)
				p=q
		for i in 4:
			var foot:=BASE+Vector3((i-1.5)*14.544,.0,9.89*side)
			if i==1 or i==2:continue
			b.box(foot+Y*2.39,Vector3(.735,4.78,.782),STEEL,_clad)
			for dx:float in SIDES:
				b.beam(foot+Y*4.06,foot+Vector3(dx*6.963,7.896,side*.135),.438,.531,STEEL,_clad)
				b.beam(foot+Y*4.25,foot+Vector3(dx*3.377,10.4,-side*5.996),.353,.334,PEARL)
			if lod==0:
				b.box(foot+Y*.479,Vector3(1.153,.958,1.088),DARK)
				b.solid(foot+Y*2.39,Vector3(1.022,4.78,1.022))
		b.box(BASE+Vector3(0.,7.751,side*10.24),Vector3(57.943,.596,.712),STEEL,_clad)
		b.box(BASE+Vector3(0.,11.281,side*.935),Vector3(58.237,.357,.517),DARK,_clad)
		b.box(BASE+Vector3(.0,11.154,.655*side),Vector3(57.921,.139,.096),COOL,b.glow)
