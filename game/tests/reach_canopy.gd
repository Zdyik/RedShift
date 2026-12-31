extends SceneTree
## Count the actual indexed blades. The same buffers may also contain
## coarse substitutes which should never reach the near index stream.
const Forest=preload("res://worlds/brumere/woodland.gd")
const Sun=preload("res://scripts/micro_sun.gd")
var failures:=0

func check(ok:bool,why:String)->void:
	if not ok:
		printerr("FAIL ",why)
		failures+=1

func check_tree(mesh:Mesh,deciduous:bool,lod:int)->void:
	var data:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var name:=mesh.resource_name
	if not data[Mesh.ARRAY_CUSTOM0]:
		check(false,name+" no light")
		return
	var light:PackedByteArray=data[Mesh.ARRAY_CUSTOM0]
	check(light.size()==points.size()*4,name+" light length")
	var lo:=255
	var hi:=0
	var double_hits:=0
	for i in points.size():
		lo=mini(lo,light[4*i])
		hi=maxi(hi,light[4*i])
		if light[4*i+3]>71:double_hits+=1
	if not deciduous:return
	check(hi-lo>100 and double_hits>points.size()/10,name+" insufficient depth variation")
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var cards:=0
	var leaves:=0
	var longest:=0.
	for j in range(0,ids.size(),3):
		var a:=ids[j]
		var b:=ids[j+1]
		var c:=ids[j+2]
		var tag:=tags[a].x
		if tag>7.5 and tag<10.05:cards+=1
		if (tag>10.05 and tag<10.5) or (tag>11.5 and tag<14.75):
			if tags[a].y==0. and tags[c].y==0. and tags[b].y>0.:leaves+=1
			longest=maxf(longest,maxf(points[a].distance_to(points[b]),maxf(points[a].distance_to(points[c]),points[b].distance_to(points[c]))))
	print(name," blades ",leaves," atlas triangles ",cards," max blade edge ",longest," sky range ",lo,"..",hi)
	check(leaves>(8000 if lod==0 else 700),name+" sparse leaf geometry")
	check(lod>0 or cards==0,name+" near atlas fallback")
	check(longest<.36,name+" oversized leaf")

func _initialize()->void:
	var trees:=Forest.new()
	for kind in Forest.Species.KINDS+["sapling"]:
		for style in 3:
			for lod in 2:
				check_tree(trees.mesh(kind,style,lod),kind in ["birch","alder","maple","willow"],lod)
				trees.cache.clear()
	var sun:=DirectionalLight3D.new()
	for far in [155.,344.,355.]:
		for fov in [5.,32.,74.]:
			Sun.direct(sun,far)
			Sun.focus_canopy(sun,0.,fov)
			check(sun.directional_shadow_split_1<sun.directional_shadow_split_2 and sun.directional_shadow_split_2<sun.directional_shadow_split_3,"cascades not ordered")
			var d:float=sun.directional_shadow_split_3*far
			check(d>=52.99 and d<=75.01 and (fov>12. or d>74.9),"unexpected zoom coverage")
	sun.free()
	print("CANOPY REACH ",failures," failures")
	quit(failures)
