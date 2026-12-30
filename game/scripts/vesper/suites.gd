extends RefCounted
## Furnish nearby suites at their original scale. Room plans, numbers and
## collision walls stay in place when the detailed furniture streams out.
const Props = preload("res://scripts/cargo_models.gd")
const Suite = preload("res://scripts/relay_suite.gd")
const Task = preload("res://scripts/task_lighting.gd")
const Cargo = preload("res://scripts/cargo_list.gd")
const Type = preload("res://scripts/vesper/typecase.gd")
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

static func room_kind(seed_id: int, level: int, index: int) -> int:
	return posmod(seed_id+level*3+index*5,Suite.NAMES.size())

static func directory(seed_id: int, first: int) -> String:
	var rows := PackedStringArray()
	for index in range(first,first+6):
		var caption: String = Suite.NAMES[room_kind(seed_id,1,index)]
		rows.append("%03d    %s" % [101+index,caption.to_upper()])
	return "\n".join(rows)

func build(b, material: Material, district: int, tint: Color, seed_id: int, level: int, contacts) -> void:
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
		var kind := room_kind(seed_id,level,i)
		kinds.append(kind)
		_shell(b,material,rooms[i],tint,level,i,kind)
		var room := rooms[i]
		for side in [-1.,1.]:
			# The grilles overhang the wall by 65 mm. Set the shadow on
			# their actual sill and taper it off before the walking strip.
			contacts.contact(room*Vector3(side*2.82,0,4.26),Vector2(2.91,.26),.23,.52,.13,room.basis)
			contacts.contact(room*Vector3(side*1.32,0,4.25),Vector2(.177,.395),.13,.73,.18,room.basis)
			contacts.contact(room*Vector3(side*4.25,0,0),Vector2(.154,8.32),.28,.46,.15,room.basis)
		contacts.contact(room*Vector3(0,0,-4.189),Vector2(8.43,.205),.28,.48,.13,room.basis)

func _add(at: Vector3, yaw: float) -> void:
	rooms.append(Transform3D(Basis(Y,yaw),at))

func _shell(b, panel: Material, t: Transform3D, tint: Color, level: int, index: int, kind: int) -> void:
	var yaw := t.basis.get_euler().y
	var color := Color("77818a").lerp(tint,.11)
	for s: float in [-1.,1.]:
		_wall(b,panel,t,Vector3(s*4.36,1.84,0.),Vector3(.18,3.68,8.64),color)
		b.box(t*Vector3(s*4.225,.112,0.),Vector3(.094,.224,8.36),Color(DARK,.72),panel,yaw)
		b.box(t*Vector3(s*4.193,.218,0.),Vector3(.049,.015,8.36),BRASS,null,yaw)
		# Brass shadow boxes recessed into otherwise blank side panels.
		var picture := t*Vector3(s*4.235,1.82,-1.13)
		var turn := yaw-s*PI*.5
		var facing := Basis(Y,turn).z
		b.box(picture,Vector3(2.51,1.53,.067),DARK,null,turn)
		b.box(picture+facing*.037,Vector3(2.46,1.48,.026),BRASS,null,turn)
		var motif := Color(tint.lerp(Color("7c542e"),.26),.8+.02*posmod(index+kind+int(s),8))
		b.box(picture+facing*.056,Vector3(2.43,1.45,.021),motif,panel,turn)
		b.box(picture+Y*.94+facing*.064,Vector3(1.54,.062,.191),DARK,null,turn)
		b.box(picture+Y*.905+facing*.121,Vector3(1.44,.013,.057),WARM,b.glow,turn)
		# Short cleats grip the lower rail above a timber kick panel.
		for u: float in [-.836,0.,.836]:
			var cleat := picture-Y*.766+facing*.051+t.basis.z*u
			b.box(cleat,Vector3(.123,.114,.066),BRASS,null,turn)
			b.box(cleat-Y*.045+facing*.026,Vector3(.15,.023,.037),DARK,null,turn)
		for j in 5:
			var tile := picture-Y*1.191+t.basis.z*((j-2)*.505)
			b.box(tile,Vector3(.494,.704,.077),Color("835942"),panel,turn)
		_wall(b,panel,t,Vector3(s*2.81,1.84,4.23),Vector3(3.,3.68,.18),Color("465569"))
		b.box(t*Vector3(s*1.31,1.39,4.25),Vector3(.16,2.78,.37),Color(DARK,.72),panel,yaw)
		for j in 3:
			b.box(t*Vector3(s*1.31,.732+j*.782,4.445),Vector3(.023,.706,.021),tint,b.glow,yaw)
		b.box(t*Vector3(s*2.87,.18,4.345),Vector3(2.91,.36,.08),Color(DARK,.72),panel,yaw)
		for j in 3:
			b.box(t*Vector3(s*(1.9+.97*j),.38,4.391),Vector3(.944,.02,.03),BRASS,null,yaw)
		b.box(t*Vector3(s*3.96,1.86,4.34),Vector3(.21,3.68,.1),Color(BRASS,.72),panel,yaw)
		if s < 0.:
			var sign_at := t*Vector3(-2.84,1.91,4.445)
			b.box(sign_at,Vector3(1.09,1.94,.072),BRASS,null,yaw)
			b.box(sign_at+t.basis.z*.043,Vector3(1.04,1.89,.034),
					Color(tint,.8+posmod(index+kind,8)*.02),panel,yaw)
		# Paired oak stiles with a wider central rib and a recessed light.
		for z: float in [2.14,1.948,1.56,1.31,1.06,.672,.48]:
			var width := .184 if z == 1.31 else .103
			b.box(t*Vector3(s*4.13,1.72,z),Vector3(.19,3.44,width),Color("926247"),panel,yaw)
		for h: float in [.32,3.26]:
			b.box(t*Vector3(s*4.202,h,1.31),Vector3(.154,.066,1.84),BRASS,null,yaw)
		b.box(t*Vector3(s*3.62,3.49,-.1),Vector3(.036,.036,6.6),WARM,b.glow,yaw)
		b.box(t*Vector3(s*3.88,3.53,-.1),Vector3(.44,.24,8.36),DARK,null,yaw)
	_wall(b,panel,t,Vector3(0,1.84,-4.23),Vector3(8.57,3.68,.18),Color("4e5660"))
	b.box(t*Vector3(0,.112,-4.103),Vector3(8.36,.224,.094),Color(DARK,.72),panel,yaw)
	b.box(t*Vector3(0,.218,-4.071),Vector3(8.36,.015,.049),BRASS,null,yaw)
	_wall(b,panel,t,Vector3(0,3.2,4.23),Vector3(2.62,.96,.18),DARK)
	b.box(t*Vector3(0,3.62,0),Vector3(8.66,.12,8.52),Color("8b806c"),panel,yaw)
	b.box(t*Vector3(0,3.13,4.374),Vector3(3.44,.66,.15),Color(DARK,.72),panel,yaw)
	b.box(t*Vector3(0,2.74,4.32),Vector3(2.52,.045,.16),WARM,b.glow,yaw)
	b.box(t*Vector3(0,.009,4.26),Vector3(2.57,.014,.188),BRASS,null,yaw)
	for lip: float in [-.057,.057]:
		b.box(t*Vector3(0,.016,4.26+lip),Vector3(2.457,.004,.011),DARK,null,yaw)
	Type.transfer(b.root,"%d%02d   /   %s" % [level,index+1,Suite.NAMES[kind].to_upper()],
		Type.CIVIC,t*Vector3(0,3.13,4.449),yaw,2.94,.274,WARM,"paint",48.)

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
	# These pieces stay in Vesper. Add the missing tabletop contacts
	# before the room's existing single contact batch is cached.
	_objects(body,deco.loose,deco if not deco.contact_mesh else null)
	deco.install(body)
	var fill := Kit.omni(body,Vector3(0,2.86,.24),WARM,2.25,4.7)
	fill.light_volumetric_fog_energy = 0.
	fill.light_specular = .16
	for side in [-1.,1.]:
		var wash := Kit.omni(body,Vector3(3.74*side,2.42,-1.13),Color("ffcc91"),1.26,2.72)
		wash.light_specular = .08
		wash.light_volumetric_fog_energy = 0.
	# Grazing warm key on the table, from the recessed ceiling track.
	Task.mount(body,null,Vector3(-1.52,3.04,-.27),Vector3(.0,.54,.46),
			Color("ffdaac"),5.4,5.65,44.,.072,Color("a67842"),1.36)
	active[i] = body

func place_travel_kit(parent: Node3D, seat: Transform3D) -> void:
	var props := Node3D.new()
	props.transform = seat
	parent.add_child(props)
	_objects(props,[[Cargo.MAP,Vector3(.28,0.,-.086),.34,"cover_up"],
			[Cargo.CAMERA,Vector3(.71,0.,.018),-.55],[Cargo.TEA,Vector3(.09,0.,.076),.24]])

# Tabletop pieces use the station's authored support points without attaching
# the station inventory, quests or pickup system to this destination.
func _objects(body: Node3D, items: Array, receiver = null) -> void:
	if not _prop_finish: _prop_finish = Mats.sm("cargo_finish")
	for item: Array in items:
		var mesh := _props.get_mesh(item[0])
		var flat: bool = item.size()>3 and item[3]=="cover_up"
		var bounds := mesh.get_aabb()
		var pose := Transform3D(Basis(Y,item[2] if item.size()>2 else 0.),item[1])
		var turn := pose.basis
		var pt := pose.origin
		if flat:
			pose *= Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3(0.,-bounds.position.z,bounds.get_center().y))
		elif item[0] in [Cargo.CAMERA,Cargo.SCAN]:
			# The rubber runners are inset from the authored origin.
			pose.origin.y -= bounds.position.y
		if receiver and item[0] not in [Cargo.PILLOW,Cargo.WATCH]:
			var size := Vector2(bounds.size.x,bounds.size.y if flat else bounds.size.z)
			var circle: bool = item[0] in [Cargo.TEA,Cargo.PLATE,Cargo.MISO,Cargo.SOUP,Cargo.FRUIT,Cargo.SYRUP,Cargo.POT]
			if item[0]==Cargo.TEA:
				size = Vector2.ONE*.108 # the unglazed foot, excluding the handle
			elif item[0]==Cargo.SCAN:
				size = Vector2(.317,.183)
				pt -= turn.z*.01
			elif circle:
				size = Vector2.ONE*minf(size.x,size.y)*.71
			var feather := clampf(bounds.size.y*.24,.018,.061) if not flat else .022
			receiver.contact(pt,size*.98,feather,.58,1. if circle else .16,turn,pt.y+.00072)
		var obj := Kit.mi(body,mesh,Props.finish(item[0],_prop_finish))
		obj.transform = pose
		obj.visibility_range_end = 13.
