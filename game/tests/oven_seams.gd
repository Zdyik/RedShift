extends SceneTree
# Measure two mortar joints in the native 720p, tonemapped movie. Estimate
# their vertical location by a darkness-weighted centroid near the minimum.
# Compare 90th–10th percentile motion at the same x over two seconds.
const CLIP="res://../qa/evidence/refraction/"
func seam(clip:Image,x:int,y:int)->float:
	var low:=1.
	var peak:=0
	var a:=0.
	var b:=0.
	for j in range(-12,13):
		var r:=clip.get_pixel(x,y+j).r
		if j< -8:a+=r*.25
		if j>8:b+=r*.25
		if r<low:
			low=r
			peak=j
	var contrast:=minf(a,b)-low
	if contrast<.067 or abs(peak)>8:return -100.
	var sum:=0.
	var area:=0.
	for j in range(peak-3,peak+4):
		var weight:=maxf(0.,low+.89*contrast-clip.get_pixel(x,y+j).r)
		sum+=weight*j
		area+=weight
	return sum/maxf(.001,area)

func _initialize():
	var errors:=0
	var bands:Dictionary={}
	for key in ["before","after"]:
		var clip:=Image.load_from_file(ProjectSettings.globalize_path(CLIP+key+"/oven.webp"))
		if not clip or clip.get_size()!=Vector2i(6144,3456):
			quit(1)
			return
		for y in [127,184]:
			var cols:Dictionary={}
			for x in range(538,743,2):
				var track:=PackedFloat32Array()
				for i in 64:
					var v:=seam(clip,x-256+(i%8)*768,y-16+(i/8)*432)
					if v> -50.:track.append(v)
				if track.size()<48:continue
				track.sort()
				cols[x]=track[int(.90*track.size())]-track[int(.10*track.size())]
			if key=="before":
				bands[y]=cols
				continue
			var old:=PackedFloat32Array()
			var now:=PackedFloat32Array()
			for x in cols:
				if not bands[y].has(x):continue
				old.append(bands[y][x])
				now.append(cols[x])
			old.sort()
			now.sort()
			var n:=old.size()
			if n<35:
				push_error("Few reliable columns on y="+str(y))
				errors+=1
				continue
			print("MORTAR y=",y," n=",n," p90-p10 travel %.2f -> %.2f pixels"%[old[n/2],now[n/2]])
			if now[n/2]<2. or now[n/2]<old[n/2]*2.:errors+=1
	print("MORTAR ",errors," failures")
	quit(int(errors!=0))
