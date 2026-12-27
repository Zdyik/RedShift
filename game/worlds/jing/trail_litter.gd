extends RefCounted
## Near, non-colliding gravel and broken wood. One pair of small mesh
## prototypes serves the entire atlas. All instances belong to their land tile.
const Cover = preload("groundcover.gd")
var gravel: ArrayMesh
var twigs: ArrayMesh

func setup() -> void:
	gravel = _prototype(false)
	twigs = _prototype(true)

func _prototype(wood: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 46221 if wood else 38372
	if wood:
		var fork := Vector3(.041,.016,.012)
		var end := Vector3(.154,.006,-.041)
		_stick(st,Vector3(-.207,.004,-.033),fork,.013,.009)
		_stick(st,fork,end,.009,.006)
		_stick(st,end,Vector3(.239,.009,-.038),.006,.004)
		_stick(st,fork,Vector3(.109,.014,.091),.005,.002)
		_stick(st,Vector3(-.1,.003,.135),Vector3(-.025,.003,.17),.004,.002)
	else:
		for i in 9:
			var angle := rng.randf()*TAU
			var offset := Vector3(cos(angle),0.,sin(angle))*(0. if i==0 else rng.randf_range(.071,.267))
			var size := .061 if i==0 else rng.randf_range(.009,.033)
			var tone := rng.randf_range(.32,.96)
			var aspect := Vector3(1.,rng.randf_range(.34,.68),rng.randf_range(.52,.97))
			var rim := PackedVector3Array()
			for j in 6:
				var a := float(j)*TAU/6.+rng.randf_range(-.17,.17)
				rim.append(Vector3(cos(a),-.31,sin(a))*rng.randf_range(.75,1.14))
			var top := Vector3(.21,.94,-.18)
			for j in 6:
				var l := rim[j]
				var r := rim[(j+1)%6]
				var h := l*Vector3(.68,0.,.76)+Vector3(.086,.48+.12*sin(j*2.),-.09)
				var g := r*Vector3(.68,0.,.76)+Vector3(.086,.48+.12*sin((j+1)%6*2.),-.09)
				for v: Vector3 in [l,r,h,h,r,g,h,g,top]:
					var n := Vector3(v.x,maxf(.19,v.y*1.94+.43),v.z)/aspect
					var shade := tone*smoothstep(-.68,.55,v.y)
					st.set_normal(n.normalized())
					st.set_color(Color(shade,shade,shade,clampf(v.y+.36,0.,1.)))
					st.set_uv(Vector2(.83*v.x+.32*v.y,v.z+.51*v.y)*size*3.1+Vector2(0.,i*.16))
					st.add_vertex(offset+v*size*aspect)
	st.index()
	var mat := ShaderMaterial.new()
	mat.shader = preload("trail_litter.gdshader")
	mat.set_shader_parameter("twig",wood)
	if wood:
		mat.set_shader_parameter("grain",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
		mat.set_shader_parameter("relief",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
	else:
		mat.set_shader_parameter("grain",preload("materials/mossy_rock_diff_1k.jpg"))
		mat.set_shader_parameter("relief",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	st.set_material(mat)
	return st.commit()

func _stick(st: SurfaceTool,a: Vector3,b: Vector3,ra: float,rb: float) -> void:
	var axis := a.direction_to(b)
	var side := axis.cross(Vector3.UP).normalized()
	for i in 5:
		for k: int in [0,1,2,2,1,3]:
			var u := float(k%2)
			var v := (i+floorf(k*.5))*.2
			var n := side*cos(v*TAU)+axis.cross(side)*sin(v*TAU)
			var tone := .51+.31*n.y
			st.set_normal(n)
			st.set_uv(Vector2(v*.063,u*a.distance_to(b)*1.9))
			st.set_color(Color(tone,tone,tone,.5+.48*n.y))
			st.add_vertex(a.lerp(b,u)+n*lerpf(ra,rb,u))

func scatter(tile: Node3D,origin: Vector2,atlas,verts: PackedVector3Array,
		masks: PackedVector2Array,fields: PackedVector2Array,colors: PackedColorArray,step: int) -> void:
	var site: Dictionary = atlas.sites[atlas.cell(origin+Vector2(32.,32.))]
	var delta: Vector2 = origin-site.pos
	var city: int = site.city
	var focus := (delta+Vector2(32.,32.)).abs()
	if city>=0 and maxf(focus.x,focus.y)<462.: return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i(origin))+290534
	# Smaller culling cells avoid submitting thousands of already faded
	# fragments from the corners of a terrain tile in four shadow cascades.
	var side := (step-1)>>1
	for quadrant in 4:
		var row := (quadrant>>1)*side
		var column := (quadrant&1)*side
		var chips: Array[Transform3D] = []
		var sticks: Array[Transform3D] = []
		var chip_slope := PackedColorArray()
		var wood_slope := PackedColorArray()
		for z in range(row,row+side):
			for x in range(column,column+side):
				var k := x+z*step
				var a := verts[k]
				if masks[k].y!=0. or fields[k].x>.09 or a.y<.48 or a.y>300.: continue
				var road := .5*(masks[k].x+masks[k+step+1].x)
				if road>6. and colors[k].a<.06: continue
				var local := delta+Vector2(a.x+1.,a.z+1.)
				var reach := maxf(absf(local.x),absf(local.y))
				if city>=0:
					if reach<511. or (city<2 and Cover.KEEP_OUT[0].has_point(local)): continue
					if city>0 and Cover.KEEP_OUT[city].has_point(local): continue
				elif reach<81. or (site.sacred and local.distance_to(atlas.TREE)<30.): continue
				var pitch := Vector2(verts[k+1].y-a.y,verts[k+step].y-a.y)*.5
				var bend := (verts[k+step+1].y-a.y)*.5-pitch.x-pitch.y
				if maxf(pitch.length_squared(),(pitch+Vector2.ONE*bend).length_squared())>.66: continue
				var edge := 1.-smoothstep(3.4,6.,road)
				var pool := clampf(.096+.59*edge+.19*colors[k].b+.26*pitch.length(),.08,.89)
				if rng.randf()>pool: continue
				var amount := rng.randi_range(2,5) if edge>.35 else 1
				for i in amount:
					var wood := road>1.8 and rng.randf()<(.54-.42*edge)
					var scale := rng.randf_range(.54,1.32)
					if road<1.66: scale *= .65
					var pad := .31*scale
					var uv := Vector2(rng.randf_range(pad,2.-pad),rng.randf_range(pad,2.-pad))
					var diagonal := uv.x+uv.y-2.
					var y := uv.dot(pitch)+maxf(0.,diagonal)*bend
					var basis := Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*scale)
					var pose := Transform3D(basis,a+Vector3(uv.x,y,uv.y))
					var plane := Color(pitch.x,pitch.y,diagonal,bend)
					if wood:
						sticks.append(pose)
						wood_slope.append(plane)
					else:
						chips.append(pose)
						chip_slope.append(plane)
		_batch(tile,gravel,chips,chip_slope,"Gravel%d"%quadrant)
		_batch(tile,twigs,sticks,wood_slope,"Twigs%d"%quadrant)

func _batch(tile: Node3D,mesh: ArrayMesh,poses: Array[Transform3D],planes: PackedColorArray,label: String) -> void:
	if poses.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in poses.size():
		mm.set_instance_transform(i,poses[i])
		mm.set_instance_custom_data(i,planes[i])
	var draw := MultiMeshInstance3D.new()
	draw.name = label
	draw.multimesh = mm
	draw.visibility_range_end = 46.
	draw.extra_cull_margin = .63
	tile.add_child(draw)
