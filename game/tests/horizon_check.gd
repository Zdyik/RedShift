extends SceneTree
## Validate screenshots and package the 19 raw centre crops losslessly.
## Pixel values are copied without resampling or motion interpolation.
const DIR:="res://../qa/evidence/horizon/"
const SHOTS:={
	"jing":"gate pagodas tower district dusk optic bridge",
	"brumere":"clock avenue terrace roofs optic spire",
	"station":"close avenue canyon distant optic tower4 tower5 tower6",
	"vesper":"street district avenue optic zenith glazing"}
const STATIC:=["jing_gate","jing_dusk","station_close","brumere_clock","vesper_street","vesper_glazing"]
const N:=19
const W:=768
const H:=432
const BYTES:=W*H*3
var bad:=0
var stills:=0
var bursts:=0
func error_at(where:String)->void:
	printerr("FAIL ",where)
	bad+=1

func check(path:String,moving:bool)->void:
	if not FileAccess.file_exists(path+".png"):
		error_at(path)
		return
	var img:=Image.load_from_file(path+".png")
	if not img or img.get_size()!=Vector2i(1600,900):
		error_at(path+" resolution")
		return
	var sum:=0.
	var power:=0.
	for y in range(0,900,12):
		for x in range(0,1600,10):
			var l:=img.get_pixel(x,y).get_luminance()
			sum+=l
			power+=l*l
	var mean:=sum/12000.
	if mean<.019 or mean>.961 or power/12000.-mean*mean<.00037:error_at(path+" no contrast")
	stills+=1
	if not moving:return
	var capture:=FileAccess.get_file_as_bytes(path+".rgb")
	if capture.size()!=N*BYTES:
		error_at(path+" motion length")
		return
	var crop:=img.get_region(Rect2i(416,234,W,H))
	crop.convert(Image.FORMAT_RGB8)
	if crop.get_data()!=capture.slice(0,BYTES) or capture.slice(0,BYTES)==capture.slice((N-1)*BYTES):
		error_at(path+" motion framing")
		return
	var atlas:=Image.create(W*5,H*4,false,Image.FORMAT_RGB8)
	for i in N:
		var frame:=Image.create_from_data(W,H,false,Image.FORMAT_RGB8,capture.slice(i*BYTES,(i+1)*BYTES))
		atlas.blit_rect(frame,Rect2i(0,0,W,H),Vector2i(i%5*W,i/5*H))
	if atlas.save_png(path+"_pan.png")!=OK:error_at(path+" writing motion")
	bursts+=1

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	var variants:=["revised","revised_scaled"] if "refine" in args else ["before","after","scaled"]
	for key in SHOTS:
		if "pick" in args and key not in args:continue
		for shot in SHOTS[key].split(" "):
			for version in variants:
				var path:=ProjectSettings.globalize_path(DIR+key+"_"+version+"/"+shot)
				check(path,not String(version).ends_with("scaled") and key+"_"+shot not in STATIC)
		print("CHECKED ",key)
	print("HORIZON ",stills," stills, ",bursts," sequences of 19 frames, ",bad," failures")
	quit(1 if bad else 0)
