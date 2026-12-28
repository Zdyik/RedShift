extends SceneTree
## Turns what mason.py wrote into meshes the game loads, with their levels of detail.
## godot --headless --path game --script ../art/town/mason_import.gd -- <folder> <name> ...
func _initialize():
	var args := OS.get_cmdline_user_args()
	for name in args.slice(1):
		var f := FileAccess.open(args[0].path_join(name + ".town"), FileAccess.READ)
		var head: Dictionary = JSON.parse_string(f.get_buffer(f.get_32()).get_string_from_utf8())
		var im := ImporterMesh.new()
		for s in head.surfaces:
			var n := int(s.verts)
			var a := []; a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = f.get_buffer(n * 12).to_vector3_array()
			a[Mesh.ARRAY_NORMAL] = f.get_buffer(n * 12).to_vector3_array()
			a[Mesh.ARRAY_TEX_UV] = f.get_buffer(n * 8).to_vector2_array()
			a[Mesh.ARRAY_COLOR] = f.get_buffer(n * 16).to_color_array()
			a[Mesh.ARRAY_CUSTOM0] = f.get_buffer(n * 8)
			a[Mesh.ARRAY_CUSTOM1] = f.get_buffer(n * 4)
			a[Mesh.ARRAY_INDEX] = f.get_buffer(int(s.tris) * 12).to_int32_array()
			var form := (Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, s.name, form)
		im.generate_lods(40., -1., [])
		# The simplifier ends in a handful of triangles, which reads as a hole far off: such levels are left out.
		var kept := ImporterMesh.new()
		for i in im.get_surface_count():
			var a := im.get_surface_arrays(i); var all: int = a[Mesh.ARRAY_INDEX].size(); var levels := {}
			for l in im.get_surface_lod_count(i):
				var few := im.get_surface_lod_indices(i, l)
				if few.size() >= all * .035: levels[im.get_surface_lod_size(i, l)] = few
			kept.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], levels, null, im.get_surface_name(i), im.get_surface_format(i))
		im = kept
		var m := im.get_mesh()
		for i in m.get_surface_count(): m.surface_set_name(i, head.surfaces[i].name)
		var out := "res://assets/town/" + name + ".res"
		var err := ResourceSaver.save(m, out, ResourceSaver.FLAG_COMPRESS)
		var lods := []
		for l in im.get_surface_lod_count(0): lods.append(im.get_surface_lod_indices(0, l).size() / 3)
		print(name, " ", err, " kB ", FileAccess.get_file_as_bytes(out).size() / 1024, " lods ", lods)
	quit()
