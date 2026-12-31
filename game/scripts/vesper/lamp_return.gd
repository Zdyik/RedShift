extends RefCounted
## Collect actual diffuser segments once, in block space. The same small set
## of finite sources lights mouldings, mounted details and interior panels.
## All transforms stay local until upload, including during a city rebase.
const GROUP := &"vesper_diffusers"
const LIMIT := 12
const GRID := 12.
const NEIGHBOURS := [Vector2i(-1,-1),Vector2i(-1,0),Vector2i(-1,1),Vector2i(0,-1),
	Vector2i.ZERO,Vector2i(0,1),Vector2i(1,-1),Vector2i(1,0),Vector2i(1,1)]

class Strip:
	var source: Vector3
	var ray: Vector3
	var tint: Vector3
	var radius: float
	var rank: float
	var frame: Transform3D
	var fade := 0.
	var selected := false

static func _bin(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/GRID),floori(p.z/GRID))

static func _put(table: Dictionary, p: Vector3, ray: Vector3, radius: float, rgb: Vector3) -> void:
	var lamp := Strip.new()
	lamp.source = p
	lamp.ray = ray
	lamp.radius = radius
	lamp.tint = rgb
	var cell := _bin(p)
	if not table.has(cell): table[cell] = []
	table[cell].append(lamp)

static func catalogue(root: Node3D, data: PackedFloat32Array) -> void:
	var table := {}
	for j in range(0,data.size(),16):
		var x := Vector3(data[j],data[j+4],data[j+8])
		var y := Vector3(data[j+1],data[j+5],data[j+9])
		var z := Vector3(data[j+2],data[j+6],data[j+10])
		var p := Vector3(data[j+3],data[j+7],data[j+11])
		var rgb := Vector3(data[j+12],data[j+13],data[j+14])
		var a := x.length()
		var b := y.length()
		var c := z.length()
		var longest := maxf(a,maxf(b,c))
		if longest > 11. or longest < .071 or p.y > 11.: continue
		# The luminous band wraps around an opaque post. Put the emitters
		# on its four faces so they cannot shine out of the centre.
		if a < .65 and absf(a-c) < .15 and b < minf(a,c)*.57 and p.y < 1.22:
			for side: float in [-.51,.51]:
				_put(table,p+x*side,z*.5,b*.47,rgb)
				_put(table,p+z*side,x*.5,b*.47,rgb)
		else:
			var axis := x if a == longest else (z if c == longest else y)
			var width := a+b+c-longest-minf(a,minf(b,c))
			if width < .011 or width > .63: continue
			_put(table,p,axis*.5,clampf(width*.47,.011,.16),rgb)
	if not table.is_empty():
		root.set_meta(GROUP,table)
		root.add_to_group(GROUP)

var active: Array[Strip] = []
var eye := Vector3.INF
var back := Vector3.ZERO
var timer := 0.
var receivers: Array[ShaderMaterial] = []
var last := PackedVector4Array()

func _select(city: Node3D, camera: Camera3D, budget: int) -> void:
	eye = camera.global_position
	back = camera.global_basis.z
	var candidates: Array[Strip] = []
	for node: Node3D in city.get_tree().get_nodes_in_group(GROUP):
		if not node.is_visible_in_tree() or not city.is_ancestor_of(node): continue
		var frame := node.global_transform
		var view := frame.affine_inverse()*eye
		var start := _bin(view)
		var table: Dictionary = node.get_meta(GROUP)
		for offset: Vector2i in NEIGHBOURS:
			var key := start + offset
			if not table.has(key): continue
			for lamp: Strip in table[key]:
				var v := lamp.source-view
				var delta := v-lamp.ray*clampf(v.dot(lamp.ray)/lamp.ray.length_squared(),-1.,1.)
				var d := delta.length()
				if d > 10.5: continue
				lamp.frame = frame
				var behind := maxf(0.,back.dot(frame.basis*delta))
				lamp.rank = (d+behind*1.8)*(.88 if lamp.selected else 1.)
				candidates.append(lamp)
	candidates.sort_custom(func(a: Strip,b: Strip):return a.rank < b.rank)
	# Re-select visible cells with hysteresis and fade the outer edge of
	# the budget, just like a distance fade, to avoid a hard swap.
	var boundary := candidates[budget].rank if candidates.size()>budget else 10.5
	for lamp in active: lamp.selected = false
	active.clear()
	for i in mini(candidates.size(),budget):
		candidates[i].selected = true
		candidates[i].fade = 1.-smoothstep(.77*boundary,boundary+.001,candidates[i].rank)
		active.append(candidates[i])

func tick(city: Node3D, camera: Camera3D, targets: Array[ShaderMaterial], quality: int, dt: float) -> void:
	timer -= dt
	if timer>0. and eye.distance_squared_to(camera.global_position)<.25 and back.dot(camera.global_basis.z)>.979: return
	timer = .115
	_select(city,camera,LIMIT if quality>1 else (7 if quality>0 else 4))
	var packet := PackedVector4Array()
	for lamp in active:
		var q := lamp.frame*lamp.source
		var axis := lamp.frame.basis*lamp.ray
		var radius := lamp.radius
		var colour := lamp.tint*lamp.fade
		packet.append(Vector4(q.x,q.y,q.z,radius))
		packet.append(Vector4(axis.x,axis.y,axis.z,1./axis.length_squared()))
		packet.append(Vector4(colour.x,colour.y,colour.z,clampf(radius*12.,.48,1.67)))
	if packet == last and receivers == targets: return
	last = packet.duplicate()
	receivers = targets
	packet.resize(LIMIT*3)
	for mat in receivers:
		if not mat: continue
		mat.set_shader_parameter("strip_count",active.size())
		mat.set_shader_parameter("strip_packet",packet)
