extends RefCounted
## Planting modules in the existing 12.5 m rain gardens. The soil, stems
## and rosettes share a surface. Litter and the small swards retire first.
const F = preload("res://scripts/relay_forge.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const STEP := 2.39996323
const WIDTH := 4.16
const HALF := WIDTH*.5
const RIM := 1.297
enum { SOIL, STONE, SEDGE, FERN, LEAF, PETAL, LITTER, CROWN, WOOD, POLLEN, SWEET_FLAG, FOUNTAIN, SPIKE, PINNA, SCALLOP }
# Regions of individual Poly Haven specimens, excluding the bleed between
# the silhouettes. Charts use the same orientation as the glTF masters.
const FANS := [Rect2(.079,.108,.174,.843),Rect2(.304,.02,.159,.76),
	Rect2(.713,.106,.131,.79),Rect2(.501,.504,.139,.469)]
const LAMINAE := [Rect2(.009,.017,.14,.39),Rect2(.16,.017,.187,.389),
	Rect2(.351,.017,.143,.349),Rect2(.508,.015,.153,.357),
	Rect2(.683,.012,.146,.412),Rect2(.005,.598,.182,.39),
	Rect2(.208,.567,.152,.433),Rect2(.412,.585,.163,.415)]
const BUD := [Color("d44068"),Color("ee8933"),Color("84b1ee"),Color("d74f99"),Color("e5ecbd"),Color("ef6a2a")]
var rng := RandomNumberGenerator.new()
var roots := PackedVector3Array()

static func finish(near_only := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/vesper/rain_bed.gdshader")
	m.set_shader_parameter("near_only",near_only)
	const CHART := "res://assets/botanical/potted_plant_01/textures/potted_plant_01_leaves_"
	m.set_shader_parameter("scallop",preload(CHART+"diff_1k.jpg"))
	m.set_shader_parameter("scallop_n",preload(CHART+"nor_gl_1k.jpg"))
	m.set_shader_parameter("scallop_a",preload(CHART+"alpha_1k.jpg"))
	m.set_shader_parameter("earth",preload("res://worlds/jing/materials/scans/mud_forest_diff_2k.jpg"))
	m.set_shader_parameter("earth_n",preload("res://worlds/jing/materials/scans/mud_forest_nor_gl_2k.jpg"))
	m.set_shader_parameter("earth_arm",preload("res://worlds/jing/materials/scans/mud_forest_arm_2k.jpg"))
	m.set_shader_parameter("rock",preload("res://worlds/jing/materials/mossy_rock_diff_1k.jpg"))
	m.set_shader_parameter("rock_n",preload("res://worlds/jing/materials/mossy_rock_nor_gl_1k.jpg"))
	m.set_shader_parameter("fern",preload("res://worlds/jing/materials/forest/fern_02_diff_1k.jpg"))
	m.set_shader_parameter("fern_mask",preload("res://worlds/jing/materials/forest/fern_02_alpha_1k.jpg"))
	m.set_shader_parameter("fern_n",preload("res://worlds/jing/materials/forest/fern_02_nor_gl_1k.jpg"))
	m.set_shader_parameter("leaf",preload("res://worlds/jing/materials/forest/island_tree_02_leaves_diff_1k.jpg"))
	m.set_shader_parameter("leaf_mask",preload("res://worlds/jing/materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
	m.set_shader_parameter("leaf_n",preload("res://worlds/jing/materials/forest/island_tree_02_leaves_nor_gl_1k.jpg"))
	m.set_shader_parameter("thatch",preload("res://worlds/jing/materials/forest/forrest_ground_01_diff_2k.jpg"))
	m.set_shader_parameter("thatch_n",preload("res://worlds/jing/materials/forest/forrest_ground_01_nor_gl_2k.jpg"))
	m.set_shader_parameter("mineral",preload("res://worlds/jing/materials/forest/marble_cliff_03_diff_2k.jpg"))
	m.set_shader_parameter("mineral_n",preload("res://worlds/jing/materials/forest/marble_cliff_03_nor_gl_2k.jpg"))
	return m

static func _height(x:float,z:float) -> float:
	# The edges of adjacent units meet even when one is turned through PI.
	var shoulder := clampf(minf(HALF-absf(x),RIM-absf(z))*4.6,0.,1.)
	var soil := .061+.018*sin(x*5.1-z*3.2)+.013*cos(z*11.4+x*1.37)+.01*sin(x*18.+z*14.)
	# Rain collects in the furrows between the root humps.
	var run := z-.64*sin(2.4*x+.67)
	soil -= .046*exp(-run*run*19.)
	return lerpf(.011,maxf(.029,soil),shoulder)

# Two very different habits: sweet flag fans out along a wet furrow,
# fountain grass arches out from a dense warm crown on raised ground.
func _sward(f:F,at:Vector3,size:float,wet:bool,seed_phase:float,coastal:=false) -> void:
	var bearing := X.rotated(Y,seed_phase)
	var colour := Color("719843") if wet else Color("988d50")
	if coastal: colour=Color("789e8e")
	var num := 18 if wet else 23
	for i in num:
		var u := float(i)/(num-1)
		var orientation := (PI*(i%2)+.27*cos(i*4.39)) if wet else i*STEP
		var d := bearing.rotated(Y,orientation)
		var side := Y.cross(d)
		var length_m := size*(.58+.41*sin(.74+i*1.72)*.5+.33*u)
		var radial := (.062+.66*u)*length_m
		var width := length_m*(.016 if wet else .011)*(.78+.45*absf(cos(i)))
		var root := at-Y*.019+d*(.026+.044*u)
		var tint := colour.lerp(Color("a5bb68") if wet else Color("c5ac68"),u*.48)
		if i%11==0:tint=Color("8b6330")
		var rise := length_m*(1.12-.3*u)
		var sag := rise*u*(.46 if wet else .87)
		var twist := .68*sin(i*1.83+seed_phase)
		var old := i%11==0 or i>num-3
		for j in 6:
			var t := j*.2
			var mid := root+d*(t*t*radial)+Y*(rise*t-sag*t*t*t)
			var axis := (d*(2.*t*radial)+Y*(rise-3.*sag*t*t)).normalized()
			var wing := side.rotated(axis,t*twist)
			var n := axis.cross(wing)
			var blade := width*(.81+.24*sin(PI*t))*(1.-.98*t*t*t)
			var base := f._pos.size()
			for x:float in [-1.,0.,1.]:
				var v := mid+(wing*x+n*absf(x)*.43)*blade
				var fade := (.13 if old else .018)*t*t*t
				f._c = Color(tint.lerp(Color("cd9551"),fade*4.),.36+.61*t)
				f._v(v,n-wing*x*.44,Vector2(x*.5+.5,1.-t),Vector2(SWEET_FLAG if wet else FOUNTAIN,t*t))
			if j:
				_quad(f,base-3,3)
				_quad(f,base-2,3)
	for i in (1 if wet else (2 if coastal else 3)):
		var axis := bearing.rotated(Y,i*STEP)
		var top := at+(Y*(1.02+.17*cos(seed_phase+i))+axis*(.161+.17*i))*size
		_panicle(f,at,top,size,wet,seed_phase+3.7*i)

func _panicle(f:F,at:Vector3,head:Vector3,size:float,wet:bool,a:float) -> void:
	var axis := (head-at).normalized()
	var d := Y.cross(axis).normalized()
	var fwd := d.cross(axis)
	var tint := Color("96a850") if wet else Color("ac8045").lerp(Color("e8c99b"),.5+.5*cos(a))
	var length_m := size*(.146 if wet else .252)
	var elbow := at.lerp(head,.57)-fwd*size*.028
	_tube(f,at-Y*.02,elbow,.0047,.0034,.0,.21,Color("799345"))
	_tube(f,elbow,head,.0034,.0023,.21,.72,Color("b1a04a"))
	_tube(f,head,head+axis*length_m,size*.012,size*.004,.72,1.,tint)
	for j in (24 if wet else 48):
		var u := float(j)/(24. if wet else 48.)
		var ray := d.rotated(axis,j*STEP+a)
		var base := head+axis*length_m*u
		var rim := (ray*(.46+.14*cos(j*4.))+axis)*size*(.022 if wet else .067)*(.29+.84*sin(PI*u))
		var side := ray.cross(axis)*size*(.005 if wet else .007)
		var hue := tint.lightened(.067+.161*sin(j*4.))
		var k := f._pos.size()
		f._c = Color(hue,.71)
		f._v(base-side,ray,Vector2(0.,0.),Vector2(SPIKE,.72+.28*u))
		f._v(base+side,ray,Vector2(1.,0.),Vector2(SPIKE,.72+.28*u))
		f._c = Color(hue.lightened(.32),1.)
		f._v(base+rim,ray+axis*.46,Vector2(.5,1.),Vector2(SPIKE,.72+.28*u))
		f._idx.append_array([k,k+1,k+2])

static func _tube(f:F,a:Vector3,b:Vector3,r0:float,r1:float,w0:float,w1:float,c:Color) -> void:
	f.paint(c)
	var k := f._pos.size()
	f.rod(a,b,r0,r1,4,false)
	for i in range(k,f._pos.size()): f._uv2[i] = Vector2(WOOD,w1 if (i-k)%2 else w0)

# Paired leaflets share an arched rachis. Unlike a whole frond chart, the
# pinnae separate in profile and curl independently in front of the sky.
static func frond(f:F,at:Vector3,angle:float,size:float,hue:Color) -> void:
	var ray := X.rotated(Y,angle)
	var wing := Y.cross(ray)
	var last := at
	for j in range(1,15):
		var t := j/14.
		var arch := 1.41*t-.97*t*t
		var p := at+(ray*t*.82+Y*arch+wing*(.034*sin(t*5.+angle)))*size
		_tube(f,last,p,size*(.008-.006*t),size*(.007-.006*t),pow((j-1)/14.,2.),t*t,hue)
		last=p
		if j<3:continue
		var reach := size*(.19+.022*sin(angle*4.))*sin(PI*(t-.11))
		for sign_x:float in [-1.,1.]:
			var origin := p-ray*size*.0091*(1.+sign_x)
			var direction := (wing*sign_x+ray*(.38+.68*t)+Y*(.45*cos(t*4.13+angle))).normalized()
			var half_span := Y.cross(direction).normalized()
			var normal := direction.cross(half_span)
			var length_m := reach*(1.+.147*cos(j*2.83+sign_x))
			var width := minf(length_m*.27,size*.035)
			for k in 4:
				var u := k/3.
				var v := origin+(direction*u+normal*(.31*u*(1.-u)))*length_m
				for edge:float in [-1.,1.]:
					var curl := half_span.rotated(direction,sign_x*.64*u)*width
					var point := v+curl*edge*(.2+.86*sin(PI*u))
					f._c = Color(hue.lightened(.09*u),.42+.36*t+.16*u)
					f._v(point,normal+half_span*edge*.46-direction*.13,Vector2(.5+.5*edge,u),Vector2(PINNA,t*t))
				if k: _quad(f,f._pos.size()-4,2)

# Use exact coordinates on the soil mesh. Its diagonal goes from the
# lower-right to upper-left vertex in every cell.
static func _surface(x:float,z:float) -> float:
	var cell := Vector2(WIDTH/32.,RIM*.1)
	var v := Vector2(x+HALF,z+RIM)/cell
	var frac := v-v.floor()
	var o := v.floor()*cell-Vector2(HALF,RIM)
	if frac.x+frac.y>1.:
		o+=cell
		cell=-cell
		frac=Vector2.ONE-frac
	return _height(o.x,o.y)*(1.-frac.x-frac.y)+_height(o.x+cell.x,o.y)*frac.x+_height(o.x,o.y+cell.y)*frac.y

# Radial outlines sampled from the three scalloped blades in Poly Haven's
# Potted Plant 01. The sampled lengths stop before adjacent stalks. The
# clipped atlas keeps the fine serrations between the 17 chart samples.
const CENTRES := [Vector2(.671,.199),Vector2(.619,.62),Vector2(.158,.866)]
const RAYS := [
	[.102,.125,.146,.155,.137,.167,.149,.182,.188,.164,.169,.155,.146,.143,.134,.117,.102],
	[.125,.152,.17,.188,.155,.209,.197,.224,.248,.224,.218,.206,.173,.203,.173,.164,.167],
	[.119,.131,.128,.137,.131,.137,.149,.122,.152,.167,.146,.143,.14,.128,.134,.134,.119]]

static func scallop(f:F,root:Vector3,a:float,size:float,id:int) -> void:
	var ray := X.rotated(Y,a)
	var side := ray.cross(Y)
	var stem := root+(.37*ray+Y*(.82+.31*sin(a)))*size
	var forward := (ray+Y*(.87*cos(a)+.11)).normalized()
	var up := side.cross(forward)
	_tube(f,root-Y*.006,stem,.003,.002,.0,.19,Color("7b7d3a"))
	var chart := id%3
	var centre:Vector2 = CENTRES[chart]
	var k := f._pos.size()
	f._c=Color(.73,.88,.62,.38)
	f._v(stem,up,centre,Vector2(SCALLOP,.19))
	for i in 17:
		var phi := (i-8)*.35
		var local := Vector2(sin(phi),-cos(phi))
		var scale:float = RAYS[chart][i]
		var dir := side*local.x-forward*local.y
		var radius := scale*size*4.51
		var slope := .19*sin(phi*3.+a)+.047*cos(phi*9.)
		var point := stem+radius*(dir+up*(.077+slope))
		var uv := centre+local*(scale+.004)
		f._c=Color(.85+.13*cos(a),.95,.84,.92)
		f._v(point,up-dir*slope+side*.32*sin(phi*4.),uv,Vector2(SCALLOP,.38))
		if i: f._idx.append_array([k,k+i,k+i+1])

func _edging(f:F,id:int) -> void:
	for s:float in [-1.,1.]:
		for k in 24:
			var x := -1.94+3.88*(k+.5)/24.
			var z := s*(.977+.188*sin(k*1.4+id))
			var p := Vector3(x,_surface(x,z),z)
			var patch := sin(4.3*x+id*3.5+s)
			if patch>-.16:
				for i in 4:
					scallop(f,p,k+i*STEP,.081+.061*absf(sin(x+i*2.3)),id+k+i)
				roots.append(p)
			if patch<.55:
				_sedge(f,p,.177+.079*absf(cos(k)),true)
				for i in 6:
					var phi := k*2.14+i*STEP
					var q := p+X.rotated(Y,phi)*.097
					q.y=_surface(q.x,q.z)
					_sedge(f,q,.092+.101*absf(cos(phi)),true)

# Keep blade tips and petioles together. The ordinary prop simplifier can
# erase a single thin seed spike while leaving its side hairs in midair.
static func intact(f:F) -> ArrayMesh:
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},F.FORM)
	return result

func _bank(f:F,id:int) -> void:
	# Roots of the sweet flag follow the low swale. Place the perennial
	# grasses on the raised shoulders and leave a break over open water.
	var pairs: int = [4,3,4,5,6,3][id]
	for i in pairs:
		var x := -1.69+(i+.15)*3.38/pairs+.09*cos(id*4.12+i)
		var z := .64*sin(2.4*x+.67)+.044*cos(id+i)
		var base := Vector3(x,_surface(x,z),z)
		roots.append(base)
		_sward(f,base,.42+.154*sin(i*1.36+id),true,id+1.47*i)
	var tufts: int = [4,6,4,3,4,6][id]
	for i in tufts:
		var x := -1.59+3.18*i/tufts+.231*sin(i*2.49+id)
		var z := -signf(sin(2.4*x+.67))*(.76+.19*cos(id+i*2.41))
		var base := Vector3(x,_surface(x,z),z)
		roots.append(base)
		_sward(f,base,.48+.14*sin(i*2.03+id),false,2.69*i,id==1)

func _site(margin:float) -> Vector3:
	var x := rng.randf_range(-HALF+margin,HALF-margin)
	var z := rng.randf_range(-RIM+margin,RIM-margin)
	return Vector3(x,_surface(x,z),z)

static func _quad(f:F,k:int,stride:int) -> void:
	f._idx.append_array(PackedInt32Array([k,k+1,k+stride,k+stride,k+1,k+stride+1]))

func _soil(f:F) -> void:
	var start := f._pos.size()
	for j in 21:
		var z := RIM*(j*.1-1.)
		for i in 33:
			var x := HALF*(i/16.-1.)
			var v := Vector3(x,_height(x,z),z)
			var shade := 1.
			for root in roots:
				shade = minf(shade,.32+.68*smoothstep(.001,.18,root.distance_squared_to(v)))
			var n := Vector3(_height(x-.03,z)-_height(x+.03,z),.06,_height(x,z-.03)-_height(x,z+.03))
			f._c = Color(1.,1.,1.,shade)
			var hollow := (1.-smoothstep(.029,.042,v.y))*smoothstep(.04,.31,minf(HALF-absf(x),RIM-absf(z)))
			f._v(v,n.normalized(),Vector2(x,z)*.45,Vector2(SOIL,hollow))
			if i and j: _quad(f,start+j*33+i-34,33)

func _rock(f:F,base:Vector3,scale:float,flat:=false) -> void:
	# Weathered cobbles with slanted upper faces, wounded shoulders and a
	# continuous round-over at the water line. Each shell has two welded poles.
	f.paint(Color("b9bbaf").darkened(rng.randf_range(.0,.27)))
	var top := f._pos.size()
	var seed_value := rng.randf_range(0.,TAU)
	var sides := 10 if scale>.061 else 6
	var start := Vector3(base.x,(0. if flat else _surface(base.x,base.z))-scale*.21,base.z)
	var tilt := Vector3(.29*cos(seed_value*3.),1.,.22*sin(seed_value)).normalized()
	var right := Vector3.RIGHT.slide(tilt).normalized()
	var across := right.cross(tilt)
	f._v(start+tilt*(scale*.81),tilt,Vector2.ZERO,Vector2(STONE,0))
	for j in 4:
		var level:float = [.69,.36,-.21,-.54][j]
		var radius:float = [.56,.92,1.,.61][j]
		for i in sides:
			var a := i*TAU/sides+seed_value+.083*j
			var radial := right*cos(a)+across*sin(a)*.78
			var fracture := .12*sin(a*3.+seed_value)+.053*sin(a*5.9+j)
			var lip := .076*cos(4.*a+seed_value)
			var p := start+scale*(radial*radius*(1.+fracture)+tilt*(level+lip))
			var normal := radial*radius+tilt*(level*1.41+lip)
			f._v(p,normal,Vector2.ZERO,Vector2(STONE,0))
			var k := top+1+j*sides+i
			var m := k+1 if i+1<sides else k+1-sides
			if j==0: f._idx.append_array([top,k,m])
			else: f._idx.append_array([k-sides,k,m,m,m-sides,k-sides])
	var bottom := f._pos.size()
	f._v(start-tilt*scale*.64,-tilt,Vector2.ZERO,Vector2(STONE,0))
	for i in sides:
		f._idx.append_array([bottom,bottom-sides+(i+1)%sides,bottom-sides+i])

static func _lamina(f:F,base:Vector3,reach:Vector3,arch:float,radius:float,ink:Color,kind:int,
		index:int,steps:int,swivel:=0.) -> void:
	var rect := Rect2(0.,0.,1.,1.)
	if kind==FERN: rect=FANS[index%FANS.size()]
	elif kind in [LEAF,LITTER,CROWN]: rect=LAMINAE[index%LAMINAE.size()]
	var right := Y.cross(reach).normalized()
	var width := 3 if kind!=CROWN else 2
	for j in steps+1:
		var t := float(j)/steps
		var rise := sin(t*PI)
		var axis := (reach+Y*(arch*PI*cos(t*PI))).normalized()
		var across := right.rotated(axis,swivel*(.36+t*.64))
		var n := axis.cross(across).normalized()
		var center := base+reach*t+Y*arch*rise
		if kind in [LEAF,FERN]:
			center += right*radius*.23*sin(index*2.71+t*2.)*t
			center -= Y*radius*t*t*t*(.23+.24*sin(float(index)))
		var breadth := radius
		if kind==SEDGE: breadth *= (.12+.88*sqrt(1.-t))*(.6+.4*sin(t*PI))
		elif kind==PETAL: breadth *= .21+.8*pow(maxf(0.,rise),.57)
		var wind := t*t
		if kind==LITTER: wind=0.
		elif kind==CROWN: wind=.64+.36*t
		elif kind==PETAL: wind=.76+.06*t
		for i in width:
			var u := float(i)/(width-1)
			var s := u*2.-1.
			var roll := (.28+.18*cos(index*4.7+t*5.)) if kind==LEAF else .22
			var point := center+across*s*breadth+n*absf(s)*breadth*rise*roll
			if kind==LEAF:
				point += n*s*breadth*.14*sin(t*7.91+index)*rise
			var uv := rect.position+rect.size*Vector2(u,1.-t)
			f._c = Color(ink,lerpf(.43,1.,t) if kind in [FERN,SEDGE,LEAF] else .93)
			var tag := kind+(.36*s if kind in [LEAF,FERN] else 0.)
			f._v(point,(n-across*s*roll-axis*.12*t).normalized(),uv,Vector2(tag,wind))
			if j and i: _quad(f,f._pos.size()-width-2,width)

func _sedge(f:F,at:Vector3,size:float,small:bool) -> void:
	var tint := Color("39673b").lerp(Color("a59850"),rng.randf()*.62)
	for k in (6 if small else 12):
		var dir := X.rotated(Y,STEP*k+rng.randf_range(-.22,.22))
		var reach := (dir*rng.randf_range(.15,.76)+Y*rng.randf_range(.19,1.12))*size
		var c := tint.lightened(rng.randf()*.14) if k>1 else Color("86703d")
		var width := rng.randf_range(.014,.032)*size
		if not small:
			_lamina(f,at-Y*.044+dir*.03,reach,size*.32,width,c,SEDGE,0,4,rng.randf_range(-.9,.9))
			continue
		var p := at-Y*.013+dir*.018
		var side := dir.cross(Y)*width*.71
		var lean := .26+.23*sin(k*4.13+at.x*17.3+at.z*16.4)
		reach+=dir*size*lean-Y*size*.18*lean
		var start := f._pos.size()
		for j in 7:
			var t := floorf(j*.5)/3.
			var axis := (reach+Y*size*1.03*cos(t*PI)).normalized()
			var wing := side.rotated(axis,t*sin(1.61*k))
			var s := (1. if j%2 else -1.) if j!=6 else .0
			var v := p+reach*t+wing*s*(1.-t*t)+Y*(size*.328*sin(t*PI))
			f._c = Color(c.lightened(.13*t),.44+.56*t)
			f._v(v,(wing.cross(axis).normalized()+side.normalized()*.37*s).normalized(),
				Vector2(.5+.5*s,1.-t),Vector2(SEDGE,t*t))
		_quad(f,start,2)
		_quad(f,start+2,2)
		f._idx.append_array(PackedInt32Array([start+4,start+5,start+6]))

func _bloom(f:F,base:Vector3,tint:Color) -> void:
	var head := base+Vector3(rng.randf_range(-.113,.113),rng.randf_range(.54,1.19),rng.randf_range(-.133,.133))
	f.paint(Color("759541"))
	var start := f._pos.size()
	f.rod(base-Y*.039,head,.006,.0035,5,false)
	for k in range(start,f._pos.size()): f._uv2[k]=Vector2(WOOD,.76*((k-start)%2))
	for j in 3:
		_lamina(f,base.lerp(head,.17+j*.22),X.rotated(Y,j*STEP)*.177+Y*.022,.059,.04,Color("b6ce95"),LEAF,j+2,3,.52)
	var r := rng.randf_range(.061,.117)
	for j in 10:
		var ray := X.rotated(Y,j*STEP)
		var turn := .13+.24*(j%3)
		_lamina(f,head,ray*r*(.85+.11*(j%3))+Y*turn*r,-r*.14,r*.26,tint.lightened(.04*(j%4)),PETAL,j,3,.41*sin(j*1.4))
	f.paint(Color("edaf4a"))
	f.pivot = Vector2(POLLEN,.76)
	f.ball(head+Y*.006,Vector3(r*.26,r*.18,r*.26),8,4)
	f.pivot = Vector2.INF

func make(id:int) -> Array:
	var f := F.new()
	var near := F.new()
	roots.clear()
	rng.seed = 9923+id
	for i in 21:
		var at := _site(.24)
		var size := rng.randf_range(.42,1.07)
		size *= .88+.15*sin(i*2.41+id*.6)
		roots.append(at)
		if i%3==0:
			_sedge(f,at,size,false)
		else:
			var fern := (i%3==1 or (id==4 and i%5==0))
			if fern:
				for k in 3:
					frond(f,at-Y*.023,i*2.31+k*STEP,size*(.67+.133*sin(i+k)),Color("537a39"))
			for j in (6 if fern else 8):
				var dir := X.rotated(Y,STEP*j+i)
				var reach := dir*size*rng.randf_range(.37,.76)+Y*size*rng.randf_range(.19,.74)
				var shade := Color("afdc8f").lerp(Color("f1fab3"),rng.randf())
				_lamina(f,at-Y*.047,reach,size*rng.randf_range(.17,.41),size*(.105 if fern else .112),
					shade,FERN if fern else LEAF,i+j,6 if fern else 5,rng.randf_range(-1.,1.))
		if i%4==0:
			for j in 3: _bloom(f,at+X.rotated(Y,j*STEP)*.093,BUD[id])
	_bank(f,id)
	# New growth is clustered around the original rosettes, with gaps
	# left open along the low, wet channel instead of a uniform green carpet.
	for i in 47:
		var at := roots[i%roots.size()]+X.rotated(Y,STEP*i)*rng.randf_range(.14,.47)
		if absf(at.x)>HALF-.19 or absf(at.z)>RIM-.18: continue
		at.y = _surface(at.x,at.z)
		if at.y<.036: continue
		var length_m := rng.randf_range(.118,.271)
		var tint := Color("e2d478").lerp(Color("88b282"),rng.randf())
		for j in 6:
			var direction := X.rotated(Y,j*STEP+i)
			var reach := (direction+rng.randf_range(.24,.77)*Y)*length_m
			_lamina(near,at-Y*.017,reach,length_m*.41,length_m*.28,tint,LEAF,j+i,3,sin(float(j)))
		if i%2: _sedge(near,at,length_m*1.36,true)
	for j in 19:
		var rock := _site(.13)
		_rock(f,rock,rng.randf_range(.062,.183))
		roots.append(rock)
		for k in 3:
			_rock(near,rock+X.rotated(Y,k*STEP)*.121,rng.randf_range(.018,.059))
	for i in 122:
		var at := _site(.08)
		_sedge(near,at,rng.randf_range(.157,.358),true)
		if i%2: continue
		_lamina(near,at+Y*.009,X.rotated(Y,STEP*i)*rng.randf_range(.079,.232),.009,.045,
			Color("ffa344"),LITTER,i/2,3,rng.randf_range(-.18,.18))
	_edging(near,id)
	_soil(f)
	return [f.mesh(),intact(near)]
