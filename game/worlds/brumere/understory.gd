extends RefCounted
## One reusable patch per terrain quad, culled in 24 metre groups.
const Atlas = preload("atlas.gd")
const GROUP := 6
const SCANS := {
	"clumps":preload("nature/meadow/grass_medium_01_diff_1k.jpg"),
	"clumps_cut":preload("nature/meadow/grass_medium_01_alpha_1k.jpg"),
	"blades":preload("nature/meadow/grass_medium_02_diff_1k.jpg"),
	"blades_cut":preload("nature/meadow/grass_medium_02_alpha_1k.jpg"),
	"dock":preload("nature/meadow/weed_plant_02_diff_1k.jpg"),
	"dock_cut":preload("nature/meadow/weed_plant_02_alpha_1k.jpg"),
}
# The white bleed below each root in grass_medium_01 is UV padding.
# Stop at the stem bases or it produces short rectangular bars on soil.
const CLUMPS := [
	Vector4(.015,.868,.202,.975), Vector4(.213,.751,.475,.881),
	Vector4(.242,.901,.497,.979), Vector4(.584,.754,.807,.854), Vector4(.575,.878,.798,.991)]
var material := ShaderMaterial.new()
var crowns := ArrayMesh.new()
var leaves := ArrayMesh.new()
var reach := 86.
var shadows := false
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var tex := PackedVector2Array()
var roots := PackedVector2Array()
var weights := PackedColorArray()
var faces := PackedInt32Array()

# The guide is the centre vein of a leaf, from stem to tip. A bent strip
# takes its texture along this vein (some scanned leaves lie sideways).
func _strip(root: Vector2, direction: float, width: float, height: float,
		reach_out: float, bend: float, family: int, rect: Vector4, steps: int) -> void:
	var along := Vector3(cos(direction),0,sin(direction))
	var right := Vector3(-along.z,0,along.x)
	for row in steps+1:
		var t := float(row)/steps
		var base := along*(reach_out*t*t)+Vector3.UP*(height*t+bend*t*(1.-t))
		var idx := vertices.size()
		for side in 2:
			var lateral := float(side)-.5
			var taper := 1.-.83*t*t*t if family==1 else 1.
			vertices.append(base+right*(lateral*width*taper))
			normals.append((Vector3.UP+right*lateral+along*(.28+.55*t)).normalized())
			roots.append(root)
			weights.append(Color(family/3.,t,1.))
			if family==2:
				tex.append(Vector2(lerpf(rect.x,rect.z,t),lerpf(rect.y,rect.w,side)))
			else:
				tex.append(Vector2(lerpf(rect.x,rect.z,side),lerpf(rect.w,rect.y,t)))
		if row>0: faces.append_array(PackedInt32Array([idx-2,idx-1,idx,idx-1,idx+1,idx]))

func build(full: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 173629
	material.shader = preload("understory.gdshader")
	for id: String in SCANS: material.set_shader_parameter(id,SCANS[id])
	shadows = full
	if not full: reach = 56.
	material.set_shader_parameter("reach",reach)
	var accents: Array[Vector4] = []
	for j in (98 if full else 55):
		var root := Vector2(rng.randf(),rng.randf())
		var a := rng.randf()*TAU
		var w := rng.randf_range(.58,1.26)
		var h := w*rng.randf_range(.29,.51)
		for s in (2 if j%3 else 1):
			_strip(root,a+s*1.49,w,h*(1.-.1*s),.11,.03,0,CLUMPS[rng.randi()%5],1)
		accents.append(Vector4(root.x,root.y,a,h))
	_finish(crowns)
	# A second, much shorter visibility range keeps curved individual
	# leaves out of distant and sun passes without regenerating any roots.
	for j in accents.size():
		var marker := accents[j]
		var root := Vector2(marker.x,marker.y)
		var a := marker.z
		var h := marker.w
		if j%6==0:
			_strip(root,a+.7,.118,h*1.62,.087,.05,3,Vector4(.496,.307,.578,.594),3)
		if full and j%3==0:
			for leaf in 5:
				var area := Vector4(.017,.25,.087,.969) if leaf%2 else Vector4(.897,.167,.995,.991)
				_strip(root,a+leaf*2.4,.032,h*rng.randf_range(.6,1.34),rng.randf_range(.06,.27),.22,1,area,2)
	for j in (8 if full else 4):
		var root := Vector2(rng.randf(),rng.randf())
		var a := rng.randf()*TAU
		for leaf in 6:
			var area := Vector4(.763,.478,.14,.782) if leaf%2 else Vector4(.998,.76,.336,.998)
			_strip(root,a+2.4*leaf,.156,rng.randf_range(.073,.29),rng.randf_range(.18,.42),.38,2,area,4)
	_finish(leaves)

func _finish(prototype: ArrayMesh) -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	data[Mesh.ARRAY_TEX_UV] = tex
	data[Mesh.ARRAY_TEX_UV2] = roots
	data[Mesh.ARRAY_COLOR] = weights
	data[Mesh.ARRAY_INDEX] = faces
	prototype.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	prototype.surface_set_material(0,material)
	vertices.clear()
	normals.clear()
	tex.clear()
	roots.clear()
	weights.clear()
	faces.clear()

func plant(parent: Node3D, atlas: Atlas, corner: Vector2, grid: int, step: float,
		points: PackedVector3Array, masks: PackedVector2Array, fields: PackedVector2Array, breaks: PackedVector2Array) -> void:
	# A fallen branch suppresses growth around it. Pass the nearest bare
	# spot per cell to the vertex stage, including across cell boundaries.
	var sparse := {}
	for p in breaks:
		var cell := Vector2i(p/step)
		for j in range(maxi(0,cell.y-1),mini(grid,cell.y+2)):
			for i in range(maxi(0,cell.x-1),mini(grid,cell.x+2)):
				var v := p/step-Vector2(i+.5,j+.5)
				if v.abs().x>.85 or v.abs().y>.85: continue
				var key := j*(grid+1)+i
				if not sparse.has(key) or sparse[key].length_squared()>v.length_squared(): sparse[key] = v
	var stride := grid+1
	var radius := step*.5
	var city := atlas.nearest(corner)
	var local: Vector2 = corner-Atlas.CITIES[city]
	for z in range(0,grid,GROUP):
		for x in range(0,grid,GROUP):
			var starts := PackedVector3Array()
			var slopes := PackedColorArray()
			var clearings := PackedVector2Array()
			var low := INF
			var high := -INF
			for j in range(z,z+GROUP):
				for i in range(x,x+GROUP):
					var k := j*stride+i
					var pt := points[k]
					if pt.y<.05 or pt.y>413. or masks[k].y>.01: continue
					var delta := Vector2(pt.x+radius,pt.z+radius)
					if atlas.urban_distance(local+delta,city)<Atlas.RADIUS[city]+75.: continue
					var p := corner+delta
					var basin := p-Atlas.PIER
					if absf(basin.x)<26. and basin.y>=-28. and basin.y<=148.: continue
					var yard := p-Atlas.SWITCH
					if absf(yard.x+1.)<10. and absf(yard.y-13.)<8.: continue
					var edge := minf(minf(masks[k].x,masks[k+1].x),minf(masks[k+stride].x,masks[k+stride+1].x))
					if edge<3.6: continue
					var dx := points[k+1].y-pt.y
					var dz := points[k+stride].y-pt.y
					var d := points[k+stride+1].y-pt.y
					var pitch := maxf(dx*dx+dz*dz,(d-dz)*(d-dz)+(d-dx)*(d-dx))
					if pitch>step*step*.95: continue
					var cover := fields[k]+fields[k+1]+fields[k+stride]+fields[k+1+stride]
					var s := 1.13+.51*atlas.woods.get_noise_2d(p.x*8.,p.y*8.)-.15*cover.y
					s *= (1.-smoothstep(268.,413.,pt.y))*(1.-smoothstep(.23,.95,pitch/(step*step)))
					s *= lerpf(.53,1.,smoothstep(3.6,8.,edge))
					if s<.1: continue
					starts.append(pt)
					var bare := Vector2.ZERO
					if sparse.has(k): bare = sparse[k]*.5+Vector2(.5,.5)
					clearings.append(bare)
					slopes.append(Color(dx,dz,d-dx-dz,s))
					low = minf(low,pt.y+minf(minf(0.,d),minf(dx,dz)))
					high = maxf(high,pt.y+maxf(maxf(0.,d),maxf(dx,dz)))
			if starts.is_empty(): continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.use_colors = true
			mm.mesh = crowns
			mm.instance_count = starts.size()
			# Build both instance buffers on the CPU. Reading mm.buffer
			# here would synchronise the render thread during streaming.
			var buffer := PackedFloat32Array()
			buffer.resize(20*starts.size())
			for i in starts.size():
				var at := i*20
				buffer[at] = 1.
				buffer[at+5] = 1.
				buffer[at+10] = 1.
				buffer[at+3] = starts[i].x
				buffer[at+7] = starts[i].y
				buffer[at+11] = starts[i].z
				buffer[at+12] = 1.
				buffer[at+13] = 1.
				buffer[at+14] = clearings[i].x
				buffer[at+15] = clearings[i].y
				buffer[at+16] = slopes[i].r
				buffer[at+17] = slopes[i].g
				buffer[at+18] = slopes[i].b
				buffer[at+19] = slopes[i].a
			mm.buffer = buffer
			mm.custom_aabb = AABB(Vector3(x*step-1.,low-.2,z*step-1.),
				Vector3(GROUP*step+2.,high-low+2.,GROUP*step+2.))
			var draw := MultiMeshInstance3D.new()
			draw.multimesh = mm
			var radius_m := .5*mm.custom_aabb.size.length()
			draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			draw.visibility_range_end = reach+radius_m
			parent.add_child(draw)
			if shadows:
				# The shadow shader fades every blade by 32 m. Share the
				# same instance buffer but cull empty shadow batches before
				# they reach any of the sun's four cascade passes.
				var caster := MultiMeshInstance3D.new()
				caster.multimesh = mm
				caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
				caster.visibility_range_end = 32.+radius_m
				parent.add_child(caster)
			var fine := MultiMesh.new()
			fine.transform_format = MultiMesh.TRANSFORM_3D
			fine.use_custom_data = true
			fine.use_colors = true
			fine.mesh = leaves
			fine.instance_count = mm.instance_count
			fine.buffer = buffer
			fine.custom_aabb = mm.custom_aabb
			var detail := MultiMeshInstance3D.new()
			detail.multimesh = fine
			detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			detail.visibility_range_end = reach*.46+radius_m
			parent.add_child(detail)
