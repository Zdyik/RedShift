extends SceneTree
## Offline check on the fixed camera, steady-wind 'downpour movie' captures.
## A single still cannot catch a sudden reversal at a wind phase wrap.
const DIR:="res://../qa/evidence/downpour/"

func _initialize()->void:
	var failures:=0
	var contacts:="impacts" in OS.get_cmdline_user_args()
	for key in ["jing_street","brumere_arrival","vesper_street","vesper_kerb"]:
		var path:=ProjectSettings.globalize_path(DIR+("impacts/after/" if contacts else "")+key+"/")
		for i in 120:
			if not FileAccess.file_exists(path+"%03d.jpg"%i):
				printerr("FAIL missing recording ",key," frame ",i)
				failures+=1
				break
		if failures or key.begins_with("vesper"):continue
		# Use the upper wall, clear of moving people and headlights.
		var angles:=PackedFloat32Array()
		for i in range(0,120,5):
			var a:=channel(path,i)
			var b:=channel(path,i+1)
			if a.is_empty() or b.is_empty():
				failures+=1
				break
			angles.append(tilt(a,b))
		if angles.is_empty():continue
		var lo:=angles[0]
		var hi:=lo
		for value in angles:
			lo=minf(lo,value)
			hi=maxf(hi,value)
		print("RAIN TILT ",key," ",roundi(lo)," to ",roundi(hi)," degrees from vertical")
		if hi-lo>32. or lo< -60. or hi>60.:
			printerr("FAIL inconsistent streak direction ",key)
			failures+=1
	print("RAIN MOTION ",failures," failures")
	quit(int(failures>0))

func channel(path:String,index:int)->PackedByteArray:
	var frame:=Image.load_from_file(path+"%03d.jpg"%index)
	if not frame or frame.get_size()!=Vector2i(1600,900):return PackedByteArray()
	frame.convert(Image.FORMAT_L8)
	frame.shrink_x2()
	return frame.get_data()

static func tilt(a:PackedByteArray,b:PackedByteArray)->float:
	# Structure tensor on temporal differences. Static geometry cancels.
	# Reject compression noise and high contrast moving objects.
	var xx:=0
	var yy:=0
	var xy:=0
	for y in range(40,245,2):
		for x in range(62,738,2):
			var i:=y*800+x
			var dx:=a[i-1]-a[i+1]-b[i-1]+b[i+1]
			var dy:=a[i-800]-a[i+800]-b[i-800]+b[i+800]
			var e:=dx*dx+dy*dy
			if e<17 or e>1800:continue
			xx+=dx*dx
			yy+=dy*dy
			xy+=dx*dy
	if xx+yy==0:return 90.
	return .5*rad_to_deg(atan2(-2.*xy,xx-yy))
