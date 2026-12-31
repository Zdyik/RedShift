extends RefCounted
## The train shed has a separate vent above the continuous load-bearing ribs.
## All dimensions are in the local frame of the terminal, in metres.
const Batch = preload("batch.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const IRON := Color("273234")
const WEB := Color("192326")
const EDGE := Color("49514c")
const BRONZE := Color("916744")
const GREEN := Color("47655b")
const BAYS := 12
const SPAN := 5.6
const HALF := BAYS*SPAN*.5
const PANELS := 20
const RISE := 8.5
const EAVE := 8.4
const WIDTH := 11.2

static func _arch(j:int, inset:=0.) -> Vector3:
	var a := PI*j/PANELS
	return Vector3(0,EAVE+(RISE-inset)*sin(a),(WIDTH-inset)*cos(a))

# Opposing cheeks clasp the tension bars. The three hot rivets go all
# the way through both plates so they also read from under the arch.
static func _shoe() -> ArrayMesh:
	var f := Forge.new()
	f.paint(EDGE.srgb_to_linear())
	for s:float in BOTH:
		f.box(X*s*.085,Vector3(.026,.314,.208))
		f.box(X*s*.085+Z*.146,Vector3(.026,.156,.095))
	f.paint(Color("a48a67").srgb_to_linear())
	for p:Vector3 in [Y*.097,Y*-.097,Z*.124]:
		f.rod(p-X*.116,p+X*.116,.026,.026,4)
	return f.mesh()

static func _rose() -> ArrayMesh:
	var f := Forge.new()
	f.paint(EDGE.srgb_to_linear())
	f.ring(Vector3.ZERO,X,1.31,.085,40,6)
	f.paint(BRONZE.srgb_to_linear())
	f.ring(X*.052,X,1.203,.034,40,5)
	for j in 4:
		var d := Y.rotated(X,j*PI*.5)
		f.ring(d*.692,X,.481,.047,20,5)
	f.turned(Vector3.ZERO,[Vector2(.0,-.14),Vector2(.205,-.095),Vector2(.238,.07),
		Vector2(.202,.102),Vector2(.117,.105),Vector2(.079,.21),Vector2(.0,.25)],14,Basis(Z,-PI*.5))
	return f.mesh()

static func _prepare(palette:Dictionary, lod:int) -> void:
	if not palette.has("roof_glass"):
		var glass := ShaderMaterial.new()
		glass.shader = preload("shed_glass.gdshader")
		for scan in ["deposits","shop_floor"]:
			glass.set_shader_parameter(scan,palette.surface.get_shader_parameter(scan))
		palette.roof_glass = glass
	if lod<=1 and not palette.meshes.has("shed_rose"):
		palette.meshes.shed_rose = _rose()
		palette.meshes.weather_tip = preload("foundry/weather_tip.res")
	if lod==0 and not palette.meshes.has("shed_shoe"):
		palette.meshes.shed_shoe = _shoe()

static func _rib(b:Batch,lod:int,x:float,j:int) -> void:
	var u := X*x+_arch(j)
	var v := X*x+_arch(j+1)
	var t := (v-u).normalized()
	var n := X.cross(t)
	var frame := Basis(X,t,n)
	var mid := (u+v)*.5
	var length := u.distance_to(v)+.014
	if lod==0:
		# The glazing seats on the wide top flange. The narrow web stays
		# behind the glass and carries a second flange in the shade.
		b.part("box",mid,Vector3(.242,length,.086),EDGE,"iron",frame)
		b.part("box",mid-n*.105,Vector3(.068,length,.152),WEB,"iron",frame)
		b.part("box",mid-n*.177,Vector3(.198,length,.044),IRON,"iron",frame)
	else:
		b.part("box",mid-n*.072,Vector3(.226,length,.212),IRON,"iron",frame)
		if lod>1: return
	var a := X*x+_arch(j,.86)
	var c := X*x+_arch(j+1,.86)
	b.beam(a,c,.147,.139,EDGE,"iron")
	# Reverse the diagonals at the crown; no diagonal crosses the vent.
	b.beam(a if j<10 else c,v if j<10 else u,.092,.069,IRON,"iron")
	if lod>0 or j==0: return
	b.beam(a,u,.112,.091,IRON,"iron")
	var normal := (u-a).normalized()
	b.part("shed_shoe",a,Vector3.ONE,Color.WHITE,"iron",Basis(X,normal.cross(X),normal))

static func _glazing(b:Batch,lod:int,roof:Color) -> void:
	for j in PANELS:
		var u := _arch(j)
		var v := _arch(j+1)
		if j==9 or j==10:
			# Raise just the two central courses, leaving an open strip
			# on either side of the roof for the louvre blades.
			var top := Y*18.34
			var lip := Vector3(0,17.62,2.07 if j==9 else -2.07)
			u = lip if j==9 else top
			v = top if j==9 else lip
		var t := (v-u).normalized()
		var frame := Basis(X,t,X.cross(t))
		var size := Vector3(HALF*2.,u.distance_to(v),.04)
		b.part("box",(u+v)*.5,size,roof,"roof_glass",frame)
		b.box(u,Vector3(67.32,.132,.142),IRON,"iron")
		if j==8 or j==10: b.box(v,Vector3(67.32,.132,.142),IRON,"iron")
		for i in BAYS+1:
			var x := i*SPAN-HALF
			_rib(b,lod,x,j)
			if j==9 or j==10:
				b.part("box",(u+v)*.5+X*x,Vector3(.135,size.y+.04,.148),EDGE,"iron",frame)
			# A raised glazing bar carries the middle split of each bay.
			# The finer leads are covered analytically in the glass shader.
			if lod==0 and i<BAYS:
				b.part("box",(u+v)*.5+X*(x+SPAN*.5),Vector3(.065,size.y+.012,.084),IRON,"iron",frame)

static func _ridge(b:Batch,lod:int) -> void:
	for s:float in BOTH:
		b.box(Vector3(0,17.659,1.754*s),Vector3(67.25,.119,.105),IRON,"iron")
		for row in 4:
			b.part("box",Vector3(0,16.93+row*.194,1.776*s),Vector3(67.14,.065,.293),
				GREEN if row==0 else EDGE,"iron",Basis(X,s*.66))
		for i in BAYS+1:
			var p := Vector3(i*SPAN-HALF,17.265,1.754*s)
			b.box(p,Vector3(.145,.985,.15),IRON,"iron")
			if lod==0:
				if i>0: b.beam(p-Y*.409,p-X*.629+Y*.442,.065,.068,BRONZE,"brass")
				if i<BAYS: b.beam(p-Y*.409,p+X*.629+Y*.442,.065,.068,BRONZE,"brass")
	b.box(Y*18.44,Vector3(67.56,.09,.25),GREEN,"brass")
	for i in BAYS+1:
		var p := Vector3(i*SPAN-HALF,18.434,0)
		var h := 1.42 if i%3==0 else .68
		if lod<=1 and i%3==0:
			# Match the turned sockets and leaf-shaped tips of the clock tower.
			b.part("weather_tip",p,Vector3(.88,h/1.6,.88),EDGE,"brass")
			b.part("cylinder",p+Y*.097,Vector3(.25,.144,.25),IRON,"iron")
		else:
			b.part("cone",p+Y*h*.5,Vector3(.153,h,.153),IRON,"iron")
			if lod==0:
				b.part("stud",p+Y*.29,Vector3(.141,.229,.141),BRONZE,"brass")

static func _end_frames(b:Batch) -> void:
	for s:float in BOTH:
		var p := Vector3((HALF+.168)*s,12.74,0)
		b.part("shed_rose",p,Vector3.ONE,Color.WHITE,"iron",Basis(Y,PI if s<0. else 0.))
		for side:float in BOTH:
			for j in [2,4,6,8]:
				var q := _arch(j,.86)
				q.z *= side
				q.x = s*(HALF+.058)
				b.beam(p+p.direction_to(q)*1.31,q,.074,.085,EDGE,"iron")
			var tie := p+Y*(8.45-p.y)+Z*side*3.75-X*s*.116
			b.beam(p+p.direction_to(tie)*1.31,tie,.085,.075,BRONZE,"brass")

static func _hangers(b:Batch,lod:int) -> void:
	# The platform signs finish at y=13.4 between ribs. Carry them on
	# continuous rails seated against the inside of the lower chord.
	for s:float in BOTH:
		b.box(Vector3(0,13.306,s*8.),Vector3(HALF*2.,.211,.118),IRON,"iron")
	# The seven tie rods terminate on a different ellipse. Shim each
	# socket to the actual straight segment, not the ideal curve.
	for j in range(1,8):
		var t := PI*j/8.
		var z := 9.8*cos(t)
		var index := floori(acos(z/(WIDTH-.86))*PANELS/PI)
		var u := _arch(index,.86)
		var v := _arch(index+1,.86)
		var head := lerpf(u.y,v.y,inverse_lerp(u.z,v.z,z))
		var foot := 8.5+7.4*sin(t)
		for i in BAYS+1:
			var p := Vector3(i*SPAN-HALF,foot,z)
			b.part("shaft",p+Y*(head-foot)*.5,Vector3(.114,head-foot+.043,.114),EDGE,"iron")
			if lod==0:
				b.part("shaft",p,Vector3(.167,.135,.167),BRONZE,"brass")

static func _drainage(b:Batch,lod:int) -> void:
	for s:float in BOTH:
		var eave := Vector3(0,EAVE,WIDTH*s)
		if lod>1:
			b.box(eave+Z*s*.215,Vector3(67.58,.222,.475),IRON,"iron")
			continue
		b.box(eave+Z*s*.215-Y*.095,Vector3(67.58,.046,.475),WEB,"iron")
		b.box(eave+Z*s*.029,Vector3(67.58,.194,.069),IRON,"iron")
		b.box(eave+Z*s*.433,Vector3(67.58,.222,.042),IRON,"iron")
		b.box(eave+Z*s*.455+Y*.112,Vector3(67.62,.065,.077),GREEN,"brass")
		for i in [-5,-3,-1,1,3,5]:
			# Keep the conductor behind the post, clear of the benches,
			# enamel panels and the central transfer aisle.
			var corner := Vector3(signf(i)*.386,0,s*.293)
			var p := Vector3(i*SPAN,0,s*WIDTH)+corner
			b.rod(p+Y*.16,p+Y*8.281,.086,GREEN,"brass")
			b.part("cylinder",p+Y*8.232,Vector3(.327,.191,.327),IRON,"iron")
			if lod>0: continue
			for h:float in [.309,2.129,4.763,7.612,8.114]:
				var q := p+Y*h
				b.part("turned",q,Vector3(.215,.091,.215),BRONZE,"brass",Basis.IDENTITY,Batch.Wear.FOUNDRY)
				b.beam(q,q-corner*.59,.075,.061,IRON,"iron")
			b.part("cylinder",p+Y*.236,Vector3(.269,.11,.269),IRON,"iron")

static func build(b:Batch,lod:int,roof:Color) -> void:
	_prepare(b.palette,lod)
	_glazing(b,lod,roof)
	_ridge(b,lod)
	_drainage(b,lod)
	if lod<=1:
		_end_frames(b)
		_hangers(b,lod)
