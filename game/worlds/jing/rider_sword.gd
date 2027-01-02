extends RefCounted
## The mount is always in the player's foreground. Keep both engraved faces,
## the hand-ground facets and the openings in the guard in one opaque draw.
const Forge = preload("res://scripts/relay_forge.gd")
const Y := Vector3.UP
const Z := Vector3.BACK
const FERRULE_AXIS := Basis(Vector3.RIGHT, PI * .5)
const WING_TIP := Vector3(.637, 0, 1.231)
const STEEL := 0
const EDGE := 1
const BRONZE := 2
const GILT := 3
const JADE := 4
const BINDING := 5
const BRASS := Color("dcb771")
const RELIEF := Color("bf995b")
const CAST := Color("51483c")
const PATINA := Color("383631")
const STONE := Color("256255")
var _f := Forge.new()

func build() -> ArrayMesh:
	_blade()
	_guard()
	_handle()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _f._arrays(), [], {}, Forge.FORM)
	var finish := ShaderMaterial.new()
	finish.shader = preload("rider_sword.gdshader")
	finish.set_shader_parameter("wear_map", preload("res://assets/surfaces/metal_plate_02_rough_1k.jpg"))
	mesh.surface_set_material(0, finish)
	return mesh

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3) -> void:
	var n := (c-a).cross(d-b).normalized()
	var reverse := n.dot(out) < 0.
	if reverse:
		n = -n
	var k := _f._pos.size()
	for p: Vector3 in [a,b,c,d]:
		_f._v(p, n, Vector2(p.x,p.z), Vector2.ZERO)
	if reverse:
		_f._idx.append_array(PackedInt32Array([k,k+1,k+2,k,k+2,k+3]))
	else:
		_f._idx.append_array(PackedInt32Array([k,k+2,k+1,k,k+3,k+2]))

# Section stations are (half width, ridge height, z). The cutting edge is
# shared by both sides. Each bevel has its own normals and polishing grade.
const STATIONS := [
	Vector3(.18,.071,.94), Vector3(.18,.071,.48), Vector3(.169,.067,-.63),
	Vector3(.146,.058,-1.51), Vector3(.115,.046,-1.94), Vector3(.069,.028,-2.22),
	Vector3(.016,.006,-2.434)
]
const FACETS := [
	Vector2(0.,1.),Vector2(.13,.804),Vector2(.21,.696),Vector2(.255,.62),
	Vector2(.276,.6154),Vector2(.68,.527),Vector2(.774,.458),Vector2(.96,.082),Vector2(1.,0.)
]
const GRIND := [
	Color("8fa6bf"),Color("3f516a"),Color("1b2c46"),RELIEF,Color("30445f"),
	Color("687f9a"),Color("c5d4e0"),Color("f6fcff")
]
const POLISH := [.218,.315,.424,.283,.294,.25,.189,.138]
const FINISH := [STEEL,STEEL,STEEL,GILT,STEEL,STEEL,EDGE,EDGE]

func _blade() -> void:
	for side: float in [-1.,1.]:
		for face: float in [-1.,1.]:
			for j in GRIND.size():
				_f.paint(GRIND[j], POLISH[j], .83, 0., FINISH[j])
				var a := Vector3(FACETS[j].x*side, FACETS[j].y*face, 1.)
				var b := Vector3(FACETS[j+1].x*side, FACETS[j+1].y*face, 1.)
				for i in STATIONS.size()-1:
					var from: Vector3 = STATIONS[i]
					var to: Vector3 = STATIONS[i+1]
					_quad(a*from, b*from, b*to, a*to, Y*face)
				var left: Vector3 = a*STATIONS[-1]
				var right: Vector3 = b*STATIONS[-1]
				var point := -Z*2.49
				if side*face < 0:
					var tmp := left
					left = right
					right = tmp
				var n := (right-left).cross(point-left).normalized()
				var k := _f._pos.size()
				for p: Vector3 in [left, right, point]:
					_f._v(p, n, Vector2(p.x,p.z), Vector2.ZERO)
				_f._idx.append_array(PackedInt32Array([k,k+2,k+1]))
			# Gold thunder pattern let into the flat between ridge and edge.
			_inlay([.114,.691, .114,.402, .083,.402, .083,.43, .101,.43,
				.101,.485, .058,.485, .058,.273, .109,.273, .109,.345, .08,.345,
				.08,.313, .092,.313], side, face, .0022, true)
			_inlay([.094,.25, .094,.148, .069,.148, .069,.187, .08,.187,
				.08,.206, .055,.206, .055,-.145, .046,-.21], side, face, .0019, true)
			_inlay([.044,-1.33, .059,-1.43, .059,-1.59, .082,-1.63, .082,-1.71,
				.061,-1.69, .061,-1.653, .072,-1.668], side, face, .0019, true)
			_inlay([.037,-1.56, .05,-1.645, .05,-1.725, .069,-1.748, .06,-1.837,
				.045,-1.825, .045,-1.773, .053,-1.786], side, face, .0019, true)
			_inlay([.039,-1.84, .051,-1.877, .026,-2.038], side, face, .0016, true)

# A closed plate with a continuous raised chamfer on each side. XY in the
# outline maps to XZ in the mesh. Both faces are visible while banking.
func _plate(coords: Array, side: float, height: float, cut: float, color: Color,
		kind := BRONZE, rim := RELIEF) -> void:
	var edge := PackedVector2Array()
	for i in range(0, coords.size(), 2):
		edge.append(Vector2(coords[i]*side, coords[i+1]))
	if Geometry2D.is_polygon_clockwise(edge):
		edge.reverse()
	var inset := PackedVector2Array()
	var outer := PackedVector2Array()
	for i in edge.size():
		var t := (edge[(i+1)%edge.size()]-edge[i]).normalized()
		outer.append(Vector2(t.y,-t.x))
	for i in edge.size():
		var miter := (outer[i-1]+outer[i]) / maxf(.001,1.+outer[i-1].dot(outer[i]))
		inset.append(edge[i]-miter.limit_length(3.2)*cut)
	var indices := Geometry2D.triangulate_polygon(inset)
	assert(indices.size() == (edge.size()-2)*3)
	var half := height-cut
	for i in edge.size():
		var j := (i+1)%edge.size()
		var a := Vector3(edge[i].x,0.,edge[i].y)
		var b := Vector3(edge[j].x,0.,edge[j].y)
		var c := Vector3(inset[j].x,0.,inset[j].y)
		var d := Vector3(inset[i].x,0.,inset[i].y)
		var n := Vector3(outer[i].x,0.,outer[i].y)
		_f.paint(color.darkened(.14),.43,.69,0.,kind)
		_quad(a-Y*half,b-Y*half,b+Y*half,a+Y*half,n)
		_f.paint(rim,.258,.81 if kind != JADE else .1,0.,GILT if kind != JADE else JADE)
		for up: Vector3 in [Y,-Y]:
			_quad(a+up*half,b+up*half,c+up*height,d+up*height,up)
	_f.paint(color,.382 if kind != JADE else .194,.72 if kind != JADE else .08,0.,kind)
	for up: Vector3 in [Y,-Y]:
		var offset := _f._pos.size()
		for p in inset:
			_f._v(Vector3(p.x,0.,p.y)+up*height, up, p, Vector2.ZERO)
		for i in indices:
			_f._idx.append(offset+i)
		indices.reverse()

func _inlay(coords: Array, side: float, y: float, r: float, on_blade := false) -> void:
	_f.paint(BRASS,.263,.78,0.,GILT)
	var prev := Vector3.ZERO
	for i in range(0, coords.size(), 2):
		var x: float = coords[i]
		var z: float = coords[i+1]
		var h := y
		if on_blade:
			var j := 0
			while j < STATIONS.size()-2 and z < STATIONS[j+1].z:
				j += 1
			var a: Vector3 = STATIONS[j]
			var b: Vector3 = STATIONS[j+1]
			var s := a.lerp(b,clampf((z-a.z)/(b.z-a.z),0.,1.))
			h = y*s.y*(.62-.093*(x/s.x-.255)/.425)
		var p := Vector3(x*side,h,z)
		if i > 0:
			_f.rod(prev,p,r,r,6,false)
		prev = p

func _guard() -> void:
	# Overlapping separate castings leave actual openings through the wings.
	# The upper and lower horns end in different planes.
	for side: float in [-1.,1.]:
		var first := _f._pos.size()
		_plate([.049,.827, .139,.873, .159,.92, .257,.92, .273,.963, .391,.963,
			.417,.993, .494,1.044, .544,1.087, .597,1.151, WING_TIP.x,WING_TIP.z,
			.569,1.157, .52,1.122, .472,1.097, .403,1.075, .318,1.061,
			.212,1.061, .195,1.012, .147,1.012, .147,1.077, .057,1.077],
			side,.076,.009,CAST)
		_plate([.074,.689, .153,.706, .177,.772, .237,.808, .305,.808,
			.328,.848, .399,.848, .471,.919, .517,.983, .546,1.042, .482,.983,
			.418,.942, .378,.936, .3,.936, .28,.899, .223,.899, .188,.872,
			.123,.83],side,.065,.008,PATINA)
		_plate([.372,.912, .397,.907, .418,.955, .458,.996, .435,1.02,
			.39,.988],side,.056,.006,CAST)
		for face: float in [-1.,1.]:
			_inlay([.096,1.045, .123,1.045, .123,.984, .216,.984, .23,1.034,
				.32,1.034, .32,.998, .295,.998, .295,1.017, .256,1.017,
				.256,.963, .19,.963],side,face*.076,.0037)
			_inlay([.337,1.034, .337,.994, .377,.994, .377,1.017,
				.355,1.017, .355,1.039, .411,1.051, .482,1.078],side,face*.076,.0032)
			_inlay([.178,.814, .248,.862, .287,.862, .287,.837, .263,.837,
				.263,.876, .307,.876, .32,.909, .39,.909, .39,.883,
				.367,.883, .367,.895, .34,.895, .34,.867, .39,.867, .446,.924],
				side,face*.065,.0029)
		# Draw each casting down to a sharp tip, including the gold wire.
		# Apply the inverse transpose of this shear to the bevel normals.
		for i in range(first,_f._pos.size()):
			var p := _f._pos[i]
			var n := _f._nor[i]
			var thickness := 1.09-1.67*absf(p.x)
			n.y /= thickness
			n.x += side*1.67*p.y*n.y
			p.y *= thickness
			_f._pos[i] = p
			_f._nor[i] = n.normalized()
	_plate([-.194,.853, -.194,.693, -.102,.693, -.102,.668, -.056,.668,
		0.,.604, .056,.668, .102,.668, .102,.693, .194,.693, .194,.853,
		.118,.868, .086,.955, -.086,.955, -.118,.868],1.,.091,.009,PATINA)
	for side: float in [-1.,1.]:
		for face: float in [-1.,1.]:
			_inlay([.17,.721, .129,.721, .129,.746, .147,.746, .147,.76,
				.108,.76, .108,.716, .06,.716, .06,.693, .036,.693],side,face*.091,.0027)
	# High relief framing the principal nephrite lozenge.
	_plate([0.,.638,.122,.929,0.,1.166,-.122,.929],1.,.118,.021,CAST,BRONZE,BRASS)
	_plate([0.,.704,.091,.929,0.,1.115,-.091,.929],1.,.134,.012,PATINA)
	_plate([0.,.752,.066,.929,0.,1.081,-.066,.929],1.,.149,.012,
		STONE,JADE,Color("598e79"))

func _handle() -> void:
	_f.paint(Color("100e12"),.71,.025,0.,BINDING)
	_f.rod(Z*1.04,Z*1.858,.091,.084,36)
	# Three starts per direction. Each crossing changes which leather
	# strap is uppermost; the narrow rolled borders catch grazing light.
	for direction: float in [-1.,1.]:
		_f.paint(Color("211f23") if direction>0. else Color("15171b"),.61,.025,0.,BINDING)
		for start in 3:
			var last := PackedVector3Array()
			for i in 91:
				var angle := i*TAU/36.+start*TAU/3.
				var radial := Vector3(cos(angle),direction*sin(angle),0.)
				var center := radial*(.096-.006*i/90.+direction*.0039*cos(3.*angle))+Z*(1.156+i/150.)
				var row := PackedVector3Array([center-Z*.022-radial*.003,
					center-Z*.018,center+Z*.018,center+Z*.022-radial*.003])
				if i:
					for j in 3:
						_quad(last[j],last[j+1],row[j+1],row[j],radial)
				last = row
	for z: float in [1.139,1.771]:
		_f.paint(CAST,.33,.76,0.,BRONZE)
		_f.turned(Z*z,[Vector2(.086,-.068),Vector2(.111,-.059),Vector2(.115,-.051),
			Vector2(.108,-.039),Vector2(.108,.039),Vector2(.115,.051),
			Vector2(.111,.059),Vector2(.086,.068)],36,FERRULE_AXIS)
		_f.paint(BRASS,.264,.81,0.,GILT)
		for dz: float in [-.048,-.033,.033,.048]:
			_f.ring(Z*(z+dz),Z,.112 if absf(dz)>.04 else .108,.0038,36,6)
		for i in 16:
			var a := i*TAU/16.
			var n := Vector3(cos(a),sin(a),0.)
			var across := Vector3(-sin(a),cos(a),0.)
			var p := n*.108+Z*z
			_quad(p-Z*.025,p+across*.016,p+Z*.025,p-across*.016,n)
	_f.paint(STONE,.19,.085,0.,JADE)
	_f.turned(Z*1.82,[Vector2(.083,-.018),Vector2(.102,.001),Vector2(.114,.024),
		Vector2(.114,.048),Vector2(.108,.078),Vector2(.09,.101),Vector2(.062,.118),
		Vector2(.023,.126)],40,FERRULE_AXIS)
	_f.paint(RELIEF,.305,.8,0.,GILT)
	_f.rod(Z*1.939,Z*1.953,.049,.035,32)
	_f.ring(Z*1.86,Z,.114,.0026,40,6)
