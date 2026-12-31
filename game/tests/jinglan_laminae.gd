extends SceneTree
## Check the imported plate assignments and the actual baked leaf geometry.
## godot --headless --path game -s res://tests/jinglan_laminae.gd
const Flora := preload("res://worlds/jing/flora.gd")
const MESHES := ["shrub","hackberry","maple","blossom","willow"]
var failures := 0

func _check(ok:bool,label:String) -> void:
	if ok: return
	if failures<10: printerr("FAIL ",label)
	failures+=1

func _initialize() -> void:
	var flora := Flora.new()
	flora.set_photo(true)
	for kind in MESHES:
		for style in 3:
			_validate(kind,style,flora.mesh(kind,style,0))
	print("Jinglan leaf geometry ",failures," failures")
	quit(1 if failures else 0)

func _validate(kind:String,style:int,mesh:ArrayMesh) -> void:
	var material := mesh.surface_get_material(0) as ShaderMaterial
	var maple := kind=="maple"
	var label := kind+" "+str(style)
	for suffix in ["","_a","_n"]:
		var plate := material.get_shader_parameter(("maple" if maple else "leaflet")+suffix) as Texture2D
		_check(plate and plate.get_size()==Vector2(2048,2048),"Missing high resolution map "+label+suffix)
	var a := mesh.surface_get_arrays(0)
	var point: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var mode: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var used := {}
	var leaves := 0
	var twigs := 0
	var worst := 0.
	var tag := 5.21 if maple else 5.
	var twig := PackedVector3Array()
	for k in mode.size():
		if absf(mode[k].x-5.44)<.01 and uv[k]==Vector2(-1.,0.):
			twigs+=1
			twig.clear()
			for j in 3: twig.append((point[k+j*2]+point[k+j*2+1])*.5)
		if absf(mode[k].x-tag)>.01: continue
		var coord := uv[k]*3.
		var cell := Vector2i(coord.floor())
		var local := coord-Vector2(cell)
		_check(cell.x>=0 and cell.x<3 and cell.y>=0 and cell.y<3,"Outside atlas "+label)
		if local.y<.89 or local.x>.1: continue
		var id := cell.x+cell.y*3
		used[id]=true
		leaves+=1
		var heel:Vector2 = Flora.MAPLE_BASE[id] if maple else Flora.GREEN_BASE[id]
		var p := point[k].lerp(point[k+1],inverse_lerp(local.x,uv[k+1].x*3.-cell.x,heel.x))
		var a0 := Geometry3D.get_closest_point_to_segment(p,twig[0],twig[1])
		var a1 := Geometry3D.get_closest_point_to_segment(p,twig[1],twig[2])
		worst=maxf(worst,minf(p.distance_to(a0),p.distance_to(a1)))
	for tri in range(0,indices.size(),3):
		var v := indices[tri]
		if absf(mode[v].x-tag)>.01: continue
		for i in [1,2]:
			var corner := indices[tri+i]
			_check((uv[corner]*3.).floor()==(uv[v]*3.).floor(),"Mixed leaf contours "+label)
	_check(used.size()==9,"Missing foliage variants "+label)
	_check(twigs>=30 and leaves==5*twigs,"Missing branch leaves "+label)
	_check(worst<.0002,"Detached petioles "+label)
	print(label," branch leaves ",leaves," contours ",used.size()," max root error m ",worst)
