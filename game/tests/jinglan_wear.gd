extends SceneTree
## Geometry and material checks for the near field. No renderer required.
const Wear = preload("res://worlds/jing/wear.gd")
const Architecture = preload("res://worlds/jing/architecture.gd")
const Street = preload("res://worlds/jing/settlement_street.gd")
var faults := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		faults += 1
		printerr("FAIL ",label)

func _joint(offset: Vector3, face: Vector3) -> PackedFloat32Array:
	var a := Vector3.RIGHT
	var b := a+Vector3.UP
	var pos := PackedVector3Array([Vector3.ZERO,a,b,Vector3.UP,a,a+offset,b+offset,b])
	var normals := PackedVector3Array()
	var paint := PackedColorArray()
	for i in 8:
		normals.append(Vector3.BACK if i<4 else face)
		paint.append(Color(1.,1.,1.,9./255.))
	return Wear.cuts(pos,normals,paint)

func _initialize() -> void:
	var convex := _joint(Vector3.FORWARD,Vector3.RIGHT)
	var recess := _joint(Vector3.BACK,Vector3.LEFT)
	var flat := _joint(Vector3.RIGHT,Vector3.BACK)
	_check(convex[5]==0. and convex[19]==0. and convex[1]==1., "both convex faces, metric distance")
	_check(recess[5]==-.25 and recess[19]==-.25 and recess[1]==-1.25, "recessed seam")
	_check(flat[5]==1. and flat[19]==1., "coplanar faces must not gain an outline")

	var buildings := Architecture.new()
	buildings.set_photo(true)
	var shop := buildings.mesh("shop",0,0)
	var surface := shop.surface_get_arrays(0)
	var distances: PackedFloat32Array = surface[Mesh.ARRAY_CUSTOM0]
	_check(shop.get_surface_count()==1 and distances.size()==surface[Mesh.ARRAY_VERTEX].size()*4, "near shop attributes")
	_check(distances.has(0.), "shop convex edges")
	_check(buildings.mesh("shop",0,1).surface_get_arrays(0)[Mesh.ARRAY_CUSTOM0]==null, "no distant wear stream")
	var wall := shop.surface_get_material(0) as ShaderMaterial
	for name in ["flake","spall","scoring","pits"]:
		_check(wall.get_shader_parameter(name) is Texture2D, "material "+name)

	var street := Street.new()
	street.set_photo(true)
	var fingerprints := {}
	for style in 3:
		var mesh := street.mesh("s_terrace",style,0)
		var size := mesh.get_aabb().size
		_check(absf(size.x-(61.-style))<.03 and absf(size.y-.23)<.01, "step extent")
		var data := mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var normal: PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		var tops := 0
		for i in uv.size():
			if uv[i].x>8. and uv[i].x<10. and normal[i].y>.8: tops += 1
		_check(tops>100, "individually cut treads with upward normals")
		fingerprints[hash(data[Mesh.ARRAY_VERTEX])] = true
	_check(fingerprints.size()==3, "distinct stone courses")
	_check(street.mesh("s_terrace",0,1).get_aabb().size.is_equal_approx(Vector3.ONE), "distant unit terrace")
	_check(street.mesh("s_urn",0,0).surface_get_material(0).get_shader_parameter("pits_n") is Texture2D, "cast bronze finish")
	print("Jinglan wear checks, failures ",faults)
	quit(faults)
