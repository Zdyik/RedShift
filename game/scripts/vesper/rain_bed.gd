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
enum { SOIL, STONE, SEDGE, FERN, LEAF, PETAL, LITTER, CROWN, WOOD, POLLEN }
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

func _site(margin:float) -> Vector3:
	var x := rng.randf_range(-HALF+margin,HALF-margin)
	var z := rng.randf_range(-RIM+margin,RIM-margin)
	return Vector3(x,_height(x,z),z)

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

func _rock(f:F,base:Vector3,scale:float) -> void:
	# Weathered cobbles with slanted upper faces, wounded shoulders and a
	# continuous round-over at the water line. Each shell has two welded poles.
	f.paint(Color("b9bbaf").darkened(rng.randf_range(.0,.27)))
	var top := f._pos.size()
	var seed_value := rng.randf_range(0.,TAU)
	var sides := 10 if scale>.061 else 6
	var start := Vector3(base.x,_height(base.x,base.z)-scale*.21,base.z)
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
			var point := center+across*s*breadth-n*(1.-absf(s))*breadth*rise*.34
			var uv := rect.position+rect.size*Vector2(u,1.-t)
			f._c = Color(ink,lerpf(.43,1.,t) if kind in [FERN,SEDGE,LEAF] else .93)
			f._v(point,(n-across*s*.34).normalized(),uv,Vector2(kind,wind))
			if j and i: _quad(f,f._pos.size()-width-2,width)

func _sedge(f:F,at:Vector3,size:float,small:bool) -> void:
	var tint := Color("39673b").lerp(Color("a59850"),rng.randf()*.62)
	for k in (6 if small else 12):
		var dir := X.rotated(Y,STEP*k+rng.randf_range(-.22,.22))
		var reach := (dir*rng.randf_range(.15,.76)+Y*rng.randf_range(.19,1.12))*size
		var c := tint.lightened(rng.randf()*.14) if k>1 else Color("86703d")
		var width := rng.randf_range(.016,.038)*size
		if not small:
			_lamina(f,at-Y*.044+dir*.03,reach,size*.32,width,c,SEDGE,0,4,rng.randf_range(-.9,.9))
			continue
		var p := at-Y*.019+dir*.022
		var side := dir.cross(Y)*width*1.37
		var start := f._pos.size()
		for j in 5:
			var t := .5*floorf(j*.5)
			var edge := side*(1. if j%2 else -1.)*(1.-t*.76) if j!=4 else Vector3.ZERO
			var v := p+reach*t+edge+Y*(size*.21*sin(t*PI))
			f._c = Color(c,.35+.65*t)
			f._v(v,(Y-dir*(1.-t)).normalized(),Vector2(j%2,1.-t),Vector2(SEDGE,t*t))
		_quad(f,start,2)
		f._idx.append_array(PackedInt32Array([start+2,start+3,start+4]))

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
			var fern := i%3==1
			for j in (10 if fern else 8):
				var dir := X.rotated(Y,STEP*j+i)
				var reach := dir*size*rng.randf_range(.37,.76)+Y*size*rng.randf_range(.19,.74)
				var shade := Color("afdc8f").lerp(Color("f1fab3"),rng.randf())
				_lamina(f,at-Y*.047,reach,size*rng.randf_range(.17,.41),size*(.13 if fern else .15),
					shade,FERN if fern else LEAF,i+j,5 if fern else 3,rng.randf_range(-1.,1.))
		if i%4==0:
			for j in 3: _bloom(f,at+X.rotated(Y,j*STEP)*.093,BUD[id])
	# New growth is clustered around the original rosettes, with gaps
	# left open along the low, wet channel instead of a uniform green carpet.
	for i in 47:
		var at := roots[i%roots.size()]+X.rotated(Y,STEP*i)*rng.randf_range(.14,.47)
		if absf(at.x)>HALF-.19 or absf(at.z)>RIM-.18: continue
		at.y = _height(at.x,at.z)
		if at.y<.036: continue
		var length_m := rng.randf_range(.094,.267)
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
	for i in 94:
		var at := _site(.08)
		_sedge(near,at,rng.randf_range(.14,.304),true)
		if i%2: continue
		_lamina(near,at+Y*.009,X.rotated(Y,STEP*i)*rng.randf_range(.079,.232),.009,.045,
			Color("ffa344"),LITTER,i/2,3,rng.randf_range(-.18,.18))
	_soil(f)
	return [f.mesh(),near.mesh()]
