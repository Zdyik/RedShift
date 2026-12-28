extends SceneTree
## Offline only. Export a representative deck's geometry for scripts/relay_suite.
## The room frame is independent of address. Never bake movable cargo into the field.
const Suite=preload("res://scripts/relay_suite.gd")
const TMP:="res://../qa/evidence/photo/"
const OUT:="res://assets/architecture/"
const GRID:=Vector3i(76,40,60)
func _initialize():
	call_deferred("_run")

func _run():
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP))
	var pack:="pack" in OS.get_cmdline_user_args()
	if pack and DisplayServer.get_name()=="headless":
		push_error("Packing Texture3D requires a rendering device. Use --minimized.")
		quit(2)
		return
	for id in Suite.NAMES.size():
		var file:=TMP+"suite_%02d"%id
		if pack:
			var pixels:=FileAccess.get_file_as_bytes(file+".rgba")
			var size:=GRID.x*GRID.y*4
			if pixels.size()!=size*GRID.z:
				push_error("Missing or invalid lighting data for "+file)
				quit(2)
				return
			var slices:Array[Image]=[]
			for z in GRID.z:
				slices.append(Image.create_from_data(GRID.x,GRID.y,false,Image.FORMAT_RGBA8,pixels.slice(z*size,(z+1)*size)))
			var volume:=ImageTexture3D.new()
			if volume.create(Image.FORMAT_RGBA8,GRID.x,GRID.y,GRID.z,false,slices)!=OK or ResourceSaver.save(volume,OUT+"suite_light_%02d.res"%id,ResourceSaver.FLAG_COMPRESS)!=OK:
				push_error("Cannot pack "+file)
				quit(3)
				return
			print("PACK ",id," ",volume.get_depth())
			continue
		var suite:=Suite.new()
		var kit=suite.furnish(3,id)
		var stream:=FileAccess.open(file+".mesh",FileAccess.WRITE)
		stream.store_32(suite.lanterns.size())
		stream.store_buffer(PackedVector4Array(suite.lanterns).to_byte_array())
		_surface(stream,kit.finish_mesh,Transform3D.IDENTITY)
		_surface(stream,kit.mesh,Transform3D.IDENTITY)
		for item in kit.fittings:
			_surface(stream,item[0],item[1])
		print("EXPORTED ",id," ",stream.get_position())
		stream.close()
	quit()

func _surface(f:FileAccess,mesh:Mesh,t:Transform3D):
	for s in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(s)
		var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var idx:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
		var mat:=mesh.surface_get_material(s)
		# Alpha cards would bake the entire rectangular leaf as opaque.
		if mat is BaseMaterial3D and mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:continue
		if mat is ShaderMaterial and mat.shader.resource_path.ends_with("relay_houseplant.gdshader"):continue
		var rgb:=PackedColorArray()
		if arrays[Mesh.ARRAY_COLOR]!=null:rgb=arrays[Mesh.ARRAY_COLOR]
		f.store_32(v.size())
		f.store_32(idx.size())
		f.store_32(rgb.size())
		f.store_buffer((t*v).to_byte_array())
		f.store_buffer(idx.to_byte_array())
		f.store_buffer(rgb.to_byte_array())
