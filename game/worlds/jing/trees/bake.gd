extends SceneTree
## Recreate the foreground ArrayMeshes and their single shared material.
## godot --headless --path game -s res://worlds/jing/trees/bake.gd
const Trees = preload("whole_tree.gd")
const Flora = preload("../flora.gd")
func _initialize() -> void:
	var builder := Flora.new()
	builder.set_photo(true)
	builder.bake = true
	var written := 0
	for kind: String in Trees.SPECIES:
		for i in 3:
			var mesh := builder.mesh(kind,i,0) as ArrayMesh
			if not mesh or mesh.get_surface_count()!=1:
				push_error("Missing mesh "+kind)
				quit(1)
				return
			if written==0:
				var mat := mesh.surface_get_material(0)
				var err := ResourceSaver.save(mat,Trees.FOLDER+"crown_material.res",ResourceSaver.FLAG_COMPRESS)
				if err:
					push_error(error_string(err))
					quit(1)
					return
				mat.take_over_path(Trees.FOLDER+"crown_material.res")
			var path := Trees.path(kind,i)
			var result := ResourceSaver.save(mesh,path,ResourceSaver.FLAG_COMPRESS)
			if result:
				push_error(error_string(result))
				quit(1)
				return
			written += 1
			print(path," ",mesh.surface_get_array_index_len(0)/3," triangles")
	print("Baked whole tree assets ",written)
	quit(0 if written==Trees.SPECIES.size()*3 else 1)
