extends RefCounted
## Coordinates in metres. The leaf joint (t = 0) is shared by the end of
## the stalk and the midrib. Shield leaves continue behind the joint.
enum { SHIELD, PLANTAIN, STRIPE, CLIMBER }
const FOLDER := "res://worlds/jing/materials/monsoon/"
const SOURCES := ["potted_plant_02_leaves_", "anthurium_botany_01_", "calathea_orbifolia_01_"]
var materials := {}
var meshes := {}
var plantain_stems := {}
var pos := PackedVector3Array()
var norms := PackedVector3Array()
var uv := PackedVector2Array()
var leaf := PackedVector2Array()
var pigment := PackedColorArray()
var triangles := PackedInt32Array()
var level := 0
var form := 0

var light_mix := 1.

func set_period(period: int) -> void:
	light_mix=[1.,.32,0.,.59][period]
	for m: ShaderMaterial in materials.values(): m.set_shader_parameter("daylight",light_mix)

func _material(kind: int) -> ShaderMaterial:
	if materials.has(kind): return materials[kind]
	var source := 1 if kind==CLIMBER else kind
	var m := ShaderMaterial.new()
	m.shader=preload("rain_blades.gdshader")
	m.set_shader_parameter("family",kind)
	m.set_shader_parameter("daylight",light_mix)
	m.set_shader_parameter("sheath",preload("res://worlds/brumere/nature/canopy/knotted_pine_bark_diff_2k.jpg"))
	m.set_shader_parameter("rind",preload("../materials/scans/textures/tree_small_02_branch_diff_1k.jpg"))
	m.set_shader_parameter("fibre_n",preload("res://worlds/brumere/nature/canopy/knotted_pine_bark_nor_gl_2k.jpg"))
	m.set_shader_parameter("tissue",preload("../materials/canopy_detail/LeafSet024_2K-JPG_Color.jpg"))
	m.set_shader_parameter("forest_light",preload("../materials/monsoon/rainforest_trail_2k.hdr"))
	for key in ["diff","nor_gl","alpha","rough"]:
		var scale := "4k" if source==0 and key in ["diff","nor_gl"] else "2k"
		m.set_shader_parameter("plate_"+key,load(FOLDER+SOURCES[source]+key+"_"+scale+".jpg"))
	materials[kind]=m
	return m

func _vertex(p: Vector3,n: Vector3,v: Vector2,q: Vector2,c: Color) -> void:
	pos.append(p)
	norms.append(n)
	uv.append(v)
	leaf.append(q)
	pigment.append(c)

func _face(a: int,b: int,c: int,d: int) -> void:
	triangles.append(a)
	triangles.append(b)
	triangles.append(c)
	triangles.append(c)
	triangles.append(b)
	triangles.append(d)

func _stalk(a: Vector3,b: Vector3,bow: Vector3,r: float,end: float,tint: Color,steps: int,sides: int) -> void:
	var offset := pos.size()
	var axis := (b-a).normalized()
	var petiole := tint.a>.3
	var side := axis.cross(bow).normalized()
	var u := axis.cross(Vector3.FORWARD if absf(axis.z)<.9 else Vector3.RIGHT).normalized()
	for i in range(steps+1):
		var t := float(i)/steps
		var bend := .043*sin(tint.r*8.+tint.g*4.) if petiole else .023
		var p := a.lerp(b,t)+bow*(4.*t*(1.-t))+side*bend*sin(t*TAU)
		var normal := (b-a+bow*(4.-8.*t)+side*bend*TAU*cos(t*TAU)).normalized()
		var v := normal.cross(u).normalized()
		u=v.cross(normal)
		var color := tint
		color.b*=t*t
		for j in range(sides+1):
			var q := float(j)/sides
			var theta := TAU*q+.42*t+.25*tint.g
			var n := u*cos(theta)+v*sin(theta)
			var radius := lerpf(r,end,t)*(1.+.034*cos(3.*theta+1.8*t))
			if petiole:
				# Flared basal sheath, shallow longitudinal channel and
				# articulated pulvinus where the stalk enters the blade.
				radius*=1.+.42*pow(1.-t,5.)+.28*exp(-280.*(t-.935)*(t-.935))
				var groove := pow(maxf(.0,n.dot(Vector3.UP)),6.)
				radius*=1.-.19*groove
				n=(n+(n-Vector3.UP)*groove*.57).normalized()
			_vertex(p+n*radius,n,Vector2(q,t),Vector2(q,t),color)
			var k := offset+i*(sides+1)+j
			if i<steps and j<sides: _face(k,k+sides+1,k+1,k+sides+2)

func _sheaths(crown: Vector3,spin: float) -> void:
	# Overlapping leaf bases wrap around a tapered core. Outer sheaths
	# turn brown and split into narrow curling strips, exposing new growth.
	if level==2: return
	var rows := 16 if level==0 else 7
	var cols := 12 if level==0 else 5
	for i in (11 if level==0 else 7):
		var a := spin+2.399963*i
		var rot := Vector3(cos(a),0,sin(a))
		var grade := (.5+.5*sin(13.37*a+1.3))
		var dry := i>=6
		var bottom := -.04+.063*(i-6) if dry else -.08
		var height := .33+.28*grade if dry else .73+.24*grade
		var offset := pos.size()
		for k in range(rows+1):
			var t := float(k)/rows
			for j in range(cols+1):
				var q := float(j)/cols
				var x := 2.*q-1.
				var shoulder := t*(height-(.17+.09*grade)*x*x+.034*x*cos(a))
				var h := bottom+shoulder
				var mid := crown*h+Vector3(-.09,0.,.06)*(4.*h*(1.-h))
				var phi := x*(.92+.43*grade)*(1.-.53*t*t)+.29*(t-.5)
				var n := rot.rotated(Vector3.UP,phi)
				var relief := .016+.014*grade+.007*sin(19.*x+3.*t)
				var radius := lerpf(.219,.103,h)+relief-.082*pow(1.-t,4.)
				if dry:
					radius+=.017+(.09+.063*grade)*pow(t,3.)+.011*sin(21.*x+a)*t
					mid.y-=.43*pow(t,6.)*(1.-grade*.58)
					n=(n+Vector3.UP*t*t*(.09+.54*sin(x*11.+a))).normalized()
					mid.y-=.16*pow(t,5.)*maxf(0.,sin(17.*x+a))
				else:
					radius-=.024*pow(t,3.)
				var c := Color(.05+.14*grade if dry else .35+.52*grade,grade,0.,.22)
				_vertex(mid+n*radius,(n+.13*Vector3.UP*cos(x*16.)).normalized(),Vector2(q,t),Vector2(x,h),c)
				var idx := offset+k*(cols+1)+j
				if k>0 and j>0:
					if dry and t>.78 and sin(15.*j+9.4*i)>.81: continue
					_face(idx-cols-2,idx-cols-1,idx-1,idx)

func _keel(offset: int,rows: int,cols: int,first: int,span: float,c: Color) -> void:
	# Follow the actual underside vertices, sharing their wind weights.
	var begin := pos.size()
	var sides := 6
	for i in range(first,rows-2):
		var k := offset+i*(cols+1)+(cols>>1)
		var t := float(i-first)/(rows-first)
		var n := norms[k]
		var tangent := (pos[k+1]-pos[k-1]).normalized()
		var r := span*(.012 if form==SHIELD else .007)*pow(1.-t,.83)
		var color := Color(.62,c.g,pigment[k].b,.65)
		for j in range(sides+1):
			var q := float(j)/sides
			var around := tangent*cos(q*TAU)+n*sin(q*TAU)
			var v := pos[k]+r*(around-.51*n)
			_vertex(v,around,Vector2(q,t),Vector2(q,t),color)
			if j and i!=first:
				var a := begin+(i-first)*(sides+1)+j
				_face(a-sides-2,a-sides-1,a-1,a)

# Hand-measured centre lines on the original plates. Each window includes
# the petiole sinus and tip but excludes neighbouring leaves in the scan.
func _plate(slot: int,x: float,t: float) -> Vector2:
	var w := x
	if form==SHIELD:
		if slot%2==0:
			w*=1.-.49*smoothstep(.32,1.,t)
			var y := .402-.401*t
			var middle := .225+.02*maxf(t,0.)+.004*sin(t*6.2)
			# Keep the rear lobes clear of the stem and the next row.
			var cap := .513+.122*absf(x)
			return Vector2(middle+w*.204,y if t>=0. else lerpf(.402,cap,-t/.545))
		var y := .85-.396*t
		var middle := .625-.008*maxf(t,0.)+.005*sin(t*6.)
		var pad := smoothstep(.77,.989,y)
		var guard := lerpf(.205,.263,pad)
		w*=1.-.52*smoothstep(.42,1.,t)
		var rear := .889+.116*absf(x)
		return Vector2(middle+w*guard,y if t>=0. else lerpf(.85,minf(rear,.998),-t/.545))
	if form==STRIPE:
		var i := slot%4
		var base: Vector2=[Vector2(.237,.42),Vector2(.692,.419),Vector2(.237,.91),Vector2(.692,.916)][i]
		return base+Vector2(w*(.209-.055*t*t)-.028*t,-.407*t+.005*cos(t*5.))
	# The large paddle leaves use the centre of a broad scan, then split
	# across the secondary veins. The shorter epiphytes keep the full rim.
	if form==PLANTAIN:
		return Vector2(.692-t*.536,.854+.035*t+x*.091*pow(maxf(.001,sin(PI*t)),.56))
	if slot%2==0:
		return Vector2(.721-.68*t,.855+.039*t+(.134-.046*t*t)*w)
	var spread := .041+.068*smoothstep(.18,.45,t)
	return Vector2(.467+.525*t,.156-.021*sin(PI*t)+spread*w)

func _blade(joint: Vector3,forward: Vector3,span: float,halfwidth: float,angle: float,arc: float,twist: float,slot: int,seed: float,color: Color) -> void:
	var paddle := form==PLANTAIN
	var rows: int = ([48,14,6] if paddle else [36,12,5])[level]
	var cols: int = [20,6,2][level]
	var axis := forward.cross(Vector3.UP)
	var start := -.545 if form==SHIELD else (-.012 if form==STRIPE else 0.)
	var offset := pos.size()
	for i in range(rows+1):
		var t := lerpf(start,1.,float(i)/rows)
		if form==SHIELD:
			var sinus := roundi(rows*.35)
			t=start*(1.-float(i)/sinus) if i<=sinus else (i-sinus)/float(rows-sinus)
		# Integrating the tangent keeps a fixed arclength when changing droop.
		var pitch := angle-arc*t
		var along := forward*cos(pitch)+Vector3.UP*sin(pitch)
		var mid := joint+(forward*(sin(angle)-sin(pitch))+Vector3.UP*(cos(pitch)-cos(angle)))*(span/arc)
		mid+=axis*(.053*span*t*t*sin(seed))
		var lateral := axis.rotated(along,twist*t+.046*sin(9.*t+seed))
		var up := lateral.cross(along)
		var extent := halfwidth
		if paddle:
			extent*=.16+.84*pow(maxf(0.,sin(PI*pow(t,.87))),.42)
		elif form==SHIELD:
			extent*=1.-.44*smoothstep(.32,1.,t)
		elif form==STRIPE:
			extent*=1.-.24*t*t
		for j in range(cols+1):
			var x := float(j)*2./cols-1.
			var edge := absf(x)
			var rip := sin(13.*t+seed+1.8*x)*.061+sin(29.*t+seed-x*3.)*.032
			var fold := .146*edge+edge*edge*(rip-.295-.085*sin(seed+3.*t))
			if form==SHIELD:
				# The two halves do not develop in perfect symmetry.
				fold+=.072*x*sin(seed+4.2*t)+.023*edge*sin(36.*t+seed*2.-9.*edge)
				fold-=.16*maxf(.0,-t)*edge*(1.+.43*sin(seed+x))
			if paddle:
				fold+=.035*edge*sin(31.*t+seed+signf(x)*1.4)
			fold+=.015*exp(-edge*26.)
			var p := mid+extent*(lateral*x+up*fold)
			var q := t
			if paddle:
				q+=.054*edge*(1.-t)*sin(t*PI)
				p+=along*((q-t)*span)
				# Split one margin independently of the other, leaving the
				# central load-bearing bands of tissue attached.
				var cut := sin(floor(t*18.)*43.77+seed*11.+signf(x)*19.5)
				if level==0 and cut>.35:
					p-=up*maxf(edge-.28,0.)*cut*.36*extent
					p+=along*maxf(edge-.26,0.)*cut*.059*extent
			var c := color
			c.b+=minf(.65,.38*t*t+.16*edge)
			_vertex(p,up,_plate(slot,x,q),Vector2(x,t),c)
			if not i or not j: continue
			var k := pos.size()-1
			_face(k-cols-2,k-cols-1,k-1,k)
	# Smooth geometry normals across rows. Preserve the sharp centre keel.
	for i in range(rows+1):
		for j in range(cols+1):
			var k := offset+i*(cols+1)+j
			var lat := pos[mini(k+1,k+cols-j)]-pos[maxi(k-1,k-j)]
			var along := pos[k+(cols+1 if i<rows else 0)]-pos[k-(cols+1 if i>0 else 0)]
			var n := lat.cross(along).normalized()
			if n.length_squared()>.8: norms[k]=n

	if level==0 and (form==SHIELD or paddle):
		_keel(offset,rows,cols,roundi(rows*.35) if form==SHIELD else 0,span,color)

func mesh(kind: int,style: int,lod: int) -> ArrayMesh:
	var key := Vector3i(kind,style,lod)
	if meshes.has(key): return meshes[key]
	level=lod
	form=kind
	var rng := RandomNumberGenerator.new()
	rng.seed=7927+kind*339+style*991
	var count: int = [7,11,8,9][kind]
	var base := Vector3.ZERO
	var angle := rng.randf()*TAU
	if kind==PLANTAIN:
		base=Vector3(.24*cos(angle),3.07+style*.61,.24*sin(angle))
		_stalk(-Vector3.UP*.32,base,Vector3(-.09,0.,.06),.24,.115,Color(.5,.35,.0,.13),[12,6,3][level],[18,9,5][level])
		if level==0:
			# Capture just the curved core, before adding flexible sheaths
			# and the long overhanging leaf stalks.
			var shell:=PackedVector3Array()
			for id in triangles: shell.append(pos[id])
			var contact:=ConcavePolygonShape3D.new()
			contact.backface_collision=true
			contact.set_faces(shell)
			plantain_stems[style]=contact
		_sheaths(base,angle)
	for i in count:
		var age := i/float(count-1)
		var phi := angle+i*2.39996+rng.randf_range(-.16,.16)
		var d := Vector3(cos(phi),0.,sin(phi))
		var size := rng.randf_range(.81,1.18)*(1.-.23*pow(1.-age,5.))
		var rise: float = [1.64,.83,.91,.47][kind]*size*(1.16-.69*age)
		var reach: float = [.86,.93,.42,.34][kind]*size*(.30+age*.86)
		var stem: float = [.036,.066,.011,.012][kind]*size
		var lift: float = [.79,1.31,.95,1.13][kind]-age*1.04+rng.randf_range(-.18,.15)
		var sweep: float = [.76,1.54,1.1,1.22][kind]*rng.randf_range(.61,1.27)
		var length: float = [1.04,2.86,.69,.86][kind]*size
		var width: float = [.577,.56,.319,.242][kind]*size*rng.randf_range(.83,1.07)
		var twist := rng.randf_range(-.46,.46)
		var seed := rng.randf_range(0.,6.28)
		if level==2 and i%3==1: continue
		var start := base*.9-Vector3.UP*.072
		if kind==SHIELD:
			start+=d*(.041+.063*age)
			stem*=.88+.15*age
			length*=.90+.09*cos(seed)
			width*=.81+.17*sin(seed*2.14)
		if kind==PLANTAIN:
			start=base*(.96-.115*age)
			lift+=.12
		var joint := start+Vector3.UP*rise+d*reach
		var tone := Color(.5+.41*cos(seed),age,.17,.5)
		_stalk(start,joint,(-d*rise+Vector3.UP*reach)*.116,stem,stem*.51,tone,[17,6,2][level],[14,6,4][level])
		tone.a=1.
		_blade(joint,d,length,width,lift,sweep,twist,i+style,seed,tone)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=pos
	a[Mesh.ARRAY_NORMAL]=norms
	a[Mesh.ARRAY_TEX_UV]=uv
	a[Mesh.ARRAY_TEX_UV2]=leaf
	a[Mesh.ARRAY_COLOR]=pigment
	a[Mesh.ARRAY_INDEX]=triangles
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	result.surface_set_material(0,_material(kind))
	meshes[key]=result
	pos.clear()
	norms.clear()
	uv.clear()
	leaf.clear()
	pigment.clear()
	triangles.clear()
	return result
