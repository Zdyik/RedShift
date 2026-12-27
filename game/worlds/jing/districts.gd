extends Node3D
## Lays out only the handful of sites near the camera. Within them, shared
## prototypes are batched by kind and level of detail in 64 m squares.
const Atlas = preload("atlas.gd")
const Ground = preload("terrain.gd")
const Geology = preload("geology.gd")
const TaskLighting = preload("res://scripts/task_lighting.gd")
const Bridge = preload("bridge.gd")
const SIZE := 64
const LAMP_LEVELS := [0.,.78,1.,.09]
const FOREST := 830.0
const SIGHT := 1510.0
const FLORA := ["pine", "maple", "blossom", "willow", "bamboo", "rock", "grass", "reeds", "shrub"]
const BIG_PROPS := ["s_road", "s_alley", "s_path", "s_pond", "s_plaza", "s_field", "s_flag",
	"s_terrace", "s_canal", "s_bridge", "s_palisade", "s_drum", "s_junk"]
const BOXES := {
	"house": Vector3(9, 6.4, 7), "shop": Vector3(11, 10, 8), "hall": Vector3(22, 14, 14),
	"pagoda": Vector3(10, 39, 10), "tower": Vector3(10, 16, 10), "wall": Vector3(12, 8.65, 5),
	"pine": Vector3(.52, 4, .52), "willow": Vector3(.55, 3, .55), "blossom": Vector3(.44, 3, .44),
	"maple": Vector3(.42, 3, .42), "rock": Vector3(1.57, 1.92, 1.6),
	"jl_tree": Vector3(.26,2.27,.26)
}
var architecture := preload("architecture.gd").new()
var ferry := preload("sampan.gd").new()
var garden := preload("flora.gd").new()
var wilds := preload("wilds.gd").new()
var rice := preload("rice.gd").new()
var geology: Geology
const FloorCover = preload("forest_floor.gd")
var woodland: FloorCover
const Ridge = preload("ridgeline.gd")
const Shade = preload("stand_shade.gd")
var ridgeline: Ridge
var stand_shade: Shade
var settlements := preload("settlements.gd").new()
var atlas: Atlas
var ground: Ground
var offset := Vector2.ZERO
var layouts := {}
var bridges := {}
var pages := {}
var active := {}
var pending: Array[Vector2i] = []
var wanted := {}
var resolutions := {}
var rng := RandomNumberGenerator.new()
var shapes := {}
var lamps_on := false
var lamplight := 0.
var board := BoxMesh.new()
const Inscriptions = preload("inscription.gd")
var inscriptions := Inscriptions.new()

func _ready() -> void:
	if atlas.photo:
		geology = Geology.new()
		woodland = FloorCover.new()
		woodland.setup(ground)
		stand_shade = Shade.new()
		ground.surface.set_shader_parameter("distant_shade",stand_shade.texture)
		_project(0)
		ridgeline = Ridge.new()
		add_child(ridgeline)
		ridgeline.setup(atlas,ground,garden)
	board.size = Vector3(3.57,1.17,.068)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("192a2b")
	board.material = paint

func _inscription(parent: Node3D, t: Transform3D, style: int) -> void:
	var tablet := MeshInstance3D.new()
	tablet.mesh = board
	tablet.transform = t.translated_local(Vector3(0,6.88,5.762))
	inscriptions.fit(tablet,Transform3D(Basis.IDENTITY,Vector3(0,0,.039)),
			Vector2(3.56,1.16),Inscriptions.LARGE,style,360.)
	parent.add_child(tablet)

func rebase(new_offset: Vector2) -> void:
	if ridgeline: ridgeline.rebase(new_offset)
	offset = new_offset
	for k: Vector2i in active: active[k].position = _local(Vector2(k * SIZE))
	for k: Vector2i in bridges: bridges[k].position = _bridge_position(k)

func _local(p: Vector2) -> Vector3:
	return Vector3(p.x - offset.x, 0, p.y - offset.y)

func _bridge_position(k: Vector2i) -> Vector3:
	return _local(atlas.sites[k].pos) + Vector3(0, 4, Atlas.RIVER_Z)

func _layout(k: Vector2i) -> void:
	var site: Dictionary = atlas.sites[k]
	var pos: Vector2 = site.pos
	var anchor := Vector3(pos.x, atlas.site_y(site), pos.y)
	var bins := {}
	var trades := {}
	var put := func(kind: String, style: int, v: Vector3, yaw: float, scale: Vector3):
		var centre := v + anchor
		var key := Vector2i((Vector2(centre.x, centre.z) / SIZE).floor())
		var bucket := Vector3(key.x * SIZE, 0, key.y * SIZE)
		if not bins.has(key): bins[key] = []
		var pose := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(scale), centre - bucket)
		var item := [kind, style, pose]
		if kind=="shop":
			var old_slot := hash(Vector2i(roundi(pose.origin.x*11.),roundi(pose.origin.z*11.)))
			item.append(Inscriptions.choose(trades,v,old_slot))
		bins[key].append(item)
	if site.city >= 0:
		settlements.city(site.style, put)
		if site.city < 2:
			var bridge := Bridge.new()
			add_child(bridge)
			bridge.build(site.style,atlas.photo)
			if atlas.photo: bridge.mat.set_shader_parameter("lamplight",lamplight)
			bridge.position = _bridge_position(k)
			bridges[k] = bridge
			for berth: Vector3 in [Vector3(25,-23,1.07),Vector3(-36,19,-1.06),Vector3(63,-24,1.4),Vector3(78,-16,.98),Vector3(-73,-20,-1.77)]:
				if site.city == 1 and berth.x > 60.: berth.x = -93. if berth.x == 63 else -120.
				put.call("sampan",0,Vector3(berth.x,-4,Atlas.RIVER_Z+berth.y),berth.z,Vector3.ONE)
			for sign_x in [-1.0, 1.0]:
				put.call("pavilion",site.style,Vector3(sign_x*22,0,585),0,Vector3.ONE * 1.45)
				for z in [568,581,731]:
					put.call("willow",site.style,Vector3(sign_x*12,0,z),z,Vector3.ONE * 1.21)
					put.call("s_lamp",site.style,Vector3(sign_x*6.7,0,z),sign_x*PI*.5,Vector3.ONE)
	else:
		settlements.village(site.style, site.variant, put, hash(site.pos))
	layouts[k] = bins.keys()
	pages.merge(bins)

func plan(at: Vector2) -> void:
	if ridgeline: ridgeline.plan(at)
	var near := atlas.cell(at)
	for z in range(near.y - 2, near.y + 3):
		for x in range(near.x - 2, near.x + 3):
			var k := Vector2i(x,z)
			if not atlas.sites.has(k) or layouts.has(k): continue
			var site: Dictionary = atlas.sites[k]
			var reach := 2380.0 if site.city >= 0 else 1700.0
			if at.distance_to(site.pos) <= reach: _layout(k)
	for k: Vector2i in layouts.keys():
		if at.distance_to(atlas.sites[k].pos) > 2520.0:
			for page in layouts[k]: pages.erase(page)
			layouts.erase(k)
			if bridges.has(k):
				bridges[k].queue_free()
				bridges.erase(k)
	pending.clear()
	wanted.clear()
	resolutions.clear()
	var home := Vector2i((at / SIZE).floor())
	for j in range(home.y - 14, home.y + 15):
		for i in range(home.x - 14, home.x + 15):
			var cell := Vector2i(i, j)
			var p := Vector2(cell * SIZE) + Vector2.ONE * (SIZE * .5)
			var dist := p.distance_to(at)
			if dist <= FOREST: wanted[cell] = _lod(dist)
	for k: Vector2i in pages:
		var d := (Vector2(k * SIZE) + Vector2.ONE * (SIZE * .5)).distance_to(at)
		if d <= SIGHT: wanted[k] = _lod(d)
	for k: Vector2i in active.keys():
		if woodland and wanted.get(k,-1)!=0: woodland.retire(k)
		if stand_shade and wanted.get(k,3)>=3: stand_shade.retire(k)
		if not wanted.has(k):
			active[k].queue_free()
			active.erase(k)
	for k: Vector2i in wanted:
		resolutions[k] = ground.planned_resolution(Vector2(k * SIZE))
		if not active.has(k) or active[k].get_meta("lod") != wanted[k] or active[k].get_meta("resolution") != resolutions[k]:
			pending.append(k)
	if woodland and pending.is_empty(): woodland.publish()
	if stand_shade and pending.is_empty(): stand_shade.publish()
	pending.sort_custom(func(a: Vector2i, b: Vector2i):
		return a.distance_squared_to(home) > b.distance_squared_to(home))

func _lod(d: float) -> int:
	if d < 110: return 0
	if d < 317: return 1
	if d < FOREST: return 2
	return 3

func _project(index: int) -> void:
	var v := preload("daylight.gd").sun_vector(index)
	ground.surface.set_shader_parameter("solar",Vector2(v.x,v.z)/maxf(.32,v.y))

func set_period(index: int) -> void:
	if atlas.photo:
		_project(index)
		lamplight = LAMP_LEVELS[index]
		ferry.material.set_shader_parameter("lamplight",lamplight)
		for bridge in bridges.values(): bridge.mat.set_shader_parameter("lamplight",lamplight)
	lamps_on = index in [1,2]
	architecture.set_period(index)
	settlements.set_period(index)
	for node in active.values():
		if node.has_meta("lamps"): node.get_meta("lamps").visible = lamps_on

func _lamps(node: Node3D) -> Node3D:
	if not node.has_meta("lamps"):
		var lamps := Node3D.new()
		lamps.visible = lamps_on
		node.add_child(lamps)
		node.set_meta("lamps",lamps)
	return node.get_meta("lamps")

func shop_light(node: Node3D, kind: String, t: Transform3D, trade := -1) -> void:
	if kind=="s_stall":
		if not atlas.photo: return
		TaskLighting.mount(_lamps(node),null,t*Vector3(1.27,1.83,.92),t*Vector3(-.23,1.,.18),
				Color("ffb368"),2.95,4.1,62.,.082,Color.BLACK,1.68)
	else:
		var style: int = atlas.sites[atlas.cell(Vector2(node.position.x+t.origin.x,node.position.z+t.origin.z)+offset)].style
		# Quay shops are a separate fixed row outside the generated layout.
		if trade<0: trade = posmod(roundi(t.origin.x/16.),8)
		inscriptions.fit(node,t.translated_local(Vector3(0,3.39,4.474)),
				Vector2(2.045,.699),style,trade,66.)
		if not atlas.photo: return
		TaskLighting.mount(_lamps(node),null,t*Vector3(-1.4,3.28,4.83),t*Vector3(.62,.5,5.34),
				Color("ffbd74"),5.15,6.3,68.,.125,Color.BLACK,2.4)

func add_lamp(node: Node3D, t: Transform3D) -> void:
	var lamps := _lamps(node)
	var light := OmniLight3D.new()
	light.light_color = Color("ff9044")
	light.light_energy = 3.9
	light.omni_range = 9.4
	light.omni_attenuation = 1.14
	light.distance_fade_enabled = true
	light.distance_fade_begin = 49.
	light.distance_fade_length = 18.
	light.position = t*Vector3(0,2.81,.94)
	if atlas.photo:
		var seed_value := sin(t.origin.x*11.63+t.origin.z*3.04)
		light.light_energy = 2.77+seed_value*.52
		light.omni_range = 9.8+seed_value
		light.light_color = Color("ff9851").lerp(Color("ffcb82"),.41+.28*seed_value)
		light.light_specular = .6
		light.light_volumetric_fog_energy = .28
		TaskLighting.mount(lamps,null,t*Vector3(0,2.55,1.12),t*Vector3(.12,.12,2.27),
				light.light_color,3.15,5.81,66.,.145,Color.BLACK,2.44)
	lamps.add_child(light)

func advance() -> void:
	var key: Vector2i = pending.pop_back()
	var lod: int = wanted[key]
	var start := Vector2(key * SIZE)
	var node := Node3D.new()
	node.position = _local(start)
	node.set_meta("lod", lod)
	node.set_meta("resolution", resolutions[key])
	var batches := {}
	var body := StaticBody3D.new() if lod == 0 else null
	if pages.has(key):
		for part in pages[key]:
			var kind: String = part[0]
			if lod == 0 and kind == "s_lamp": add_lamp(node,part[2])
			if lod == 0 and kind in ["shop","s_stall"]:
				shop_light(node,kind,part[2],part[3] if part.size()>3 else -1)
			if kind == "gate" and lod < 2:
				var gate_pos: Vector3 = part[2].origin + Vector3(start.x,0,start.y)
				var local := Vector2(gate_pos.x, gate_pos.z) - Vector2(Atlas.CITIES[part[1]]) * Atlas.GRID
				if local.length() > 450: _inscription(node,part[2],part[1])
			if lod >= 2 and kind.begins_with("s_") and kind not in BIG_PROPS: continue
			if lod >= 3 and kind in FLORA: continue
			if atlas.photo and lod<=1 and kind in ["maple","willow","blossom","pine"]:
				# These are the trees placed along the four paved avenues,
				# before scattering. Keep the border level and axis aligned.
				var c: Vector3 = part[2].origin
				var p := Vector2(c.x,c.z)+start
				var site: Dictionary = atlas.sites[atlas.cell(p)]
				var q: Vector2 = (p-site.pos).abs()
				var across := minf(q.x,q.y)
				if site.city>=0 and across>11.5 and across<15.4 and maxf(q.x,q.y)<454.:
					var size := clampf(part[2].basis.y.length(),.89,1.14)
					var frame := Basis.from_scale(Vector3(size,1.,size))
					_append(batches,null,"s_treepit",0,Transform3D(frame,c))
			_append(batches, body, kind, part[1], part[2])
	if lod < 3: _scatter(key, start, lod, batches, body)
	if stand_shade and lod<3: stand_shade.record(key,batches)
	if geology and lod == 0:
		geology.dress(key,start,node,atlas,ground,batches)
		woodland.record(key,start,node,atlas,ground,batches)
	if lod <= 1: wilds.populate(key,start,lod,node,atlas,ground,batches)
	if lod == 0: rice.populate(key,start,lod,node,atlas,ground)
	if body:
		if body.get_child_count() > 0: node.add_child(body)
		else: body.free()
	for id in batches:
		var data: Array = batches[id]
		var kind: String = data[0]
		var style: int = data[1]
		var transforms: Array = data[2]
		var mesh: Mesh
		var scan := kind=="rock" and atlas.photo
		if scan:
			mesh = geology.meshes[geology.ROCK]
		elif kind=="jl_tree":
			mesh = geology.meshes[kind] if lod==0 else garden.mesh("willow",0,2)
		elif kind in FLORA or kind=="sapling":
			mesh = garden.mesh(kind, style, mini(2, lod))
		elif kind == "sampan":
			mesh = ferry.mesh()
		elif kind.begins_with("s_"):
			mesh = settlements.mesh(kind, style, mini(2, lod))
		else:
			mesh = architecture.mesh(kind, style, 0 if kind == "pagoda" and lod == 1 else mini(2, lod))
		if not mesh: continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var terrace := atlas.photo and lod==0 and kind=="s_terrace"
		var rooted := atlas.photo and lod==0 and kind in ["pine","maple","blossom","willow"]
		mm.use_custom_data = terrace or scan or rooted
		mm.mesh = mesh
		mm.instance_count = transforms.size()
		for i in transforms.size():
			var pose: Transform3D = transforms[i]
			if scan:
				pose = pose.scaled_local(Vector3(1.42,2.24,1.03)).translated_local(Vector3(.11,-.027,0.))
				var p := start+Vector2(pose.origin.x,pose.origin.z)
				var normal: Vector3 = geology._grade(p,ground)
				var grade := normal/maxf(.21,normal.y)
				mm.set_instance_custom_data(i,Color(grade.x,grade.z,pose.origin.y-ground.height(p),1.))
			elif rooted:
				var p := start+Vector2(pose.origin.x,pose.origin.z)
				var normal: Vector3 = geology._grade(p,ground)
				var tilt := -normal/maxf(.54,normal.y)
				mm.set_instance_custom_data(i,Color(tilt.x,tilt.z,0.,1.))
			elif terrace:
				# Keep the true margin and the topmost landing identifiable
				# after converting these nine steps to their reference meshes.
				var half := Vector2(pose.basis.x.length(),pose.basis.z.length())*.5
				mm.set_instance_custom_data(i,Color(half.x,half.y,1. if half.x>28.1 else 0.,0.))
				pose = pose.scaled_local(Vector3.ONE/preload("worn_steps.gd").reference_size(style))
			elif kind=="jl_tree" and lod>0:
				# Match the 4.5 m tree with the green canopy in distant tiles.
				pose = pose.scaled_local(Vector3(.52,.56,.52))
			mm.set_instance_transform(i, pose)
		var draw := MultiMeshInstance3D.new()
		draw.multimesh = mm
		if scan:
			draw.lod_bias = .34 if lod<2 else .047
			draw.material_override = geology.boulder_finish
		if kind=="jl_tree":
			draw.name = kind
			draw.lod_bias = .28
		if rooted: draw.lod_bias = .81
		if lod >= 2 or kind in ["grass","reeds"]: draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(draw)
	if active.has(key): active[key].queue_free()
	add_child(node)
	active[key] = node
	if woodland and (pending.is_empty() or wanted[pending.back()]!=0):
		woodland.publish()
	if stand_shade and pending.is_empty(): stand_shade.publish()

func _append(batches: Dictionary, body: StaticBody3D, kind: String, style: int, t: Transform3D) -> void:
	var id := kind + str(style)
	if not batches.has(id): batches[id] = [kind,style,[]]
	batches[id][2].append(t)
	if not body: return
	match kind:
		"s_terrace":
			# The nine visible treads share a single gently sloping hull.
			# A horse can then climb all four faces without striking each riser.
			if is_equal_approx(t.basis.x.length(),64.):
				var cs := CollisionShape3D.new()
				var hull := ConvexPolygonShape3D.new()
				var points := PackedVector3Array()
				for x in [-1.,1.]:
					for z in [-1.,1.]:
						points.append(Vector3(x*32.42,-.08,z*22.42))
						points.append(Vector3(x*27.75,2.07,z*17.75))
				hull.points = points
				hull.margin = .005
				cs.shape = hull
				cs.transform = t.orthonormalized()
				body.add_child(cs)
		"sampan":
			_box(body,t,Vector3(2.3,1.27,7.8),Vector3(0,-1,0))
			_box(body,t,Vector3(2.15,1.84,3.3),Vector3(0,.25,-.29))
		"house", "shop", "hall", "pagoda":
			_box(body,t,BOXES[kind],Vector3.ZERO)
			var size: Vector3 = BOXES[kind]
			var steps := 6 if kind == "hall" else (5 if kind == "pagoda" else 2)
			for i in range(1,steps):
				_box(body,t,Vector3(minf(size.x*.46,6.8),.2*(steps-i),.36),Vector3(0,0,size.z*.5+.12+i*.35))
			if kind == "shop":
				for side in [-1,1]: _box(body,t,Vector3(.26,7,.26),Vector3(side*5.36,0,5.09))
			if kind == "hall":
				for side in [-1,1]:
					for i in 8: _box(body,t,Vector3(.52,6,.52),Vector3((i-3.5)*22./7.,0,side*8.66))
		"gate":
			architecture.fit_gate(body,t,style)
			for i in [-1,1]: _box(body,t,Vector3(7,10,10),Vector3(8.5 * i,0,0))
			_box(body,t,Vector3(10,4,10),Vector3(0,6,0))
			_box(body,t,Vector3(23,9,10),Vector3(0,10,0))
		"arch":
			_box(body,t,Vector3(15,3.9,3),Vector3(0,6.8,0))
			for i in [-1,1]:
				_box(body,t,Vector3(.96,6,1.08),Vector3(i * 6.35,0,0))
				_box(body,t,Vector3(.8,5,1),Vector3(i * 10.45,0,0))
		"pavilion":
			_box(body,t,Vector3(6.12,.08,6.12),Vector3.ZERO)
			_box(body,t,Vector3(7.7,2.8,7.7),Vector3(0,4,0))
			for i in [-1,1]:
				for j in [-1,1]: _box(body,t,Vector3(.43,4,.43),Vector3(i * 2.75,0,j * 2.75))
		_:
			if BOXES.has(kind): _box(body,t,BOXES[kind],Vector3.ZERO)
			elif kind.begins_with("s_"):
				var size := settlements.box(kind)
				if size != Vector3.ZERO: _box(body,t,size,Vector3.ZERO)

func _box(body: StaticBody3D, t: Transform3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	if not shapes.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		shapes[size] = shape
	cs.shape = shapes[size]
	cs.transform = t.translated_local(pos + Vector3.UP * size.y * .5)
	body.add_child(cs)

func _scatter(key: Vector2i, start: Vector2, lod: int, batches: Dictionary, body: StaticBody3D) -> void:
	var centre := start + Vector2.ONE * SIZE * .5
	var site: Dictionary = atlas.sites[atlas.cell(centre)]
	var delta: Vector2 = (centre - site.pos).abs()
	if site.city >= 0 and maxf(delta.x, delta.y) < 430: return
	# Young broadleaves under the avenue outside the southern gates.
	# Split by the same tile ownership rule as the other city props.
	if geology and site.city>=0 and delta.y<610. and delta.x<100.:
		for v: Vector4 in [Vector4(16.8,531.6,1.1,.4),Vector4(21.1,539.4,1.29,4.6),
				Vector4(25.7,522.2,1.16,1.7),Vector4(-19.5,530.3,1.09,2.5),
				Vector4(-27.1,541.4,1.23,.3),Vector4(-13.3,551.5,.92,5.7)]:
			var p: Vector2 = site.pos+Vector2(v.x,v.y)
			if not Rect2(start,Vector2.ONE*SIZE).has_point(p): continue
			var tree := Basis(Vector3.UP,v.w+site.city).scaled(Vector3.ONE*v.z)
			var stem := Vector3(p.x-start.x,ground.height(p)-.04,p.y-start.y)
			_append(batches,body,"jl_tree",0,Transform3D(tree,stem))
	rng.seed = hash(key) + 70137
	# Trees are sampled first so that thinning ground cover never changes the canopy.
	var style := rng.randi_range(0,2)
	var canopy := 49
	var count := canopy + (270 if lod == 0 else (48 if lod == 1 else 0))
	for i in count:
		var pt := Vector2(rng.randf(),rng.randf()) * SIZE
		var p := start + pt
		var mask := atlas.sample(p)
		if site.city == 1 and Rect2(44,535,168,120).has_point(p-site.pos): continue
		if site.city == 2 and Rect2(540,418,204,83).has_point(p-site.pos): continue
		if site.rice and atlas.field(site,p,mask.y) > .20: continue
		if site.sacred and (p-site.pos).distance_to(Atlas.TREE) < 31.: continue
		if mask.y < 4.45 or mask.z > .05 or mask.x < -1.6: continue
		var local: Vector2 = (p - site.pos).abs()
		var radius := maxf(local.x,local.y)
		if site.city >= 0:
			if radius < 562 and mask.y < 33: continue
			if i < canopy and radius < 534: continue
			if site.city < 2 and local.x < (32.0 if i < canopy else 7.0) and absf(p.y-site.pos.y-Atlas.RIVER_Z) < 92: continue
		elif mask.z < 0:
			if i < canopy and radius < 57: continue
			if radius < 49 and mask.y > 10: continue
		var patch := atlas.woods.get_noise_2d(p.x,p.y)
		var h := ground.height(p)
		if h < -.45: continue
		var kind := "grass"
		var k := rng.randf()
		var scale := rng.randf_range(.69,1.53)
		if i < canopy:
			if mask.y < 6.3 or k > .46 + patch * .89: continue
			var sel := rng.randf()
			if sel < .13 or h > 325:
				kind = "rock"
			elif h < 3.1:
				kind = "willow"
			elif h > 114 or patch > .34:
				kind = "pine"
			elif sel < .24:
				kind = "bamboo"
			elif sel < .39:
				kind = "maple" if site.style != 1 else "blossom"
			else:
				kind = "pine" if site.style != 1 else "willow"
		elif h < .65:
			kind = "reeds"
		elif k < .08:
			kind = "shrub"
		elif lod != 0 or h > 320 or (patch < -.17 and k < .77): continue
		if kind == "grass": scale *= .68
		var tilt := Basis(Vector3.UP, rng.randf() * TAU)
		# Consume the yaw first so a rejected cliff plant never reshuffles a stand.
		if geology and h>6. and kind!="rock":
			var rise := Vector2(ground.height(p+Vector2.RIGHT)-h,ground.height(p+Vector2.DOWN)-h)
			if rise.length_squared()>(2.89 if i<canopy else 1.04): continue
		var root := Vector3(pt.x, h - (.045 if i >= canopy else .29), pt.y)
		var variant := (i % 3) if kind == "grass" else style
		if geology and kind in ["pine","maple","blossom","willow"] and i%4==1:
			# Mix a second age into each stand without altering the RNG
			# sequence or moving any colliders when the LOD changes.
			variant = (style+1)%3
		# Subsample existing trunks. Preserve the scatter RNG for every
		# following tree so the canopy does not slide across tile changes.
		if geology and kind in ["pine","maple","willow","blossom"] and h<168. and i%13==3:
			kind = "jl_tree"
			variant = 0
			root.y = h-.075
			scale *= 1.23
		var pose := Transform3D(tilt.scaled(Vector3.ONE*scale),root)
		_append(batches,body,kind,variant,pose)
		if geology and kind in ["pine","maple","willow","blossom"]:
			# Keep the old collision transform. Only lift the rendered root
			# flare out of the soil and vary the width of the live crown.
			pose.origin.y = h-.086
			var spread := 1.+.16*sin(i*8.73+style)
			pose.basis = pose.basis.scaled_local(Vector3(spread,1.,1.94-spread))
			batches[kind+str(variant)][2][-1] = pose
			if kind=="pine" and h>2. and h<306. and radius>(643. if site.city>=0 else 98.):
				_seedlings(start,p,h,patch,i,style,site,batches,lod)

# Young conifers grow in broken fans around mature seed trees. No scatter
# RNG draws here: LOD changes cannot reseed the road, rocks or collisions.
func _seedlings(start: Vector2, trunk: Vector2, elevation: float, patch: float, index: int,
		style: int, site: Dictionary, batches: Dictionary, lod: int) -> void:
	var az := index*2.399963+style*1.531
	var shelter := .54+patch*.65+.24*atlas.woods.get_noise_2d(trunk.x*4.1,trunk.y*4.1)
	if .5+.5*sin(az*4.318)>shelter: return
	var age := .5+.5*cos(az*7.248)
	var size := 2+int(clampf(2.3*shelter+.9*age,0.,4.))
	for j in size:
		var phase := az+j*2.217
		var growth := clampf(.85+age*.41+.49*cos(phase*4.94)-j*.11,.32,1.77)
		if lod==2 and growth<.71: continue
		var turn := az+.61*j+.52*cos(phase*2.91)
		var range_m := 4.64+2.65*sin(phase*4.133)
		var p := trunk+Vector2.from_angle(turn)*range_m
		# Never sample a neighbouring terrain tile owned by another LOD.
		if not Rect2(start,Vector2.ONE*SIZE).has_point(p): continue
		var h := ground.height(p)
		if h<1.2 or absf(h-elevation)>range_m*1.06: continue
		var road := atlas.road_distance(p)
		if road<6.75 or (site.rice and atlas.field(site,p,road)>.10): continue
		var local: Vector2 = p-site.pos
		if site.sacred and local.distance_to(Atlas.TREE)<46.: continue
		if site.city in [0,1] and absf(local.x)<222. and absf(local.y)<793.: continue
		if site.city==2 and absf(local.x)<912. and absf(local.y)<520.: continue
		var width := pow(growth,.71)*(.93+.17*cos(phase*6.93))
		var frame := Basis(Vector3.UP,phase*3.21).scaled_local(Vector3(width,growth,width))
		var base := Vector3(p.x-start.x,h-.052,p.y-start.y)
		_append(batches,null,"sapling",style,Transform3D(frame,base))
