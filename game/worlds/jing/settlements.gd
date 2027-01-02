extends RefCounted
## All coordinates are local metres on a level site. The four gates, the
## imperial streets and the atlas roads share the same two open axes.
const Street = preload("res://worlds/jing/settlement_street.gd")
const EAST := PI * 0.5
const GATE := 468
const PITCH := 82
const TREE := ["maple", "willow", "pine"]
const GARDEN := ["blossom", "bamboo", "maple"]
const U := Vector3.ONE

var _street := Street.new()
var _frame := Transform3D.IDENTITY
var _style := 0
var _emit: Callable
var _rng := RandomNumberGenerator.new()
# Household changes must not move the following avenues or shift the roads.
var _lot := RandomNumberGenerator.new()
var _outer := false
var _photo := false

func mesh(kind: String, style: int, lod: int) -> Mesh:
	return _street.mesh(kind, style, lod)

func box(kind: String) -> Vector3:
	return _street.box(kind)

func set_period(index: int) -> void:
	_street.set_period(index)

func rebase(offset: Vector2) -> void:
	if _photo:
		_street._finish.set_shader_parameter(&"rain_origin",offset.posmod(192.))

func set_photo(enabled: bool) -> void:
	_photo = enabled
	_street.set_photo(enabled)

func _place(kind: String, x: float, z: float, angle := 0.0, size := U) -> void:
	var site := _frame * Vector3(x,0,z)
	var style := _style
	if _photo and kind in ["shop","house"]:
		# Neighbours share a building tradition, with more variety between
		# separate trades. Only the mesh key changes, never the collider kind.
		var pitch := 22. if kind=="shop" else 51.
		var lot := Vector2i((Vector2(site.x,site.z)/pitch).floor())
		style += 3*posmod(hash(lot),3)
	_emit.call(kind, style, site, _frame.basis.get_euler().y + angle, size)

func _tree(kind: String, x: float, z: float, height := 1.0) -> void:
	_place(kind, x, z, _rng.randf() * TAU, U * height * _rng.randf_range(0.81, 1.24))

func _orient(x: float, z: float, angle := 0.0) -> void:
	_frame = Transform3D(Basis(Vector3.UP, angle), Vector3(x, 0, z))

func city(style: int, put: Callable) -> void:
	_style = style
	_emit = put
	_rng.seed = 1072 + style * 13
	_orient(0, 0)
	_place("s_plaza", 0, 0, 0, Vector3(72, 1, 72))
	for side in 4:
		_orient(0, 0, side * EAST)
		_perimeter(side)
		_avenue(side)
		_place("s_urn", 12, 12, 0, U * 1.85)
		# The southern avenue looks through a pair of low music pavilions
		# towards the twin archive towers. Keep the square and its aisles open.
		var music:=style==0 and side in [0,3]
		var building:="pavilion" if music or style==1 else ("pagoda" if style==0 else "tower")
		var mass:=Vector3(1.83,1.62,1.83) if music else Vector3(1.32,1.46 if style==0 else 1.67,1.32)
		_place(building,24,24,-EAST*1.5,mass)
		_place("s_pond" if style == 1 else "s_flag", 12, 25, 0, U * (0.6 if style == 1 else 1.3))
		_tree(GARDEN[style], 28, 12)
		# Streets frame the five by five wards in this quadrant.
		for lane in 6:
			var coordinate := 36 + lane * PITCH
			for strip in 5:
				var ctr := 77 + strip * PITCH
				if side != 0 or lane != 1 or strip != 1:
					_place("s_alley", coordinate, ctr, 0, Vector3(7, 1, 82))
				_place("s_alley", ctr, coordinate, EAST, Vector3(7, 1, 75))
		for j in 5:
			for i in 5:
				if side == 0 and j == 1 and i < 2: continue
				var p := _frame * Vector3(77 + i * PITCH, 0, 77 + j * PITCH)
				var zone := _zone(side, i, j)
				var facing := _rng.randi_range(0, 3) * EAST
				_outer = i+j > 0
				_lot.seed = hash(Vector3i(i+5*side, j, style))
				if i + j == 0: facing = 0
				# Offset the compound inside its plot. Cross streets, the
				# ceremonial axes and the precinct stairs keep their clearances.
				if _photo and _outer:
					var bend := sin(i*4.72+j*2.15+side*1.94+style)
					var shift := cos(j*1.39+side+i*1.93)
					p += Vector3(1.52*bend,0.,1.44*shift)
					facing += bend*.024
				_orient(p.x, p.z, facing)
				match zone:
					0: _courtyards()
					1: _sanctuary(i + j == 0)
					2: _bazaar()
					3: _gardens()
					4: _barracks()
				_orient(0, 0, side * EAST)
	# A single double-width precinct opens off the east side of the south
	# avenue. Keep its perimeter streets contiguous with the regular wards.
	_orient(118, 159)
	match style:
		0: _audience_court()
		1: _water_market()
		2: _muster_yard()
	_emit = Callable()

func _raised(kind: String, x: float, h: float, z: float, angle := 0.0, size := U) -> void:
	var variant := roundi(h/.23)%3 if _photo and kind=="s_terrace" else _style
	_emit.call(kind, variant, _frame * Vector3(x, h, z), angle, size)

func _audience_court() -> void:
	_place("s_plaza", 0, 0, 0, Vector3(151, 1, 72))
	# Nine walkable pale granite steps lift the central hall above the two
	# flanking galleries. The urns mark the centre aisle and stair landing.
	for level in 9:
		_raised("s_terrace", 0, level * .23, -12, PI if _photo and level%2 else 0., Vector3(64 - level, .23, 44 - level))
	_raised("hall", 0, 2.07, -14, 0, Vector3(1.94, 2.45, 1.66))
	_place("arch", 0, 30, 0, U * 1.47)
	for s: int in [-1,1]:
		_raised("s_urn", 8 * s, 2.07, 3.5, 0, U * 2)
		_raised("s_rail", s * 20, 2.07, 5.5, 0, Vector3(1.94, 1, 1))
		_raised("s_rail", s * 27, 2.07, -12, EAST, Vector3(4.1, 1, 1))
		_place("s_drum", s * 20, 16, 0, U * 1.43)
		_place("hall", s * 44, 0, -s * EAST, Vector3(1.37, 1.15, 1.06))
		_place("pagoda", s * 61, -23, 0, U * 1.48)
		_place("pavilion", s * 61, 21, -s * EAST, U * 1.68)
		_place("s_pond", s * 62, -1, 0, Vector3(1.32, 1, 1.1))
		for i in 4:
			_place("s_flag", s * (21 + 7 * i), 28, 0 if s > 0 else PI, U * 1.32)
			_place("s_lamp", s * 7, 12 + 4 * i, -s * EAST)
			_tree("maple" if i % 2 else "blossom", s * 73, -22 + 17 * i)
		_tree("pine", s * 41, -26, 1.8)
		_tree("blossom", s * 48, 22, 1.48)

func _water_market() -> void:
	_place("s_canal", 0, 0)
	# Treads rise from dry quays. Parallel balustrades stop short of both
	# landings, so market stalls remain accessible from either bank.
	for i in range(-6,7):
		var rise := (7 - absi(i)) * .245
		_raised("s_bridge", 0, rise - .24, 2 * i)
		for s: int in [-1,1]:
			_raised("s_rail", s * 3.55, rise, 2 * i, EAST, Vector3(.25, 1, 1))
	for s: int in [-1,1]:
		_place("arch", 0, s * 32, 0, U * .84)
		_place("s_junk", s * 29, s * 3.8, 0 if s > 0 else PI)
		_place("s_junk", s * 59, -s * 2, PI if s > 0 else 0.0, U * 1.18)
		for bank: int in [-1,1]:
			_place("pavilion", 68 * s, bank * 19, -s * EAST, U * 1.32)
			_place("s_lamp", 5 * s, 13 * bank, -s * EAST)
			for j in 4:
				var x := s * (15 + 14.8 * j)
				_place("shop" if (j + s + bank) % 3 else "house", x, bank * 28, PI if bank > 0 else 0.0)
				_place("s_stall" if j % 2 else "s_cart", x, bank * 18, PI if bank > 0 else 0.0)
				_tree("willow", x - s * 5, bank * 10.6, 1.26)
				_place("s_lamp", x + s * 3, bank * 12.7, -s * EAST)
				if j % 2: _place("s_sign", x + s * 4, bank * 18)
			for j in 8: _place("s_rail", s * (9 + 8 * j), 8.86 * bank)

func _muster_yard() -> void:
	_place("gate", 0, 30)
	_place("hall", 0, -19, 0, Vector3(1.56, 1.52, 1.2))
	_place("s_plaza", 0, 1, 0, Vector3(44, 1, 41))
	for s: int in [-1,1]:
		_place("tower", s * 67, 30, 0, U * 1.22)
		_place("tower", s * 67, -30, 0, U * 1.22)
		_place("s_drum", s * 10, -5, 0, U * 1.7)
		_place("s_cart", s * 62, 12, s * .25)
		_place("s_cart", s * 56, 15, s * .33)
		_place("s_urn", s * 8, 21, 0, U * 1.45)
		for i in 5:
			_place("s_palisade", s * (16.9 + 9.76 * i), 30, 0, Vector3(.976, 1, 1))
			_place("s_palisade", s * 67, -19 + 9.5 * i, EAST, Vector3(.95, 1, 1))
			_place("s_target", s * (24 + 7.8 * i), -11, 0, U * 1.16)
			_place("s_flag", s * (21 + 8 * i), 24, 0 if s > 0 else PI, U * 1.2)
		for i in 3:
			_place("house", s * (27 + 14 * i), -23, 0, U * 1.05)
			_place("s_rail", s * (27 + 8 * i), 12)
			_tree("pine", s * 73, -18 + i * 18)
	for i in range(-5,6): _place("s_palisade", i * 11, -33, 0, Vector3(1.1,1,1))

func _zone(side: int, i: int, j: int) -> int:
	if i + j == 0:
		return [[3, 1, 1, 2], [1, 3, 2, 3], [4, 1, 4, 2]][_style][side]
	if _style == 2 and (i == 4 or j == 4) and (i + j) % 3 == 0:
		return 4
	if _style == 1 and i == 2: return 3
	if _style == 0 and (i == 0 or j == 0) and i + j == 3: return 1
	var options: Array = [[0, 0, 0, 1, 2, 2, 3, 4], [0, 0, 0, 1, 2, 2, 3, 3],
			[0, 0, 0, 1, 2, 2, 3, 4]][_style]
	return options[_rng.randi_range(0, options.size() - 1)]

func _perimeter(side: int) -> void:
	_place("gate", 0, GATE)
	_place("tower", GATE, GATE, 0, U * 1.36)
	for s: int in [-1, 1]:
		for i in 38:
			var x := s * (18 + 12 * i)
			if i in [12, 25]:
				_place("tower", x, GATE, 0, Vector3(1.22, 1.19, 1.22))
			else:
				_place("wall", x, GATE)
			# Pine breaks and outlying tea gardens along the curtain wall.
			if i > 3 and i % 2 == 0:
				_tree(TREE[_style], x, _rng.randf_range(477, 496), 1.36)
				_tree(GARDEN[_style], x + 6, _rng.randf_range(484, 505))
				_tree("rock", x + 3, _rng.randf_range(478, 485))
			if i in [7, 18, 31]:
				_place("pavilion", x, 513, 0, U * 1.2)
				_place("house", x + 18, 519, -EAST)
				_tree("bamboo", x + 5, 523)
				_place("s_well", x - 9, 519)
			if i % 2 != 0:
				_tree(TREE[_style], x, 458, 1.08)
		# Tall silhouettes visible from the road before the gatehouse is reached.
		_place("pagoda" if _style != 2 else "tower", s * 28, 446, 0, Vector3(1.37, 1.4 + _style * 0.19, 1.37))
		var banner_angle := (PI if s < 0 else 0.0) + s * .14
		_place("s_flag", s * 7.3, 475, banner_angle, U * 1.53)
		_place("s_urn", s * 6.4, 479, 0, U * 1.55)
		_place("pavilion", s * 28, 492, -s * EAST, U * 1.25)
		_tree(TREE[_style], s * 19, 485, 1.65)
		_tree("rock", s * 15, 485, 1.15)
		_place("s_pond" if _style < 2 else "s_field", s * 20, 506)
		for i in 4:
			# At the south tablet (z=516) the old handrail continued through
			# the last character and its collider. Terminate it at the plinth.
			if s<0 and i==3 and side==0:
				_place("s_rail",s*9.2,513.255,EAST,Vector3(4.51/8.,1.,1.))
			else:
				_place("s_rail", s * 9.2, 491 + 8 * i, EAST)
			_place("s_lamp", s * 8.6, 487 + 8 * i, -s * EAST)
			_place("s_leaves", s * (5.9 + .42 * cos(i)), 489 + 7.8 * i, i * .92)
		for i in 3:
			_tree(TREE[_style], s * (13 + i % 2 * 2), 524 + 13 * i, 1.22)
			_tree(GARDEN[_style], s * 22, 522 + i * 12)
			_tree("shrub", s * 11, 525 + 13 * i, 1.55)
		_place("s_flag", s * 8, 541, banner_angle)
	_place("arch", 0, 534)
	_place("s_road", 0, 510, 0, Vector3(17, 1, 100))

func _avenue(side: int) -> void:
	# Main road spans [36,460] in eight segments, so streaming one block
	# needn't pull in the entire street. The far gate remains visible.
	for i in 8:
		_place("s_road", 0, 62.5 + 53 * i, 0, Vector3(29, 1, 53))
	for s: int in [-1, 1]:
		for i in 26:
			var z := float(45 + i * 15)
			var front := -s * EAST
			var landing:=i in [6,15,22]
			if _photo and i>0 and i%2==0 and not landing:
				_place("s_drain",s*5.76,z+2.64+.24*sin(i+side),0. if s<0 else PI)
			var stagger := sin(i*2.48+s*3.8+side*4.+_style) if _photo else 0.
			z += .53*stagger
			front += .028*stagger
			var activity := (i + side + s + 2) % 7
			# Axial portals need a full-width approach. Keep the civil
			# buildings and the placement RNG identical between LODs.
			var crossing:=i in [0,13,25]
			var fabric:=activity in [0,4] and not crossing
			var tea:=activity in [1,5] and not crossing
			if landing:
				_place("pavilion", s * 21, z, front)
				_tree(GARDEN[_style], s * 14, z)
				_place("s_cart", s * 10.7, z + 4, _rng.randf_range(-0.27, 0.27))
				if _photo:
					_place("s_loading",s*11.33,z-.73,front)
					_place("s_drain",s*5.76,z+4.01,0. if s<0 else PI)
			else:
				var shop := activity != 2
				# At the narrowest pairing leave a gap between projecting roofs.
				var width := (.91-.04*stagger) if _photo and shop else 1.05-.084*stagger
				_place("shop" if shop else "house", s * (_rng.randf_range(20.7, 22.3)+.81*stagger), z,
						front, Vector3(width, _rng.randf_range(0.94, 1.18)+.105*stagger, 1.05))
				if _photo and crossing:
					# Twin stone mouths mark the approach to the arch.
					_place("s_urn",s*13.36,z+(4. if i==25 else -3.05))
				elif _photo and fabric:
					_place("s_dyer",s*(11.93+.27*stagger),z-.89,front)
					_place("s_sign",s*11.07,z+2.48,0. if s>0 else PI)
				elif _photo and tea:
					_place("s_stall",s*12.24,z-1.67,front+.051*stagger)
					_place("s_tea_rest",s*10.18,z+2.21,front-.087*stagger)
				elif i == 25:
					_place("s_urn", s * 13, z + 4)
				elif activity in [0, 1, 4, 5]:
					_place("s_stall", s * (11.7 + .55 * sin(i * 5.)), z, front + .09 * cos(i))
					_place("s_sign", s * 10.3, z + 3, 0. if s > 0 else PI)
				elif activity == 2:
					_place("s_cart", s * 12, z, 0.16 * s)
				else:
					_place("s_flag" if _style == 2 else "s_urn", s * 12, z)
					if _photo:_place("s_court_seat",s*12.89,z-3.17,front)
			var type: String = TREE[_style]
			if _photo and stagger<-.18: type = "pine" if _style==0 else "maple"
			var pit:=z-6.3
			var setback:=14.+.48*stagger
			if _photo and not crossing:
				pit+=1.44 if tea else (1.78 if landing else 1.17*stagger)
				if fabric:setback-=2.18
				if landing:setback-=4.11
			_tree(type, s*setback,pit,.87+.17*stagger)
			if i not in [2, 3, 11, 15, 24] and not (_photo and (landing or crossing or fabric)):
				var offset:=1.15*stagger if _photo else 0.
				_place("s_lamp",s*(8+.37*stagger),z-4+offset,front,U*(1.+.093*stagger))
			_place("s_leaves", s * (9.1 + 1.5 * sin(z)), pit, i * .85)
			if i % 2 == 0: _tree("shrub", s * 14, z - 4)
		_place("s_flag", s * 8, 453, PI if s < 0 else 0.0)
	for z: int in [39, 242, 421]:
		_place("arch", 0, z)
	for z: int in [69, 93, 213, 270, 400, 438]:
		_place("s_swag", 0, z)
		for s: int in [-1, 1]: _place("s_pole", 8 * s, z)

func _courtyards() -> void:
	# Four inward-facing compounds with a narrow lane between each pair.
	var old := _frame
	var garden := _lot.randi_range(0,5)
	for side in 4:
		_frame = old * Transform3D(Basis(Vector3.UP, side * EAST), Vector3.ZERO).translated_local(Vector3(19, 0, -19))
		var east_house := "shop" if _rng.randf() > 0.66 else "house"
		var kind := _lot.randi_range(0,5)
		_frame = _frame.rotated_local(Vector3.UP,_lot.randf_range(-.069,.069))
		if side == garden:
			# Leave one corner open to an old pine grove and a scholar's rock.
			_scrub(0,-7,2.26)
			_place("pavilion", -8, 5, _lot.randf_range(.31,.85), U*1.19)
			_place("s_rail", 8,-4)
		elif kind == 0:
			_place("hall",0,-9,0,Vector3(.93,1.08,.74))
			_residence("house",-10,5,EAST)
		else:
			_residence("house", -7.5, -10,0.)
			_residence(east_house, 7.5, -10,PI if kind == 3 else 0.)
			if kind == 1:
				_place("pavilion",-9,5,.52,U*1.1)
			else:
				_residence("house", -10, 5.7,EAST)
		_place("s_screen", 9, 13)
		_place("s_screen", -9, 13)
		_tree(GARDEN[_style], 9, 6, _lot.randf_range(1.1,2.06))
		_tree("shrub", 11, 4)
		_place("rock",11.5,7.6,_lot.randf()*TAU, U*_lot.randf_range(.57,1.2))
		_place("pine" if _style != 1 else "willow", 12.1,-.9,_lot.randf()*TAU,U*_lot.randf_range(1.06,1.89))
		_place("s_well" if side % 2 else "s_cart", 4, -1)
		_place("s_lamp", -3.5, 11)
		_place("s_plaza", 0, 2, 0, Vector3(19, 1, 21))
	_frame = old

func _residence(kind: String, x: float, z: float, yaw: float) -> void:
	var width := _lot.randf_range(.86,1.04)
	var height := _lot.randf_range(.84,1.35)
	var depth := _lot.randf_range(.84,1.09)
	_place(kind,x+_lot.randf_range(-.57,.57),z+_lot.randf_range(-.58,.58),
			yaw+_lot.randf_range(-.118,.118),Vector3(width,height,depth))

# Cluster crowns at three heights in a vacant lot. Use compact trunk
# footprints so the surrounding paths are still comfortably passable.
func _scrub(x: float, z: float, h: float) -> void:
	var species := "willow" if _style == 1 else "pine"
	_place(species,x-1,z,_lot.randf()*TAU,U*h)
	_place(species,x+3.1,z-3.1,_lot.randf()*TAU,U*h*.67)
	_place(TREE[_style],x-3.4,z-2.7,_lot.randf()*TAU,U*h*.71)
	_place("rock",x+2,z+1.6,_lot.randf()*TAU,U*1.51)
	_place("shrub",x-.4,z+2.7,_lot.randf()*TAU,U*1.9)

func _sanctuary(grand: bool) -> void:
	_place("s_plaza", 0, 0, 0, Vector3(60, 1, 60))
	_place("hall", 0, -17, 0, Vector3(1.45, 1.7 if grand else 1.17, 1.4))
	_place("arch", 0, 27)
	_place("s_urn", 0, 4, 0, U * 1.82)
	for s: int in [-1, 1]:
		# A tower precinct has a scripture pagoda and a lower bell tower.
		# Keep both footprints within the same lots, including collision.
		var scrolls:=grand and (s<0)==(_frame.origin.x>0.)
		var height:=1.24 if scrolls else (1.16 if grand else 1.)
		_place("pagoda" if scrolls else "tower",s*24,-22,0,Vector3(1,height,1))
		_place("hall", s * 23, 2, -s * EAST, U * 0.89)
		_place("pavilion", s * 23, 23)
		_tree(TREE[_style], s * 14, 19, 1.37)
		_tree("rock", s * 17, 21)
		for i in 3:
			_place("s_screen", s * 31, -12 + i * 12, EAST)
			_place("s_lamp", s * 8, -2 + i * 10, -s * EAST)
			_place("s_flag", s * (14 + i * 5), 29)
			_tree("shrub", s * 12, -2 + i * 7)

func _bazaar() -> void:
	_place("s_plaza", 0, 0, 0, Vector3(66, 1, 66))
	for s: int in [-1, 1]:
		var garden := _lot.randi_range(0,3)
		var canopy := _lot.randi_range(0,3)
		for i in 4:
			var x := -24 + 16 * i
			var front := PI if s > 0 else .0
			if not _outer:
				_place("shop", x, s * 26,front)
				_place("house", x, s * 6, PI if s < 0 else .0)
			else:
				if i == garden:
					_scrub(x,s * 27,_lot.randf_range(1.84,2.72))
				else:
					var tilt := EAST if _lot.randf() < .33 else .0
					_residence("shop",x,s*_lot.randf_range(26.4,28.2),front+tilt)
				if i == canopy:
					_place("pavilion", x, s*7.5, _lot.randf_range(.2,.79), U*1.16)
					_place("pine", x+5.9,s*5.2, _lot.randf()*TAU, U*1.82)
				else:
					_residence("house",x,s*_lot.randf_range(6.1,7.5),front+PI)
			_place("s_stall" if i % 2 == 0 else "s_cart", x, s * 18, PI if s > 0 else 0.0)
			_place("s_sign", x + s * 4, s * 18)
			_place("s_lamp", x - 5.4, s * (13.9 if _outer else 11.))
		_tree(TREE[_style], 0, s * 19, _lot.randf_range(1.28,2.26) if _outer else 1.)
		_place("s_well", s * 30, s * 16)

func _gardens() -> void:
	_place("pavilion", 0, 0, 0, U * 1.21)
	for side in 4:
		var old := _frame
		_frame = old * Transform3D(Basis(Vector3.UP, side * EAST), Vector3.ZERO)
		_place("s_pond", 16.5, 3, 0, Vector3(1, 1, .9))
		_place("s_rail", 8, 0, EAST)
		_place("s_rail", 8, 8, EAST)
		_place("s_lamp", 8, 14, EAST)
		_tree("willow", 24, 8, _lot.randf_range(1.55,2.42) if _outer else 1.)
		_tree(GARDEN[_style], 24, 17, _lot.randf_range(1.,1.8) if _outer else 1.)
		_tree("rock", 26, 12)
		_tree("rock", 27, 2, 1.65)
		_tree("shrub", 26, 7)
		if _outer:
			_scrub(31,-7,_lot.randf_range(1.4,2.53))
			_residence("pavilion" if side % 2 else "house",24,25,-EAST*1.5)
		else:
			_place("pavilion" if side % 2 else "house", 24, 25, -EAST * 1.5)
		_frame = old

func _barracks() -> void:
	_place("s_plaza", 0, 0, 0, Vector3(52, 1, 60))
	_place("hall", 0, -18)
	for s: int in [-1, 1]:
		_place("tower", s * 24, -26)
		_place("tower", s * 24, 26)
		_place("s_cart", s * 11, 11)
		for i in 3:
			_place("house", s * 25, -12 + 12 * i, -s * EAST)
			_place("s_flag", s * 17, -13 + 13 * i)
			_tree("pine", s * 31, -13 + 13 * i, _lot.randf_range(1.3,2.24) if _outer else 1.)
			_place("s_screen", s * (6 + i * 12), -34)
			_place("s_rail", s * 14, -11 + 8 * i, EAST)
		_place("s_urn", s * 8, 19)

## Rotating the four plots about their own crossroads preserves each road
## connection. A site seed keeps the courtyards stable across streaming.
func village(style: int, variant: int, put: Callable, seed_value := 0) -> void:
	_style = style
	_emit = put
	_rng.seed = seed_value + 938 * style + variant
	_orient(0, 0)
	_place("s_path", 0, 0, 0, Vector3(7, 1, 128))
	for s: int in [-1, 1]:
		_place("s_path", s * 33.75, 0, EAST, Vector3(7, 1, 60.5))
		_place("s_lamp", s * 4, s * 5)
		_tree(TREE[style], s * 6.8, -s * 5.6, 1.32)
		if variant in [1, 4]:
			_place("arch", 0, s * 56)
		else:
			_place("s_flag" if variant in [0, 5] else "s_lamp", -s * 4.7, s * 52, s * EAST)
	# Each of the six place-name suffixes has a visible trade or civic role.
	var plots: Array = [
		["inn", "yard", "field", "inn"],
		["temple", "grove", "study", "temple"],
		["field", "field", "yard", "field"],
		["yard", "inn", "yard", "yard"],
		["study", "grove", "study", "yard"],
		["market", "market", "inn", "market"]
	][variant]
	var first := _rng.randi_range(0, 3)
	for i in 4:
		var quarter := Basis(Vector3.UP, (i + first) * EAST)
		_frame = Transform3D(quarter, quarter * Vector3(_rng.randf_range(29, 35), 0, -_rng.randf_range(31, 35)))
		match plots[i]:
			"inn":
				_place("shop", -10, -9, 0, U * 1.35)
				_place("house", 10, -9)
				_place("s_sign", -13, 0)
				_place("s_stall", -6, 1)
				_place("s_cart", -14, 9, -0.3)
				_place("s_cart", -10, 9, -0.23)
				_place("s_screen", 9, 14)
				_place("pavilion", 10, 6)
			"temple":
				_place("hall", 0, -8)
				_place("pagoda", 14, 11, 0, U * 0.68)
				_place("s_urn", 0, 5, 0, U * 1.43)
				_place("s_lamp", -6, 6)
				_place("s_lamp", 6, 6)
				_place("s_plaza", 0, 4, 0, Vector3(28, 1, 24))
				_place("arch", 0, 17, 0, U * 0.72)
			"field":
				_place("s_field", -11, -5)
				_place("s_field", 4, -5)
				_place("house", 5, 14, PI)
				_place("s_cart", -4, 12, -0.6)
				_place("s_rail", -13, 8)
				_place("s_rail", -5, 8)
				_tree("bamboo", 14, -9)
			"yard":
				_place("house", -8, -11)
				_place("house", 7, -11)
				_place("house", 13, 7, -EAST)
				_place("s_screen", -10, 15)
				_place("s_lamp", -5, 14)
				_place("s_cart", 4, 9)
				_tree(GARDEN[style], -9, 1)
			"study", "grove":
				_place("pavilion", -9, 8)
				_place("s_pond", 7, 7)
				_place("s_rail", -1, 7, EAST)
				_tree("willow", 15, 10)
				_tree("rock", 16, 8)
				if plots[i] == "study":
					_place("hall", 0, -11, 0, U * 0.83)
				else:
					for j in 5:
						_tree("bamboo", -13 + j * 6, _rng.randf_range(-14, -9))
			"market":
				_place("shop", -8, -9)
				_place("shop", 8, -9)
				_place("s_sign", -12, 3)
				_place("s_cart", 6, 11)
				for j in 4:
					_place("s_stall", -9 + j * 6, 2)
					_place("s_lamp", -6 + j * 6, 3)
		_place("s_well", -16, 18.5)
		_tree(TREE[style], 18, -18)
		_tree(GARDEN[style], -18, -18)
		_tree("rock", 19, -15)
		_tree("shrub", 17, -13)
		_tree("shrub", -17, 13)
	_emit = Callable()
