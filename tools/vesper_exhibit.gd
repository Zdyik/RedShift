extends SceneTree
## Run Godot --headless --path game --script ../tools/vesper_exhibit.gd
## Merge the flying courier's material sections for its single projected pass.
const F=preload("res://scripts/relay_forge.gd")
const PAINT:={"METAL_DARK":"354054","PAINT_CHARCOAL":"1b2738",
	"PAINT_WHITE":"9eb1bf","PAINT_ORANGE":"fc702f","DECAL_DARK":"0b1325",
	"PAINT_CARGO":"c59a71","METAL_NOZZLE":"375674","EMIT_CYAN":"8edcff"}
func _initialize():
	var ship=preload("res://assets/models/courier.glb").instantiate()
	var obj:MeshInstance3D=ship.find_children("*","MeshInstance3D",true,false)[0]
	var source:Mesh=obj.mesh
	var rect:=source.get_aabb()
	var f:=F.new()
	for i in source.get_surface_count():
		var finish:=source.surface_get_material(i) as BaseMaterial3D
		var draw:=source.surface_get_arrays(i)
		var first:=f._pos.size()
		var bright:=finish.resource_name.contains("EMIT")
		var coat:=Color(PAINT.get(finish.resource_name,"8696ad"))
		print(finish.resource_name," ",coat)
		for j in draw[Mesh.ARRAY_VERTEX].size():
			var tint:float=draw[Mesh.ARRAY_COLOR][j].r if draw[Mesh.ARRAY_COLOR]!=null else 1.
			f.paint(coat.darkened(.76*(1.-tint)),.4,.6,2. if bright else 0.)
			f._v((draw[Mesh.ARRAY_VERTEX][j]-rect.get_center())/rect.get_longest_axis_size(),draw[Mesh.ARRAY_NORMAL][j],draw[Mesh.ARRAY_TEX_UV][j],Vector2.ZERO)
		for idx in draw[Mesh.ARRAY_INDEX]:f._idx.append(first+idx)
	var imp:=ImporterMesh.new()
	imp.add_surface(Mesh.PRIMITIVE_TRIANGLES,f._arrays(),[],{},null,"",F.FORM)
	imp.generate_lods(60.,25.,[])
	var out:=imp.get_mesh()
	var lod_counts:=[]
	for i in imp.get_surface_lod_count(0):
		lod_counts.append(imp.get_surface_lod_indices(0,i).size()/3)
	print("Courier ",rect," faces ",f._idx.size()/3," LODs ",lod_counts)
	var err:=ResourceSaver.save(out,"res://assets/vesper/adverts/nacre07.res",ResourceSaver.FLAG_COMPRESS)
	ship.free()
	quit(err)
