extends SceneTree
## godot --headless --path game -s res://tests/brumere_joinery.gd
const Batch = preload("res://worlds/brumere/batch.gd")
const Timber = preload("res://worlds/brumere/joinery.gd")
var failures := 0
var triangles := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func inspect_board(dims: Vector3, variant: int, worktop: bool, crest := false) -> void:
	var board := Timber._mill(dims,variant,worktop,crest)
	var arrays := board.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var scars: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var high := 0.
	var collapsed := 0
	var reversed := 0
	for i in points.size():
		high = maxf(scars[i].x,high)
		check(points[i].is_finite() and normals[i].is_normalized(),"Invalid vertex")
		var deviation := (points[i].abs()-Vector3.ONE*.5)*dims
		if crest and points[i].y>0.:
			deviation.y -= .05
		check(deviation[deviation.max_axis_index()]<=.006,"Warp exceeds tolerance at %s, overshoot %s"%[points[i]*dims,deviation])
	for i in range(0,idx.size(),3):
		var a := idx[i]
		var b := idx[i+1]
		var c := idx[i+2]
		var cross := ((points[c]-points[a])*dims).cross((points[b]-points[a])*dims)
		if cross.length_squared()<1.e-19: collapsed += 1
		if cross.dot(normals[a]+normals[b]+normals[c])<=0.: reversed += 1
		triangles += 1
	check(high>.4,"No matching scar data")
	check(collapsed==0,"Collapsed %d %s %d"%[collapsed,dims,variant])
	check(reversed==0,"Inverted %d %s %d"%[reversed,dims,variant])
	var repeat := Timber._mill(dims,variant,worktop,crest).surface_get_arrays(0)
	check(points==repeat[Mesh.ARRAY_VERTEX],"Unstable cut on revisit")

func _initialize() -> void:
	var spanner := preload("res://worlds/brumere/signal_box.gd").new()._spanner()
	var tool := spanner.surface_get_arrays(0)
	var verts: PackedVector3Array = tool[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = tool[Mesh.ARRAY_INDEX]
	var norms: PackedVector3Array = tool[Mesh.ARRAY_NORMAL]
	check(idx.size()==(2*verts.size()-4)*3,"Spanner cap did not triangulate")
	for i in range(0,idx.size(),3):
		var a := idx[i]
		var b := idx[i+1]
		var c := idx[i+2]
		var normal := (verts[c]-verts[a]).cross(verts[b]-verts[a])
		check(normal.dot(norms[a]+norms[b]+norms[c])>0.,"Spanner winding")
	for j in 4:
		inspect_board(Vector3(3.24,.074,.15),j,false)
		inspect_board(Vector3(3.24,.125,.065),j,false)
		inspect_board(Vector3(3.24,.125,.065),j,false,true)
		if j<3: inspect_board(Vector3(6.4,.16,1.522),j,true)
	var kit := Batch.new(Batch.make_palette())
	var p := Vector3(-19.17,.8,32.6)
	var size := Vector3(.12,.06,.07)
	kit.part("box",p,size,Color.WHITE,"brass")
	check(kit.buffers.has("box"),"Distant stock acquired dense fillets")
	var near: Batch = kit.detail(p,17.)
	near.part("box",p,size,Color.WHITE,"brass",Basis.IDENTITY,Batch.Wear.HAND)
	near.shift+=Vector3(512,0,0)
	near.part("box",p,size,Color.WHITE,"brass",Basis.IDENTITY,Batch.Wear.HAND)
	var stream: PackedFloat32Array = near.buffers.formed
	check(stream.size()==40 and stream[17]==2. and stream[19]==Batch.Wear.HAND,"Wrong shape or wear")
	check(stream[18]==stream[38] and stream[3]!=stream[23],"Wear changed when rebased")
	kit.finish().free()
	print("Inspected 15 boards, ",triangles," triangles. BRUMERE JOINERY ",failures," failures")
	quit(1 if failures else 0)
