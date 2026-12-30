extends RefCounted
## The nearest terrain tiles own their grass. Each instance spans a 2 m
## terrain quad and carries the two triangles' gradients to the vertex shader.
## A light-only set of tapered triangles follows the same wind near the eye.
const SUBDIV := 8
const MASK_RES := 80
const KEEP_OUT := [
	Rect2(-11.,578.,22.,157.),
	Rect2(34.,534.,191.,116.),
	Rect2(540.,418.,204.,83.)
]
var tuft: ArrayMesh
var silhouette: ArrayMesh
var midslope: ArrayMesh

func setup(surface: ShaderMaterial) -> void:
	# Cache the short-range sky occlusion of an entire clump mesh once.
	# The terrain undoes the same per-quad UV shift as the grass shader.
	var shade := Image.create(MASK_RES,MASK_RES,false,Image.FORMAT_R8)
	tuft = _clumps(shade)
	shade.generate_mipmaps()
	surface.set_shader_parameter("root_shade",ImageTexture.create_from_image(shade))

func _stamp(shade: Image, center: Vector2) -> void:
	var at := center*MASK_RES-Vector2(.5,.5)
	for i in range(-8,9):
		for j in range(-8,9):
			var px := roundi(at.x)+i
			var py := roundi(at.y)+j
			var d := Vector2(px,py).distance_squared_to(at)
			if d>64.: continue
			var value := .62*exp(-d*.12)+.38*exp(-d*.042)
			px = posmod(px,MASK_RES)
			py = posmod(py,MASK_RES)
			shade.set_pixel(px,py,Color(maxf(value,shade.get_pixel(px,py).r),0.,0.))

func _clumps(shade: Image) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 379741
	var low := RandomNumberGenerator.new()
	low.seed = 179351
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var roots := PackedVector2Array()
	var blade := PackedVector2Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var shape := PackedInt32Array()
	# Each plant has several blades radiating from one crown. Ragged
	# collars, dry outer shoots and the shorter wide leaves share one pass.
	for i in 26:
		var center := Vector2(rng.randf(),rng.randf())
		_stamp(shade,center)
		var broad := i%8==2
		var height := rng.randf_range(.22,.53) * (.54 if broad else 1.)
		var spin := rng.randf()*TAU
		var age := rng.randf()*.45
		for j in 6:
			var angle := spin+2.4*j+rng.randf_range(-.39,.39)
			var axis := Vector3(cos(angle),0.,sin(angle))
			var side := Vector3.UP.cross(axis)
			# Outer, older blades turn over at the shoulder. Two longer
			# arcs per crown get an extra section for their drooping tips.
			var outer := (j+rng.randf())/6.
			var out := height*(.21+.86*outer)
			var base := (center+Vector2(axis.x,axis.z)*out*.103).posmod(1.)
			var h := height*rng.randf_range(.77,1.21)
			var a := Vector3(base.x*2.,-.018,base.y*2.)
			var width := rng.randf_range(.0033,.0076)*(1.52 if broad else 1.)
			var curl := rng.randf_range(-1.18,1.18)
			var dry := .12*outer if broad else age+.28*outer+rng.randf()*.32
			var rank := rng.randf()
			var segments := 3 if broad or j==1 or j==5 else 2
			# One tapered silhouette per tall blade. The base and tip are
			# the same vertices as the full mesh, so the tips track the gusts.
			var first := points.size()
			shape.append_array(PackedInt32Array([first,first+segments*2,first+1]))
			for section in segments+1:
				var f := float(section)/segments
				var k := points.size()
				var sweep := out*f*(.19+.81*f)
				# The dry outer leaves arch and roll outwards. Green axial
				# shoots stand up, retaining a thinner tip above the crown.
				var arch := .12+.74*outer*outer+.26*dry*outer
				var rise := h*f*(1.16-arch*f)
				var mid := a+axis*sweep+Vector3.UP*rise+side*(curl*sweep*.23*f)
				var span := side.rotated((axis+Vector3.UP).normalized(),curl*f)
				var w := width*((.52+sin(PI*f)*.81) if broad else 1.-.59*f)
				if section<segments:
					idx.append_array(PackedInt32Array([k,k+2,k+1]))
					if section+1<segments: idx.append_array(PackedInt32Array([k+1,k+2,k+3]))
				for edge in (1 if section==segments else 2):
					var x := 0. if section==segments else edge*2.-1.
					points.append(mid+span*w*x)
					normals.append((Vector3.UP+axis*(.79-.72*f)+span*x*.54).normalized())
					roots.append(base)
					blade.append(Vector2(x,clampf(h*2.,0.,1.)))
					colors.append(Color(f,dry,rank,1. if broad else 0.))
		# Trade two straight basal blades for a rolled blade at each
		# crown. Preserve the overall near-field triangle budget.
		for j in 12:
			var angle := low.randf()*TAU
			var offset := Vector2.from_angle(angle)*low.randf_range(.018,.212)
			var base := (center+offset).posmod(1.)
			var axis := Vector3(cos(angle),0.,sin(angle))
			var side := Vector3.UP.cross(axis)*low.randf_range(.0039,.0095)
			var h := low.randf_range(.085,.265)
			var a := Vector3(base.x*2.,-.016,base.y*2.)
			var tip := a+axis*h*low.randf_range(.51,1.38)+Vector3.UP*h
			var k := points.size()
			var dry := age+low.randf()*.47
			var rank := low.randf()
			var rolled := j==0
			points.append_array(PackedVector3Array([a-side,a+side]))
			idx.append_array(PackedInt32Array([k,k+2,k+1]))
			if rolled:
				var fold := a.lerp(tip,.42)+Vector3.UP*h*.63
				var rim := side.rotated(axis,.51+rank*.89)
				points.append_array(PackedVector3Array([fold-rim,fold+rim]))
				tip += axis*h*.42-Vector3.UP*h*.32
				idx.append_array(PackedInt32Array([k+1,k+2,k+3,k+2,k+4,k+3]))
			points.append(tip)
			var last := 4 if rolled else 2
			for v in last+1:
				var f := float(v>>1)*2./last
				var x := 0. if v==last else (v%2)*2.-1.
				normals.append((Vector3.UP+axis*(.69-.54*f)+side.normalized()*.45*x).normalized())
				roots.append(base)
				blade.append(Vector2(x,h*2.))
				colors.append(Color(f,dry,rank,.37))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = blade
	arrays[Mesh.ARRAY_TEX_UV2] = roots
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var weave := ShaderMaterial.new()
	weave.shader = preload("groundcover.gdshader")
	mesh.surface_set_material(0,weave)
	# Compact the shadow stream so graphics drivers need only three
	# vertices per blade. Keep basal shoots out of the shadow passes.
	for layer in [1,2]:
		var proxy := SurfaceTool.new()
		proxy.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in shape.size():
			# Two out of the six blades in each crown remain past 25 m.
			if layer==2 and (j/3)%3!=1: continue
			var i := shape[j]
			proxy.set_normal(normals[i])
			proxy.set_uv(blade[i])
			proxy.set_uv2(roots[i])
			proxy.set_color(colors[i])
			var point := points[i]
			if layer==2:
				# Broaden the foot around the actual root, not the tile centre.
				var v := point-Vector3(roots[i].x*2.,0.,roots[i].y*2.)
				point += Vector3(v.x,0.,v.z)*(1.-colors[i].r)*5.3
			proxy.add_vertex(point)
		var mat := weave.duplicate() as ShaderMaterial
		mat.set_shader_parameter("layer",layer)
		proxy.set_material(mat)
		if layer==1: silhouette = proxy.commit()
		else: midslope = proxy.commit()
	return mesh

func plant(tile: Node3D, origin: Vector2, atlas, verts: PackedVector3Array,
		masks: PackedVector2Array, fields: PackedVector2Array,
		colors: PackedColorArray, stride: int) -> void:
	var site: Dictionary = atlas.sites[atlas.cell(origin+Vector2(32,32))]
	var city: int = site.city
	var delta: Vector2 = origin-site.pos
	var focus := (delta+Vector2(32,32)).abs()
	if city>=0 and maxf(focus.x,focus.y)<463.: return
	var count := (stride-1)/SUBDIV
	for row in count:
		for col in count:
			var starts := PackedVector3Array()
			var planes := PackedColorArray()
			for i in SUBDIV:
				for j in SUBDIV:
					var k := (row*SUBDIV+i)*stride+col*SUBDIV+j
					var p := verts[k]
					if p.y<.43 or p.y>317. or fields[k].x>.15 or masks[k].y!=0.: continue
					var road := minf(minf(masks[k].x,masks[k+1].x),minf(masks[k+stride].x,masks[k+stride+1].x))
					if road<2.9: continue
					var local := delta+Vector2(p.x+1.,p.z+1.)
					var reach := maxf(absf(local.x),absf(local.y))
					if city>=0:
						if reach<496. or (reach<568. and minf(absf(local.x),absf(local.y))<6.): continue
						if city<2 and KEEP_OUT[0].has_point(local): continue
						if city>0 and KEEP_OUT[city].has_point(local): continue
					elif reach<77. or (site.sacred and local.distance_to(atlas.TREE)<29.): continue
					var dx := verts[k+1].y-p.y
					var dz := verts[k+stride].y-p.y
					var bend := verts[k+stride+1].y-p.y-dx-dz
					var incline := maxf(Vector2(dx,dz).length_squared(),Vector2(dx+bend,dz+bend).length_squared())
					if incline>3.4: continue
					# Keep the full walking width clear even on a diagonal, then
					# grade from short verge to long meadow on alternating shoulders.
					var verge := 5.25+1.41*(colors[k].r-.5)
					var cover := (1.-smoothstep(.86,3.4,incline))*smoothstep(2.9,verge,road)
					cover *= smoothstep(.43,1.9,p.y)*(1.-smoothstep(218.,317.,p.y))
					if cover<.08: continue
					colors[k].a=cover
					starts.append(p)
					# Reuse the terrain's woodland density, concavity and bank
					# elevation. Six bits of cover and four of moisture fit in
					# the spare channel even with half-precision instance data.
					var damp := .44+1.37*(colors[k].r-.5)+.82*(colors[k].b-.5)
					damp += .28*(1.-smoothstep(1.,8.,p.y))
					var packed := roundi(cover*63.)*16+roundi(clampf(damp,0.,1.)*15.)
					planes.append(Color(dx,dz,bend,packed/1024.))
			if starts.is_empty(): continue
			# Fill one transform stream for all three meshes. Avoid reading
			# back a live GPU buffer when a terrain tile streams in.
			var data := PackedFloat32Array()
			data.resize(starts.size()*16)
			for i in starts.size():
				var j := i*16
				data[j] = 1.
				data[j+5] = 1.
				data[j+10] = 1.
				data[j+3] = starts[i].x
				data[j+7] = starts[i].y
				data[j+11] = starts[i].z
				data[j+12] = planes[i].r
				data[j+13] = planes[i].g
				data[j+14] = planes[i].b
				data[j+15] = planes[i].a
			# Each range includes a half-diagonal plus padding on slopes.
			_submit(tile,tuft,data,38.)
			_submit(tile,silhouette,data,26.)
			_submit(tile,midslope,data,77.)

func _submit(tile: Node3D,mesh: Mesh,data: PackedFloat32Array,limit: float) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = data.size()/16
	mm.buffer = data
	var draw := MultiMeshInstance3D.new()
	draw.multimesh = mm
	draw.visibility_range_end = limit
	draw.extra_cull_margin = 3.
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mesh==silhouette:
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	tile.add_child(draw)
