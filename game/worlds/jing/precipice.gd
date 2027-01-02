extends Node3D
## The sword sanctuary occupies the ravine east of Yanhuiguan. Coordinates
## are in metres from its city datum, including all paths and collision.
const Forge = preload("res://scripts/relay_forge.gd")
const SwordForge = preload("sword_forge.gd")
const Geology = preload("geology.gd")
const Outcrop = preload("outcrop_mesh.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("efa84c")
const ROPE := Color("ab8354")
const RED := Color("99271b")
const IRON := Color("342f31")
const BEAM := Color("5c3228")
const SLATE := Color("73716a")
const ROCK := 6
const SILK := 7
const IVY := 8
const WOOD := 9
const PILE := 10
const FORGED := 12
const DECKING := 13
const HEMP := 14
const COURT := 15
const HEART := Vector3(714,84,227)
const HEIGHTS := [0.,.31,.43,.499,.52,.565,.644,.67,.714,.743,.755,.818,.844,.869,.912,.932,.958,.981,1.]
var _geo := Forge.new()
var _collision := PackedVector3Array()
var _rng := RandomNumberGenerator.new()
var _district: Node3D
var _props: StaticBody3D
var _batches := {}
var _finish := ShaderMaterial.new()
var _photo := false
var _joints := FastNoiseLite.new()
var _outcrop := Outcrop.new()
var _strata: ShaderMaterial
var _sacred_air:=preload("sacred_air.gd").new()

func build(world: Node3D) -> void:
	_district = world.district
	_props=StaticBody3D.new()
	add_child(_props)
	_rng.seed = 76408
	_finish.shader = preload("precipice_finish.gdshader")
	_finish.set_shader_parameter("cliff",preload("materials/mossy_rock_diff_1k.jpg"))
	_finish.set_shader_parameter("relief",preload("materials/mossy_rock_nor_gl_1k.jpg"))
	_finish.set_shader_parameter("grain",preload("res://assets/surfaces/concrete_diff_1k.jpg"))
	_finish.set_shader_parameter("mould",ImageTexture.create_from_image(SwordForge.MOULD))
	_finish.set_shader_parameter("bronze_face",preload("res://assets/finishes/jing_3.png"))
	_photo = world.photo
	if _photo:
		_strata = Outcrop.finish()
		_joints.seed = 18235
		_joints.frequency = .096
		_joints.fractal_octaves = 3
		_finish.set_shader_parameter("photo",true)
		Geology.mineral_maps(_finish)
		_finish.set_shader_parameter("planks",preload("materials/weathered_planks_diff_2k.jpg"))
		_finish.set_shader_parameter("peeling",preload("materials/wear/wood_peeling_paint_weathered_mask_1k.jpg"))
		_finish.set_shader_parameter("silk",preload("materials/artisan/silk.png"))
		_finish.set_shader_parameter("vine",preload("materials/forest/tree_small_02_leaves_diff_1k.jpg"))
		_finish.set_shader_parameter("vine_a",preload("materials/forest/tree_small_02_leaves_alpha_1k.jpg"))
	# Narrow outcrops rising from the floor of the ravine.
	for item: Vector4 in [
		Vector4(623,121,287,23),Vector4(586,74,327,16),Vector4(649,61,371,17),
		Vector4(752,58,407,16),Vector4(796,144,345,24),Vector4(825,74,394,13),
		Vector4(618,182,169,26),Vector4(568,93,208,21),Vector4(648,129,111,19),
		Vector4(708,188,89,28),Vector4(777,117,127,27),Vector4(828,191,87,16),
		Vector4(656,67,224,20),Vector4(787,71,280,17),Vector4(585,44,132,17)]:
		var p := Vector3(item.x,item.y,item.z)
		var pavilion := p.y>115 and p.x not in [648.,708.,828.]
		_peak(p,item.w,.46,pavilion)
		if pavilion:
			_place("pavilion",p,1.26)
			_place("pine",p+X*5.3,1.43)
		for i in 4:
			var angle := (i+_rng.randf()*.61)*PI*.5
			var rock := p+X.rotated(Y,angle)*item.w*_rng.randf_range(.57,1.18)
			rock.y -= _rng.randf_range(12.,p.y*.7)
			_peak(rock,item.w*_rng.randf_range(.22,.52),.18)
		if _photo: _emit_wall()
	_peak(Vector3(714,70.8,450),24,.92)
	_peak(Vector3(714,82.7,241),48,.81)
	_peak(Vector3(825,109,244),31,.82)
	_peak(Vector3(823,128.9,161),24,.78)
	_peak(Vector3(825,108,190),17,.87)
	_peak(Vector3(631,31.2,455),15,.83)
	if _photo: _emit_wall()
	_flush()
	_approach()
	_sanctuary()
	_flush()
	_shackle(Vector3(623,119,287),-1.,30.)
	_shackle(Vector3(796,140,345),1.,33.)
	_chain(Vector3(623,107,287),Vector3(618,169,169),31.)
	_chain(Vector3(618,169,169),Vector3(708,172,89),25.)
	_chain(Vector3(708,172,89),Vector3(828,170,87),22.)
	_chain(Vector3(796,140,345),Vector3(825,105,244),27.)
	_sword(HEART)
	_flush()
	for mesh in _batches:
		var spots: Array = _batches[mesh]
		if not _photo:
			_instances(mesh,spots)
			continue
		# A wall can contain dozens of pines, from eye level to the far ridge.
		# Give small groups their own bounds so nearby trees keep their needles.
		if mesh.resource_name.begins_with("pine_"):
			_wall_pines(mesh,spots)
			continue
		var scans: Dictionary = _district.geology.meshes
		if mesh not in [scans.boulder_01,scans.jl_face,scans.jl_cliff]:
			_instances(mesh,spots)
			continue
		# Lod and shadow culling operate on the entire MultiMesh. Keep a
		# nearby landing from pulling all the far pillars into its LOD.
		var label := "RavineLedging" if mesh==scans.boulder_01 else ("RavineCliff" if mesh==scans.jl_cliff else "RavineFace")
		preload("rock_contacts.gd").batch(self,mesh,spots,label,1600)
		var groups := {}
		for pose: Transform3D in spots:
			# Separate the near relief on one spire from the next across the ravine.
			var key := Vector3i((pose.origin/68.).floor())
			if not groups.has(key): groups[key] = []
			groups[key].append(pose)
		for group in groups.values():
			_instances(mesh,group,.29 if mesh==scans.jl_cliff else (.31 if mesh==scans.jl_face else .092),true)
	_batches.clear()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_collision)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.add_child(cs)
	add_child(body)
	_collision.clear()
	_sacred_air.ravine(self,HEART,_photo)
	_sacred_air.set_period(world.daylight.period)
	world.daylight.period_changed.connect(_sacred_air.set_period)

func _emit_wall() -> void:
	# Cull each freestanding spire with its own buttresses. All three
	# topologies share a vertex stream and the same displacement mask.
	var draw := MeshInstance3D.new()
	draw.name = "Strata%d"%get_child_count()
	draw.mesh = _outcrop.mesh(_strata)
	draw.lod_bias = .47
	draw.extra_cull_margin = 1.
	add_child(draw)
	_outcrop = Outcrop.new()

func _wall_pines(middle: Mesh,spots: Array) -> void:
	var groups := {}
	for pose: Transform3D in spots:
		var key := Vector3i((pose.origin/43.).floor())
		if not groups.has(key): groups[key]=[]
		groups[key].append(pose)
	var age := int(middle.resource_name.get_slice("_",1))
	var fine: Mesh = _district.garden.mesh("pine",age,0)
	var far: Mesh = _district.garden.mesh("pine",age,2)
	for group in groups.values():
		var bounds: AABB = group[0]*fine.get_aabb()
		for pose: Transform3D in group: bounds=bounds.merge(pose*fine.get_aabb())
		# Godot measures all visibility distances from the AABB centre.
		# Keep exactly the same centre and cut planes for the three tiers.
		var cut := 52.+minf(29.,bounds.size.length()*.42)
		var i := 0
		for tree: Mesh in [fine,middle,far]:
			var draw := _instances(tree,group)
			draw.custom_aabb=bounds.grow(1.4)
			draw.visibility_range_begin=[0.,cut,213.][i]
			draw.visibility_range_end=[cut,213.,0.][i]
			draw.visibility_range_begin_margin=0.
			draw.visibility_range_end_margin=0.
			i+=1

func _instances(mesh: Mesh,spots: Array,bias := 1.,stratified := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = stratified
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i,spots[i])
		if stratified:
			var q: Vector3 = spots[i].origin
			mm.set_instance_custom_data(i,Color(q.x,q.y,q.z))
	var visual := MultiMeshInstance3D.new()
	visual.multimesh = mm
	visual.lod_bias = bias
	if stratified and mesh==_district.geology.meshes.boulder_01:
		visual.material_override = _district.geology.crag_finish
	add_child(visual)
	if mesh.has_meta(&"jing_windows"): preload("casements.gd").submit(self,mesh,spots)
	return visual

func _flush() -> void:
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _geo._pos
	a[Mesh.ARRAY_NORMAL] = _geo._nor
	a[Mesh.ARRAY_INDEX] = _geo._idx
	a[Mesh.ARRAY_TEX_UV] = _geo._uv
	a[Mesh.ARRAY_COLOR] = _geo._col
	a[Mesh.ARRAY_CUSTOM0] = _geo._pay
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _finish
	mi.extra_cull_margin = 4.
	add_child(mi)
	_geo = Forge.new()

func _place(kind: String,p: Vector3,s := 1.,yaw := 0.) -> void:
	var mesh: Mesh
	if kind in ["pine","maple","rock","shrub"]:
		var age := posmod(hash(Vector3i(p)),3) if _photo and kind=="pine" else 2
		mesh = _district.garden.mesh(kind,age,0 if _photo and kind=="shrub" else 1)
	elif kind.begins_with("s_"):
		mesh = _district.settlements.mesh(kind,2,0)
	else:
		mesh = _district.architecture.projected(kind,2)
	var turn := Basis(Y,yaw)
	if not _batches.has(mesh): _batches[mesh]=[]
	_batches[mesh].append(Transform3D(turn.scaled(Vector3.ONE*s),p))
	if kind in ["pine","maple"]:
		var age := posmod(hash(Vector3i(p)),3) if _photo and kind=="pine" else 2
		_district.trunks.fit(_props,kind,age,_batches[mesh][-1],_photo)
	if kind.begins_with("s_") or kind in ["arch","pavilion"]:
		# These use the same open arch, pavilion and street prototypes as town.
		_district._append({},_props,kind,2,_batches[mesh][-1])
	if kind=="rock":
		var faces:=preload("rock_contacts.gd")._surface(mesh,520)
		_collision.append_array(Transform3D(turn.scaled(Vector3.ONE*s),p)*faces)
	if kind in ["pagoda","hall"]:
		var box := Vector3(10,36,10) if kind=="pagoda" else Vector3(22,12,14)
		_block(p+Y*(box.y*.5*s),box*s,turn)

func _solid(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	_collision.append_array(PackedVector3Array([a,c,b,a,d,c]))

func _block(p: Vector3,size: Vector3,turn := Basis.IDENTITY) -> void:
	for f in Forge.FACES:
		var c: Vector3 = p+turn*(f[0]*size*.5)
		var x: Vector3 = turn*(f[1]*size*.5)
		var y: Vector3 = turn*(f[2]*size*.5)
		_solid(c-x-y,c+x-y,c+x+y,c-x+y)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	var n := (c-a).cross(d-b).normalized()
	var k := _geo._pos.size()
	for v: Vector3 in [a,b,c,d]: _geo._v(v,n,Vector2.ZERO,Vector2.ONE)
	_geo._idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))

# Keep rock and vegetation clear of the bridge approaches. The carved
# recess extends a few metres beyond each deck and its railings.
func _clearance(q: Vector3) -> float:
	if q.z > 443. and q.z<466. and q.x<701.:
		return minf(70.,maxf(0.,minf(32.,(q.x-546.)*.42))+maxf(0.,q.x-640.)*.7547)-2.
	if absf(q.x-714.)<11. and q.z>=270. and q.z<=438.:
		var t := clampf((430.-q.z)/148.,0.,1.)
		return 70.+12.*t-46.4*t*(1.-t)
	if absf(q.z-264.)<12. and q.x>742. and q.x<811.:
		var t := clampf((q.x-750.5)/51.,0.,1.)
		return 82.+26.*t-12.4*t*(1.-t)
	if absf(q.x-807.)<10. and q.z>164. and q.z<216.:
		return clampf(108.+(206.-q.z)*.625,108.,128.)
	return INF

# A fluted stalk through the bedrock, broad weathered shoulders, then a
# shorter crown. Joints follow the same direction at every height so that
# notches continue as deep vertical fissures instead of independent noise.
func _peak(p: Vector3,r: float,cap: float,pavilion := false) -> void:
	var rand := RandomNumberGenerator.new()
	rand.seed = hash(p)
	var shelf := cap>.7
	var spur := cap<.2
	var count := (17 if spur else 53) if _photo else (11 if spur else 29)
	var base_angle := rand.randf()*TAU
	var lean := X.rotated(Y,base_angle)*r*rand.randf_range(.17,.63)
	var warp := rand.randf_range(0.,TAU)
	var stretch := rand.randf_range(.64,1.1)
	var color := Color("586469").lerp(Color("968578"),rand.randf())
	var radial := PackedVector3Array()
	var crests := PackedFloat32Array()
	var joints := PackedFloat32Array()
	for j in count:
		var angle := (j+(.24*sin(j*4.3+warp) if _photo else 0.))*TAU/count
		var radius := (.94+.085*sin(angle*5.+warp)+.125*cos(3.*angle+warp))
		if _photo:
			# Steep joint sets break up the outline for the whole height of
			# a buttress. Some slots die out before reaching the shoulder.
			var fault := absf(sin(angle*4.+warp+sin(angle*3.)*.68))
			var slot := 1.-smoothstep(.04,.39,fault)
			radius *= 1.-slot*.17+.081*cos(angle*9.+warp)
			joints.append(slot)
		elif j%4==1:
			radius *= rand.randf_range(.63,.86)
		var axis := Vector3(cos(angle),0,-sin(angle)*(1. if shelf else stretch))
		radial.append(axis.rotated(Y,base_angle)*r*radius*rand.randf_range(.89,1.1))
		crests.append(rand.randf_range(.56,1.1)*(.42+.29*sin(3.*angle+warp)+.27*cos(angle)))
	var last := PackedVector3Array()
	var skin: Array[PackedVector3Array] = []
	var previous_bed := PackedVector3Array()
	# Slip a resistant ledge and its recessed underside into the exposed
	# upper walls. Leave the deck anchors and bridge clearances unchanged.
	var bands: Array[float] = []
	var tiers := PackedInt32Array()
	for k in HEIGHTS.size():
		var t: float = HEIGHTS[k]
		if _photo and not spur and k>2 and t-HEIGHTS[k-1]>.036:
			bands.append(lerpf(HEIGHTS[k-1],t,.36))
			bands.append(lerpf(HEIGHTS[k-1],t,.51))
			tiers.append(-2)
			tiers.append(-1)
		bands.append(t)
		tiers.append(k)
	for i in bands.size():
		if spur and i%2==1 and i<14: continue
		var row := PackedVector3Array()
		var t := bands[i]
		var tier := tiers[i]
		var crown := smoothstep(.81,1.,t)
		var bulk := 1.47-.79*smoothstep(.08,.93,t)+.084*sin(warp+t*(13.+warp*2.))
		if not _photo and tier in [4,7,10,13,16]: bulk += .047+.049*cos(tier+warp)
		var extent := lerpf(bulk,cap,crown)
		var center := Vector3(p.x,lerpf(-56.,p.y,t),p.z)+lean*sin(PI*t)
		if not shelf: center += lean.cross(Y)*sin(t*9.+warp)*.29*(1.-crown)
		for j in count:
			var axis := radial[j]
			var q := center+axis*extent*(1.+.042*cos(t*23.+j)+.077*sin(t*13.+j*.57+warp))
			q.y += (2.1*sin(j*1.23+warp)+rand.randf_range(-.56,.56))*(1.-crown)
			if _photo:
				# Flute the upright column, then fracture it along the strike
				# shared with the mineral seams in the rock shader.
				var flute := _joints.get_noise_3d(q.x,q.y*.16,q.z)
				var along := q.y+.08*q.x-.112*q.z+flute*2.8
				var bed := _joints.get_noise_3d(q.x*.32,along*.88,q.z*.35)
				var lip := smoothstep(-.32,.31,bed+flute*.23)
				var cut := 1.-smoothstep(.01,.19,absf(bed+.13))
				var shift := flute*.24 + .13*(lip-.5) - .077*cut
				shift += joints[j]*.12*maxf(.0,-bed+.32)
				if tier<0: shift += lip*(-.068 if tier==-2 else .044)
				q += axis*shift*(1.-crown)
				q.y += (1.-crown)*(1.87*flute+1.36*bed-.08*axis.x+.112*axis.z)
			if not shelf: q.y -= crests[j]*r*crown*(.46 if pavilion else .87)
			q.y = minf(q.y,_clearance(q))
			row.append(q)
		if _photo: skin.append(row)
		if _photo and not shelf and not spur and tier in [4,7,10,13]:
			if center.y>7. and not previous_bed.is_empty():
				# Fit both ends of a scan to successive beds on this face.
				# The same radial joint can move several metres between them.
				var bounds: AABB = _district.geology.meshes.jl_cliff.get_aabb()
				for strip in 2:
					var slot := posmod(int(p.x)*3+int(p.z)+tier*5+strip*23,count)
					var out := radial[slot].normalized()
					var tip := row[slot]
					var toe := previous_bed[slot]
					if _clearance(tip)!=INF or _clearance(tip+out*9.)!=INF: continue
					if _clearance(toe)!=INF or _clearance(toe+out*9.)!=INF: continue
					var blade := tip-toe
					if blade.y<6. or blade.normalized().y<.74: continue
					var width := minf(blade.length()*.57,clampf(extent*r*.46,4.2,9.1))
					var strike := blade.normalized()
					var side := out.cross(strike).normalized()
					var face := Basis(strike,side,strike.cross(side))
					# Expose an irregular sliver, not the long flat back of
					# the scan. Bed A and B can straddle a recessed fold.
					var slab := face.scaled_local(Vector3(blade.length()*.78,width,width*.59)/bounds.size)
					var offset := tip.lerp(toe,.5)-out*(width*.342+.31)-slab*bounds.get_center()
					_layer("jl_cliff",Transform3D(slab,offset))
			previous_bed = row
		if i>0:
			for j in count:
				var k := (j+1)%count
				var a := last[j]
				var b := last[k]
				var c := row[k]
				var d := row[j]
				if not _photo or tier==HEIGHTS.size()-1:
					var recess := joints[j] if _photo else float(j%4==1)
					var tone := color.darkened(.03+.08*recess+.125*(1.-t))
					_geo.paint(tone,.86,0.,0.,ROCK)
				if not _photo:
					var normal := (c-a).cross(d-b).normalized()
					var idx := _geo._pos.size()
					for v: Vector3 in [a,b,c,d]:
						var slope := Vector3(v.x-center.x,0.,v.z-center.z).normalized()
						var axis := normal.lerp(slope,.26).normalized()
						_geo._v(v,axis,Vector2(maxf(0.,p.y-v.y),t),Vector2.ONE)
					_geo._idx.append_array(PackedInt32Array([idx,idx+2,idx+1,idx,idx+3,idx+2]))
				_solid(a,b,c,d)
				if _photo and not spur and tier in [7,10,13,16] and (j*7+tier*3+int(p.x))%31==4 and d.y>9. and _clearance(d)==INF:
					var out := radial[j].normalized()
					var crag := Basis(Y.cross(out),Y,out)*Basis(Z,.23*sin(warp+j))
					var width := clampf(r*(.157+.068*cos(warp+tier)),2.2,5.8)
					# Use the actual scan bounds. Its source pivot sits near
					# the foot and the raw asset spans several metres.
					var bounds: AABB = _district.geology.meshes.jl_face.get_aabb()
					var block := crag.scaled_local(Vector3(width*1.06,width*(1.26+.35*sin(j)),width*.86)/bounds.size)
					var pivot := d-block*bounds.get_center()-out*(width*.19)-Y*width*.16
					if _clearance(pivot+out*width)==INF:
						_layer("jl_face",Transform3D(block,pivot))
				if tier==HEIGHTS.size()-1:
					var inner1 := p+(radial[j].normalized()*5.85 if pavilion else Vector3.ZERO)
					var inner2 := p+(radial[k].normalized()*5.85 if pavilion else Vector3.ZERO)
					_face(d,c,inner2,inner1)
					_collision.append_array(PackedVector3Array([d,inner2,c]))
					if pavilion:
						_face(inner1,inner2,p,p)
						_collision.append_array(PackedVector3Array([d,inner1,inner2,inner1,p,inner2]))
				if tier in [7,10,13,16,18] and d.y>1. and _clearance(d)==INF:
					var top := tier==18
					if top and shelf: continue
					var chance := .29 if top and not spur else (.028 if spur else .081)
					if rand.randf()<chance:
						_ledge(d,radial[j].normalized(),rand,not spur,top)
		last = row
	if _photo:
		_outcrop.loft(skin,1 if spur else (4 if shelf else 6),4.6 if spur else (2.3 if shelf else 1.32),false,_clearance)

func _layer(id: String,pose: Transform3D) -> void:
	var mesh: Mesh = _district.geology.meshes[id]
	if not _batches.has(mesh): _batches[mesh] = []
	_batches[mesh].append(pose)

func _ledge(p: Vector3,out: Vector3,rand: RandomNumberGenerator,large: bool,top: bool) -> void:
	var side := out.cross(Y)
	var s := rand.randf_range(.82,1.5) if large else rand.randf_range(.35,.74)
	var anchor := p-out*.45
	var angle := rand.randf()*TAU
	if _photo:
		var slab: Mesh = _district.geology.meshes[_district.geology.ROCK]
		var size := Vector3(3.94+.54*sin(angle),2.84+.71*cos(angle),3.15)*s
		var turn := Basis(Y,angle)*Basis(Z,.18*sin(angle))
		var frame := turn.scaled_local(size/slab.get_aabb().size)
		var centroid := anchor-out*.48*s-Y*size.y*.39-frame*slab.get_aabb().get_center()
		_layer(_district.geology.ROCK,Transform3D(frame,centroid))
	else:
		_place("rock",anchor-Y*2.81*s,s,angle)
	_place("shrub",anchor-Y*.19,s*1.81,rand.randf()*TAU)
	if rand.randf()<(.47 if top else .28):
		_place("pine",anchor-Y*.28,s*rand.randf_range(.6,1.36),rand.randf()*TAU)
	if not large or rand.randf()<.34: return
	for j in rand.randi_range(4,8):
		var a := anchor+side*rand.randf_range(-1.23,1.23)*s
		var length := rand.randf_range(3.,13.)*s
		var col := Color("294532").lerp(Color("6a802e"),rand.randf())
		var tip := a+out*rand.randf_range(1.2,2.11)-Y*length
		_runner(a,tip,side,out,rand,col,.57 if _photo else .76)

func _runner(a: Vector3,tip: Vector3,side: Vector3,out: Vector3,rand: RandomNumberGenerator,
		col: Color,width: float) -> void:
	_geo.paint(col,.85,0.,0.,IVY)
	for i in 5:
		var t := i*.2
		var b := a.lerp(tip,1./(5.-i))+side*rand.randf_range(-.36,.36)
		if i==0: b+=out*width*2.14
		var k := _geo._pos.size()
		for sign_x: float in [-1.,1.]:
			_geo._v(a+side*sign_x*(1.08-t)*width,out,Vector2(sign_x,t),Vector2.ONE)
			_geo._v(b+side*sign_x*(.88-t)*width,out,Vector2(sign_x,t+.2),Vector2.ONE)
		_geo._idx.append_array(PackedInt32Array([k,k+2,k+1,k+1,k+2,k+3]))
		a = b

func _deck(p: Vector3,w: float,d: float) -> void:
	var size := Vector3(w,1.36,d)
	_geo.paint(SLATE,.82,0.,0.,ROCK)
	_geo.box(p-Y*.71,size)
	_block(p-Y*.68,size)
	_geo.paint(Color("a39d90"),.76,.0,.0,COURT)
	_geo.box(p-Y*.13,Vector3(w+.21,.26,d+.21))
	# The outer terraces cantilever over the cliff. Break up their thin
	# undersides with stepped masonry and cheek walls, clear of the walks.
	if w>=40.:
		for i in 3:
			var centre:=p-Y*(2.52+2.4*i)
			var layer:=Vector3(w-.91-i*3.14,2.42,d-.91-i*3.14)
			_geo.paint(Color("807d73"),.78,.0,.0,SwordForge.ASHLAR)
			_geo.bevel(centre,layer,Basis.IDENTITY,.18)
			_block(centre,layer)
			_geo.paint(Color("949083"),.83,.0,.0,SwordForge.ASHLAR)
			_geo.bevel(centre+Y*.71,layer*Vector3(1.,.16,1.)+Vector3(.77,0.,.77),Basis.IDENTITY,.061)
		for side:float in [-1.,1.]:
			for corner:float in [-1.,1.]:
				var keystone:=p+Vector3(side*(w*.5-2.1),-4.,corner*(d*.5-2.1))
				_geo.bevel(keystone,Vector3(3.57,7.,3.57),Basis.IDENTITY,.24)
				_block(keystone,Vector3(3.57,7.,3.57))
	_geo.paint(BEAM)
	for side: float in [-1.,1.]:
		_geo.box(p+Z*side*d*.5-Y*.65,Vector3(w+.5,.59,.4))
		_geo.box(p+X*side*w*.5-Y*.65,Vector3(.4,.59,d+.5))
		for j in 7:
			var a := p+Z*side*d*.5+X*((j/6.-.5)*(w-1.))
			_geo.rod(a-Y*.38,a-Z*side*6.-Y*9.,.28,.48)

func _approach() -> void:
	_deck(Vector3(631,32,455),19,15)
	_deck(Vector3(714,72,450),42,40)
	_walk(Vector3(546,.11,455),Vector3(622,32,455),5.,0.)
	_walk(Vector3(640,32,455),Vector3(693,72,455),5.,0.)
	_walk(Vector3(714,72,430),Vector3(714,84,282),5.6,11.6)
	_place("arch",Vector3(714,72,451),1.04)
	_place("pavilion",Vector3(727,72,450),1.21)
	_place("maple",Vector3(699,72,447),1.64)
	_place("pine",Vector3(730,72,435),1.7)
	for x in [707,721]:
		_place("s_urn",Vector3(x,72,436),1.43)
		_place("s_flag",Vector3(x,72,442),1.75)
		_banner(Vector3(x,72,431),13.,3.0)

func _walk(a: Vector3,b: Vector3,w: float,sag: float) -> void:
	# Tightly spaced planks above a continuous collider. The parallel
	# suspension ropes and their hangers follow different parabolas.
	var n := ceili(a.distance_to(b)/4.6)
	var x := (b-a).cross(Y).normalized()
	var last_tie := Vector3.INF
	for i in n:
		var t := i/float(n)
		var u := (i+1.)/n
		var p := a.lerp(b,t)-Y*4.*sag*t*(1.-t)
		var q := a.lerp(b,u)-Y*4.*sag*u*(1.-u)
		var r := x*w*.5
		var dir := (q-p).normalized()
		var frame := Basis(x,x.cross(dir),-dir)
		var span := p.distance_to(q)
		_solid(p-r,p+r,q+r,q-r)
		for j in 10:
			var seed_value := _rng.randf()
			var middle := p.lerp(q,(j+.5)/10.)
			if not _photo:
				_geo.paint(Color("916046").darkened(seed_value*.29),.77,0.,0.,WOOD)
				_geo.box(middle-Y*.129,Vector3(w+.14,.238,span*.099),frame)
				continue
			# Project along the slope normal, so every tread kisses the original
			# continuous collision surface, including the steep east walk.
			var tint := Color("a17a5d").darkened(seed_value*.33)
			tint.a = .022+.96*seed_value
			var cut := span*.1-.017-.012*seed_value
			# The unused metal channel carries the lateral bearer position.
			_geo.paint(tint,.76,(w*.5-.27)*.25,0.,DECKING)
			_geo.bevel(middle-frame.y*(.119+.006*seed_value),Vector3(w+.09+.14*seed_value,.238,cut),frame,.024)
		if _photo:
			# Three continuous bearers under the planks. The end pair carry
			# the two rows of iron dogs and sit on a transverse saddle.
			_geo.paint(BEAM,.74,0.,0.,WOOD)
			for strip: float in [-1.,0.,1.]:
				var foot := p+x*(w*.5-.27)*strip-frame.y*.35
				_geo.box(foot+(q-p)*.5,Vector3(.238,.248,span+.06),frame)
			if sag>0.:
				_geo.rod(p-r-x*.35-Y*.565,p+r+x*.35-Y*.565,.131,.131,9)
		if _photo and sag==0. and p.x<800. and i%4==1:
			var tie := _trestle(p,r,dir,span*1.57)
			if last_tie.is_finite() and tie.is_finite(): _stay(last_tie,tie,r)
			last_tie = tie
		for side: float in [-1.,1.]:
			var v := p+r*side
			var end := q+r*side
			_solid(v,end,end+Y*1.16,v+Y*1.16)
			_geo.paint(BEAM,.79,0.,0.,WOOD)
			_geo.rod(v-Y*.34,end-Y*.34,.21)
			_geo.rod(v-Y*.47,v+Y*1.36,.118)
			if sag>0:
				var high := v+Y*(1.34+5.8*pow(2.*t-1.,2))
				var next := end+Y*(1.34+5.8*pow(2.*u-1.,2))
				_geo.paint(ROPE,.84,0.,0.,HEMP)
				_geo.rod(v-Y*.54,high,.046)
				_geo.rod(high,next,.117)
				_geo.rod(v+Y*.53,end+Y*.53,.042)
				if _photo and i>0:
					_hitch(v,high,(next-high).normalized(),side*x)
				if i%6==0:
					_place("s_lamp",v,1.,PI*.5*side)
				if i==0 or i==n-1:
					var base := v if i==0 else end
					_geo.paint(RED,.68,0.,0.,PILE)
					_geo.rod(base-Y*1.4,base+Y*7.4,.33,.26)
					if _photo:
						for h: float in [.16,1.23,6.86,7.11]:
							_geo.paint(IRON,.47,.6,0.,FORGED)
							_geo.rod(base+Y*(h-.12),base+Y*h,.351-h*.009,.35-h*.009,14)
							_geo.paint(GOLD,.36,.67)
							_geo.ring(base+Y*h,Y,.35-h*.009,.017,16,4)
					_geo.paint(GOLD,.3,.75)
					_geo.rod(base+Y*7.25,base+Y*8.18,.37,.02)
			else:
				if p.x>800:
					_geo.rod(v-Y*.4,v+X*18.-Y*12.,.29,.46)
					_geo.rod(v-Y*.75,v+X*18.-Y*.75,.27)
				elif not _photo:
					_geo.rod(v-Y*.4,Vector3(v.x,-15.,v.z),.206,.34)
				if p.x>800. or not _photo:
					_geo.rod(v-Y*6.,end-Y*.4,.159)
			_geo.paint(ROPE,.84,0.,0.,HEMP)
			_geo.rod(v+Y*1.19,end+Y*1.19,.073)
			_geo.paint(RED)
			_geo.rod(v+Y*.92,v+Y*1.26,.14)
			_geo.paint(GOLD,.33,.64)
			_geo.rod(v+Y*1.26,v+Y*1.43,.145,.058)

func _hitch(foot: Vector3,head: Vector3,axis: Vector3,out: Vector3) -> void:
	# Main rope carried in a dark saddle. The paired drops are tied over
	# the post at the handrail and around the outer tip of the cross bearer.
	_geo.paint(IRON,.57,.46,0.,FORGED)
	_geo.rod(head-axis*.24,head+axis*.24,.143,.143,10)
	_geo.paint(Color("88633b"),.86,0.,0.,HEMP)
	for j in 4:
		_geo.ring(head+axis*(j-1.5)*.097,axis,.161,.044,10,4)
		_geo.ring(foot+Y*(.753+j*.051),Y,.142,.025,10,4)
	_geo.rod(head+out*.137,foot+out*.21-Y*.554,.049,.049,7)
	_geo.ring(foot+out*.209-Y*.565,out,.152,.038,10,5)
	_geo.rod(foot+out*.206-Y*.607,foot+out*.084-Y*.435,.049,.034,6)

# Pairs of splayed piers under each fourth span. The uphill approach has no
# fixed floor level. Sample the atlas rather than a transient distant LOD.
func _trestle(p: Vector3,r: Vector3,dir: Vector3,reach: float) -> Vector3:
	var site: Dictionary = _district.atlas.sites[Geology.Atlas.CITIES[2]]
	var datum: float = _district.atlas.site_y(site)
	var top := p-Y*.73
	var low := top.y
	var feet := PackedVector3Array()
	for side: float in [-1.,1.]:
		var foot := top+r*side*1.58
		foot.y = _district.atlas.sample(site.pos+Vector2(foot.x,foot.z)).x-datum
		feet.append(foot)
		low = minf(low,foot.y)
	if top.y-low<2.7: return Vector3.INF
	_geo.paint(BEAM,.82,0.,0.,PILE)
	_geo.rod(top-r*1.23,top+r*1.23,.31)
	var tiers := maxi(1,ceili((top.y-low)/12.4))
	var rand := RandomNumberGenerator.new()
	rand.seed = hash(p)
	for i in 2:
		var post := top+r*(i*2.-1.)
		var foot := feet[i]
		var other := top-(post-top)
		_geo.paint(SLATE,.86,0.,0.,ROCK)
		_geo.rod(foot-Y*2.4,foot+Y*1.37,1.32,.85,8)
		_geo.rod(foot+Y*1.12,foot+Y*1.43,.98,.84,8)
		_geo.paint(BEAM,.82,0.,0.,PILE)
		_geo.rod(foot+Y,post,.61,.39,11)
		_geo.rod(post-Y*minf(6.2,(top.y-foot.y)*.63),post+dir*reach+Y*.25,.219)
		if top.y-foot.y>8.:
			_geo.rod(post-Y*7.,post-dir*reach+Y*.25,.21)
		for j in tiers:
			var s := float(j)/tiers
			var t := float(j+1)/tiers
			var brace := post.lerp(foot+Y,s)
			if i==j%2: _geo.rod(brace,other.lerp(feet[1-i]+Y,t),.214)
			if i==0 and j>0:
				_geo.rod(brace+r*.32,other.lerp(feet[1]+Y,s)-r*.32,.257)
			var axis := (post-foot).normalized()
			_lashing(brace-axis*.41,axis,.403+.225*s)
			if j>0 and rand.randf()<.72:
				var outward := r.normalized()*(i*2.-1.)
				for vine in rand.randi_range(5,10):
					var a := brace+outward*.49+X*rand.randfn(0.,.31)
					var b := a+outward*.52-Y*rand.randf_range(2.2,7.9)
					var hue := Color("46552e").lerp(Color("87914a"),rand.randf())
					_runner(a,b,X,outward,rand,hue,rand.randf_range(.23,.56))
			_geo.paint(BEAM,.82,0.,0.,PILE)
	return top.lerp((feet[0]+feet[1])*.5+Y,.68)

func _lashing(p: Vector3,axis: Vector3,radius: float) -> void:
	_geo.paint(IRON,.73,.17)
	_geo.rod(p-axis*.24,p+axis*.24,radius+.031)
	_geo.paint(ROPE,.87)
	for i in 4: _geo.ring(p+axis*(i-1.5)*.112,axis,radius+.044,.055,12,4)

func _stay(a: Vector3,b: Vector3,r: Vector3) -> void:
	var rand := RandomNumberGenerator.new()
	rand.seed = hash(a)
	for side: float in [-1.,1.]:
		var sag := rand.randf_range(1.41,2.86)
		var start := a+r*side*1.39
		var end := b+r*side*1.39
		var p := start
		for j in 12:
			var t := (j+1)/12.
			var q := start.lerp(end,t)-Y*4.*t*(1.-t)*sag
			_geo.paint(Color("876541"),.89)
			_geo.rod(p,q,.088,.084,7,false)
			if rand.randf()<.29:
				var out := r.normalized()*side
				var tint := Color("475632").lerp(Color("78893b"),rand.randf())
				for shoot in rand.randi_range(2,5):
					var u := p.lerp(q,rand.randf())
					_runner(u,u-Y*rand.randf_range(1.18,5.26),X,out,rand,tint,rand.randf_range(.14,.35))
			p = q

func _sanctuary() -> void:
	_deck(Vector3(714,84,241),73,82)
	_deck(Vector3(825,110,244),47,76)
	_walk(Vector3(750.5,84,264),Vector3(801.5,110,264),4.45,3.1)
	_walk(Vector3(807,110,206),Vector3(807,130,174),4.2,0.)
	_deck(Vector3(816,130,161),45,26)
	_place("hall",Vector3(819,130,159),1.31)
	_place("hall",Vector3(831,110,228),1.54,-PI*.5)
	_place("pavilion",Vector3(833,110,270),1.5)
	_place("pagoda",Vector3(826,110,249),1.19)
	for x in [797,832]:
		_banner(Vector3(x,130,150),24.,5.)
	for side: float in [-1.,1.]:
		var x := 714.+side*27.
		# The outermost tiled eave projects 9.65 m. Keep the whole tower
		# and its matching collider on the deck, behind the halo (z=222).
		_place("pagoda",Vector3(x,84,210.5),1.31)
		_place("hall",Vector3(x,84,245),1.08,-side*PI*.5)
		_place("pine",Vector3(x,84,263),1.6)
		_place("maple",Vector3(x+side*4.,84,276),1.42)
		_place("s_urn",Vector3(714+side*5.2,84,274),1.6)
		_banner(Vector3(714+side*15.,84,272),23.,4.2)
		_banner(Vector3(714+side*14.,84,214),30.,5.6)
		for i in 6:
			_place("s_lamp",Vector3(714+side*7.,84,235+7*i),1.13)
			_place("s_rail",Vector3(714+side*10.,84,235+8*i),1.,PI*.5)
	_place("arch",Vector3(714,84,278),.93)
	_place("pavilion",Vector3(714,84,204),1.18)

func _banner(p: Vector3,h: float,w: float) -> void:
	_block(p+Y*h*.5,Vector3(.34,h,.34))
	_geo.paint(RED)
	_geo.rod(p,p+Y*h,.21,.139)
	_geo.paint(GOLD,.3,.54)
	_geo.rod(p+Y*h,p+Y*(h+1.52),.36,.025)
	_geo.rod(p+Y*(h-.42),p+Y*(h-.42)+Z*.69,.137)
	p += Z*.69
	# A stepped lotus finial, projecting bronze caps and paired lacing.
	var top:=p+Y*(h-.42)
	_geo.paint(Color("8d6440"),.51,.53,.0,FORGED)
	_geo.turned(top,[Vector2(.22,-.33),Vector2(.38,.0),Vector2(.43,.27),
		Vector2(.21,.39),Vector2(.33,.53),Vector2(.18,.67),Vector2(.015,.95)],14)
	_geo.rod(top-X*w*.61,top+X*w*.61,.137,.137,12)
	for side:float in [-1.,1.]:
		_geo.paint(Color("c09354"),.44,.64,.0,FORGED)
		var cap:=top+X*side*w*.588
		_geo.rod(cap,cap+X*side*.31,.208,.029,10)
		for t:float in [.19,.46,.57]:
			var pin:=top+X*side*w*t
			_geo.ring(pin,X,.158,.072,12,6)
			if t<.5:_geo.ring(pin+X*.175,X,.158,.034,10,5)
	_geo.paint(Color("c82518"),.77,.0,.0,SILK)
	# A single quad across the entire flag cannot resolve a moving fold.
	# Share the hem vertices so both edges of each fold remain stitched.
	const COLS := 12
	const ROWS := 32
	for j in ROWS+1:
		var v := float(j)/ROWS
		var row := p+Y*(h-.43-h*.738*v)
		for i in COLS+1:
			var u := float(i)/COLS
			var k := _geo._pos.size()
			_geo._v(row+X*(u-.5)*w,Z,Vector2(u,v),Vector2.ONE)
			if i and j:
				var a := k-COLS-2
				_geo._idx.append_array(PackedInt32Array([a,a+1,k-1,k-1,a+1,k]))

func _shackle(rock: Vector3,side: float,sag: float) -> void:
	# A masonry anchor, keyed through the spire rather than a free chain.
	var outward:=Vector3(HEART.x-rock.x,0.,HEART.z-rock.z).normalized()
	var b:=Basis(Y.cross(outward),Y,outward)
	# The datum is at the spire centre, beneath the hilltop pavilion.
	# Bring the retaining pier out to the shoulder and bury its tail.
	rock+=outward*12.3+Y*1.8
	var post:=rock-outward*1.84
	_block(post-Y*4.,Vector3(4.6,14.,4.6),b)
	_geo.paint(Color("625e53"),.78,.0,.0,SwordForge.ASHLAR)
	_geo.bevel(post-Y*4.,Vector3(4.6,14.,4.6),b,.27)
	_geo.bevel(post-outward*3.4-Y*9.54,Vector3(5.7,3.81,11.12),b,.31)
	_block(post-outward*3.4-Y*9.54,Vector3(5.7,3.81,11.12),b)
	for h:float in [-2.5,2.39]:
		_geo.bevel(post+Y*h,Vector3(5.32,.84,5.32),b,.138)
	SwordForge.new(_geo,_photo).pier(post,b)
	_geo.paint(IRON,.52,.53,.0,FORGED)
	_geo.bevel(post+outward*2.36,Vector3(3.33,3.51,.51),b,.28)
	_geo.paint(Color("b08952"),.41,.62,.0,FORGED)
	_geo.ring(post+outward*2.6,outward,1.34,.159,24,7)
	_geo.rod(post+outward*2.47,post+outward*2.86,.93,.73,12)
	var seat := HEART+Y*54.+X*side*5.44
	var pin := seat+X*side*3.71-Y*.73+Z*1.23
	var across := (pin-rock).cross(Y).normalized()
	for s: float in [-1.,1.]:
		var lug := pin+across*s*1.13
		_geo.paint(Color("604430"),.47,.71,0.,FORGED)
		_geo.rod(seat+across*s*.89,lug,1.13,.67,10)
		_geo.rod(lug-across*.32,lug+across*.32,.89,.89,12)
		_geo.paint(GOLD,.36,.68,.04,FORGED)
		_geo.ring(lug+across*s*.316,across,.67,.104,16,5)
		_geo.rod(lug+across*s*.36,lug+across*s*.61,.552,.481,8)
	_geo.paint(IRON,.38,.74,0.,FORGED)
	_geo.rod(pin-across*1.65,pin+across*1.65,.327,.327,14)
	_chain(rock,pin,sag)

func _chain(a: Vector3,b: Vector3,sag: float) -> void:
	# Equal arc lengths preserve the link pitch at both steep ends.
	# The final oval is perpendicular to the shackle pin, even on odd runs.
	var path := PackedVector3Array([a])
	var length := PackedFloat32Array([0.])
	for step in range(1,97):
		var u := step/96.
		path.append(a.lerp(b,u)-Y*4.*sag*u*(1.-u))
		length.append(length[-1]+path[-2].distance_to(path[-1]))
	var n := roundi(length[-1]/2.52)
	var pitch := length[-1]/n
	var step_index := 1
	_geo.paint(Color("51453b"),.47,.72,0.,FORGED)
	for i in n:
		var distance := pitch*(i+.5)
		while step_index<96 and length[step_index]<distance: step_index += 1
		var blend := inverse_lerp(length[step_index-1],length[step_index],distance)
		var t := (step_index-1.+blend)/96.
		var p := path[step_index-1].lerp(path[step_index],blend)
		var dir := (b-a-Y*4.*sag*(1.-2.*t)).normalized()
		var up := dir.cross(Y).normalized()
		if (n-1-i)%2: up = dir.cross(up)
		var k := _geo._pos.size()
		var gauge := .271
		var stretch := (pitch*.5+.55)/.82
		_geo.ring(p,up,.82,gauge,16 if _photo else 10,6)
		for j in range(k,_geo._pos.size()):
			var normal := _geo._nor[j]
			var spine := _geo._pos[j]-normal*gauge
			_geo._nor[j] = (normal+dir*normal.dot(dir)*(1./stretch-1.)).normalized()
			_geo._pos[j] = spine+dir*(spine-p).dot(dir)*(stretch-1.)+_geo._nor[j]*gauge

func _sword(base: Vector3) -> void:
	var sword:=SwordForge.new(_geo,_photo)
	sword.build(base)
	sword.lock_band(base+Y*54.)
	_block(base+Y*2.2,Vector3(17,4.4,17))
	_block(base+Y*64.,Vector3(10,128,4))
	# Close the former gap between the square core and the projecting
	# octagonal stone courses. Leave the eight walking approaches open.
	for i in 8:
		var b:=Basis(Y,TAU*i/8.)
		var prev:=base
		var edge:=Vector3.ZERO
		for point:Vector2 in [Vector2(SwordForge.SEAL_RADIUS,0.),Vector2(10.,.29),
				Vector2(9.39,.91),Vector2(9.32,3.25),Vector2(9.46,3.71),
				Vector2(8.5,4.4),Vector2(8.45,4.4)]:
			var p:=base+b.z*point.x+Y*point.y
			var span:=b.x*point.x*SwordForge.SEAL_CORNER
			if edge!=Vector3.ZERO:_solid(prev-edge,prev+edge,p+span,p-span)
			prev=p
			edge=span
