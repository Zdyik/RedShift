extends SceneTree
## Default rebuilds the original four species. Pass -- native to generate
## the three companion species and their alternate broadleaf material.
## godot --headless --path game -s res://worlds/jing/trees/bake.gd
const Trees = preload("whole_tree.gd")
const Flora = preload("../flora.gd")
func _initialize() -> void:
	var builder := Flora.new()
	builder.set_photo(true)
	builder.bake = true
	var written := 0
	var native := "native" in OS.get_cmdline_user_args()
	var kinds := preload("native_stands.gd").TYPES if native else Trees.SPECIES
	for kind: String in kinds:
		for i in 3:
			var mesh := builder.mesh(kind,i,0) as ArrayMesh
			if not mesh or mesh.get_surface_count()!=1:
				push_error("Missing mesh "+kind)
				quit(1)
				return
			if native and kind!="hackberry":
				mesh.surface_set_material(0,load(Trees.FOLDER+"crown_material.res"))
			elif i==0 and (native or written==0):
				var material_path := Trees.FOLDER+("celtis_material.res" if native else "crown_material.res")
				var mat := mesh.surface_get_material(0)
				var err := ResourceSaver.save(mat,material_path,ResourceSaver.FLAG_COMPRESS)
				if err:
					push_error(error_string(err))
					quit(1)
					return
				mat.take_over_path(material_path)
			var path := Trees.path(kind,i)
			var result := ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
			if result:
				push_error(error_string(result))
				quit(1)
				return
			written += 1
			print(path," ",mesh.surface_get_array_index_len(0)/3," triangles")
	print("Baked whole tree assets ",written)
	quit(0 if written==kinds.size()*3 else 1)
