extends RefCounted
## One indexed surface per moving casting. Unit radius is the pitch circle,
## or the outside of the flywheel. Z is the shaft, +X is the first tooth.
const BACKLASH := .045
const PRESSURE := 20. * PI / 180.
const IRON := Color("585957")
const WEB := Color("534b40")
const BLACK := Color("292c2b")
const RUST := Color("734e35")
const GUNMETAL := Color("727e7e")
const BRONZE := Color("a47c50")
const EDGE := Color("c5aa7a")
const STEEL := Color("b5b0a1")
const Z := Vector3.BACK
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var fine := true

static func half_width(n: int, radius: float) -> float:
	var phi := acos(clampf(cos(PRESSURE)/radius,0.,1.))
	return (PI*.5-BACKLASH)/n + tan(PRESSURE)-PRESSURE - (tan(phi)-phi)

static func outline(n: int, detailed: bool) -> PackedVector2Array:
	var m := 2./n
	var root := 1.-1.25*m
	var tip := 1.+.96*m
	var start := maxf(cos(PRESSURE),root+.13*m)
	var steps := 6 if detailed else 3
	var flank := PackedVector2Array()
	flank.append(Vector2.from_angle(-PI/n)*root)
	# A short cutter relief below the working part of the involute.
	flank.append(Vector2.from_angle(-half_width(n,start)-.16*m)*root)
	if detailed:
		flank.append(Vector2.from_angle(-half_width(n,start)-.045*m)*(root+.036*m))
	for j in steps+1:
		var r := lerpf(start,tip,float(j)/steps)
		flank.append(Vector2.from_angle(-half_width(n,r))*r)
	var result := PackedVector2Array()
	for i in n:
		var t := TAU*i/n
		for p in flank: result.append(p.rotated(t))
		for j in range(flank.size()-1,0,-1):
			result.append(Vector2(flank[j].x,-flank[j].y).rotated(t))
	return result

# Quads are specified in outward mathematical order. Godot uses clockwise faces.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color, burnish := .15) -> void:
	var normal := (c-a).cross(d-b).normalized()
	var offset := vertices.size()
	var pigment := tint.srgb_to_linear()
	pigment.a = burnish
	vertices.append_array(PackedVector3Array([a,b,c,d]))
	for i in 4:
		normals.append(normal)
		colors.append(pigment)
	indices.append_array(PackedInt32Array([offset,offset+2,offset+1,offset,offset+3,offset+2]))

func _point(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x,p.y,z)

func _teeth(n: int, width: float, inside: float, tint: Color) -> void:
	var profile := outline(n,fine)
	var m := 2./n
	var bevel := .054*m if fine else 0.
	var pitch := profile.size()
	var lips := PackedVector2Array()
	for i in pitch:
		var p := profile[i]
		var tangent := ((p-profile[i-1]).normalized()+(profile[(i+1)%pitch]-p).normalized()).normalized()
		lips.append(p+Vector2(-tangent.y,tangent.x)*bevel)
	for i in pitch:
		var k := (i+1)%pitch
		var a := profile[i]
		var b := profile[k]
		var height := ((a.length()+b.length())*.5-1.)/m
		var recessed := height < -.75
		var contact := not recessed and height < .93
		var finish := BLACK if recessed else (STEEL if contact else Color("888881"))
		_quad(_point(a,-width+bevel),_point(b,-width+bevel),_point(b,width-bevel),_point(a,width-bevel),
			finish,.93 if contact else .38)
		var u := lips[i]
		var v := lips[k]
		if fine:
			_quad(_point(a,width-bevel),_point(b,width-bevel),_point(v,width),_point(u,width),
				IRON if recessed else STEEL,.77)
			_quad(_point(u,-width),_point(v,-width),_point(b,-width+bevel),_point(a,-width+bevel),IRON)
		# Use a small angular bias at the base circle to avoid zero-area faces.
		var x := Vector2.from_angle(lerp_angle(u.angle(),TAU*i/pitch-PI/n,.15))*inside
		var y := Vector2.from_angle(lerp_angle(v.angle(),TAU*(i+1)/pitch-PI/n,.15))*inside
		_quad(_point(u,width),_point(v,width),_point(y,width),_point(x,width),tint,.44)
		_quad(_point(x,-width),_point(y,-width),_point(v,-width),_point(u,-width),WEB)
		_quad(_point(y,-width),_point(x,-width),_point(x,width),_point(y,width),BLACK)

# Revolve sections in r,z order. Closed channels, V grooves and hex collars
# use the same tooling, so all moving parts stay in one draw.
func _turn(section: Array, finishes: Array, count: int, offset := Vector2.ZERO, polish := .32) -> void:
	for i in count:
		var u := Vector2.from_angle(TAU*i/count)
		var v := Vector2.from_angle(TAU*(i+1)/count)
		for j in section.size()-1:
			var a: Vector2 = section[j]
			var b: Vector2 = section[j+1]
			_quad(_point(offset+u*a.x,a.y),_point(offset+v*a.x,a.y),
				_point(offset+v*b.x,b.y),_point(offset+u*b.x,b.y),finishes[j%finishes.size()],polish)

func _lip(r: float, w: float, low: float, high: float, c: Color, seg: int) -> void:
	_turn([Vector2(r+w,low),Vector2(r+w,high-w*.34),Vector2(r+w*.67,high),
		Vector2(r-w,high),Vector2(r-w,low)],[WEB,c.lightened(.16),c,BLACK],seg)

func _bolt(p: Vector2, r: float, z: float, c: Color) -> void:
	_turn([Vector2(r,z),Vector2(r,z+.47*r),Vector2(.78*r,z+.66*r),Vector2(.01*r,z+.66*r)],
		[WEB,c.lightened(.2),c],6,p,.56)

# The central web is thinner than its rounded flanges. The casting widens
# into both the boss and the rim, with a gentler sweep on the flywheel.
func _spoke(t: float, end: float, depth: float, sweep: float, tint: Color, size: float) -> void:
	var steps := 9 if fine else 4
	var previous := PackedVector3Array()
	var section := [Vector2(-1,-.72),Vector2(1,-.72),Vector2(1,.75),Vector2(.77,1),
		Vector2(.55,1),Vector2(.44,.49),Vector2(-.44,.49),Vector2(-.55,1),Vector2(-.77,1),Vector2(-1,.75)]
	var paint := [WEB,WEB,GUNMETAL,tint,WEB,BLACK,WEB,tint,GUNMETAL,WEB]
	if not fine:
		section = [Vector2(-1,-.72),Vector2(1,-.72),Vector2(1,1),Vector2(-1,1)]
		paint = [WEB,WEB,tint,WEB]
	for j in steps+1:
		var f := float(j)/steps
		var width := size*(.98-.36*f+.76*pow(absf(f*2.-1.),5.))
		var dir := Vector2.from_angle(t+sweep*f*(1.-f))
		var center := dir*lerpf(.157,end+.018,f)
		var side := Vector2(-dir.y,dir.x)
		var row := PackedVector3Array()
		for e: Vector2 in section:
			row.append(_point(center+side*width*e.x,depth*e.y))
		if j>0:
			for k in row.size():
				var l := (k+1)%row.size()
				_quad(previous[k],previous[l],row[l],row[k],paint[k])
		previous = row

func wheel(n: int, detailed: bool, heavy: bool) -> ArrayMesh:
	fine = detailed
	var fly := n==0
	var small := n>0 and n<=30
	var seg := 96 if fine else 48
	var arms := 6 if small else (10 if heavy else 8)
	var tint := GUNMETAL if heavy else (RUST if small else BRONZE)
	var h := .087 if fly else (2.9/n)
	var end := .842 if fly else (1.-2.5/n-.102)
	if fly:
		_turn([Vector2(1.,-h),Vector2(1.,h*.75),Vector2(.982,h),Vector2(end,h),Vector2(end,-h),Vector2(1.,-h)],
			[STEEL,GUNMETAL,IRON,WEB,WEB],seg,Vector2.ZERO,.6)
	else:
		_teeth(n,h,end,tint)
	_lip(end+.016,.021,h-.016,h+.017,BRONZE if heavy else GUNMETAL,seg)
	if fine:
		_lip(end+.084,.009,h-.008,h+.01,EDGE if not heavy else GUNMETAL,seg)
		if fly: _lip(.974,.013,h-.01,h+.014,STEEL,seg)
	for i in arms:
		var t := TAU*i/arms
		_spoke(t,end,h*.86,.61 if fly else .13,tint,.074 if small else .057)
		if fine:
			for dir: float in [-1.,1.]:
				var p := Vector2.from_angle(t+dir*.044)*(end+.056)
				_bolt(p,.016,h-.002,STEEL)
	# Stepped bearing lands, dark packing, keeper ring and lock nut.
	var boss := h+.047
	_turn([Vector2(.215,-boss),Vector2(.215,boss-.02),Vector2(.196,boss),
		Vector2(.123,boss),Vector2(.123,boss+.024),Vector2(.085,boss+.024),Vector2(.085,-boss),Vector2(.215,-boss)],
		[WEB,tint,GUNMETAL,BLACK,BRONZE,BLACK,WEB],seg/2)
	if fine:
		_lip(.186,.009,boss-.006,boss+.009,tint,seg/2)
		for i in arms:
			_bolt(Vector2.from_angle((i+.5)*TAU/arms)*.15,.019,boss-.002,EDGE if not heavy else STEEL)
	_turn([Vector2(.096,boss-.01),Vector2(.096,boss+.049),Vector2(.078,boss+.06),
		Vector2(.044,boss+.06),Vector2(.044,boss+.067),Vector2(.001,boss+.067)],
		[BLACK,STEEL,GUNMETAL,WEB,BLACK],8,Vector2.ZERO,.65)
	return finish()

func finish() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh
