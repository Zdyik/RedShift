extends SceneTree
## Run with a real rendering device after tools/ripple_spectrum.cpp.
## Keep uncompressed linear channels and the supplied second-moment mips.
const SIDE := 128
const FRAMES := 128

func _initialize() -> void:
	call_deferred("_bake")

func _bake() -> void:
	if not RenderingServer.get_rendering_device():
		printerr("Texture2DArray packing requires a rendering device")
		quit(2)
		return
	if not "focus" in OS.get_cmdline_user_args():
		if not pack("spectrum.rgba",Image.FORMAT_RGBA8,"ripple_spectrum.res"):
			quit(1)
			return
	quit(0 if pack("focus.rg",Image.FORMAT_RG8,"ripple_focus.res") else 1)

func pack(source: String, format: Image.Format, name_: String) -> bool:
	var path := "res://assets/water/"+name_
	var bytes := Image.create_empty(SIDE,SIDE,true,format).get_data_size()
	var input := FileAccess.open("res://../qa/liquids7/"+source,FileAccess.READ)
	if not input or input.get_length()!=bytes*FRAMES:
		printerr("Run tools/ripple_spectrum.cpp first")
		return false
	var images: Array[Image] = []
	for i in FRAMES:
		images.append(Image.create_from_data(SIDE,SIDE,true,format,input.get_buffer(bytes)))
	var bank := Texture2DArray.new()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	if bank.create_from_images(images)!=OK or ResourceSaver.save(bank,path,ResourceSaver.FLAG_COMPRESS)!=OK:
		printerr("Could not save ripple texture array")
		return false
	var check := ResourceLoader.load(path,"Texture2DArray",ResourceLoader.CACHE_MODE_IGNORE) as Texture2DArray
	if not check or check.get_layers()!=FRAMES or not check.has_mipmaps():
		printerr("Missing texture layers or mips")
		return false
	for i in [0,47,127]:
		if check.get_layer_data(i).get_data()!=images[i].get_data():
			printerr("Unexpected conversion of layer ",i)
			return false
	print("PASS ",path," ",bytes*FRAMES," bytes on GPU, ",check.get_layers()," frames, ",images[0].get_mipmap_count()+1," mip levels")
	return true
