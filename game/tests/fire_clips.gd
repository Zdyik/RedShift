extends SceneTree
## Pack instrumented captures for local, seekable review without video codecs.
const DIR="res://../qa/evidence/fire/"

func _initialize():
	var failures:=0
	for version in ["before","after"]:
		var dst:=ProjectSettings.globalize_path(DIR+version+"/")
		for key in ["gate","close","day","above","oven","grill","mill","wick","loco","kiln"]:
			if version=="before" and key=="wick":continue
			var atlas:=Image.load_from_file(dst+key+"_motion.png")
			if not atlas or atlas.get_size()!=Vector2i(3840,2880):
				failures+=1
				continue
			if atlas.save_webp(dst+key+".webp",true,.94)!=OK:failures+=1
		for key in ["impact","burst"]:
			var sheet:=Image.create(3840,3600,false,Image.FORMAT_RGB8)
			for i in 60:
				var file:=ProjectSettings.globalize_path(DIR+"combat/"+version+"/"+key+"_%03d.png"%(i+1))
				var frame:=Image.load_from_file(file)
				if not frame:
					failures+=1
					continue
				frame.convert(Image.FORMAT_RGB8)
				frame.resize(640,360,Image.INTERPOLATE_LANCZOS)
				sheet.blit_rect(frame,Rect2i(0,0,640,360),Vector2i((i%6)*640,(i/6)*360))
			if sheet.save_webp(dst+key+".webp",true,.94)!=OK:failures+=1
	print("FIRE REVIEW CLIPS ",failures," failures")
	quit(int(failures!=0))
