extends RefCounted
## The nearest terrain tiles own their grass. Each instance spans a 2 m
## terrain quad and carries the two triangles' gradients to the vertex shader.
## Living blades cast directly in the close field. The coarser meadow uses
## a separate light-only draw so the caster range can end before the horizon.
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
	var nursery := RandomNumberGenerator.new()
	nursery.seed=54173
	var duff := RandomNumberGenerator.new()
	duff.seed=44013
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var roots := PackedVector2Array()
	var blade := PackedVector2Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var simple := PackedInt32Array()
	var middle := PackedInt32Array()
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
			var width := rng.randf_range(.0031,.0061)*(1.68 if broad else .95)
			var curl := rng.randf_range(-1.18,1.18)
			var dry := .12*outer if broad else age+.28*outer+rng.randf()*.32
			var rank := rng.randf()
			var segments := 8 if broad or j==1 or j==5 else 6
			# The distant meadow uses the same blade roots and tip positions.
			var first := points.size()
			shape.append_array(PackedInt32Array([first,first+segments*2,first+1]))
			# The middle list reuses alternate rings down to the same pointed tip.
			for part in range(0,segments,2):
				var ring := first+part*2
				middle.append_array(PackedInt32Array([ring,ring+4,ring+1]))
				if part+2<segments: middle.append_array(PackedInt32Array([ring+1,ring+4,ring+5]))
			var shoulder := first+2*(segments>>1)
			simple.append_array(PackedInt32Array([first,shoulder,first+1,first+1,shoulder,shoulder+1,shoulder,first+segments*2,shoulder+1]))
			for section in segments+1:
				var f := float(section)/segments
				var k := points.size()
				var sweep := out*f*(.29+.71*f)+sin(PI*f)*.018*curl
				# The dry outer leaves arch and roll outwards. Green axial
				# shoots stand up, retaining a thinner tip above the crown.
				var arch := .14+.69*outer*outer+.19*dry*outer
				var rise := h*f*(1.09-arch*f*f)+h*.11*sin(f*PI)
				var mid := a+axis*sweep+Vector3.UP*rise+side*(curl*sweep*.32*f)
				var along := (axis*(out*(.29+1.42*f)+cos(PI*f)*.018*PI*curl)+Vector3.UP*h*(1.09-3.*arch*f*f+.346*cos(f*PI))+side*curl*out*.32*f*(.58+2.13*f)).normalized()
				var span := side.rotated(along,curl*(f*f+.19))
				var face := along.cross(span)
				if face.y<0.: face = -face
				var w := width*((.26+sin(PI*f)*1.89) if broad else .66+.62*sin(PI*f)-.48*f*f)
				if section<segments:
					idx.append_array(PackedInt32Array([k,k+2,k+1]))
					if section+1<segments: idx.append_array(PackedInt32Array([k+1,k+2,k+3]))
				for edge in (1 if section==segments else 2):
					var x := 0. if section==segments else edge*2.-1.
					points.append(mid+span*w*x)
					normals.append((Vector3.UP*.83+face*.57+axis*(.39-.35*f)+span*x*(.42+.28*rank)).normalized())
					roots.append(base)
					blade.append(Vector2(x,clampf(h*2.,0.,1.)))
					colors.append(Color(f,dry,rank,1. if broad else 0.))
		# Small shoots arch back towards the soil. Preserve the same tip
		# and root in the projected-size index stream.
		for j in 12:
			var angle := low.randf()*TAU
			var offset := Vector2.from_angle(angle)*low.randf_range(.018,.212)
			var base := (center+offset).posmod(1.)
			var axis := Vector3(cos(angle),0.,sin(angle))
			var side := Vector3.UP.cross(axis)*low.randf_range(.0033,.0074)
			var h := low.randf_range(.085,.265)
			var a := Vector3(base.x*2.,-.016,base.y*2.)
			var tip := a+axis*h*low.randf_range(.51,1.38)+Vector3.UP*h
			var k := points.size()
			var dry := age+low.randf()*.47
			var rank := low.randf()
			var drop := low.randf_range(.19,.63)
			var lean := .37+.48*rank
			# A curved blade with a narrow tip avoids the sharp elbow of
			# the old two-section ribbon close to a crouched camera.
			simple.append_array(PackedInt32Array([k,k+8,k+1]))
			middle.append_array(PackedInt32Array([k,k+4,k+1,k+1,k+4,k+5,k+4,k+8,k+5]))
			for step in 5:
				var f := step*.25
				var p := a.lerp(tip,f*(.32+.68*f))
				p += Vector3.UP*h*(.59*sin(PI*f)-drop*f*f+.21*f)
				var rim := side.rotated(axis,lean*f)*(.63+.48*sin(f*PI)-.43*f*f)
				var first := points.size()
				if step<4:
					idx.append_array(PackedInt32Array([first,first+2,first+1]))
					if step<3: idx.append_array(PackedInt32Array([first+1,first+2,first+3]))
				for v in (1 if step==4 else 2):
					var x := 0. if step==4 else (v*2.-1.)
					points.append(p+rim*x)
					normals.append((Vector3.UP+axis*(.69-.63*f)+rim.normalized()*.51*x).normalized())
					roots.append(base)
					blade.append(Vector2(x,h*2.))
					colors.append(Color(f,dry,rank,.37))
		# The lowest shoots fill the bare collars at eye level. They share
		# main and shadow indices, but drop out of the distant LODs.
		for j in 15:
			var a := nursery.randf_range(-.24,.24)+spin+j*2.4
			var ray := Vector3(cos(a),0.,sin(a))
			var distance_m := nursery.randf_range(.013,.097)
			var foot := (center+Vector2(ray.x,ray.z)*distance_m).posmod(1.)
			var origin := Vector3(foot.x*2.,-.009,foot.y*2.)
			var straw := j%5==1
			var wet := nursery.randf()
			var size := .048+.094*wet
			var length_m := size*(1.11 if straw else .48+wet*.76)
			var width_m := nursery.randf_range(.0031,.0093)
			var rank := nursery.randf()
			var side := Vector3.UP.cross(ray)*width_m
			for ring in 4:
				var f := ring/3.
				var lift := size*(.69*f+.41*sin(f*PI))*(.25 if straw else 1.)
				var p := origin+ray*length_m*f+Vector3.UP*lift
				var k := points.size()
				if ring<3: idx.append_array(PackedInt32Array([k,k+2,k+1]))
				if ring<2: idx.append_array(PackedInt32Array([k+1,k+2,k+3]))
				for edge in (1 if ring==3 else 2):
					var x := 0. if ring==3 else edge*2.-1.
					points.append(p+side*x*(1.-.59*f*f))
					normals.append((Vector3.UP+ray*.31+side.normalized()*x*.49).normalized())
					roots.append(foot)
					blade.append(Vector2(x,size))
					colors.append(Color(f,.97 if straw else rank*.58,rank,.68))
		if i%3==1:
			# Low trifoliate mats sit between the taller crowns. The two
			# folded halves meet along a bright spine with a notched apex.
			for stool in 8:
				var a := spin+stool*2.4
				var foot := (center+Vector2.from_angle(a)*nursery.randf_range(.03,.19)).posmod(1.)
				var origin := Vector3(foot.x*2.,-.008,foot.y*2.)
				var rank := nursery.randf()
				var size := .028+rank*.026
				var stem := origin+Vector3.UP*(.051+rank*.063)
				var k := points.size()
				for v in [origin-Vector3.RIGHT*.0018,origin+Vector3.RIGHT*.0018,stem]:
					points.append(v)
					normals.append(Vector3.UP)
					roots.append(foot)
					blade.append(Vector2(0.,size))
					colors.append(Color(.42,.11,rank,.68))
				idx.append_array(PackedInt32Array([k,k+2,k+1]))
				for leaf in 3:
					var theta := a+leaf*TAU/3.+.16*sin(stool+leaf)
					var ray := Vector3(cos(theta),.18+.31*sin(theta),sin(theta))
					var side := Vector3.UP.cross(ray).normalized()
					var id := (leaf+stool+i)%3
					var from: Vector2 = [Vector2(.187,.182),Vector2(.652,.201),Vector2(.214,.606)][id]
					var to: Vector2 = [Vector2(.217,.362),Vector2(.679,.393),Vector2(.239,.804)][id]
					for ring in 6:
						var f := ring*.2
						var w := .075+.51*sin(f*1.96)
						for edge:float in [-1.,0.,1.]:
							var lip := (.13+.12*cos(theta))*absf(edge)+.17*sin(f*PI)
							var v := stem+size*(ray*f+side*w*edge+Vector3.UP*lip)
							k=points.size()
							if ring<5 and edge<1.: idx.append_array(PackedInt32Array([k,k+3,k+1,k+1,k+3,k+4]))
							points.append(v)
							normals.append((Vector3.UP-side*edge*.47+ray*(f-.48)).normalized())
							roots.append(foot)
							blade.append(from.lerp(to,f)+Vector2(edge*w*.19,0.))
							colors.append(Color(.23+.77*f,.05,rank,.78))
		# Loose leaves curl off the substrate. Shared ground anchors keep
		# them in the same register as the root shadows and foot pressure.
		# They never enter the simplified meadow stream.
		for n in 3:
			var a := duff.randf()*TAU
			var ray := Vector3(cos(a),0.,sin(a))
			var side := Vector3.UP.cross(ray)
			var foot := (center+Vector2.from_angle(duff.randf()*TAU)*duff.randf_range(.023,.193)).posmod(1.)
			var anchor := Vector3(foot.x*2.,0.,foot.y*2.)
			var rank := duff.randf()
			var length_m := duff.randf_range(.076,.205)
			var id := (i+n)%3
			var root: Vector2 = [Vector2(.09,.404),Vector2(.27,.396),Vector2(.416,.371)][id]
			var tip: Vector2 = [Vector2(.087,.016),Vector2(.275,.012),Vector2(.404,.021)][id]
			var radius: float = [.071,.092,.069][id]
			var twist := duff.randf_range(-.4,.4)
			var curl := duff.randf_range(.04,.21)
			var decay := duff.randf()
			for row in 5:
				var f := row*.25
				var width_m := length_m*radius*2.75
				for v in 3:
					var x := float(v-1)
					var k := points.size()
					if row<4 and v<2:
						idx.append_array(PackedInt32Array([k,k+3,k+1,k+1,k+3,k+4]))
					var lip := curl*absf(x)*sin(PI*f)+.09*(f-.5)*(f-.5)+.062*twist*x*f
					points.append(anchor+ray*length_m*(f-.5)+side*width_m*(x+twist*f*f)+Vector3.UP*(.004+length_m*lip))
					normals.append((Vector3.UP-side*x*curl*3.+ray*(.38-f)*.31).normalized())
					roots.append(foot)
					blade.append(root.lerp(tip,f)+Vector2(radius*x,0.))
					colors.append(Color(f,decay,rank,.92))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = blade
	arrays[Mesh.ARRAY_TEX_UV2] = roots
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{.005:middle,.013:simple})
	var weave := ShaderMaterial.new()
	weave.shader = preload("groundcover.gdshader")
	weave.set_shader_parameter("sorrel",preload("materials/botany/shrub_sorrel_01_diff_1k.jpg"))
	weave.set_shader_parameter("sorrel_a",preload("materials/botany/shrub_sorrel_01_alpha_1k.jpg"))
	weave.set_shader_parameter("sorrel_n",preload("materials/botany/shrub_sorrel_01_nor_gl_1k.jpg"))
	weave.set_shader_parameter("blade_scan",preload("res://worlds/brumere/nature/meadow/grass_medium_01_diff_1k.jpg"))
	weave.set_shader_parameter("blade_straw",preload("materials/botany/grass_medium_01_dry_diff_1k.jpg"))
	weave.set_shader_parameter("blade_n",preload("materials/botany/grass_medium_01_nor_gl_1k.jpg"))
	weave.set_shader_parameter("fallen",preload("materials/forest/island_tree_02_leaves_diff_1k.jpg"))
	weave.set_shader_parameter("fallen_a",preload("materials/forest/island_tree_02_leaves_alpha_1k.jpg"))
	weave.set_shader_parameter("fallen_n",preload("materials/forest/island_tree_02_leaves_nor_gl_1k.jpg"))
	mesh.surface_set_material(0,weave)
	# Cast the real curled blade, stem or cutout up close. Only the
	# meadow beyond that uses tapered triangles, shared between passes.
	var proxy := SurfaceTool.new()
	proxy.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in shape.size():
		if (j/3)%2!=1: continue
		var i := shape[j]
		proxy.set_normal(normals[i])
		proxy.set_uv(blade[i])
		proxy.set_uv2(roots[i])
		proxy.set_color(colors[i])
		# Broaden the foot around the actual root, not the tile centre.
		var point := points[i]
		var v := point-Vector3(roots[i].x*2.,0.,roots[i].y*2.)
		point += Vector3(v.x,0.,v.z)*(1.-colors[i].r)*3.73
		proxy.add_vertex(point)
	var meadow := weave.duplicate() as ShaderMaterial
	meadow.set_shader_parameter("layer",2)
	proxy.set_material(meadow)
	midslope = proxy.commit()
	silhouette = midslope.duplicate() as ArrayMesh
	var caster := weave.duplicate() as ShaderMaterial
	caster.set_shader_parameter("layer",1)
	silhouette.surface_set_material(0,caster)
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
						if atlas.gate_basin(city,local,1.27):continue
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
			_submit(tile,silhouette,data,55.)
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
	if mesh==midslope:
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif mesh==silhouette:
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	tile.add_child(draw)
