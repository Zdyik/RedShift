extends RefCounted
## Furnish nearby suites at their original scale. Room plans, numbers and
## collision walls stay in place when the detailed furniture streams out.
const Props = preload("res://scripts/cargo_models.gd")
const Suite = preload("res://scripts/relay_suite.gd")
const Atlas = preload("res://scripts/vesper/atlas.gd")
const PALETTE := [2,5,6,3,4,5]
const DARK := Color("182237")
const BRASS := Color("a8986d")
const WARM := Color("fff0cc")
const Y := Vector3.UP
static var _fittings := {}
static var _props := Props.new()
static var _prop_finish: Material
var rooms: Array[Transform3D] = []
var kinds: Array[int] = []
var active := {}
var floor_node: Node3D
var deck: int

func build(b, material: Material, district: int, tint: Color, seed_id: int, level: int) -> void:
	deck = PALETTE[district]
	floor_node = b.root
	if level == 1:
		# Two galleries meet the reception hall at right angles. A long
		# promenade continues past the lifts into two pairs of facing arcades.
		for s: float in [-1.,1.]:
			for x in [15.5,24.5,33.5]:
				_add(Vector3(s*x,0.,-4.65),PI)
				_add(Vector3(s*x,0.,-17.35),0.)
		for s: float in [-1.,1.]:
			for x in [12.,21.,30.]:
				_add(Vector3(s*x,0.,-32.),0.)
				_add(Vector3(s*x,0.,-41.),PI)
				_add(Vector3(s*x,0.,-57.),0.)
				_add(Vector3(s*x,0.,-66.),PI)
	else:
		for s: float in [-1.,1.]:
			for z in [-33.5,-42.5,-51.5]:
				_add(Vector3(s*7.,0.,z),-s*PI*.5)
	for i in rooms.size():
		var kind := posmod(seed_id+level*3+i*5,Suite.NAMES.size())
		kinds.append(kind)
		_shell(b,material,rooms[i],tint,level,i,kind)

func _add(at: Vector3, yaw: float) -> void:
	rooms.append(Transform3D(Basis(Y,yaw),at))

func _shell(b, panel: Material, t: Transform3D, tint: Color, level: int, index: int, kind: int) -> void:
	var yaw := t.basis.get_euler().y
	var color := Color("77818a").lerp(tint,.11)
	for s: float in [-1.,1.]:
		_wall(b,panel,t,Vector3(s*4.36,1.84,0.),Vector3(.18,3.68,8.64),color)
		_wall(b,panel,t,Vector3(s*2.81,1.84,4.23),Vector3(3.,3.68,.18),Color("465569"))
		b.box(t*Vector3(s*1.31,1.39,4.25),Vector3(.16,2.78,.37),DARK,null,yaw)
		b.box(t*Vector3(s*1.31,1.39,4.445),Vector3(.023,2.63,.021),tint,b.glow,yaw)
		b.box(t*Vector3(s*2.87,.18,4.345),Vector3(2.91,.36,.08),DARK,null,yaw)
		b.box(t*Vector3(s*2.87,.38,4.391),Vector3(2.91,.02,.03),BRASS,null,yaw)
		b.box(t*Vector3(s*3.96,1.86,4.34),Vector3(.21,3.68,.1),BRASS,null,yaw)
		# Fluted timber and a recessed light above the room.
		for j in 7:
			b.box(t*Vector3(s*4.13,1.72,2.14-j*.28),Vector3(.19,3.44,.11),Color("926247"),panel,yaw)
		b.box(t*Vector3(s*3.62,3.49,-.1),Vector3(.036,.036,6.6),WARM,b.glow,yaw)
		b.box(t*Vector3(s*3.88,3.53,-.1),Vector3(.44,.24,8.36),DARK,null,yaw)
	_wall(b,panel,t,Vector3(0,1.84,-4.23),Vector3(8.57,3.68,.18),Color("4e5660"))
	_wall(b,panel,t,Vector3(0,3.2,4.23),Vector3(2.62,.96,.18),DARK)
	b.box(t*Vector3(0,3.62,0),Vector3(8.66,.12,8.52),Color("8b806c"),panel,yaw)
	b.box(t*Vector3(0,3.13,4.374),Vector3(3.44,.66,.15),DARK,null,yaw)
	b.box(t*Vector3(0,2.74,4.32),Vector3(2.52,.045,.16),WARM,b.glow,yaw)
	b.box(t*Vector3(0,.009,4.26),Vector3(2.57,.014,.17),BRASS,null,yaw)
	Kit.label(b.root,"%d%02d    /    %s" % [level,index+1,Suite.NAMES[kind].to_upper()],
		t*Vector3(0,3.13,4.46),54,WARM,1.,Vector3(0.,rad_to_deg(yaw),0.),Atlas.TEXT)

func _wall(b, mat: Material, t: Transform3D, pos: Vector3, size: Vector3, color: Color) -> void:
	b.box(t*pos,size,color,mat,t.basis.get_euler().y)
	b.solid(t*pos,size if absf(t.basis.z.z)>.5 else Vector3(size.z,size.y,size.x))

func follow(local: Vector3) -> void:
	var closest := -1
	var distance := 21.*21.
	for i in rooms.size():
		var d := local.distance_squared_to(rooms[i].origin)
		if active.has(i):
			if d > 26.*26.:
				active[i].queue_free()
				active.erase(i)
		elif d < distance:
			closest = i
			distance = d
	# One detailed fit-out per frame, prioritising the player's own room.
	if closest >= 0: _install(closest)

func _install(i: int) -> void:
	var key := Vector2i(deck,kinds[i])
	if not _fittings.has(key):
		# Keep a small working set across lift trips and long-distance transfers.
		if _fittings.size() >= 18: _fittings.erase(_fittings.keys().front())
		_fittings[key] = Suite.new().furnish(deck,key.y)
	var deco = _fittings[key]
	var body := StaticBody3D.new()
	body.name = "Suite_%02d" % (i+1)
	floor_node.add_child(body)
	body.transform = rooms[i]
	for shape in deco.shapes:
		var id := body.create_shape_owner(body)
		body.shape_owner_set_transform(id,shape[1])
		body.shape_owner_add_shape(id,shape[0])
	Kit.mi(body,deco.mesh,deco.material).lod_bias = .60
	Kit.mi(body,deco.finish_mesh,null).lod_bias = .60
	deco.install(body)
	_objects(body,deco.loose)
	Kit.omni(body,Vector3(0,2.86,.24),WARM,4.,5.8).light_volumetric_fog_energy = 0.
	active[i] = body

# Tabletop pieces use the station's authored support points without attaching
# the station inventory, quests or pickup system to this destination.
func _objects(body: StaticBody3D, items: Array) -> void:
	if not _prop_finish: _prop_finish = Mats.sm("cargo_finish")
	for item: Array in items:
		var mesh := _props.get_mesh(item[0])
		var pose := Transform3D(Basis(Y,item[2] if item.size()>2 else 0.),item[1])
		if item.size()>3 and item[3]=="cover_up":
			var bounds := mesh.get_aabb()
			pose *= Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(0.,-bounds.position.z,bounds.get_center().y))
		var obj := Kit.mi(body,mesh,Props.finish(item[0],_prop_finish))
		obj.transform = pose
		obj.visibility_range_end = 13.
		obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
