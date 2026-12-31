extends SceneTree
## Paired roughness readback uses the same geometry in all three frames.
## The archive shot is a separate guard against a broken or blank render.
const PATH:="res://../qa/evidence/relief/"
const JING:="arch span rail cap grazing tiled_eave knocker threshold landing tea_sign boulder joint split voussoir soffit pagoda gallery ridge rock_base"
const BRUMERE:="slate spire gas brass rail bench guard lamp arch joint span boulder rock_edge stone"
var failures:=0

func frame(tag:String,key:String)->Image:
	var f:=Image.load_from_file(ProjectSettings.globalize_path(PATH+tag+"/"+key+".png"))
	if not f or f.is_empty():
		printerr("FAIL missing shot ",tag," ",key)
		failures+=1
		return null
	return f

func check(key:String)->void:
	for state in ["before","after","finish","repeat"]:
		var shot:=frame(state,key)
		if not shot or shot.get_size()!=Vector2i(1920,1080):
			push_error("Wrong colour buffer "+key)
			failures+=1
			return
		var l:=0.
		var l2:=0.
		for y in range(0,1080,12):
			for x in range(0,1920,12):
				var p:=shot.get_pixel(x,y).get_luminance()
				l+=p
				l2+=p*p
		l/=14400.
		if l<.018 or l>.965 or l2/14400.-l*l<.0008:
			printerr("FAIL flat frame ",key," ",state)
			failures+=1
	var on:=frame("rough_after",key)
	var off:=frame("rough_finish",key)
	var again:=frame("rough_repeat",key)
	if not on or not off or not again or on.get_size()!=Vector2i(1920,1080) or on.get_size()!=off.get_size() or on.get_size()!=again.get_size():
		printerr("FAIL missing or mismatched roughness buffer ",key)
		failures+=1
		return
	var a:=on.get_data()
	var b:=off.get_data()
	var c:=again.get_data()
	var stride:=on.get_width()
	if a.size()!=stride*on.get_height() or a.size()!=b.size() or a.size()!=c.size():
		printerr("FAIL expected linear R8 ",key)
		failures+=1
		return
	var changed:=0
	var noise:=0
	var sum:=0
	var count:=0
	var maxed:=0
	for y in range(0,on.get_height(),2):
		for x in range(0,stride,2):
			var i:=y*stride+x
			var change:=absi(a[i]-b[i])
			var drift:=absi(a[i]-c[i])
			if change>=10+drift:changed+=1
			if drift>=10:noise+=1
			if a[i]>252 and b[i]<=252:maxed+=1
			sum+=change
			count+=1
	print("SURFACE %s %s changed=%.3f drift=%.3f mean=%.5f limit=%.3f"%[key,on.get_size(),100.*changed/count,100.*noise/count,sum/(255.*count),100.*maxed/count])
	# A few stray samples on background props cannot qualify a close-up.
	# The distant viaduct must also lose subpixel grain at this distance.
	var distant:=key=="brumere_span"
	var minimum:=100 if distant else int(count*.01)
	if changed<=noise+minimum or (distant and changed>count*.02) or maxed>count*.025 or noise>count*.0025:
		printerr("FAIL coverage, repeatability or clipped finish ",key)
		failures+=1

func _initialize()->void:
	var args:=OS.get_cmdline_user_args()
	for prefix in ["brumere","jing"]:
		if "pick" in args and prefix not in args:continue
		for name_ in (BRUMERE if prefix=="brumere" else JING).split(" "):
			check(prefix+"_"+name_)
	print("FINISH READBACK ",failures," failures")
	quit(1 if failures else 0)
