extends SceneTree
## Gathers loose sounds and pictures into two resources. They need no import step, so a copy of the
## project that has already been opened once can start with them straight away.
## godot --headless --path game --script <this file, absolute> -- <folder with .ogg and .png files>
func _initialize():
	var from:String=OS.get_cmdline_user_args()[0]
	var sounds:={};var sheets:={}
	for f in DirAccess.get_files_at(from):
		if f.ends_with(".ogg"):sounds[f.get_basename()]=AudioStreamOggVorbis.load_from_file(from.path_join(f))
		elif f.ends_with(".png"):
			var img:=Image.load_from_file(from.path_join(f))
			if f!="icons.png":img.generate_mipmaps()
			sheets[f.get_basename()]=ImageTexture.create_from_image(img)
	if not sounds.is_empty():_save("sounds",sounds,"res://audio/arsenal.res")
	if not sheets.is_empty():_save("sheets",sheets,"res://assets/arsenal/sheets.res")
	quit()

func _save(kind:String,all_:Dictionary,path:String):
	var bank:=Resource.new()
	bank.set_meta(kind,all_)
	print("BANK ",kind," ",all_.size()," ",error_string(ResourceSaver.save(bank,path,ResourceSaver.FLAG_COMPRESS)))
