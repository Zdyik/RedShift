extends RefCounted
## Tapered PVC, laminated glass bead wraps and a rubber ballast collar.
## The top ring returns into an open bore. Each lifting recess is hollow
## and has a rounded rolled lip rather than a dark panel on the face.
const F = preload("res://scripts/relay_forge.gd")
const Cast = preload("res://scripts/vesper/street_cast.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const RUBBER := Color("343233")
const ORANGE := Color("d95521")
const SILVER := Color("c7c3b2")
const ARC := 72
const SHOE := 0
const RECESS := 1
const WALL := 2
const INSIDE := 3
const WRAP := 4

static func material() -> ShaderMaterial:
	return Mats.sm("vesper/road_cone",{
		"aggregate":preload("res://assets/surfaces/asphalt_01_diff_1k.jpg"),
		"crumb":preload("res://assets/surfaces/asphalt_01_nor_gl_1k.jpg"),
		"skin":preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"),
		"abrasion":preload("res://assets/surfaces/Scratches005_1K-JPG_Opacity.jpg"),
		"stain":preload("res://assets/vesper/wear/rusty_metal_03_diff_2k.jpg")})

static func mesh() -> ArrayMesh:
	var f := F.new()
	_base(f)
	_shell(f)
	_wrap(f,.205,.278,.48)
	_wrap(f,.394,.461,.72)
	return Batch.near_mesh(f)

# A continuous rounded ramp around all four sides, except for the four
# windows where the recesses fold in. The body seats at the inner bead.
static func _base(f:F) -> void:
	f.paint(RUBBER,.68,.03)
	var rows := [Vector2(.195,0.),Vector2(.2,.003),Vector2(.202,.009),
		Vector2(.201,.054),Vector2(.197,.061),Vector2(.19,.064)]
	var first := f._pos.size()
	const CORNER := 6
	const SIDES := 4*(CORNER+1)
	for i in rows.size():
		var row:Vector2=rows[i]
		var tilt:float=[-.99,-.57,0.,.06,.63,.995][i]
		for j in 4:
			var turn := Basis(Y,j*PI*.5)
			var centre := turn*Vector3(.166,0.,.166)
			for s in CORNER+1:
				var theta := s*PI*.5/CORNER
				var d := turn*Vector3(sin(theta),0.,cos(theta))
				var p := centre+d*(row.x-.166)+Y*row.y
				f._v(p,d*sqrt(1.-tilt*tilt)+Y*tilt,Vector2(p.x,p.z),Vector2.ZERO)
				if not i or (i==3 and s==0): continue
				var u := j*(CORNER+1)+s
				var a := first+(i-1)*SIDES+(u+SIDES-1)%SIDES
				var b := first+(i-1)*SIDES+u
				f._idx.append_array([a,a+SIDES,b,b,a+SIDES,b+SIDES])
	for row in 2:
		var m := f._pos.size()
		var top := row==1
		var k := first+SIDES*(rows.size()-1) if top else first
		f._v(Y*(.064 if top else 0.),Y if top else -Y,Vector2.ZERO,Vector2.ZERO)
		for j in SIDES:
			var a := k+j
			var b := k+(j+1)%SIDES
			f._idx.append_array([m,b,a] if top else [m,a,b])
	for j in 4:
		var turn := Basis(Y,j*PI*.5)
		_handle(f,turn)
		var rib := turn*Basis(Y,PI*.25)
		f.paint(RUBBER,.55,.04)
		f.soft_box(rib.z*.192+Y*.066,Vector3(.014,.017,.098),.005, rib*Basis(X,.08))

static func _handle(f:F,turn:Basis) -> void:
	var centre := Y*.0315
	var corners := [Vector3(.166,.054,.201),Vector3(-.166,.054,.201),
			Vector3(-.166,.009,.202),Vector3(.166,.009,.202)]
	var start := f._pos.size()
	for i in 4:
		f._v(turn*corners[i],turn.z,Vector2.ZERO,Vector2.ZERO)
	var shapes := [Cast.oblong(.152,.039,.011),Cast.oblong(.141,.031,.008),
			Cast.oblong(.138,.028,.007),Cast.oblong(.13,.026,.006)]
	var k := start+4
	for row in shapes.size():
		var path:PackedVector2Array=shapes[row]
		var count := path.size()
		var depth:float=[.2015,.199,.195,.167][row]
		var slope:float=[.0,.68,1.,1.][row]
		f.paint(RUBBER if row<2 else Color("141515"),.72,.02,0.,SHOE if row<2 else RECESS)
		for j in count:
			var v := path[j]
			var t := (path[(j+1)%count]-path[(j+count-1)%count]).normalized()
			var n := Vector3(-t.y*slope,t.x*slope,sqrt(1.-slope*slope))
			var p := centre+Vector3(v.x,v.y,depth)
			f._v(turn*p,turn*n,v,Vector2.ZERO)
			var a := k+row*count+j
			var b := k+row*count+(j+1)%count
			if row==0:
				var corner := start+int(j/5)
				f._idx.append_array([corner,a,b])
				if j%5==4:
					var next := start+(int(j/5)+1)%4
					f._idx.append_array([corner,b,next])
			else:
				f._idx.append_array([a-count,a,b-count,b-count,a,b])
	f.paint(Color("101112"),.77,.0,.0,RECESS)
	f.panel(turn*(centre+Z*.166),Vector2(.134,.028),turn)

# The two shoulders of a collapsed crease retain a small ridge. Decay
# to zero at the foot and at the first strip so the film seats flush.
static func _crease(angle:float,height:float) -> float:
	if height<.085 or height>=.205: return 0.
	var x := angle-.793
	var y := (height-.151)*25.+x*1.37
	var d := Vector2(x*2.43,y).length()
	var ridge := .004*exp(-22.*(d-.93)*(d-.93))
	return (ridge-.032*(1.-smoothstep(.07,.94,d)))*smoothstep(.088,.12,height)*(1.-smoothstep(.18,.202,height))

static func _shell(f:F) -> void:
	var profile := [Vector2(.149,.062),Vector2(.156,.066),Vector2(.157,.073),
			Vector2(.153,.08),Vector2(.145,.084)]
	for h:float in [.09,.109,.123,.135,.146,.155,.163,.172,.186,.2,.268,.379,.463,.536]:
		profile.append(Vector2(.161-.218*h,h))
	var neck := profile.size()
	profile.append_array([Vector2(.042,.548),Vector2(.04,.553),Vector2(.036,.555),
			Vector2(.032,.554),Vector2(.03,.551),Vector2(.03,.545),
			Vector2(.032,.537),Vector2(.052,.442),Vector2(.111,.187),Vector2(.139,.063)])
	var first := f._pos.size()
	for i in profile.size():
		var row:Vector2=profile[i]
		var lining := i>neck+4
		f.paint(Color("6b301d") if lining else ORANGE,.422,.0,.0,INSIDE if lining else WALL)
		for j in ARC+1:
			var a := TAU*j/ARC
			var radius := row.x+_crease(a,row.y)+.00075*sin(a*4.+.97*row.y)+.00045*cos(a*7.)
			var v := Vector3(cos(a)*radius,row.y,sin(a)*radius)
			f._v(v,Y,Vector2(a,row.y),Vector2.ZERO)
	_smooth(f,first,profile.size())

static func _wrap(f:F,bottom:float,top:float,join:float) -> void:
	var first := f._pos.size()
	f.paint(SILVER,.386,.05,.0,WRAP)
	var heights := [bottom,bottom+.002,bottom+.009,bottom+.023,top-.004,top]
	for i in heights.size():
		for j in ARC+1:
			var a := TAU*j/ARC
			var t := a+join
			var d := minf(a,TAU-a)
			var lift := (1.-smoothstep(.0,.027,heights[i]-bottom))*(1.-smoothstep(.0,.244,d))
			var y:float=heights[i]+.00086*sin(t*3.)+.00037*cos(t*9.)+lift*(.008 if a<PI else .003)
			var r := .161-.218*y+.00137+.00075*sin(t*4.+.97*y)+.00045*cos(t*7.)
			r+=lift*(.013 if a<PI else .003)
			if i==0 or i==heights.size()-1: r-=.00091
			var p := Vector3(cos(t)*r,y,sin(t)*r)
			f._v(p,Y,Vector2(a,y),Vector2(y-bottom,top-y))
	_smooth(f,first,heights.size())

static func _smooth(f:F,first:int,rows:int) -> void:
	var stride := ARC+1
	for i in rows:
		var k := first+i*stride
		for j in stride:
			var a := k+j
			var tangent := f._pos[k+(j+1)%ARC]-f._pos[k+(j+ARC-1)%ARC]
			var rise := f._pos[a+stride if i+1<rows else a]-f._pos[a-stride if i else a]
			f._nor[a]=rise.cross(tangent).normalized()
			if i and j: f._idx.append_array([a-stride-1,a-stride,a-1,a-stride,a,a-1])
