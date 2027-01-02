extends SceneTree
# Pack two 90-frame combat sequences at native pixel density. Keep sharp
# seams visible in the crops, including after most emission has died out.
const BASE="res://../qa/evidence/refraction/"
func _initialize():
	var failed:=0
	for version in ["before","after"]:
		var dst:=ProjectSettings.globalize_path(BASE+version+"/")
		DirAccess.make_dir_recursive_absolute(dst)
		for key in ["burst","impact"]:
			var atlas:=Image.create(768*10,432*9,false,Image.FORMAT_RGB8)
			var origin:=Vector2i(256,0) if key=="burst" else Vector2i(256,82)
			for i in 90:
				var src:=ProjectSettings.globalize_path(BASE+"combat/"+version+"/"+key+"_%03d.png"%(i+1))
				var frame:=Image.load_from_file(src)
				if not frame or frame.get_size()!=Vector2i(1280,720):
					failed+=1
					continue
				if i==(37 if key=="burst" else 26):
					if frame.save_png(dst+key+".png")!=OK:failed+=1
				frame.convert(Image.FORMAT_RGB8)
				atlas.blit_rect(frame,Rect2i(origin,Vector2i(768,432)),Vector2i((i%10)*768,(i/10)*432))
			if atlas.save_webp(dst+key+".webp",true,.968)!=OK:failed+=1
	print("BATTLE HEAT CLIPS ",failed," errors")
	quit(int(failed>0))
