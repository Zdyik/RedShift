extends RefCounted
## Local -Z is the birds' forward axis. The kite faces are in the XY plane.
## Each design shares a single surface, including its moving parts.
enum { PLAIN, VANE, FIRE, GOLD, LIGHT, PAPER, PRINT, MASK, BIRD_FACE }
enum { STILL, SILK=4, DRAGON=5 }
const Birds = preload("auspice_birds.gd")
const CloudRay = preload("cloud_ray.gd")
var photo := false
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const INK := Color("192039")
const JADE := Color("159b94")
const WHITE := Color("fff0cd")
const SUN := Color("ffc357")
const RED := Color("e13720")
const BAMBOO := Color("b58249")
var _material := ShaderMaterial.new()
var _cache := {}
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _bend := PackedVector2Array()
var _indices := PackedInt32Array()
var _motion := STILL
var _t := 0.

func _init() -> void:
	_material.shader = preload("skylife_paint.gdshader")
	_material.set_shader_parameter("kite_paper",preload("materials/artisan/kites.png"))
	_material.set_shader_parameter("bird_face",preload("materials/artisan/swallows.png"))

func mesh(kind: String) -> Mesh:
	if _cache.has(kind): return _cache[kind]
	_motion = STILL
	_t = 0.
	match kind:
		"crane","phoenix":
			_cache[kind]=Birds.build(kind,photo)
			return _cache[kind]
		"ray":
			_cache[kind]=CloudRay.build(photo)
			return _cache[kind]
		"swallow": _swallow()
		"dragon": _dragon()
		"reel": _reel()
		"stake": _stake()
		"thread": _thread()
		_: return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _bend
	arrays[Mesh.ARRAY_INDEX] = _indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	out.resource_name = "Jing_"+kind
	if kind == "thread":
		var material := ShaderMaterial.new()
		material.shader = preload("skylife_thread.gdshader")
		out.surface_set_material(0,material)
	else:
		out.surface_set_material(0,_material)
	_cache[kind] = out
	_v.clear()
	_n.clear()
	_c.clear()
	_uv.clear()
	_bend.clear()
	_indices.clear()
	return out

func _point(p: Vector3,n: Vector3,c: Color,finish: int,uv := Vector2.ZERO) -> void:
	var t := _t
	_v.append(p)
	_n.append(n.normalized())
	c.a = finish/255.
	_c.append(c)
	_uv.append(uv)
	_bend.append(Vector2(_motion,t))

func _join(k: int, d: int) -> void:
	_indices.append_array(PackedInt32Array([k,k+1,k+d,k+d,k+1,k+d+1]))

func _paper_piece(a: Vector3,b: Vector3,c: Vector3,ua: Vector2,ub: Vector2,uc: Vector2) -> void:
	var n := (b-a).cross(c-a).normalized()
	var k := _v.size()
	_point(a,n,Color.WHITE,PRINT,ua)
	_point(b,n,Color.WHITE,PRINT,ub)
	_point(c,n,Color.WHITE,PRINT,uc)
	_indices.append_array(PackedInt32Array([k,k+2,k+1]))

func _rod(a: Vector3,b: Vector3,r: float,q: float,shade: Color,finish := PLAIN,n := 7) -> void:
	var axis := (b-a).normalized()
	var side := axis.cross(Y if absf(axis.y)<.93 else X).normalized()
	var across := axis.cross(side)
	for i in n+1:
		var angle := TAU*i/n
		var d := side*cos(angle)+across*sin(angle)
		if i<n: _join(_v.size(),2)
		_point(a+d*r,d,shade,finish)
		var start := _t
		# Match both ends of a moving segment to the neighbouring stations.
		if _motion == DRAGON: _t += .1
		_point(b+d*q,d,shade,finish)
		_t = start

func _orb(p: Vector3,size: Vector3,shade: Color,finish := PLAIN,steps := 10) -> void:
	var rows := steps >> 1
	for j in rows+1:
		var a := PI*j/rows
		for i in steps+1:
			var f := TAU*i/steps
			var d := Vector3(sin(a)*cos(f),sin(a)*sin(f),cos(a))
			if i<steps and j<rows: _join(_v.size(),steps+1)
			_point(p+size*d,d/size,shade,finish)

# A curved feather with a raised keel, a separate vane on either side,
# and its own light-catching secondary colour near the tip.
# A shallow camber on each pasted disc. The face fills its own cell. The
# train is cut from the patterned paper at a different angle at each joint.
func _roundel(p: Vector3, radius: float, piece := -1, bird := false) -> void:
	var face := piece < 0
	var slices := 40 if face else 20
	var rows := 5 if face else 2
	var rise := radius*(.267 if face else .16)
	# The painted rim is slightly above centre on the paper, with
	# unprinted corners outside its radius. Hide the cut under the hoop.
	var cut := Vector2(.5,.484) if face else Vector2(.5,.5)
	if not face: cut += Vector2(.174,.0).rotated(2.18*piece)
	var finish := MASK if face else PRINT
	if bird:
		cut = Vector2(.5,.5)
		finish = BIRD_FACE
	var centre := _v.size()
	_point(p+Z*rise,Z,Color.WHITE,finish,cut)
	for row in range(1,rows+1):
		var u := float(row)/rows
		for j in slices+1:
			var a := TAU*j/slices
			var d := Vector3(cos(a),sin(a),0)
			var k := _v.size()
			var st := Vector2(d.x,-d.y)*u
			st = st*(.49 if bird else .468) if face else st.rotated(piece*.73)*.302
			_point(p+d*(u*radius)+Z*(rise*(1.-u*u)),Z+d*(2.*u*rise/radius),Color.WHITE,finish,cut+st)
			if j>=slices: continue
			if row==1: _indices.append_array(PackedInt32Array([centre,k+1,k]))
			if row<rows: _join(k,slices+1)
	if face:
		for j in slices:
			_rod(p+X.rotated(Z,TAU*j/slices)*radius,p+X.rotated(Z,TAU*(j+1)/slices)*radius,.013,.013,BAMBOO,PLAIN,5)

func _ribbon(start: Vector3, side: float, shade: Color) -> void:
	_motion = SILK
	var knots := []
	for i in 22:
		var f := i/21.
		_t = f
		var p := start+Vector3(side*(.24*f+.103*sin(f*6.2)),-f*1.62,-.73*f)
		var w := .041-.014*f
		if i<21: _join(_v.size(),2)
		_point(p-X*w,Z,shade,PAPER)
		_point(p+X*w,Z,shade,PAPER)
		if i in [5,12,19]: knots.append([p,f])
	# The strip's indices require contiguous pairs even at each bow.
	for knot in knots:
		var p: Vector3 = knot[0]
		_t = knot[1]
		for s: float in [-1.,1.]:
			var a := p+X*s*.15-Z*.04
			_paper_piece(p,a-Y*.079,a+Y*.079,Vector2(.13,.42),Vector2(.41,.55),Vector2(.41,.31))
		_orb(p,Vector3(.044,.021,.026),BAMBOO,PLAIN,6)
	_motion = STILL
	_t = 0.

func _swallow() -> void:
	# Mirror one print across the spine. Both wing surfaces bow under
	# pressure but remain attached to the straight leading bamboo spar.
	const COLS := 12
	const ROWS := 7
	var a := Vector3(0,.53,.04)
	var chest := Vector3(0,-.414,.073)
	for s: float in [-1.,1.]:
		var b := Vector3(s*.23,-.26,.019)
		var c := Vector3(s*1.36,.68,-.24)
		var d := Vector3(s*1.05,-.011,-.084)
		for j in ROWS+1:
			var v := float(j)/ROWS
			for i in COLS+1:
				var u := float(i)/COLS
				var pull := .072*sin(PI*u)
				var sag := Y*v+Z*.82*sin(PI*v)
				var p := a.lerp(c,u).lerp(b.lerp(d,u),v)-sag*pull
				var du := (c-a).lerp(d-b,v)-sag*(.072*PI*cos(PI*u))
				var dv := b.lerp(d,u)-a.lerp(c,u)-pull*(Y+Z*.82*PI*cos(PI*v))
				if i<COLS and j<ROWS: _join(_v.size(),COLS+1)
				_point(p,dv.cross(du)*s,Color.WHITE,PRINT,Vector2(u,.016+.968*v))
		var fork := Vector3(.63*s,-.91,-.066)
		_paper_piece(a,b,chest,Vector2(.18,.07),Vector2(.40,.74),Vector2(.18,.95))
		_paper_piece(chest,b,fork,Vector2(.18,.95),Vector2(.40,.74),Vector2(.87,.93))
		_rod(a,c,.017,.011,BAMBOO)
		_rod(b,fork,.015,.011,BAMBOO)
		var prior := b
		for i in range(1,COLS+1):
			var u := float(i)/COLS
			var edge := b.lerp(d,u)-Y*(.072*sin(PI*u))
			_rod(prior,edge,.008,.008,BAMBOO,PLAIN,5)
			prior = edge
		_rod(a+Z*.14,c.lerp(a,.48),.007,.007,WHITE)
		_ribbon(fork,s,RED if s>0 else JADE)
	_rod(chest,Y*.73+Z*.04,.019,.012,BAMBOO)
	# A bowed paper medallion is bound to the same central spar as the wings.
	_roundel(Vector3(0,.514,.139),.213,-1,true)

func _dragon() -> void:
	_roundel(Vector3.ZERO,.61)
	_rod(-X*.61,X*.61,.018,.018,BAMBOO)
	_rod(-Y*.61,Y*.61,.014,.014,BAMBOO)
	for s: float in [-1.,1.]:
		var d := X*s
		# Narrow folded cheek fins sit behind the painted dragon mask.
		for j in 5:
			var a := d*.46+Y*(.41-.162*j)-Z*.017
			var v := .1+j*.16
			_paper_piece(a,a-Y*.18,a+d*(.51-.05*j)+Y*.23-Z*.14,
					Vector2(.1,v),Vector2(.1,v+.16),Vector2(.92,v-.08))
		var brow := d*.27+Y*.486
		_rod(brow,brow+Y*.324+d*.27,.062,.015,BAMBOO)
		_rod(brow+Y*.205+d*.17,brow+Y*.37+d*.08,.04,.009,BAMBOO)
		_ribbon(d*.53-Y*.054,s,JADE)
	_motion = DRAGON
	for i in 11:
		_t = i*.1
		var p := Vector3(0,-.65-i*.46,-.065-.31*i)
		var radius := .256-.012*i
		_roundel(p,radius,i)
		for s: float in [-1.,1.]:
			var d := X*s
			var root := p+d*radius*.77
			var tip := p+d*.57+Y*.136
			var joint := p+d*.43-Y*.134
			var v := .15+.051*i
			_paper_piece(root,tip,joint,Vector2(.1,v),Vector2(.86,v-.11),Vector2(.61,v+.24))
			_paper_piece(joint,tip,p+d*.69-Y*.176,Vector2(.61,v+.24),Vector2(.86,v-.11),Vector2(.97,v+.29))
		if i<10: _rod(p,p+Vector3(0,-.46,-.31),.024,.024,BAMBOO)

func _reel() -> void:
	_rod(-X*.15,X*.15,.013,.013,INK)
	_rod(-X*.062,X*.062,.045,.045,WHITE)
	for s: float in [-1.,1.]:
		_rod(s*X*.061,s*X*.078,.072,.072,RED)
		_rod(s*X*.078,s*X*.083,.072,.012,SUN,GOLD)

func _stake() -> void:
	_rod(-Y*.12,Y*1.21,.054,.039,Color("805031"))
	_rod(Y*1.16,Y*1.25,.061,.032,RED)
	_orb(Y*1.28,Vector3.ONE*.055,SUN,GOLD)

func _thread() -> void:
	for i in 18:
		var y := i/17.
		if i<17: _join(_v.size(),2)
		_point(Vector3(-1,y,0),Z,WHITE,PLAIN)
		_point(Vector3(1,y,0),Z,WHITE,PLAIN)
