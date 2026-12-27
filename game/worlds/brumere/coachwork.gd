extends RefCounted
## Shared coachbuilder's patterns. Coordinates stay in metres so leather
## grain, satin creases and rolled edges keep their scale on both cabs.
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const PITCH := .155
const TUFT := .084

static func _surface(points: PackedVector3Array, normals: PackedVector3Array, colours: PackedColorArray,
		width: int, height: int, inward := false) -> ArrayMesh:
	var index := PackedInt32Array()
	for j in height-1:
		for i in width-1:
			var k := i+j*width
			# A turned knob ends at a point. Skip the collapsed half of
			# the final quad instead of drawing a ring of zero-area faces.
			index.append_array(PackedInt32Array([k,k+1,k+width]))
			if j<height-2 or points[k+width]!=points[k+width+1]:
				index.append_array(PackedInt32Array([k+1,k+1+width,k+width]))
	if inward: index.reverse()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func button(i: int, side: float) -> Vector3:
	# Match exact grid samples under each tack.
	return _cushion(float(i-3.5)/4.,side*.35)

static func _cushion(u: float, v: float) -> Vector3:
	var x := u*(PITCH*4.-.035*pow(smoothstep(.71,1.,absf(v)),2))
	var z := v*(.24-.031*pow(smoothstep(.91,1.,absf(u)),2))
	var pitch := x/PITCH
	var channel := pitch-roundf(pitch)
	var dx := (.5-absf(channel))*PITCH
	var dz := absf(z)-TUFT
	var pinch := exp(-sq(dx/.030)-sq(dz/.032))
	var seam := exp(-sq(channel/.086))
	var sag := exp(-sq((x-.22)/.215)-sq(z/.173))
	var edge := maxf(smoothstep(.91,1.,absf(u)),smoothstep(.73,1.,absf(v)))
	var y := .077-.023*pinch-.014*seam-.017*sag-.012*cos(TAU*channel)
	y += .0017*sin(46.*x+19.*z)+pinch*.0023*cos(dx*306.+dz*179.)
	return Vector3(x,lerpf(y,.006,edge),z)

static func sq(a: float) -> float:
	return a*a

static func cushion() -> ArrayMesh:
	# One continuous skin, drawn down at button holes. Each cell is a
	# connected quad. A passenger cannot see through gaps between bolsters.
	const W := 97
	const H := 41
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for j in H:
		for i in W:
			var p := _cushion(i/48.-1.,j/20.-1.)
			points.append(p)
			var tint := .42+.57*smoothstep(.04,.081,p.y)
			colours.append(Color(tint,tint,tint))
	for j in H:
		for i in W:
			var du := points[j*W+mini(W-1,i+1)]-points[j*W+maxi(0,i-1)]
			var dv := points[mini(j+1,H-1)*W+i]-points[maxi(0,j-1)*W+i]
			normals.append(dv.cross(du).normalized())
	return _surface(points,normals,colours,W,H)

# Sweep a cross-section around the Y axis. The underside of the steering
# wheel has small scalloped finger rests, worn lighter around the belly.
static func turn(profile: PackedVector2Array, sides: int, grip := false) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var closed := profile[0]==profile[-1]
	for j in profile.size():
		var a := profile[j-1 if j else (profile.size()-2 if closed else 0)]
		var b := profile[j+1 if j<profile.size()-1 else (1 if closed else j)]
		var slope := (b-a).normalized()
		var p := profile[j]
		for i in sides+1:
			var theta := TAU*i/sides
			var radial := Vector3(cos(theta),0,-sin(theta))
			var normal := radial*slope.y-Y*slope.x
			var q := radial*p.x+Y*p.y
			var tint := 1.
			if grip:
				var under := smoothstep(.002,.019,-p.y)
				q.y += under*(.0017+.0017*sin(theta*32.))
				normal -= Y.cross(radial)*(.277*cos(theta*32.)*under*normal.y)
				tint = .76+.14*cos(2.*theta)+.09*cos(7.*theta)
			points.append(q)
			normals.append(normal.normalized())
			colours.append(Color(tint,tint,tint))
	# Profiles run from bottom to top on the outside, opposite to the
	# cushion grid. Reverse the order for Godot's clockwise front faces.
	return _surface(points,normals,colours,sides+1,profile.size(),true)

# Stamped repair cleat, local +Z out. Its ends are shouldered where the
# rivets are set, with a narrow hammer bevel along the perimeter.
static func cleat() -> ArrayMesh:
	var shape := PackedVector2Array([
		Vector2(-.158,-.031),Vector2(-.122,-.034),Vector2(-.094,-.055),
		Vector2(.095,-.054),Vector2(.119,-.034),Vector2(.157,-.033),
		Vector2(.157,.032),Vector2(.12,.036),Vector2(.092,.055),
		Vector2(-.091,.057),Vector2(-.121,.034),Vector2(-.158,.031)])
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for level in 3:
		for i in shape.size()+1:
			var q := shape[i%shape.size()]
			var u := (shape[(i+1)%shape.size()]-shape[(i-1)%shape.size()]).normalized()
			var normal := Vector3(u.y,-u.x,0.)
			verts.append(Vector3(q.x,q.y,[-.011,.004,.008][level])-normal*(.006 if level==2 else 0.))
			normals.append([normal,(normal+Z*.54).normalized(),Z][level])
	var index := PackedInt32Array()
	var n := shape.size()+1
	for j in 2:
		for i in shape.size():
			var k := j*n+i
			index.append_array(PackedInt32Array([k,k+n,k+1,k+1,k+n,k+n+1]))
	verts.append(Z*.008)
	normals.append(Z)
	for i in shape.size():
		index.append_array(PackedInt32Array([verts.size()-1,2*n+i+1,2*n+i]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# Short-radius cast copper elbow between the boiler and the valve spindle.
# The collars are part of the swept profile instead of crossing pipe ends.
static func manifold() -> ArrayMesh:
	const SIDES := 18
	var path := [
		Vector4(.552,1.617,0,.065),Vector4(.552,1.641,0,.065),
		Vector4(.552,1.651,0,.05),Vector4(.552,1.747,0,.048),
		Vector4(.552,1.751,0,.058),Vector4(.552,1.763,0,.061),
		Vector4(.552,1.77,0,.052),Vector4(.552,1.813,0,.071),
		Vector4(.552,1.849,0,.073),Vector4(.552,1.907,0,.051),
		Vector4(.552,1.918,0,.058),Vector4(.552,1.93,0,.058)]
	for i in 11:
		var a := PI*i/20.
		path.append(Vector4(.444+.108*cos(a),1.935+.108*sin(a),a,.048))
	for pair: Vector2 in [Vector2(.436,.057),Vector2(.427,.057),Vector2(.421,.049),
			Vector2(.41,.052),Vector2(.406,.079),Vector2(.373,.079)]:
		path.append(Vector4(pair.x,2.043,PI*.5,pair.y))
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for j in path.size():
		var q: Vector4 = path[j]
		var axis := X.rotated(Z,q.z)
		var p := Vector3(q.x,q.y,0)
		var pitch: Vector4 = path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]
		var slope := pitch.w/maxf(.001,Vector2(pitch.x,pitch.y).length())
		for i in SIDES+1:
			var a := TAU*i/SIDES
			var radial := axis*cos(a)+Z*sin(a)
			var weld := j in [4,6,10,12,23,25]
			var bead := .0021*sin(i*8.9+j) if weld else 0.
			points.append(p+radial*(q.w+bead))
			normals.append((radial-slope*Z.cross(axis)).normalized())
			colours.append(Color(.53,.48,.38) if weld else Color.WHITE)
	return _surface(points,normals,colours,SIDES+1,path.size())

# Rolled inspection doors and pressed-air slots. Both ends tuck back into
# the receiving shell. The crown rises between the two hinge lands.
static func jacket(section: PackedVector2Array, arc: float, rise: float) -> ArrayMesh:
	const N := 16
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for j in section.size():
		var q := section[j]
		var slope := (section[mini(j+1,section.size()-1)]-section[maxi(j-1,0)]).normalized()
		for i in N+1:
			var f := (i-N*.5)*2./N
			var u := f*(1.13-.13*f*f)
			var rim := pow(absf(f),15.)
			var angle := arc*u
			var radial := Z.rotated(Y,angle)
			var r := q.x-.024*rim
			var h := q.y*(1.-.083*rim)+rise*(1.-u*u)
			var edge := 2.*rise*u/(r*arc)
			var tangent := X.rotated(Y,angle)
			var normal := radial*slope.y-(Y+tangent*edge)*slope.x
			points.append(radial*r+Y*h)
			normals.append((normal+tangent*rim*u*1.6).normalized())
			colours.append(Color.WHITE)
	return _surface(points,normals,colours,N+1,section.size(),true)

static func plant(palette: Dictionary) -> void:
	if palette.has("heat_stain"): return
	var material := ShaderMaterial.new()
	material.shader = preload("fire_tube.gdshader")
	material.set_shader_parameter("steel",preload("res://assets/surfaces/metal_plate_02_diff_1k.jpg"))
	material.set_shader_parameter("oxide",preload("res://assets/surfaces/rusty_metal_sheet_diff_1k.jpg"))
	material.set_shader_parameter("pits",preload("res://assets/surfaces/rusty_metal_sheet_nor_gl_1k.jpg"))
	material.set_shader_parameter("rough",preload("res://assets/surfaces/rusty_metal_sheet_rough_1k.jpg"))
	palette.heat_stain = material
	palette.meshes.pressure_shell = turn(PackedVector2Array([
		Vector2(.365,1.024),Vector2(.387,1.13),Vector2(.387,1.274),Vector2(.389,1.317),
		Vector2(.386,1.474),Vector2(.387,1.841),Vector2(.384,1.883),Vector2(.386,1.929),
		Vector2(.387,2.162),Vector2(.389,2.205),Vector2(.369,2.247),Vector2(.331,2.287),
		Vector2(.272,2.338),Vector2(.163,2.377),Vector2(.109,2.397)]),56)
	palette.meshes.cab_elbow = manifold()
	palette.meshes.ash_door = jacket(PackedVector2Array([
		Vector2(.412,-.105),Vector2(.428,-.105),Vector2(.434,-.102),Vector2(.436,-.096),
		Vector2(.436,-.09),Vector2(.442,-.083),Vector2(.442,.076),Vector2(.44,.083),
		Vector2(.433,.088),Vector2(.414,.088)]),.635,.022)
	palette.meshes.ash_slot = jacket(PackedVector2Array([
		Vector2(.436,-.011),Vector2(.462,-.011),Vector2(.465,-.007),Vector2(.464,-.003),
		Vector2(.452,.008),Vector2(.444,.012),Vector2(.437,.012)]),.423,.009)
	palette.meshes.valve_stem = turn(PackedVector2Array([
		Vector2(.045,.006),Vector2(.056,.047),Vector2(.07,.066),Vector2(.071,.075),
		Vector2(.064,.081),Vector2(.054,.084),Vector2(.054,.097),Vector2(.039,.118),
		Vector2(.045,.121),Vector2(.045,.13),Vector2(.027,.133),Vector2(.022,.199)]),20)
	palette.meshes.oven_frame = turn(PackedVector2Array([
		Vector2(.247,-.114),Vector2(.243,-.03),Vector2(.24,.021),Vector2(.237,.034),
		Vector2(.228,.04),Vector2(.204,.047),Vector2(.202,.057),Vector2(.175,.071),
		Vector2(.156,.071),Vector2(.151,.066),Vector2(.15,.031)]),48)
	palette.meshes.oven_bead = turn(PackedVector2Array([
		Vector2(.226,.03),Vector2(.232,.043),Vector2(.231,.05),Vector2(.22,.055),
		Vector2(.21,.054),Vector2(.205,.05),Vector2(.203,.042)]),48)

# Rolled steel guards have a pressed crown, a folded edge, and an
# asymmetric wave at the outside return where the wheel strikes gravel.
static func guard() -> ArrayMesh:
	var section := [
		Vector2(-.119,-.032),Vector2(-.123,.001),Vector2(-.119,.012),
		Vector2(-.097,.021),Vector2(-.043,.027),Vector2(.051,.026),
		Vector2(.099,.022),Vector2(.113,.017),Vector2(.118,.011),
		Vector2(.12,-.018),Vector2(.125,-.024),Vector2(.123,-.032),
		Vector2(.108,-.034),Vector2(.106,.001),Vector2(.09,.009),
		Vector2(0,.014),Vector2(-.091,.009),Vector2(-.106,.002),
		Vector2(-.106,-.032),Vector2(-.119,-.032)]
	const H := 33
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	for j in H:
		var a := -1.185+j*2.37/(H-1)
		var radial := Y.rotated(X,a)
		for i in section.size():
			var q: Vector2 = section[i]
			var tangent: Vector2 = section[(i+1)%(section.size()-1)]-section[posmod(i-1,section.size()-1)]
			var edge := smoothstep(.061,.114,q.x)
			var nick := .023*exp(-sq((a-.78)/.13))*edge
			points.append(radial*(1.+q.y-nick)+X*(q.x-.46*nick))
			normals.append((radial*tangent.x-X*tangent.y).normalized())
			var bright := smoothstep(.106,.121,q.x)
			colours.append(Color(.79+.21*bright,.73+.27*bright,.74+.26*bright))
	return _surface(points,normals,colours,section.size(),H)

static func prepare(meshes: Dictionary) -> void:
	if meshes.has("cab_quilt"): return
	meshes.cab_quilt = cushion()
	meshes.cab_guard = guard()
	meshes.cab_tyre = turn(PackedVector2Array([
		Vector2(.869,-.049),Vector2(.893,-.069),Vector2(.957,-.07),
		Vector2(.986,-.057),Vector2(.997,-.041),Vector2(1.,-.019),
		Vector2(1.,.019),Vector2(.997,.041),Vector2(.986,.057),
		Vector2(.957,.07),Vector2(.907,.071),Vector2(.869,.049),
		Vector2(.869,-.049)]),56)
	meshes.cab_rim_band = turn(PackedVector2Array([
		Vector2(.806,.024),Vector2(.897,.031),Vector2(.907,.051),
		Vector2(.906,.065),Vector2(.899,.069),Vector2(.887,.069),
		Vector2(.879,.064),Vector2(.822,.061),Vector2(.816,.066),
		Vector2(.805,.059),Vector2(.805,.028)]),56)
	meshes.cab_felloe = turn(PackedVector2Array([
		Vector2(.787,-.045),Vector2(.798,-.059),Vector2(.882,-.059),
		Vector2(.898,-.045),Vector2(.887,.04),Vector2(.799,.043),
		Vector2(.786,.035),Vector2(.787,-.045)]),56)
	meshes.cab_spoke = turn(PackedVector2Array([
		Vector2(.033,0),Vector2(.036,.079),Vector2(.033,.156),
		Vector2(.025,.433),Vector2(.021,.81),Vector2(.027,.923),Vector2(.028,1.)]),8)
	var forge := preload("res://scripts/relay_forge.gd").new()
	forge.bevel(Vector3.ZERO,Vector3.ONE,Basis.IDENTITY,.044)
	meshes.cab_cast = forge.mesh()
	meshes.cab_cleat = cleat()
	meshes.cab_bolt = turn(PackedVector2Array([
		Vector2(.015,-.012),Vector2(.018,-.006),Vector2(.018,.004),
		Vector2(.014,.008),Vector2(.004,.008),Vector2(0,.006)]),6)
	meshes.cab_rim = turn(PackedVector2Array([
		Vector2(.19,-.021),Vector2(.202,-.018),Vector2(.21,-.011),Vector2(.211,0),
		Vector2(.209,.011),Vector2(.204,.017),Vector2(.195,.020),Vector2(.186,.020),
		Vector2(.177,.016),Vector2(.172,.009),Vector2(.17,-.002),Vector2(.171,-.012),
		Vector2(.18,-.019),Vector2(.19,-.021)]),160,true)
	meshes.cab_knob = turn(PackedVector2Array([
		Vector2(.018,-.056),Vector2(.028,-.053),Vector2(.032,-.045),Vector2(.032,-.038),
		Vector2(.029,-.036),Vector2(.03,-.031),Vector2(.036,-.024),Vector2(.045,-.005),
		Vector2(.048,.011),Vector2(.047,.024),Vector2(.04,.044),Vector2(.027,.056),
		Vector2(.018,.058),Vector2(0,.058)]),40)
	meshes.cab_bowl = turn(PackedVector2Array([
		Vector2(.03,-.013),Vector2(.096,-.013),Vector2(.097,-.008),Vector2(.081,.005),
		Vector2(.061,.029),Vector2(.052,.052),Vector2(.045,.057),Vector2(.026,.059)]),40)
