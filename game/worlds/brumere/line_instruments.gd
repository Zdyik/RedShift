extends RefCounted
## Lineside silhouettes are shared castings. Local +X follows the line.
const Batch = preload("batch.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Atlas = preload("atlas.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const INK := Color("262d2d")
const RIM := Color("51564f")
const WOOD := Color("4d3c31")
const COPPER := Color("916649")
const OXIDE := Color("893f2c")
const BONE := Color("c5bda6")
const SPACING := 32.
const LIFT := 7.52
const REACH := .615
const ROW := .405

static func _wire_rack(fine: bool) -> ArrayMesh:
	var f := Forge.new()
	for j in 3:
		var arm := Y*(LIFT+j*ROW)
		f.paint(WOOD.srgb_to_linear())
		f.box(arm,Vector3(.115,.117,1.74))
		for s: float in BOTH:
			if fine:
				f.paint(INK.srgb_to_linear())
				f.rod(arm-Y*.27,arm+Z*s*.506,.029,-1.,5,false)
			var pin := arm+Z*s*REACH
			f.paint(BONE.srgb_to_linear())
			if fine:
				f.turned(pin,[Vector2(.062,.057),Vector2(.079,.091),Vector2(.056,.122),
					Vector2(.045,.146),Vector2(.073,.16),Vector2(.043,.206),Vector2(.004,.218)],9)
				f.paint(INK.srgb_to_linear())
				f.rod(pin+Y*.109,pin+Y*.14,.064,-1.,7,false)
			else:
				f.rod(pin,pin+Y*.21,.084,.047,5)
	f.paint(INK.srgb_to_linear())
	for j in 3:
		var post := Y*(LIFT-.107+j*ROW)
		f.rod(post-Y*.037,post+Y*.029,.144,-1.,8)
	return f.mesh()

static func _lines() -> ArrayMesh:
	var f := Forge.new()
	for j in 3:
		for s: float in BOTH:
			var pin := Y*(LIFT+j*ROW+.131)+Z*s*REACH
			var prev := pin
			for k in range(1,11):
				var t := k*.1
				var end := pin+X*SPACING*t-Y*(.54+.045*s+.054*j)*4.*t*(1.-t)
				f.rod(prev,end,.0145,-1.,4,false)
				prev = end
	return f.mesh()

static func pole_at(pts: PackedVector2Array, j: int, atlas: Atlas) -> Vector3:
	var d := pts[j+1]-pts[j]
	var at := pts[j]+d*.25+Vector2(-d.y,d.x).normalized()*5.39
	return Vector3(at.x,atlas.grade(at.y),at.y)

static func outside_roof(point: Vector3, atlas: Atlas) -> bool:
	var at := Vector2(point.x,point.z)
	var city := atlas.nearest(at)
	if atlas.urban_distance(at-Atlas.CITIES[city],city)<Atlas.RADIUS[city]+64.: return false
	# Leave the moving rails and diverging routes clear. Join wires only
	# between two accepted poles, even when the next one is in another tile.
	return atlas.track_distance(at)>5.03

static func span(b: Batch, atlas: Atlas, pts: PackedVector2Array, j: int, base: Vector2, lod: int) -> void:
	if j%2==0: return
	var pole := pole_at(pts,j,atlas)
	if not outside_roof(pole,atlas): return
	var foot := pole-Vector3(base.x,0.,base.y)
	var top := foot+Y*(LIFT+1.22)
	b.rod(foot-Y*.24,top,.124,WOOD,"wood")
	b.solid(foot+Y*3.3,Vector3(.26,7.,.26))
	if lod>=2:
		b.box(top-Y*.71,Vector3(.16,.145,1.78),INK,"iron")
		return
	var m: Dictionary = b.palette.meshes
	var key := "pinrack_"+str(lod)
	if not m.has(key): m[key] = _wire_rack(lod==0)
	b.part(key,foot,Vector3.ONE,Color.WHITE,"iron")
	b.rod(foot-Y*.1,foot+Y*.71,.186,INK,"iron")
	if lod==0:
		for h: float in [.22,.71,2.11,LIFT-.66]:
			b.rod(foot+Y*h,foot+Y*(h+.077),.159,RIM,"iron")
		for k in 8:
			var rung := foot+Y*(2.53+k*.551)
			b.rod(rung,rung+X*(.324 if k%2 else -.324),.025,RIM,"iron")
	if j+3>=pts.size(): return
	var other := pole_at(pts,j+2,atlas)
	if not outside_roof(other,atlas): return
	var axis := other-pole
	var dir := axis.normalized()
	if not m.has("trunk_wires"): m.trunk_wires = _lines()
	b.part("trunk_wires",foot,Vector3(axis.length()/SPACING,1.,1.),Color("242826"),"iron",
		Basis(dir,Y,dir.cross(Y).normalized()))

static func _mast() -> ArrayMesh:
	var f := Forge.new()
	f.paint(INK.srgb_to_linear())
	for s: float in BOTH:
		for t: float in BOTH:
			var post := Vector3(s*.137,0,t*.137)
			f.box(post+Y*2.95,Vector3(.05,5.87,.05))
			var x := X*.134*s
			var z := Z*.134*t
			for j in 10:
				var a := Y*(j*.47+.446)
				var d := Y*.47
				f.rod(a+x+z,a+d+x-z,.023,-1.,4,false)
				f.rod(a+x+z,a+d-x+z,.023,-1.,4,false)
	for h: float in [.47,1.37,3.37,5.11,5.79]:
		f.paint(RIM.srgb_to_linear())
		f.box(Y*h,Vector3(.392,.111,.392))
		f.paint(INK.srgb_to_linear())
		f.box(Y*(h+.071),Vector3(.433,.045,.433))
	f.turned(Y*5.86,[Vector2(.164,-.03),Vector2(.164,.057),Vector2(.073,.136),
		Vector2(.058,.208),Vector2(.109,.23),Vector2(.098,.294),Vector2(.003,.532)],10)
	return f.mesh()

static func semaphore(b: Batch, foot: Vector3, ax: Basis, side: float, go: bool, lod: int) -> void:
	var face := ax.x*side
	var out := ax.z*side
	var frame := Basis(face,Y,out)
	var tint := Color("81b49b") if go else Color("ffb063")
	if lod<=1:
		if not b.palette.meshes.has("token_post"): b.palette.meshes.token_post = _mast()
		b.part("token_post",foot,Vector3.ONE,Color.WHITE,"iron",frame)
	else:
		b.rod(foot,foot+Y*5.86,.165,INK,"iron")
	b.part("box",foot+Y*.161,Vector3(.622,.483,.622),Color("58544a"),"stone",frame)
	var hub := foot+Y*5.435
	var mount := hub+face*.24
	var swing := frame*Basis(X,.069 if go else 0.)
	b.part("box",mount+swing.z*.885,Vector3(.081,.313,2.32),OXIDE,"enamel",swing)
	b.part("box",mount+swing.z*1.521,Vector3(.091,.318,.31),BONE,"enamel",swing)
	b.rod(hub-face*.24,mount+face*.073,.265,INK,"iron")
	b.rod(mount+face*.071,mount+face*.154,.208,COPPER,"brass")
	b.rod(mount+face*.148,mount+face*.179,.158,tint,"glow")
	if lod>0: return
	b.rod(mount-face*.56,mount-face*.471,.156,tint,"glow")
	b.part("box",mount+Y*.209+face*.209,Vector3(.341,.048,.402),INK,"iron",frame)
	for k in range(10):
		var step := foot-face*.234+Y*(.581+k*.455)
		b.rod(step-out*.238,step+out*.238,.026,RIM,"iron")
	for d: float in BOTH:
		var stile := foot-face*.233+out*d*.188
		b.rod(stile+Y*.17,stile+Y*5.12,.033,INK,"iron")
		var pivot := mount+swing.z*(1.93 if d>0. else .36)
		b.rod(pivot+face*.036,pivot+face*.061,.036,INK,"iron")
	var hook := foot+Y*4.32
	b.rod(hook,hook-out*.94,.047,INK,"iron")
	b.rod(hook-Y*.55,hook-out*.79,.031,RIM,"iron")
	lantern(b,hook-out*.885-Y*.391,.86)
	b.rod(hook-out*.885,hook-out*.885-Y*.156,.037,COPPER,"brass")

static func point_lever(b: Batch, at: Vector3, lod: int) -> void:
	# Hand throw at North Junction. The low tie bar passes through the
	# gap between two sleepers. Only the cast stand blocks movement.
	var stand := at+Z*5.41
	var pivot := stand+Y*.47
	var axis := Vector3(.81,.59,0.)
	var knob := pivot+axis*.83
	b.box(stand+Y*.089,Vector3(1.19,.22,.68),WOOD,"wood")
	b.box(stand+Y*.22,Vector3(.69,.063,.59),INK,"iron")
	b.solid(stand+Y*.28,Vector3(1.18,.57,.68))
	b.footprint(stand,1.92,1.23,.73)
	b.rod(pivot-axis*.41,knob,.042,RIM,"iron")
	b.rod(pivot-axis*.392,pivot-axis*.216,.143,OXIDE,"enamel")
	b.rod(knob-axis*.29,knob,.064,BONE,"enamel")
	for hand: float in BOTH:
		var bearing := pivot+Z*(hand*.129)
		b.rod(bearing-X*.21-Y*.24,bearing,.061,INK,"iron")
		b.rod(bearing+X*.21-Y*.24,bearing,.061,INK,"iron")
		b.rod(bearing-Z*.054,bearing+Z*.054,.115,INK,"iron")
	b.rod(pivot-Z*.227,pivot+Z*.227,.073,COPPER,"brass")
	if lod>0: return
	for hand: float in BOTH:
		for end: float in BOTH:
			var head := stand+Z*(.222*hand)+X*(.27*end)
			b.part("shaft",head+Y*.254,Vector3(.064,.062,.064),RIM,"iron")
	var knee := stand+Y*.114-X*.142
	b.rod(pivot-Z*.215,knee-Z*.215,.037,COPPER,"brass")
	b.rod(knee-Z*.211,knee-Z*8.84,.018,RIM,"iron")
	for side: float in BOTH:
		for z: float in [1.63,3.17]:
			var toe := at+Z*(side*z)-X*.142
			b.box(toe+Y*.109,Vector3(.102,.04,.29),INK,"iron")
			b.part("shaft",toe+Y*.129+Z*.119,Vector3(.048,.049,.048),COPPER,"brass")
	for j in 7:
		var t := j*.15+.06
		var tick := pivot+Vector3(cos(t),sin(t),0.)*.44
		b.rod(tick-Z*.129,tick-Z*.093,.012,COPPER,"brass")
		if j>0:
			var prev := pivot+Vector3(cos(t-.15),sin(t-.15),0.)*.44
			b.beam(prev-Z*.087,tick-Z*.087,.05,.033,INK,"iron")
			if j==1 or j==6: b.rod(tick-Z*.087,tick-Z*.087-Y*(tick.y-stand.y-.237),.022,INK,"iron")

static func lantern(b: Batch, p: Vector3, size: float) -> void:
	b.part("cylinder",p,Vector3(.302,.448,.302)*size,Color("f1bc74"),"glow")
	b.part("cone",p+Y*.307*size,Vector3(.58,.219,.58)*size,INK,"iron")
	b.rod(p-Y*.283*size,p-Y*.205*size,.198*size,INK,"iron")
	b.rod(p+Y*.183*size,p+Y*.221*size,.262*size,COPPER,"brass")
	for j in 5:
		var pin := p+Z.rotated(Y,TAU*j/5.)*.164*size
		b.part("shaft",pin,Vector3(.024,.442,.024)*size,INK,"iron")
