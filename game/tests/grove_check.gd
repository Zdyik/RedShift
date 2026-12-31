extends SceneTree
## Absolute change in luma codes on the displayed, lossless images.
const BASE:="res://../qa/evidence/grove/"
const SHOTS:=[
	"jing_hackberry","jing_inner","jing_east","jing_park",
	"brumere_pair","brumere_gap","brumere_grove","brumere_sunward","brumere_stands",
	"jing_root","jing_buttress","jing_soil",
	"brumere_edge","brumere_roots","brumere_foot",
]
func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var quick:="quick" in args
	var path:=ProjectSettings.globalize_path(BASE+("quick/" if quick else ""))
	var faults:=0
	var labels:=SHOTS.duplicate()
	if "all" in args:
		labels.clear()
		for file in DirAccess.get_files_at(path+"after/"):
			if file.ends_with(".png"):labels.append(file.get_basename())
	for label in labels:
		var a:=Image.load_from_file(path+"before/"+label+".png")
		var b:=Image.load_from_file(path+"after/"+label+".png")
		var c:=a if quick else Image.load_from_file(path+"repeat/"+label+".png")
		if not a or not b or not c or a.get_size()!=b.get_size() or a.get_size()!=c.get_size() or (not quick and a.get_size()!=Vector2i(1920,1080)):
			printerr("FAIL missing or wrong dimensions ",label)
			faults+=1
			continue
		var delta:=0.
		var drift:=0.
		var dark:=0
		var light:=0
		var unstable:=0
		var high:=0
		var sampled:=0
		var step:=2 if quick else 1
		for y in range(0,a.get_height(),step):
			for x in range(0,a.get_width(),step):
				var off:=a.get_pixel(x,y).get_luminance()
				var diff:=(off-b.get_pixel(x,y).get_luminance())*255.
				var noise:=absf(off-c.get_pixel(x,y).get_luminance())*255.
				delta+=absf(diff)
				drift+=noise
				if diff>2.:dark+=1
				if diff< -2.:light+=1
				if noise>2.:unstable+=1
				if absf(diff)>6.:high+=1
				sampled+=1
		print(label," mean %.4f drift %.4f dark %d light %d unstable %d high %d"%[delta/sampled,drift/sampled,dark,light,unstable,high])
		if not quick and (dark+light<=unstable+300 or delta<=drift*1.12):
			printerr("FAIL insufficient signal ",label)
			faults+=1
	if labels.is_empty():faults+=1
	quit(faults)
