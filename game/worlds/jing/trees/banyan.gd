extends RefCounted
## Ficus with shared attachment points at three viewing distances. The stout
## lateral scaffolds carry short upright boughs, pendant shoots and prop roots.
## No per-tree randomness. Place and rotate instances in the habitat layer.
const U := Vector3.UP
const TURN := 2.39996323
const LEAF := "res://worlds/jing/materials/canopy_detail/LeafSet024_2K-JPG_"
const BRANCH := "res://worlds/jing/materials/scans/textures/tree_small_02_branch_"
const DIR := "res://worlds/jing/trees/"
const WOOD := 0
const CROWN := 1
var _cache := {}
var _wood: ShaderMaterial
var _leaves: ShaderMaterial
var _level := 0
var _phase := 0.
var _parts: Array[Part] = []
var _leader_height := 0.

class Part:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var pigment := PackedColorArray()
	var atlas := PackedVector2Array()
	var detail := PackedVector2Array()
	var index := PackedInt32Array()

	func vertex(p: Vector3,n: Vector3,c: Color,uv: Vector2,payload: Vector2) -> void:
		points.append(p)
		normals.append(n.normalized())
		pigment.append(c)
		atlas.append(uv)
		detail.append(payload)

	func quad(n: int,stride: int) -> void:
		index.append(n)
		index.append(n+stride)
		index.append(n+1)
		index.append(n+1)
		index.append(n+stride)
		index.append(n+stride+1)

	func finish(tree: ArrayMesh,material: ShaderMaterial) -> void:
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_COLOR]=pigment
		data[Mesh.ARRAY_TEX_UV]=atlas
		data[Mesh.ARRAY_TEX_UV2]=detail
		data[Mesh.ARRAY_INDEX]=index
		tree.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		tree.surface_set_material(tree.get_surface_count()-1,material)

static func path(style: int) -> String:
	return DIR+"banyan_%d.res"%style

func mesh(style: int,lod: int) -> ArrayMesh:
	var key := style*3+lod
	if not _cache.has(key):
		if lod==0 and ResourceLoader.exists(path(style)):
			_cache[key]=load(path(style))
		else:
			_cache[key]=build(style,lod)
	return _cache[key]

func _materials() -> void:
	if _wood: return
	_wood=ShaderMaterial.new()
	_wood.shader=preload("banyan_bark.gdshader")
	_wood.set_shader_parameter("skin",preload(BRANCH+"diff_1k.jpg"))
	_wood.set_shader_parameter("skin_n",preload(BRANCH+"nor_gl_1k.jpg"))
	_wood.set_shader_parameter("lenticels",preload("res://worlds/brumere/nature/canopy/knotted_pine_bark_diff_2k.jpg"))
	_wood.set_shader_parameter("lenticels_n",preload("res://worlds/brumere/nature/canopy/knotted_pine_bark_nor_gl_2k.jpg"))
	_wood.set_shader_parameter("lichen",preload("../materials/mossy_rock_diff_1k.jpg"))
	_wood.set_shader_parameter("lichen_n",preload("../materials/mossy_rock_nor_gl_1k.jpg"))
	_leaves=ShaderMaterial.new()
	_leaves.shader=preload("banyan_leaf.gdshader")
	_leaves.set_shader_parameter("leaf",preload(LEAF+"Color.jpg"))
	_leaves.set_shader_parameter("leaf_n",preload(LEAF+"NormalGL.jpg"))
	_leaves.set_shader_parameter("coverage",preload(LEAF+"Opacity.jpg"))
	_leaves.set_shader_parameter("compound",preload("bough_atlas.res"))

static func _ray(a: float) -> Vector3:
	return Vector3(cos(a),0.,sin(a))

func _orient(style: int) -> void:
	_phase=.89+1.77*style
	_leader_height=[12.37,11.62,13.02][style]

func _heart(h: float) -> Vector3:
	var t := maxf(h/_leader_height,0.)
	return U*h+_ray(_phase)*t*(1.41+sin(t*6.34+_phase)*.78)+_ray(1.57+_phase)*t*(.94*sin(t*8.38+_phase)+.17*cos(h*2.45))

func _girth(h: float) -> float:
	var t := clampf(h/_leader_height,0.,1.)
	return .632*(1.-.89*pow(t,1.23))+.28*exp(-maxf(h,0.)*1.8)

func sockets(style: int) -> Array[Transform3D]:
	_orient(style)
	var positions: Array[Transform3D] = []
	for i in 5:
		var angle := _phase+TURN*i+.42
		var d := _ray(angle)
		var h := 1.67+i*.77+.059*sin(i*3.18+angle)
		# Embed the rosette just inside the irregular flutes at the base.
		var anchor := _heart(h)+d*_girth(h)*.88
		var axis := (d+U*(.69+.3*cos(i*1.49))).normalized()
		var right := U.cross(d)
		positions.append(Transform3D(Basis(right,axis,right.cross(axis)),anchor))
	return positions

func build(style: int,lod: int) -> ArrayMesh:
	_orient(style)
	_level=lod
	_materials()
	_parts=[Part.new(),Part.new()]
	var count: int = [58,18,8][lod]
	var pathline := PackedVector3Array()
	for i in count+1: pathline.append(_heart(lerpf(-.84,_leader_height,i/float(count))))
	_stem(pathline,.68,.06,[44,13,6][lod],_phase,1)
	if lod!=2: _colonnade()
	if lod==0:
		_embrace()
		for i in 5:
			var bearing := _phase+.97+i*TURN+.23*sin(i*9.1)
			var y := 1.12+.73*i+.32*sin(bearing*3.16)
			_wound(y,bearing,.088+.066*(.5+.5*cos(i*2.3+_phase)))
	for i in 13: _scaffold(i)
	var tree := ArrayMesh.new()
	_parts[WOOD].finish(tree,_wood)
	_parts[CROWN].finish(tree,_leaves)
	_parts.clear()
	return tree

# Ring sweep. Use rotation-minimising frames, circumference-scaled bark and
# a wide seam shared by UV repeats. Kinds 1 and 2 are flutes and prop roots.
func _stem(line: PackedVector3Array,width: float,tip: float,sides: int,a: float,kind := 0) -> void:
	var part := _parts[WOOD]
	var last := line.size()-1
	var pitch := maxf(1.,roundf(5.4*width))
	var side := Vector3.RIGHT
	var span := a
	for j in last+1:
		var f := float(j)/last
		var p := line[j]
		if j>0: span+=p.distance_to(line[j-1])
		var axis := line[maxi(j-1,0)].direction_to(line[mini(j+1,last)])
		if absf(side.dot(axis))>.995: side=Vector3.FORWARD if absf(axis.z)<.9 else U
		side=side.slide(axis).normalized()
		var across := axis.cross(side)
		var radius := lerpf(width,tip,f)*(1.+.092*sin(f*11.+a))
		var ridge := .042
		if kind==1:
			radius=_girth(p.y)
			ridge=.069+.134*exp(-maxf(p.y,0.)*.25)
		elif kind==2:
			radius*=1.+.32*pow(f,7.)+.22*exp(-7.*f)
		elif kind!=3: radius*=1.+.21*exp(-12.*f)
		var contact := clampf(.5-.19*p.y,0.,1.)+.09*sin(a)
		var basal := .91-.19*contact+.051*cos(a+span*1.7)
		var depth := (p.distance_to(_heart(p.y))-_girth(p.y))/width if kind==3 else 0.
		for i in sides+1:
			var t := i/float(sides)
			var b := TAU*t
			var lobe := 7.*b-.67*sin(a+span*.34)
			var ray := side*cos(b)+across*sin(b)
			var bulge := 1.+ridge*sin(lobe)+.053*cos(3.*b+a+f*2.2)
			var n := ray+axis*.067
			if kind==1:
				var scar := b*16.+span*1.36+a+sin(b*3.-span)
				bulge+=.016*sin(scar)+.036*sin(4.*b+span*.99)*cos(3.7*span)
				n-=(across*cos(b)-side*sin(b))*(ridge*5.2*cos(lobe)+.21*cos(scar))
			var tint := basal
			if kind==3:
				# Older scaffolds build an oblique collar rather than a
				# circular seal. The lower lip sweeps into the trunk.
				var fall := clampf(ray.y,-1.,1.)
				var ring := depth+.71*fall-.17*sin(3.*b+a)
				var shoulder := exp(-.86*ring*ring)
				var band := exp(-7.4*(ring-.50)*(ring-.50))
				var pleat := .5+.5*cos(5.*b+span*1.4+a)
				bulge+=shoulder*(.33-.16*fall+.12*pleat)+band*.084
				tint*=1.+.072*band-.24*exp(-5.6*(ring+.13)*(ring+.13))
				n+=axis*(.23*shoulder*ring+.27*band*(ring-.5))
				n-=(across*cos(b)-side*sin(b))*.16*sin(5.*b+span*1.4+a)*shoulder
			var color := Color(.98,.955,.925)*(tint+.49*(bulge-1.))
			color.a=1.
			if i<sides and j<last: part.quad(part.points.size(),sides+1)
			part.vertex(p+ray*radius*bulge,n,color,Vector2(pitch*t+a*1.71,span*.89),Vector2(contact,width))

func _colonnade() -> void:
	# Wing-like roots buckle and flatten on their way to the forest floor.
	# Climbing cords enter the trunk above them at different heights.
	var close := _level==0
	for i in 8:
		var a := _phase+i*TAU/8.+sin(i*2.73)*.16
		var d := _ray(a)
		var s := U.cross(d)
		var reach := 2.37+.84*sin(a*3.17)
		var start := 1.76+.88*cos(i*1.04+_phase)
		var pathline := PackedVector3Array()
		var steps := 12 if close else 5
		for j in steps+1:
			var f := j/float(steps)
			var h := start*pow(1.-f,3.)+.18-.92*pow(f,6.)
			var p := _heart(h)+d*(.28+reach*f*f)+s*(.17*sin(f*5.+a)+.44*sin(a*4.)*f)
			pathline.append(p)
		_stem(pathline,.37,.058,10 if close else 5,a,2)
		if not close: continue
		var line := PackedVector3Array()
		var height := 3.9+2.35*cos(a*1.73)
		for j in 19:
			var f := j/18.
			var y := -.62+height*f
			var spin := a+.33*sin(y*1.65+a)+f*.69
			var p := _heart(y)+_ray(spin)*(_girth(y)*(.94+.11*sin(a+y*2.3))+.48*pow(1.-f,6.)-.34*pow(f,9.))
			line.append(p)
		_stem(line,.103+.036*cos(a*3.),.041,7,a,2)

# Older columns coalesce with the trunk. Narrower climbing roots follow
# the same spine with a slight offset and occasional intervals of free air.
func _embrace() -> void:
	for i in 7:
		var angle := _phase+i*TURN+.15*sin(3.7*i)
		var top := 4.87+1.34*cos(i*2.1+_phase)
		var base := .081+.078*(.5+.5*sin(i+_phase))
		var line := PackedVector3Array()
		for j in 27:
			var f := j/26.
			var y := lerpf(-.67,top,f)
			var spin := angle+(.18+.37*sin(angle))*sin(f*5.37)+.15*cos(f*15.14+angle)
			var radius := _girth(y)+base*(.58+.36*sin(f*8.42+angle))-.36*pow(f,10.)
			line.append(_heart(y)+_ray(spin)*(radius+.37*pow(1.-f,7.)))
		_stem(line,base,.036,8,angle,2)
		var braid := PackedVector3Array()
		for j in 27:
			var f := j/26.
			var p := line[j]+_ray(angle+1.14*sin(f*8.5+angle))*base*(1.-f*.71)
			braid.append(p+_ray(angle+f*21.)*.036)
		_stem(braid,.037,.014,4,angle+1.7,2)
		if i%2: continue
		for j in 6:
			var b := angle+.38*sin(j*2.1)
			var foot := braid[8+j*2]
			var out := _ray(b)*.83+_ray(b+1.57)*(.62 if j%2 else -.62)
			_shoot(foot,(out+U*(.42*sin(b+j)-.22))*.26,b+j*TURN)

# The outermost ring of the callus sits under the bark; the exposed
# edge rolls inward around a dark, weathered old break. The front is
# closed by a fan with a skewed centre so there are no open saw cuts.
func _wound(h: float,a: float,size: float) -> void:
	var part := _parts[WOOD]
	var d := _ray(a)
	var right := U.cross(d).rotated(d,.38*sin(a*3.16))
	var up := d.cross(right)
	var offset := part.points.size()
	const SIDES := 15
	const WIDTHS := [1.59,1.28,.97,.74,.55,.32]
	const DEPTHS := [-.22,.013,.146,.194,.176,.139]
	const ROUGH := [.73,.84,.94,.85,.69,.49]
	var core := _heart(h)
	var r := _girth(h)
	for j in WIDTHS.size():
		for k in SIDES+1:
			var b := TAU*k/SIDES
			var warp := 1.+.114*sin(3.*b+a)+.063*cos(7.*b+a)+.073*sin(b)
			var radial := right*cos(b)+up*(1.27*sin(b))
			var depth := float(DEPTHS[j])*(.79+.18*sin(a+2.*b)+.19*size/.12)
			var p := core+radial*(warp*size*float(WIDTHS[j]))+d*(r+depth)
			var n := (d+radial*float([.92,.74,.52,-.13,-.59,-.25][j])).normalized()
			var c := Color(.91,.89,.84)*float(ROUGH[j])
			if j>=4: c=Color(.73,.45,.25)*float(ROUGH[j])
			if j<WIDTHS.size()-1 and k<SIDES: part.quad(part.points.size(),SIDES+1)
			part.vertex(p,n,c,Vector2(a+.16*cos(b)*WIDTHS[j],h+.27*sin(b)*WIDTHS[j]),Vector2(.22,.15))
	var center := part.points.size()
	part.vertex(core+d*(r+.115)+up*size*.09,d,Color(.32,.19,.11),Vector2(a,h),Vector2(.34,.15))
	for i in SIDES:
		var edge := offset+(WIDTHS.size()-1)*(SIDES+1)+i
		part.index.append(edge)
		part.index.append(center)
		part.index.append(edge+1)

func _roots(anchor: Vector3,a: float,prop: bool) -> void:
	# Older fused props descend to the soil. New aerial roots hang in
	# loose, frayed curtains from roughly the same growth site.
	var close := _level==0
	var n := (11 if prop else 6) if close else (2 if prop else 1)
	var base := anchor+_ray(a)*.012
	var drift := _ray(a+.53)*.31
	for i in n:
		var spin := a+i*TURN
		var radius := .195 if prop and i==0 else .012+.018*(.5+.5*cos(spin*2.41))
		if prop and i in [1,2,3]: radius+=.047
		var line := PackedVector3Array()
		var steps := 16 if close else 4
		if close and i<3: steps=21
		var held := prop and i<4
		var drop := anchor.y+1.26 if held else minf(anchor.y-1.05,2.78+1.83*sin(spin*1.77))
		var start := base+_ray(spin)*.016
		for j in steps+1:
			var f := j/float(steps)
			var p := start-U*drop*f+drift*(f+.24*sin(f*6.4))
			p+=_ray(spin*.96+.4*sin(a+f*7.))*(.16*f+(.082+.029*sin(spin+f*17.))*smoothstep(.0,.2,f))
			if held: p+=_ray(spin+f*9.)*(.17*f)
			else: p+=_ray(a+spin*.52+f*5.)*(.34*f+.086*sin(f*8.4))
			if close and i<3:
				p+=_ray(a+spin*.91+f*13.)*(.028*sin(f*6.35+spin)*sin(PI*f))
			line.append(p)
		_stem(line,radius,radius*.82 if held else .002,9 if radius>.1 and close else 3,spin,2)
		if close and i==1:
			var clasp := PackedVector3Array()
			for j in steps+1:
				var f := j/float(steps)
				var turn := 11.*f+spin+.56*sin(f*21.)
				var wander := radius*(.5+.71*sin(PI*f))+.082*pow(sin(f*4.72),6.)
				clasp.append(line[j]+_ray(turn)*wander)
			_stem(clasp,.008,.0022,3,spin+.44)
		if close and not prop and i<2:
			# Rootlets fork and taper into finer threads.
			var foot := line[7+i]
			for k in 3:
				var tip := foot+_ray(spin+k*TURN)*(.087+.17*k)-U*drop*(.19+k*.12)
				var mid := foot.lerp(tip,.59)+_ray(spin+k)*.089
				_stem(PackedVector3Array([foot,mid,tip]),.012,.0017,3,spin+k,2)
		if close and held and i==1:
			for j in 6:
				var shoot := _ray(a+TURN*j)*.19+U*(.08*cos(a+j)-.087)
				_shoot(line[5+j],shoot,a+j*TURN)

# Low, rooted lianas climb part way up a fluted stem and form a hanging
# span. Each side shoot grows from an actual point on the drooping line.
func _garland(from: Vector3,to: Vector3,a: float,loop: bool) -> void:
	var close := _level==0
	var pathline := PackedVector3Array()
	var span := from.distance_to(to)
	var steps := 24 if close else 10
	var low := 1.53+.27*cos(a*1.83)
	var depth := maxf(.46,(from.y+to.y)*.5-low) if loop else .0
	for j in steps+1:
		var f := j/float(steps)
		var sag := 4.*f*(1.-f)
		var p := from.lerp(to,f)-U*depth*sag
		p+=_ray(a+1.55)*sag*(.32+.11*sin(f*9.+a))
		p+=_ray(a+f*6.)*.042*sag*cos(f*18.+a)
		pathline.append(p)
	_stem(pathline,.022,.012 if loop else .003,5 if close else 3,a)
	for j in (17 if close else 6):
		var t := .14+j*(.05 if close else .16)
		if absf(t-.4)<.12 and loop: continue
		var point := _point_on(pathline,t)
		var out := _ray(a+TURN*j+.38*sin(j*4.8))
		var length := (.21+.083*sin(a+j*2.12))*clampf(span/2.,.67,1.)
		var shoot := (out+U*(.44*cos(j+.38)-.27))*length
		if close:
			_shoot(point,shoot,a+j*TURN+.46)
		else:
			_cloud(point,shoot.normalized()*.67,a+j*TURN,.39)

static func _point_on(line: PackedVector3Array,t: float) -> Vector3:
	var cursor := clampf(t,.0,1.)*(line.size()-1)
	var j := mini(floori(cursor),line.size()-2)
	return line[j].lerp(line[j+1],cursor-j)

func _scaffold(i: int) -> void:
	var q := i/12.
	var a := _phase+i*TURN+.34*cos(5.38*i+_phase)
	var d := _ray(a)
	var side := U.cross(d)
	var h := 2.7+q*8.66+.46*sin(a)
	var p := _heart(h)
	var r := (5.07+.68*sin(a*4.27))*(1.-.8*pow(q,4.))
	var rise := 1.26+2.14*sin(q*PI*.87)+.62*cos(a*1.68)
	var line := PackedVector3Array()
	var steps: int = [15,7,3][_level]
	if _level==0 and i<7: steps=19
	for j in steps+1:
		var f := j/float(steps)
		var elbow := (.29*sin(f*4.8+a)+.67*sin(1.41*a))*sin(f*PI)
		var lift := rise*(f+.126*sin(f*TAU))+.29*sin(a+f*4.1)*sin(f*PI)
		var lateral := side*(elbow+f*.69*sin(a+.89)+.17*sin(12.*f+a)*sin(f*PI))
		lift+=.21*sin(f*8.3+a)*sin(f*PI)
		line.append(p+d*r*(f-.075*sin(f*TAU))+lateral+U*lift)
	var sides: int=[10,6,3][_level]
	if _level==0 and i<7: sides=14
	_stem(line,.31-.19*q,.019,sides,a,3)
	if _level<2 and i<7:
		_roots(_point_on(line,.56+.17*cos(i*3.64)),a,i in [0,2])
		if _level==0 and i<4: _roots(_point_on(line,.81),a+.72,false)
		if i in [0,2]:
			_garland(_heart(3.63),_point_on(line,.74),a,true)
		if i in [0,1,3]:
			var hook := _point_on(line,.94)
			var end := hook+side*.33-U*(hook.y-2.1-.48*sin(a))
			_garland(hook,end,a,false)
	for k in 7:
		var t := k/6.
		var spin := a+(.22+1.29*(1.-t)+.23*sin(a+k*.54))*(1. if k%2 else -1.)
		var foot := _point_on(line,.26+.74*t)
		var angle := spin*2.34+k*.77+a
		var up := .65+.97*cos(angle)+.39*q
		var head := foot+_ray(spin)*(1.64+.52*sin(angle*3.3))+U*up
		var elbow := (head+foot)*.5+_ray(spin+1.57)*(.36*cos(a+angle))+U*(.41-.17*up)
		var branch := PackedVector3Array([foot,elbow,head])
		if _level==0:
			var kink := _ray(spin+1.57)*.13*sin(angle)
			branch=PackedVector3Array([foot,foot.lerp(elbow,.46)+kink+U*.044,elbow,elbow.lerp(head,.59)-kink,head])
		if _level==2:
			_stem(PackedVector3Array([foot,head]),.074,.02,3,angle)
			for j in 3:
				var facing := _ray(spin+(j-1)*1.29)
				var lift := -.29+.87*sin(angle+3.6*j)
				var v := (facing+U*lift).normalized()*(2.79+.29*cos(a+j))
				_cloud(foot.lerp(head,.57 if j!=1 else .89),v,angle+j*1.81,.53)
			continue
		_stem(branch,.096-.05*t,.012,6 if _level==0 else 4,angle)
		for j in 4:
			var tilt := 1.28-.33*j
			var turn := spin+tilt*(1. if j%2 else -1.)+.26*cos(a+j*1.67)
			var joint := _point_on(branch,.32+j*.224)
			var b := angle+j*2.74
			var outer := joint+_ray(turn)*(.89+.26*sin(b))+U*(.72*cos(b*1.78)+.06)
			var knot := (joint+outer)*.5+U*(.14+.09*sin(b))
			_stem(PackedVector3Array([joint,knot,outer]),.036,.008,4 if _level==0 else 3,b)
			# Keep two out of four shoots in exactly the same slots in the
			# middle tier. Each still has a jointed stem and eight separate
			# leaves. Only adjacent shoots are merged into bent sprays.
			for m in 4:
				var wave := b+m*TURN
				var root := knot.lerp(outer,m*.326)
				var facing := _ray(turn+1.42*sin(wave))
				var bearing := (facing+U*(.92*cos(wave)-.13)).normalized()
				var v := bearing*(.88+.17*sin(b+wave))
				if _level==1 and (m+j)%2==0:
					_cloud(root,bearing*(1.18+.18*sin(b+wave)),wave,.49)
				else:
					_shoot(root,v,wave)

# Only mid- and far-distance meshes use the scanned branch clusters.
func _cloud(p: Vector3,v: Vector3,a: float,width: float) -> void:
	var part := _parts[CROWN]
	var axis := v.normalized()
	var side := axis.cross(U).normalized().rotated(axis,a)
	var outward := Vector3(p.x,0.,p.z).normalized()*.39+axis*.44+U*.75
	var tile := Vector2(posmod(roundi(a*38.46),4),2)
	var tint := Color(.68+.22*cos(a),.83+.13*sin(a*2.31),.62)
	var rows := 1 if _level==2 else 2
	var columns := 2 if _level==2 else 3
	for j in rows+1:
		var f := j/float(rows)
		var across := side.rotated(axis,(f-.5)*.78*sin(a))
		var mid := p+v*f+axis.cross(across)*v.length()*.14*sin(PI*f)
		var bow := axis.cross(across)*width*v.length()*.29*sin(PI*f)
		for k in columns:
			if j<rows and k+1<columns: part.quad(part.points.size(),columns)
			var s := 2.*k/(columns-1.)-1.
			var uv := (tile+Vector2(.5+s*.48,.93-.91*f))*.25
			var n := outward+across*s*.48+U*.39*(f-.5)
			var point := mid+across*s*width*v.length()-bow*absf(s)
			part.vertex(point,n,tint,uv,Vector2(2.,f))

# The near canopy uses single blades only. Use a crease across the
# midrib on larger specimens and two longitudinal panels on small ones.
func _shoot(p: Vector3,v: Vector3,a: float) -> void:
	var part := _parts[CROWN]
	var stem := v*.94
	var axis := v.normalized()
	var lateral := axis.cross(U).normalized()
	var elbow := p+stem*.51+lateral*stem.length()*.082*sin(a)
	_stem(PackedVector3Array([p,elbow,p+stem]),.009,.003,3,a)
	var climbing := v.length_squared()<.23
	var scale := .7 if climbing else 1.
	for i in 8:
		var phase := a+i*TURN
		var t := .19+.115*i
		var base := p.lerp(elbow,t*2.) if t<.5 else elbow.lerp(p+stem,2.*t-1.)
		var side := lateral.rotated(axis,.62*cos(phase))*(1. if i%2==1 else -1.)
		var d := (axis*(.27+i*.086)+side*(1.-.114*i)+U*(.33*sin(phase)-.27)).normalized()
		var across := d.cross(U).normalized().rotated(d,.63*sin(a+i))
		var n := across.cross(d)
		var length := (.225+.043*sin(2.63*phase))*scale
		var tile := posmod(roundi(phase*17.84),9)
		var origin := Vector2(tile%3,tile/3)
		var old := .5+.5*sin(2.58*phase)
		var tint := Color(.65+.31*old,.96-.12*old,.85-.25*old)
		var columns := 3 if climbing or i%4==0 else 2
		for j in 3:
			var f := j*.5
			var arch := base+d*length*f+n*length*(.087*sin(f*PI)-.181*f*f)
			var wing := across.rotated(d,.57*f*cos(phase))
			for k in columns:
				var s := 2.*k/(columns-1.)-1.
				if j<2 and k<columns-1: part.quad(part.points.size(),columns)
				var pt := arch+wing*(s*length*.36)-n*absf(s)*length*.086*sin(PI*f)
				var normal := n+wing*s*.36+d*(.59*f-.26)+U*.36
				var chart := (origin+Vector2(.5+s*.452,.993-.987*f))/3.
				part.vertex(pt,normal,tint,chart,Vector2(s,f))
