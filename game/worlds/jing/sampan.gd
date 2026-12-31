extends RefCounted
## A river ferry. Waterline at zero, bow faces local +Z.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
enum { HULL, WOOD, RIM, LACQUER, BAMBOO, WEAVE, REED, GILT, SILK, ROPE }
const TONES := ["302826","79503b","b08353","86281e","5d4630",
	"272f31","715637","c99e51","fc3917","ba945a"]
var _mesh: ArrayMesh
var material := ShaderMaterial.new()
var photo := false
var _moving := false
var _lamp_seats := PackedVector4Array()
const Outfit = preload("sampan_outfit.gd")
var _paint := PackedColorArray()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _t := PackedVector2Array()
var _c := PackedColorArray()
var _ix := PackedInt32Array()

func mesh() -> Mesh:
	if _mesh: return _mesh
	for i in TONES.size():
		var swatch := Color(TONES[i])
		swatch.a = i/255.
		_paint.append(swatch)
	_hull()
	_canopy()
	_gear()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _v
	data[Mesh.ARRAY_NORMAL] = _n
	data[Mesh.ARRAY_COLOR] = _c
	data[Mesh.ARRAY_TEX_UV] = _t
	data[Mesh.ARRAY_INDEX] = _ix
	_mesh = Outfit.deck(_moving) if photo else ArrayMesh.new()
	if photo: _mesh.set_meta(&"jing_shades",_lamp_seats)
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	material.shader = preload("res://worlds/jing/sampan.gdshader")
	if photo:
		material.set_shader_parameter("photo",true)
		material.set_shader_parameter("planks",load("res://worlds/jing/materials/weathered_planks_diff_2k.jpg"))
		material.set_shader_parameter("grain_rough",load("res://worlds/jing/materials/weathered_planks_rough_2k.jpg"))
		material.set_shader_parameter("rush",preload("materials/artisan/rush.png"))
		material.set_shader_parameter("lamp_paper",preload("materials/artisan/lamps.png"))
		material.set_shader_parameter("underway",_moving)
		material.set_shader_parameter("flake",preload("materials/wear/wood_peeling_paint_weathered_mask_1k.jpg"))
	_mesh.surface_set_material(_mesh.get_surface_count()-1,material)
	_v.clear()
	_n.clear()
	_t.clear()
	_c.clear()
	_ix.clear()
	return _mesh

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,kind: int) -> void:
	var k := _v.size()
	var n := (c-a).cross(d-b).normalized()
	for j in 4:
		_c.append(_paint[kind])
		_n.append(n)
	var w := a.distance_to(b)
	var h := a.distance_to(d)
	_t.append_array(PackedVector2Array([Vector2.ZERO,Vector2(w,0),Vector2(w,h),Vector2(0,h)]))
	_v.append_array(PackedVector3Array([a,b,c,d]))
	_ix.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))

func _beam(a: Vector3,b: Vector3,w: float,h: float,kind: int) -> void:
	var d := (b-a).normalized()
	var r := d.cross(Y if absf(d.y)<.92 else X).normalized()
	var u := d.cross(r)*h*.5
	r *= w*.5
	_quad(a-u-r,b-u-r,b-u+r,a-u+r,kind)
	_quad(a-u+r,b-u+r,b+u+r,a+u+r,kind)
	_quad(a+u+r,b+u+r,b+u-r,a+u-r,kind)
	_quad(a+u-r,b+u-r,b-u-r,a-u-r,kind)
	_quad(a-u-r,a-u+r,a+u+r,a+u-r,kind)
	_quad(b-u+r,b-u-r,b+u-r,b+u+r,kind)

func _hull() -> void:
	for i in 20:
		var a := (i-10)*.4
		var b := a+.4
		var wa := 1.19-.96*pow(absf(a)*.25,2.8)
		var wb := 1.19-.96*pow(absf(b)*.25,2.8)
		var ya := .47+.39*pow(absf(a)*.25,3.)
		var yb := .47+.39*pow(absf(b)*.25,3.)
		var da := wa*lerpf(.86,1.,.37/(ya+.12))
		var db := wb*lerpf(.86,1.,.37/(yb+.12))
		_quad(Vector3(-da,.25,a),Vector3(da,.25,a),Vector3(db,.25,b),Vector3(-db,.25,b),WOOD)
		# Taper the keel back to the existing bow and transom. The outer
		# planks meet the exact lower chine of the sides on each station.
		var depth_a := .113*(1.-pow(absf(a)*.25,2.))
		var depth_b := .113*(1.-pow(absf(b)*.25,2.))
		var keel_a := Vector3(0.,-.41-depth_a,a)
		var keel_b := Vector3(0.,-.41-depth_b,b)
		_quad(Vector3(-wa*.54,-.41,a),keel_a,keel_b,Vector3(-wb*.54,-.41,b),HULL)
		_quad(keel_a,Vector3(wa*.54,-.41,a),Vector3(wb*.54,-.41,b),keel_b,HULL)
		if photo: _beam(keel_a,keel_b,.088,.069,HULL)
		for s in [-1.,1.]:
			var p := Vector3(s*wa,ya,a)
			var q := Vector3(s*wb,yb,b)
			var l := Vector3(s*wa*.86,-.12,a)
			var r := Vector3(s*wb*.86,-.12,b)
			_quad(p,q,r,l,HULL)
			_quad(l,r,Vector3(s*wb*.54,-.41,b),Vector3(s*wa*.54,-.41,a),HULL)
			_beam(p,q,.102,.079,RIM)
			_beam(p-Y*.085,q-Y*.085,.064,.084,LACQUER)
			_beam(p-Y*.151,q-Y*.151,.032,.026,GILT)
	for s in [-1.,1.]:
		var end: Vector3 = Z*s*4.
		_quad(end-X*.23+Y*.86,end+X*.23+Y*.86,end+X*.124-Y*.41,end-X*.124-Y*.41,HULL)
		_beam(end-X*.33+Y*.86,end+X*.33+Y*.86,.136,.12,RIM)
		for t in [1.58,2.46]:
			_beam(Z*s*t-X*.89+Y*.46,Z*s*t+X*.89+Y*.46,.32,.11,WOOD)
			if photo:
				for side in [-1.,1.]:
					var foot := Vector3(.773*side,.248,s*t)
					_beam(foot,foot+Y*.16,.225,.086,WOOD)
		var cap: Vector3 = Z*s*3.
		if photo:
			for i in 4:
				var a: Vector3 = Z*s*(2.71+i*.159)
				var w := .751-i*.041
				_beam(a+Z*s*.0795-X*w+Y*.632,a+Z*s*.0795+X*w+Y*.632,.153,.079,WOOD)
			var lip: Vector3 = Z*s*3.346+Y*.665
			_quad(lip-X*.603,lip+X*.603,end+X*.23+Y*.84,end-X*.23+Y*.84,WOOD)
			for x in [-1.,1.]:
				_beam(cap+X*x*.49+Y*.25,cap+X*x*.49+Y*.61,.084,.36,WOOD)
		else:
			_quad(cap-X*.752+Y*.552,cap+X*.752+Y*.552,end+X*.23+Y*.84,end-X*.23+Y*.84,WOOD)

func _hoop(angle: float) -> Vector3:
	return Vector3(1.07*cos(angle),.49+1.43*sin(angle),0)

func _canopy() -> void:
	# Three overlapped rain hoods and bamboo hoops, with a narrow
	# ventilating gap where the outer hoods tuck under the middle.
	var steps := 24 if photo else 18
	# Measure along the ellipse so the rushes keep their width past
	# the shoulders. Four mats per hood meet under longitudinal battens.
	var arc := PackedFloat32Array([0.])
	for i in steps:
		arc.append(arc[i]+_hoop(i*PI/steps).distance_to(_hoop((i+1)*PI/steps)))
	for i in steps:
		var a := _hoop(i*PI/steps)
		var b := _hoop((i+1)*PI/steps)
		for j in range(-1,2):
			var z := j*1.08-.27
			var offset := Y*(.065 if j==0 else .0)
			var half := .629 if photo && j==0 else .532
			var l := Z*(z-half)+offset
			var r := Z*(z+half)+offset
			_quad(a+l,a+r,b+r,b+l,WEAVE)
			if photo:
				var start := 2.*(j+1)
				var section := floori(i/6.)
				var first := section*6
				for corner in 4:
					var ix := _t.size()-4+corner
					var row := i+int(corner>=2)
					var angle := row*PI/steps
					var along := (arc[row]-arc[first])/(arc[first+6]-arc[first])
					_t[ix] = Vector2(start+(1. if corner==1 or corner==2 else 0.),section*2.+along)
					_n[ix] = Vector3(cos(angle)/1.07,sin(angle)/1.43,0.).normalized()
				if i>0 and i==first:
					_beam(a+l,a+r,.033,.031,BAMBOO)
			for pos in [l,r]:
				_beam(a+pos,b+pos,.049,.058,BAMBOO)
			_beam(a+Z*z+offset,b+Z*z+offset,.026,.019,REED)
	for s in [-1.,1.]:
		var p := Vector3(1.065*s,.53,-1.91)
		_beam(p,p+Z*3.29,.111,.097,LACQUER)
		_beam(p+Y*.063,p+Y*.063+Z*3.29,.094,.024,GILT)

func _ring(at: Vector3, height: float, lo: float, hi: float, kind: int) -> void:
	var v := X
	var count := 20 if photo else 12
	for i in count:
		var w := X.rotated(Y,(i+1)*TAU/count)
		_quad(at+v*lo,at+w*lo,at+w*hi+Y*height,at+v*hi+Y*height,kind)
		if photo:
			var slope := Y*((lo-hi)/height)
			_n[-4]=(v+slope).normalized()
			_n[-3]=(w+slope).normalized()
			_n[-2]=_n[-3]
			_n[-1]=_n[-4]
		v = w

func _lantern(lamp: Vector3) -> void:
	const SIDES := 24
	_lamp_seats.append(Vector4(lamp.x,lamp.y+.201,lamp.z,.207))
	var profile: Array[Vector2] = [Vector2(.112,.04),Vector2(.168,.065),Vector2(.195,.106),
		Vector2(.207,.207),Vector2(.196,.303),Vector2(.167,.368),Vector2(.114,.406)]
	# Face the paper join towards the hood. Both ends read upright from
	# outside the boat, and the posts and rings keep their own material.
	var seam := signf(lamp.z)*PI*.5
	for i in profile.size():
		var tangent := profile[mini(i+1,profile.size()-1)]-profile[maxi(0,i-1)]
		var v := (profile[-1].y-profile[i].y)/(profile[-1].y-profile[0].y)
		for j in SIDES+1:
			var u := float(j)/SIDES
			var radial := X.rotated(Y,seam+TAU*u)
			var k := _v.size()
			_v.append(lamp+radial*profile[i].x+Y*profile[i].y)
			_n.append((radial*tangent.y-Y*tangent.x).normalized())
			_t.append(Vector2(u,v))
			_c.append(_paint[SILK])
			if i and j:
				var a := k-SIDES-2
				_ix.append_array(PackedInt32Array([a,k,a+1,a,k-1,k]))

func _gear() -> void:
	for s in [-1.,1.]:
		var p := Vector3(s*.67,.43,s*2.42)
		var inward: Vector3 = X*-s
		_beam(p,p+Y*1.47,.067,.066,BAMBOO)
		_beam(p+Y*1.4-inward*.13,p+Y*1.4+inward*.65,.068,.074,LACQUER)
		var lamp := p+inward*.45+Y*.81
		_ring(lamp+Y*.44,.16,.014,.014,GILT)
		_ring(lamp+Y*.4,.061,.139,.091,BAMBOO)
		if photo:
			_lantern(lamp)
		else:
			_ring(lamp+Y*.308,.098,.196,.114,SILK)
			_ring(lamp+Y*.102,.206,.196,.196,SILK)
			_ring(lamp+Y*.04,.062,.112,.196,SILK)
		_ring(lamp,.049,.099,.123,GILT)
		_ring(lamp-Y*.19,.19,.036,.014,LACQUER)
		# Hitches, a loose coil, then a line under tension into the river.
		var post := Vector3(0,.69,s*3.71)
		_beam(post,post+Y*.4,.087,.094,BAMBOO)
		var prev := post+X*.093+Y*.211
		for j in 26:
			var q := post+X.rotated(Y,j*.59)*.093+Y*(.211-.0023*j)
			if j>0: _beam(prev,q,.024,.024,ROPE)
			prev = q
		for i in range(1,9):
			var t := i/8.
			var q: Vector3 = post+Y*(.161-1.15*t*t)+Z*(s*t*1.6)+inward*t*1.02
			_beam(prev,q,.027,.025,ROPE)
			prev = q
	if photo: return # The rounded oar shares the fittings' material and LOD.
	_beam(Outfit.PIVOT-Y*.232,Outfit.PIVOT,.085,.095,GILT)
	if _moving: return
	var hand := Outfit.HANDLE
	var tip := Outfit.TIP
	var blade := hand.lerp(tip,Outfit.BLADE_START)
	_beam(hand,blade,.068,.065,RIM)
	_beam(blade,tip,.224,.054,WOOD)
	_beam(hand,hand.lerp(tip,.118),.079,.078,ROPE)
