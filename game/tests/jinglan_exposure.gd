extends SceneTree
## Read the actual output PNGs. Percentiles use encoded 8-bit display
## luma. They are clipping diagnostics, not a score for realism.
const DIR := "res://../qa/evidence/jing_photo/"
const Photos = preload("res://tests/jinglan_photo.gd")

func _initialize() -> void:
	var variants := OS.get_cmdline_user_args()
	if variants.is_empty(): variants.append("photo")
	var faults := 0
	print("shot,p05,p50,p95,below_9_pct,channel_255_pct")
	for shot in Photos.SHOTS + Photos.DETAILS + Photos.TOUR + Photos.CRAFT:
		for suffix in variants:
			if shot in Photos.CRAFT and suffix not in ["v5","v6","photo"]: continue
			if shot in Photos.TOUR and suffix not in ["v4","v5","v6","photo"]: continue
			var id: String = shot[0]+"_"+suffix
			var img := Image.load_from_file(ProjectSettings.globalize_path(DIR+id+".png"))
			if not img or img.is_empty():
				faults += 1
				continue
			img.convert(Image.FORMAT_RGB8)
			var rgb := img.get_data()
			var hist := PackedInt32Array()
			hist.resize(256)
			var clipped := 0
			# Sample alternate rows in a staggered grid.
			for y in range(0,img.get_height(),2):
				for x in range((y >> 1)%2,img.get_width(),2):
					var p := 3*(y*img.get_width()+x)
					var r := rgb[p]
					var g := rgb[p+1]
					var b := rgb[p+2]
					hist[(54*r+183*g+19*b+128)>>8] += 1
					if r==255 or g==255 or b==255: clipped += 1
			for i in range(1,256): hist[i] += hist[i-1]
			var scale := 100.0/hist[255]
			print("%s,%d,%d,%d,%.2f,%.2f" % [id,hist.bsearch(ceili(5./scale)),
				hist.bsearch(ceili(50./scale)),hist.bsearch(ceili(95./scale)),hist[8]*scale,clipped*scale])
	quit(faults)
