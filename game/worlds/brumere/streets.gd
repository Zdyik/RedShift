extends RefCounted
## Four corners or pairs of long sheds, with narrow service lanes behind
## the street elevations. All decisions use the lot address, independent of LOD.
const Batch = preload("batch.gd")
const FACADES := [
	[Color("814e3d"),Color("673d34"),Color("725849"),Color("907e69")],
	[Color("623d33"),Color("72453b"),Color("4e3733"),Color("814c36")],
	[Color("978971"),Color("9b886e"),Color("777666"),Color("906d5a")],
	[Color("675e57"),Color("7a756d"),Color("55504f"),Color("736254")],
	[Color("784737"),Color("6b4339"),Color("967f61"),Color("735e51")]]
const ROOF := [Color("2f373c"),Color("382f30"),Color("345750"),Color("272936"),Color("334653")]
const PAINT := [Color("1f3530"),Color("441e1a"),Color("253e3c"),Color("342538"),Color("213137")]
const SHOPS := ["HART & VANE","THE IVORY KEY","GAS & COKE","LARK'S TEAS","FENN & SONS",
	"IRONMONGER","APOTHECARY","BELL & DIAL","THE EMPORIUM","PENDULUM","MOSS & VALE",
	"TELEGRAPH","THE LAMPLIGHT","EASTERN POST","BEYOND DAWN","COPPER FINCH"]
const IRON := Color("282c2e")
const BRASS := Color("a27744")
const STONE := Color("9f9078")
const AMBER := Color("ffb25e")
const CAP := Color("74685d")
const WARM := Color("81462e")
var _fronts := ShaderMaterial.new()
var _face := SystemFont.new()
var _fumes := ShaderMaterial.new()
var _card := QuadMesh.new()
var shops := preload("shopfronts.gd").new()

func _init() -> void:
	_fronts.shader = preload("facade.gdshader")
	_fumes.shader = preload("chimney.gdshader")
	_fronts.set_shader_parameter("grime",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	_face.font_names = PackedStringArray(["Georgia","Times New Roman","Liberation Serif","Serif"])
	_face.font_weight = 700

func build(b: Batch, city: int, cell: Vector2i, lod: int) -> void:
	b.palette["facade"] = _fronts
	b.palette["smoke"] = _fumes
	b.palette.meshes["plume"] = _card
	var key := hash(Vector3i(cell.x,city+361,cell.y))
	var rail := cell.y == 0
	var fringe := cell.length() > 12.
	var quarter := hash(Vector3i(floori(cell.x/4.),city,floori(cell.y/4.)))%5
	var style: int = city if cell.length() < 4. or key%5 < 3 else quarter
	var yard := not rail and cell.length() > 2. and key%11 < (4 if city == 2 else 2)
	var shed := cell.length() > 2. and (key%7 == 0 or (style == 1 and key%3 == 0))
	var lane := 1.5 + float((key>>4)%6)*.46
	var shift := float((key>>8)%9) - 4.
	if lod < 2: _pavement(b,rail,lod)
	for row in 2:
		var south := 1. if row else -1.
		var wide := shed or (row == 0 and (key>>16)%5 == 0)
		var count := 1 if wide else 2
		if row == 1 and yard: count = 0
		for col in count:
			var east := 1. if col else -1.
			var lot := hash(Vector2i(key,row*2+col+1))
			var edge := 30.6-float(lot%5)*.39
			var inner := (12.5+float(lot%3)) if rail else (lane+float((lot>>4)%7))
			var back := 30.7 - float((lot>>7)%6)*.32
			var w := edge - lane - shift*east if not wide else edge*2.
			var depth := back-inner
			var at := Vector3((edge-w*.5)*east,0,south*(back-depth*.5))
			var floors := 3 + (lot>>13)%4 + (2 if cell.length() < 4. else 0)
			if fringe: floors -= 1
			if wide: floors = 3 + (lot>>17)%3
			var accent := -1
			if col == (key>>22)%count and row == (key>>14)%2:
				var variety := (key>>21)%12
				if variety < 4: accent = style
				elif variety < 8: accent = [1,3,4,6][variety-4]
				elif variety == 8 and not fringe: accent = 5
				if rail and absi(cell.x)==1: accent = city
				if not rail and cell in [Vector2i(3,-2),Vector2i(-4,2),Vector2i(1,5)]:
					accent = 5
			_house(b,at,w,depth,east,south,floors*4.,style,city,lot,accent,wide,lod)
	if yard: _court(b,style,lod)
	if lod >= 2: return
	if not yard and not rail and (style == 1 or key%7 == 3): _mains(b,lod)
	if lod == 0:
		shops.kerb(b,key,cell)
		_wagon(b,Vector3(8.+float(key%15),.12,32.62),PAINT[city])
		if (key>>9)%3:
			_wagon(b,Vector3(-11.-float(key%12),.12,-32.62),PAINT[style])
	for x: float in [-32.85,32.85]:
		for z: float in [-32.85,32.85]:
			_lamp(b,Vector3(x,0,z),lod)
		if not rail: _lamp(b,Vector3(x,0,0),lod)
		_lamp(b,Vector3(0,0,x),lod)

func _pavement(b: Batch, rail: bool, lod: int) -> void:
	for lane in (2 if rail else 1):
		var at := Vector3(0,-.04,(-22.+lane*44.) if rail else 0.)
		var length := 24. if rail else 68.
		var size := Vector3(68.,.32,length)
		b.box(at,size,Color("81776b"),"stone")
		b.solid(at,size)
		for s: float in [-1.,1.]:
			b.box(at+Vector3(s*33.8,.065,0),Vector3(.38,.22,length-.8),CAP,"stone")
			b.box(at+Vector3(0,.065,s*(length*.5-.2)),Vector3(67.99,.22,.4),CAP,"stone")
			if lod == 0:
				for x: float in [-32.,32.]:
					var p := at+Vector3(x,0,s*(length*.5-.46))
					b.part("cylinder",p+Vector3.UP*.62,Vector3(.22,.98,.22),IRON,"iron")
					b.part("cylinder",p+Vector3.UP*1.04,Vector3(.25,.09,.25),BRASS,"brass")
					b.part("sphere",p+Vector3.UP*1.14,Vector3(.24,.22,.24),IRON,"iron")
					b.solid(p+Vector3.UP*.62,Vector3(.22,1.,.22))

func _house(b: Batch, at: Vector3, w: float, d: float, east: float, south: float,
		h: float, style: int, city: int, seed: int, accent: int, wide: bool, lod: int) -> void:
	var tint: Color = FACADES[style][(seed>>17)%4]
	var roof: Color = ROOF[city if seed%2 else style]
	var dye: Color = PAINT[city if seed%3 else (seed>>6)%5]
	var ridge := 2.9+float((seed>>11)%7)*.76
	var peak := at+Vector3.UP*h
	var size := Vector3(w,h,d)
	b.box(at+Vector3.UP*h*.5,size,Color(tint,style/16.),"facade")
	b.solid(at+Vector3.UP*h*.5,size)
	b.box(peak+Vector3.UP*(ridge*.5),Vector3(w+.44,ridge,d+.44),
		Color(roof,(10. if wide or seed%7 == 1 else (9. if style == 3 else 8.))/16.),"facade")
	if accent >= 0: _skyline(b,peak,accent,seed,lod)
	if lod > 2: return
	b.box(peak,Vector3(w+.68,.39,d+.68),STONE,"stone")
	b.box(at+Vector3.UP*4.,Vector3(w+.45,.41,d+.45),CAP,"stone")
	for side: float in [-1.,1.]:
		var stack := peak+Vector3(w*.36*side,0,-d*.26*south)
		var ht := ridge+(5.2 if style == 1 else 1.35)+float((seed>>12)%5)*.66
		b.box(stack+Vector3.UP*ht*.5,Vector3(1.52,ht,1.34),tint,"brick")
		b.box(stack+Vector3.UP*ht,Vector3(1.76,.35,1.53),CAP,"stone")
		if lod < 2:
			if seed%4 == 0 and side > 0.: _smoke(b,stack+Vector3.UP*(ht+1.),seed,10.)
			for j: float in [-.44,0.,.44]:
				b.part("cylinder",stack+Vector3(j,ht+.5,0),Vector3(.34,.7,.34),WARM,"brick")
				b.part("cylinder",stack+Vector3(j,ht+.88,0),Vector3(.41,.16,.41),IRON,"iron")
	if lod == 2: return
	b.box(peak-Vector3.UP*.41,Vector3(w+.34,.18,d+.34),CAP,"stone")
	b.box(peak+Vector3.UP*.18,Vector3(w+.8,.11,d+.8),IRON,"iron")
	b.box(at+Vector3.UP*.27,Vector3(w+.26,.46,d+.26),CAP,"stone")
	for side: float in [-1.,1.]:
		var f := Vector3.BACK*south if side > 0. else Vector3.RIGHT*east
		var length := w if side > 0. else d
		var run := d if side > 0. else w
		_front(b,at+f*run*.5,f,length,h,dye,seed+(0 if side > 0. else 7),lod)
		if wide:
			_front(b,at-f*run*.5,-f,length,h,dye,seed+(4 if side > 0. else 9),lod)
	for sx: float in [-1.,1.]:
		for sz: float in [-1.,1.]:
			var post := at+Vector3((w*.5-.11)*sx,0,(d*.5-.11)*sz)
			b.box(post+Vector3.UP*2.05,Vector3(.56,3.88,.56),STONE,"stone")
			if lod == 0:
				var pipe := post+Vector3(.23*sx,0,.23*sz)
				b.rod(pipe+Vector3.UP*.28,pipe+Vector3.UP*h,.103,WARM,"brass")
				for y in range(1,int(h),4):
					b.part("cylinder",pipe+Vector3.UP*y,Vector3(.28,.21,.28),BRASS,"brass")

func _front(b: Batch, p: Vector3, f: Vector3, length: float, h: float,
		paint: Color, seed: int, lod: int) -> void:
	var x := Vector3(f.z,0,-f.x)
	var yaw := atan2(f.x,f.z)
	var n := roundi(length/3.25)
	var bay := length/n
	var entry := floori(n*.5)
	var door := p+x*((entry+.5)*bay-length*.5)
	var canopy := seed%3 == 0
	var oriel := n >= 6 and seed%5 < 2 and h > 9.
	if oriel:
		# Paired upper bays project over a carved first-floor bracket.
		var core := p+x*(entry*bay-length*.5)+f*.44
		var top := core+Vector3.UP*h
		var span := bay*2.02
		var stone := Color("8e7c66") if seed%2 == 0 else Color("624c41")
		b.box(core+Vector3.UP*(2.+.5*h),Vector3(span,h-4.,1.41),Color(stone,2./16.),"facade",yaw)
		b.box(top,Vector3(span+.41,.49,1.92),CAP,"stone",yaw)
		b.box(top+Vector3.UP*1.07,Vector3(span+.45,2.14,2.09),Color(IRON,8./16.),"facade",yaw)
		for y in range(4,int(h),4):
			b.box(core+Vector3.UP*y,Vector3(span+.24,.28,1.64),STONE,"stone",yaw)
		if lod == 0:
			for s: float in [-1.,1.]:
				var side := core+x*(s*span*.49)+f*.71
				b.box(side+Vector3.UP*(2.+.5*h),Vector3(.22,h-4.,.22),CAP,"stone",yaw)
				var tip := core+x*(s*span*.49)+Vector3.UP*3.77
				b.box(tip,Vector3(.35,.33,1.49),CAP,"stone",yaw)
				b.beam(tip+f*.69,tip-f*.16-Vector3.UP*.7,.15,.15,BRASS,"brass")
	b.box(p+Vector3.UP*3.53+f*.14,Vector3(length-.46,.76,.32),paint,"wood",yaw)
	b.box(p+Vector3.UP*3.96+f*.28,Vector3(length,.15,.68),IRON,"iron",yaw)
	b.box(door+Vector3.UP*1.64+f*.12,Vector3(bay*.81,3.15,.25),paint,"wood",yaw)
	for i in range(0,n,2):
		if oriel and i in [entry-1,entry]: continue
		var pos := p+x*((i+.5)*bay-length*.5)
		b.box(pos+Vector3.UP*(h+.88),Vector3(1.96,1.62,1.87),CAP,"stone",yaw)
		b.box(pos+Vector3.UP*(h+.94)+f*.96,Vector3(1.37,1.25,.09),IRON,"glass",yaw)
		b.box(pos+Vector3.UP*(h+1.76),Vector3(2.21,.22,2.2),IRON,"slate",yaw)
		if lod == 0:
			b.box(pos+Vector3.UP*(h+.94)+f*1.02,Vector3(.091,1.26,.066),STONE,"stone",yaw)
			b.box(pos+Vector3.UP*(h+.95)+f*1.02,Vector3(1.37,.08,.067),STONE,"stone",yaw)
	if canopy:
		var awning := p+f*1.12+Vector3.UP*2.84
		var segments := n*4 if lod == 0 else 1
		var step := (length-.9)/segments
		for i in segments:
			var cloth := paint if i%2 == 0 else Color("8a7863")
			var pos := awning+x*((i+.5-segments*.5)*step)
			b.part("box",pos,Vector3(step,.086,1.97),cloth,"cloth",Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,.32))
			b.box(pos+f*.927-Vector3.UP*.414,Vector3(step,.22,.078),cloth,"cloth",yaw)
	if lod != 0: return
	shops.install(b,door,x,f,bay,seed)
	for s: float in [-1.,1.]:
		b.box(p+Vector3.UP*(3.53+.307*s)+f*.31,Vector3(length-.59,.048,.053),BRASS,"brass",yaw)
		b.box(door+x*(s*bay*.43)+Vector3.UP*1.65+f*.16,Vector3(.24,3.08,.36),STONE,"stone",yaw)
		var leaf := door+x*(s*bay*.183)
		b.box(leaf+Vector3.UP*2.08+f*.25,Vector3(bay*.314,1.64,.067),Color("473834"),"glass",yaw)
		b.box(leaf+Vector3.UP*2.08+f*.29,Vector3(.052,1.65,.045),BRASS,"brass",yaw)
		b.box(leaf+Vector3.UP*2.08+f*.294,Vector3(bay*.316,.052,.043),BRASS,"brass",yaw)
		for y: float in [.42,1.03]:
			b.box(leaf+Vector3.UP*y+f*.28,Vector3(bay*.316,.061,.061),CAP,"wood",yaw)
	var label := Label3D.new()
	label.text = SHOPS[seed%SHOPS.size()]
	label.font = _face
	label.font_size = 80
	label.pixel_size = .007
	label.outline_size = 2
	label.rotation.y = yaw
	label.position = (p+x*(entry*bay-length*.5) if oriel else p)+b.shift+f*.35+Vector3.UP*3.53
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	label.modulate = Color("ffe19a")
	label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(label)
	if seed%4 != 0:
		# Enamel double-sided trade sign suspended from the first floor.
		var hook := p+Vector3.UP*5.67+x*(length*.5-.71)
		b.rod(hook,hook+f*2.42,.06,IRON,"iron")
		b.rod(hook+Vector3.UP*.87,hook+f*1.86,.045,IRON,"iron")
		for off: float in [1.,2.]:
			b.rod(hook+f*off,hook+f*off-Vector3.UP*.81,.027,BRASS,"brass")
		var sign_at := hook+f*1.5-Vector3.UP*1.05
		b.rod(sign_at-x*.07,sign_at+x*.07,.78,BRASS,"brass")
		b.rod(sign_at-x*.08,sign_at+x*.08,.71,paint,"iron")
		b.rod(sign_at-x*.11,sign_at+x*.11,.18,BRASS,"brass")
		b.part("torus",sign_at,Vector3(1.03,2.44,1.03),BRASS,"brass",Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,PI*.5))
		for j in 8:
			var tick := f*cos(j*PI*.25)+Vector3.UP*sin(j*PI*.25)
			b.rod(sign_at+tick*.21,sign_at+tick*.59,.096,BRASS,"brass")
	for i in n:
		var pos := p+x*((i+.5)*bay-length*.5)
		var post := pos-x*bay*.5
		if i > 0:
			b.box(post+Vector3.UP*1.75+f*.09,Vector3(.23,3.,.32),paint,"wood",yaw)
			for y: float in [.54,2.99]:
				b.box(post+Vector3.UP*y+f*.15,Vector3(.41,.17,.45),BRASS,"brass",yaw)
			if i%2 == 1 and not canopy:
				b.rod(post+Vector3.UP*2.91,post+Vector3.UP*2.91+f*.73,.047,IRON,"iron")
				_lantern(b,post+Vector3.UP*2.55+f*.67,.66)
		if oriel and i in [entry-1,entry]: continue
		for y in range(4,int(h),4):
			var support := pos+Vector3.UP*y
			b.box(support+Vector3.UP*.71+f*.13,Vector3(bay*.62,.15,.4),STONE,"stone",yaw)
			if (seed+i)%3 == 1 and y == 4:
				var rail := support+f*.93
				b.box(support+Vector3.UP*.52+f*.44,Vector3(bay*.84,.18,1.06),CAP,"stone",yaw)
				b.box(rail+Vector3.UP*1.42,Vector3(bay*.85,.066,.081),BRASS,"brass",yaw)
				for j in 11:
					b.box(rail+Vector3.UP*.96+x*bay*.081*(j-5),Vector3(.047,.92,.05),IRON,"iron",yaw)
				for s: float in [-1.,1.]:
					b.box(support+x*(bay*.409*s)+Vector3.UP*1.42+f*.47,Vector3(.064,.07,.98),IRON,"iron",yaw)
			if (seed+i)%3 == 0:
				b.box(support+Vector3.UP*3.53+f*.085,Vector3(bay*.63,.18,.32),CAP,"stone",yaw)
		b.box(pos+Vector3.UP*(h-.33)+f*.19,Vector3(.36,.55,.43),STONE,"stone",yaw)

func _lantern(b: Batch, p: Vector3, s: float) -> void:
	b.part("sphere",p,Vector3(.55,.85,.55)*s,AMBER,"glow")
	b.part("cone",p+Vector3.UP*.48*s,Vector3(.82,.38,.82)*s,IRON,"iron")
	b.part("cylinder",p-Vector3.UP*.39*s,Vector3(.58,.16,.58)*s,BRASS,"brass")
	for i in 4:
		var f := Vector3.BACK.rotated(Vector3.UP,i*PI*.5)
		b.rod(p+f*.2*s-Vector3.UP*.39*s,p+f*.33*s+Vector3.UP*.34*s,.025*s,IRON,"iron")

func _lamp(b: Batch, at: Vector3, lod: int) -> void:
	b.part("cylinder",at+Vector3.UP*2.38,Vector3(.15,4.6,.15),IRON,"iron")
	b.part("cylinder",at+Vector3.UP*.81,Vector3(.39,1.45,.39),IRON,"iron")
	b.solid(at+Vector3.UP*2.,Vector3(.34,4.,.34))
	if lod == 0:
		shops.lamp(b,at)
		for y: float in [.23,1.36,1.56,4.38,4.62]:
			var d := .44 if y < 1.6 else .28
			b.part("cylinder",at+Vector3.UP*y,Vector3(d,.125,d),BRASS,"brass")
		_lantern(b,at+Vector3.UP*5.14,1.12)
		var glow := OmniLight3D.new()
		glow.position = b.shift+at+Vector3.UP*4.72
		glow.omni_range = 9.6
		glow.light_color = Color("ffb263")
		glow.light_energy = 8.4
		glow.light_volumetric_fog_energy = 2.1
		glow.distance_fade_enabled = true
		glow.distance_fade_begin = 62.
		glow.distance_fade_length = 39.
		b.root.add_child(glow)
	else:
		b.part("sphere",at+Vector3.UP*5.14,Vector3(.61,.96,.61),AMBER,"glow")

# Rooftop silhouettes specific to the different trades and institutions.
func _smoke(b: Batch, stack: Vector3, seed: int, height: float) -> void:
	var opacity := .58 if height > 14. else .39
	b.part("plume",stack+Vector3.UP*height*.48,Vector3(height*.81,height,1.),
		Color("637179",opacity+float(seed%27)*.004),"smoke")

func _skyline(b: Batch, p: Vector3, style: int, seed: int, lod: int) -> void:
	var h := 9.+float((seed>>9)%6)*1.85
	if style == 5:
		_cistern(b,p,h+10.,lod)
		return
	if style == 6:
		# Lightning conductor and tensioned stays over the exchanges.
		b.part("cone",p+Vector3.UP*h,Vector3(.83,h*2.,.83),IRON,"iron")
		b.part("sphere",p+Vector3.UP*h*2.,Vector3.ONE*.58,AMBER,"glow")
		if lod < 2:
			for j in 4:
				var f := Vector3.BACK.rotated(Vector3.UP,j*PI*.5)
				b.rod(p+f*6.,p+Vector3.UP*h*1.6,.061,IRON,"iron")
				b.rod(p+Vector3.UP*h*1.43,p+Vector3.UP*h*1.43+f*2.34,.13,BRASS,"brass")
		return
	if style == 1:
		for i in 2:
			var a := p+Vector3((i-.5)*6.,0,0)
			var size := h+float((seed>>15)%8)*2.1+9.-i*4.
			b.part("cylinder",a+Vector3.UP*size*.5,Vector3(2.9,size,2.9),Color("59382e"),"brick")
			if lod == 3: continue
			b.part("cylinder",a+Vector3.UP*(size-.3),Vector3(3.42,.71,3.42),IRON,"iron")
			if i == 0 or lod < 2: _smoke(b,a+Vector3.UP*size,seed+i*107,25.+i*3.)
			if lod < 2:
				for j in range(6,int(size)-1,4):
					b.part("cylinder",a+Vector3.UP*j,Vector3(3.09,.32,3.09),CAP,"iron")
				b.rod(a+Vector3(0,0,1.58),a+Vector3(0,size-3.,1.58),.21,WARM,"brass")
				b.rod(a+Vector3(0,size-3.,1.58),a+Vector3.UP*(size-3.),.21,WARM,"brass")
		return
	var top := p+Vector3.UP*h
	if style == 4:
		# Freight lifts and an open, cable-stayed derrick.
		b.box(p+Vector3.UP*h*.5,Vector3(5.2,h,5.2),Color("774337"),"brick")
		b.box(top+Vector3.UP*3.,Vector3(1.56,7.,1.56),IRON,"iron")
		b.box(top+Vector3.UP*6.5,Vector3(21.,.51,1.31),IRON,"iron")
		if lod >= 2: return
		for s: float in [-1.,1.]:
			b.rod(top+Vector3.UP*10.,top+Vector3(s*9.8,6.5,0),.07,IRON,"iron")
			b.beam(top+Vector3.UP*1.6,top+Vector3(s*7.1,6.5,0),.44,.44,BRASS,"brass")
		b.rod(top,top+Vector3.UP*10.,.22,BRASS,"brass")
		b.box(top+Vector3(-8.2,5.,0),Vector3(3.8,2.6,3.1),WARM,"iron")
		b.rod(top+Vector3(9.,6.5,0),top+Vector3(9.,-2.3,0),.056,IRON,"iron")
		b.part("torus",top+Vector3(9.,-2.68,0),Vector3.ONE*.88,BRASS,"brass",Basis(Vector3.RIGHT,PI*.5))
		return
	var gothic := style == 3
	var r := 3.67 if gothic else 4.1+float((seed>>19)%6)*.33
	var rise := 15.+float((seed>>16)%4)*4. if gothic else r*1.19
	var verdant := style == 2
	b.box(p+Vector3.UP*h*.5,Vector3(r*2.04,h,r*2.04),Color(STONE,style/16.),"facade")
	if gothic:
		b.part("cone",top+Vector3.UP*rise*.5,Vector3(r*2.6,rise,r*2.6),ROOF[style],"slate")
	else:
		b.part("sphere",top,Vector3(r*2.,rise*2.,r*2.),ROOF[style] if verdant else Color("745035"),"brass")
	if lod == 3: return
	b.box(top,Vector3(r*2.23,.82,r*2.23),CAP,"stone")
	var tip := top+Vector3.UP*rise
	b.part("cylinder",tip+Vector3.UP*1.7,Vector3(.22,4.,.22),BRASS,"brass")
	b.part("sphere",tip+Vector3.UP*2.5,Vector3.ONE*1.12,BRASS,"brass")
	if lod == 2: return
	for j in 12:
		var f := Vector3.BACK.rotated(Vector3.UP,j*PI/6.)
		if gothic:
			b.rod(top+f*r*1.3,tip,.076,BRASS,"brass")
		else:
			var prev := top+f*r
			for k in range(1,7):
				var phi := k*PI/12.
				var next := top+f*r*cos(phi)+Vector3.UP*rise*sin(phi)
				b.rod(prev,next,.098,BRASS,"brass")
				prev = next

func _cistern(b: Batch, base: Vector3, height: float, lod: int) -> void:
	# Elevated hot-water reservoir. Two inspection walks and a row of
	# tension straps break up the large cylindrical shell.
	var deck := base+Vector3.UP*height
	var cap := deck+Vector3.UP*11.5
	b.part("cylinder",base+Vector3.UP*height*.5,Vector3(8.7,height,8.7),Color("573f35"),"brick")
	b.part("cylinder",deck+Vector3.UP*5.75,Vector3(14.,11.5,14.),Color("915d32"),"brass")
	b.part("cone",cap+Vector3.UP*2.2,Vector3(15.3,4.4,15.3),Color("30514d"),"iron")
	if lod == 3: return
	for y: float in [0.,2.4,5.75,9.1,11.5]:
		var w := 16.2 if y==0. or y==11.5 else 14.42
		b.part("cylinder",deck+Vector3.UP*y,Vector3(w,.43,w),IRON,"iron")
	b.part("cylinder",cap+Vector3.UP*6.4,Vector3(1.24,5.4,1.24),IRON,"iron")
	_smoke(b,cap+Vector3.UP*9.,int(height*11),16.)
	if lod == 2: return
	for j in 12:
		var f := Vector3.BACK.rotated(Vector3.UP,j*PI/6.)
		b.rod(base+f*4.05,deck+f*4.05,.41,IRON,"iron")
		b.beam(deck+f*4.-Vector3.UP*5.,deck+f*7.9,.45,.61,IRON,"iron")
		b.rod(deck+f*7.,cap+f*7.,.17,BRASS,"brass")
		b.rod(cap+f*7.6,cap+Vector3.UP*4.4,.096,BRASS,"brass")
		for y: float in [0.,11.5]:
			var p := deck+Vector3.UP*y
			var next := f.rotated(Vector3.UP,PI/6.)
			b.rod(p+f*8.,p+f*8.+Vector3.UP*1.63,.061,IRON,"iron")
			b.rod(p+f*8.+Vector3.UP*1.63,p+next*8.+Vector3.UP*1.63,.069,BRASS,"brass")
	for s: float in [-1.,1.]:
		var foot := base+Vector3(5.6,0,2.9*s)
		b.rod(foot,foot+Vector3.UP*height,.72,WARM,"brass")
		for i in range(6,int(height),3):
			b.part("cylinder",foot+Vector3.UP*i,Vector3(1.66,.29,1.66),IRON,"iron")

func _court(b: Batch, style: int, lod: int) -> void:
	var p := Vector3(0,0,19.)
	# In the garden squares the armillary stands between clipped hedges.
	if lod == 3: return
	b.part("cylinder",p+Vector3.UP*.42,Vector3(8.,.76,8.),CAP,"stone")
	for i in 4: b.solid(p+Vector3.UP*.42,Vector3(7.45,.76,3.05),i*PI*.25)
	b.part("cylinder",p+Vector3.UP*2.,Vector3(2.3,3.5,2.3),STONE,"stone")
	b.solid(p+Vector3.UP*2.,Vector3(2.4,4.,2.4))
	b.part("sphere",p+Vector3.UP*6.4,Vector3.ONE*2.62,ROOF[style],"brass")
	if lod > 1: return
	for i in 3:
		b.part("torus",p+Vector3.UP*6.4,Vector3.ONE*(6.4-i*.94),BRASS,"brass",
			Basis(Vector3.RIGHT,i*.91+.26)*Basis(Vector3.FORWARD,i*.81))
	for j in range(1,4):
		b.part("cylinder",p+Vector3.UP*j,Vector3(2.64,.28,2.64),BRASS,"brass")
	for s: float in [-1.,1.]:
		for k: float in [-1.,1.]:
			var bed := p+Vector3(17.*s,0,k*6.4)
			b.box(bed+Vector3.UP*.48,Vector3(16.,.8,3.7),CAP,"stone")
			b.solid(bed+Vector3.UP*.57,Vector3(16.,1.,3.7))
			for i in 5:
				var root := bed+Vector3((i-2)*3.,0,0)
				b.part("sphere",root+Vector3.UP*1.34,Vector3(3.48,1.89,3.34),Color("425536"))
				if i%2: continue
				b.part("cylinder",root+Vector3.UP*2.,Vector3(.31,4.,.31),Color("5e4436"),"wood")
				b.part("sphere",root+Vector3.UP*4.77,Vector3(3.72,4.84,3.72),Color("52633b"))
				b.solid(root+Vector3.UP*2.,Vector3(.43,4.,.43))

func _wagon(b: Batch, p: Vector3, tint: Color) -> void:
	# Station dray with iron wheels, open rails and coopered cargo.
	shops.dray(b,p)
	b.box(p+Vector3.UP*.86,Vector3(3.74,.24,1.42),Color("633c26"),"wood")
	b.solid(p+Vector3.UP*.95,Vector3(3.74,1.9,1.82))
	for s: float in [-1.,1.]:
		var end := p+Vector3(1.17*s,.66,0)
		b.rod(end-Vector3.BACK*.98,end+Vector3.BACK*.98,.12,IRON,"iron")
		for z: float in [-1.,1.]:
			var hub := end+Vector3.BACK*z*.83
			b.part("torus",hub,Vector3(1.32,1.65,1.32),IRON,"iron",Basis(Vector3.RIGHT,PI*.5))
			b.rod(hub,hub+Vector3.BACK*z*.18,.16,BRASS,"brass")
			for i in 6:
				var across := Vector3.RIGHT.rotated(Vector3.BACK,i*PI/6.)*.59
				b.rod(hub-across,hub+across,.034,BRASS,"brass")
		for y: float in [1.13,1.42]:
			b.box(p+Vector3(0,y,.68*s),Vector3(3.72,.19,.09),tint,"wood")
			b.box(p+Vector3(s*1.84,y,0),Vector3(.1,.19,1.36),tint,"wood")
		for u in 4:
			b.box(p+Vector3(u*1.14-1.71,1.25,.72*s),Vector3(.092,.82,.083),WARM,"brass")
	for u in 3:
		var barrel := p+Vector3((u-1)*1.05,1.58,0)
		b.part("cylinder",barrel,Vector3(.94,1.2,.94),Color("92542c"),"wood")
		for y: float in [.0,-.48,.48]:
			b.part("cylinder",barrel+Vector3.UP*y,Vector3(.99,.1,.99),IRON,"iron")

func _mains(b: Batch, lod: int) -> void:
	# Paired steam supply and return mains across the service alley, with
	# flanged joints and a relief valve next to a scaffolded crossover.
	for side: float in [-1.,1.]:
		var p := Vector3(side*16.,6.9,0)
		for j in 2:
			var pipe := p+Vector3.UP*j*1.26
			var radius := .38+.12*j
			b.rod(pipe-Vector3.BACK*12.,pipe+Vector3.BACK*12.,radius,WARM,"brass")
			for k in range(-8,9,4):
				var at := pipe+Vector3.BACK*k
				b.rod(at-Vector3.BACK*.11,at+Vector3.BACK*.11,radius+.12,IRON,"iron")
		b.box(p-Vector3.UP*.64,Vector3(2.42,.19,24.),IRON,"iron")
		for k in range(-10,11,4):
			var at := p+Vector3.BACK*k
			b.box(at+Vector3.UP*.47,Vector3(1.74,.15,.2),IRON,"iron")
			for s: float in [-1.,1.]:
				b.box(at+Vector3(s*.8,.54,0),Vector3(.17,2.45,.16),IRON,"iron")
		if lod > 0: continue
		b.rod(p+Vector3.UP*1.26,p+Vector3.UP*3.6,.37,WARM,"brass")
		b.part("torus",p+Vector3.UP*3.76,Vector3(1.62,1.91,1.62),Color("ad3325"),"iron")
		for j in 4:
			var ray := Vector3.RIGHT.rotated(Vector3.UP,j*PI*.25)*.78
			b.rod(p+Vector3.UP*3.76-ray,p+Vector3.UP*3.76+ray,.046,BRASS,"brass")
