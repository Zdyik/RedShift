extends SceneTree
## Offline. Run with -- export, tools/bake_leaf_visibility.cpp, then -- pack.
const Light=preload("res://worlds/brumere/canopy_light.gd")
const Forest=preload("res://worlds/brumere/woodland.gd")
const DIR:="res://../qa/leaf_bake/"
const TARGET:="res://worlds/brumere/nature/skylight/"
func _initialize()->void:
	call_deferred("run")

func expose(mat:ShaderMaterial)->bool:
	var f:=FileAccess.open(DIR+"masks.bin",FileAccess.WRITE)
	for uniform_name in ["broad_a","tufts","twig_a","tips_a","sprays"]:
		var tex:Texture2D=mat.get_shader_parameter(uniform_name)
		var img:=tex.get_image()
		if not img or img.get_width()<64:return false
		if img.is_compressed() and img.decompress()!=OK:return false
		img.clear_mipmaps()
		img.convert(Image.FORMAT_RGBA8)
		var pixels:=img.get_data()
		var channel:=3 if uniform_name in ["tufts","sprays"] else 0
		var bytes:=PackedByteArray()
		bytes.resize(pixels.size()/4)
		for j in bytes.size():bytes[j]=pixels[j*4+channel]
		print(uniform_name," ",img.get_size()," coverage range ",bytes.count(0)," ",bytes.count(255))
		f.store_32(img.get_width())
		f.store_32(img.get_height())
		f.store_buffer(bytes)
	f.close()
	return true

func run()->void:
	var args:=OS.get_cmdline_user_args()
	var exporting:="export" in args
	if not exporting and "pack" not in args:
		quit(1)
		return
	for folder in [DIR,TARGET]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var exported:=false
	var names:=PackedStringArray()
	var wood:=Forest.new()
	var count:=0
	for kind in Forest.Species.KINDS+["sapling"]:
		if args.size()>1 and not kind in args:continue
		for lod in 2:
			for style in 3:
				var mesh:=wood.mesh(kind,style,lod)
				var key:=mesh.resource_name
				var data:=mesh.surface_get_arrays(0)
				var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
				var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
				var path:=DIR+key
				names.append(key)
				if exporting:
					if not exported and not expose(wood.materials):
						printerr("Use Forward+ for coverage readback.")
						quit(1)
						return
					exported=true
					var f:=FileAccess.open(path+".mesh",FileAccess.WRITE)
					f.store_32(points.size())
					f.store_32(ids.size())
					f.store_buffer(points.to_byte_array())
					f.store_buffer(data[Mesh.ARRAY_TEX_UV].to_byte_array())
					f.store_buffer(data[Mesh.ARRAY_TEX_UV2].to_byte_array())
					f.store_buffer(ids.to_byte_array())
					f.close()
				else:
					var light:=Light.new()
					light.probes=Light.sample_tree(points)
					light.index_count=ids.size()
					light.illumination=FileAccess.get_file_as_bytes(path+".vis")
					var geometry:=FileAccess.open(path+".mesh",FileAccess.READ)
					if not geometry or geometry.get_32()!=points.size() or geometry.get_32()!=ids.size() or geometry.get_buffer(points.size()*12)!=points.to_byte_array() or not light.matches(points,ids.size()):
						printerr("Bake mismatch ",key)
						quit(1)
						return
					if ResourceSaver.save(light,TARGET+key+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
						quit(1)
						return
				print(key," ",points.size()," vertices ",ids.size()/3," triangles")
				wood.cache.clear()
				count+=1
	if exporting:
		var list:=FileAccess.open(DIR+"trees.txt",FileAccess.WRITE)
		list.store_string("\n".join(names))
		list.close()
	print("CANOPY ",args[0]," OK ",count)
	quit()
