extends SceneTree
## Run in Godot's headless mode to check the three wall index sets without
## loading the cities. The sampler and vertex stage are checked separately
## by the Forward+ forest captures.
const Outcrop = preload("res://worlds/jing/outcrop_mesh.gd")
const Relics = preload("res://worlds/jing/relics.gd")
var failures := 0

func _initialize() -> void:
	for across in [1,2,4]:
		_test(across)
	var kit := Relics.new()
	for j in 3:
		var a := kit.make("bench%d"%j)
		var b := kit.make("bench%d"%j)
		var wall := a.get_node("IslandStrata") as MeshInstance3D
		_check(wall.mesh==b.get_node("IslandStrata").mesh,"Landing did not reuse wall")
		var m := wall.mesh.surface_get_material(0) as ShaderMaterial
		var height := m.get_shader_parameter("elevation") as Texture2D
		_check(height!=null and height.get_size()==Vector2(1024,1024),"Rock Face displacement")
		for channel: String in ["marble","cleavage","strata","weather"]:
			var map := m.get_shader_parameter(channel) as Texture2D
			_check(map!=null and map.get_size()==Vector2(2048,2048),"Marble Cliff 03 "+channel)
		a.free()
		b.free()
	print("Outcrop checks: ",failures," failures")
	quit(1 if failures else 0)

func _check(ok: bool,label: String) -> void:
	if ok: return
	if failures<6: printerr("FAIL ",label)
	failures+=1

func _overpass(q: Vector3) -> float:
	return 11. if q.x>6. else INF

func _test(across: int) -> void:
	# Uneven bands exercise both odd and even LOD strides. The positive-X
	# side is reserved for a walkway, and the top and foot are pinned.
	var rings: Array[PackedVector3Array] = []
	var count := 17
	for h: float in [0.,2.,7.3,12.7,14.]:
		var ring := PackedVector3Array()
		for k in count:
			ring.append(Vector3.UP*h+Vector3.RIGHT.rotated(Vector3.UP,TAU*k/count)*9.)
		rings.append(ring)
	var skin := Outcrop.new()
	skin.loft(rings,across,1.,false,_overpass)
	var other := Outcrop.new()
	other.loft(rings,across,1.,false,_overpass)
	_check(skin.vertices==other.vertices,"Unstable wall coordinates")
	var stride := count*across
	var total := skin.vertices.size()
	var moved := 0
	for i in total:
		var p := skin.vertices[i]
		_check(p.is_finite() and skin.normals[i].is_normalized(),"Invalid profile or normal")
		if i<stride or i>=total-stride or p.x>7.5:
			_check(skin.mask[i].x==0.,"Displacement on landing or walkway")
		if p.x<0. and i%across==0 and absf(Vector2(p.x,p.z).length()-9.)>.005:
			moved+=1
	for k in count:
		_check(skin.vertices[k*across]==rings[0][k],"Lower seam")
		_check(skin.vertices[total-stride+k*across]==rings[-1][k],"Upper seam")
	_check(moved>0,"No actual vertex movement")
	_check(skin.indices.size()>skin.middle.size() and skin.middle.size()>skin.far.size(),"LOD budget")
	var before := skin.indices.size()
	skin.break_faces()
	skin.break_faces()
	other.break_faces()
	_check(skin.vertices==other.vertices and skin.indices==other.indices,"Unstable chipped wall")
	_check(skin.indices.size()<before*1.4,"Over budget for close fracture geometry")
	if across==2: _check(skin.vertices.size()>total,"Missing fracture geometry")
	for j in range(total,skin.vertices.size()):
		_check(skin.mask[j].x==0. and skin.mask[j].y<0. and skin.normals[j].is_normalized(),"Chip mask")
	for stream: PackedInt32Array in [skin.indices,skin.middle,skin.far]:
		var edges := {}
		var winding := {}
		for j in range(0,stream.size(),3):
			for k in 3:
				var a := stream[j+k]
				var b := stream[j+(k+1)%3]
				_check(a>=0 and a<skin.vertices.size() and a!=b,"Invalid index")
				var edge := Vector2i(mini(a,b),maxi(a,b))
				edges[edge] = edges.get(edge,0)+1
				winding[edge] = winding.get(edge,0)+(1 if a<b else -1)
		for edge: Vector2i in edges:
			var rim := edge.y<stride or (edge.x>=total-stride and edge.y<total)
			_check(edges[edge]==(1 if rim else 2),"Seam in LOD")
			if not rim: _check(winding[edge]==0,"Reversed face along interior edge")
	print("Wall subdivision ",across," triangles ",skin.indices.size()/3,", ",skin.middle.size()/3,", ",skin.far.size()/3)
