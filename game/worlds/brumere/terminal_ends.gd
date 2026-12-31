extends RefCounted
## The elevations seen along the line. The existing buildings provide the
## backing walls. All relief is fixed to a face, never to the track bed.
const Batch = preload("batch.gd")
const Forge = preload("res://scripts/relay_forge.gd")
const Shed = preload("shed_works.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BOTH := [-1.,1.]
const FREESTONE := Color("998b77")
const DRIP := Color("6d6255")
const OXIDE := Color("546058")
const METAL := Color("293334")
const BRONZE := Color("926748")
const SPRING := 1.69

# A single sheet avoids the horizon seam of an overlapping disc and box.
static func _pane() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var contour := PackedVector3Array([-X*.5])
	for j in 17:
		var a := PI*j/16.
		contour.append(Vector3(-.5*cos(a),SPRING+.5*sin(a),0))
	contour.append(X*.5)
	for i in contour.size():
		for p:Vector3 in [Y*.95,contour[i],contour[(i+1)%contour.size()]]:
			st.set_normal(Z)
			st.add_vertex(p)
	return st.commit()

static func _surround() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	for s:float in BOTH:
		f.box(X*s*.538+Y*SPRING*.5,Vector3(.094,SPRING,.245))
		f.box(X*s*.538+Y*SPRING,Vector3(.156,.076,.353))
		f.box(X*s*.538+Y*.09,Vector3(.131,.154,.317))
	for i in range(-6,7):
		var frame := Basis(Z,i*PI/13.)
		f.paint(Color.WHITE.darkened(.025*((i+7)%4)))
		f.box(Y*SPRING+frame.y*.538,Vector3(.141,.098,.293),frame)
	f.paint(Color.WHITE)
	f.box(Y*(SPRING+.558)+Z*.03,Vector3(.113,.185,.346))
	f.box(-Y*.027+Z*.044,Vector3(1.279,.081,.388))
	f.box(-Y*.093+Z*.018,Vector3(1.136,.064,.241))
	return f.mesh()

static func _iron() -> ArrayMesh:
	var f := Forge.new()
	f.paint(Color.WHITE)
	var head := Y*SPRING
	for i in range(-1,2):
		var d := Y.rotated(Z,i*PI*.25)
		f.rod(head,head+d*.506,.015,.015,5,false)
		f.box(X*.252*i+head*.5,Vector3(.026,SPRING,.062))
	f.box(head,Vector3(1.019,.052,.112))
	f.box(head*.47,Vector3(1.019,.031,.063))
	f.ring(head,Z,.216,.016,10,4,PI,TAU)
	f.ring(head,Z,.483,.016,14,4,PI,TAU)
	return f.mesh()

static func _prepare(stock:Dictionary) -> void:
	if stock.meshes.has("end_lancet"): return
	stock.meshes.end_lancet = _pane()
	stock.meshes.end_surround = _surround()
	stock.meshes.end_tracery = _iron()
	stock.meshes.end_oculus = stock.meshes.pipe

static func _elevation(b:Batch,lod:int,base:Vector3,face:Basis,width:float,bays:int,
		rows:Array,seed:int) -> void:
	var pitch := (width-.88)/bays
	var w := minf(2.56,pitch*.652)
	var start := base-face.x*pitch*bays*.5
	var bottom:float = rows[0].x-.527
	var top:float = rows[-1].y+.66
	for row in rows.size():
		var sill:float = rows[row].x
		var scale_m := Vector3(w,(rows[row].y-sill)/(SPRING+.5),1.)
		for i in bays:
			var p := start+face.x*((i+.5)*pitch)+Y*sill
			var warm := posmod(3*i+row*2+seed,7)<(4 if row==0 else 2)
			var pane := Color("bb854c") if warm else Color("526163")
			b.part("end_lancet",p+face.z*.058,scale_m,pane,"leaded",face)
			b.part("end_surround",p+face.z*.082,scale_m,FREESTONE,"stone",face)
			if lod<=1:
				b.part("end_tracery",p+face.z*.103,scale_m,METAL,"iron",face)
		b.part("box",base+Y*(sill-.37)+face.z*.083,Vector3(width,.113,.328),DRIP,"stone",face)
	for i in bays+1:
		var p := start+face.x*(i*pitch)
		b.part("box",p+Y*((top+bottom)*.5)+face.z*.069,Vector3(.368,top-bottom,.287),FREESTONE,"stone",face)
		for h:float in [bottom,top-.186]:
			b.part("box",p+Y*h+face.z*.121,Vector3(.594,.428,.389),FREESTONE,"stone",face)
		if lod>1: continue
		for row:Vector2 in rows:
			var foot := p+Y*(row.x-.284)+face.z*.162
			b.part("box",foot,Vector3(.524,.231,.361),DRIP,"stone",face)
			if lod==0 and (i==0 or i==bays):
				for k in 4:
					var block := foot+Y*(.674+k*1.239)
					b.part("box",block,Vector3(.441,.444,.202),FREESTONE,"stone",face)
	b.part("box",base+Y*top+face.z*.141,Vector3(width,.29,.463),FREESTONE,"stone",face)
	b.part("box",base+Y*(top+.2)+face.z*.153,Vector3(width+.129,.131,.547),OXIDE,"iron",face)
	if lod>1: return
	for i in bays*4:
		var p := start+face.x*((i+.5)*pitch*.25)+Y*(top-.261)+face.z*.177
		b.part("box",p,Vector3(.224,.249,.28),DRIP,"stone",face)

static func _end_arch(b:Batch,s:float,lod:int) -> void:
	# The existing rose sits on the outer tie truss. Glaze only its
	# recess and keep the smoke opening around it clear.
	var foot := X*s*Shed.HALF
	var out := X*s
	b.part("end_oculus",foot+out*.076+Y*12.74,Vector3(2.5,.051,2.5),Color("d59e60"),
		"leaded",Basis(Z,PI*.5))
	for j in Shed.PANELS:
		var a := foot+out*.154+Shed._arch(j)
		var c := foot+out*.154+Shed._arch(j+1)
		b.beam(a,c,.22,.357,METAL,"iron")
		if lod<=1:
			b.beam(a+out*.119,c+out*.119,.041,.068,BRONZE,"brass")
			b.beam(foot+out*.11+Shed._arch(j,.86),foot+out*.11+Shed._arch(j+1,.86),.126,.151,OXIDE,"iron")
	b.box(foot+Y*8.418+out*.115,Vector3(.238,.319,22.64),METAL,"iron")
	if lod>1:
		# The pierced casting is omitted at long range. A rolled rim and
		# four carriers keep the glazing attached to the distant truss.
		var rose := foot+out*.131+Y*12.74
		b.part("torus",rose,Vector3(2.842,2.12,2.842),METAL,"iron",Basis(Z,PI*.5))
		for side:float in BOTH:
			for h:float in [8.46,16.446]:
				var q := foot+out*.131+Y*h+Z*side*3.75
				b.beam(rose+rose.direction_to(q)*1.287,q,.119,.094,METAL,"iron")
		return
	b.box(foot+Y*8.599+out*.132,Vector3(.299,.082,22.76),OXIDE,"iron")
	# The shallow iron valance hangs above the highest swept train part.
	for i in range(-1,2):
		var mid := foot+out*.143+Z*i*7.44
		var prev := mid+Y*7.443-Z*3.72
		for j in range(1,13):
			var q := (j-6.)/6.
			var p := mid+Y*(8.232-.789*q*q)+Z*q*3.72
			b.beam(prev,p,.125,.137,OXIDE,"iron")
			if absf(q)>.29: b.beam(p,Vector3(p.x,8.326,p.z),.058,.061,METAL,"iron")
			prev=p

# Ventilate the existing roof void above the deep stone cornice.
static func _attic(b:Batch,lod:int,p:Vector3,face:Basis,bays:int) -> void:
	b.part("box",p+Y*.864,Vector3(4.*bays+.16,.179,.357),OXIDE,"iron",face)
	for i in bays:
		var mid := p+face.x*(4.*(i+.5)-bays*2.)
		b.part("box",mid+face.z*.032,Vector3(2.764,1.058,.104),METAL,"iron",face)
		b.part("box",mid+Y*.559+face.z*.072,Vector3(3.047,.135,.341),DRIP,"stone",face)
		for s:float in BOTH:
			b.part("box",mid+face.x*s*1.426+face.z*.067,Vector3(.162,1.259,.24),DRIP,"stone",face)
		if lod<=1:
			for j in range(-2,3):
				b.part("box",mid+Y*j*.18+face.z*.13,Vector3(2.743,.071,.188),OXIDE,"iron",face*Basis(X,.61))
			b.part("box",mid+face.z*.204,Vector3(.077,1.126,.091),METAL,"iron",face)

static func build(b:Batch,city:int,lod:int) -> void:
	_prepare(b.palette)
	for s:float in BOTH:
		var face := Basis(Y,s*PI*.5)
		var seed := city+(1 if s<0. else 2)
		_elevation(b,lod,Vector3(s*29.5,0,-22.2),face,16.,4,
			[Vector2(1.18,6.61),Vector2(8.72,15.72)],seed)
		_attic(b,lod,Vector3(s*29.5,19.45,-22.2),face,4)
		_elevation(b,lod,Vector3(s*29.4,0,13.963),face,4.051,1,
			[Vector2(1.36,6.71),Vector2(8.75,13.397)],seed+2)
		_attic(b,lod,Vector3(s*29.5,16.371,13.963),face,1)
		_elevation(b,lod,Vector3(s*31.75,0,20.),face,7.8,2,
			[Vector2(1.13,6.72),Vector2(8.76,13.88),Vector2(15.92,19.46)],seed+1)
		if city==0:
			# Twin turrets beside the clock. The fourth side holds the
			# exposed transmission and its service lamp.
			var tower := Vector3(s*16.,0,-22.)
			var rows := [Vector2(21.69,28.416)]
			_elevation(b,lod,tower+face.z*4.,face,9.,2,rows,seed)
			_elevation(b,lod,tower-Z*4.5,Basis(Y,PI),8.,2,rows,seed+1)
			_elevation(b,lod,tower-face.z*4.,Basis(Y,-s*PI*.5),9.,2,rows,seed+2)
		_end_arch(b,s,lod)
