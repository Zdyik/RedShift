extends SceneTree
## Headless verification of the station's outer portal and the paired lanterns.
const Portal = preload("res://worlds/brumere/portal_works.gd")
const Batch = preload("res://worlds/brumere/batch.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if ok: return
	printerr("FAIL ",label)
	failures+=1

func audit(key: String, mesh: ArrayMesh) -> void:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var flat := 0
	var flipped := 0
	for j in range(0,indices.size(),3):
		var i := indices[j]
		var b := indices[j+1]
		var c := indices[j+2]
		var cross := (v[c]-v[i]).cross(v[b]-v[i])
		if not cross.is_finite() or cross.length_squared()<1e-18: flat+=1
		elif cross.dot(n[i]+n[b]+n[c])<0.:
			flipped+=1
			if flipped<=3: printerr("Winding at vertex ",i," ",v[i])
	print(key," triangles ",indices.size()/3," degenerate ",flat," reversed ",flipped)
	check(flat==0 and flipped==0,key+" geometry")

func run() -> void:
	var palette := Batch.make_palette()
	var half_width := INF
	var gap := INF
	for tier in [3,2,1,0]:
		for city in 5:
			var b := Batch.new(palette)
			b.collision=tier==0
			Portal.build(b,city,tier)
			var lights := b.root.find_children("*","OmniLight3D",true,false)
			check(lights.size()==(2 if tier==0 else 0),"lamp count")
			var hoods: PackedFloat32Array = b.buffers.get("portal_canopy/portal_stone",PackedFloat32Array())
			check(hoods.size()==(40 if tier<2 else 0),"two canopies")
			if tier<2:
				for side in [-1,1]:
					var key := "lamp_bearer_%s_%s"%[side,tier]
					var cast: PackedFloat32Array = b.buffers[key+"/mourning_bronze"]
					var step := 0 if side<0 else 20
					var top: float = cast[7]+palette.meshes[key].get_aabb().end.y
					var pendant: float = hoods[step+7]+palette.meshes.portal_canopy.get_aabb().position.y
					gap=minf(gap,pendant-top)
					check(absf(cast[3]-hoods[step+3])<.01,"statue centred under canopy")
			if tier==0:
				for id in b.body.get_shape_owners():
					var t := b.body.shape_owner_get_transform(id)
					var shape := b.body.shape_owner_get_shape(id,0) as BoxShape3D
					half_width=minf(half_width,absf(t.origin.x)-shape.size.x*.5)
			else: check(not b.body,"distant architecture adds no collision")
			b.root.free()
	for key: String in palette.meshes:
		if key in ["portal_hood","portal_canopy"] or key.begins_with("lamp_bearer_"):
			audit(key,palette.meshes[key])
	print("Portal clear width ",half_width*2.," m, minimum cowl clearance ",gap," m")
	check(gap>.025 and gap<.65,"canopy height")
	check(half_width>8.75 and half_width<9.,"unobstructed central aisle")
	print("BRUMERE VESPERS ",failures," failures")
	quit(int(failures>0))

func _initialize() -> void:
	run.call_deferred()
