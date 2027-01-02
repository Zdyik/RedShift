extends Node3D
## 澄江府 · 青窑埠. A landing for kiln wares. Local zero is the level of
## the city (4 m above water). Keep the gate highway and navigation span clear.
const Kit = preload("quay_craft.gd")
const TaskLighting = preload("res://scripts/task_lighting.gd")
var _counter_lights := []
var _steam := QuadMesh.new()
const EAST := PI * .5
const DECK := .18
const LANDING := -3.12
const PIER_Z := 639.7
const BOLLARDS := Vector3(2.25,634.7,643.5)
const WINCH_OFFSET := Vector2(1.93,1.5)
const CANOPIES := ["awning","madder","ocher","pine_cloth"]
const NEAR_GOODS := ["leaves","fish_goods","tea_goods","cakes","tackle","pigments","porcelain"]
const TREES := ["willow","blossom","pine","bamboo","rock","shrub","grass","reeds"]
const HOUSES := ["house","shop","pavilion","hall","pagoda","arch","tower"]
const SOLIDS := {
	"house":Vector3(9,4.8,7), "shop":Vector3(11,8.6,8), "hall":Vector3(22,10,14),
	"pagoda":Vector3(10,32,10), "tower":Vector3(10,15,10),
	"crate":Vector3(2.22,1.25,1.2),"wares":Vector3(2.54,.78,1.04),
	"counter":Vector3(2.54,.78,1.04),
	"kiln":Vector3(5,3.6,5), "winch":Vector3(.55,4.9,.55),
	"basket":Vector3(1.04,.81,1.04),"barrel":Vector3(.74,1.08,.74)
}
var _source
var _body := StaticBody3D.new()
var _draw := {}
var _prints := {}
var _shapes := {}
var _craft := Kit.new()
var _rng := RandomNumberGenerator.new()
var _photo := false

func build(world: Node3D) -> void:
	_source = world.district
	_photo = world.photo
	if world.photo:
		_craft.set_photo(true)
		_craft.set_period(world.daylight.period)
		world.daylight.period_changed.connect(_craft.set_period)
		_steam.size = Vector2(.29,.45)
		var vapour := ShaderMaterial.new()
		vapour.shader = preload("vapour.gdshader")
		_steam.material = vapour
	_rng.seed = 6504
	add_child(_body)
	_upper_town()
	_wharf()
	if world.photo:
		_light_counters(world.daylight.period)
		world.daylight.period_changed.connect(_light_counters)
	for x: int in [66,102,150,186]: _berth(x)
	_boats()
	for kind: String in _draw:
		var parts: Array = _draw[kind]
		if _photo and kind in ["shop","house"]:
			var facades := [[],[],[]]
			for t: Transform3D in parts:
				var index := posmod(roundi(t.origin.x*.183+t.origin.z*.072),3)
				facades[index].append(t)
			for form in 3:
				if not facades[form].is_empty():
					_batch(kind,_source.architecture.projected(kind,1+3*form),facades[form],0.)
			continue
		var mesh := _mesh(kind)
		if kind in NEAR_GOODS:
			# Cull fine fittings by shop row, independently of each large facade.
			var cells := {}
			for t: Transform3D in parts:
				var cell := Vector2i(floori(t.origin.x/24.),floori(t.origin.z/24.))
				if not cells.has(cell): cells[cell] = []
				cells[cell].append(t)
			for row in cells.values(): _batch(kind,mesh,row,44.)
		else:
			var distance := 0. if kind in HOUSES or kind in ["deck","pier","kiln","ferry"] else 445.
			_batch(kind,mesh,parts,distance)
	_draw.clear()
	_prints.clear()
	_source = null

func _light_counters(hour: int) -> void:
	for lamp in _counter_lights:
		lamp.tint = Color(["fff2dd","ffbe84","ffb36a","eaeaea"][hour])
		lamp.watts = [1.78,3.27,4.92,1.29][hour]

func _display_lamp(t: Transform3D) -> void:
	# Through the day the opening under the awning admits a broad sky
	# reflection. After dark the pendant over the counter takes its place.
	var source := t*Vector3(-3.33,2.13,1.56)
	var target := t*Vector3(-1.44,.92,0.)
	_counter_lights.append(TaskLighting.mount(self,null,source,target,Color.WHITE,1.,5.8,66.,.16,Color.BLACK,2.34))
	var soft := OmniLight3D.new()
	soft.position = t*Vector3(-3.54,2.04,1.61)
	soft.light_color = Color("ffa161")
	soft.light_energy = 1.37
	soft.light_specular = .63
	soft.omni_range = 5.55
	soft.distance_fade_enabled = true
	soft.distance_fade_begin = 26.
	soft.distance_fade_length = 12.
	_source._lamps(get_parent()).add_child(soft)
	# The key illuminates goods on the left. The opposite shade reaches
	# the return of the awning and the nearest bollard.
	preload("paper_lights.gd").add(self,t*Vector3(3.58,2.0,1.672),.24)

func _batch(kind: String,mesh: Mesh,parts: Array,distance: float) -> void:
	var group := MultiMesh.new()
	group.transform_format = MultiMesh.TRANSFORM_3D
	group.mesh = mesh
	# Keep the same print on the goods and the hanging cloth even when
	# culling splits the counters by cell or the world origin shifts.
	group.use_custom_data = kind=="lilies" or (_photo and (kind in CANOPIES or kind in ["wares","porcelain","tea_goods","pier"]))
	group.instance_count = parts.size()
	for i in parts.size():
		var t: Transform3D = parts[i]
		group.set_instance_transform(i,t)
		if kind=="lilies":
			var site:Vector2=_source.atlas.sites[_source.atlas.CITIES[1]].pos
			var p:=site+Vector2(t.origin.x,t.origin.z)
			var depth:=clampf(.67-_source.ground.height(p),.68,9.)
			group.set_instance_custom_data(i,Color(depth,0.,0.))
		elif _photo and kind=="pier":
			var winch_x := -WINCH_OFFSET.x if t.origin.x in [66.,150.] else WINCH_OFFSET.x
			group.set_instance_custom_data(i,Color(BOLLARDS.x,BOLLARDS.y-PIER_Z,BOLLARDS.z-PIER_Z,winch_x))
		elif group.use_custom_data:
			group.set_instance_custom_data(i,Color(float(_prints.get(t.origin,0)),0.,0.))
	var visual := MultiMeshInstance3D.new()
	visual.name = kind
	visual.multimesh = group
	visual.visibility_range_end = distance
	visual.visibility_range_end_margin = 4. if kind in NEAR_GOODS else 30.
	if kind=="lilies":
		visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	elif kind in ["grass","reeds","path","leaves"]:
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	if kind in HOUSES: preload("casements.gd").submit(self,mesh,parts)
	if kind=="rock": preload("rock_contacts.gd").batch(self,mesh,parts,"WharfRocks")
	if _photo: preload("paper_lights.gd").submit(self,mesh,parts)

func _mesh(kind: String) -> Mesh:
	if kind=="lilies":
		# A visit can rebuild this wharf several times. Only one mesh and
		# one binding to the wave solver should live for this terrain.
		var ground:Node=_source.ground
		if not ground.has_meta(&"wharf_lotus"):
			var pads:=_craft.mesh(kind)
			ground.bind_bank(pads.surface_get_material(0))
			ground.set_meta(&"wharf_lotus",pads)
		return ground.get_meta(&"wharf_lotus")
	if kind in TREES: return _source.garden.mesh(kind,1,0)
	if kind in HOUSES: return _source.architecture.projected(kind,1)
	if kind.begins_with("s_"): return _source.settlements.mesh(kind,1,0)
	if kind == "ferry": return _source.ferry.mesh()
	return _craft.mesh(kind)

func _add(kind: String, x: float, y: float, z: float, angle := 0., size := Vector3.ONE) -> void:
	if not _draw.has(kind): _draw[kind] = []
	var b := Basis(Vector3.UP,angle)
	var p := Vector3(x,y,z)
	if _photo and kind in CANOPIES: _display_lamp(Transform3D(b,p))
	if _photo and kind in ["cakes","tea_goods"]:
		var vapour := MeshInstance3D.new()
		vapour.mesh = _steam
		vapour.position = p+b*(Vector3(-.77,1.32,.02) if kind=="cakes" else Vector3(-.4,1.27,.21))
		vapour.visibility_range_end = 18.
		vapour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(vapour)
	if kind == "s_lamp": _source.add_lamp(get_parent(),Transform3D(b,p))
	if kind in ["shop","s_stall"]: _source.shop_light(get_parent(),kind,Transform3D(b*Basis.from_scale(size),p))
	_draw[kind].append(Transform3D(b*Basis.from_scale(size),p))
	if _source.trunks.fit(_body,kind,1,_draw[kind][-1],_photo): return
	if _source.street_solids.fit(_body,kind,_draw[kind][-1]):return
	var box: Vector3 = SOLIDS.get(kind,Vector3.ZERO)
	if kind.begins_with("s_"): box = _source.settlements.box(kind)
	if box != Vector3.ZERO: _solid(p,box*size,angle)
	if kind == "pavilion":
		for i in [-1.,1.]:
			for j in [-1.,1.]:
				_solid(p+b*(size*Vector3(i*2.75,0,j*2.75)), Vector3(.45,4,.45)*size,angle)
	if kind == "arch":
		for dx in [-10.45,-6.35,6.35,10.45]:
			_solid(p+b*Vector3(size.x*dx,0,0), Vector3(.82,5,1)*size,angle)

func _solid(base: Vector3, size: Vector3, angle := 0.) -> void:
	if not _shapes.has(size):
		var shape := BoxShape3D.new()
		shape.size = size
		_shapes[size] = shape
	var col := CollisionShape3D.new()
	col.shape = _shapes[size]
	col.position = base + Vector3.UP*size.y*.5
	col.rotation.y = angle
	_body.add_child(col)

func _grove(kind: String, x: float, z: float, size := 1., y := -.08) -> void:
	_add(kind,x,y,z,_rng.randf()*TAU,Vector3.ONE*size)

func _upper_town() -> void:
	# The cart road bends around a kiln yard and the old beacon tower.
	var road := PackedVector2Array([Vector2(44,565),Vector2(66,562),Vector2(87,563),
			Vector2(109,568),Vector2(127,569),Vector2(155,564),Vector2(183,564),Vector2(209,572)])
	for i in road.size()-1:
		var a := road[i]
		var b := road[i+1]
		var n := ceili(a.distance_to(b)/1.35)
		for j in n:
			var p := a.lerp(b,(j+.5)/n)
			_add("path",p.x,.003*(j%2),p.y,atan2(a.y-b.y,b.x-a.x),Vector3(a.distance_to(b)/n+.08,1,1))
			if j % 5 == 0:
				_grove("grass",p.x,p.y+3.38,1.25)
				_grove("shrub",p.x,p.y-3.79,.87)
	_add("s_alley",126,0,581.5,0,Vector3(6.4,1,25))
	_add("pagoda",103,0,548,-.19,Vector3(.96,1.2,.96))
	_add("hall",135,0,547,.11,Vector3(1.2,1.05,1))
	_add("pavilion",192,0,549,.52,Vector3.ONE*1.31)
	_add("house",80,0,548,.16)
	_add("shop",60,0,548,-.21)
	_add("house",160,0,548,.16)
	_add("house",177,0,551,-.27)
	_add("arch",126,0,589)
	_add("kiln",90,0,583,-.73)
	_add("kiln",100,0,581,.17,Vector3.ONE*.82)
	_add("wares",85,0,577,.16)
	_add("wares",93,0,589,-.31)
	if _photo:
		_add("porcelain",85,0,577,.16)
		_add("porcelain",93,0,589,-.31)
	_add("crate",100,0,588,.06)
	_add("s_cart",105,0,585,-.83)
	_add("s_screen",91,0,573,-.12)
	_add("s_well",110,0,577)
	_add("hall",66,0,581,PI+.067)
	_add("shop",151,0,581,PI-.08)
	_add("house",169,0,580,PI+.08)
	_add("shop",196,0,586,PI-.24)
	_add("s_stall",151,0,573,PI)
	_add("s_cart",163,0,574,2.21)
	_add("s_sign",157,0,574)
	for i in [48,77,97,116,145,173,204]:
		_grove("willow",i,557,1.43)
		_grove("rock",i+3,556,1.05)
		_grove("shrub",i-1,558,1.42)
	for x in [48,80,112,141,179,205]:
		_grove("blossom",x,582,1.31)
		_grove("willow",x-2,593,1.66)
		_grove("bamboo",x+2,585,1.11)
		_grove("shrub",x+3,587,1.42)
		_grove("rock",x+1,591,.78)
		_add("s_lamp",x+3.6,0,591,-.21)
	for i in 80:
		var x := _rng.randf_range(46,207)
		var z := _rng.randf_range(535,541)
		_grove("bamboo" if i%3 else "pine",x,z,_rng.randf_range(.72,1.34))
	for x in [119,133]:
		_add("s_flag",x,0,573,PI if x<126 else 0.)
		_add("s_lamp",x,0,583)

func _wharf() -> void:
	_solid(Vector3(126,DECK-.37,608),Vector3(144,.37,28))
	for i in 12:
		var x := 60+12*i
		for z in [601,615]:
			_add("deck",x,DECK,z,PI if _photo and (i+int(z==615))%3==1 else 0.)
		_add("bollard",x,DECK,621.57)
		_add("bollard",x+4.9,DECK,621.57)
		if i%3 != 1:
			_add("s_lamp",x,DECK,620.4,PI)
	# Distinct silhouettes with a clear passage from the arch to the water.
	var facades := [63,79,96,112,140,156,173,189]
	# Eight different pairings, four reusable canopy meshes. Tea keeps
	# the vermilion crane, flanked by indigo peony and ochre chrysanthemum.
	var roofs := [0,1,2,3,1,0,2,3] if _photo else [0,1,2,0,1,0,2,1]
	var borders := [0,1,2,3,0,2,3,1]
	for i in facades.size():
		var x: int = facades[i]
		var z := 604 + (i%3)
		var yaw := .038*sin(i * 3.7)
		if _photo and i==1:
			# Keep the existing canopy and street counter. This shop has
			# its own shell and openings instead of a solid shop collider.
			preload("tea_hall.gd").new().install(self,Vector3(x,DECK,z))
		else:
			_add("house" if i in [0,2,6] else "shop",x,DECK,z,yaw,
					Vector3(1.04,.94+.12*(i%3),1.03))
		_add(CANOPIES[roofs[i]],x,DECK,z+6.3,yaw)
		if _photo:
			_prints[Vector3(x,DECK,z+6.3)] = borders[i]
			_prints[Vector3(x-1.73,DECK,z+6.3)] = borders[i]
			var goods: String = ["porcelain","tea_goods","fish_goods","porcelain","cakes","porcelain","pigments","tackle"][i]
			_add("wares" if goods=="porcelain" else "counter",x-1.73,DECK,z+6.3,yaw)
			_add(goods,x-1.73,DECK,z+6.3,yaw)
			_add("leaves",x+3.11,DECK+.009,z+5.74,.67*i)
			_add("leaves",x-3.11,DECK+.009,z+7.24,.92*i)
		else:
			_add("wares" if i in [0,3,5] else "crate",x-1.73,DECK,z+6.3,yaw)
		_add("basket" if i%2 else "barrel",x+2,DECK,z+6.6,yaw)
		_add("board",x+4.77,DECK,z+6.87)
		# Both approaches have a correctly oriented painted face recessed
		# 3 mm below the brass rails, including on the lightweight route.
		for side in [1,-1]:
			var basis := Basis(Vector3.UP,0. if side==1 else PI)
			var at := Vector3(x+5.21,DECK+1.91,z+6.87+.058*side)
			_source.inscriptions.fit(self,Transform3D(basis,at),Vector2(.729,1.55),
					preload("inscription.gd").WHARF,i,97.)
		if i in [1,2,5,6]: _add("net",x+7.18,DECK,606,EAST)
	_add("s_swag",126,DECK,606)
	for x in [118,134]:
		_add("s_pole",x,DECK,606)
		_add("s_lamp",x,DECK,616)
	for x in [81,165]:
		_add("s_cart",x,DECK,619.7,EAST-.15)
		_add("basket",x+3.4,DECK,619.3)
		_add("crate",x+6.6,DECK,619.5)
	for x in [56,76,89,113,138,162,174,196]:
		_add("barrel",x,DECK,620.11)
		_add("coil",x-1.21,DECK,620.46)
		if _photo: _add("leaves",x+.53,DECK+.008,620.37,sin(x))
	for x in [48,204]:
		_grove("willow",x,596,1.71)
		for j in 15:
			_grove("reeds",x+_rng.randf_range(-2.5,2.5),610+_rng.randf_range(-.88,.87),1.21,-4.22)

func _berth(x: int) -> void:
	# Identical rises at each landing, resolved physically step by step.
	for side: int in [-1,1]: _add("stringer",x+2.43*side,DECK,622)
	for i in 15:
		var y := DECK - .22 * (i+1)
		var z := 622.39 + .78 * i
		_add("tread",x,y,z,PI if _photo and i%5 in [1,3,4] else 0.)
		_solid(Vector3(x,y-.26,z),Vector3(5.2,.26,.78))
		if i % 4 == 0:
			for s: int in [-1,1]: _add("bollard",x+2.43*s,y,z)
	_add("pier",x,LANDING,PIER_Z)
	_solid(Vector3(x,LANDING-.32,PIER_Z),Vector3(5.2,.32,12))
	_add("crossing",x,LANDING,647.7)
	_solid(Vector3(x,LANDING-.32,647.7),Vector3(15,.32,4))
	var s := 1 if x in [66,150] else -1
	_add("net",x+5*s,LANDING,649.33,.04)
	_add("crate",x+5*s,LANDING,647.25,.12)
	_add("winch",x-WINCH_OFFSET.x*s,LANDING,PIER_Z+WINCH_OFFSET.y,-s*EAST)
	_add("s_lamp",x+1.97*s,LANDING,637.5)
	_add("coil",x+1.67*s,LANDING,644.4)
	_add("basket",x+1.72*s,LANDING,641)
	if _photo:
		_add("leaves",x+1.76*s,LANDING+.009,639.31,EAST)
		_add("tackle",x+5*s+.113,LANDING+.923,647.24,.12,Vector3(.47,.8,.77))
	for side: int in [-1,1]:
		_add("bollard",x+side*6.86,LANDING,648.8)
		_add("bollard",x+side*BOLLARDS.x,LANDING,BOLLARDS.y)
		_add("bollard",x+side*BOLLARDS.x,LANDING,BOLLARDS.z)
		_add("bollard",x+side*2.25,DECK,621.49)
		_add("coil",x+side*3.41,DECK,621.22)

func _boats() -> void:
	for pos: Vector3 in [Vector3(61,638,.19),Vector3(72,639,-.39),Vector3(98,638,-.13),
			Vector3(107,640,.042),Vector3(145,640,-.13),Vector3(156,638,-.08),
			Vector3(181,640,.15),Vector3(191,640,-.09),Vector3(126,633,1.97),
			Vector3(81,630,1.38),Vector3(169,630,-1.25)]:
		_add("ferry",pos.x,-4,pos.y,pos.z)
		_solid(Vector3(pos.x,-4.22,pos.y),Vector3(2.12,.52,7.4),pos.z)
	for x in [50,79,86,113,120,134,161,176,198,206]:
		for j in 4:
			var p:=Vector3(x+_rng.randf_range(-2.8,2.8),-4.,624+5.3*j)
			# The two oblique moorings used to overlap entire flowers.
			# Keep the colony's radius clear on the shortest hull axis.
			for boat:Transform3D in _draw["ferry"]:
				var local:=boat.inverse()*p
				var gap:=Vector3(3.52,0.,6.16)-local.abs()
				if gap.x<=0. or gap.z<=0.:continue
				if gap.x<gap.z:local.x=3.52 if local.x>0. else -3.52
				else:local.z=6.16 if local.z>0. else -6.16
				p=boat*local
			_add("lilies",p.x,-4.,p.z,_rng.randf()*TAU)
