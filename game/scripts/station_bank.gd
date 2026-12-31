extends RefCounted
## Cut the placed stones at the waterline. A narrow texture stores how
## far each silhouette extends into the channel and the stone's height.
## 64 samples per metre, in two banks of 24 rows. The canal uses a
## single repeated 12 m planting bed and therefore needs only one row.
const FACET := 93.46
const WIDTH := 4096
const RATE := 64.
var data:Image
var canal:bool

func _init(is_canal:bool) -> void:
	canal=is_canal
	data=Image.create(WIDTH,1 if canal else 48,false,Image.FORMAT_RG8)

# Ring coordinates of a MultiMesh origin and the turning of its two
# horizontal axes. Left and right banks use exactly the same model.
static func coordinates(tr:Transform3D,axis_height:float) -> Color:
	var p:=Vector2(tr.origin.x,tr.origin.y-axis_height)
	var turn:=PI/120.
	var facet:=roundf(atan2(p.x,-p.y)/turn)
	var x:=p.dot(Vector2(cos(facet*turn),sin(facet*turn)))+FACET*facet
	return Color(x,tr.origin.z,tr.basis.z.normalized().z,-tr.basis.x.normalized().z)

func _edge(a:Vector2,b:Vector2,top:float,side:int) -> void:
	if a.x>b.x:
		var tmp:=a
		a=b
		b=tmp
	var start:=ceili(a.x)
	var end:=ceili(b.x)
	if end<=start: return
	var slope:=(b.y-a.y)/(b.x-a.x)
	for index in range(start,end):
		var x:=index%WIDTH
		var y:=side*24+floori(float(index)/WIDTH)
		var reach:=(a.y+slope*(index-a.x))*.625
		if reach>0. and reach>data.get_pixel(x,y).r:
			data.set_pixel(x,y,Color(minf(1.,reach),top,0.))

# Intersect each meridian of the actual chipped mesh, not the bounds
# of its original ellipsoid. Preserve the shore-facing contour on overlaps.
func stone(vertices:PackedVector3Array,first:int,segs:int,rings:int,tr:Transform3D,frame:Color,top:float) -> void:
	var sign_z:=1.
	var side:=0
	var target:=.025 if canal else .06/tr.basis.y.length()
	var sx:=tr.basis.x.length()
	var sz:=tr.basis.z.length()
	if not canal and frame.g<462.+14.*sin(frame.r*.017)+5.*sin(frame.r*.043):
		sign_z=-1.
		side=1
	var last:=Vector2.ZERO
	for j in segs+1:
		var k:=first+j
		for row in rings:
			if vertices[k+segs+1].y<target: break
			k+=segs+1
		if k>=first+rings*(segs+1) or vertices[k].y<target:return
		var u:=vertices[k]
		var v:=vertices[k+segs+1]
		var p:=u.lerp(v,(u.y-target)/maxf(.00001,u.y-v.y))
		var xy:=Vector2((p.x+6.)*RATE,-p.z-.26)
		if not canal:
			var x:=frame.r+frame.b*p.x*sx+frame.a*p.z*sz
			var z:=frame.g-frame.a*p.x*sx+frame.b*p.z*sz
			var centre:=462.+14.*sin(x*.017)+5.*sin(x*.043)
			var half_width:=2.4+.9*sin(x*.031+1.)+.5*sin(x*.083)
			xy=Vector2((x+720.)*RATE,half_width-sign_z*(z-centre))
		if j>0: _edge(last,xy,top,side)
		last=xy

static func shingle(canal_side:bool,waves) -> ShaderMaterial:
	var mat:=Mats.sm("bank_stone",{"canal":canal_side})
	mat.set_shader_parameter("vein",preload("res://worlds/jing/materials/forest/marble_cliff_03_diff_2k.jpg"))
	mat.set_shader_parameter("vein_h",preload("res://worlds/jing/materials/forest/marble_cliff_03_disp_2k.jpg"))
	if waves: waves.bind(mat,.04)
	return mat
