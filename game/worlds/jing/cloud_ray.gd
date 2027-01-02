extends RefCounted
## A flying mobulid. The central head, torso, shoulders, wing web and
## knife edge are a continuous shell. The skin chart follows the undeformed
## animal so its markings stay registered throughout the stroke.
const U := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const HALF := 1.71
enum { MANTLE, LOBE, WHIP, EYE, GILL, DORSAL, PELVIC }

# Span stations and chord profiles: leading and trailing z, semi-depth,
# neutral camber height. Width/length ~2.2 excluding rolled cephalic fins.
const SPAN := [0.,.125,.241,.318,.386,.46,.64,.89,1.13,1.37,1.56,1.683,1.71]
const SECTION := [
	Vector4(-.725,.829,.184,.021), Vector4(-.728,.754,.179,.018),
	Vector4(-.745,.675,.158,.021), Vector4(-.724,.631,.133,.016),
	Vector4(-.631,.582,.108,.012), Vector4(-.539,.541,.089,.009),
	Vector4(-.428,.477,.068,.018), Vector4(-.294,.412,.048,.048),
	Vector4(-.166,.379,.036,.077), Vector4(-.021,.356,.024,.102),
	Vector4(.126,.327,.014,.124), Vector4(.243,.298,.006,.15),
	Vector4(.277,.285,.002,.155)]
var _hi := false
var _p := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _tags := PackedVector2Array()
var _idx := PackedInt32Array()

static func build(photo: bool) -> ArrayMesh:
	var ray:=new()
	return ray._build(photo)

func _build(photo: bool) -> ArrayMesh:
	_hi=photo
	_disc()
	_spine()
	for s: float in [-1.,1.]:
		_lobe(s)
		_gills(s)
		_eye(s)
		_pelvic(s)
	for i in _n.size():
		_n[i]=_n[i].normalized()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_p
	data[Mesh.ARRAY_NORMAL]=_n
	data[Mesh.ARRAY_TEX_UV]=_uv
	data[Mesh.ARRAY_TEX_UV2]=_tags
	data[Mesh.ARRAY_INDEX]=_idx
	var mesh:=ArrayMesh.new()
	mesh.resource_name="Jing_ray"
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("cloud_ray.gdshader")
	mat.set_shader_parameter("photo",photo)
	mat.set_shader_parameter("denticles",preload("res://assets/surfaces/fabric_leather_01_nor_gl_1k.jpg"))
	mat.set_shader_parameter("gloss",preload("res://assets/surfaces/fabric_leather_01_rough_1k.jpg"))
	mesh.surface_set_material(0,mat)
	return mesh

func _v(p: Vector3, tag: int, a:=0., b:=0., flex:=0.) -> void:
	_p.append(p)
	_n.append(Vector3.ZERO)
	_uv.append(Vector2(a,b))
	_tags.append(Vector2(tag,flex))

func _face(a: int,b: int,c: int) -> void:
	var n:=(_p[c]-_p[a]).cross(_p[b]-_p[a])
	_idx.append(a)
	_idx.append(b)
	_idx.append(c)
	_n[a]+=n
	_n[b]+=n
	_n[c]+=n

func _stitch(base: int,rows: int,stride: int,reverse:=false,closed:=true) -> void:
	for i in rows:
		for j in (stride if closed else stride-1):
			var a:=base+i*stride+j
			var c:=base+i*stride+(j+1)%stride
			if reverse:
				_face(a,c,a+stride)
				_face(c,c+stride,a+stride)
			else:
				_face(a,a+stride,c)
				_face(c,a+stride,c+stride)

func _profile(x: float) -> Vector4:
	var i:=1
	while i<SPAN.size()-1 and x>SPAN[i]: i+=1
	var t:=inverse_lerp(SPAN[i-1],SPAN[i],x)
	var up:=mini(i+1,SPAN.size()-1)
	var prev:=maxi(i-2,0)
	var dx:float=SPAN[i]-SPAN[i-1]
	var va:Vector4=(SECTION[i]-SECTION[prev])*dx/(SPAN[i]-SPAN[prev])
	if i==1:va=Vector4.ZERO
	var vb:Vector4=(SECTION[up]-SECTION[i-1])*dx/(SPAN[up]-SPAN[i-1])
	return SECTION[i-1]*(1.-t*t*(3.-2.*t))+SECTION[i]*(t*t*(3.-2.*t))+t*(1.-t)*(va*(1.-t)-vb*t)

func _skin(x: float, theta: float, cross_section: Vector4) -> Vector3:
	var f:=.5-.5*cos(theta)
	var w:=absf(x)
	var z:=lerpf(cross_section.x,cross_section.y,f)
	# Rounded leading edge, very thin posterior rim and a slight double
	# shoulder depression. Centre depth fades into the trailing chord.
	var upper:=maxf(0.,sin(theta))
	var d:=cross_section.z
	var y:=cross_section.w+d*(sin(theta)*(1.37-.91*f)+.32*f*(1.-f))
	y+=.017*upper*exp(-128.*w*w)-.029*upper*exp(-136.*(w-.205)*(w-.205))
	y+=.0054*sin(13.*w+4.9*z)*smoothstep(.66,.97,f)
	# The forward arc returns inside the animal, creating a concave throat
	# with a rolled lip. The same elliptical coordinates isolate its lining.
	if w<.31 and f<.116:
		var aperture:=pow(w/.252,3.6)+f/.051
		z+=.157*(1.-smoothstep(.12,.98,aperture))-.014*exp(-21.*pow(absf(aperture-1.07),2.))
		y-=.036*(1.-smoothstep(.13,.31,w))*(1.-smoothstep(.01,.116,f))
	if w>.25 and w<.48 and f<.151:
		var eye:=Vector2((w-.36)*1.28, y-.007)
		z-=.034*exp(-274.*eye.length_squared()-.88*f)
		z+=.014*exp(-1000.*((eye.length()-.038)*(eye.length()-.038))-7.5*f)
	return Vector3(x,y,z)

func _disc() -> void:
	var steps:=76 if _hi else 42
	var spans:=62 if _hi else 39
	for i in range(-spans,spans+1):
		var u:=absf(i)/spans
		var x:=signf(i)*HALF*(u-.063*sin(TAU*u))
		var cross_section:=_profile(absf(x))
		for j in steps:
			var phi:=TAU*j/steps
			var angle:=phi-.47*sin(phi)
			_v(_skin(x,angle,cross_section),MANTLE,.5-.5*cos(angle),sin(angle))
	_stitch(0,spans*2,steps)
	for j in range(1,steps-1):
		var last:=spans*2*steps
		_face(0,j,j+1)
		_face(last,last+j+1,last+j)

# Continuous rolled cephalic fins, open on the medial side. A second row
# returns along the inner face to give a rounded, tapering lip.
func _lobe(s: float) -> void:
	var base:=_p.size()
	var rows:=24 if _hi else 13
	var sides:=19 if _hi else 12
	for i in rows+1:
		# Embed the first ring in the mantle. Sample more tightly towards
		# both ends so the return at the horn tip stays rounded.
		var t:=.5-.5*cos(PI*i/rows)
		var anchor:=1.-smoothstep(.0,.35,t)
		var axis:=Vector3((.234+.086*t-.049*t*t+.026*sin(PI*t))*s,
			-.016-.234*t-.026*sin(TAU*t)+.018*anchor,-.552-.59*t+.061*anchor)
		for j in (sides+1)*2:
			var inner:=j>sides
			var q:=float(2*sides+1-j if inner else j)/sides
			var theta:=-1.36-.93*t+q*(3.96+1.81*smoothstep(.01,.64,t))
			var r:=(.109-.025*t-.02*t*t)*(.79+.35*q)
			r*=(1.-.49*anchor)*sqrt(1.-.997*pow(t,6.))
			if inner: r*=.71
			var p:=axis+Vector3(s*cos(theta)*r,sin(theta)*r,-sin(theta)*r*.47)
			p.z+=.071*absf(q-.53)*t*(1.-t)
			_v(p,LOBE,.58-.33*sin(theta),q,t)
	var stride:=(sides+1)*2
	_stitch(base,rows,stride,s>0.)
	var last:=base+rows*stride
	for j in sides:
		var a:=last+j
		var b:=last+stride-1-j
		if s>0.:
			_face(a,b,a+1)
			_face(b,b-1,a+1)
		else:
			_face(a,a+1,b)
			_face(b,a+1,b-1)

# The slits follow the ventral surface. Each one has a dark folded
# pocket and a separate light-catching raised posterior edge.
func _gills(s: float) -> void:
	var rows:=19 if _hi else 12
	for g in 5:
		var base:=_p.size()
		for i in rows+1:
			var t:=float(i)/rows
			var x:=.087+.014*g+(.302-.026*g)*t
			var z:=-.433+g*.103+.088*t-.047*sin(PI*t)+.028*t*t*g*.25
			var profile:=_profile(x)
			var width:=.146+.854*sin(PI*t)
			for j in 7:
				var a:=(j-3.)/3.
				var theta:=-acos(1.-2.*inverse_lerp(profile.x,profile.y,z+a*.031*width))
				var p:=_skin(x*s,theta,profile)
				p.y-=.003+width*(.014*exp(-21.*(a-.53)*(a-.53))+.005*exp(-23.*(a+.74)*(a+.74)))
				_v(p,GILL,a,t)
		_stitch(base,rows,7,s>0.,false)

# Seat the eye directly on the curved mantle. The iris, corneal surface,
# skin folds and weathered lid are rings of the same surface.
func _eye(s: float) -> void:
	var base:=_p.size()
	var steps:=26 if _hi else 16
	var profile:=_profile(.362)
	var pivot:=_skin(.362*s,-.01,profile)
	var normal:=Vector3(.791*s,.014,-.612).normalized()
	var right:=U.cross(normal).normalized()
	var eye:=normal.cross(right)
	var sections:=[Vector2(.001,.023),Vector2(.011,.021),Vector2(.016,.019),
		Vector2(.019,.016),Vector2(.021,.011),Vector2(.023,.013),Vector2(.027,.015),
		Vector2(.034,.006),Vector2(.039,.006),Vector2(.051,-.008),Vector2(.063,-.018)]
	for i in sections.size():
		var ring:Vector2=sections[i]
		for j in steps:
			var theta:=TAU*j/steps
			var radius:=ring.x
			var d:=right*cos(theta)+eye*sin(theta)*(.867+.08*sin(theta))
			var fold:=smoothstep(.02,.044,radius)*sin(3.*theta)*.002
			var p:=pivot+d*radius+normal*(ring.y+fold)
			if i>5:
				var x:=p.x
				var shell:=_profile(absf(x))
				var a:=asin(clampf((p.y-shell.w)/(1.35*shell.z),-.97,.97))
				var surface:=_skin(x,a,shell)
				p=p.lerp(surface+normal*ring.y,smoothstep(.031,.061,radius))
			_v(p,EYE,radius,theta)
	_stitch(base,sections.size()-1,steps,true)
	for j in range(1,steps-1):
		_face(base,base+j+1,base+j)



func _pelvic(s: float) -> void:
	var base:=_p.size()
	var steps:=22 if _hi else 13
	var rows:=14 if _hi else 9
	for i in rows+1:
		var t:=float(i)/rows
		var loc:=Vector3(s*(.173-.036*t+.041*sin(PI*t)),.004-.057*t,.52+.371*t)
		var radius:=.163-.037*t-.113*pow(t,4.)
		for j in steps:
			var a:=TAU*j/steps
			var p:=loc+Vector3(cos(a)*radius,sin(a)*(.038-.035*t),0.)
			p.z-=s*cos(a)*.089*sin(PI*t)
			p.y+=.012*sin(1.3*PI*t)+.006*cos(a)*s*t
			_v(p,PELVIC,t,sin(a))
	_stitch(base,rows,steps)
	for j in range(1,steps-1):
		var last:=base+rows*steps
		_face(last,last+j+1,last+j)

func _spine() -> void:
	# Swept, curved dorsal edge. This and the abdominal lobes are not
	# part of the flexible tail, so the wave starts behind the root.
	var base:=_p.size()
	var steps:=24 if _hi else 14
	var rows:=16 if _hi else 10
	for i in rows+1:
		var t:=float(i)/rows
		var r:=1.-.34*sqrt(t)-.654*pow(t,1.67)
		var loc:=Vector3(0.,.026+.243*t,.616+.138*t+.031*sin(PI*t))
		for j in steps:
			var a:=TAU*j/steps
			_v(loc+Vector3(sin(a)*.041*r,.0,-cos(a)*.204*r),DORSAL,t,sin(a))
	_stitch(base,rows,steps,true)
	for j in range(1,steps-1):
		var top:=base+steps*rows
		_face(top,top+j,top+j+1)
	var fix:=_p.size()
	rows=56 if _hi else 32
	steps=12 if _hi else 8
	for i in rows+1:
		var t:=float(i)/rows
		var r:=.0048+.024*(1.-t)+.063*exp(-16.*t)
		var loc:=Vector3(.032*t*sin(TAU*t),.032-.052*t+.067*t*t,.65+1.89*t)
		for j in steps:
			var a:=TAU*j/steps
			_v(loc+Vector3(cos(a)*r,sin(a)*r*.62,0.),WHIP,t,sin(a),t)
	_stitch(fix,rows,steps)
	for j in range(1,steps-1):
		var last:=fix+steps*rows
		_face(last,last+j+1,last+j)
