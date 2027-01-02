extends Node3D
## Nested square terrain patches. Vertex positions are patch-local, so physics
## and rendering keep metre-scale detail even at opposite ends of the atlas.
const Atlas = preload("atlas.gd")
const RiverGravel = preload("river_gravel.gd")
const RidgeLight = preload("ridge_light.gd")
const N := 32
const STEP := N + 1
const ROOT := 2048
const LOW := 64
var atlas: Atlas
var surface := ShaderMaterial.new()
var tiles := {}
var wanted := {}
var pending: Array[Vector3i] = []
# Keep 64 samples across the outer two-kilometre patches. Geometry,
# skirts, formation anchors and terrain probes all use the same grid.
class Grid:
	var surface:=PackedInt32Array()
	var rim:=PackedInt32Array()
	var full:=PackedInt32Array()

	func _init(count:int)->void:
		var row:=count+1
		for y in count:
			for x in count:
				var k:=x+y*row
				surface.append_array(PackedInt32Array([k,k+1,k+row,k+1,k+row+1,k+row]))
		full=surface.duplicate()
		for i in count:rim.append(i)
		for i in count:rim.append(count+i*row)
		for i in count:rim.append(row*row-1-i)
		for i in count:rim.append((count-i)*row)
		for i in rim.size():
			var j:=(i+1)%rim.size()
			var a:=row*row+i
			var b:=row*row+j
			full.append_array(PackedInt32Array([rim[i],a,b,rim[i],b,rim[j]]))

var regular:=Grid.new(N)
var horizon:=Grid.new(N*2)
var ground_indices:=regular.surface

static func resolution(width:int)->int:
	return N*2 if width==ROOT else N

var ledges := Atlas._noise(19293,.083,3)
var offset := Vector2.ZERO
var water := preload("res://scripts/planet_water.gd").new()
var current := preload("river_motion.gd").new()
var _banks: Array[ShaderMaterial] = []
var _grid := Vector4.ZERO
var litter := preload("trail_litter.gd").new()
var pressure := preload("soil_pressure.gd").new()
var groundcover := preload("groundcover.gd").new()
var ridge_light:RidgeLight
var crags:=preload("ridge_crags.gd").new()

func setup(data: Atlas, indirect_water := false) -> void:
	atlas = data
	surface.shader = preload("land.gdshader")
	surface.set_shader_parameter("high_billows",preload("cloud_banks.gd").billows())
	surface.set_shader_parameter("meadow", preload("res://assets/surfaces/sparse_grass_diff_1k.jpg"))
	surface.set_shader_parameter("stone", preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	surface.set_shader_parameter("detail", preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	surface.set_shader_parameter("cliff",preload("materials/mossy_rock_diff_1k.jpg"))
	surface.set_shader_parameter("cliff_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	if not atlas.photo:
		surface.set_shader_parameter("wall",preload("materials/mossy_rock_diff_1k.jpg"))
		surface.set_shader_parameter("wall_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	surface.set_shader_parameter("cliff_rough",preload("materials/mossy_rock_rough_1k.jpg"))
	if atlas.photo:
		ridge_light=RidgeLight.new()
		surface.set_shader_parameter("relief_heights",ridge_light.texture)
		surface.set_shader_parameter("relief_grid",Vector2(ridge_light.METRES,ridge_light.PITCH))
		surface.set_shader_parameter("photo",true)
		surface.set_shader_parameter("wall",preload("res://worlds/jing/materials/rock_face_diff_2k.jpg"))
		surface.set_shader_parameter("wall_n",preload("res://worlds/jing/materials/rock_face_nor_gl_2k.jpg"))
		surface.set_shader_parameter("wall_rough",preload("res://worlds/jing/materials/rock_face_rough_2k.jpg"))
		surface.set_shader_parameter("turf_n",preload("res://assets/surfaces/sparse_grass_nor_gl_1k.jpg"))
		surface.set_shader_parameter("stone",preload("materials/scans/stone_pathway_diff_2k.jpg"))
		surface.set_shader_parameter("detail",preload("materials/scans/stone_pathway_nor_gl_2k.jpg"))
		surface.set_shader_parameter("paving_arm",preload("materials/scans/stone_pathway_arm_2k.jpg"))
		surface.set_shader_parameter("soil",preload("materials/scans/dirt_aerial_02_diff_1k.jpg"))
		surface.set_shader_parameter("soil_n",preload("materials/scans/dirt_aerial_02_nor_gl_1k.jpg"))
		surface.set_shader_parameter("soil_arm",preload("materials/scans/dirt_aerial_02_arm_1k.jpg"))
		surface.set_shader_parameter("mulch",preload("materials/scans/mud_forest_diff_2k.jpg"))
		surface.set_shader_parameter("mulch_n",preload("materials/scans/mud_forest_nor_gl_2k.jpg"))
		surface.set_shader_parameter("mulch_arm",preload("materials/scans/mud_forest_arm_2k.jpg"))
		surface.set_shader_parameter("thatch",preload("materials/forest/forrest_ground_01_diff_2k.jpg"))
		surface.set_shader_parameter("thatch_n",preload("materials/forest/forrest_ground_01_nor_gl_2k.jpg"))
		surface.set_shader_parameter("thatch_arm",preload("materials/forest/forrest_ground_01_arm_2k.jpg"))
		surface.set_shader_parameter("stones_diff",preload("materials/forest/stony_dirt_path_diff_2k.jpg"))
		surface.set_shader_parameter("stones_n",preload("materials/forest/stony_dirt_path_nor_gl_2k.jpg"))
		surface.set_shader_parameter("stones_arm",preload("materials/forest/stony_dirt_path_arm_2k.jpg"))
		surface.set_shader_parameter("alluvial",preload(RiverGravel.SURFACE+"diff_2k.jpg"))
		surface.set_shader_parameter("alluvial_n",preload(RiverGravel.SURFACE+"nor_gl_2k.jpg"))
		surface.set_shader_parameter("alluvial_arm",preload(RiverGravel.SURFACE+"arm_2k.jpg"))
		surface.set_shader_parameter("alluvial_d",preload(RiverGravel.SURFACE+"disp_2k.jpg"))
		add_child(RiverGravel.new())
		surface.set_shader_parameter("leaves_col",preload("res://worlds/brumere/nature/ground/forest_leaves_02_diffuse_2k.jpg"))
		surface.set_shader_parameter("leaves_n",preload("res://worlds/brumere/nature/ground/forest_leaves_02_nor_gl_2k.jpg"))
		surface.set_shader_parameter("leaves_arm",preload("res://worlds/brumere/nature/ground/forest_leaves_02_arm_2k.jpg"))
		surface.set_shader_parameter("earth",preload("materials/forest/brown_mud_03_diff_2k.jpg"))
		surface.set_shader_parameter("earth_n",preload("materials/forest/brown_mud_03_nor_gl_2k.jpg"))
		surface.set_shader_parameter("earth_arm",preload("materials/forest/brown_mud_03_arm_2k.jpg"))
		surface.set_shader_parameter("earth_depth",preload("materials/forest/brown_mud_03_disp_2k.jpg"))
		groundcover.setup(surface)
		litter.setup()
		pressure.setup(surface,groundcover,litter)
	var mat := ShaderMaterial.new()
	mat.shader = preload("photo_water.gdshader") if atlas.photo else preload("water.gdshader")
	if indirect_water and atlas.photo:
		mat.shader = preload("indirect/photo_water.gdshader")
	preload("res://scripts/ripple_spectrum.gd").bind(mat)
	mat.set_shader_parameter("foam_film",preload("river_foam.res"))
	# Both the cutwaters and the current follow the two surveyed channels.
	var a: Vector2 = atlas.sites[Atlas.CITIES[0]].pos + Vector2(0.,Atlas.RIVER_Z)
	var b: Vector2 = atlas.sites[Atlas.CITIES[1]].pos + Vector2(0.,Atlas.RIVER_Z)
	mat.set_shader_parameter("bridge_anchors",Vector4(a.x,a.y,b.x,b.y))
	# river_node uses 12.5 cm cells within 8 m, 25 cm out to 16 m,
	# then a sparse outer skirt up to 5250 m. Keep the .25 m origin snap.
	water.extra_cull_margin = 1.
	current.bind(mat,water)
	bind_bank(surface)
	water.install(self, mat, 10500., 255, .83)
	preload("res://scripts/dive_view.gd").attach(water,mat,preload("river_medium.gdshader"),0.)

func _exit_tree() -> void:
	current.waves.release()

func bind_bank(mat: ShaderMaterial) -> void:
	if mat in _banks: return
	_banks.append(mat)
	mat.set_shader_parameter("river_grid",_grid)
	current.waves.bind(mat,.125)

func rebase(new_offset: Vector2) -> void:
	offset = new_offset
	if atlas.photo: pressure.rebase(offset)
	surface.set_shader_parameter("origin", offset)
	water.rebase(offset)
	for k: Vector3i in tiles:
		tiles[k].position = Vector3(k.x - offset.x, 0, k.y - offset.y)

func plan(at: Vector2) -> void:
	if atlas.photo:
		# A survey camera can fly beyond the live 256 m forest atlas.
		surface.set_shader_parameter("wood_center",at-offset)
		for layer in [groundcover.tuft,groundcover.midslope]:
			layer.surface_get_material(0).set_shader_parameter("wood_center",at-offset)
	centre_water(at)
	wanted.clear()
	pending.clear()
	var start := Vector2i(((at - Vector2.ONE * 4352) / ROOT).floor())
	var end := Vector2i(((at + Vector2.ONE * 4352) / ROOT).floor())
	for j in range(start.y, end.y + 1):
		for i in range(start.x, end.x + 1):
			_visit(i * ROOT, j * ROOT, ROOT, at)
	pending.sort_custom(func(a: Vector3i, b: Vector3i):
		return Vector2(a.x, a.y).distance_squared_to(at) > Vector2(b.x, b.y).distance_squared_to(at))
	if pending.is_empty(): advance()

func centre_water(at: Vector2) -> void:
	# Snap in atlas metres. A rebase subtracts the same 512 m from this
	# plane and the player, without a fractional change to the wave lattice.
	var centre := at.snapped(Vector2(.25,.25))
	water.centre_on(centre)
	var next := Vector4(offset.x,offset.y,centre.x,centre.y)
	if _grid==next: return
	_grid = next
	for mat in _banks: mat.set_shader_parameter("river_grid",_grid)

func planned_resolution(p: Vector2) -> int:
	var size := LOW
	while size < ROOT:
		var base := (p / size).floor() * size
		if wanted.has(Vector3i(int(base.x), int(base.y), size)): return size
		size *= 2
	return ROOT

func _visit(x: int, z: int, size: int, at: Vector2) -> void:
	var dx := maxf(0, absf(at.x - x - size * 0.5) - size * 0.5)
	var dz := maxf(0, absf(at.y - z - size * 0.5) - size * 0.5)
	# Hold one more ring of intermediate terrain on slopes seen from flight.
	# The collision grid and the 64 m foreground stay unchanged.
	var refine := 1.18
	if atlas.photo:
		# Split by nearest edge, at 1.33, 2.17 and 3.07 km. Keep the
		# 8 m ridges across town, and bound the number of resident
		# patches on the far side of the horizon. The 256 m stand
		# ownership and detailed near collision ring are unchanged.
		if size==512: refine = 6.76
		elif size==1024: refine = 4.5
		elif size==2048: refine = 2.25
		elif size==256: refine = 2.31
	if size > LOW and dx * dx + dz * dz < size * size * refine:
		var half := size >> 1
		_visit(x, z, half, at)
		_visit(x + half, z, half, at)
		_visit(x, z + half, half, at)
		_visit(x + half, z + half, half, at)
	else:
		var key := Vector3i(x, z, size)
		wanted[key] = true
		if not tiles.has(key): pending.append(key)

func advance() -> void:
	if not pending.is_empty(): _build(pending.pop_back())
	if pending.is_empty():
		if ridge_light:ridge_light.publish()
		for key in tiles.keys():
			if not wanted.has(key):
				tiles[key].queue_free()
				tiles.erase(key)

# Split only steep 2 m cells into four triangles around their old diagonal.
# An interior vertex leaves all four edges intact, also at LOD boundaries.
func _fracture(inst: MeshInstance3D, tile: Vector3i, v: PackedVector3Array,
		n: PackedVector3Array, uv: PackedVector2Array, land: PackedVector2Array,
		tint: PackedColorArray) -> PackedInt32Array:
	var fans := PackedInt32Array()
	var lift := PackedFloat32Array()
	var cursor := 0
	for j in N:
		for i in N:
			var a := j*STEP+i
			if v[a].y<9. or uv[a].x<25. or uv[a].y!=0. or land[a].x>.0: continue
			var b := a+1
			var c := a+STEP
			var d := c+1
			var dx := (v[b].y+v[d].y-v[a].y-v[c].y)*.25
			var dz := (v[c].y+v[d].y-v[a].y-v[b].y)*.25
			var grade2 := dx*dx+dz*dz
			if grade2<1.21 or minf(uv[b].x,minf(uv[c].x,uv[d].x))<22.: continue
			if maxf(land[b].x,maxf(land[c].x,land[d].x))>0. or absf(uv[b].y)+absf(uv[c].y)+absf(uv[d].y)>0.: continue
			var q := (v[b]+v[c])*.5
			var p := Vector2(tile.x+q.x,tile.y+q.z)
			var pitch := sqrt(grade2)
			var folded := q.y+.13*p.x-.19*p.y
			var bed := ledges.get_noise_3d(p.x*.59,folded*1.39,p.y*.59)
			var split := ledges.get_noise_3d(p.x*1.87,folded*.36,p.y*1.87)
			var cut := .32*smoothstep(.12,.46,bed)-.45*(1.-smoothstep(.0,.14,absf(split)))
			var residual := (atlas.sample(p).x-q.y)/pitch
			var shift := clampf(.53*residual+.35*split+cut,-.47,.41)*minf(5.,pitch)*smoothstep(1.1,2.,pitch)
			if absf(shift)<.018: continue
			if lift.is_empty(): lift.resize(N*N)
			lift[j*N+i] = shift
			q.y += shift
			var center := v.size()
			v.append(q)
			n.append(Vector3(-dx,1.,-dz).normalized())
			uv.append((uv[b]+uv[c])*.5)
			land.append((land[b]+land[c])*.5)
			tint.append(tint[b].lerp(tint[c],.5))
			var at := (j*N+i)*6
			if cursor<at: fans.append_array(ground_indices.slice(cursor,at))
			fans.append_array(PackedInt32Array([a,b,center,b,d,center,d,c,center,c,a,center]))
			cursor = at+6
	if lift.is_empty(): return ground_indices
	inst.set_meta("relief",lift)
	if cursor<ground_indices.size(): fans.append_array(ground_indices.slice(cursor))
	return fans

func _build(k: Vector3i) -> void:
	var segments:=resolution(k.z)
	var step:=segments+1
	var grid:=horizon if k.z==ROOT else regular
	var border:=grid.rim
	var stride := k.z / float(segments)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var masks := PackedVector2Array()
	var fields := PackedVector2Array()
	var colors := PackedColorArray()
	var heights := PackedFloat32Array()
	var vcount := step * step + border.size()
	verts.resize(vcount)
	normals.resize(vcount)
	masks.resize(vcount)
	fields.resize(vcount)
	colors.resize(vcount)
	heights.resize((step + 2) * (step + 2))
	for j in range(-1, step + 1):
		for i in range(-1, step + 1):
			var p := Vector2(k.x + i * stride, k.y + j * stride)
			var data := atlas.sample(p)
			heights[(j + 1) * (step + 2) + i + 1] = data.x
			if i < 0 or j < 0 or i == step or j == step: continue
			var idx := j * step + i
			verts[idx] = Vector3(i * stride, data.x, j * stride)
			masks[idx] = Vector2(data.y, data.z)
			var site: Dictionary = atlas.sites[atlas.cell(p)]
			var field := atlas.field(site,p,data.y)
			var level := atlas.terrace(p-site.pos) if field > 0. else 0.
			fields[idx] = Vector2(field,level)
			colors[idx] = Color(0.5 + atlas.woods.get_noise_2d(p.x, p.y) * 0.48, smoothstep(4000, 18000, -p.x), 0., 0.)
	if ridge_light:ridge_light.record(k,heights,segments)
	for j in step:
		for i in step:
			var idx := (j + 1) * (step + 2) + i + 1
			normals[j * step + i] = Vector3(heights[idx-1] - heights[idx+1], stride * 2.0,
				heights[idx-step-2] - heights[idx+step+2]).normalized()
			if atlas.photo:
				# Sign of the discrete Laplacian separates collecting hollows from
				# exposed crests. Use the padded border at terrain seams too.
				var lap := heights[idx-1] + heights[idx+1] + heights[idx-step-2] + heights[idx+step+2] - 4.*heights[idx]
				colors[j * step + i].b = clampf(.5 + .74*lap/stride,0.,1.)
	# Keep atlas road vectors separate from paddy levels and vegetation masks.
	# Only the closest ring ever needs to resolve a sub-metre wheel groove.
	var tracks := PackedFloat32Array()
	var inst := MeshInstance3D.new()
	if k.z<=LOW*2:inst.add_to_group(preload("res://scripts/surface_bounce.gd").SOURCE)
	if k.z == LOW and atlas.photo:
		tracks.resize(vcount*2)
		for i in step*step:
			if masks[i].x>7. or masks[i].y!=0.: continue
			var shift := atlas.track_offset(Vector2(k.x+verts[i].x,k.y+verts[i].z))
			tracks[i*2] = shift.x
			tracks[i*2+1] = shift.y
		# Write the vegetation coverage to vertex alpha before uploading.
		groundcover.plant(inst,Vector2(k.x,k.y),atlas,verts,masks,fields,colors,step)
		litter.scatter(inst,Vector2(k.x,k.y),atlas,verts,masks,fields,colors,step)
	# Overlapping skirts only in the render mesh. No vertical collision ridges.
	for j in border.size():
		var i := step * step + j
		verts[i] = verts[border[j]] - Vector3.UP * minf(350, stride * 5.0)
		normals[i] = normals[border[j]]
		masks[i] = masks[border[j]]
		fields[i] = fields[border[j]]
		colors[i] = colors[border[j]]
	var ground := grid.surface
	if k.z==LOW and atlas.photo:
		ground = _fracture(inst,k,verts,normals,masks,fields,colors)
		tracks.resize(verts.size()*2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = masks
	arrays[Mesh.ARRAY_TEX_UV2] = fields
	arrays[Mesh.ARRAY_INDEX] = grid.full if ground.size()==grid.surface.size() else ground+grid.full.slice(grid.surface.size())
	inst.mesh = ArrayMesh.new()
	var flags := 0
	if not tracks.is_empty():
		for j in border.size():
			var i := step*step+j
			tracks[2*i] = tracks[2*border[j]]
			tracks[2*i+1] = tracks[2*border[j]+1]
		arrays[Mesh.ARRAY_CUSTOM0] = tracks
		flags = Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	inst.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays,[],{},flags)
	inst.material_override = surface
	inst.position = Vector3(k.x - offset.x, 0, k.y - offset.y)
	inst.name = "Land_%d_%d_%d" % [k.x, k.y, k.z]
	inst.set_meta("h", heights)
	if k.z == LOW:
		var triangles := PackedVector3Array()
		triangles.resize(ground.size())
		for i in ground.size(): triangles[i] = verts[ground[i]]
		var shape := CollisionShape3D.new()
		shape.shape = ConcavePolygonShape3D.new()
		shape.shape.set_faces(triangles)
		var body := StaticBody3D.new()
		body.add_child(shape)
		inst.add_child(body)
	crags.scatter(inst,k,surface,atlas,heights,segments,k.z==LOW)
	add_child(inst)
	tiles[k] = inst

# Place roots on the same triangles as the visible surface, including over
# steep slopes where an analytic height is too high for a coarse mesh.
func height(p: Vector2) -> float:
	var size := LOW
	while size <= ROOT:
		var cell := (p / size).floor()
		var key := Vector3i(int(cell.x * size), int(cell.y * size), size)
		if tiles.has(key):
			var segments:=resolution(size)
			var step:=segments+1
			var sub := (p / size - cell) * segments
			var uv := sub - sub.floor()
			var idx := (int(sub.y) + 1) * (step + 2) + int(sub.x) + 1
			var h: PackedFloat32Array = tiles[key].get_meta("h")
			# Tent weight of the inserted vertex in each of the four fans.
			var extra := 0.
			if tiles[key].has_meta("relief"):
				var lift: PackedFloat32Array = tiles[key].get_meta("relief")
				extra = 2.*minf(minf(uv.x,uv.y),1.-maxf(uv.x,uv.y))*lift[int(sub.y)*segments+int(sub.x)]
			if uv.x + uv.y < 1.0:
				return extra + h[idx] * (1 - uv.x - uv.y) + h[idx+1] * uv.x + h[idx+step+2] * uv.y
			return extra + h[idx+step+3] * (uv.x + uv.y - 1) + h[idx+1] * (1 - uv.y) + h[idx+step+2] * (1 - uv.x)
		size *= 2
	return atlas.sample(p).x
