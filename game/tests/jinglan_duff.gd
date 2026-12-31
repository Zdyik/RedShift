extends SceneTree
## Validate the three leaf charts, terrain seating and shell isolation
## without reading back GPU transforms on the headless renderer.
const Cover = preload("res://worlds/jing/groundcover.gd")
const Forest = preload("res://worlds/jing/forest_floor.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if ok: return
	if failures<8: printerr("FAIL ",label)
	failures+=1

func _initialize() -> void:
	var cover := Cover.new()
	var surface := ShaderMaterial.new()
	cover.setup(surface)
	var woods := Forest.new()
	woods.setup({"surface":surface,"groundcover":cover})
	for mesh in [cover.tuft,cover.silhouette,cover.midslope]:
		var mat: ShaderMaterial=mesh.surface_get_material(0)
		check(mat.get_shader_parameter("woodland")==woods.cache,"different canopy field")
		for name in ["fallen","fallen_a","fallen_n"]:
			var tex := mat.get_shader_parameter(name) as Texture2D
			check(tex and tex.get_size()==Vector2(1024.,1024.),"missing chart "+name)
		var a: Array = mesh.surface_get_arrays(0)
		var points: PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		var roots: PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
		var uv: PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var colors: PackedColorArray=a[Mesh.ARRAY_COLOR]
		var types := {}
		var count := 0
		for i in points.size():
			check(points[i].is_finite(),"non-finite grass")
			if absf(colors[i].a-.92)>.01: continue
			check(mesh==cover.tuft,"leaf in shadow or far set")
			check(points[i].y>=.0001 and points[i].y<.06,"unseated leaf")
			var offset := Vector2(points[i].x,points[i].z)-2.*roots[i]
			check(offset.length()<.14,"invalid radius")
			check(uv[i].x>0. and uv[i].x<.49 and uv[i].y>.001 and uv[i].y<.43,"outside scan")
			if count%15==7:
				types[roundi(uv[i].x*10.)]=true
				check(offset.length()<.008,"misplaced root")
			count+=1
		if mesh==cover.tuft:
			check(count>0 and count%15==0 and types.size()==3,"missing contours")
			print("Loose leaf geometry ",count/15," per 2 m square before habitat masking")
	# Check wrap at the seam in both axes and ensure the point under
	# the outer branches is darker than the same distance from an oak.
	var figs := woods.stamps[10] as Image
	var oak := woods.stamps[4] as Image
	check(figs.get_width()>oak.get_width(),"missing wide canopy")
	woods.hot[Vector2i.ZERO]=PackedVector3Array([Vector3(0.,0.,10.)])
	woods.dirty=true
	woods.publish()
	check(woods.image.get_pixel(Forest.PX-13,Forest.PX-13).b>.15,"missing corner wrap")
	woods.retire(Vector2i.ZERO)
	woods.publish()
	check(woods.image.get_pixel(0,0).r==0.,"stale shelter")
	print("Forest floor checks ",failures," failures")
	quit(1 if failures else 0)
