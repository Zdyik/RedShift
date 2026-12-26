extends RefCounted
## One surface per prototype, shared by all instances in a streamed cell.
## Forks are deterministic at all three LODs, including the tree's lean.
const Sprays := preload("res://worlds/jing/flora_sprays.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const BARK := Color("60473a")
const GOLDEN := 2.39996323

var _cache := {}
var _material: ShaderMaterial
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _col := PackedColorArray()
var _uv := PackedVector2Array()
var _meta := PackedVector2Array()
var _indices := PackedInt32Array()
var _lod: int
var _style: int
var _photo := false

func set_photo(enabled: bool) -> void:
	if enabled == _photo: return
	_photo = enabled
	_material = null
	_cache.clear()

func mesh(kind: String, style: int, lod: int) -> Mesh:
	_lod = clampi(lod,0,2)
	_style = posmod(style,3)
	var key := StringName("%s_%d_%d" % [kind,_style,_lod])
	if _cache.has(key):
		return _cache[key]
	if not _material:
		_material = ShaderMaterial.new()
		if _photo:
			_material.shader = preload("flora_photo.gdshader")
			_material.set_shader_parameter("bark",preload("res://assets/botanical/bark_willow_diff_1k.jpg"))
			_material.set_shader_parameter("bark_n",preload("res://assets/surfaces/bark_willow_nor_gl_1k.jpg"))
			_material.set_shader_parameter("bark_r",preload("res://assets/surfaces/bark_willow_rough_1k.jpg"))
			_material.set_shader_parameter("stone",preload("materials/mossy_rock_diff_1k.jpg"))
			_material.set_shader_parameter("stone_n",preload("materials/mossy_rock_nor_gl_1k.jpg"))
			_material.set_shader_parameter("needles",preload("materials/forest/pine_tree_01_twig_diff_1k.jpg"))
			_material.set_shader_parameter("needles_a",preload("materials/forest/pine_tree_01_twig_alpha_1k.jpg"))
			_material.set_shader_parameter("needles_n",preload("materials/forest/pine_tree_01_twig_nor_gl_1k.jpg"))
			_material.set_shader_parameter("leaflet",preload("materials/forest/tree_small_02_leaves_diff_1k.jpg"))
			_material.set_shader_parameter("leaflet_a",preload("materials/forest/tree_small_02_leaves_alpha_1k.jpg"))
			_material.set_shader_parameter("leaflet_n",preload("materials/forest/tree_small_02_leaves_nor_gl_1k.jpg"))
		else:
			_material.shader = preload("res://worlds/jing/flora.gdshader")
		_material.set_shader_parameter("sprays",Sprays.new().build(_photo))
	match kind:
		"pine": _tree(Sprays.PINE)
		"maple": _tree(Sprays.MAPLE)
		"blossom": _tree(Sprays.BLOSSOM)
		"willow": _tree(Sprays.WILLOW)
		"bamboo": _bamboo()
		"grass": _meadow(false)
		"reeds": _meadow(true)
		"rock": _stone()
		"shrub": _shrub()
		_:
			push_error("Unknown Jing flora: %s" % kind)
			return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = _n
	arrays[Mesh.ARRAY_COLOR] = _col
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_TEX_UV2] = _meta
	arrays[Mesh.ARRAY_INDEX] = _indices
	var result := ArrayMesh.new()
	result.resource_name = key
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	result.surface_set_material(0,_material)
	_cache[key] = result
	_v.clear()
	_n.clear()
	_col.clear()
	_uv.clear()
	_meta.clear()
	_indices.clear()
	return result

func _point(p: Vector3, n: Vector3, tint: Color, uv: Vector2, mode: float, sway := 0.) -> void:
	_v.append(p)
	_n.append(n.normalized())
	_col.append(tint)
	_uv.append(uv)
	_meta.append(Vector2(mode,sway))

func _join(k: int, stride: int) -> void:
	_indices.append_array(PackedInt32Array([
		k,k+stride,k+1,k+1,k+stride,k+stride+1
	]))

func _radial(a: float) -> Vector3:
	return Vector3(cos(a),0,sin(a))

# Build a single tapered, continuous tube through all the crooks in a limb.
func _stem(path: PackedVector3Array, r0: float, r1: float, sides: int, tint := BARK, mode := 0.) -> void:
	var axis := (path[1]-path[0]).normalized()
	var side := axis.cross(Y if absf(axis.y)<.8 else X).normalized()
	var along := 0.
	for j in path.size():
		var f := j/float(path.size()-1)
		if j > 0:
			along += path[j].distance_to(path[j-1])
		axis = (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
		side = side.slide(axis).normalized()
		var across := axis.cross(side)
		var radius := lerpf(r0,r1,f)
		if j == 0 and r0 > .21:
			radius *= 1.38
		var tone := tint.darkened(.19*(1.-f))
		for i in sides+1:
			var a := TAU*i/sides
			var n := side*cos(a)+across*sin(a)
			var p := path[j]+n*radius*(1.0+.072*cos(5.*a+j))
			if j+1 < path.size() and i < sides:
				_join(_v.size(),sides+1)
			var wrap := a*r0
			if _photo and mode == 0.:
				# Whole rotations of the photograph meet at the seam.
				wrap = a/TAU*maxf(1.,roundf(r0*TAU*1.17))
			_point(p,n,tone,Vector2(wrap,along),mode)

func _card(tile: int, root: Vector3, branch: Vector3, half_span: Vector3,
		tint: Color, sway := 1., base_sway := 0.) -> void:
	var uv := Vector2(tile % 4, tile >> 2)
	var down := tile == Sprays.WILLOW
	var lower := 0.003 if down else .997
	var upper := 1.-lower
	var side := half_span.normalized()
	var n := (Y*.83+branch.normalized()*.39).normalized()
	if _photo:
		n = (Y*.65+branch.normalized()*.75).normalized()
	var dark := tint.darkened(.37 if tile == Sprays.TURF else .19)
	if _photo and down and _lod<2:
		var twist := 1.17*sin(root.x*7.41+root.z*2.89)
		var along := branch.normalized()
		var count := 4 if _lod==0 else 2
		for j in count+1:
			var f := float(j)/count
			var p := root+branch*f+(side*twist+Y.cross(side)*.86)*(.17*sin(PI*f)+.06*sin(2.*PI*f))
			var span := half_span.rotated(along,twist*f)
			if j<count: _join(_v.size(),2)
			for x: float in [-1.,1.]:
				_point(p+span*x,n+side*x*.37,dark.lerp(tint,f),uv+Vector2(.5+x*.496,.003+.994*f),
						3.,lerpf(base_sway,sway,f))
		return
	_join(_v.size(),2)
	if _photo and tile in [Sprays.PINE,Sprays.MAPLE,Sprays.BLOSSOM,Sprays.LEAF]:
		# Roll the tips independently of the join at the twig. A little
		# twist keeps long shoots from vanishing in the edge-on view.
		var twist := sin(branch.x*14.6+branch.z*7.2+root.y*4.)
		var front := half_span.rotated(branch.normalized(),.66*twist)
		var skew := branch*(.165*twist)
		var base := half_span*.83
		_point(root-base,n-side*.46,dark,uv+Vector2(.003,lower),3.,base_sway)
		_point(root+base,n+side*.46,dark,uv+Vector2(.997,lower),3.,base_sway)
		_point(root+branch-front-skew,n-side*.33,tint,uv+Vector2(.003,upper),3.,sway)
		_point(root+branch+front+skew,n+side*.33,tint,uv+Vector2(.997,upper),3.,sway)
		return
	_point(root-half_span,n-side*.34,dark,uv+Vector2(.003,lower),3.,base_sway)
	_point(root+half_span,n+side*.34,dark,uv+Vector2(.997,lower),3.,base_sway)
	_point(root+branch-half_span,n-side*.34,tint,uv+Vector2(.003,upper),3.,sway)
	_point(root+branch+half_span,n+side*.34,tint,uv+Vector2(.997,upper),3.,sway)

func _tree(tile: int) -> void:
	if _photo:
		_woodland(tile)
		return
	var pine := tile == Sprays.PINE
	var willow := tile == Sprays.WILLOW
	var h := 9.6 if pine else (7.4 if willow else (5.35 if tile==Sprays.BLOSSOM else 6.15))
	var colour: Color
	match tile:
		Sprays.PINE: colour = [Color("467660"),Color("38685c"),Color("5d794b")][_style]
		Sprays.MAPLE: colour = [Color("e65422"),Color("edae33"),Color("ca3322")][_style]
		Sprays.WILLOW: colour = [Color("84a451"),Color("6a9c60"),Color("90a944")][_style]
		_: colour = [Color("ffc1bd"),Color("f8dbd0"),Color("f490a4")][_style]
	var seed := _style*2.13+.36+tile*1.58
	var lean := _radial(seed)*(1.48 if pine else .74)
	var turn := Y.cross(lean)
	var path := PackedVector3Array([
		-Y*.58,Y*h*.13+lean*.16,Y*h*.28+lean*.73+turn*.18,
		Y*h*.43+lean*.49+turn*.44,Y*h*.58+lean*1.15+turn*.35,
		Y*h*.78+lean*1.4-turn*.19,Y*h*.95+lean
	])
	var trunk_width := .37 if pine or willow else .277
	if _lod == 2:
		_stem([path[0],path[2],path[4],path[6]],trunk_width,.09,3)
	else:
		_stem(path,trunk_width,.063,11 if _lod==0 else 4)
	if _lod == 0:
		for i in 7:
			var d := _radial(i*GOLDEN+seed)
			_stem([path[1]*.64,d*.37+Y*.16,d*(.8+.34*sin(7.*i))-Y*.13],.157,.045,5)
	# Alternating limbs trail off into horizontal clouds on the pines.
	for i in 8:
		var t := i/7.
		var angle := seed+i*GOLDEN+.37*sin(i*4.+seed)
		var d := _radial(angle)
		var side := Y.cross(d)
		var section := 2.+3.8*t
		var start := path[int(section)].lerp(path[int(section)+1],fmod(section,1.))
		var reach := (3.04 if pine else 2.52)*(1.-.48*t)*(1.+.16*sin(i*3.3+seed))
		var bend := start + (d*.56+side*.11)*reach + Y*(.28 if pine else .88)
		var end := start + d*reach + Y*(.57 if pine else 1.19)
		if i == 7:
			end = path[6]
		elif _lod < 2:
			if _lod == 0:
				var joint := bend.lerp(end,.52)+Y*(.22*sin(angle*4.))+side*.16
				_stem([start,bend,joint,end],.143-.061*t,.033,6)
			else:
				_stem([start,bend,end],.143-.061*t,.033,3)
		var tint := colour.darkened(.18*(1.-t)).lightened(.06*sin(angle*3.))
		var extent := 1.47+.25*cos(i*4.6+seed)
		if pine:
			extent *= 1.23-.36*t
		var center := end
		if _lod == 2:
			center = end.lerp(start,.35)
			extent *= 1.34
		elif _lod == 1:
			center = end.lerp(start,.16)
			extent *= 1.23
		_cloud(tile,center,extent,angle,tint)
		if _lod == 0 and i < 7:
			for sign_side in [-1.,1.]:
				var tip: Vector3 = bend+side*sign_side*extent*.57+d*.36+Y*(.45+.21*cos(angle*3.))
				_stem([bend,tip],.068,.018,4)
				_cloud(tile,tip,extent*.68,angle+sign_side,tint.darkened(.08),true)
		if willow and i < 7:
			var veils := 8 if _lod==0 else (2 if _lod==1 else 1)
			for k in veils:
				var bearing := _radial(angle+.47*(k-.5*(veils-1)))
				var q := end+bearing*.89+Y*.31
				var fall := minf(q.y-.46,3.55+sin(i*3.+k+seed))
				_card(Sprays.WILLOW,q,bearing*.23-Y*fall,Y.cross(bearing)*(.31 if _lod==0 else .97),tint.darkened(.13*sin(k)),2.8,.33)

# Curved terminal shoot. Each strip follows a single sprig on the source atlas.
# Keep the root of each UV band on the petiole, including the tilted pine tip.
func _shoot(pine: bool, root: Vector3, shoot: Vector3, wing: Vector3, tint: Color, twist: float) -> void:
	var axis := shoot.normalized()
	var across := wing.slide(axis).normalized()
	var normal := across.cross(axis)
	if normal.y < 0.: normal = -normal
	var segments := 2 if _lod == 0 else 1
	for i in segments+1:
		var f := i/float(segments)
		var p := root+shoot*f+normal*shoot.length()*.108*sin(PI*f)
		var side := across.rotated(axis,twist*(f-.42))
		var n := (Y*.71+normal.rotated(axis,twist*(f-.42))*.59+axis*(f-.23)*.42).normalized()
		var u := lerpf(.135,.129,f) if pine else .694
		var w := (minf(.104,.049+.118*f)-.022*f*f) if pine else .139
		var v := lerpf(.443,.042,f) if pine else lerpf(.629,.042,f)
		if i < segments: _join(_v.size(),2)
		for sign_x: float in [-1.,1.]:
			var reach := w*shoot.length()/(.401 if pine else .587)
			_point(p+side*sign_x*reach,n+side*sign_x*.29,tint.darkened(.23*(1.-f)),
					Vector2(u+w*sign_x,v),4. if pine else 5.,.11+.82*f)

# A leader, secondary crooks and outward-growing terminals. Branches at all
# distances use the same anchor points. Only the finer forks are culled.
func _woodland(tile: int) -> void:
	var pine := tile == Sprays.PINE
	var willow := tile == Sprays.WILLOW
	var bloom := tile == Sprays.BLOSSOM
	var spray := Sprays.LEAF if willow else tile
	var seed := _style*2.13+.36+tile*1.58
	var h := (10.4 if pine else (7.65 if willow else (5.4 if bloom else 6.28)))*(1.+.11*sin(seed))
	var w := .307 if pine or willow else .238
	var green: Color
	match tile:
		Sprays.PINE: green = [Color("405133"),Color("343f28"),Color("58613b")][_style]
		Sprays.MAPLE: green = [Color("7d522e"),Color("79612c"),Color("723e28")][_style]
		Sprays.WILLOW: green = [Color("556332"),Color("515f30"),Color("626536")][_style]
		_: green = [Color("a08478"),Color("b09e89"),Color("987875")][_style]
	var axis := _radial(seed)
	var side := Y.cross(axis)
	var trunk := PackedVector3Array()
	for j in 10:
		var f := j/9.
		var sway := (1.24 if pine else .52)*f + .26*sin(10.*f)*f
		var curl := side*(.18*sin(seed+f*8.)+.08*sin(17.*f))*f
		trunk.append(Y*(f*(h+.52)-.52)+axis*sway+curl)
	if _lod==2:
		_stem([trunk[0],trunk[3],trunk[6],trunk[9]],w,.055,3)
	elif _lod==1:
		_stem([trunk[0],trunk[2],trunk[4],trunk[6],trunk[8],trunk[9]],w,.055,4)
	else:
		_stem(trunk,w,.054,14)
	if _lod==0:
		for j in 8:
			var d := _radial(seed+j*GOLDEN)
			var lateral := Y.cross(d)*sin(seed*4.+j)
			var knee := d*(.39+.14*cos(j))+Y*.32+lateral*.076
			var toe := d*.81+Y*.21-lateral*.19
			_stem([trunk[1]+Y*(.31+.24*sin(j)),knee,toe,d*(1.09+.25*sin(j))-Y*.17],.147,.019,5)
			if j%2==0: _stem([knee,toe+lateral*.41,d*1.26+lateral*.26-Y*.09],.064,.013,3)
		# Broken branches and old collars where the trunk has shed lower limbs.
		for j in 5:
			var u := 1.23+j*.45
			var pos := trunk[int(u)].lerp(trunk[int(u)+1],fposmod(u,1.))
			var out := _radial(seed+GOLDEN*j)
			var knot := pos+out*w*.93+Y*.10
			var remnant := knot+out*(.12+.16*cos(j*2.1)) + Y*(.08+.074*sin(j+seed))
			_stem([pos,knot,remnant],.102,.033,5)
	for j in 9:
		var t := j/8.
		var phase := seed+j*GOLDEN+.33*sin(7.*j+seed)
		var d := _radial(phase)
		var arm := Y.cross(d)
		var along := 3.17+5.5*t
		var base := trunk[int(along)].lerp(trunk[int(along)+1],fposmod(along,1.))
		var reach := (3.49 if pine else 2.76)*(1.-.62*t)*(1.+.17*sin(3.7*j+seed))
		var climb := (.19 if pine else 1.15) + .28*sin(j*2.4+seed)
		var fork := base+d*reach*.47+arm*.38*sin(j+seed)+Y*(climb*.54+.25*sin(phase*3.1))
		var end := base+d*reach+Y*climb
		if j==8:
			end = trunk[9]+Y*.08
			fork = base.lerp(end,.53)
		if _lod==0:
			var joint := fork.lerp(end,.55)+arm*.17+Y*(.23*sin(phase))
			_stem([base,fork,joint,end],.124-.071*t,.027,5)
		elif _lod==1:
			_stem([base,fork,end],.118-.064*t,.021,3)
		var scale := (1.25+.21*sin(phase*3.))*(1.15-.22*t)
		var tone := green.darkened(.16*(1.-t))
		if _lod==2:
			# Oblique sprays keep the upper silhouette visible from
			# the air. Their long axes all slope away from the trunk.
			var anchor := end.lerp(base,.33)-Y*.58
			var distant := 3 if (j%3==1 and not willow) else 2
			for k in distant:
				var ray := _radial(phase+k*TAU/distant+sin(phase+k)*.43)
				var rise := (.91 if pine else 1.34)+.39*sin(2.48*j+k+seed)
				_card(spray,anchor,(ray*1.42+Y*rise)*scale,(Y.cross(ray)+Y*.37*cos(phase+k))*scale*1.28,tone)
		else:
			var count := 5 if _lod==0 else 3
			for k in count:
				var s := -1. if k%2 else 1.
				var u := k/float(count)
				var v := d.lerp(arm*s,.21+.83*u).normalized()
				var root := end.lerp(fork,u)
				var tip := root+(v*(.34+.66*u)+Y*(.20+.34*sin(3.1*k+phase)))*scale
				var centre := tip
				if _lod==0:
					_stem([root,tip],.035,.009,3)
				else:
					centre = centre.lerp(base,.14)
				var size := scale*(.8-.19*u) if _lod==0 else scale*1.25
				var colour := tone.darkened(.18*cos(k+phase))
				if tile==Sprays.MAPLE:
					colour = colour.lerp(Color("926828"),.15+.14*cos(j*2.14+k))
				var leaves := 7 if _lod==0 else (2 if k==2 else 3)
				for l in leaves:
					var a := phase+l*GOLDEN+k*.73+.33*sin(phase*7.+l*3.+k)
					var dir := _radial(a)
					var height := (.18 if pine else .41)+(.45 if pine else .75)*sin(a*1.63+seed+k)
					var point := (dir*(.89+.14*cos(a*2.))+v*.28+Y*height)*size
					var wing := (Y.cross(dir)+Y*.67*sin(a+.74*k))*size*(.61 if _lod==0 else .94)
					var hue := colour.darkened(.083-.142*height+.054*sin(a*5.))
					if _lod==0 and (l==1 or l==4 or (pine and l%3!=0)):
						var shoot := point.normalized()*clampf(point.length(),.37,.69)
						var collar := centre+point*.40
						_stem([centre,collar],.018,.006,3)
						_shoot(pine,collar,shoot,wing,hue,cos(a*3.21))
						_shoot(pine,collar+shoot*.26,shoot.rotated(Y,.92)*.74,wing.rotated(Y,.92),hue,-.79)
						if pine:
							_shoot(true,collar+shoot*.19,shoot.rotated(Y,-.84)*.83,wing.rotated(Y,-.84),hue,.63)
					elif _lod==0 and not bloom and not pine and l%3!=0:
						_shoot(false,centre,point*.84,wing,hue,.91*sin(a))
					else:
						_card(spray,centre,point,wing*(.76 if _lod==0 else .94),hue,.92,.11)
		if willow and j<8:
			var count := 11 if _lod==0 else (4 if _lod==1 else 1)
			for k in count:
				var a := phase+.33*(k-.5*(count-1))
				var dir := _radial(a)
				var p := end+dir*(.82+.18*sin(k))+Y*.22
				var fall := minf(p.y-.39,3.52+1.07*sin(j*3.+k+seed))
				_card(Sprays.WILLOW,p,dir*.36-Y*fall,Y.cross(dir)*(.31 if _lod==0 else .84),tone.darkened(.13*sin(k)),2.5,.31)

func _cloud(tile: int, center: Vector3, extent: float, seed: float, tint: Color, small := false) -> void:
	var pine := tile == Sprays.PINE
	var card_tile := Sprays.LEAF if tile == Sprays.WILLOW else tile
	var depth := .58 if pine else .86
	if _lod == 2:
		var width := _radial(seed)*extent*1.15
		_card(card_tile,center-Y*depth*.69,Y*depth*2.,width,tint)
		if tile != Sprays.WILLOW:
			_card(card_tile,center-Y*depth*.52,Y*depth*1.76,Y.cross(width),tint)
		return
	var count := (10 if small else 26) if _lod==0 else 8
	for j in count:
		var d := _radial(seed+j*GOLDEN)
		var t := j/float(count)
		var radius := extent*(1.08-.45*t+.18*sin(j*4.4+seed))
		var rise := depth*(1.65*t+.36*sin(2.*j+seed)-.47)
		var root := center-Y*depth*.23
		var tip := center+d*radius+Y*rise
		var width := extent*(.45 if _lod==0 else .75)
		var tilt := .49*cos(seed+2.17*j)
		var tone := tint.lightened(.127*t).darkened(.087*(1.-sin(3.*j+seed)))
		if _lod == 0:
			root = root.lerp(tip,.12)
		_card(card_tile,root,tip-root,(Y.cross(d)+Y*tilt)*width,tone,.77,.16)

func _shrub() -> void:
	var tint: Color = [Color("748a46"),Color("739558"),Color("7d974c")][_style]
	if _photo:
		tint = tint.lerp(Color("4b542d"),.59)
		for i in (12 if _lod==0 else 6):
			var direction := _radial(_style+i*GOLDEN)
			var fork := direction*(.21+.15*sin(i*3.24)) + Y*(.13+.075*cos(i))
			if _lod==0: _stem([-Y*.11,fork],.016,.007,3)
			for j in (3 if _lod==0 else 2):
				var ray := direction.rotated(Y,.91*j-.8)
				_shoot(false,fork,ray*(.34+.09*cos(j+i))+Y*(.31+.23*sin(i+2.*j)),Y.cross(ray),tint,1.42*sin(j+i))
		return
	_cloud(Sprays.LEAF,Y*.14,.83,_style,tint)
	if _lod == 0 and _style != 1:
		for i in 7:
			var d := _radial(i*GOLDEN)
			_card(Sprays.BLOSSOM,Y*.34+d*.37,d*.19+Y*(.35+.19*sin(i)),Y.cross(d)*.13,Color("ffdfbc"))

func _meadow(reeds: bool) -> void:
	var hue: Color = [Color("9cad5f"),Color("819d57"),Color("c0b360")][_style]
	if _photo: hue = [Color("73784a"),Color("596a3d"),Color("897644")][_style]
	var count := 8 if _lod == 0 else (4 if _lod == 1 else 2)
	var h := 1.24 if reeds else .51
	if _photo and _lod==0:
		# Rolled living and dry blades fill gaps between the seed heads.
		for i in 11:
			var radial := _radial(_style+GOLDEN*i)
			var foot := radial*(.21+.103*sin(2.5*i))-Y*.074
			var side := Y.cross(radial)*(.008+.004*cos(i))
			var c := hue.lerp(Color("99753c"),.77 if i%5==0 else .08)
			var top := foot+Y*h*(.67+.35*sin(i+_style))+radial*(.33+.18*cos(2.2*i))
			var elbow := foot.lerp(top,.57)+Y*h*.28-radial*.12
			var k := _v.size()
			_join(k,2)
			_point(foot-side,Y,c.darkened(.43),Vector2.ZERO,1.)
			_point(foot+side,Y,c.darkened(.43),Vector2.ZERO,1.)
			_point(elbow-side,Y+radial,c,Vector2(.4,.25),1.,.22)
			_point(elbow+side,Y-radial,c,Vector2(.6,.25),1.,.22)
			_point(top,Y,c,Vector2(.5,.5),1.,.69)
			_indices.append_array(PackedInt32Array([k+2,k+4,k+3]))
	for i in count:
		var d := _radial(i*GOLDEN + _style)
		var height := h*(1.+.21*cos(i*4.21+_style))
		var root := d*.23-Y*.095
		_card(Sprays.TURF,root,Y*height+d*.22,Y.cross(d)*.47,hue,1.29 if reeds else .57)
		if reeds and i%2==0 and _lod<2:
			var base := root*.84
			var top := base+Y*height*1.17+d*.18
			_stem([base,top],.01,.005,3,Color("a39159"),1.)
			_card(Sprays.PLUME,top,Y*.39+d*.11,Y.cross(d)*.111,Color("ffe6af"),1.36)

func _bamboo() -> void:
	var count := 6 if _lod != 2 else 4
	for i in count:
		var d := _radial(i*GOLDEN+_style*1.4)
		var base := d*(.19+.14*i)-Y*.35
		var h := 6.52+1.17*cos(i*1.8+_style*.6)
		var top := base+Y*h+d*(.4+.45*sin(6.47*i))
		var tint := Color("608150").lightened(.09*cos(i))
		_stem([base,top],.068,.029,8 if _lod==0 else 3,tint,1.)
		var sprays := 16 if _lod==0 else (10 if _lod==1 else 3)
		for j in sprays:
			var v := _radial(i+GOLDEN*j)
			var start := base.lerp(top,1.-j*.61/sprays)
			var extent := 1.28+.35*sin(i+j)
			var reach := v*extent+Y*(.42+.34*cos(3.3*j))
			if _lod==0:
				_stem([start,start+reach*.46],.012,.007,3,tint,1.)
			var side := Y.cross(v)+Y*.37
			_card(Sprays.BAMBOO,start,reach,side*(.58 if _lod==0 else .83),tint.lightened(.11),1.21)

func _stone() -> void:
	var shade: Color = [Color("797c76"),Color("8e8a7b"),Color("695e57")][_style]
	var sides := 11 if _lod == 0 else (6 if _lod==1 else 4)
	var rings := 8 if _lod == 0 else (5 if _lod==1 else 3)
	var count := 5 if _lod == 0 else (3 if _lod==1 else 2)
	for i in count:
		var tilt := _radial(_style*3.16)
		var base := _radial(i*GOLDEN+_style)*(.0 if i==0 else 1.05)
		var width := 1.32/(1.+.57*i)
		var height := 3.6/(1.+.34*i)
		for j in rings+1:
			var t := float(j)/rings
			var center := base+Y*(t*height-.58)+tilt*(.71*t-.24*sin(t*6.))
			var span := width*(1.04-.23*t+.12*sin(17.*t+_style+i))
			if j==rings:
				span = .0
			var tone := shade.darkened(.36*(1.-t))
			for k in sides+1:
				var dir := _radial(k*TAU/sides)
				var rough := sin(dir.x*4.81+dir.z*8.3+i+_style+.26*j)
				var p := center+(dir+Y*(.13*rough-.13*dir.z))*span*(1.+.25*rough)
				var n := Y if j==rings else dir+Y*(.13+.18*sin(t*19.)+.28*t)
				if j < rings and k < sides:
					_join(_v.size(),sides+1)
				_point(p,n,tone.lightened(.065*rough),Vector2.ZERO,2.)
