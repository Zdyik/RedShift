extends Node3D
## Build each patch of rock and the vegetation rooted to its triangles together.
## Only the innermost patches carry the physics surface.
const Atlas = preload("atlas.gd")
const N := 24
const STRIDE := N+1
const EDGE := 96
const ROOT := EDGE*16
const TIDE := Vector2(-.40,-.64)
const RIVER_SPEED := 1.24 # m/s along the south axis of the gorge
const Gorge = preload("gorge.gd")
const RAPIDS: Image = preload("nature/outcrop/rapid_field.res")
var _current := ImageTexture.create_from_image(RAPIDS)
const BubbleBatch = preload("river_bubbles.gd")
var _bubbles: BubbleBatch
var atlas: Atlas
var origin := Vector2.ZERO
var tiles := {}
var wanted := {}
var pending: Array[Vector3i] = []
var surface := ShaderMaterial.new()
var bounce_ground:ShaderMaterial
var high_detail := true
var lake := preload("res://scripts/planet_water.gd").new()
var surf := preload("surf.gd").new()
var _survey := Vector2.INF
var waves := preload("res://scripts/water_field.gd").new()
# Reuse the innermost 4 m collision lattice for the riverbed. A ring of
# 8 x 8 tiles exceeds the diameter of the fine terrain streaming radius.
const DEPTH_SIZE := 8*N
var _depth := Image.create(DEPTH_SIZE,DEPTH_SIZE,false,Image.FORMAT_RF)
var _soundings: ImageTexture
var _depth_dirty := false
var flora := preload("woodland.gd").new()
var _bank_materials: Array[ShaderMaterial] = []
const Cover = preload("crown_cover.gd")
const Species = preload("forest_species.gd")
var crowns: Cover
const Grove = preload("res://scripts/grove_light.gd")
var grove: Grove
var outcrops := preload("outcrops.gd").new()
var shingle := preload("shingle.gd").new()
var _ground_zoom:=1.
var contacts := preload("contact_pages.gd").new()
var sward := preload("understory.gd").new()
var faces := PackedInt32Array()
var skirt := PackedInt32Array()
var fringe := PackedInt32Array()

func _ready() -> void:
	sward.build(high_detail)
	surface.shader = preload("moor.gdshader")
	surface.set_shader_parameter("jetty",Atlas.PIER)
	surface.set_shader_parameter("tide",TIDE)
	surface.set_shader_parameter("rapid_field",_current)
	flora.high_detail=high_detail
	if high_detail:
		crowns=Cover.new()
		if RenderingServer.get_rendering_device() and "grove=off" not in OS.get_cmdline_user_args():
			grove=Grove.new()
		surface.set_shader_parameter("crown_mask",crowns.texture)
	contacts.bind(surface,high_detail)
	if contacts.enabled: outcrops.pages = contacts.pages
	preload("setts.gd").bind(surface,high_detail)
	surface.set_shader_parameter("grit",preload("res://assets/surfaces/asphalt_01_diff_1k.jpg"))
	surface.set_shader_parameter("detail",preload("res://assets/surfaces/concrete_nor_gl_1k.jpg"))
	for j in N:
		for i in N:
			var k := j*STRIDE+i
			faces.append_array(PackedInt32Array([k,k+1,k+STRIDE,k+1,k+STRIDE+1,k+STRIDE]))
	for i in N: fringe.append(i)
	for i in N: fringe.append(N+i*STRIDE)
	for i in N: fringe.append(STRIDE*STRIDE-i-1)
	for i in N: fringe.append((N-i)*STRIDE)
	skirt = faces.duplicate()
	for i in fringe.size():
		var j := (i+1)%fringe.size()
		var a := STRIDE*STRIDE+i
		var b := STRIDE*STRIDE+j
		skirt.append_array(PackedInt32Array([fringe[i],a,b,fringe[i],b,fringe[j]]))
	var mat := ShaderMaterial.new()
	mat.shader = preload("indirect/estuary.gdshader") if bounce_ground else preload("estuary.gdshader")
	if RenderingServer.get_rendering_device():
		mat.set_shader_parameter("froth_map",ImageTexture.create_from_image(preload("froth.res")))
		mat.set_shader_parameter("dive_flux",load("res://assets/water/ripple_focus.res"))
	preload("res://scripts/ripple_spectrum.gd").bind(mat)
	# Draw after opaque scenery and before clear spray and airborne sheets.
	mat.render_priority = -20
	mat.set_shader_parameter("reflection_steps",20 if high_detail else 13)
	if contacts.enabled:
		mat.set_shader_parameter("fine_contacts",true)
		mat.set_shader_parameter("contact_index",contacts.pages)
		mat.set_shader_parameter("sections",ImageTexture.create_from_image(
			preload("nature/outcrop/water_sections.res")))
	mat.set_shader_parameter("jetty",Atlas.PIER)
	mat.set_shader_parameter("river_x",Atlas.VIADUCT)
	mat.set_shader_parameter("tide",TIDE)
	mat.set_shader_parameter("river_speed",RIVER_SPEED)
	mat.set_shader_parameter("rapid_field",_current)
	_depth.fill(Color(-20.,0.,0.))
	_soundings = ImageTexture.create_from_image(_depth)
	mat.set_shader_parameter("elevation",_soundings)
	waves.bind(mat)
	if high_detail: waves.bind_packets(mat)
	waves.bind(surface)
	if high_detail:
		_bind_bank(shingle.material)
		shingle.bind(surface)
	lake.extra_cull_margin = .85
	lake.visibility_changed.connect(_water_visibility)
	lake.install(self, mat, 11000., 383 if high_detail else 191, .91, &"brumere_wading_limit")
	_water_visibility()
	var medium := preload("res://scripts/dive_view.gd").attach(lake,mat,preload("estuary_medium.gdshader"),0.)
	medium.set_shader_parameter("cells_per_metre",12. if high_detail else 6.)
	surf.build(high_detail,TIDE,_current)
	waves.bind(surf.material_override)
	add_child(surf)
	preload("ground_scans.gd").bind(surface)

func _process(_dt:float)->void:
	if not high_detail:return
	var cam:=get_viewport().get_camera_3d()
	if not cam:return
	var f:=cam.get_camera_projection().y.y*get_viewport().get_visible_rect().size.y*.5
	var scale:=clampf(f/900.,1.,8.) if cam.projection==Camera3D.PROJECTION_PERSPECTIVE else 1.
	if not is_equal_approx(_ground_zoom,scale):
		_ground_zoom=scale
		surface.set_shader_parameter("ground_zoom",scale)
	shingle.stream(cam.get_camera_transform().origin+Vector3(origin.x,0.,origin.y),scale)

func _water_visibility() -> void:
	surface.set_shader_parameter("water_visible",lake.is_visible_in_tree())

func _exit_tree() -> void:
	waves.release()

func _bind_bank(mat: ShaderMaterial) -> void:
	if mat in _bank_materials: return
	_bank_materials.append(mat)
	mat.set_shader_parameter("origin",origin)
	mat.set_shader_parameter("jetty",Atlas.PIER)
	mat.set_shader_parameter("tide",TIDE)
	mat.set_shader_parameter("river_x",Atlas.VIADUCT)
	mat.set_shader_parameter("river_speed",RIVER_SPEED)
	mat.set_shader_parameter("rapid_field",_current)
	waves.bind(mat)

func rebase(to: Vector2) -> void:
	origin = to
	surf.rebase(to)
	if _bubbles: _bubbles.rebase(to)
	surface.set_shader_parameter("origin",origin)
	for mat in _bank_materials: mat.set_shader_parameter("origin",origin)
	lake.rebase(origin)
	for k: Vector3i in tiles: tiles[k].position = Vector3(k.x-origin.x,0,k.y-origin.y)

func centre_water(p: Vector2, surveyed_at := Vector2.INF) -> void:
	# Keep the high-resolution vertices aligned even at the lower presets.
	var pitch := .25 if high_detail else .5
	lake.centre_on(p.snapped(Vector2.ONE*pitch))
	# Follow the active camera across the same salt gradient as the waves.
	lake.mesh.material.set_shader_parameter("dive_profile",smoothstep(22900.,23900.,p.y))
	# Slide the shallow-depth fade with the traveller. Terrain jobs are
	# scheduled in 24 m jumps and would move the whole foam band at once.
	if surveyed_at.is_finite() and _survey.distance_squared_to(surveyed_at)>.25:
		_survey = surveyed_at
		lake.mesh.material.set_shader_parameter("survey",_survey)
	surf.refresh(p,_survey,_depth)
	var in_gorge := p.distance_squared_to(Gorge.CENTRE)<58.*58.
	if in_gorge and not _bubbles:
		_bubbles = BubbleBatch.new()
		waves.bind(_bubbles.build(_current,high_detail))
		_bubbles.rebase(origin)
		add_child(_bubbles)
	if _bubbles: _bubbles.visible=in_gorge

static func current_at(p: Vector2) -> Vector2:
	# Match the stream coordinates in estuary.gdshader. The derivative of
	# Atlas.relief's centreline converts axial speed to a world velocity.
	var a := .00094*p.y
	var b := .0031*p.y
	var off_axis := p.x-Atlas.VIADUCT-535.*sin(a)-98.*sin(b)
	var river := 1.-smoothstep(54.,148.,absf(off_axis))
	var wind := TIDE*lerpf(.17,1.,smoothstep(22600.,23500.,p.y))
	var rate := 1.-.27813*sin(.073*p.y)-.1188*sin(.27*p.y)
	var flow := wind.lerp(Vector2(.5029*cos(a)+.3038*cos(b),1.)*(RIVER_SPEED/rate),river)
	if p.distance_squared_to(Gorge.CENTRE)<27.*27.:
		var q := Gorge.local(p)
		var sample := Gorge.sample(RAPIDS,q)
		flow = flow.lerp(Gorge.ACROSS*sample.r+Gorge.DOWN*sample.g,Gorge.weight(q))
	return flow

func plan(p: Vector2) -> void:
	if grove: grove.focus(p)
	# Match the nearby street blocks in Districts.plan exactly. The two
	# forecourt blocks and empty lots must never acquire a false kerb.
	var city := atlas.nearest(p)
	var centre: Vector2 = Atlas.CITIES[city]
	var home := Vector2i(((p-centre)/80.).round())
	var slabs := 0
	if p.distance_to(centre)<3000.:
		for j in 5:
			for i in 5:
				var q := home+Vector2i(i-2,j-2)
				if q.x==0 and q.y in [0,1]: continue
				if absi(q.x)>23 or absi(q.y)>23: continue
				if atlas.occupied(q,city): slabs |= 1<<(j*5+i)
	surface.set_shader_parameter("street_origin",centre+Vector2(home*80))
	surface.set_shader_parameter("street_slabs",slabs)
	centre_water(p,p)
	wanted.clear()
	pending.clear()
	var tile_centre := Vector2i((p/ROOT).floor())
	for y in range(-3,4):
		for x in range(-3,4):
			_patch((tile_centre+Vector2i(x,y))*ROOT,ROOT,p)
	pending.sort_custom(func(a: Vector3i,b: Vector3i):
		return p.distance_squared_to(Vector2(a.x,a.y)) > p.distance_squared_to(Vector2(b.x,b.y)))
	if pending.is_empty(): advance()

func _patch(corner: Vector2i, width: int, p: Vector2) -> void:
	var d := (p-Vector2(corner)-Vector2.ONE*width*.5).abs()-Vector2.ONE*width*.5
	var ds := d.max(Vector2.ZERO).length_squared()
	if ds>4500.*4500.: return
	var refine := ds < width*width*.83
	# A bare ridge against the sky reveals the full length of each grid
	# edge. Spend one extra terrain level only above the surrounding plain.
	if high_detail and not refine and width==EDGE*4 and ds<710.*710.:
		for q in [Vector2(.25,.25),Vector2(.75,.25),Vector2(.25,.75),Vector2(.75,.75)]:
			var site: Vector2 = Vector2(corner)+q*width
			if atlas.sample(site).x>atlas.grade(site.y)+65.:
				refine = true
				break
	if width > EDGE and refine:
		var half := width >> 1
		for pos in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			_patch(corner+pos*half,half,p)
	else:
		var key := Vector3i(corner.x,corner.y,width)
		wanted[key] = true
		if not tiles.has(key): pending.append(key)

func advance() -> void:
	if not pending.is_empty():
		var key: Vector3i = pending.pop_back()
		tiles[key] = _create(key)
		add_child(tiles[key])
	if pending.is_empty():
		if _depth_dirty:
			_soundings.update(_depth)
			surf.refresh(origin+Vector2(lake.position.x,lake.position.z),_survey,_depth,true)
			_depth_dirty = false
		for k in tiles.keys():
			if not wanted.has(k):
				if k.z==EDGE:shingle.retire(k)
				tiles[k].queue_free()
				tiles.erase(k)
				if crowns: crowns.retire(k)
				if grove: grove.retire(k)
		if crowns: crowns.publish()
		if grove: grove.publish()

func _create(k: Vector3i) -> MeshInstance3D:
	var root := MeshInstance3D.new()
	var cover:=PackedColorArray()
	if bounce_ground and k.z==EDGE:
		cover.resize(STRIDE*STRIDE)
		cover.fill(Color(0.,0.,0.,0.))
	elif k.z==EDGE*2:
		root.add_to_group(preload("res://scripts/surface_bounce.gd").SOURCE)
	root.position = Vector3(k.x-origin.x,0,k.y-origin.y)
	var step := float(k.z)/N
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var masks := PackedVector2Array()
	var fields := PackedVector2Array()
	var outside := false
	for j in STRIDE:
		for i in STRIDE:
			var p := Vector2(k.x+i*step,k.y+j*step)
			var data := atlas.sample(p)
			fields.append(Vector2(atlas.woods.get_noise_2d(p.x,p.y),0.))
			points.append(Vector3(i*step,data.x,j*step))
			masks.append(Vector2(data.y,data.z))
			if data.z < .9: outside = true
	for j in STRIDE:
		for i in STRIDE:
			var a := j*STRIDE+i
			var dx := points[a+int(i<N)]-points[a-int(i>0)]
			var dz := points[a+STRIDE*int(j<N)]-points[a-STRIDE*int(j>0)]
			normals.append(dz.cross(dx).normalized())
	var body: StaticBody3D
	if k.z == EDGE:
		var start := Vector2i(posmod(k.x/4,DEPTH_SIZE),posmod(k.y/4,DEPTH_SIZE))
		for z in N:
			for x in N:
				_depth.set_pixel(start.x+x,start.y+z,Color(points[z*STRIDE+x].y,0.,0.))
		_depth_dirty = true
		body = StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var tris := PackedVector3Array()
		tris.resize(faces.size())
		for i in faces.size(): tris[i] = points[faces[i]]
		shape.shape = ConcavePolygonShape3D.new()
		shape.shape.set_faces(tris)
		body.add_child(shape)
		root.add_child(body)
	if outside and (k.z<=EDGE*4 or (high_detail and k.z==EDGE*8)):
		var breaks := PackedVector2Array()
		if k.z==EDGE and contacts.enabled: contacts.begin(k,points)
		_scatter(root,k,points,body,fields,breaks)
		if k.z==EDGE:
			if contacts.enabled: contacts.publish(k)
			sward.plant(root,atlas,Vector2(k.x,k.y),N,step,points,masks,fields,breaks,cover)
	if not cover.is_empty():
		# The GI volume is view-independent. Share the collision lattice,
		# without vertical skirts or camera-dependent parallax/wind.
		var shell:=MeshInstance3D.new()
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_TEX_UV]=masks
		data[Mesh.ARRAY_COLOR]=cover
		data[Mesh.ARRAY_INDEX]=faces
		shell.mesh=ArrayMesh.new()
		shell.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		shell.material_override=bounce_ground
		shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shell.add_to_group(preload("res://scripts/surface_bounce.gd").SOURCE)
		root.add_child(shell)
	for i in fringe:
		points.append(points[i]-Vector3.UP*step*5.)
		normals.append(normals[i])
		masks.append(masks[i])
		fields.append(fields[i])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = masks
	arrays[Mesh.ARRAY_TEX_UV2] = fields
	arrays[Mesh.ARRAY_INDEX] = skirt
	root.mesh = ArrayMesh.new()
	root.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	root.material_override = surface
	return root

# The leeward side of mature trees shelters small colonies. Seed positions
# independently; rejected plants never perturb a trunk or the collision map.
func _grove(batches: Dictionary,data: Atlas,corner: Vector2,points: PackedVector3Array,stem: Vector2,
		yaw: float,size: float,style: int,woods: float) -> void:
	var im := data.nearest(stem+corner)
	var centre: Vector2 = Atlas.CITIES[im]
	var wet := smoothstep(-.34,.43,woods+.17*cos(yaw*3.7))
	var angle := yaw*.76+1.09
	for i in 4+roundi(5.*wet):
		var a:=angle+sin(3.77*i+yaw)*1.43
		var p:=stem+Vector2.from_angle(a)*(.93+.26*size+.18*i)
		if p.x<.47 or p.y<.47 or p.x>95.53 or p.y>95.53:continue
		var q:=p+corner
		if data.urban_distance(q-centre,im)<Atlas.RADIUS[im]+74.:continue
		if data.track_distance(q)<7.2:continue
		var pier:=q-Atlas.PIER
		if absf(pier.x)<25. and pier.y>-25. and pier.y<145.:continue
		if q.distance_squared_to(Atlas.SWITCH)<31.*31.:continue
		var sub:=p*(float(N)/EDGE)
		var ix:=int(sub.x)+int(sub.y)*STRIDE
		var uv:=sub-sub.floor()
		var point:=points[ix] if uv.x+uv.y<=1. else points[ix+STRIDE+1]
		var normal:=(points[ix+STRIDE]-point).cross(points[ix+1]-point).normalized()
		if normal.y<0.:normal=-normal
		if normal.y<.77:continue
		var h:=point.y-(normal.x*(p.x-point.x)+normal.z*(p.y-point.z))/normal.y
		if h<.63:continue
		var kind:="litter" if i==0 else ("shrub" if i==4 and wet>.48 else "bracken")
		var s:=(.56+.52*wet+.22*cos(3.74*i+yaw))*(.65 if kind=="shrub" else 1.)
		var pose:=Basis(Quaternion(Vector3.UP,normal))*Basis(Vector3.UP,a*2.67)
		_add(batches,kind,style,Transform3D(pose.scaled(Vector3.ONE*s),Vector3(p.x,h-.012,p.y)))

# Integrate overlapping crowns into one diffuse sky occlusion term. Leave
# the unshared outer row at the regional value so adjacent tiles agree.
func _shade(fields: PackedVector2Array, centre: Vector2, radius: float) -> void:
	var r2 := radius*radius
	for z in range(maxi(1,ceili(centre.y-radius)),mini(N,floori(centre.y+radius)+1)):
		for x in range(maxi(1,ceili(centre.x-radius)),mini(N,floori(centre.x+radius)+1)):
			var f := maxf(0.,1.-centre.distance_squared_to(Vector2(x,z))/r2)
			var k := x+z*STRIDE
			fields[k].y += (1.-fields[k].y)*f*f*.89

func _add(batches: Dictionary, kind: String, style: int, t: Transform3D) -> void:
	if not batches.has(kind): batches[kind] = {}
	if not batches[kind].has(style): batches[kind][style] = []
	batches[kind][style].append(t)

# Spalled fragments use the existing chip batches and their own supporting
# triangle. Rotating a whole skirt with the large rock leaves gravel floating
# where it crosses a slope break.
func _fragments(batches: Dictionary, points: PackedVector3Array, p: Vector2, yaw: float, size: float, variant: int, submerged := false) -> void:
	for i in 3:
		var phi := yaw+2.39*i+variant*.72
		var chip := p+Vector2.from_angle(phi)*size*(.73+.14*sin(phi*3.9))
		if chip.x<.25 or chip.y<.25 or chip.x>EDGE-.25 or chip.y>EDGE-.25: continue
		var cell := chip*(float(N)/EDGE)
		var k := int(cell.y)*STRIDE+int(cell.x)
		var uv := cell-cell.floor()
		var base := points[k] if uv.x+uv.y<=1. else points[k+STRIDE+1]
		var n := (points[k+STRIDE]-base).cross(points[k+1]-base).normalized()
		if n.y<0.: n = -n
		if n.y<.76: continue
		var h := base.y-(n.x*(chip.x-base.x)+n.z*(chip.y-base.z))/n.y
		if submerged and h>-.39: continue
		var pose := Basis(Quaternion(Vector3.UP,n))*Basis(Vector3.UP,phi*5.37)
		var scale_ := clampf(size*(.86+.26*cos(phi*7.1)),.61,1.53)
		var fragment := Transform3D(pose.scaled(Vector3.ONE*scale_),Vector3(chip.x,h-.004,chip.y))
		_add(batches,"chips",(variant+i)%3,fragment)
		if contacts.enabled and fragment.origin.y>.19: contacts.insert("chips",(variant+i)%3,fragment,.004)

# Stranded gravel on the two flanks of the jetty. Keep the deck and path
# free of obstacles. Each fan shares the existing chip meshes and batches.
func _pier_shingle(k: Vector3i, batches: Dictionary, points: PackedVector3Array) -> void:
	var quay := Atlas.PIER-Vector2(k.x,k.y)
	if quay.x < -27. or quay.x>EDGE+27. or quay.y < -31. or quay.y>EDGE-9.: return
	var rng := RandomNumberGenerator.new()
	rng.seed = 786399
	for side: float in [-1.,1.]:
		for i in 24:
			var x := rng.randf_range(8.2,25.)
			var z := rng.randf_range(11.4,19.6)+.58*sin(x*1.36)
			var p := quay+Vector2(side*x,z)
			var angle := rng.randf_range(-PI,PI)
			var size := rng.randf_range(.56,1.82)
			if p.x<0. or p.y<0. or p.x>=EDGE or p.y>=EDGE: continue
			_fragments(batches,points,p,angle,size,i%3)
	# The quay exclusion suppresses all ordinary scatter here. Continue
	# the shingle into the water in broken fans on the lee of the piles.
	# Keep these after the dry draws so the exposed shore keeps its seed.
	for side: float in [-1.,1.]:
		for fan in 11:
			var centre := Vector2(side*(4.64 if fan==0 else 1.32+2.2*fan),24. if fan==0 else 21.3+.86*sin(fan*3.57))
			for i in 6:
				var distance_m := rng.randf_range(.78,3.92)
				var dir := rng.randf_range(-.67,.67)
				var p := quay+centre+TIDE.rotated(dir)*distance_m
				var size := rng.randf_range(.61,1.92)*(1.2-.11*distance_m)
				if p.x<0. or p.y<0. or p.x>=EDGE or p.y>=EDGE: continue
				_fragments(batches,points,p,dir+fan*.53,size,(i+fan)%3,true)

func _river_rocks(k: Vector3i, points: PackedVector3Array, body: StaticBody3D, batches: Dictionary, breaks: PackedVector2Array) -> void:
	var corner := Vector2(k.x,k.y)
	for rock: Vector4 in Gorge.ROCKS:
		var p := Gorge.site(Vector2(rock.x,rock.y))
		var pos := p-corner
		if pos.x<0. or pos.y<0. or pos.x>=EDGE or pos.y>=EDGE: continue
		var pose := Gorge.pose(rock,Gorge.floor_sample(atlas,p))
		pose.origin -= Vector3(corner.x,0.,corner.y)
		var style := int(rock.w)
		_add(batches,"stone",style,pose)
		breaks.append(pos)
		if contacts.enabled: contacts.insert("stone",style,pose,.24+.058*rock.z)
		if high_detail: _fragments(batches,points,pos,rock.y,rock.z,style)
		var col := CollisionShape3D.new()
		col.transform = pose
		col.shape = outcrops.support_mesh(style).create_convex_shape(true,true)
		body.add_child(col)

func _scatter(root: Node3D, k: Vector3i, points: PackedVector3Array, body: StaticBody3D, fields: PackedVector2Array, breaks: PackedVector2Array) -> void:
	var rng := RandomNumberGenerator.new()
	var batches := {}
	var grades := {}
	var tile_style := posmod(hash(Vector2i(k.x,k.y)),3)
	var lod := 0 if k.z==EDGE else (1 if k.z==EDGE*2 else 2)
	var gorge := lod==0 and Vector2(k.x+48,k.y+48).distance_squared_to(Gorge.CENTRE)<96.*96.
	if gorge: _river_rocks(k,points,body,batches,breaks)
	for j in range(0,k.z,EDGE):
		for i in range(0,k.z,EDGE):
			var corner := Vector2(k.x+i,k.y+j)
			rng.seed = hash(corner)
			var city := atlas.nearest(corner)
			var local: Vector2 = corner - Atlas.CITIES[city]
			if atlas.urban_distance(local,city)<Atlas.RADIUS[city]-145.: continue
			# The 768 m high-detail ring keeps the first reproducible
			# samples from each 96 m owner. No extra atlas-wide traversal.
			var count:int=[645,85,54][lod]
			if k.z>EDGE*4:
				# Carry the wooded parts of the same noise field through the
				# haze, preserving the open meadows between clumps.
				var stand:=atlas.woods.get_noise_2d(corner.x+48.,corner.y+48.)
				count=9+roundi(16.*smoothstep(-.22,.43,stand))
			for index in count:
				var pos := Vector2(rng.randf(),rng.randf())*EDGE
				var p := pos+corner
				var r := rng.randf()
				var sz := rng.randf_range(.74,1.67)
				var yaw := rng.randf()*TAU
				if atlas.urban_distance(local+pos,city)<Atlas.RADIUS[city]+72: continue
				# Retain clearances for every trunk and its original collider.
				# Smaller growth can colonise the verge up to the ballast.
				var route := atlas.track_distance(p)
				if route < (9. if index<54 else 5.3): continue
				var basin := p-Atlas.PIER
				if absf(basin.x)<25. and basin.y>=-25. and basin.y<=145.: continue
				var yard := p-Atlas.SWITCH
				if yard.length_squared()<31.*31.:
					if index<54: continue
					if absf(yard.x+1.)<7.5 and absf(yard.y-13.)<5.: continue
				pos += Vector2(i,j)
				var sub := pos*N/k.z
				var m := int(sub.y)*STRIDE+int(sub.x)
				var uv := sub-sub.floor()
				var h: float
				var lower := uv.x+uv.y <= 1.
				if lower:
					h = points[m].y*(1.-uv.x-uv.y)+uv.x*points[m+1].y+uv.y*points[m+STRIDE].y
				else:
					h = points[m+STRIDE+1].y*(uv.x+uv.y-1.)+points[m+1].y*(1.-uv.y)+points[m+STRIDE].y*(1.-uv.x)
				# Extend the shingle below the lowest trough. Only nonblocking
				# scatter sites are eligible, so tree and boulder seeds stay put.
				var shoal := high_detail and lod==0 and index>=54 and h>=-1.22 and h<-.025
				var chute := gorge and Gorge.weight(Gorge.local(p))>.46 and h<.23
				if chute and index<54: continue
				if h<-.45 and (not shoal or r>.54): continue
				var patch := atlas.woods.get_noise_2d(p.x,p.y)
				# Keep the original draw sequence across all three rings. Reuse
				# nonblocking groundcover sites for the seedling and litter layers.
				var kind := "grass"
				var style := index%3 if high_detail or lod==0 else tile_style
				var drift := lod==0 and index>=85 and h>.2
				if index<54:
					if r>.52+patch: continue
					kind = ""
					if k.z>EDGE*4 and (r<.096 or h>387. or h<1.2): continue
					if r<.096 or h>410.:
						kind = "stone"
						style = index%6 if lod<2 else tile_style
					# Exposed scarps above the cut support scree, not trees.
					elif h>=3.8 and h>atlas.grade(p.y)+24. and route>96.:
						var opposite := m if lower else m+STRIDE+1
						var rise := Vector2(points[m+1].y,points[m+STRIDE].y)-Vector2.ONE*points[opposite].y
						if rise.length_squared()>float(k.z*k.z)/(N*N)*(.46+.24*r):
							if r>.23 or k.z>EDGE*4: continue
							kind = "stone"
							style = index%6 if lod<2 else tile_style
					if kind!="stone":
						var colony:=atlas.woods.get_noise_2d(p.x*3.13+217.,p.y*3.13-963.)
						kind=Species.choose(h,patch,colony,float(hash(p)&0xffff)/65536.)
				elif h<1.1:
					kind = "reeds"
					# Pebble fans in the exposed drawdown zone. Keep the
					# reed bed in sheltered water and the original site seed.
					if chute or (shoal and (h<-.45 or r<.45+.29*cos(p.y*.77+p.x*.59))):
						kind = "chips"
						sz *= 1.21+.63*r
					elif high_detail and lod==0 and h>-.025 and r<.34+.18*cos(p.y*.77+p.x*.59):
						kind = "chips"
						sz *= 1.18+minf(.49,h*.61)
				elif drift and index%19==0:
					kind = "chips"
					sz *= 1.48
				elif drift and index%17==0 and h<395.: kind = "litter"
				elif drift and index%59==0 and patch>-.12 and h<345. and route>10.:
					kind = "log" if index==295 else "snag"
					style = index%3 if kind=="snag" else 0
					sz *= 1.08 if kind=="log" else .91
				elif r<.065 and route>8. and h<365.: kind = "shrub"
				elif lod>0 or h>345.: continue
				else:
					var clump := atlas.woods.get_noise_2d(p.x*13.,p.y*13.)
					if r<.115 and patch>-.16 and route>10. and h>6.:
						kind = "sapling"
					elif route>9. and patch>-.11 and clump>.13 and h<280.:
						kind = "bracken"
					elif r>.63: kind = "tuft"
					else: sz *= .72
					sz *= clampf(.92+.56*clump,.46,1.37)*lerpf(.53,1.,smoothstep(5.4,9.3,route))
				var t := Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*sz),Vector3(pos.x,h-.24,pos.y))
				if body and index<54:
					var col := CollisionShape3D.new()
					var trunk := CylinderShape3D.new()
					trunk.radius = (.67 if kind=="stone" else .23)*sz
					trunk.height = (1.4 if kind=="stone" else 4.)*sz
					col.shape = trunk
					col.position = t.origin+Vector3.UP*trunk.height*.5
					body.add_child(col)
				if index<54 and kind!="stone" and lod<=1:
					_shade(fields,sub,clampf(7.6*sz*N/k.z,1.,3.1))
				if lod==0:
					var tangent := points[m+1]-points[m] if lower else points[m+STRIDE+1]-points[m+STRIDE]
					var fall := points[m+STRIDE]-points[m] if lower else points[m+STRIDE+1]-points[m+1]
					tangent = tangent.normalized()
					var normal := fall.cross(tangent).normalized()
					var fitted := Basis(tangent,normal,tangent.cross(normal))*t.basis
					if index<54 or kind in ["chips","snag","log"]:
						breaks.append(pos)
						if kind=="log":
							var arm := Vector2(fitted.x.x,fitted.x.z)*1.06
							breaks.append(pos+arm)
							breaks.append(pos-arm)
					if kind=="stone":
						# Sink the narrow tips of the scanned base proportionally,
						# leaving the original gameplay cylinder in place.
						t.basis = fitted
						t.origin -= normal*(.058*sz)
						if contacts.enabled: contacts.insert(kind,style,t,.24*normal.y+.058*sz)
						if high_detail and normal.y>.76: _fragments(batches,points,pos,yaw,sz,style)
					elif index<54:
						if high_detail and normal.y>.78 and route>10. and h>1.1 and h<340.:
							_grove(batches,atlas,Vector2(k.x,k.y),points,pos,yaw,sz,style,patch)
						# Ground plane in trunk coordinates. Only the exposed
						# roots bend to this plane. The trunk remains vertical.
						var slope := normal/maxf(.56,normal.y)/sz
						grades[t.origin] = Color(-slope.dot(t.basis.x),-slope.dot(t.basis.z),.24/sz,sz)
						if high_detail and h>.3 and normal.y>.83:
							var roots := Transform3D(fitted,Vector3(pos.x,h,pos.y)-normal*(.025*sz))
							_add(batches,"roots",index%2,roots)
							if contacts.enabled: contacts.insert("roots",index%2,roots,.025*sz,style)
						elif contacts.enabled:
							contacts.insert("trunk",0,Transform3D(fitted,Vector3(pos.x,h,pos.y)),0.,style)
					elif kind in ["sapling","reeds","shrub"]:
						if normal.y<.72: continue
						t.origin.y = h-.083
						if kind=="reeds":
							# Each culm takes its own elevation on this triangle.
							var slope := normal/normal.y/sz
							grades[t.origin] = Color(-slope.dot(t.basis.x),-slope.dot(t.basis.z),.083/sz,sz)
					else:
						if normal.y<.71 and kind!="chips": continue
						t.basis = fitted
						t.origin.y = h-(.009 if kind in ["chips","snag","log","litter","tuft"] else .028)
						if kind=="chips" and h<.31 and high_detail and normal.y>.78:
							_fragments(batches,points,pos,yaw,sz*.56,style)
				elif index>=54: t.origin.y = h-.083
				if index>=54 and kind not in ["snag","chips","sapling"]: style = tile_style
				if kind=="tuft":
					# Blades vanish by 22 m. Split their batches at 24 m so
					# invisible far corners are not still sent to the GPU.
					# Multiples of three retain the original mesh variant.
					style += 3*(int(pos.x/24.)+4*int(pos.y/24.))
				if lod==0 and contacts.enabled and kind in ["chips","log","snag"]:
					if kind!="chips" or t.origin.y>.19: contacts.insert(kind,style,t,.009)
				_add(batches,kind,style,t)
	if high_detail and lod==0:
		_pier_shingle(k,batches,points)
		shingle.scatter(root,k,points,batches)
	if crowns and k.z<=EDGE*4: crowns.record(k,batches)
	for kind: String in batches:
		for style: int in batches[kind]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			var trunk_grade := lod==0 and kind in Species.KINDS
			var reed_grade := lod==0 and kind=="reeds"
			var scan_grade := lod==0 and contacts.enabled and outcrops.VARIANTS.has(kind)
			mm.use_custom_data = trunk_grade or reed_grade or scan_grade
			mm.mesh = outcrops.mesh(kind,style,lod) if outcrops.VARIANTS.has(kind) else flora.mesh(kind,style,lod)
			if lod==0 and kind in ["stone","chips","reeds"]:
				_bind_bank(mm.mesh.surface_get_material(0))
			var instances: Array = batches[kind][style]
			if grove and trunk_grade:
				grove.record(k,Vector2(k.x,k.y),kind,instances,mm.mesh)
			mm.instance_count = instances.size()
			for i in mm.instance_count:
				mm.set_instance_transform(i,instances[i])
				if trunk_grade or reed_grade: mm.set_instance_custom_data(i,grades[instances[i].origin])
				if scan_grade:
					var c: Vector3 = instances[i].origin
					mm.set_instance_custom_data(i,Color(c.x,c.z,contacts.slot(k),1.))
			var draw := MultiMeshInstance3D.new()
			draw.multimesh = mm
			# CPU bounds contain the unbent mesh. Allow for the crown's
			# shader-side height/lean and for tips crossing a cascade edge.
			if trunk_grade: draw.extra_cull_margin = 5.0
			elif lod==0 and kind in ["grass","tuft","bracken","reeds","sapling","shrub"]:
				draw.extra_cull_margin = .32
			if reed_grade: draw.set_instance_shader_parameter("patch_corner",Vector2(k.x,k.y))
			if trunk_grade or (lod==0 and kind in ["sapling","shrub"]): draw.lod_bias=.71
			if trunk_grade: draw.set_instance_shader_parameter("rooted_patch",true)
			if scan_grade: draw.set_instance_shader_parameter("support_page",true)
			if kind in ["grass","tuft","bracken","litter","chips","roots","snag","log","sapling"]:
				draw.visibility_range_end = 102. if kind in ["roots","litter","chips","tuft"] else 155.
				draw.visibility_range_end_margin = 6.
			if kind=="tuft":
				draw.visibility_range_end = 46.
				draw.visibility_range_end_margin = 2.
			if lod>0 or kind=="chips" or (not high_detail and kind in ["grass","tuft","litter","roots"]):
				draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(draw)
