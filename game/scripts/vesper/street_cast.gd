extends RefCounted
## Ironwork for the plaza and kerb, in metres. A rounded casting can include
## concave returns (the arch under the seat), unlike a convex hull or box.
const F = preload("res://scripts/relay_forge.gd")
const Avenue = preload("res://scripts/vesper/avenue.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const FLOOR := Basis(X,-PI*.5)
const ACROSS := Basis(Y,PI*.5)
const IRON := Color("29454b")
const RIM := Color("637071")
const RUBBER := Color("1a1c1c")
const BRASS := Color("c69a62")
const LENS := 2
const REFLECTOR := 3
const GRIP := 4
const WELD := 5
const FLEX := 6
const PLATE := 7
const SOCKET := 8

static func finish() -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/vesper/kerb_metal.gdshader")
	Avenue.bind_wear(mat)
	mat.set_shader_parameter("metal_r",preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	mat.set_shader_parameter("metal_n",preload("res://assets/surfaces/metal_plate_02_nor_gl_1k.jpg"))
	return mat

static func oblong(width:float, height:float, corner:float, steps:=4) -> PackedVector2Array:
	var path := PackedVector2Array()
	var half := Vector2(width,height)*.5-Vector2.ONE*corner
	for j in 4:
		var theta := PI*.5*j
		var centre := half*Vector2.from_angle(theta+PI*.25).sign()
		for i in steps+1:
			path.append(centre+Vector2.from_angle(theta+PI*.5*i/steps)*corner)
	return path

# Profile in XY, depth along Z. Roll both edges over a quarter-circle.
# End faces share the exact inner outline so there are no cracks in the rim.
static func press(f:F, centre:Vector3, path:PackedVector2Array, depth:float, r:float, turn:=Basis.IDENTITY) -> void:
	if Geometry2D.is_polygon_clockwise(path):
		path=path.duplicate()
		path.reverse()
	var start := f._pos.size()
	var count := path.size()
	var inset := PackedVector2Array()
	var normals := PackedVector2Array()
	for i in count:
		var a := (path[i]-path[i-1]).normalized()
		var b := (path[(i+1)%count]-path[i]).normalized()
		var normal := (a+b).normalized().rotated(-PI*.5)
		inset.append(path[i]-normal*r/maxf(.5,a.cross(normal)*-1.))
		normals.append(normal)
	for row in 6:
		var face := -1. if row<3 else 1.
		var a := (row-2 if row<3 else row-3)*PI*.25
		var z := face*(depth*.5-r)+sin(a)*r
		for i in count:
			var p := inset[i].lerp(path[i],cos(a))
			var n := normals[i]*cos(a)
			f._v(centre+turn*Vector3(p.x,p.y,z),turn*Vector3(n.x,n.y,sin(a)),p,Vector2(1e3,1e3))
			if row:
				var m := start+count*(row-1)
				var u := m+i
				var v := m+(i+1)%count
				f._idx.append_array([u,u+count,v,v,u+count,v+count])
	var cap := Geometry2D.triangulate_polygon(inset)
	var end := start+count*5
	for i in range(0,cap.size(),3):
		var a := cap[i]
		var b := cap[i+1]
		var c := cap[i+2]
		f._idx.append_array([start+a,start+b,start+c,end+c,end+b,end+a])

# Compressed seal, turned crown and an irregularly clocked tool slot.
static func screw(f:F,p:Vector3,axis:Vector3,r:float,tone:=BRASS) -> void:
	var tangent := X if absf(axis.x)<.95 else Z
	var turn := Basis(tangent,axis,tangent.cross(axis))
	var twist := sin(p.dot(Vector3(23.11,61.93,7.62)))*PI
	f.paint(RUBBER,.67,.13)
	f.rod(p-axis*.001,p+axis*(r*.096),r*1.16,r*1.09,12,false)
	f.paint(tone,.31,.68)
	f.turned(p,[Vector2(r*1.093,r*.096),Vector2(r*.95,r*.263),
			Vector2(r*.71,r*.347),Vector2(r*.31,r*.383)],12,turn)
	f.rod(p+axis*(r*.346),p+axis*(r*.387),r*.57,r*.35,10)
	f.paint(Color("231b17"),.53,.12)
	f.box(p+axis*(r*.379),Vector3(1.57,.064,.137)*r,turn*Basis(Y,twist))

static func lamp_shell(f:F) -> void:
	# Sixteen flutes grow out of the taper. Smooth shoulder radii carry
	# across the ribs and into the narrow throat below the light.
	var profile := [Vector3(.246,.047,0.),Vector3(.241,.059,0.),Vector3(.222,.063,0.),
			Vector3(.212,.082,0.),Vector3(.206,.118,0.),Vector3(.187,.49,0.),
			Vector3(.184,.51,.003),Vector3(.173,.529,.008),Vector3(.154,.566,.011),
			Vector3(.14,.632,.013),Vector3(.136,.702,.012),Vector3(.138,.717,.008),
			Vector3(.152,.736,.0),Vector3(.195,.752,0.)]
	const STEPS := 96
	var first := f._pos.size()
	f.paint(IRON,.43,.36)
	for i in profile.size():
		var row:Vector3=profile[i]
		for j in STEPS:
			var theta := TAU*j/STEPS
			var flute := pow(.5+.5*cos(theta*16.),3.)
			var d := Vector3(cos(theta),0,sin(theta))
			var r := row.x+row.z*flute+.0008*sin(theta*7.+row.y*14.)
			f._v(d*r+Y*row.y,d,Vector2(theta,row.y),Vector2(1e3,1e3))
	for i in profile.size():
		var k := first+i*STEPS
		for j in STEPS:
			var a := k+j
			var b := k+(j+1)%STEPS
			var tangent := f._pos[b]-f._pos[k+(j+STEPS-1)%STEPS]
			var rise := f._pos[a+STEPS if i+1<profile.size() else a]-f._pos[a-STEPS if i else a]
			f._nor[a]=rise.cross(tangent).normalized()
			if i:
				f._idx.append_array([a-STEPS,b-STEPS,a,a,b-STEPS,b])
	for side:float in [-1.,1.]:
		var pose := Basis(Y,0. if side>0. else PI)
		var p := Y*.316+pose.z*.175
		f.paint(IRON,.46,.4)
		press(f,p,oblong(.272,.317,.047),.097,.009,pose)
		f.paint(RUBBER,.74)
		press(f,p+pose.z*.048,oblong(.243,.286,.038),.01,.003,pose)
		f.paint(Color("3e6068"),.39,.39)
		press(f,p+pose.z*.058,oblong(.235,.277,.036),.017,.006,pose)
		for t:float in [-1.,1.]:
			screw(f,p+pose*Vector3(.088,.092*t,.0665),pose.z,.014)
			var lug := p+pose*Vector3(-.119,t*.076,.056)
			f.paint(RIM,.36,.72)
			f.rod(lug-Y*.031,lug+Y*.031,.009,-1.,10)
			f.paint(RUBBER,.52)
			f.rod(lug-Y*.002,lug+Y*.002,.0096,-1.,10)
	# Collar and moulded optical band, supported by four bronze catches.
	f.paint(IRON,.45,.39)
	f.turned(Vector3.ZERO,[Vector2(.143,.729),Vector2(.195,.743),Vector2(.21,.758),
			Vector2(.212,.77),Vector2(.2,.785),Vector2(.192,.788)],40)
	f.paint(RUBBER,.64)
	f.rod(Y*.785,Y*.856,.201,-1.,40)
	f.paint(Color.WHITE,.3,.08,.0,LENS)
	f.rod(Y*.79,Y*.85,.204,-1.,48)
	f.paint(IRON,.37,.41)
	f.turned(Vector3.ZERO,[Vector2(.18,.853),Vector2(.209,.854),Vector2(.211,.867),
			Vector2(.204,.889),Vector2(.163,.91),Vector2(.119,.962),
			Vector2(.106,.998),Vector2(.103,1.129),Vector2(.094,1.158)],40)
	for k in 4:
		var turn := Basis(Y,k*PI*.5+PI*.25)
		f.paint(RIM,.35,.66)
		f.soft_box(Y*.819+turn.z*.201,Vector3(.03,.08,.016),.006,turn)
	f.paint(RIM,.35,.62)
	f.rod(Y*1.114,Y*1.174,.114,.111,28)
	f.paint(RUBBER,.71)
	f.rod(Y*1.173,Y*1.18,.105,-1.,28)
