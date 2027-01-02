extends SceneTree
## Recheck contact geometry, materials and sharing without loading a city.
const Stock = preload("res://scripts/vesper/street_stock.gd")
const Cold = preload("res://scripts/vesper/cold_equipment.gd")
const Rail = preload("res://scripts/vesper/guardrail.gd")
const Seat = preload("res://scripts/vesper/public_seat.gd")
const Batch = preload("res://scripts/vesper/batch.gd")
var bad := 0
var total := 0
var checked:Dictionary

func check_mesh(m:Mesh,id:String) -> void:
	if checked.has(m):return
	checked[m]=true
	var arr := m.surface_get_arrays(0)
	var verts:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var norms:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
	var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
	total+=indices.size()/3
	var localbad := 0
	for i in range(0,indices.size(),3):
		var a:=indices[i]
		var b:=indices[i+1]
		var c:=indices[i+2]
		var n:=(verts[c]-verts[a]).cross(verts[b]-verts[a])
		var facing:=n.dot(norms[a]+norms[b]+norms[c])
		if not is_finite(facing) or facing<=0.:
			if localbad<3: print("bad ",i/3," ",verts[a],verts[b],verts[c])
			localbad+=1
			bad+=1
	print(id," points ",verts.size()," tris ",indices.size()/3," invalid ",localbad," box ",m.get_aabb())

func _initialize() -> void:
	var stock:=Stock.new()
	var finish:ShaderMaterial
	for kind in [Stock.ENTRY,Stock.TILL,Stock.CANVAS,Stock.CANVAS_BLUE,Stock.LANTERN]:
		stock._prepare(kind)
		var item:Array=stock._parts[kind]
		check_mesh(item[-2],str(kind))
		if not finish:
			finish=item[-1]
			if finish.shader.get_shader_uniform_list().is_empty():bad+=1
			for slot in ["enamel","runner","washi","canvas","scale_rough","scale_normal","scrapes"]:
				if not finish.get_shader_parameter(slot):bad+=1
		if item[-1]!=finish:bad+=1
		stock._prepare(kind)
		if stock._parts[kind][-2]!=item[-2]:bad+=1
	if stock._parts[Stock.CANVAS][-2]!=stock._parts[Stock.CANVAS_BLUE][-2]:bad+=1
	# No extra step, no snag at the moving leaves, no paper through the counter.
	var threshold:AABB=stock._parts[Stock.ENTRY][-2].get_aabb()
	var payment:AABB=stock._parts[Stock.TILL][-2].get_aabb()
	if threshold.position.z<=-.33 or payment.position.y<-.0001:bad+=1
	for kind in [Stock.COFFEE,Stock.TAPS,Stock.BROILER,Stock.VEND,Stock.GUARD,Stock.STANDARD]:
		stock._prepare(kind)
		check_mesh(stock._parts[kind][0],"fixture "+str(kind))
		if kind in [Stock.GUARD,Stock.STANDARD]:
			var kit:=stock._fitting(kind,Color("fe9465"))
			if kit.get_shader_parameter("strip_count")!=6:bad+=1
		if kind in [Stock.COFFEE,Stock.TAPS,Stock.BROILER]:
			var f:=Stock.F.new()
			match kind:
				Stock.COFFEE: Stock._coffee(f,true)
				Stock.TAPS: Stock._tap(f,true)
				Stock.BROILER: Stock._grill(f,true)
			check_mesh(Batch.near_mesh(f),"coarse "+str(kind))
	var shell:=Stock.F.new()
	var grille:=Stock.F.new()
	Cold._case(shell)
	Cold._guard(grille)
	check_mesh(Batch.near_mesh(shell),"condenser")
	check_mesh(Batch.near_mesh(grille),"grille and pipework")
	if not Cold.finish().get_shader_parameter("juice"):bad+=1
	for i in 4:check_mesh(Rail.stock(i),"rail "+str(i))
	var seat:=Seat.new()
	seat._machine()
	check_mesh(seat.body,"hardwood")
	check_mesh(seat.fittings,"ironwork")
	stock.free()
	print("STREET DETAILS ",total," triangles / ",bad," failures")
	quit(1 if bad else 0)
