extends RefCounted
## Cold upland firs and the estuary's deciduous woodland. A tile only holds
## transforms. Each prototype, cutout atlas and bark sample is shared.
const Y := Vector3.UP
const X := Vector3.RIGHT
const TURN := 2.39996323
const BARK := Color("695849")

# Reuse the project's individual leaf, sedge and reed drawings. Reserve the
# unused blossom tile for the woody tracery of trees that have shed their leaves.
class Sprays extends "res://worlds/jing/flora_sprays.gd":
	func _spray(tile: int) -> void:
		if tile != BLOSSOM:
			super._spray(tile)
			return
		_fork(Vector2(128,251),Vector2(1,-77),4)

	func _fork(start: Vector2, arm: Vector2, rank: int) -> void:
		var tip := start+arm
		var bend := start+arm.rotated(_rand(-.17,.17))*.52
		var ink := Color(.55,1.,0.)
		_stroke(start,bend,.8*rank,ink)
		_stroke(bend,tip,.58*rank,ink)
		if rank <= 0: return
		_fork(tip,arm.rotated(_rand(-.26,.26))*.71,rank-1)
		for s: float in [-1.,1.]:
			var p := bend.lerp(tip,_rand(.08,.98))
			_fork(p,arm.rotated(s*_rand(.52,1.08))*_rand(.49,.84),rank-1)

var materials := ShaderMaterial.new()
var cache := {}
var level: int
var variant: int
var v := PackedVector3Array()
var n := PackedVector3Array()
var colour := PackedColorArray()
var tex := PackedVector2Array()
var mode := PackedVector2Array()
var triangles := PackedInt32Array()

func mesh(kind: String, style: int, lod: int) -> Mesh:
	level = clampi(lod,0,2)
	variant = posmod(style,3)
	var key := "%s_%d_%d" % [kind,variant,level]
	if cache.has(key): return cache[key]
	if not materials.shader:
		materials.shader = preload("woodland.gdshader")
		materials.set_shader_parameter("bark",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
		materials.set_shader_parameter("bark_n",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
		materials.set_shader_parameter("bark_r",preload("res://assets/surfaces/bark_willow_rough_1k.jpg"))
		materials.set_shader_parameter("sprays",Sprays.new().build())
	match kind:
		"pine": _fir()
		"maple", "willow": _broadleaf(kind=="willow")
		"shrub", "reeds", "grass": _heath(kind)
		"rock": _scree()
		"litter": _litter()
		_: return null
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = v
	data[Mesh.ARRAY_NORMAL] = n
	data[Mesh.ARRAY_COLOR] = colour
	data[Mesh.ARRAY_TEX_UV] = tex
	data[Mesh.ARRAY_TEX_UV2] = mode
	data[Mesh.ARRAY_INDEX] = triangles
	var tree := ArrayMesh.new()
	tree.resource_name = key
	tree.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	tree.surface_set_material(0,materials)
	cache[key] = tree
	v.clear()
	n.clear()
	colour.clear()
	tex.clear()
	mode.clear()
	triangles.clear()
	return tree

func _axis(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

func _point(pos: Vector3, normal: Vector3, c: Color, uv: Vector2, kind: float, wind := 0.) -> void:
	v.append(pos)
	n.append(normal.normalized())
	colour.append(c)
	tex.append(uv)
	mode.append(Vector2(kind,wind))

func _quad(i: int, stride: int) -> void:
	triangles.append_array(PackedInt32Array([i,i+stride,i+1, i+1,i+stride,i+stride+1]))

func _wood(path: PackedVector3Array, width: float, tip: float, sides: int) -> void:
	var u := X
	var dist := 0.
	for j in path.size():
		var axis := (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		if absf(u.dot(axis)) > .97: u = Vector3.BACK if absf(axis.z)<.93 else Y
		u = u.slide(axis).normalized()
		var across := axis.cross(u)
		if j > 0: dist += path[j].distance_to(path[j-1])
		var ratio := j/float(path.size()-1)
		var r := lerpf(width,tip,ratio)
		if j == 0 and width > .21: r *= 1.58
		for i in sides+1:
			var a := TAU*i/sides
			var normal := u*cos(a)+across*sin(a)
			if i<sides and j+1<path.size(): _quad(v.size(),sides+1)
			_point(path[j]+normal*r*(1.+.052*sin(a*3.+ratio)),normal,
				BARK.darkened(.21*(1.-ratio)),Vector2(a*width,dist)*.77,0.)

# The cards follow each branch in three dimensions, including the drape on
# descending fir limbs. Normals are softened radially to hide their edges.
func _sprig(tile: int, p: Vector3, d: Vector3, width: Vector3, c: Color, wind := .86) -> void:
	var u := Vector2(tile%4,tile>>2)
	var base := .004 if tile == Sprays.WILLOW else .996
	var tip := 1.-base
	var axis := width.normalized()
	var normal := Y*.96+d.normalized()*.43
	if tile == Sprays.WILLOW: normal = Y*.52+axis.cross(Y)*.11
	var kind := 2. if tile==Sprays.MAPLE else 1.
	_quad(v.size(),2)
	_point(p-width,normal-axis*.36,c.darkened(.36),u+Vector2(.004,base),kind)
	_point(p+width,normal+axis*.36,c.darkened(.36),u+Vector2(.996,base),kind)
	_point(p+d-width,normal-axis*.36,c,u+Vector2(.004,tip),kind,wind)
	_point(p+d+width,normal+axis*.36,c,u+Vector2(.996,tip),kind,wind)

func _fir() -> void:
	var h: float = [13.4,15.3,11.7][variant]
	var base: float = [1.38,2.1,2.94][variant]
	var reach: float = [2.87,2.58,3.1][variant]
	var needle: Color = [Color("395348"),Color("445849"),Color("475748")][variant]
	var rake := _axis(variant*2.13)*(.15+.24*variant)
	var stem := PackedVector3Array()
	var segments: int = [8,3,1][level]
	for i in segments+1:
		var t := i/float(segments)
		stem.append(rake*t*t + Y*lerpf(-.63,h,t))
	_wood(stem,.262,.018,[9,5,3][level])
	if level==0:
		for i in 7:
			var axis := _axis(i*TURN)
			_wood([Y*.66,axis*.34+Y*.23,axis*.78-Y*.15],.118,.018,4)
		for i in 9:
			var d := _axis(i*TURN+variant)
			var p := Y*(base*.55+i*.24)
			_wood([p,p+d*(.41+.14*sin(i))-Y*.14],.036,.009,3)
	var layers: int = [15,9,6][level]
	var count: int = [6,4,2][level]
	for j in layers:
		var t := j/float(layers)
		var y := lerpf(base+1.28,h-.09,t)
		var depth := pow(1.-t,.71)
		var size := (.14+reach*depth)*(1.+.084*sin(j*2.71))
		for i in count:
			var a := j*TURN+i*TAU/count+.21*sin(7.*i+j*.8)+variant
			var arm := _axis(a)
			var side := Y.cross(arm)
			var length := size*(1.+.16*sin(i*5.41+j*3.2))
			var p := Y*(y+.22*sin(i*5.+j))+rake*pow(y/h,2.)
			var drop := .49+depth*(.56+.25*sin(i*2.+j))
			var d := arm*length -Y*drop
			var tone := needle.darkened(.19*depth+.079*sin(a+j))
			if level==2:
				_sprig(Sprays.PINE,p-Y*(drop+.69),Y*(h*.27),arm*size*1.28,tone)
				continue
			if level==0 and i%3 == 0 and j<10:
				_wood([p,p+d*.72],.047*depth,.009,3)
			var span := length*(.44 if level==0 else .65)+.19
			_sprig(Sprays.PINE,p,d,side*span,tone)
			_sprig(Sprays.PINE,p+d*.15,d*.92+Y*.18,side*.11+Y*(span*.66),tone.lightened(.035))
			if level==0 and j<10:
				_sprig(Sprays.PINE,p+d*.38,arm*(length*.45)-Y*(drop*.93),side*span*.81,tone.darkened(.15))
	if level<2:
		for j in 4:
			_sprig(Sprays.PINE,rake+Y*(h-1.45),Y*1.92,_axis(j*PI*.25)*.6,needle)

func _broadleaf(wet: bool) -> void:
	var h := (7.8 if wet else 9.25)+.55*variant
	var leaf: Color = [Color("845737"),Color("71643d"),Color("644f3b")][variant]
	if wet: leaf = Color("5a644e")
	var tilt := _axis(.7+variant*2.4)*(.25+.13*variant)
	var path := PackedVector3Array()
	for i in 7:
		var t := i/6.
		path.append(Y*lerpf(-.67,h-.45,t)+tilt*t+_axis(i*4.3)*(.06+.32*t))
	if level>0: _wood([path[0],path[3],path[6]],.289,.07,3)
	else: _wood(path,.31,.058,9 if level==0 else 4)
	if level==0:
		for j in 7:
			var dir := _axis(j*TURN)
			_wood([path[1],dir*.39+Y*.17,dir*.82-Y*.17],.139,.029,4)
	var branches := 11 if level<2 else 6
	for i in branches:
		var t := i/float(branches)
		var a := TURN*i+.48*sin(i*2.65)+variant
		var d := _axis(a)
		var side := Y.cross(d)
		var index := 1.93+3.47*t
		var p := path[int(index)].lerp(path[int(index)+1],fmod(index,1.))
		var span := (2.6+cos(2.04*i)*.44)*(1.-.58*t)
		var bend := p+d*span*.51+side*.22+Y*(.94+.32*sin(i))
		var end := p+d*span+Y*(1.41+.64*t+sin(4.3*i)*.41)
		if level==0: _wood([p,bend,end],.13-.05*t,.037,4)
		elif level==1: _wood([p,end],.13-.05*t,.037,3)
		var tip := end+Y*.35+d*.31
		var colour_tip := leaf.darkened(.17*(1.-t)+.1*sin(i*4.1))
		if level==0:
			for s: float in [-1.,1.]:
				var v2 := bend.lerp(end,.48)+side*s*(.8+.35*cos(a))+Y*(.84+s*.32)
				_wood([bend,v2],.071,.014,3)
				_sprig(Sprays.BLOSSOM,v2-Y*.1,Y*1.19+d*.29,side*.68,BARK)
				_sprig(Sprays.LEAF if wet else Sprays.MAPLE,v2-Y*.27,Y*1.21+side*s*.52,d*.69,colour_tip)
			_sprig(Sprays.BLOSSOM,end-Y*.27,Y*1.92+d*.56,side*1.12,BARK)
		var fans: int = [8,3,2][level]
		for j in fans:
			var outward := _axis(a+TURN*j)
			var radius: float = [1.24,1.86,2.69][level]
			var height := radius*(.97+.37*cos(j+1.2*i))
			var root := tip-outward*.39-Y*radius*.59
			_sprig(Sprays.LEAF if wet else Sprays.MAPLE,root,Y*height+outward*radius,Y.cross(outward)*radius*.85,colour_tip)
		if wet:
			for j: int in [5,1,0][level]:
				var offset := side*(j-2)*.41 if level == 0 else Vector3.ZERO
				var root := tip+offset+d*.55
				_sprig(Sprays.WILLOW,root,d*.17-Y*minf(root.y-.41,3.45+.7*sin(j+a)),side*(.51 if level==0 else 1.44),leaf,2.1)

func _heath(kind: String) -> void:
	var shrub := kind == "shrub"
	var rush := kind == "reeds"
	var count := (10 if shrub else (6 if rush else 4)) if level==0 else 3
	var tint := Color("69694e") if shrub else (Color("93825a") if rush else Color("847951"))
	for i in count:
		var d := _axis(i*TURN+variant)
		var w := Y.cross(d)
		var p := d*(.14+.18*sin(i*3.03+variant))-Y*.06
		var h := (1.+.33*sin(i*2.1+variant))*(.79 if shrub else (1.04 if rush else .41))
		var tile := Sprays.LEAF if shrub else Sprays.TURF
		var c := tint.darkened(.22+.12*sin(i*4.1))
		_sprig(tile,p,Y*h+d*h*.56,w*(.63 if shrub else .47),c,.54)
		if rush and i%2==0: _sprig(Sprays.PLUME,p,Y*h*1.44+d*.14,w*.31,tint,.83)

func _litter() -> void:
	# Windfall branches sit among small angular chips. A single prototype
	# serves a whole ground patch and turns with its slope.
	var fork := Vector3(-.041,.034,.061)
	_wood([Vector3(-.23,.008,-.11),fork,Vector3(.24,.011,.137)],.021,.009,5)
	_wood([fork,Vector3(.104,.014,-.086)],.012,.004,4)
	for i in 6:
		var base := _axis(i*TURN)*(.062+i*.041)
		var radius := .052+.029*sin(variant+i*1.7)
		for j in 3:
			for k in 6:
				var rim := _axis(k*TAU*.2+i)
				var p := rim*radius*(.82 if j==0 else (1. if j==1 else .001))
				p.x *= 1.37
				p.y = radius*(-.29 if j==0 else (.24+.075*rim.x if j==1 else .49))
				if j<2 and k<5: _quad(v.size(),6)
				_point(base+p,(rim+Y*float(j*j)).normalized(),Color("776d63").darkened(.23*(2-j)),Vector2.ZERO,3.)

func _scree() -> void:
	var steps: int = [10,7,5][level]
	for slab in (3 if level==0 else 1):
		var centre := _axis(slab*TURN+variant)*(0. if slab==0 else .86)
		var scale := 1. if slab==0 else .48
		for j in 4:
			for k in steps+1:
				var a := k*TAU/steps
				var span: float = [1.02,.99,.78,.001][j]
				var h: float = [-.4,.32,1.06,1.19][j]
				var p := _axis(a)*span*(1.+.21*sin(a*4.+variant))
				p.z *= .79
				p += Y*(h+.18*p.x+.09*p.z)+X*h*.16
				var normal := _axis(a)*span+Y*(.12+j*j*.18)
				if j<3 and k<steps: _quad(v.size(),steps+1)
				_point(centre+p*scale,normal,Color("777168").darkened(.13*(3-j)),Vector2(a,h),3.)
