extends SceneTree
## --headless --path game -s res://tests/shingle_fit.gd
const Shingle=preload("res://worlds/brumere/shingle.gd")
var failures:=0

func check(ok: bool, what: String) -> void:
	if ok: print("PASS ",what)
	else:
		printerr("FAIL ",what)
		failures+=1

func _initialize() -> void:
	var points:=PackedVector3Array()
	for z in 25:
		for x in 25:
			points.append(Vector3(x*4.,-.93+.18*(x%2)+.27*(z%2)+.13*((x+z)%2),z*4.))
	var support:=true
	for corner in [0,24*25-2,218]:
		var v:=points[corner]
		for f: Vector2 in [Vector2(.01,.8),Vector2(.66,.34),Vector2(.77,.93)]:
			var p:=Vector2(v.x,v.z)+f*4.
			var face:=Shingle.seat(points,p)
			var a:=points[corner+1].lerp(points[corner+25],f.y)
			var h:=a.y+(f.x+f.y-1.)*(points[corner+1].y-v.y if f.x+f.y<=1. else points[corner+26].y-points[corner+25].y)
			support=support and face.normal.y>.9 and absf(face.distance_to(Vector3(p.x,h,p.y)))<.00002
	check(support,"Both terrain triangles, boundaries and creases")
	var bank:=Shingle.new()
	var root_tile:=Node3D.new()
	var pose:=Transform3D(Basis.IDENTITY,Vector3(3.98,-.53,4.03))
	var dry:=Transform3D(Basis.IDENTITY,Vector3(3.,1.,4.))
	var batches:={"chips":{0:[pose,dry]}}
	var layouts:=bank.layout(points,batches)
	check(batches.chips[0]==[dry],"Dry scree retained and submerged cluster replaced")
	var stable:=true
	var count:=0
	# The headless dummy renderer always reads back identity transforms.
	# Inspect the generated placements directly, then verify the GPU when present.
	for bin: Array in layouts.values():
		for stone: Array in bin:
			var t: Transform3D=stone[0]
			var plane:=Shingle.seat(points,Vector2(t.origin.x,t.origin.z))
			print("Anchor ",t.origin," height error ",plane.distance_to(t.origin)," radius ",t.basis.y.length()," alignment ",t.basis.y.normalized().dot(plane.normal))
			stable=stable and t.basis.y.normalized().dot(plane.normal)>.9999 and absf(plane.distance_to(t.origin))<t.basis.y.length()*.3
			count+=1
	check(count>1 and stable,"Individual stones intersect their own supporting planes")
	if RenderingServer.get_rendering_device():
		bank.scatter(root_tile,Vector3i(-96,192,96),points,{"chips":{0:[pose,dry]}})
		var uploaded:=0
		for draw: MultiMeshInstance3D in root_tile.get_children():
			var mm:=draw.multimesh
			for i in mm.instance_count:
				var t:=mm.get_instance_transform(i)
				var plane:=Shingle.seat(points,Vector2(t.origin.x,t.origin.z))
				if t.basis.y.normalized().dot(plane.normal)>.9999 and absf(plane.distance_to(t.origin))<t.basis.y.length()*.3: uploaded+=1
		check(uploaded==count,"MultiMesh transforms agree with submerged count and support")
	var bins:={Vector2i.ZERO:[[pose.scaled_local(Vector3.ONE*.1),Color(.8,.45,.1,.3)]]}
	var idx:=Shingle.page(Vector3i(-96,192,96),bins)
	var entries:=0
	for y in [1,2]:
		for x in [1,2]:
			var cell: int=y*48+x
			var slot:=int(idx.get_pixel((cell/4)%64,cell/256)[cell%4])
			var data:=idx.get_pixel((slot/32)%64,(slot/32)/64)
			if slot%32==1 and is_equal_approx(data.b,.1) and is_equal_approx(data.r,pose.origin.x): entries+=1
	check(entries==4 and idx.get_pixel(63,63).r==-96.,"Footprint crosses four bins on a negative tile")
	root_tile.free()
	quit(1 if failures else 0)
