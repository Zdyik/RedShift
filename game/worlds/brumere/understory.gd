extends RefCounted
## One reusable patch per terrain quad, culled in 24 metre groups.
const Atlas = preload("atlas.gd")
const GROUP := 6
const SCANS := {
	"clumps":preload("nature/meadow/grass_medium_01_diff_1k.jpg"),
	"clumps_cut":preload("nature/meadow/grass_medium_01_alpha_1k.jpg"),
	"blades":preload("nature/meadow/grass_medium_02_diff_1k.jpg"),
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

# Per-cell weights describe habitat. They travel in the three unused bits
# above plant size in the instance buffer and share a single grass draw.
enum { PASTURE, WOOD, RIDGE, SHORE }

static func habitat(height:float, pitch:float, shade:float, variation:float) -> int:
	if height<4.8+variation*3.1: return SHORE
	if pitch>.27+variation*.16 or height>108.+variation*52.: return RIDGE
	if shade>.22+.13*variation: return WOOD
	return PASTURE

func _point(root:Vector2,p:Vector3,n:Vector3,chart:Vector2,mode:int,t:float) -> void:
	vertices.append(p)
	normals.append(n.normalized())
	tex.append(chart)
	roots.append(root)
	weights.append(Color(mode/8.,t,1.))

# Sample two measured leaf interiors in grass_medium_02. Along the blade
# UV.x carries signed distance across the crease; the two charts alternate
# in UV.y. The silhouette comes from the mesh, including the rolled tip.
func _blade(root:Vector2,a:float,height:float,reach_out:float,width:float,curl:float,chart:int) -> void:
	var ray:=Vector3(cos(a),0,sin(a))
	var side:=Vector3.UP.cross(ray)
	var seed:=ray*(width*.36)
	var base:=vertices.size()
	for j in 5:
		var t:float=[0.,.28,.56,.8,1.][j]
		var central:=seed+ray*(reach_out*t*t)+Vector3.UP*(height*t+curl*t*(1.-t))
		var axis:=(ray*(2.*reach_out*t)+Vector3.UP*(height+curl*(1.-2.*t))).normalized()
		var wing:=side.rotated(axis,(t*t-.26)*sin(a*7.31+root.x*15.)*1.27)
		var normal:=axis.cross(wing)
		if normal.y<0.:normal=-normal
		normal+=Vector3.UP*.73
		var span:float=width*[.63,1.,.81,.54,.07][j]
		if j<4:
			for sign_:float in [-1.,1.]:
				_point(root,central+wing*span*sign_,normal+wing*sign_*.58,Vector2(sign_,chart),1,t)
		else:
			_point(root,central,normal,Vector2(0.,chart),1,t)
	for i in [base,base+2,base+4]:
		faces.append_array(PackedInt32Array([i,i+2,i+1,i+1,i+2,i+3]))
	faces.append_array(PackedInt32Array([base+6,base+8,base+7]))

func _stem(root:Vector2,start:Vector3,end:Vector3,side:Vector3,mode:int,low:float,high:float) -> void:
	var k:=vertices.size()
	for sign_:float in [-1.,1.]:
		_point(root,start+side*sign_,Vector3.UP,Vector2(sign_,0.),mode,low)
	for sign_:float in [-1.,1.]:
		_point(root,end+side*sign_*.63,Vector3.UP,Vector2(sign_,0.),mode,high)
	faces.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))

# A leaning culm with spiralling spikelets. The final awns are geometry.
func _oat(root:Vector2,a:float,height:float) -> void:
	var dir:=Vector3(cos(a),0,sin(a))
	var wing:=Vector3.UP.cross(dir)
	var knee:=dir*.055+Vector3.UP*height*.71
	var tip:=dir*.179+Vector3.UP*height
	_stem(root,Vector3.ZERO,knee,wing*.0035,4,0.,.71)
	_stem(root,knee,tip,wing*.0027,4,.71,1.)
	for j in 10:
		var f:=j*.094
		var ray:=dir.rotated(Vector3.UP,j*2.4)
		var axis:=knee.lerp(tip,f)
		var reach:=ray*(.037-.021*f)+Vector3.UP*(.051-.019*f)+dir*.014
		var span:=Vector3.UP.cross(ray)*.0046
		var start:=vertices.size()
		var t:=.71+.29*f
		_point(root,axis,ray,Vector2(0.,.0),4,t)
		for s:float in [-1.,1.]:
			_point(root,axis+reach*.49+span*s,ray+Vector3.UP,Vector2(s,.51),4,t+.028)
		_point(root,axis+reach,Vector3.UP,Vector2(0.,1.),4,t+.045)
		faces.append_array(PackedInt32Array([start,start+1,start+2,start+1,start+3,start+2]))

# Three paired, notched leaflets on a single woodland sorrel petiole.
func _sorrel(root:Vector2,a:float,size:float) -> void:
	var ray:=Vector3(cos(a),0,sin(a))
	var tip:=(Vector3.UP*.117+ray*.073)*size
	_stem(root,Vector3.ZERO,tip,Vector3.UP.cross(ray)*.002,5,0.,.76)
	for j in 3:
		var d:=ray.rotated(Vector3.UP,j*TAU/3.)
		var wing:=Vector3.UP.cross(d)
		for sign_:float in [-1.,1.]:
			var u:=wing*sign_
			var start:=vertices.size()
			for q:Vector3 in [Vector3.ZERO,Vector3(.56,.07,.48),Vector3(.97,.23,.32),
					Vector3(1.,.27,.14),Vector3(.78,.19,0.)]:
				var offset:=(d*q.x+u*q.z+Vector3.UP*(q.y+.13*sin(j+a)*q.x))*.061*size
				_point(root,tip+offset,Vector3.UP+u*.46-d*q.y,Vector2(q.z,q.x),5,.76+.24*q.x)
			for i in 3:faces.append_array(PackedInt32Array([start,start+i+1,start+i+2]))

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
			weights.append(Color(family/8.,t,1.))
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
	# A second, much shorter visibility range bounds both the colour
	# and shadow cost of the individual curved leaves.
	for j in accents.size():
		var marker := accents[j]
		var root := Vector2(marker.x,marker.y)
		var a := marker.z
		var h := marker.w
		if j%8==0:
			_strip(root,a+.7,.094,h*1.6,.087,.05,3,Vector4(.496,.307,.578,.594),3)
		if full and j%9==0:_oat(root,a,.33+.62*h)
		if full and j%11==0:_sorrel(root,a,.81+.81*h)
		if full and j%2==0:
			for leaf in 6:
				var extent:=h*rng.randf_range(.63,1.41)
				var bend:=rng.randf_range(.063,.27)
				_blade(root,a+leaf*2.4,extent,bend,rng.randf_range(.0041,.0091),
					.13+.19*cos(a*3.+leaf)+.7*bend,leaf%2)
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
		points: PackedVector3Array, masks: PackedVector2Array, fields: PackedVector2Array, breaks: PackedVector2Array,
		coverage:=PackedColorArray()) -> void:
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
					# Preserve the approach and abutments. Leave the two
					# exposed slopes available to nonblocking grass tufts.
					if absf(basin.x)<26. and basin.y>=-28. and basin.y<=148.:
						if absf(basin.x)<9. or basin.y<7. or basin.y>21.: continue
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
					var community:=habitat(pt.y,pitch/(step*step),.25*cover.y,
						atlas.woods.get_noise_2d(p.x*5.47+13.,p.y*5.47))
					slopes.append(Color(dx,dz,d-dx-dz,s+3.*community))
					if not coverage.is_empty():
						# Populate a stationary, area-weighted mix at the same four
						# corners. Empty clearings and rail beds contribute nothing.
						var area:=minf(1.,s*.96)*(.73 if sparse.has(k) else 1.)
						for vertex:int in [k,k+1,k+stride,k+stride+1]:
							var weight:=coverage[vertex]
							var half_x:=vertex%stride==0 or vertex%stride==grid
							var half_z:=vertex<stride or vertex>=grid*stride
							weight[community]+=area*(.5 if half_x else .25)*(2. if half_z else 1.)
							coverage[vertex]=weight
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
			draw.set_instance_shader_parameter("patch_corner",corner)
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
				caster.set_instance_shader_parameter("patch_corner",corner)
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
			detail.set_instance_shader_parameter("patch_corner",corner)
			if not shadows: detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			detail.visibility_range_end = reach*.30+radius_m
			parent.add_child(detail)
