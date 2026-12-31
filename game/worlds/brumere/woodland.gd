extends RefCounted
## Cold upland firs and the estuary's deciduous woodland. A tile only holds
## transforms. Each prototype, cutout atlas and bark sample is shared.
const Crown = preload("canopy_detail.gd")
const Species = preload("forest_species.gd")
const Meadow = preload("understory.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const TURN := 2.39996323
const BARK := Color("695849")

# Only dead twigs use painted line coverage. Living tufts and plumes
# use grass_medium_01, with a short range for the individual leaf geometry.
class Sprays extends "res://worlds/jing/flora_sprays.gd":
	func build(_photo:=false) -> ImageTexture:
		_rng.seed=720184
		_sheet=Image.create_empty(TILE,TILE,false,Image.FORMAT_RGBA8)
		_fork(Vector2(128,251),Vector2(1,-77),4)
		_sheet.generate_mipmaps()
		return ImageTexture.create_from_image(_sheet)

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
var rushes := ShaderMaterial.new()
var cache := {}
var level: int
var variant: int
var pine_bark: bool
var bark_kind:float
var v := PackedVector3Array()
var n := PackedVector3Array()
var colour := PackedColorArray()
var tex := PackedVector2Array()
var mode := PackedVector2Array()
var triangles := PackedInt32Array()
var fine := PackedInt32Array()
# Alternate indices for shoots whose individual blades occupy less than a
# pixel. Their stems and the largest terminal leaves use the common list.
var distant := PackedInt32Array()
var high_detail := true

func mesh(kind: String, style: int, lod: int) -> Mesh:
	level = clampi(lod,0,2)
	variant = posmod(style,3)
	var key := "%s_%d_%d" % [kind,variant,level]
	if cache.has(key): return cache[key]
	pine_bark = kind in ["pine","sapling","scots"]
	bark_kind = .25 if pine_bark else 0.
	if kind=="birch": bark_kind=.0625
	elif kind=="scots": bark_kind=.375
	if not materials.shader:
		materials.shader = preload("woodland.gdshader")
		Crown.bind(materials)
		materials.set_shader_parameter("bark",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
		materials.set_shader_parameter("bark_n",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
		materials.set_shader_parameter("bark_r",preload("res://assets/surfaces/bark_willow_rough_1k.jpg"))
		materials.set_shader_parameter("pine",preload("nature/canopy/knotted_pine_bark_diff_2k.jpg"))
		materials.set_shader_parameter("pine_n",preload("nature/canopy/knotted_pine_bark_nor_gl_2k.jpg"))
		materials.set_shader_parameter("pine_arm",preload("nature/canopy/knotted_pine_bark_arm_1k.jpg"))
		materials.set_shader_parameter("sprays",Sprays.new().build())
		materials.set_shader_parameter("sedge",Meadow.SCANS["clumps"])
		materials.set_shader_parameter("sedge_cut",Meadow.SCANS["clumps_cut"])
		materials.set_shader_parameter("tips",preload("res://worlds/jing/materials/forest/pine_tree_01_twig_diff_1k.jpg"))
		materials.set_shader_parameter("tips_a",preload("res://worlds/jing/materials/forest/pine_tree_01_twig_alpha_1k.jpg"))
		materials.set_shader_parameter("tips_n",preload("res://worlds/jing/materials/forest/pine_tree_01_twig_nor_gl_1k.jpg"))
		materials.set_shader_parameter("fern",preload("res://worlds/jing/materials/forest/fern_02_diff_1k.jpg"))
		materials.set_shader_parameter("fern_a",preload("res://worlds/jing/materials/forest/fern_02_alpha_1k.jpg"))
		materials.set_shader_parameter("fern_n",preload("res://worlds/jing/materials/forest/fern_02_nor_gl_1k.jpg"))
		materials.set_shader_parameter("twig",preload("res://worlds/jing/materials/forest/tree_small_02_leaves_diff_1k.jpg"))
		materials.set_shader_parameter("twig_a",preload("res://worlds/jing/materials/forest/tree_small_02_leaves_alpha_1k.jpg"))
		materials.set_shader_parameter("twig_n",preload("res://worlds/jing/materials/forest/tree_small_02_leaves_nor_gl_1k.jpg"))
		materials.set_shader_parameter("stone",preload("res://worlds/jing/materials/mossy_rock_diff_1k.jpg"))
		materials.set_shader_parameter("needles",preload("nature/ground/forrest_ground_03_diff_2k.jpg"))
	match kind:
		"pine": _fir()
		"birch","alder": Species.broad(self,kind=="alder")
		"scots": Species.scots(self)
		"sapling": _sapling()
		"maple", "willow": _broadleaf(kind=="willow")
		"reeds":
			if level==0: _reed_bed()
			else: _heath(kind)
		"shrub", "grass": _heath(kind)
		"tuft": _tuft()
		"bracken": _fern()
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
	var lods := {}
	if not fine.is_empty():
		if distant.is_empty():
			lods[.039] = triangles
		else:
			lods[.113] = triangles+distant
			distant.clear()
		data[Mesh.ARRAY_INDEX] = triangles+fine
		fine.clear()
	else:
		data[Mesh.ARRAY_INDEX] = triangles
	var tree := ArrayMesh.new()
	tree.resource_name = key
	if high_detail and level<2 and (kind in Species.KINDS or kind=="sapling"):
		preload("canopy_light.gd").attach(data,key)
	tree.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lods)
	tree.surface_set_material(0,rushes if kind=="reeds" and level==0 else materials)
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

func _wood(path: PackedVector3Array, width: float, tip: float, sides: int, root := false) -> void:
	var u := X
	var dist := 0.
	# Close the UV seam on trunks. On narrow limbs sample a smaller strip
	# of bark, keeping the scale of individual fissures close to the scan.
	var scale := 1. / 1.7 if pine_bark else 1.02
	var seam := maxf(1.,roundf(TAU*width*scale)) if width>.2 else TAU*width*scale
	var grain := Vector2(path[0].y*.43,path[0].z*.86)
	for j in path.size():
		var axis := (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		if absf(u.dot(axis)) > .97: u = Vector3.BACK if absf(axis.z)<.93 else Y
		u = u.slide(axis).normalized()
		var across := axis.cross(u)
		if j > 0: dist += path[j].distance_to(path[j-1])
		var ratio := j/float(path.size()-1)
		var r := lerpf(width,tip,ratio)
		if j == 0 and width > .21: r *= 1.53 if level == 0 else 1.08
		for i in sides+1:
			var a := TAU*i/sides
			var normal := u*cos(a)+across*sin(a)
			if i<sides and j+1<path.size(): _quad(v.size(),sides+1)
			var ridge:=1.+.076*sin(a*3.+ratio)+.032*sin(a*5.-ratio*4.+variant)
			var uv := Vector2(a*seam/TAU+.031*dist,dist*scale)+grain
			_point(path[j]+normal*r*ridge,normal,
				BARK.darkened(.14*(1.-ratio)),uv,0. if bark_kind==.0625 and width<.042 else bark_kind,-1. if root else 0.)

func _roots(width:float, neck:=Vector3.ZERO) -> void:
	for i in 7:
		var d:=_axis(i*TURN+variant*.61)
		var s:=Y.cross(d)*sin(i*1.62+variant)*.22
		var length:=.87+.24*cos(i*2.39)
		var collar:=Vector3(neck.x,0.,neck.z)+Y*(.68+.15*sin(i*1.54))
		var crook:=d*(length*.62)+Y*.23+s*.39
		var knee:=collar*.63+d*.216+Y*.043+s*.27
		_wood([collar,knee,knee.lerp(crook,.42)+s*.16-Y*.046,crook,d*length+s+Y*.115,
			d*length*1.32+s*.57-Y*.13],width*(.85+.18*sin(i)),.014,8,true)
		if i%2==1:
			_wood([crook,crook+d*.25-s*1.17-Y*.044,crook+d*.57-s*2.02-Y*.33],.049,.009,4,true)

# The cards follow each branch in three dimensions, including the drape on
# descending fir limbs. Normals are softened radially to hide their edges.
func _sprig(tile: int, p: Vector3, d: Vector3, width: Vector3, c: Color, wind := .86) -> void:
	if tile in [Sprays.PINE,Sprays.MAPLE,Sprays.LEAF,Sprays.WILLOW]:
		Crown.tuft(self,p,d,width,c,wind,tile==Sprays.PINE,tile==Sprays.MAPLE,tile==Sprays.WILLOW)
		return
	if tile in [Sprays.TURF,Sprays.PLUME]:
		var which:=posmod(roundi(17.*p.x+p.y*37.+33.*p.z),Meadow.CLUMPS.size())
		var rect:Vector4=Meadow.CLUMPS[which] if tile==Sprays.TURF else Vector4(.496,.307,.578,.594)
		var parts:=2 if level==0 else 1
		for j in parts+1:
			var t:=float(j)/parts
			var centre:=p+d*t+Y*.09*sin(t*PI)
			var wing:=width.rotated(d.normalized(),sin(which+.92)*.58*t)
			if j<parts:_quad(v.size(),2)
			for sign_:float in [-1.,1.]:
				var uv:=Vector2(rect.x if sign_<0. else rect.z,lerpf(rect.w,rect.y,t))
				_point(centre+wing*sign_,Y+wing.normalized()*.61*sign_,c,uv,1.25 if level==0 else 1.5,wind*t)
		return
	var u := Vector2.ZERO
	var axis := width.normalized()
	var normal := Y*.96+d.normalized()*.43
	var kind := 1.
	_quad(v.size(),2)
	_point(p-width,normal-axis*.36,c.darkened(.36),u+Vector2(.004,.996),kind)
	_point(p+width,normal+axis*.36,c.darkened(.36),u+Vector2(.996,.996),kind)
	_point(p+d-width,normal-axis*.36,c,u+Vector2(.004,.004),kind,wind)
	_point(p+d+width,normal+axis*.36,c,u+Vector2(.996,.004),kind,wind)

func _sapling() -> void:
	var h := 1.07+.34*variant
	var lean := _axis(.68+variant)*(.11+.042*variant)
	var c := Color("4b6140").lerp(Color("3b5343"),variant*.43)
	var tip := Y*h+lean
	_wood([-Y*.16,Y*h*.58+lean*.19,tip],.033,.004,5 if level==0 else 3)
	var tiers := 5+variant if level==0 else 4
	for j in tiers:
		var t := (j+.48)/tiers
		var stem := Y*lerpf(.13,h,t)+lean*t*t
		for i in (4 if level==0 else 3):
			var d := _axis(j*TURN+i*(PI*.5 if level==0 else TAU/3.)+.29*sin(j+i*2.8))
			var side := Y.cross(d)
			var span := (.11+.32*(1.-t))*(.97+.29*sin(i*2.33+j*1.9))*(.81+h*.17)
			var limb := d*span+Y*(.22*t-.089+.13*sin(i+j*4.43))
			var tone := c.darkened(.29*(1.-t)+.084*sin(j+i))
			var wing := side.rotated(d,.87*sin(4.1*i+2.13*j))*(span*.65+.039)
			_sprig(Sprays.PINE,stem,limb,wing,tone,.42)
			if level==0:
				_sprig(Sprays.PINE,stem+limb*.19,limb*.85-Y*.064,wing.rotated(d,1.4)*.74,tone,.36)
			if level==0 and (i+j)%2==0:
				_frond(stem+limb*.6,limb*.76+Y*.065,side*span*.21,tone,true)
				if high_detail: Crown.bud(self,stem+limb*.6,limb*.76+Y*.065,side,tone,16)
	for i in 4:
		_sprig(Sprays.PINE,tip-Y*(.36-.026*i),Y*(.46-.054*i)+_axis(i*TURN)*.122,
			_axis(i*TURN+PI*.5)*.132,c,.45)

func _fir() -> void:
	var h: float = [13.4,15.3,11.7][variant]
	var base: float = [1.14,5.79,2.1][variant]
	var reach: float = [3.03,2.62,3.21][variant]
	var needle: Color = [Color("4a604b"),Color("53634c"),Color("546044")][variant]
	var rake := _axis(variant*2.13)*(.15+.24*variant)
	var stem := PackedVector3Array()
	var segments: int = [18,6,3][level]
	for i in segments+1:
		var t := i/float(segments)
		var crook := _axis(variant+.43)*sin(t*TAU)*t*.23
		stem.append(rake*t*t+crook+Y*lerpf(-.63,h,t))
	_wood(stem,.262,.018,[21,6,3][level])
	if level==0:
		_roots(.12)
		# Older, light-starved branches die in place. Keep bare forks and
		# short snapped spurs below the living crown.
		for i in (14 if variant==1 else 8):
			var d := _axis(i*TURN+variant)
			var y := .86+base*.085+i*(.39 if variant==1 else .26)
			var p := Y*y+rake*pow(y/h,2.)
			var end := p+d*(.53+.19*sin(i*4.7)) + Y*(.22*cos(i*2.04)-.14)
			if (i+variant)%3==0:
				var elbow := end
				end += d*.53+Y.cross(d)*.16-Y*.15
				_wood([p,elbow,end],.053,.01,4)
				_wood([elbow,elbow+Y.cross(d)*.19+d*.24+Y*.21],.028,.004,3)
				_sprig(Sprays.BLOSSOM,end,d*.64+Y*.17,Y*.26+Y.cross(d)*.22,BARK,.17)
			else:
				_wood([p,end],.047,.019,4)
	var layers: int = [15,12,9][level]
	var count: int = [6,5,4][level]
	for j in layers:
		# Keep the whorl pattern at coarser levels. Gaps travel with a
		# tree rather than jumping when the streaming tile changes level.
		var ring := roundi(j*14./(layers-1))
		var t := ring/15.
		var y := lerpf(base+1.28,h-.09,t)+.21*sin(ring*2.9+variant)
		var depth := pow(1.-t,.76-.115*variant)
		var size := (.14+reach*depth)*(1.+.156*sin(ring*2.71+variant))
		if variant==1: size *= .74+.65*sin(.1+t*PI*.94)
		var f := (y+.63)/(h+.63)*segments
		var origin := stem[int(f)].lerp(stem[int(f)+1],fmod(f,1.))
		for i in count:
			# Leave open whorls and a wind-scoured flank on older firs.
			var slot := roundi(i*6./count)
			if ring<12 and sin(slot*1.93+ring*1.778+variant)>.87: continue
			var a := ring*TURN+slot*TAU/6.+.21*sin(7.*slot+ring*.8)+variant
			var arm := _axis(a)
			var side := Y.cross(arm)
			var length := size*(1.+.26*sin(slot*5.41+ring*3.2)+.11*arm.z)
			if variant==2: length *= 1.-.46*smoothstep(.1,.93,arm.x)
			var p := origin+Y*(.29*sin(slot*5.+ring))
			var drop := .17+depth*(.72+.58*sin(slot*2.+ring))-.62*t+.22*sin(3.45*slot+2.5*ring)
			if variant==1: drop *= .64
			var d := arm*length -Y*drop
			var tone := needle.darkened(.156*depth+.14*sin(a+ring))
			if level==0 and high_detail:
				Crown.bough(self,p,d,side,depth,tone,a+ring*1.43)
				continue
			if level!=2 or j<5:_wood([p,p+d],.055*depth+.009,.006,3)
			Crown.whorl(self,p,d,side,tone,a+ring*1.43)
	if level==0 and high_detail:
		for j in 11:
			var side:=_axis(j*TURN)
			var tip:=Y*(.43+.26*sin(j*3.87))+side*(.45-j*.029)
			var start:=rake+Y*(h-1.36+j*.14)
			Crown.shoot(self,start,tip,Y.cross(side),needle,j*TURN)
	elif level<2:
		for j in 6:
			var side := _axis(j*TURN)
			var rise := 1.83-.084*j
			_sprig(Sprays.PINE,rake+Y*(h-1.43),Y*rise+side*(.12+.121*j),Y.cross(side)*.56,needle)

func _broadleaf(wet: bool) -> void:
	var h := (7.8 if wet else 9.25)+.55*variant
	var leaf: Color = [Color("75543b"),Color("64643d"),Color("67573f")][variant]
	if wet: leaf = Color("5a644e")
	var tilt := _axis(.7+variant*2.4)*(.25+.13*variant)
	var path := PackedVector3Array()
	for i in 7:
		var t := i/6.
		path.append(Y*lerpf(-.67,h-.45,t)+tilt*t+_axis(i*4.3)*(.06+.32*t))
	if level>0: _wood([path[0],path[3],path[6]],.289,.07,3)
	else: _wood(path,.31,.058,13)
	if level==0:
		_roots(.141)
	var branches := 11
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
		if level==0:
			var kink := p.lerp(bend,.41)+side*.16-Y*.16
			_wood([p,kink,bend,end],.13-.05*t,.037,6)
		else: _wood([p,bend,end] if level==1 else [p,end],.13-.05*t,.037,3)
		var colour_tip:=leaf.darkened(.117*(1.-t)+.076*sin(i*4.1))
		# Opposing scaffold branches fork again at different heights. Long
		# willow shoots descend from these same joints, never from mid-air.
		var forks:=PackedVector3Array([end])
		for sign_:float in [-1.,1.]:
			var v2:=bend.lerp(end,.48)+side*sign_*(.82+.31*cos(a))+Y*(.76+sign_*.32)
			_wood([bend,v2],.065,.013,4 if level==0 else 3)
			forks.append(v2)
		for slot in (8 if wet else 10):
			var phase:=a+TURN*slot+.33*sin(4.16*slot+i)
			var outward:=_axis(phase)
			var k:=slot%3
			var origin:=bend.lerp(forks[k],.67+.31*sin(phase*3.86))
			var shoot:=(outward*.69+d*.37+Y*(.53+.44*cos(phase*2.63))).normalized()
			var length:=1.04+.37*sin(phase*4.01)
			var arch:=origin+shoot*length*.49+Y*.196+side*.093*cos(phase)
			var tip:=origin+shoot*length
			if wet:tip+=d*.31-Y*.27
			if level<2:_wood([origin,arch,tip],.022,.005,3)
			Crown.spray(self,origin,arch,tip,colour_tip,phase,Crown.WILLOW if wet else Crown.MAPLE)

# A single pivot in UV2 for every stem, its leaves and its spike. The GPU
# places the pivot on the local grade, so the leaves never shear off when
# the stand straddles a sloping bank. Reuse three prototypes for all tiles.
func _reed_bed() -> void:
	if not rushes.shader: rushes.shader = preload("rushes.gdshader")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1741+variant*87
	var count := 23 if high_detail else 14
	var sparse_end := 0
	for i in count:
		var d := _axis(TURN*i+variant)
		var p := d*sqrt(((i*5)%count+.4)/count)*.37-Y*.046
		var h := rng.randf_range(.63,1.16)
		var lean := d*rng.randf_range(.043,.28)
		var stalk := Y*h+lean
		var straw := Color("747337").lerp(Color("c69751"),rng.randf_range(.07,.72))
		var mature := i%6==0
		_reed_stem(p,stalk*(1.27 if mature else .86),straw,mature)
		for j in (5 if high_detail else 3):
			var heading := _axis(i+variant+TURN*j)
			var start := p+stalk*(.062+.134*j)
			var span := heading*rng.randf_range(.14,.52)+Y*h*rng.randf_range(.39,.73)
			var bend := h*rng.randf_range(.16,.79)
			var edge := Y.cross(heading)*rng.randf_range(.007,.016)
			var leaf := straw.lerp(Color("778542"),rng.randf())
			var first := v.size()
			var steps := 7 if high_detail else 4
			for k in steps+1:
				var t := float(k)/steps
				var q := start+span*t-Y*bend*t*t+heading*(t*t-t)*.16
				var wing := edge.rotated(heading,.63*t)*(1.-.97*t*t)*(.32+.68*smoothstep(.0,.32,t))
				var up := (Y*(span.dot(heading)+.32*t-.16)-heading*(span.y-2.*bend*t)).normalized()
				for side: float in [-1.,1.]:
					_point(q+wing*side,up+edge.normalized()*.36*side,leaf.lightened(.13*t),
						Vector2(side,1.),p.x,p.z)
				if k: _quad(first+(k-1)*2,2)
		if i==9: sparse_end = triangles.size()
	# Keep a thinner subset in the same draw beyond the fine LOD.
	fine = triangles.slice(sparse_end)
	triangles.resize(sparse_end)

func _reed_stem(p: Vector3, stalk: Vector3, straw: Color, mature: bool) -> void:
	var first := v.size()
	var sides := 6 if mature else 3
	for ring in (5 if mature else 2):
		var t: float = [0.,.83,.85,.977,1.][ring]
		var width: float = [.008,.004,.019,.016,.004][ring]
		var c := straw if ring<2 else Color("784633")
		for j in sides:
			var radial := _axis(TAU*j/sides)
			_point(p+stalk*t+radial*width,radial,c,Vector2(0.,0.),p.x,p.z)
			if ring:
				var a := first+(ring-1)*sides+j
				var b := first+(ring-1)*sides+(j+1)%sides
				triangles.append_array(PackedInt32Array([a,b,a+sides,b,b+sides,a+sides]))

func _heath(kind: String) -> void:
	var shrub := kind == "shrub"
	var rush := kind == "reeds"
	var count := (10 if shrub else (6 if rush else 11)) if level==0 else 3
	var tint := Color("606d42") if shrub else (Color("947f55") if rush else Color("777943"))
	if not shrub and not rush: tint = tint.lerp(Color("948051"),variant*.28)
	for i in count:
		var d := _axis(i*TURN+variant)
		var w := Y.cross(d)
		var p := d*(.14+.18*sin(i*3.03+variant))-Y*.06
		var h := (1.+.33*sin(i*2.1+variant))*(.79 if shrub else (1.04 if rush else .41))
		if not shrub and not rush and i>2:
			p = d*(.22+.056*i)-Y*.032
			h *= .72+.19*cos(i*2.18)
		var tile := Sprays.LEAF if shrub else Sprays.TURF
		var c := tint.darkened(.11+.11*sin(i*4.1))
		var reach := Y*h+d*h*(.36+.21*sin(i*2.9))
		var width := .63 if shrub else (.47 if rush else .32+.09*cos(i*2.73))
		_sprig(tile,p,reach,w*width,c,.54)
		if shrub and level==0:
			var node := p+reach*.64
			_wood([p,node],.016,.006,3)
			_leaf_tip(node,d*.33+Y*h*.39+w*(.19*cos(i)),c,true)
			if i%2==0: _leaf_tip(node,w*.37+d*.16+Y*.07,c,true)
		if rush and i%2==0: _sprig(Sprays.PLUME,p,Y*h*1.44+d*.14,w*.31,tint,.83)

# A photographed twig occupies an irregular UV island on the shared leaf
# sheet. Walk the contour to avoid sampling the solid margin of its atlas.
const LEAF_BOUNDS := [Vector2(.59,.725),Vector2(.56,.815),Vector2(.55,.835),
	Vector2(.56,.83),Vector2(.56,.815),Vector2(.55,.819),Vector2(.55,.836),
	Vector2(.57,.79),Vector2(.562,.79)]
func _leaf_tip(foot: Vector3, reach: Vector3, tint: Color, evergreen: bool) -> void:
	var axis := reach.normalized()
	var across := Y.cross(axis).normalized()
	var twist := sin(foot.x*7.+foot.z)*.89
	for j in LEAF_BOUNDS.size():
		var t := j/8.
		var center := foot+reach*t+Y*(.051*sin(PI*t))
		var wing := across.rotated(axis,twist*(t-.36))
		if level==0 and high_detail and j>1:
			var a:=j*TURN+twist
			var stem:=(axis*.36+wing*(-1. if j%2 else 1.)+Y*.13*sin(a)).normalized()
			Crown.leaf(self,center,stem*(.087+.041*sin(a)),tint,a,evergreen)
		if j<8: _quad(v.size(),2)
		for x: float in [LEAF_BOUNDS[j].x,LEAF_BOUNDS[j].y]:
			var side := x-lerpf(.704,.686,t)
			var normal := Y*.73+axis*.46+wing*side*2.
			_point(center+wing*side*reach.length()*1.72,normal,tint.darkened(.23*(1.-t)),
				Vector2(x,lerpf(.642,.04,t)),7.25 if evergreen else 7.,.38*t)

const FRONDS := [Rect2(.079,.108,.174,.843),Rect2(.304,.02,.159,.76),
	Rect2(.713,.106,.131,.79),Rect2(.501,.504,.139,.469)]
func _frond(foot:Vector3,axis:Vector3,wing:Vector3,tint:Color,conifer:bool,index := 0) -> void:
	var parts:=2 if conifer else 4
	var rect: Rect2 = FRONDS[index]
	for j in parts+1:
		var t:=float(j)/parts
		var bend:=.054 if conifer else .17+.082*sin(3.7*index+variant)
		var position:=foot+axis*t+Y*(bend*sin(PI*t))
		var side:=wing.rotated(axis.normalized(),.56*(t-.5))
		var centre:=lerpf(.135,.129,t) if conifer else rect.get_center().x
		var half:=minf(.101,.025+.14*t) if conifer else rect.size.x*.5
		var along:=lerpf(.439,.042,t) if conifer else lerpf(rect.end.y,rect.position.y,t)
		if j<parts:_quad(v.size(),2)
		for flip:float in [-1.,1.]:
			var normal:=Y*.85+axis*(.19+.71*t)+side*flip*1.61
			_point(position+side*flip,normal,tint.darkened(.21*(1.-t)),
				Vector2(centre+flip*half,along),4. if conifer else 5.,.08+.56*t)

func _fern() -> void:
	var c := Color("59683a") if variant else Color("806339")
	for i in 9:
		var d := _axis(i*TURN+variant)
		var w := Y.cross(d)
		var length := .42+.19*cos(i*2.11)
		var p := d*.11-Y*.036
		var tint := c.darkened(.16+.15*sin(i*3.1))
		_frond(p,d*(length*1.41)+Y*(length*.63),w*(.083+.024*cos(i)),tint,false,(i+variant)%4)

# Low tufts fill the gaps under the taller sedges. Each narrow blade
# twists at the knee and tapers to a single point on a softer normal.
func _tuft() -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=81523+variant*237
	for clump in 19:
		var centre:=_axis(TURN*clump+variant)*sqrt((clump+.3)/19.)*2.13
		var height:=rng.randf_range(.105,.265)
		var green:=Color("66713e").lerp(Color("ba984d"),rng.randf()*.73)
		for i in 11:
			var d:=_axis(rng.randf()*TAU)
			var wing:=Y.cross(d)*rng.randf_range(.004,.009)
			var foot:=centre+d*rng.randf_range(.0,.264)-Y*.014
			var lean:=d*rng.randf_range(.06,.213)
			var h:=height*rng.randf_range(.64,1.45)
			var mid:=foot+Y*h*.53+lean*.129
			var knee:=foot+Y*h*.94+lean*.61
			var nonuniform:=green.lightened(rng.randf()*.15)
			var k:=v.size()
			for side:float in [-1.,1.]:
				_point(foot+wing*side,Y*.39+d,nonuniform.darkened(.45),Vector2(side,0.),6.)
			for side:float in [-1.,1.]:
				_point(mid+wing.rotated(d,.29)*side*.95,Y*.69+d*.83,nonuniform,Vector2(side,.41),6.,.059)
			for side:float in [-1.,1.]:
				_point(knee+wing.rotated(d,.59)*side*.61,Y*.86+d*.61,nonuniform,Vector2(side,.76),6.,.20)
			_point(foot+Y*h+lean,Y+d*.32,nonuniform.lightened(.13),Vector2(0,1),6.,.36)
			_quad(k,2)
			_quad(k+2,2)
			triangles.append_array(PackedInt32Array([k+4,k+5,k+6]))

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
