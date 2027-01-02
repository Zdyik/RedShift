extends SceneTree
## Recheck contact geometry, materials and sharing without loading a city.
const Stock = preload("res://scripts/vesper/street_stock.gd")
const Wares=preload("res://scripts/vesper/merchant_wares.gd")
const Batch=preload("res://scripts/vesper/batch.gd")
var bad := 0
var total := 0
var checked:Dictionary

func check_mesh(m:Mesh,id:String) -> void:
	if checked.has(m):return
	checked[m]=true
	for surface in m.get_surface_count():
		check_surface(m,id,surface)

func check_surface(m:Mesh,id:String,surface:int) -> void:
	var arr := m.surface_get_arrays(surface)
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

func _initialize():
	var stock:=Stock.new()
	for kind:int in [Stock.SASH,Stock.FLORIST,Stock.OPTICS]:
		stock._prepare(kind)
		var item:Array=stock._parts[kind]
		check_mesh(item[-2],str(kind))
		if item[-1]!=Wares.finish():bad+=1
		var display:=Wares.new()
		display.coarse=true
		if kind==Stock.SASH:display.sash()
		else:display.shelf(kind==Stock.FLORIST)
		check_mesh(Batch.near_mesh(display.f),"coarse "+str(kind))
	for kind:int in [Stock.RACK,Stock.SERVICE,Stock.TILL]:
		stock._prepare(kind)
		var n:=2 if kind==Stock.TILL else 0
		check_mesh(stock._parts[kind][n],"bar "+str(kind))
	for slot in ["soil","walnut","leather","enamel","scale_normal","scale_rough","scrapes"]:
		if not Wares.finish().get_shader_parameter(slot):bad+=1
	# Minute surface patterns need filtered levels to stay still as the
	# shelf recedes. Check the actual imported resources, not source sizes.
	var crock:ShaderMaterial=stock._parts[Stock.TILL][-1]
	for material:ShaderMaterial in [Wares.finish(),crock]:
		var maps:=["soil","walnut","leather"] if material==Wares.finish() else ["celadon","washi","runner","canvas"]
		for slot in maps:
			var source:Texture2D=material.get_shader_parameter(slot)
			if not source or not source.get_image().has_mipmaps():
				printerr("Missing texture chain ",slot)
				bad+=1
	stock.free()
	print("WARES ",total," triangles / ",bad," failures")
	quit(1 if bad else 0)
