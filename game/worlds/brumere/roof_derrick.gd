extends RefCounted
## Parked, two-part purchase. The fall from the head sheave turns under
## the travelling block and returns to a becket below the jib.
const Batch = preload("batch.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const IRON := Color("303a39")
const EDGE := Color("62655c")
const SCALE := Color("282e32")
const STEEL := Color("878378")
const WIRE := Color("70685a")
const BRONZE := Color("9b724b")
const RED := Color("783e2f")

static func build(b: Batch, top: Vector3, lod: int) -> void:
	b.box(top,Vector3(5.68,.45,5.68),EDGE,"stone")
	b.rod(top,top+Y*.91,2.18,IRON,"iron")
	b.rod(top+Y*.56,top+Y*.77,2.29,BRONZE,"brass")
	b.rod(top+Y*.87,top+Y*6.6,.76,IRON,"iron")
	var pivot := top+Y*6.46
	var crown := top+Y*10.44
	if lod>=2:
		b.box(pivot,Vector3(21.,.98,1.41),IRON,"iron")
		b.box(pivot+Vector3(-8.28,-1.78,0.),Vector3(3.55,2.65,2.45),RED,"iron")
		b.rod(pivot,crown,.188,IRON,"iron")
		for side: float in BOTH:
			b.rod(crown,pivot+X*side*9.76+Y*.49,.068,WIRE,"iron")
			b.beam(top+Y*1.64,pivot+X*side*6.09-Y*.47,.32,.37,IRON,"iron")
		return
	b.rod(pivot,crown,.188,IRON,"iron")
	b.rod(crown-Y*.21,crown+Y*.17,.34,BRONZE,"brass")
	for s: float in BOTH:
		b.rod(crown,pivot+X*s*9.76+Y*.49,.068,WIRE,"iron")
		b.beam(top+Y*1.64,pivot+X*s*6.09-Y*.47,.32,.37,IRON,"iron")
		b.box(pivot+Y*.49*s,Vector3(21.,.156,1.48),EDGE,"iron")
		b.box(pivot+X*s*10.42,Vector3(.16,1.,1.46),IRON,"iron")
	# A stack of removable ballast plates is held up by the two slings.
	var weight := pivot+Vector3(-8.28,-1.85,0.)
	b.box(weight,Vector3(3.55,2.41,2.45),RED,"iron")
	for s: float in BOTH:
		b.box(weight+X*s*1.19,Vector3(.198,2.85,2.58),IRON,"iron")
	for s: float in BOTH:
		var near := pivot+Z*s*.584
		for j in 16:
			var q := near+X*(j-8)*1.3
			var end := q+X*1.3
			var d := Y*(.45 if j%2 else -.45)
			b.beam(q+d,end-d,.121,.105,IRON,"iron")
			b.box(q,Vector3(.104,1.,.107),EDGE,"iron")
			if lod==0:
				b.box(q+d,Vector3(.273,.266,.153),SCALE,"iron")
				b.part("stud",q+d+Z*s*.079,Vector3.ONE*.109,BRONZE,"brass")
		for j in range(-2,3):
			b.box(weight+Y*j*.484+Z*s*1.24,Vector3(3.6,.058,.081),IRON,"iron")
	for h: float in [1.07,1.75,5.69,7.1]:
		b.rod(top+Y*h,top+Y*(h+.197),.92,BRONZE,"brass")
	if lod==0:
		for j in 16:
			var u := Vector3(cos(j*PI/8.),0,sin(j*PI/8.))
			b.rod(top+u*2.+Y*.858,top+u*2.+Y*1.04,.106,STEEL,"iron")
			b.rod(top-Z*.84+Y*j*.36-X*.299,top-Z*.84+Y*j*.36+X*.299,.034,STEEL,"iron")
		for s: float in BOTH:
			b.rod(top-Z*.84+X*s*.291,top-Z*.84+Y*5.79+X*s*.291,.048,IRON,"iron")
			b.rod(top-Z*.84+Y*5.54+X*s*.291,top-Z*.61+Y*5.54+X*s*.291,.046,IRON,"iron")
	var winch := pivot+Vector3(-3.91,.2,1.05)
	var head := pivot+Vector3(8.8,.2,1.05)
	var block := top+Vector3(8.92,-1.8,1.05)
	b.rod(winch+Y*.48,head+Y*.48,.043,WIRE,"iron")
	b.rod(head+X*.48,block+X*.36,.043,WIRE,"iron")
	b.rod(block-X*.36,pivot+Vector3(8.56,-.43,1.05),.043,WIRE,"iron")
	b.box(pivot+Vector3(8.56,-.516,.87),Vector3(.172,.181,.559),BRONZE,"brass")
	b.rod(winch-Z*1.99,winch+Z*.31,.46,SCALE,"iron")
	for s: float in BOTH:
		b.rod(winch+Z*.3*s,winch+Z*.36*s,.577,RED,"iron")
	for j in 10:
		var coil := winch+Z*(j-5)*.059
		b.rod(coil-Z*.024,coil+Z*.024,.491,WIRE,"iron")
	b.rod(winch-Z*2.21,winch-Z*1.91,.586,BRONZE,"brass")
	b.rod(head-Z*.87,head+Z*.27,.169,IRON,"iron")
	_sheave(b,head,.48)
	_sheave(b,block,.36)
	b.rod(block,block-Y*.713,.109,IRON,"iron")
	if not b.palette.meshes.has("cargo_hook"):
		var f := Forge.new()
		f.ring(Vector3.ZERO,Z,.316,.085,20,7,-PI*.5,2.43)
		f.rod(Vector3(.239,-.207,0),Vector3(.124,.038,0),.096,.019,8)
		f.rod(Y*.277,Y*.508,.153,.103,10)
		b.palette.meshes.cargo_hook = f.mesh()
	b.part("cargo_hook",block-Y*1.011,Vector3.ONE,BRONZE,"brass")
	b.rod(block-Y*.674,block-Y*.5,.17,RED,"iron")

static func _sheave(b: Batch, p: Vector3, r: float) -> void:
	b.rod(p-Z*.177,p+Z*.177,r,IRON,"iron")
	for s: float in BOTH:
		var face := p+Z*s*.155
		b.rod(face,face+Z*s*.042,r*1.12,BRONZE,"brass")
		b.rod(face+Z*s*.04,face+Z*s*.057,r*.824,SCALE,"iron")
		b.part("box",face+Z*s*.076-Y*r*.52,Vector3(.35,r*1.76,.072),RED,"iron",Basis.IDENTITY,Batch.Wear.GREASE)
		b.rod(face,face+Z*s*.148,.139,STEEL,"iron")
